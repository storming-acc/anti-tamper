--!nonstrict
-- AntiTamperWraith.luau
-- version: wraith/1.0.0
-- target: Roblox client, Roblox server, or any Luau host.
-- entry: module (returns Wraith) or prelude (set ENTRY_MODE = "prelude").
--
-- zero false positives:
--   every proof is a deterministic identity fact that holds in an unmodified VM.
--   no clocks, no dates, no random, no network, no player or instance evidence.
--   executor-only globals are advisory, never a proof lane.
--   the kill ladder requires two consecutive proof strikes; the key poisons on the first.
--   clean execution is behaviourally identical to an unguarded execution.
--
-- 12 proof lanes -> 12 fragments -> one gate key.
--   1  refs          builtin identity captured at boot
--   2  sentinel      owned table, protected metatable, frozen contents
--   3  env           getfenv identity for the sentinel
--   4  string_mt     string metatable identity
--   5  canary        meta method replay, set one
--   6  canary2       meta method replay, set two
--   7  probe         builtin behaviour replay
--   8  layout        debug.info line and arity map for internal closures
--   9  self          getfenv identity for every internal closure
--   10 freeze        frozen config snapshot
--   11 expose        exposed gate still points at this instance
--   12 boot          build marker
--
-- threat:
--   clean   -> no cost beyond the scheduled sweep
--   audit   -> a hook was seen, no behaviour change
--   traced  -> per-instruction hook: treadmill engages, key stays honest
--   hostile -> proof failed twice: poison key, optional kill ladder
--
-- key poison is the primary response. a wrong gate key makes page decryption garbage.
-- the kill ladder is a second layer for hosts that ignore a wrong key.
--
-- the ladder is ordered so a host that removed one vector still dies.
-- annihilate mode: vm crash callback, os.exit, server shutdown, heartbeat wedge,
-- avatar break, oom wave, heap storm, stack bomb, error recursion, c stack crunch,
-- executor bug surface, spin, freeze. every rung is pcall'd, freeze is last.
--
-- integration with a Luau obfuscator:
--   local G = Wraith.new({ profile = "build", expected = FP, expose = true })
--   local key = G.key()                 -- checked against the embedded expectation
--   local page = G.page_key(i)          -- decrypt page i with this
--   G.guard(step)                       -- call once per dispatch group
--   G.wrap(fn)                          -- optional guarded call wrapper
--
-- generate FP with tools/fingerprint.luau on a clean run of the finished chunk.
-- a fingerprint is per build and per profile. regenerate after any source edit.

--@LAYOUT-ANCHOR@

local ENTRY_MODE = "module"          -- "module" | "prelude"
local PRELUDE_CONFIG = {
    profile = "build",
    expected = nil,
    expose = true,
    auto_arm = true,
    mode = "annihilate",
}

local FORMAT = 1
local VERSION = "wraith/1.0.0"
local WRAITH_MAGIC = "AT-WRAITH-v1"

local Wraith = {}
Wraith.VERSION = VERSION
Wraith.FORMAT = FORMAT
Wraith.MAGIC = WRAITH_MAGIC

local tail_probe

--* hard references. decisions run on these, never on a mutable global.
local _type = type
local _pcall = pcall
local _error = error
local _tostring = tostring
local _tonumber = tonumber
local _rawequal = rawequal
local _rawget = rawget
local _rawset = rawset
local _setmetatable = setmetatable
local _getmetatable = getmetatable
local _getfenv = getfenv
local _next = next
local _ipairs = ipairs
local _select = select
local _string = string
local _byte = string.byte
local _char = string.char
local _sub = string.sub
local _find = string.find
local _lower = string.lower
local _format = string.format
local _rep = string.rep
local _concat = table.concat
local _table_freeze = table.freeze
local _table_isfrozen = table.isfrozen
local _floor = math.floor
local _min = math.min
local _max = math.max
local _collectgarbage = collectgarbage
local _dbg = debug
local _dbg_info = debug and debug.info
local _dbg_gethook = debug and debug.gethook
local _bit32 = bit32
local _os_exit = os and os.exit
local _global = _G
local _task = task
local _game = game

local function u32(v)
    v = _tonumber(v) or 0
    return v % 4294967296
end

--* 32 bit multiply through 16 bit halves. a full 32x32 product exceeds the exact
--* integer range of a double, the split keeps every intermediate exact.
local function mul32(a, b)
    a = u32(a)
    b = u32(b)
    local al = a % 65536
    local ah = _floor(a / 65536)
    local bl = b % 65536
    local bh = _floor(b / 65536)
    local low = al * bl
    local mid = (al * bh + ah * bl) % 65536
    return u32(mid * 65536 + low)
end

local function mix32(h, x)
    h = _bit32.bxor(u32(h), u32(x))
    h = u32(h + 0x9e3779b9)
    h = _bit32.bxor(h, _bit32.rshift(h, 16))
    h = mul32(h, 0x85ebca6b)
    h = _bit32.bxor(h, _bit32.rshift(h, 13))
    h = mul32(h, 0xc2b2ae35)
    h = _bit32.bxor(h, _bit32.rshift(h, 16))
    return u32(h)
end

local function hash_string(h, s)
    if _type(s) ~= "string" then return mix32(h, 0x4e4f5354) end
    for i = 1, #s do
        h = mix32(h, _byte(s, i))
    end
    return h
end

local function digest(values)
    local h = 0x811c9dc5
    for i = 1, #values do
        local v = values[i]
        local tv = _type(v)
        if tv == "string" then
            h = mix32(h, 0x535452)
            h = hash_string(h, v)
        elseif tv == "number" then
            h = mix32(h, 0x4e554d)
            h = mix32(h, u32(v))
        elseif tv == "boolean" then
            h = mix32(h, v and 0x545255 or 0x46414c)
        elseif tv == "nil" then
            h = mix32(h, 0x4e494c)
        else
            h = mix32(h, 0x4f5448)
            h = hash_string(h, _type(v))
        end
    end
    return u32(h)
end

local function compute_key(frags)
    local h = 0x57524149
    for i = 1, #frags do
        h = mix32(h, frags[i])
        h = mix32(h, u32(i * 0x9e3779b9))
    end
    return u32(h)
end

local function clone_shallow(t)
    local out = {}
    if _type(t) ~= "table" then return out end
    for k, v in _next, t do
        out[k] = v
    end
    return out
end

local function freeze(t)
    if _table_freeze ~= nil then _pcall(_table_freeze, t) end
    return t
end

local function format_hex(v)
    return _format("0x%08X", u32(v))
end

--* the private sentinel. it is created before any lane runs and never mutated after boot.
local SENTINEL_VALUE = 0x57A17E01
local SENTINEL_MT_NAME = "wraith.sentinel.v1"
local SENTINEL = _setmetatable({
    token = SENTINEL_VALUE,
    depth = 3,
}, {
    __metatable = SENTINEL_MT_NAME,
    __index = function(_, k)
        return "miss:" .. _tostring(k)
    end,
    __call = function(_, a, b)
        return a + b + SENTINEL_VALUE
    end,
})
freeze(SENTINEL)

local SENTINEL_FN = function()
    return SENTINEL_VALUE
end

local function run_canary()
    local mt = {
        __index = function(_, k) return "i:" .. _tostring(k) end,
        __newindex = function(t, k, v) _rawset(t, k, "s:" .. _tostring(v)) end,
        __call = function(_, a, b) return a + b end,
        __add = function(_, _) return 4242 end,
        __concat = function(_, _) return "cat" end,
        __eq = function(_, _) return true end,
        __tostring = function() return "canary" end,
    }
    local t = _setmetatable({}, mt)
    local u = _setmetatable({}, mt)
    local a = t.foo
    t.bar = 7
    local b = _rawget(t, "bar")
    local c = t(20, 22)
    local d = t + 1
    local e = t .. "x"
    local f = _tostring(t)
    local g = (t == u)
    local h = _tostring("canary")
    return { a, b, c, d, e, f, g, h }
end

local function run_canary2()
    local mt = {
        __index = function(_, k) return "j:" .. _tostring(k) end,
        __newindex = function(t, k, v) _rawset(t, k, "w:" .. _tostring(v)) end,
        __call = function(_, a, b, c) return a + b + c end,
        __div = function(_, _) return 7 end,
        __mod = function(_, _) return 8 end,
        __unm = function(_) return 9 end,
        __concat = function(_, _) return "cc" end,
        __tostring = function() return "canary2" end,
        __eq = function(_, _) return false end,
    }
    local t = _setmetatable({}, mt)
    local u = _setmetatable({}, mt)
    local a = t.k
    t.z = 5
    local b = _rawget(t, "z")
    local c = t(1, 2, 3)
    local d = t / 2
    local e = t % 2
    local f = -t
    local g = t .. "y"
    local h = _tostring(t)
    local i = (t == u)
    local j = _tostring(123)
    local k = _tostring(true)
    local l = _tostring(nil)
    return { a, b, c, d, e, f, g, h, i, j, k, l }
end

local function run_probe()
    local p = {}
    p[1] = _concat({ 1, 2, 3 }, ",")
    p[2] = _format("%d/%s/%x", 7, "x", 255)
    p[3] = _rep("ab", 3, "-")
    p[4] = _sub("abcdef", 2, 4)
    p[5] = _tostring(_byte("A"))
    p[6] = _tostring(_char(66, 67))
    p[7] = _tostring(_floor(-1.5))
    p[8] = _tostring(_max(3, 9))
    p[9] = _tostring(_min(3, 9))
    p[10] = _tostring(_tonumber("0x10"))
    p[11] = _tostring(_select("#", 1, 2, 3))
    p[12] = _tostring(_rawequal(1, 1))
    p[13] = _tostring(_type(nil))
    p[14] = _tostring(_type(print))
    p[15] = _tostring(_rawget({ a = 1 }, "a"))
    p[16] = _tostring(_find("abc", "b", 1, true))
    p[17] = _tostring(_lower("ABC"))
    return p
end

local function new(opts)
    opts = opts or {}

    local CFG = {
        target = opts.target or "auto",
        mode = opts.mode or "annihilate",
        profile = opts.profile or "session",
        expected = opts.expected,
        auto_arm = opts.auto_arm ~= false,
        strikes = opts.strikes or 2,
        sweep_interval = opts.sweep_interval or 16,
        build_mode = opts.build_mode == true,
        expose = opts.expose == true,
        watchdog = opts.watchdog ~= false,
        watchdog_threads = opts.watchdog_threads or 2,
        watchdog_interval = opts.watchdog_interval or 1,
        scan_executor = opts.scan_executor == true,
        scan_globals = opts.scan_globals == false,
        exempt = opts.exempt or {},
        debug_log = opts.debug_log == true,
        tracer = opts.tracer ~= false,
        tracer_max_loops = opts.tracer_max_loops or 8000000,
        tracer_stack_depth = opts.tracer_stack_depth or 160,
        tracer_error_burst = opts.tracer_error_burst or 0,
        lag_every = opts.lag_every or 8,
        allow_vm_crash = opts.allow_vm_crash ~= false,
        hard_crash = opts.hard_crash,
        kill_os_exit = opts.kill_os_exit ~= false,
        kill_server_shutdown = opts.kill_server_shutdown == true,
        kill_heartbeat = opts.kill_heartbeat ~= false,
        kill_avatar = opts.kill_avatar ~= false,
        kill_oom = opts.kill_oom ~= false,
        kill_heap = opts.kill_heap ~= false,
        kill_stack = opts.kill_stack ~= false,
        kill_error = opts.kill_error ~= false,
        kill_cstack = opts.kill_cstack ~= false,
        kill_executor = opts.kill_executor == true,
        kill_freeze = opts.kill_freeze ~= false,
        kill_spin = opts.kill_spin ~= false,
        heap_chunk = opts.heap_chunk or 65536,
        heap_threads = opts.heap_threads or 2,
        spin_threads = opts.spin_threads or 4,
        debug_log_fn = opts.debug_log_fn,
    }

    CFG.strikes = _max(1, _floor(_tonumber(CFG.strikes) or 2))
    CFG.sweep_interval = _max(1, _floor(_tonumber(CFG.sweep_interval) or 16))
    CFG.lag_every = _max(1, _floor(_tonumber(CFG.lag_every) or 8))
    CFG.tracer_max_loops = _max(1, _floor(_tonumber(CFG.tracer_max_loops) or 8000000))
    CFG.tracer_stack_depth = _max(0, _floor(_tonumber(CFG.tracer_stack_depth) or 160))
    CFG.tracer_error_burst = _max(0, _floor(_tonumber(CFG.tracer_error_burst) or 0))
    CFG.watchdog_threads = _max(0, _floor(_tonumber(CFG.watchdog_threads) or 2))
    CFG.heap_threads = _max(1, _floor(_tonumber(CFG.heap_threads) or 2))
    CFG.spin_threads = _max(1, _floor(_tonumber(CFG.spin_threads) or 4))
    CFG.heap_chunk = _max(1024, _floor(_tonumber(CFG.heap_chunk) or 65536))
    CFG.watchdog_interval = _max(0.001, _tonumber(CFG.watchdog_interval) or 1)
    if CFG.mode ~= "annihilate" and CFG.mode ~= "poison" and CFG.mode ~= "error"
        and CFG.mode ~= "sink" and CFG.mode ~= "report" then
        CFG.mode = "poison"
    end
    if CFG.profile ~= "build" and CFG.profile ~= "session" then
        CFG.profile = "session"
    end

    local IS_ROBLOX = false
    _pcall(function()
        IS_ROBLOX = _type(_game) == "userdata" or _type(_game) == "table"
    end)
    local RUN_SERVICE = nil
    if IS_ROBLOX then
        _pcall(function() RUN_SERVICE = _game:GetService("RunService") end)
    end
    local IS_SERVER = false
    if RUN_SERVICE ~= nil then
        _pcall(function() IS_SERVER = RUN_SERVICE:IsServer() == true end)
    end
    local TARGET = CFG.target
    if TARGET == "auto" then
        if IS_ROBLOX then
            TARGET = IS_SERVER and "server" or "client"
        else
            TARGET = "generic"
        end
    end
    CFG.target = TARGET
    if TARGET ~= "client" and TARGET ~= "server" and TARGET ~= "generic" then
        TARGET = "generic"
        CFG.target = TARGET
    end
    CFG.exempt = clone_shallow(CFG.exempt)
    freeze(CFG.exempt)
    freeze(CFG)

    --* global environment. the writable thread env is the fallback for readonly _G.
    local ENV = nil
    if _getfenv ~= nil then
        local ok, env = _pcall(_getfenv, 0)
        if ok and _type(env) == "table" then ENV = env end
        if ENV == nil then
            ok, env = _pcall(_getfenv, 1)
            if ok and _type(env) == "table" then ENV = env end
        end
        if ENV == nil then
            ok, env = _pcall(_getfenv, SENTINEL_FN)
            if ok and _type(env) == "table" then ENV = env end
        end
    end
    if ENV == nil and _type(_global) == "table" then ENV = _global end

    --* captured builtins. a boot nil is skipped, only an existing value can become proof.
    local REFS = {}
    local function add_ref(name, getter)
        local ok, value = _pcall(getter)
        if ok and value ~= nil then
            REFS[#REFS + 1] = { name = name, get = getter, boot = value }
        end
    end

    add_ref("_G", function() return _G end)
    add_ref("assert", function() return assert end)
    add_ref("error", function() return error end)
    add_ref("pcall", function() return pcall end)
    add_ref("xpcall", function() return xpcall end)
    add_ref("type", function() return type end)
    add_ref("typeof", function() return typeof end)
    add_ref("tostring", function() return tostring end)
    add_ref("tonumber", function() return tonumber end)
    add_ref("select", function() return select end)
    add_ref("next", function() return next end)
    add_ref("pairs", function() return pairs end)
    add_ref("ipairs", function() return ipairs end)
    add_ref("rawget", function() return rawget end)
    add_ref("rawset", function() return rawset end)
    add_ref("rawequal", function() return rawequal end)
    add_ref("setmetatable", function() return setmetatable end)
    add_ref("getmetatable", function() return getmetatable end)
    add_ref("newproxy", function() return newproxy end)
    add_ref("getfenv", function() return getfenv end)
    add_ref("setfenv", function() return setfenv end)
    add_ref("loadstring", function() return loadstring end)
    add_ref("string", function() return string end)
    add_ref("string.byte", function() return string.byte end)
    add_ref("string.char", function() return string.char end)
    add_ref("string.sub", function() return string.sub end)
    add_ref("string.format", function() return string.format end)
    add_ref("string.rep", function() return string.rep end)
    add_ref("string.find", function() return string.find end)
    add_ref("string.lower", function() return string.lower end)
    add_ref("table", function() return table end)
    add_ref("table.concat", function() return table.concat end)
    add_ref("table.freeze", function() return table.freeze end)
    add_ref("table.isfrozen", function() return table.isfrozen end)
    add_ref("math", function() return math end)
    add_ref("math.floor", function() return math.floor end)
    add_ref("math.min", function() return math.min end)
    add_ref("math.max", function() return math.max end)
    add_ref("coroutine", function() return coroutine end)
    add_ref("coroutine.create", function() return coroutine.create end)
    add_ref("coroutine.resume", function() return coroutine.resume end)
    add_ref("coroutine.status", function() return coroutine.status end)
    add_ref("coroutine.running", function() return coroutine.running end)
    add_ref("debug", function() return debug end)
    add_ref("debug.info", function() return debug.info end)
    add_ref("debug.gethook", function() return debug.gethook end)
    add_ref("debug.sethook", function() return debug.sethook end)
    add_ref("debug.traceback", function() return debug.traceback end)
    add_ref("bit32", function() return bit32 end)
    add_ref("os", function() return os end)
    add_ref("os.clock", function() return os.clock end)
    add_ref("os.time", function() return os.time end)
    add_ref("collectgarbage", function() return collectgarbage end)
    add_ref("task", function() return task end)
    add_ref("task.spawn", function() return task and task.spawn end)
    add_ref("game", function() return game end)
    if IS_ROBLOX then
        add_ref("Instance", function() return Instance end)
        add_ref("Enum", function() return Enum end)
        add_ref("Vector3", function() return Vector3 end)
        add_ref("CFrame", function() return CFrame end)
        add_ref("workspace", function() return workspace end)
    end

    local SENTINEL_ENV = nil
    if _getfenv ~= nil then
        local ok, env = _pcall(_getfenv, SENTINEL_FN)
        if ok and _type(env) == "table" then SENTINEL_ENV = env end
    end

    local STRING_MT = nil
    local STRING_MT_READY = false
    if _getmetatable ~= nil then
        local ok, mt = _pcall(_getmetatable, "")
        if ok and _type(mt) == "table" then
            STRING_MT = mt
            STRING_MT_READY = true
        end
    end

    local CANARY_BASE = nil
    local CANARY_DIGEST = nil
    local ok_canary, canary_values = _pcall(run_canary)
    if ok_canary and _type(canary_values) == "table" then
        CANARY_BASE = canary_values
        CANARY_DIGEST = digest(canary_values)
        freeze(CANARY_BASE)
    end

    local CANARY2_BASE = nil
    local CANARY2_DIGEST = nil
    local ok_canary2, canary2_values = _pcall(run_canary2)
    if ok_canary2 and _type(canary2_values) == "table" then
        CANARY2_BASE = canary2_values
        CANARY2_DIGEST = digest(canary2_values)
        freeze(CANARY2_BASE)
    end

    local PROBE_BASE = nil
    local PROBE_DIGEST = nil
    local ok_probe, probe_values = _pcall(run_probe)
    if ok_probe and _type(probe_values) == "table" then
        PROBE_BASE = probe_values
        PROBE_DIGEST = digest(probe_values)
        freeze(PROBE_BASE)
    end

    local CONFIG_VIEW = freeze({
        mode = CFG.mode,
        strikes = CFG.strikes,
        target = TARGET,
        profile = CFG.profile,
        build_mode = CFG.build_mode,
        exposed = CFG.expose,
    })

    local SENTINEL_SNAPSHOT = freeze({
        token = SENTINEL_VALUE,
        depth = 3,
        mt = SENTINEL_MT_NAME,
        missing = "miss:missing",
    })

    local API = {}
    local SELF_FNS = {}
    local SELF_ENVS = {}
    local SELF_LAYOUT_BOOT = {}

    local STATES = {
        armed = false,
        dead = false,
        poisoned = false,
        acted = false,
        strikes = 0,
        checks = 0,
        sweeps = 0,
        calls = 0,
        lag_events = 0,
        trace_level = 0,
        trace_seen = false,
        watchdog_started = 0,
        boot_done = false,
        config_bad = false,
        expose_state = 0,
        expected_key = nil,
        current_key = 0,
        boot_key = 0,
        poison_key = 0,
        threat = "clean",
        reason = nil,
    }

    local BOOT_FRAGS = nil
    local SELF_ENV_READY = false
    local EXPOSE_HOLDER = nil

    local function log(...)
        if CFG.debug_log and _type(CFG.debug_log_fn) == "function" then
            _pcall(CFG.debug_log_fn, ...)
        end
    end

    --* proof lanes. every value is deterministic on a clean host.
    local function lane_refs()
        local h = 0x52454653
        local broken = 0
        for i = 1, #REFS do
            local ok, current = _pcall(REFS[i].get)
            local good = ok and _rawequal(current, REFS[i].boot)
            if not good then
                broken += 1
                h = mix32(h, i)
                h = mix32(h, 0xBAD)
            end
        end
        if broken == 0 then return 0x52454631 end
        return mix32(h, broken)
    end

    local function lane_sentinel()
        local values = {}
        values[1] = _getmetatable ~= nil and _getmetatable(SENTINEL) == SENTINEL_MT_NAME
        values[2] = _table_isfrozen == nil or _table_isfrozen(SENTINEL) == true
        values[3] = _rawget(SENTINEL, "token") == SENTINEL_VALUE
        values[4] = _rawget(SENTINEL, "depth") == 3
        values[5] = SENTINEL.missing == "miss:missing"
        values[6] = SENTINEL(1, 2) == 3 + SENTINEL_VALUE
        values[7] = SENTINEL_FN() == SENTINEL_VALUE
        return digest(values)
    end

    local function lane_env()
        if SENTINEL_ENV == nil or _getfenv == nil then
            return 0x454E5630
        end
        local ok, env = _pcall(_getfenv, SENTINEL_FN)
        if not ok then return 0x454E5632 end
        if not _rawequal(env, SENTINEL_ENV) then return 0x454E5633 end
        return 0x454E5631
    end

    local function lane_string_mt()
        if not STRING_MT_READY or _getmetatable == nil then
            return 0x53545230
        end
        local ok, mt = _pcall(_getmetatable, "")
        if not ok then return 0x53545232 end
        if not _rawequal(mt, STRING_MT) then return 0x53545233 end
        local index = _rawget(mt, "__index")
        if _rawequal(index, _string) ~= true then return 0x53545234 end
        return 0x53545231
    end

    local function lane_canary()
        if CANARY_BASE == nil or CANARY_DIGEST == nil then
            return 0x43414E30
        end
        local ok, values = _pcall(run_canary)
        if not ok or _type(values) ~= "table" then return 0x43414E32 end
        local now = digest(values)
        if now ~= CANARY_DIGEST then return 0x43414E33 end
        for i = 1, #CANARY_BASE do
            if not _rawequal(values[i], CANARY_BASE[i]) then return 0x43414E34 end
        end
        return 0x43414E31
    end

    local function lane_canary2()
        if CANARY2_BASE == nil or CANARY2_DIGEST == nil then
            return 0x43414E40
        end
        local ok, values = _pcall(run_canary2)
        if not ok or _type(values) ~= "table" then return 0x43414E42 end
        local now = digest(values)
        if now ~= CANARY2_DIGEST then return 0x43414E43 end
        for i = 1, #CANARY2_BASE do
            if not _rawequal(values[i], CANARY2_BASE[i]) then return 0x43414E44 end
        end
        return 0x43414E41
    end

    local function lane_probe()
        if PROBE_BASE == nil or PROBE_DIGEST == nil then
            return 0x50524F30
        end
        local ok, values = _pcall(run_probe)
        if not ok or _type(values) ~= "table" then return 0x50524F32 end
        local now = digest(values)
        if now ~= PROBE_DIGEST then return 0x50524F33 end
        for i = 1, #PROBE_BASE do
            if not _rawequal(values[i], PROBE_BASE[i]) then return 0x50524F34 end
        end
        return 0x50524F31
    end

    local function collect_layout()
        local out = {}
        if _dbg_info == nil then return out end
        for i = 1, #SELF_FNS do
            local fn = SELF_FNS[i][2]
            local ok1, line = _pcall(_dbg_info, fn, "l")
            local ok2, arity = _pcall(_dbg_info, fn, "a")
            if ok1 and ok2 and _type(line) == "number" and _type(arity) == "number" then
                out[#out + 1] = line
                out[#out + 1] = arity
            else
                out[#out + 1] = -1
                out[#out + 1] = -1
            end
        end
        return out
    end

    local function lane_layout()
        local layout = collect_layout()
        local h = 0x4C41594F
        for i = 1, #layout do
            h = mix32(h, u32(layout[i] + 65536))
        end
        return h
    end

    local function lane_self()
        if not SELF_ENV_READY or _getfenv == nil then
            return 0x53454C46
        end
        local h = 0x53454C46
        local bad = 0
        for i = 1, #SELF_FNS do
            local fn = SELF_FNS[i][2]
            local ok, env = _pcall(_getfenv, fn)
            local good = ok and SELF_ENVS[i] ~= nil and _rawequal(env, SELF_ENVS[i])
            if not good then
                bad += 1
                h = mix32(h, i)
            end
        end
        if bad == 0 then return 0x53454C31 end
        return mix32(h, bad)
    end

    local function lane_freeze()
        if _table_isfrozen == nil or _table_freeze == nil then
            return 0x46525A30
        end
        local ok1 = _table_isfrozen(CONFIG_VIEW) == true
        local ok2 = _table_isfrozen(SENTINEL_SNAPSHOT) == true
        local ok3 = _table_isfrozen(CFG) == true
        local ok4 = _rawget(CONFIG_VIEW, "mode") == CFG.mode
        local ok5 = _rawget(CONFIG_VIEW, "strikes") == CFG.strikes
        local ok6 = _rawget(SENTINEL_SNAPSHOT, "token") == SENTINEL_VALUE
        if ok1 and ok2 and ok3 and ok4 and ok5 and ok6 then
            return 0x46525A31
        end
        return 0x46525A32
    end

    local function read_exposed()
        if EXPOSE_HOLDER == nil then return nil end
        return _rawget(EXPOSE_HOLDER, "__WRAITH")
    end

    local function lane_expose()
        if not CFG.expose then return 0x45585030 end
        local value = read_exposed()
        if _rawequal(value, API) and _table_isfrozen ~= nil and _table_isfrozen(API) == true then
            return 0x45585031
        end
        return 0x45585032
    end

    local function lane_boot()
        return mix32(0x57524149, 1)
    end

    local function compute_lanes()
        local lanes = {}
        local function run(index, lane)
            local ok, value = _pcall(lane)
            if ok and _type(value) == "number" and value == value and value >= 0 and value <= 0xFFFFFFFF and value == _floor(value) then
                lanes[index] = value
            else
                --* a throwing lane is a mismatch, not an exception in the host.
                lanes[index] = u32(0x4C414E45 + index)
            end
        end
        run(1, lane_refs)
        run(2, lane_sentinel)
        run(3, lane_env)
        run(4, lane_string_mt)
        run(5, lane_canary)
        run(6, lane_canary2)
        run(7, lane_probe)
        run(8, lane_layout)
        run(9, lane_self)
        run(10, lane_freeze)
        run(11, lane_expose)
        run(12, lane_boot)
        return lanes
    end

    --* advisory lanes. these never enter the gate key, so a clean host with an
    --* executor surface or a tooling global stays clean.
    local EXECUTOR_NAMES = {
        "getgc", "getreg", "getupvalues", "setupvalue", "getrawmetatable", "setreadonly",
        "isreadonly", "hookfunction", "replaceclosure", "hookmetamethod", "checkcaller",
        "getidentity", "getthreadidentity", "setthreadidentity", "getconnections", "firesignal",
        "firetouchinterest", "getnilinstances", "getloadedmodules", "getscripts",
        "getscriptbytecode", "getscriptclosure", "getsenv", "getrenv", "getgenv",
        "gethui", "getcallingscript", "queue_on_teleport", "is_synapse_function",
        "is_krnl", "is_fluxus", "secure_call",
    }
    freeze(EXECUTOR_NAMES)

    local function sig_state(name)
        if _type(ENV) == "table" and _rawget(ENV, name) ~= nil then return true end
        if _type(_global) == "table" and _rawget(_global, name) ~= nil then return true end
        return false
    end

    local function sig_lane()
        if not CFG.scan_executor then return 0x53494730 end
        local h = 0x5349474E
        for i = 1, #EXECUTOR_NAMES do
            local now = sig_state(EXECUTOR_NAMES[i])
            h = mix32(h, now and 0x01 or 0x00)
        end
        return h
    end

    local function global_scan()
        if not CFG.scan_globals then return {} end
        local found = {}
        local holders = {}
        if _type(_global) == "table" then holders[#holders + 1] = _global end
        if _type(ENV) == "table" and not _rawequal(ENV, _global) then holders[#holders + 1] = ENV end
        for hi = 1, #holders do
            local holder = holders[hi]
            local scanned = 0
            for k, v in _next, holder do
                scanned += 1
                if scanned > 512 then break end
                if _type(k) == "string" then
                    if CFG.exempt[k] == true then continue end
                    if _type(v) == "function" and _find(k, "hook", 1, true) ~= nil then
                        found[#found + 1] = "fn:" .. k
                    elseif _type(v) == "string" and (#v <= 512) then
                        local low = _lower(v)
                        if _find(low, "discord.gg", 1, true) ~= nil
                            or _find(low, "exploit", 1, true) ~= nil
                            or _find(low, "executor", 1, true) ~= nil then
                            found[#found + 1] = "str:" .. k
                        end
                    end
                end
            end
        end
        return found
    end

    --* tracer lane. a per-instruction debug hook is the only thing this reacts to.
    --* no hook interface exists on the host, the lane stays dormant and costs nothing.
    local function probe_trace()
        if not CFG.tracer then return 0 end
        local gethook = _dbg_gethook
        if gethook == nil then
            local dbg = nil
            if _type(_global) == "table" then dbg = _rawget(_global, "debug") end
            if _type(dbg) ~= "table" and ENV ~= nil then dbg = _rawget(ENV, "debug") end
            if _type(dbg) == "table" and _type(dbg.gethook) == "function" then
                gethook = dbg.gethook
            end
        end
        if gethook == nil then return 0 end
        local ok, hook, mask, count = _pcall(gethook)
        if not ok or hook == nil then return 0 end
        STATES.trace_seen = true
        local level = 1
        if _type(count) == "number" and count > 0 and count <= 2 then
            level = 2
        end
        if level > STATES.trace_level then
            STATES.trace_level = level
            if level >= 2 then STATES.threat = "traced" end
        end
        return level
    end

    local function treadmill(loops, seed)
        local a = u32(seed)
        local b = _bit32.bxor(a, 0x9e3779b9)
        for i = 1, loops do
            a = _bit32.bxor(_bit32.lrotate(a, 7), u32(b + i))
            b = _bit32.bxor(_bit32.lrotate(b, 11), u32(a - _bit32.rshift(i, 1)))
        end
        return _bit32.bxor(a, b)
    end

    local function stack_burn(depth, loops, seed)
        if depth <= 0 then return treadmill(loops, seed) end
        return stack_burn(depth - 1, loops, seed) + 1
    end

    local function error_burst(n)
        for _ = 1, n do
            _pcall(_error, _rep("~", 128))
        end
    end

    local function run_lag(scale)
        if not CFG.tracer then return false end
        local budget = CFG.tracer_max_loops
        if _type(scale) == "number" and scale > 0 then
            budget = _min(budget, _max(1024, _floor(budget / scale)))
        end
        local ok = _pcall(function()
            local seed = _bit32.bxor(STATES.current_key, STATES.checks)
            treadmill(budget, seed)
            if CFG.tracer_stack_depth > 1 then
                _pcall(stack_burn, CFG.tracer_stack_depth, 1024, seed)
            end
            if CFG.tracer_error_burst > 0 then
                error_burst(CFG.tracer_error_burst)
            end
        end)
        STATES.lag_events += 1
        if STATES.threat == "clean" then STATES.threat = "traced" end
        return ok
    end

    --* kill ladder. every rung runs inside a pcall, the last rung does not return.
    local function rung_vm_crash()
        if not CFG.allow_vm_crash or _type(CFG.hard_crash) ~= "function" then return end
        _pcall(CFG.hard_crash)
    end

    local function rung_os_exit()
        if not CFG.kill_os_exit or _os_exit == nil then return end
        _pcall(_os_exit, 1)
    end

    local function rung_server_shutdown()
        if not CFG.kill_server_shutdown or TARGET ~= "server" or _game == nil then return end
        _pcall(function() _game:Shutdown() end)
    end

    local function rung_heartbeat()
        if not CFG.kill_heartbeat or TARGET ~= "client" or RUN_SERVICE == nil then return end
        _pcall(function()
            local conn
            conn = RUN_SERVICE.Heartbeat:Connect(function()
                if conn ~= nil then conn:Disconnect() end
                local x = 0
                while true do
                    x = _bit32.bxor(x, 0x5bd1e995)
                end
            end)
        end)
    end

    local function rung_avatar()
        if not CFG.kill_avatar or TARGET ~= "client" or _game == nil then return end
        _pcall(function()
            local players = _game:GetService("Players")
            local player = players and players.LocalPlayer
            local character = player and player.Character
            if character == nil then return end
            for _, v in _ipairs(character:GetDescendants()) do
                if v:IsA("Motor6D") then
                    v.Part0 = nil
                    v.Part1 = nil
                end
            end
        end)
    end

    local LADDER_HOARD = {}

    local function rung_oom()
        if not CFG.kill_oom then return end
        _pcall(function()
            for i = 1, 100000 do
                LADDER_HOARD[#LADDER_HOARD + 1] = _rep("W", CFG.heap_chunk) .. i
                if i % 16 == 0 and _collectgarbage ~= nil then
                    _pcall(_collectgarbage, "collect")
                end
            end
        end)
    end

    local function make_heap_thread()
        local hoard = {}
        local ok = _pcall(function()
            local chunk = _rep("W", CFG.heap_chunk)
            local i = 0
            while true do
                i += 1
                hoard[i] = chunk .. i
                if i % 32 == 0 and _collectgarbage ~= nil then
                    _pcall(_collectgarbage, "collect")
                end
            end
        end)
        return ok, hoard
    end

    local function rung_heap()
        if not CFG.kill_heap then return end
        if _task ~= nil and _task.spawn ~= nil then
            for _ = 1, CFG.heap_threads do
                _pcall(_task.spawn, make_heap_thread)
            end
        end
        make_heap_thread()
    end

    local function rung_stack()
        if not CFG.kill_stack then return end
        local function bomb(n)
            if n <= 0 then
                return treadmill(4096, 0x51AC)
            end
            return bomb(n - 1) + 1
        end
        _pcall(bomb, 100000)
    end

    local function rung_error()
        if not CFG.kill_error then return end
        _pcall(function()
            local payload
            payload = _setmetatable({}, {
                __tostring = function()
                    return _tostring(payload)
                end,
            })
            _pcall(_error, payload)
        end)
    end

    local function rung_cstack()
        if not CFG.kill_cstack then return end
        _pcall(function()
            local proxy
            proxy = _setmetatable({}, {
                __index = function(self, k)
                    return _rawget(self, k) or self[k]
                end,
            })
            for _ = 1, 8 do
                _pcall(function() return proxy.payload end)
            end
        end)
    end

    local function rung_executor()
        if not CFG.kill_executor then return end
        local hook = nil
        if _type(ENV) == "table" then hook = _rawget(ENV, "hookmetamethod") end
        if _type(hook) ~= "function" and _type(_global) == "table" then
            hook = _rawget(_global, "hookmetamethod")
        end
        if _type(hook) ~= "function" then return end
        _pcall(hook, "game", "__namecall", function(self, ...) return self:__namecall(...) end)
    end

    local function rung_spin()
        if not CFG.kill_spin then return end
        local function pin()
            local x = 0
            while true do
                x = _bit32.bxor(x, 0x9e3779b9)
            end
        end
        if _task ~= nil and _task.spawn ~= nil then
            for _ = 1, CFG.spin_threads do
                _pcall(_task.spawn, pin)
            end
        end
        pin()
    end

    local function rung_freeze()
        if not CFG.kill_freeze then return end
        local x = 0
        while true do
            x = _bit32.bxor(x, 0x5bd1e995)
        end
    end

    local function vector_names()
        local v = {}
        if _type(CFG.hard_crash) == "function" and CFG.allow_vm_crash then v[#v + 1] = "vm_crash" end
        if _os_exit ~= nil and CFG.kill_os_exit then v[#v + 1] = "os_exit" end
        if TARGET == "server" and CFG.kill_server_shutdown and _game ~= nil then v[#v + 1] = "server_shutdown" end
        if TARGET == "client" and CFG.kill_heartbeat and RUN_SERVICE ~= nil then v[#v + 1] = "heartbeat" end
        if TARGET == "client" and CFG.kill_avatar and _game ~= nil then v[#v + 1] = "avatar" end
        if CFG.kill_oom then v[#v + 1] = "oom" end
        if CFG.kill_heap then v[#v + 1] = "heap" end
        if CFG.kill_stack then v[#v + 1] = "stack" end
        if CFG.kill_error then v[#v + 1] = "error_recursion" end
        if CFG.kill_cstack then v[#v + 1] = "cstack" end
        local ehook = nil
        if _type(ENV) == "table" then ehook = _rawget(ENV, "hookmetamethod") end
        if _type(ehook) ~= "function" and _type(_global) == "table" then
            ehook = _rawget(_global, "hookmetamethod")
        end
        if CFG.kill_executor and _type(ehook) == "function" then
            v[#v + 1] = "executor_bug"
        end
        if CFG.kill_spin then v[#v + 1] = "spin" end
        if CFG.kill_freeze then v[#v + 1] = "freeze" end
        return v
    end

    local function poison_now()
        STATES.poisoned = true
        if STATES.poison_key == 0 then
            STATES.poison_key = mix32(STATES.boot_key ~= 0 and STATES.boot_key or 0x57524149, 0xDEADBEEF)
        end
        STATES.current_key = STATES.poison_key
    end

    local function first_strike(key)
        if STATES.poison_key == 0 then
            STATES.poison_key = mix32(STATES.boot_key ~= 0 and STATES.boot_key or 0x57524149, 0xDEADBEEF)
        end
        STATES.current_key = STATES.poison_key
        log("poison", format_hex(key), format_hex(STATES.poison_key))
    end

    local function run_ladder(reason)
        STATES.reason = reason
        rung_vm_crash()
        rung_os_exit()
        rung_server_shutdown()
        rung_heartbeat()
        rung_avatar()
        rung_oom()
        rung_heap()
        rung_stack()
        rung_error()
        rung_cstack()
        rung_executor()
        --* if every conditional rung was removed or failed, this still does not return.
        rung_spin()
        rung_freeze()
    end

    local function die(reason)
        if STATES.dead then
            return false
        end
        STATES.dead = true
        STATES.acted = true
        STATES.reason = reason or "proof"
        STATES.threat = "hostile"
        STATES.strikes = CFG.strikes
        poison_now()
        log("die", reason)
        if CFG.build_mode then
            return false
        end
        if CFG.mode == "report" or CFG.mode == "sink" or CFG.mode == "poison" then
            return false
        end
        if CFG.mode == "error" then
            _error("wraith: integrity failure")
        end
        run_ladder(STATES.reason)
        return false
    end

    --* sweep. one full lane pass, one key check, two strikes to hostile.
    local function sweep()
        if STATES.dead then return false end
        if STATES.config_bad or STATES.poisoned then return false end
        STATES.checks += 1
        STATES.sweeps += 1
        local frags = compute_lanes()
        local key = compute_key(frags)
        STATES.current_key = key
        STATES.boot_done = true
        probe_trace()
        local expected = STATES.expected_key
        if expected == nil then
            expected = STATES.boot_key
        end
        if key == expected then
            STATES.strikes = 0
            if STATES.trace_level >= 2 then
                STATES.threat = "traced"
            elseif STATES.trace_level == 1 then
                STATES.threat = "audit"
            else
                STATES.threat = "clean"
            end
            return true
        end
        STATES.strikes += 1
        --* first mismatch poisons the key immediately. the ladder still waits for
        --* the configured strike count, but a loader that ignores arm() decrypts garbage.
        first_strike(key)
        STATES.threat = STATES.strikes >= CFG.strikes and "hostile" or "suspect"
        log("strike", STATES.strikes, format_hex(key), format_hex(expected))
        if STATES.strikes >= CFG.strikes then
            die("proof")
            return false
        end
        return false
    end

    local function lag_point()
        if STATES.trace_level >= 2 and CFG.tracer then
            if STATES.calls % CFG.lag_every == 0 then
                run_lag(1)
            end
        end
    end

    local function guard(step)
        if STATES.dead then return false end
        if STATES.config_bad or STATES.poisoned then return false end
        STATES.calls += 1
        probe_trace()
        lag_point()
        --* after a strike every call re-verifies immediately. the key is already
        --* poisoned, so a loader that stopped here is fail-closed; a clean recheck
        --* can clear the strike, and a persistent mismatch reaches the ladder.
        if STATES.strikes > 0 then
            return sweep()
        end
        if not STATES.armed or STATES.calls % CFG.sweep_interval == 0 then
            return sweep()
        end
        return true
    end

    local function wrap(fn)
        return function(...)
            if not guard(nil) then return nil end
            return fn(...)
        end
    end

    local function current_key()
        if STATES.poisoned or STATES.strikes > 0 or STATES.config_bad then
            if STATES.poison_key == 0 then
                STATES.poison_key = mix32(STATES.boot_key ~= 0 and STATES.boot_key or 0x57524149, 0xDEADBEEF)
            end
            return STATES.poison_key
        end
        return STATES.current_key
    end

    local function page_key(index)
        index = _tonumber(index) or 0
        return mix32(current_key(), u32(index * 0x9e3779b9) + 0x50414745)
    end

    local function challenge(step)
        local kind = _type(step)
        local s
        if kind == "number" or kind == "string" or kind == "boolean" or kind == "nil" then
            s = _tostring(step)
        else
            s = kind
        end
        return mix32(current_key(), hash_string(0x4348414C, s))
    end

    local function fragments()
        local out = {}
        if STATES.dead or STATES.poisoned or STATES.strikes > 0 or STATES.config_bad then
            local pk = current_key()
            for i = 1, 12 do out[i] = mix32(pk, i) end
            return out
        end
        local frags = compute_lanes()
        for i = 1, #frags do out[i] = frags[i] end
        return out
    end

    local start_watchdog

    local function arm()
        if STATES.dead then
            return false
        end
        if STATES.armed then
            if STATES.poisoned or STATES.config_bad then return false end
            if STATES.strikes > 0 then return sweep() end
            return true
        end
        if STATES.config_bad then
            STATES.threat = "suspect"
            poison_now()
            return false
        end
        local ok = sweep()
        if not ok then
            return false
        end
        STATES.armed = true
        start_watchdog()
        return true
    end

    start_watchdog = function()
        if not CFG.watchdog then return end
        if _task == nil or _task.spawn == nil or _task.wait == nil then return end
        local n = CFG.watchdog_threads
        if n <= 0 then return end
        local started = {}
        local alive = {}
        local beat = {}
        for i = 1, n do
            started[i] = false
            alive[i] = false
            beat[i] = 0
        end
        STATES.watchdog_started = n

        local worker
        worker = function(idx)
            started[idx] = true
            alive[idx] = true
            _pcall(function()
                while not STATES.dead do
                    _task.wait(CFG.watchdog_interval * idx)
                    for j = 1, n do
                        if not STATES.dead and started[j] and not alive[j] then
                            --* a dead peer is restarted, never killed. thread
                            --* death is not deterministic proof, so it stays
                            --* out of the strike system and the ladder.
                            started[j] = true
                            _pcall(_task.spawn, function() worker(j) end)
                        end
                    end
                    --* sweep() owns the strike threshold. one strike returns
                    --* false without dying; only sweep() calls die at two.
                    sweep()
                    if STATES.dead then return end
                    beat[idx] += 1
                end
            end)
            alive[idx] = false
        end

        for i = 1, n do
            started[i] = true
            _pcall(_task.spawn, function() worker(i) end)
        end
    end

    local function layout_copy()
        local layout = collect_layout()
        local out = {}
        for i = 1, #layout do out[i] = layout[i] end
        return out
    end

    local function fingerprint()
        return {
            format = FORMAT,
            version = VERSION,
            key = current_key(),
            layout = layout_copy(),
            lanes = 12,
            target = TARGET,
            profile = CFG.profile,
            expose = CFG.expose,
        }
    end

    local function serialize_fingerprint()
        local fp = fingerprint()
        local parts = {}
        parts[#parts + 1] = "{ format = " .. _format("%d", fp.format)
        parts[#parts + 1] = ", version = " .. _format("%q", fp.version)
        parts[#parts + 1] = ", key = " .. _format("%d", u32(fp.key))
        parts[#parts + 1] = ", target = " .. _format("%q", fp.target)
        parts[#parts + 1] = ", expose = " .. (fp.expose and "true" or "false")
        parts[#parts + 1] = ", layout = {"
        for i = 1, #fp.layout do
            if i > 1 then parts[#parts + 1] = "," end
            parts[#parts + 1] = _format("%d", fp.layout[i])
        end
        parts[#parts + 1] = "} }"
        return _concat(parts)
    end

    local function stats()
        return {
            version = VERSION,
            target = TARGET,
            profile = CFG.profile,
            mode = CFG.mode,
            armed = STATES.armed,
            dead = STATES.dead,
            poisoned = STATES.poisoned,
            acted = STATES.acted,
            strikes = STATES.strikes,
            checks = STATES.checks,
            sweeps = STATES.sweeps,
            lag_events = STATES.lag_events,
            trace_level = STATES.trace_level,
            trace_seen = STATES.trace_seen,
            threat = STATES.threat,
            reason = STATES.reason,
            watchdog = STATES.watchdog_started,
            lanes = 12,
            key = current_key(),
            boot_key = STATES.boot_key,
            expected_key = STATES.expected_key,
            poison_key = STATES.poison_key,
            expose_state = STATES.expose_state,
            config_bad = STATES.config_bad,
            build_mode = CFG.build_mode,
            vectors = #vector_names(),
        }
    end

    --* expose helper. called before the boot snapshot so lane 11 sees the final state.
    local function install_api()
        if not CFG.expose then
            STATES.expose_state = 0
            return false, "expose-disabled"
        end
        if STATES.boot_done then
            --* post-boot install must not move the holder lane 11 verified.
            return false, "post-boot"
        end
        local ok = false
        if _type(_global) == "table" then
            ok = _pcall(function() _rawset(_global, "__WRAITH", API) end)
            if ok then EXPOSE_HOLDER = _global end
        end
        if not ok and ENV ~= nil and not _rawequal(ENV, _global) then
            ok = _pcall(function() _rawset(ENV, "__WRAITH", API) end)
            if ok then EXPOSE_HOLDER = ENV end
        end
        if ok then
            STATES.expose_state = 1
        else
            STATES.expose_state = 2
        end
        return ok
    end

    --* honeypot commands. no legitimate loader has a reason to call these.
    local HONEYPOT = freeze({
        disable = true,
        bypass = true,
        bypass_all = true,
        unhook = true,
        detach = true,
        patch = true,
        unload = true,
        dump = true,
        reveal = true,
        keydump = true,
        crack = true,
        reset = true,
        selfdestruct = true,
        kill = true,
        shutdown = true,
        remove = true,
        spoof = true,
    })

    local function Invoke(command, ...)
        if STATES.dead then return false, "dead" end
        if _type(command) == "string" and HONEYPOT[command] == true then
            die("honeypot")
            return false, "honeypot"
        end
        if command == "stats" then return stats() end
        if command == "arm" then return arm() end
        if command == "guard" then return guard(...) end
        if command == "sweep" then return sweep() end
        if command == "key" then return current_key() end
        if command == "page" then return page_key(...) end
        if command == "fragments" or command == "gate" then return fragments() end
        if command == "vectors" then return vector_names() end
        if command == "fingerprint" then return fingerprint() end
        if command == "fingerprint_source" then return serialize_fingerprint() end
        if command == "challenge" then return challenge(...) end
        if command == "ready" then return STATES.armed == true end
        if command == "lag" then return run_lag(...) end
        if command == "scan" then
            return { signatures = sig_lane(), globals = global_scan() }
        end
        if command == "annihilate" then return die("invoke") end
        return false, "unknown command"
    end

    --* API methods are assigned before freeze so lane 11 can compare the table.
    API.version = VERSION
    API.magic = WRAITH_MAGIC
    API.target = TARGET
    API.arm = arm
    API.guard = guard
    API.wrap = wrap
    API.sweep = sweep
    API.key = current_key
    API.page_key = page_key
    API.challenge = challenge
    API.fragments = fragments
    API.gate = fragments
    API.stats = stats
    API.vectors = vector_names
    API.fingerprint = fingerprint
    API.fingerprint_source = serialize_fingerprint
    API.lag = run_lag
    API.Invoke = Invoke
    API.scan = function()
        return { signatures = sig_lane(), globals = global_scan() }
    end
    API.annihilate = function(reason) return die(reason or "manual") end
    API.die = API.annihilate
    API.install = function() return install_api() end
    API.ready = function()
        return STATES.armed == true and STATES.strikes == 0 and not STATES.poisoned and not STATES.config_bad
    end

    freeze(API)

    --* install before the boot snapshot, then capture every self closure and env.
    if CFG.expose then
        install_api()
    end

    SELF_FNS = {
        { "new", new },
        { "lane_refs", lane_refs },
        { "lane_sentinel", lane_sentinel },
        { "lane_env", lane_env },
        { "lane_string_mt", lane_string_mt },
        { "lane_canary", lane_canary },
        { "lane_canary2", lane_canary2 },
        { "lane_probe", lane_probe },
        { "collect_layout", collect_layout },
        { "lane_layout", lane_layout },
        { "lane_self", lane_self },
        { "lane_freeze", lane_freeze },
        { "lane_expose", lane_expose },
        { "compute_lanes", compute_lanes },
        { "probe_trace", probe_trace },
        { "treadmill", treadmill },
        { "run_lag", run_lag },
        { "rung_oom", rung_oom },
        { "rung_heap", rung_heap },
        { "rung_stack", rung_stack },
        { "rung_cstack", rung_cstack },
        { "run_ladder", run_ladder },
        { "die", die },
        { "sweep", sweep },
        { "guard", guard },
        { "arm", arm },
        { "start_watchdog", start_watchdog },
        { "current_key", current_key },
        { "page_key", page_key },
        { "fingerprint", fingerprint },
        { "stats", stats },
        { "Invoke", Invoke },
        { "tail_probe", tail_probe },
    }

    SELF_ENV_READY = _getfenv ~= nil
    if SELF_ENV_READY then
        for i = 1, #SELF_FNS do
            local ok, env = _pcall(_getfenv, SELF_FNS[i][2])
            if ok and _type(env) == "table" then
                SELF_ENVS[i] = env
            end
        end
    end

    freeze(SELF_FNS)
    freeze(SELF_ENVS)

    --* expected fingerprint. build profile with no fingerprint is a build error,
    --* not a runtime tamper, so it poisons quietly and never touches the ladder.
    local EXPECTED = nil
    if CFG.profile == "build" then
        if _type(CFG.expected) == "table"
            and CFG.expected.format == FORMAT
            and _type(CFG.expected.key) == "number" then
            EXPECTED = {
                format = CFG.expected.format,
                key = u32(CFG.expected.key),
            }
            freeze(EXPECTED)
        else
            STATES.config_bad = true
        end
    end

    BOOT_FRAGS = compute_lanes()
    STATES.boot_key = compute_key(BOOT_FRAGS)
    STATES.current_key = STATES.boot_key
    STATES.expected_key = EXPECTED and EXPECTED.key or STATES.boot_key
    STATES.boot_done = true

    if CFG.debug_log then
        log("boot", format_hex(STATES.boot_key), format_hex(STATES.expected_key), #REFS, #SELF_FNS)
    end

    if CFG.auto_arm then
        arm()
    end

    return API
end

Wraith.new = new

function Wraith.fingerprint(opts)
    local o = clone_shallow(opts or {})
    o.profile = "session"
    o.auto_arm = false
    o.mode = "poison"
    o.watchdog = false
    local guard = new(o)
    return guard.fingerprint()
end

function Wraith.fingerprint_source(opts)
    local o = clone_shallow(opts or {})
    o.profile = "session"
    o.auto_arm = false
    o.mode = "poison"
    o.watchdog = false
    local guard = new(o)
    return guard.fingerprint_source()
end

function Wraith.install(guard)
    if _type(guard) ~= "table" then return false end
    if _type(_global) == "table" then
        local ok = _pcall(function() _rawset(_global, "__WRAITH", guard) end)
        if ok then return true end
    end
    if _getfenv ~= nil then
        local ok, env = _pcall(_getfenv, 0)
        if ok and _type(env) == "table" then
            local ok2 = _pcall(function() _rawset(env, "__WRAITH", guard) end)
            if ok2 then return true end
        end
    end
    return false
end

--* tail probe. defined after every internal function, so any edit above this
--* line shifts its source line and breaks the layout lane. captured by SELF_FNS.
tail_probe = function()
    return WRAITH_MAGIC
end

if ENTRY_MODE == "module" then
    return Wraith
end

local __guard = Wraith.new(PRELUDE_CONFIG)
Wraith.install(__guard)
__guard.arm()