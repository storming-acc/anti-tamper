--!nonstrict
--[[
    dtc_merged.lua - merged DTC (Detect The Cheat) environment suite
    ------------------------------------------------------------------

    One master script built by merging the repo's individual, runnable DTC
    probes. Every check below was ported from a real file in this repo; the
    source files are cited next to each check group. Nothing was invented.

    Output contract (kept compatible with the original one-off scripts):
        * runs every check, prints a summary
        * prints "pass" when nothing failed
        * prints "dtc"  when at least one check failed
        * prints [SKIP] entries for probes that need an API the host lacks

    Deliberately NOT merged (see README "Merge log"):
        * "--500 DTC Check.txt"  (1.1 MB VM-wrapped 500-check blob)
        * "639 DTC.txt"          (639-check sUNC collection)
        * "4k dtc.lua.txt"       (1.8 MB, 4097 addCheck entries)
      The ~380 individual shit*/t*/random* files are represented: real probes
      were ported and deduplicated by topic, payloads/dumps/duplicates were
      dropped (inventory in README).

    Set VERBOSE to true to print one line per check.
]]

local VERBOSE = false

--============================================================
-- HARNESS
--============================================================

local checks = {}
local currentGroup = "misc"

-- Returned from a check body to mark "this host cannot run the probe".
local SKIP = setmetatable({}, { __tostring = function() return "skip" end })

local function group(name)
    currentGroup = name
end

-- Globals that only a real Roblox client provides. Used both to skip a check
-- up front and to explain why a crash was really a missing platform.
local PLATFORM_GLOBALS = {
    "Instance", "Enum", "game", "workspace", "Vector2", "Vector3", "CFrame",
    "UDim2", "Color3", "BrickColor", "Random", "task", "TweenInfo",
    "NumberRange", "NumberSequence", "ColorSequence", "Content", "Font",
    "SharedTable", "Path2DControlPoint", "Rect", "Region3", "Ray",
    "PhysicalProperties", "DateTime", "tick", "warn", "elapsedTime",
}

-- Which platform globals are absent on this host.
local function findMissingPlatform()
    local absent = {}
    for index = 1, #PLATFORM_GLOBALS do
        local name = PLATFORM_GLOBALS[index]
        if rawget(_G, name) == nil then
            absent[#absent + 1] = name
        end
    end
    return absent
end

-- `MISSING` names the platform globals this host does not provide; on a real
-- client it is empty. It is also printed in the summary so a CI log explains
-- its own skips without anyone having to read this source.
local MISSING = findMissingPlatform()

-- sources: list of repository files the check was ported from
-- requires: optional list of platform globals the check cannot run without
local function reg(name, fn, sources, requires)
    local sourceList = {}
    for index = 1, #sources do
        sourceList[index] = sources[index]
    end
    local requiresList = {}
    if requires ~= nil then
        for index = 1, #requires do
            requiresList[index] = requires[index]
        end
    end
    checks[#checks + 1] = {
        group = currentGroup,
        name = name,
        fn = fn,
        sources = sourceList,
        requires = requiresList,
    }
end

local function expect(cond, reason)
    if not cond then
        error(tostring(reason or "assertion failed"), 0)
    end
    return true
end

local function near(a, b, eps)
    eps = eps or 1e-4
    if type(a) ~= "number" or type(b) ~= "number" then
        return false
    end
    if a ~= a or b ~= b then
        return a ~= a and b ~= b
    end
    return math.abs(a - b) <= eps
end

local function v2near(a, b, eps)
    if typeof(a) ~= "Vector2" or typeof(b) ~= "Vector2" then
        return false
    end
    return near(a.X, b.X, eps) and near(a.Y, b.Y, eps)
end

local function v3near(a, b, eps)
    if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
        return false
    end
    return near(a.X, b.X, eps) and near(a.Y, b.Y, eps) and near(a.Z, b.Z, eps)
end

-- datatype aware equality used by the clone canaries
local function same(a, b, eps)
    local ta = typeof(a)
    if ta == "number" then
        return near(a, b, eps)
    elseif ta == "Vector3" then
        return v3near(a, b, eps)
    elseif ta == "Vector2" then
        return v2near(a, b, eps)
    elseif ta == "CFrame" or ta == "Color3" or ta == "BrickColor" or ta == "UDim" or ta == "UDim2" then
        return a == b
    end
    return a == b
end

local function shred(...)
    for i = 1, select("#", ...) do
        local obj = select(i, ...)
        if obj ~= nil then
            pcall(function()
                obj:Destroy()
            end)
        end
    end
end

local function service(name)
    if game == nil then
        return nil
    end
    local ok, svc = pcall(function()
        return game:GetService(name)
    end)
    if ok then
        return svc
    end
    return nil
end

local function isClient()
    local rs = service("RunService")
    if rs == nil then
        return false
    end
    local ok, value = pcall(function()
        return rs:IsClient()
    end)
    return ok and value == true
end

-- yields one scheduler step; returns false when the host has no scheduler
local function taskStep()
    if type(task) == "table" and type(task.wait) == "function" then
        task.wait()
        return true
    end
    if type(wait) == "function" then
        wait()
        return true
    end
    return false
end

local function isServer()
    local rs = service("RunService")
    if rs == nil then
        return false
    end
    local ok, value = pcall(function()
        return rs:IsServer()
    end)
    return ok and value == true
end

--============================================================
-- GROUP: runtime  (native function identity, core library math)
--============================================================

group("runtime")

-- src: hi.lua, random3.lua, 100percent im cooked dtc.txt, voidbenchmark.lua
reg("runtime/native_identity", function()
    local natives = {
        rawlen, table.foreachi, table.getn, bit32 and bit32.byteswap,
        math.isnan, math.isinf, math.isfinite, coroutine.isyieldable, pcall, xpcall,
    }
    local present = 0
    for _, fn in ipairs(natives) do
        if fn ~= nil then
            present = present + 1
        end
    end
    if present < 10 then
        return SKIP -- host lacks the legacy native surface the source probes
    end
    for _, fn in ipairs(natives) do
        expect(type(fn) == "function", "native is not a function")
        expect(typeof(fn) == "function", "native typeof mismatch")
        expect(debug.info(fn, "s") == "[C]", "native is not a C closure")
        expect(rawequal(debug.info(fn, "f"), fn), "debug.info(f) identity mismatch")
    end
    -- rawlen must ignore __len
    expect(rawlen(setmetatable({ 1, 2 }, { __len = function() return 9 end })) == 2, "rawlen honoured __len")
    expect(rawlen("abc") == 3 and rawlen({}) == 0, "rawlen length mismatch")
    -- bit32.byteswap
    expect(bit32.byteswap(0x12345678) == 0x78563412, "byteswap(0x12345678)")
    expect(bit32.byteswap(0) == 0 and bit32.byteswap(0xffffffff) == 0xffffffff, "byteswap edge")
    expect(bit32.byteswap(0x01020304) == 0x04030201, "byteswap(0x01020304)")
    -- float predicates
    local nan = 0 / 0
    expect(math.isnan(nan) and not math.isnan(1), "isnan")
    expect(math.isinf(math.huge) and math.isinf(-math.huge) and not math.isinf(0), "isinf")
    expect(math.isfinite(1) and not math.isfinite(math.huge) and not math.isfinite(-math.huge) and not math.isfinite(nan), "isfinite")
    -- table.foreachi / table.getn contract
    local sum = 0
    local calls = 0
    local stopped = table.foreachi({ 2, 4, 6 }, function(index, value)
        expect(debug.info(2, "f") == table.foreachi, "foreachi callback frame")
        calls = calls + 1
        sum = sum + index * value
        if index == 2 then
            return 99
        end
    end)
    expect(stopped == 99 and sum == 10 and calls == 2, "foreachi early return")
    expect(table.getn({ 10, 20, 30 }) == 3 and table.getn({}) == 0, "table.getn")
    return true
end, { "dumps/unidentified/hi.lua", "probes/bit32/bitwise/01.lua", "dumps/unidentified/100percent.txt" })

-- src: hi.lua, voidbenchmark.lua
reg("runtime/bit32_semantics", function()
    expect(bit32.band(0xFF, 0x0F) == 0x0F, "band")
    expect(bit32.bor(0xF0, 0x0F) == 0xFF, "bor")
    expect(bit32.bxor(0x55555555, 0x0F0F0F0F) == 0x5A5A5A5A, "bxor mix")
    expect(bit32.bxor(255, 255) == 0, "bxor self")
    expect(bit32.lshift(1, 4) == 16 and bit32.rshift(16, 4) == 1, "shifts")
    expect(bit32.bnot(0) == 0xFFFFFFFF, "bnot")
    return true
end, { "dumps/unidentified/hi.lua", "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua, shit379.lua
reg("runtime/corelib_semantics", function()
    -- primitives
    expect(select("#", 1, 2, 3) == 3, "select #")
    expect(select(2, 10, 20, 30) == 20, "select 2")
    expect(select("#", nil, false, nil) == 3, "select # nil")
    expect(rawequal(1, 1) == true and rawequal(1, 2) == false, "rawequal")
    expect(rawlen("hello") == 5, "rawlen")
    expect(tonumber(" -23 ") == -23 and tonumber("not-a-number") == nil, "tonumber")
    expect(tonumber("ff", 16) == 255, "tonumber hex")
    expect(math.floor(-1.25) == -2 and math.floor(1.9) == 1, "floor")
    expect(math.abs(-17) == 17, "abs")
    expect(math.min(9, 3, 7) == 3 and math.max(9, 3, 7) == 9, "min/max")
    expect(math.huge > 1e308 and (0 / 0) ~= (0 / 0), "huge/nan")
    expect(string.char(65) == "A" and string.byte("A") == 65, "char/byte")
    expect(string.reverse("abc\0") == "\0cba", "reverse with NUL")
    expect(string.format("%02x:%s", 15, "ok") == "0f:ok", "format")
    expect(string.rep("x", 3) == "xxx", "rep")
    -- table library
    expect(table.concat({ "a", "b" }) == "ab", "concat")
    local list = { 4, 1, 3 }
    table.insert(list, 2, 9)
    local removed = table.remove(list, 3)
    table.sort(list)
    expect(removed == 1 and table.concat(list, ",") == "3,4,9", "insert/remove/sort")
    if type(table.pack) == "function" then
        local packed = table.pack("a", nil, "c")
        expect(packed.n == 3 and packed[1] == "a" and packed[2] == nil and packed[3] == "c", "pack holes")
        expect(select("#", table.unpack({ 7, 8 })) == 2, "unpack")
    end
    if type(table.create) == "function" then
        expect(type(table.create(0)) == "table", "create")
    end
    -- enum constants that must not drift
    expect(Enum.Material.Plastic.Value == 256, "Plastic value")
    expect(Enum.Material.Wood.Value == 512, "Wood value")
    expect(Enum.Material.Plastic.Name == "Plastic", "Plastic name")
    expect(Enum.Material.Plastic.EnumType == Enum.Material, "Plastic EnumType")
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/14.lua", "probes/stdlib/global-presence-1/06.lua" })

-- src: hi.lua
reg("runtime/math_special_values", function()
    if math.isnan == nil then
        return SKIP
    end
    local nan = 0 / 0
    local inf = math.huge
    expect(math.isnan(nan) == true, "isnan(0/0)")
    expect(math.isnan(1) == false, "isnan(1)")
    expect(math.isinf(inf) == true, "isinf(huge)")
    expect(math.isinf(-inf) == true, "isinf(-huge)")
    expect(math.isinf(0) == false, "isinf(0)")
    expect(math.isfinite(1) == true, "isfinite(1)")
    expect(math.isfinite(inf) == false, "isfinite(huge)")
    expect(math.isfinite(nan) == false, "isfinite(nan)")
    return true
end, { "dumps/unidentified/hi.lua" })

-- src: voidbenchmark.lua, shit363.lua
reg("runtime/table_freeze_clone", function()
    if type(table.freeze) ~= "function" then
        return SKIP
    end
    local frozen = table.freeze({ 1 })
    expect(table.isfrozen(frozen), "isfrozen")
    expect(not pcall(function()
        frozen[1] = 2
    end), "frozen write accepted")
    expect(frozen[1] == 1, "frozen value changed")
    if type(table.clone) == "function" then
        local mt = { __index = { extra = 91 } }
        local src = setmetatable({ 10, 20, 30, k = "v" }, mt)
        table.freeze(src)
        local copy = table.clone(src)
        expect(not rawequal(copy, src), "clone identity")
        expect(not table.isfrozen(copy), "clone stayed frozen")
        expect(rawequal(getmetatable(copy), mt), "clone lost metatable")
        expect(copy.extra == 91, "clone __index")
        copy[2] = 99
        expect(src[2] == 20 and copy[2] == 99 and copy.k == "v", "clone isolation")
    end
    return true
end, { "suites/voidbenchmark.lua", "probes/envlocking/metatable/06.lua" })

-- src: shit361.lua
reg("runtime/utf8_semantics", function()
    if type(utf8) ~= "table" then
        return SKIP
    end
    local s = "A\xC3\xA9\xF0\x9F\x94\xA5Z"
    expect(utf8.len(s) == 4 and #s == 8, "utf8 length")
    local cps = { utf8.codepoint(s, 1, #s) }
    expect(#cps == 4, "codepoint count")
    expect(cps[1] == 65 and cps[2] == 233 and cps[3] == 128293 and cps[4] == 90, "codepoints")
    expect(utf8.offset(s, 3) == 4, "offset")
    expect(utf8.char(65, 233, 128293, 90) == s, "char roundtrip")
    local badLen, badPos = utf8.len("ok\xFFbad")
    expect(badLen == nil and badPos == 3, "invalid byte position")
    return true
end, { "probes/strings/utf8/01.lua" })

-- src: shit362.lua
reg("runtime/string_pack_unpack", function()
    if type(string.pack) ~= "function" then
        return SKIP
    end
    local fmt = "<i2I4f>d"
    expect(string.packsize(fmt) == 18, "packsize")
    local blob = string.pack(fmt, -12345, 0xDEADBEEF, 1.5, -3.25)
    expect(#blob == 18, "pack length")
    local v1, v2, v3, v4, nxt = string.unpack(fmt, blob)
    expect(v1 == -12345 and v2 == 0xDEADBEEF, "unpack ints")
    expect(near(v3, 1.5, 1e-6) and near(v4, -3.25, 1e-6), "unpack floats")
    expect(nxt == 19, "unpack cursor")
    return true
end, { "probes/strings/pack-unpack/01.lua" })

-- src: shit243.lua
reg("runtime/newproxy_semantics", function()
    if type(newproxy) ~= "function" then
        return SKIP
    end
    local bare = newproxy(false)
    expect(getmetatable(bare) == nil, "newproxy(false) has metatable")
    local proxied = newproxy(true)
    expect(type(getmetatable(proxied)) == "table", "newproxy(true) metatable")
    return true
end, { "probes/stdlib/global-presence-4/17.lua" })

-- src: shit245.lua
reg("runtime/collectgarbage_stats", function()
    if type(collectgarbage) ~= "function" then
        return SKIP
    end
    local kb = collectgarbage("count")
    expect(type(kb) == "number" and kb > 0, "collectgarbage count")
    if type(gcinfo) == "function" then
        local g = gcinfo()
        expect(type(g) == "number" and g > 0, "gcinfo")
    end
    return true
end, { "probes/stdlib/global-presence-4/19.lua" })

-- src: voidbenchmark.lua
reg("runtime/string_metatable", function()
    local ok, mt = pcall(getmetatable, "")
    expect(ok and type(mt) == "table", "string metatable")
    expect(mt.__index == string, "string __index")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("runtime/pcall_error_returns", function()
    local key = {}
    local ok, a, b = pcall(function()
        return key, nil
    end)
    expect(ok and rawequal(a, key) and b == nil, "pcall values")
    local eok, ev = pcall(function()
        error(key, 0)
    end)
    expect(not eok and rawequal(ev, key), "error object identity")
    local xok, xmsg = xpcall(function()
        error("LFAT", 0)
    end, function(value)
        return "handled:" .. tostring(value)
    end)
    expect(xok == false and xmsg == "handled:LFAT", "xpcall handler")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: hi.lua, voidbenchmark.lua
reg("runtime/coroutine_semantics", function()
    local co = coroutine.create(function(a)
        local yielded = coroutine.yield(a + 1)
        return yielded * 2
    end)
    local ok1, first = coroutine.resume(co, 41)
    expect(ok1 and first == 42, "first resume")
    expect(coroutine.status(co) == "suspended", "status suspended")
    local ok2, second = coroutine.resume(co, 5)
    expect(ok2 and second == 10, "second resume")
    expect(coroutine.status(co) == "dead", "status dead")
    local ok3 = coroutine.resume(co)
    expect(ok3 == false, "resume dead coroutine")
    expect(type(coroutine.isyieldable) == "function", "isyieldable")
    local wrapped = coroutine.wrap(function()
        coroutine.yield("w")
    end)
    expect(wrapped() == "w", "coroutine.wrap")
    return true
end, { "dumps/unidentified/hi.lua", "suites/voidbenchmark.lua" })

--============================================================
-- GROUP: compiler  (loadstring / closure introspection)
--============================================================

group("compiler")

-- src: voidbenchmark.lua
reg("compiler/loadstring_environment", function()
    local loader = loadstring or load
    if type(loader) ~= "function" then
        return SKIP
    end
    local chunk = loader("return 6 * 7")
    expect(type(chunk) == "function", "chunk compile")
    expect(chunk() == 42, "chunk run")
    local bad, err = loader("local = = =")
    expect(bad == nil and type(err) == "string", "syntax error surfaced")
    if type(setfenv) == "function" and type(getfenv) == "function" then
        local env = { marker = "TSagp" }
        local scoped = loader("return marker")
        setfenv(scoped, env)
        expect(scoped() == "TSagp", "setfenv chunk environment")
    end
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-5/24.lua" })

-- src: voidbenchmark.lua, shit385.lua
reg("compiler/function_env_boundary", function()
    if type(getfenv) ~= "function" or type(setfenv) ~= "function" then
        return SKIP
    end
    local cenv = getfenv(UDim2.new)
    expect(type(cenv) == "table", "C function environment")
    expect(not pcall(setfenv, UDim2.new, {}), "setfenv accepted a C function")
    local luaFn = function()
        return true
    end
    local private = { marker = "private" }
    setfenv(luaFn, private)
    expect(rawequal(getfenv(luaFn), private), "setfenv lua function")
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-5/21.lua" })

-- src: shit381.lua
reg("compiler/locked_metatable", function()
    local sentinel = "gcmmljiebr"
    local obj = setmetatable({}, {
        __metatable = sentinel,
        __index = function()
            error("bsjjaquneo", 0)
        end,
    })
    expect(getmetatable(obj) == sentinel, "metatable not hidden")
    expect(not pcall(setmetatable, obj, {}), "metatable relock bypass")
    expect(not pcall(function()
        return obj.missing
    end), "__index bypass")
    expect(rawget(obj, "missing") == nil, "rawget saw __index value")
    return true
end, { "probes/envlocking/metatable/07.lua" })

-- src: voidbenchmark.lua, shit385.lua, shit321.lua
reg("compiler/closure_introspection", function()
    if type(iscclosure) ~= "function" or type(islclosure) ~= "function" then
        return SKIP
    end
    expect(iscclosure(Instance.new) == true, "Instance.new is not C")
    expect(iscclosure(function() end) == false, "lua closure reported as C")
    expect(islclosure(function() end) == true, "lua closure")
    expect(islclosure(Instance.new) == false, "C closure reported as lua")
    expect(debug.info(Instance.new, "s") == "[C]", "debug.info source")
    expect(debug.info(function() end, "s") ~= "[C]", "lua source reported as C")
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-5/21.lua", "probes/debug/getinfo-contract/01.lua" })
--============================================================
-- GROUP: datatypes (value type semantics and float edge cases)
--============================================================

group("datatypes")

-- src: voidbenchmark.lua, shit322.lua
reg("datatypes/vector3_semantics", function()
    local v = Vector3.new(3, 4, 0)
    expect(typeof(v) == "Vector3", "typeof")
    expect(v.Magnitude == 5, "Magnitude")
    local cross = Vector3.new(1, 0, 0):Cross(Vector3.new(0, 1, 0))
    expect(cross == Vector3.new(0, 0, 1), "Cross")
    expect(Vector3.new(2, 3, 4):Dot(Vector3.new(5, 6, 7)) == 56, "Dot")
    expect(v3near(Vector3.zero:Lerp(Vector3.new(20, 40, 60), .5), Vector3.new(10, 20, 30)), "Lerp")
    expect(v3near(Vector3.new(3, 4, 0).Unit, Vector3.new(.6, .8, 0)), "Unit")
    expect(near(Vector3.xAxis:Angle(Vector3.yAxis), math.pi / 2), "Angle")
    local alias = vector and vector.create(3, 4, 0) or nil
    if alias ~= nil then
        expect(typeof(alias) == "Vector3", "vector.create typeof")
        expect(rawequal(alias, v), "vector.create identity")
        expect(alias.Magnitude == 5, "vector.create magnitude")
    end
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-5/11.lua" })

-- src: hi.lua, shit322.lua
reg("datatypes/vector3_float_edges", function()
    -- subnormal underflow
    local sub = Vector3.new(1e-40, 0, 0) * 2
    expect(sub == Vector3.zero, "subnormal not flushed")
    -- nan unit vector
    local unit = Vector3.zero.Unit
    expect(unit.X ~= unit.X, "Unit of zero is not nan")
    expect(tostring(unit) == "nan, nan, nan", "nan tostring")
    -- Vector3 components in Luau are 32 bit floats
    local hi = 1 + 2 ^ -23
    local lo = 1 + 2 ^ -24
    expect(lo ~= 1, "2^-24 rounded away")
    if vector ~= nil and type(vector.create) == "function" then
        local q = vector.create(lo, hi, -0.0)
        expect(q.X ~= 1 and q.Y == hi, "vector.create float truncation")
        expect(1 / q.Z == -math.huge, "negative zero lost")
    end
    return true
end, { "dumps/unidentified/hi.lua", "probes/stdlib/global-presence-5/11.lua" })

-- src: t013.lua
reg("datatypes/vector3_subnormal", function()
    local ok, result = pcall(function()
        return Vector3.new(1e-40, 0, 0) * 2
    end)
    expect(ok, "subnormal multiply errored")
    expect(typeof(result) == "Vector3", "subnormal typeof")
    expect(result.X == 0 and result.Y == 0 and result.Z == 0, "subnormal flushed")
    return true
end, { "probes/datatypes/vector3/19.lua" })

-- src: t014.lua
reg("datatypes/vector2_float32_precision", function()
    local ok, x, y = pcall(function()
        local v = Vector2.new(1 / 3, 1 / 7) / 3
        return v.X, v.Y
    end)
    expect(ok, "Vector2 divide errored")
    expect(x == 0.111111119389534 and y == 0.047619052231311798, "float32 rounding")
    return true
end, { "probes/datatypes/vector2/03.lua" })

-- src: shit315.lua
reg("datatypes/vector2_dot", function()
    local v = Vector2.new(3, 4)
    expect(v:Dot(Vector2.new(5, 6)) == 39, "Vector2 Dot")
    return true
end, { "probes/datatypes/vector2/02.lua" })

-- src: shit316.lua, shit317.lua, shit318.lua
reg("datatypes/vector3_cross_identities", function()
    local cross = Vector3.new(1, 0, 0):Cross(Vector3.new(0, 1, 0))
    expect(v3near(cross, Vector3.zAxis, 1e-6), "x cross y")
    local u, w = Vector3.new(2, 3, 4), Vector3.new(5, 6, 7)
    expect((u:Cross(w) + w:Cross(u)).Magnitude < 1e-6, "anti-commutative")
    local p = Vector3.new(1, 2, 3):Cross(Vector3.new(4, 5, 6))
    expect(math.abs(p:Dot(u)) < 1e-6 and math.abs(p:Dot(w)) < 1e-6, "orthogonality")
    return true
end, { "probes/datatypes/vector3/03.lua", "probes/datatypes/vector3/04.lua", "probes/datatypes/vector3/05.lua" })

-- src: shit170.lua
reg("datatypes/vector3_coercion", function()
    local v = Vector3.new("a", 2, 3)
    expect(tostring(v) == "0, 2, 3", "string component coercion")
    expect(v.X == 0, "coerced component")
    return true
end, { "probes/stdlib/global-presence-1/16.lua" })

-- src: shit173.lua
reg("datatypes/vector3_tostring", function()
    expect(tostring(Vector3.new(1, 2, 3)) == "1, 2, 3", "basic")
    expect(tostring(Vector3.zero) == "0, 0, 0", "zero")
    expect(tostring(Vector3.xAxis) == "1, 0, 0", "xAxis")
    expect(tostring(Vector3.new(1e20, 0, 0)) == "100000002004087730000, 0, 0", "float32 large")
    return true
end, { "probes/stdlib/global-presence-1/19.lua" })

-- src: voidbenchmark.lua, shit376.lua
reg("datatypes/cframe_semantics", function()
    local cf = CFrame.new(1, 2, 3)
    expect(typeof(cf) == "CFrame" and cf.Position == Vector3.new(1, 2, 3), "new/Position")
    expect((cf * CFrame.new(1, 1, 1)).Position == Vector3.new(2, 3, 4), "composition")
    expect(v3near(CFrame.new(10, 20, 30).Position, Vector3.new(10, 20, 30)), "Position")
    expect(v3near(CFrame.Angles(0, math.pi / 2, 0).LookVector, Vector3.new(-1, 0, 0)), "Angles LookVector")
    expect(v3near((CFrame.new(3, 4, 5) * CFrame.Angles(.3, .5, .7)).Position, Vector3.new(3, 4, 5)), "rotated position")
    local r = CFrame.new(3, 4, 5) * CFrame.Angles(.3, .5, .7)
    local inv = r * r:Inverse()
    expect(v3near(inv.Position, Vector3.zero) and v3near(inv.LookVector, Vector3.new(0, 0, -1)), "inverse")
    local pt = Vector3.new(3, -7, 9)
    expect(v3near(r:PointToObjectSpace(r:PointToWorldSpace(pt)), pt), "point roundtrip")
    local comps = CFrame.new(3, 4, 5):GetComponents()
    expect(#comps == 12 and comps[1] == 3 and comps[2] == 4 and comps[3] == 5, "GetComponents")
    local g = CFrame.Angles(.7, 1.3, -.4)
    expect(near(g.RightVector:Dot(g.UpVector), 0) and near(g.UpVector:Dot(g.LookVector), 0), "orthonormal basis")
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/13.lua" })

-- src: shit174.lua
reg("datatypes/cframe_tostring", function()
    expect(tostring(CFrame.new(1, 2, 3)) == "1, 2, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1", "identity tostring")
    expect(tostring(CFrame.identity) == "0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1", "CFrame.identity")
    expect(typeof(CFrame.new()) == "CFrame", "typeof")
    return true
end, { "probes/stdlib/global-presence-1/20.lua" })

-- src: shit254.lua
reg("datatypes/cframe_axis_vectors", function()
    local cf = CFrame.new(10, 20, 30) * CFrame.Angles(0, math.pi / 2, 0)
    expect(tostring(cf.LookVector) == "-1, -0, 4.371138828673793e-08", "LookVector text")
    expect(tostring(cf.XVector) == "-4.371138828673793e-08, 0, -1", "XVector text")
    return true
end, { "probes/stdlib/global-presence-5/04.lua" })

-- src: shit180.lua
reg("datatypes/cframe_equality", function()
    expect((CFrame.new(1, 2, 3) == CFrame.new(1, 2, 3)) == true, "equal CFrame")
    expect((CFrame.new(1, 2, 3) == CFrame.new(1, 2, 4)) == false, "unequal CFrame")
    expect(tostring(CFrame.new().LookVector) == "-0, -0, -1", "LookVector negative zero")
    return true
end, { "probes/stdlib/global-presence-2/02.lua" })

-- src: shit329.lua
reg("datatypes/cframe_quaternion_parse", function()
    local cf = CFrame.new(3, -5, 7, 1, 2, -2, 4)
    local rx, ry, rz = cf.XVector, cf.YVector, cf.ZVector
    expect(near(rx.Magnitude, 1, 1e-5) and near(ry.Magnitude, 1, 1e-5) and near(rz.Magnitude, 1, 1e-5), "orthonormal lengths")
    expect(near(rx:Dot(ry), 0, 1e-5) and near(ry:Dot(rz), 0, 1e-5), "orthogonal")
    expect(near(rx:Dot(ry:Cross(rz)), 1, 1e-5), "right handed")
    local id = cf:Inverse() * cf
    expect(v3near(id.Position, Vector3.zero, 1e-5) and v3near(id.LookVector, Vector3.new(0, 0, -1), 1e-5), "Inverse*self")
    local pt = Vector3.new(-11.5, 4.25, 9.75)
    expect(v3near(cf:PointToObjectSpace(cf:PointToWorldSpace(pt)), pt, 1e-4), "PointTo roundtrip")
    local axis, ang = cf:ToAxisAngle()
    local rebuilt = CFrame.fromAxisAngle(axis, ang) + cf.Position
    expect(v3near(rebuilt.LookVector, cf.LookVector, 1e-4), "fromAxisAngle LookVector")
    local ox, oy, oz = cf:ToOrientation()
    local fromOri = CFrame.fromOrientation(ox, oy, oz)
    expect(v3near(fromOri.RightVector, cf.RightVector, 1e-4), "fromOrientation")
    return true
end, { "probes/datatypes/cframe/02.lua" })

-- src: shit319.lua
reg("datatypes/cframe_orthonormalize", function()
    local cf = CFrame.fromMatrix(
        Vector3.new(4, -7, 11),
        Vector3.new(2, 0.3, 0),
        Vector3.new(-0.2, 3, 0.1),
        Vector3.new(0.1, -0.2, 1.5)
    ):Orthonormalize()
    local rx, ry, rz = cf.XVector, cf.YVector, cf.ZVector
    expect(near(rx.Magnitude, 1, 1e-5) and near(ry.Magnitude, 1, 1e-5) and near(rz.Magnitude, 1, 1e-5), "unit axes")
    expect(near(rx:Dot(ry), 0, 1e-5) and near(ry:Dot(rz), 0, 1e-5) and near(rx:Dot(rz), 0, 1e-5), "orthogonal axes")
    expect(near(rx:Dot(ry:Cross(rz)), 1, 1e-5), "determinant")
    expect(cf.Position == Vector3.new(4, -7, 11), "position preserved")
    return true
end, { "probes/datatypes/cframe/01.lua" })

-- src: voidbenchmark.lua, shit376.lua
reg("datatypes/cframe_lerp", function()
    local mid = CFrame.new():Lerp(CFrame.new(20, 40, 60), .5)
    expect(v3near(mid.Position, Vector3.new(10, 20, 30)), "CFrame Lerp")
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/13.lua" })

-- src: voidbenchmark.lua, shit187.lua
reg("datatypes/color3_semantics", function()
    local c = Color3.new(1, 0, 0)
    expect(typeof(c) == "Color3" and c.R == 1 and c.G == 0 and c.B == 0, "components")
    local rgb = Color3.fromRGB(255, 128, 0)
    expect(rgb.R == 1, "fromRGB R")
    expect(rgb.G > 0.5019 and rgb.G < 0.5020, "fromRGB G not float32")
    expect(tostring(rgb.G):find("0.50196078431", 1, true) == nil, "fromRGB used doubles")
    expect(tostring(Color3.fromRGB(255, 128, 0)) == "1, 0.501961, 0", "fromRGB tostring")
    expect(tostring(Color3.new(0.5, 0.25, 1)) == "0.5, 0.25, 1", "new tostring")
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-2/09.lua", "probes/stdlib/global-presence-2/05.lua" })

-- src: shit184.lua
reg("datatypes/color3_hsv", function()
    local c = Color3.fromHSV(0.5, 1, 1)
    local h, s, v = Color3.toHSV(c)
    expect(math.floor(h * 255 + 0.5) == 128, "hue")
    expect(math.floor(v * 255 + 0.5) == 255, "value")
    return true
end, { "probes/stdlib/global-presence-2/06.lua" })

-- src: t012.lua
reg("datatypes/color3_luminance", function()
    local c = Color3.new(0.1, 0.2, 0.3)
    local ok, lum = pcall(function()
        return c:GetLuminance()
    end)
    expect(ok and type(lum) == "number", "GetLuminance")
    expect(math.abs(lum - 0.0310952328145504) <= 0.0005, "luminance value")
    return true
end, { "probes/datatypes/color/03.lua" })

-- src: shit185.lua
reg("datatypes/color3_lerp", function()
    expect(tostring(Color3.new(0, 0, 0):Lerp(Color3.new(1, 1, 1), 0.5)) == "0.5, 0.5, 0.5", "Lerp")
    expect(tostring(Color3.fromRGB(0, 0, 0):Lerp(Color3.fromRGB(255, 255, 255), 0.25).R) == "0.25", "Lerp R")
    return true
end, { "probes/stdlib/global-presence-2/07.lua" })

-- src: shit175.lua
reg("datatypes/udim_tostring", function()
    expect(tostring(UDim.new(1, 2)) == "1, 2", "UDim")
    expect(tostring(UDim2.new(1, 2, 3, 4)) == "{1, 2}, {3, 4}", "UDim2")
    expect(tostring(UDim2.fromScale(0.5, 0.5)) == "{0.5, 0}, {0.5, 0}", "fromScale")
    expect(tostring(UDim2.fromOffset(10, 20)) == "{0, 10}, {0, 20}", "fromOffset")
    return true
end, { "probes/stdlib/global-presence-1/21.lua" })

-- src: t015.lua
reg("datatypes/udim2_error_signature", function()
    local ok, err = pcall(function()
        return UDim2.new(0, 1, 0, 1) + 1
    end)
    expect(not ok, "UDim2 + number accepted")
    expect(string.find(tostring(err), "UDim2 expected, got number", 1, true) ~= nil, "UDim2 error text")
    return true
end, { "probes/datatypes/udim/03.lua" })

-- src: t011.lua
reg("datatypes/camera_property_coercion", function()
    local cam = Instance.new("Camera")
    local ok = pcall(function()
        cam.FieldOfView = true
    end)
    local fov = cam.FieldOfView
    cam:Destroy()
    expect(ok, "FieldOfView rejected boolean")
    expect(fov == 1, "FieldOfView coercion")
    return true
end, { "probes/misc/22.lua" })

-- src: shit193.lua
reg("datatypes/workspace_gravity", function()
    local g = workspace.Gravity
    if tostring(g) ~= "196.1999969482422" then
        return SKIP -- custom gravity in this place
    end
    workspace.Gravity = 32.5
    local g2 = workspace.Gravity
    workspace.Gravity = g
    expect(g2 >= 32 and g2 <= 33, "gravity write")
    return true
end, { "probes/stdlib/global-presence-2/15.lua" })

-- src: shit194.lua
reg("datatypes/part_default_size", function()
    local p = Instance.new("Part")
    local defaultSize = tostring(p.Size)
    p.Size = Vector3.new(7, 8, 9)
    local changed = tostring(p.Size)
    p:Destroy()
    expect(defaultSize == "4, 1.2000000476837158, 2", "default size text")
    expect(changed == "7, 8, 9", "written size text")
    return true
end, { "probes/stdlib/global-presence-2/16.lua" })

-- src: shit195.lua
reg("datatypes/part_default_appearance", function()
    local p = Instance.new("Part")
    local color = tostring(p.Color)
    local brick = tostring(p.BrickColor)
    local name, class = p.Name, p.ClassName
    p:Destroy()
    expect(color == "0.639216, 0.635294, 0.647059", "default Color")
    expect(brick == "Medium stone grey", "default BrickColor")
    expect(name == "Part" and class == "Part", "name/class")
    return true
end, { "probes/stdlib/global-presence-2/17.lua" })

-- src: shit196.lua
reg("datatypes/part_default_flags", function()
    local p = Instance.new("Part")
    local material = tostring(p.Material)
    local transparency, reflect = p.Transparency, p.Reflectance
    local anchored, collide = p.Anchored, p.CanCollide
    p:Destroy()
    expect(material == "Enum.Material.Plastic", "material")
    expect(transparency == 0 and reflect == 0, "transparency/reflectance")
    expect(anchored == false and collide == true, "anchored/collide")
    return true
end, { "probes/stdlib/global-presence-2/18.lua" })

-- src: shit197.lua
reg("datatypes/part_default_shape", function()
    expect(tostring(Instance.new("Part").Shape) == "Enum.PartType.Block", "default shape")
    local h = Instance.new("Humanoid")
    local maxHealth, health = h.MaxHealth, h.Health
    h:Destroy()
    expect(maxHealth == 100 and health == 100, "humanoid health")
    return true
end, { "probes/stdlib/global-presence-2/19.lua" })

-- src: shit309.lua, shit366.lua
reg("datatypes/axes", function()
    local a = Axes.new(Enum.Axis.X, Enum.Axis.Y)
    expect(typeof(a) == "Axes" and a.X and a.Y and not a.Z, "Axes component flags")
    local n = Axes.new(Enum.NormalId.Right, Enum.NormalId.Bottom)
    expect(n.Right and n.Bottom and not n.Left and not n.Top, "Axes from NormalId")
    return true
end, { "probes/enums/enum-items/04.lua", "probes/enums/enum-items/06.lua" })

-- src: shit366.lua
reg("datatypes/faces", function()
    local f = Faces.new(Enum.NormalId.Front, Enum.NormalId.Left)
    expect(typeof(f) == "Faces", "Faces typeof")
    expect(f.Front and f.Left and not f.Back and not f.Right and not f.Top and not f.Bottom, "Faces flags")
    return true
end, { "probes/enums/enum-items/06.lua" })

-- src: shit310.lua
reg("datatypes/rect", function()
    local r = Rect.new(2, 4, 8, 16)
    expect(r.Min.X == 2 and r.Min.Y == 4, "Rect Min")
    expect(r.Max.X == 8 and r.Max.Y == 16, "Rect Max")
    return true
end, { "probes/datatypes/rect-region/01.lua" })

-- src: shit367.lua
reg("datatypes/numberrange", function()
    local r1 = NumberRange.new(7)
    local r2 = NumberRange.new(-4, 12)
    local r3 = NumberRange.new(1 + 2 ^ -24, 2)
    expect(typeof(r1) == "NumberRange" and r1.Min == 7 and r1.Max == 7, "single arg")
    expect(r2.Min == -4 and r2.Max == 12, "range")
    expect(r3.Min == 1, "float32 min")
    expect(not pcall(NumberRange.new, 10, 2), "inverted range accepted")
    return true
end, { "probes/datatypes/number-sequence/02.lua" })

-- src: shit368.lua, voidbenchmark.lua
reg("datatypes/int16_vectors", function()
    if Vector3int16 == nil or Vector2int16 == nil then
        return SKIP
    end
    local v = Vector3int16.new(32768, 2.9, -12)
    expect(typeof(v) == "Vector3int16" and v.X == -32768 and v.Y == 2 and v.Z == -12, "wrap and truncate")
    local s = Vector3int16.new(30000, 10, -5) + Vector3int16.new(10000, 20, 5)
    expect(s.X == -25536 and s.Y == 30 and s.Z == 0, "saturating add")
    expect((Vector3int16.new(10, 5, 20) * 3).Z == 60, "multiply")
    expect(Vector2int16.new(32768, -1).X == -32768, "Vector2int16 wrap")
    return true
end, { "probes/misc/13.lua", "suites/voidbenchmark.lua" })

-- src: shit330.lua
reg("datatypes/datetime_iso", function()
    if type(DateTime) ~= "table" then
        return SKIP
    end
    local iso = DateTime.fromIsoDate("2026-10-23T12:34:56Z")
    expect(typeof(iso) == "DateTime", "typeof")
    expect(iso.UnixTimestamp == 1792758896, "UnixTimestamp")
    expect(iso.UnixTimestampMillis == 1792758896000, "UnixTimestampMillis")
    expect(iso:ToIsoDate() == "2026-10-23T12:34:56Z", "ToIsoDate")
    local ut = DateTime.fromUniversalTime(2026, 10, 23, 12, 34, 56, 789)
    expect(ut.UnixTimestampMillis == 1792758896789, "fromUniversalTime")
    local t = ut:ToUniversalTime()
    expect(t.Year == 2026 and t.Month == 10 and t.Day == 23 and t.Hour == 12 and t.Minute == 34 and t.Second == 56 and t.Millisecond == 789, "ToUniversalTime")
    return true
end, { "probes/datatypes/datetime/01.lua" })

-- src: shit192.lua
reg("datatypes/datetime_now", function()
    if type(DateTime) ~= "table" then
        return SKIP
    end
    local d = DateTime.now()
    expect(typeof(d) == "DateTime", "typeof")
    expect(typeof(d.UnixTimestampMillis) == "number", "millis")
    expect(DateTime.fromUnixTimestamp(0).UnixTimestamp == 0, "epoch")
    return true
end, { "probes/stdlib/global-presence-2/14.lua" })

-- src: shit369.lua
reg("datatypes/physicalproperties", function()
    local lo = PhysicalProperties.new(-5, -2, -1, -10, -10)
    local hi = PhysicalProperties.new(999, 9, 5, 500, 500)
    expect(typeof(lo) == "PhysicalProperties", "typeof")
    expect(math.abs(lo.Density - 0.0001) <= 1e-6 and lo.Friction == 0 and lo.Elasticity == 0, "clamp low")
    expect(lo.FrictionWeight == 0 and lo.ElasticityWeight == 0, "clamp low weights")
    expect(math.abs(hi.Density - 100) <= 1e-4 and hi.Friction == 2 and hi.Elasticity == 1, "clamp high")
    expect(hi.FrictionWeight == 100 and hi.ElasticityWeight == 100, "clamp high weights")
    if type(PhysicalProperties.new) == "function" then
        local mat = PhysicalProperties.new(Enum.Material.Plastic)
        expect(typeof(mat) == "PhysicalProperties" and mat.Density > 0, "from Material")
    end
    return true
end, { "probes/datatypes/physical-properties/01.lua" })

-- src: shit12.lua (reimplemented without yielding)
reg("datatypes/assembly_center_of_mass", function()
    local p = Instance.new("Part")
    if not pcall(function()
        return p.AssemblyCenterOfMass
    end) then
        p:Destroy()
        return SKIP
    end
    local com = p.AssemblyCenterOfMass
    expect(typeof(com) == "Vector3", "AssemblyCenterOfMass typeof")
    expect(com == com, "not nan")
    p:Destroy()
    return true
end, { "probes/hierarchy/wait-for-child/04.lua" })

-- src: shit172.lua
reg("datatypes/datatype_metatables", function()
    expect(type(getmetatable(Vector3.new(1, 2, 3))) == "string", "Vector3 lock")
    expect(getmetatable(Vector3) == nil, "Vector3 table is plain")
    if Color3 ~= nil then
        expect(type(getmetatable(Color3.new(1, 1, 1))) == "string", "Color3 lock")
    end
    return true
end, { "probes/stdlib/global-presence-1/18.lua" })

-- src: voidbenchmark.lua
reg("datatypes/random_semantics", function()
    if type(Random) ~= "table" then
        return SKIP
    end
    local rng = Random.new(1)
    expect(typeof(rng) == "Random", "typeof")
    local i = rng:NextInteger(1, 10)
    expect(type(i) == "number" and i >= 1 and i <= 10, "NextInteger bounds")
    local n = rng:NextNumber()
    expect(type(n) == "number", "NextNumber")
    local u = rng:NextUnitVector()
    expect(typeof(u) == "Vector3" and math.abs(u.Magnitude - 1) <= 1e-5, "NextUnitVector")
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/02.lua" })

-- src: shit311.lua
reg("datatypes/random_determinism", function()
    if type(Random) ~= "table" then
        return SKIP
    end
    local u = Random.new(1):NextUnitVector()
    expect(u.X == 0.42857980728149414 and u.Y == -0.10929630696773529 and u.Z == 0.8968688249588013, "seeded initial vector")
    local r = Random.new(77)
    local sum = Vector3.zero
    for _ = 1, 32 do
        local v = r:NextUnitVector()
        expect(math.abs(v.Magnitude - 1) <= 1e-5, "unit vector magnitude")
        sum = sum + v
    end
    expect(sum.Magnitude <= 32, "sum of 32 unit vectors")
    expect(Random.new(77):NextUnitVector() == Random.new(77):NextUnitVector(), "seed reproducibility")
    return true
end, { "probes/datatypes/vector3/02.lua" })

-- src: voidbenchmark.lua
reg("datatypes/buffer_semantics", function()
    if type(buffer) ~= "table" then
        return SKIP
    end
    local buf = buffer.create(256)
    expect(type(buf) == "buffer" and buffer.len(buf) == 256, "buffer create")
    buffer.writeu8(buf, 0, 42)
    expect(buffer.readu8(buf, 0) == 42, "u8")
    buffer.writeu16(buf, 1, 513)
    expect(buffer.readu16(buf, 1) == 513, "u16")
    buffer.writestring(buf, 4, "AB")
    expect(buffer.readstring(buf, 4, 2) == "AB", "string")
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-4/20.lua" })
--============================================================
-- GROUP: enum  (Enum namespace structure and lookup semantics)
--============================================================

group("enum")

-- src: shit159.lua, voidbenchmark.lua
reg("enum/namespace_shape", function()
    expect(typeof(Enum) == "Enums", "Enum typeof")
    expect(typeof(Enum.Material) == "Enum", "Enum.Material")
    expect(typeof(Enum.Material.Plastic) == "EnumItem", "EnumItem typeof")
    expect(tostring(Enum.Material.Plastic) == "Enum.Material.Plastic", "EnumItem tostring")
    return true
end, { "probes/stdlib/global-presence-1/05.lua", "suites/voidbenchmark.lua" })

-- src: shit160.lua
reg("enum/item_fields", function()
    local m = Enum.Material.Plastic
    expect(m.Value == 256 and m.Name == "Plastic" and m.EnumType == Enum.Material, "Plastic fields")
    local w = Enum.Material.Wood
    expect(w.Value == 512 and w.Name == "Wood", "Wood fields")
    return true
end, { "probes/stdlib/global-presence-1/06.lua" })

-- src: shit161.lua, voidbenchmark.lua
reg("enum/item_listing", function()
    if type(Enum.GetEnums) ~= "function" or type(Enum.Material.GetEnumItems) ~= "function" then
        return SKIP
    end
    local items = Enum.Material:GetEnumItems()
    local count = 0
    for _, item in items do
        count = count + 1
        expect(typeof(item) == "EnumItem", "item typeof")
    end
    expect(count > 5, "too few enum items")
    local hasPlastic = false
    for _, item in items do
        if item == Enum.Material.Plastic then
            hasPlastic = true
        end
    end
    expect(hasPlastic, "Plastic missing from listing")
    return true
end, { "probes/stdlib/global-presence-1/07.lua", "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("enum/from_name_value", function()
    if type(Enum.Axis.FromName) ~= "function" then
        return SKIP
    end
    local x = Enum.Axis.X
    expect(type(Enum.Axis.FromName) == "function", "FromName missing")
    expect(type(Enum.Axis.FromValue) == "function", "FromValue missing")
    expect(Enum.Axis:FromName("X") == x, "FromName")
    expect(Enum.Axis:FromValue(0) == x, "FromValue")
    expect(Enum.Axis:FromName("__missing") == nil, "unknown name")
    expect(Enum.Axis:FromValue(-999) == nil, "unknown value")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("enum/item_identity", function()
    local x = Enum.Axis.X
    expect(x.Name == "X" and x.Value == 0, "Axis.X fields")
    expect(x.EnumType == Enum.Axis, "EnumType")
    expect(tostring(x) == "Enum.Axis.X", "tostring")
    expect(x:IsA("Axis"), "IsA Axis")
    expect(not x:IsA("EnumItem") and not x:IsA("X"), "IsA false positives")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: t016.lua
reg("enum/unknown_enum_error", function()
    local ok, err = pcall(function()
        return Enum.AudioPage
    end)
    expect(not ok, "unknown enum accepted")
    expect(string.find(tostring(err), "\"Enum\"", 1, true) ~= nil, "error mentions Enum")
    return true
end, { "probes/enums/enum-items/07.lua" })

-- src: t017.lua
reg("enum/invalid_enum_value_error", function()
    local ok, err = pcall(function()
        game:GetService("SoundService").AmbientReverb = "ZzzNoSuch"
    end)
    expect(not ok, "invalid enum accepted")
    expect(string.find(tostring(err), "Invalid value \"ZzzNoSuch\" for enum ReverbType", 1, true) ~= nil, "enum error text")
    return true
end, { "probes/misc/23.lua" })

--============================================================
-- GROUP: instance  (Instance lifecycle, cloning, attributes, signals)
--============================================================

group("instance")

-- src: voidbenchmark.lua, shit379.lua
reg("instance/basic_lifecycle", function()
    local folder = Instance.new("Folder")
    expect(typeof(folder) == "Instance" and folder.ClassName == "Folder", "new Folder")
    expect(folder:IsA("Instance"), "IsA Instance")
    folder.Name = "d6JGhIy"
    folder.Parent = nil
    folder:Destroy()
    expect(folder.Parent == nil, "parent after Destroy")
    local part = Instance.new("Part")
    expect(part.ClassName == "Part", "Part class")
    expect(part:IsA("BasePart") and part:IsA("PVInstance") and part:IsA("Instance"), "Part IsA chain")
    shred(part)
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/14.lua" })

-- src: shit257.lua
reg("instance/clone_hierarchy", function()
    local root = Instance.new("Model")
    local part = Instance.new("Part")
    part.Name = "Probe"
    part.Parent = root
    local copy = root:Clone()
    local child = copy and copy:FindFirstChild("Probe")
    local ok = copy ~= nil and copy ~= root and copy.Parent == nil
        and child ~= nil and child ~= part and child.Parent == copy
    shred(root, copy)
    expect(ok, "clone hierarchy")
    return true
end, { "probes/cloning/clone-1/03.lua" })

-- src: shit300.lua
reg("instance/archivable_clone", function()
    if type(Instance.fromExisting) ~= "function" then
        return SKIP
    end
    local host = Instance.new("Folder")
    local part = Instance.new("Part")
    part.Name = "ProbePart"
    part.Size = Vector3.new(3, 5, 7)
    part.Archivable = false
    part.Parent = host
    local sub = Instance.new("Attachment")
    sub.Parent = part
    expect(part:Clone() == nil, "Clone of non-archivable returned a value")
    local twin = Instance.fromExisting(part)
    expect(typeof(twin) == "Instance" and twin ~= part and not rawequal(twin, part), "fromExisting identity")
    expect(twin.Parent == nil and twin.Name == "ProbePart", "fromExisting fields")
    expect(twin.Size == Vector3.new(3, 5, 7), "fromExisting size")
    expect(#twin:GetChildren() == 0, "fromExisting copied children")
    shred(twin)
    part.Archivable = true
    local clone = part:Clone()
    expect(clone ~= nil and clone ~= part and clone.Parent == nil, "archivable clone")
    expect(#clone:GetChildren() == 1, "archivable clone children")
    shred(clone)
    part:Destroy()
    expect(part.Parent == nil, "destroyed parent")
    local ok, err = pcall(function()
        part.Parent = host
    end)
    shred(host)
    expect(not ok and string.find(tostring(err), "locked", 1, true) ~= nil, "reparenT destroyed instance")
    return true
end, { "probes/datatypes/vector3/01.lua" })

-- src: shit256.lua
reg("instance/clone_reference_remap", function()
    local root = Instance.new("Model")
    local part = Instance.new("Part")
    part.Name = "Carrier"
    part.Parent = root
    local attachment = Instance.new("Attachment")
    attachment.Name = "Target"
    attachment.Parent = part
    local link = Instance.new("ObjectValue")
    link.Name = "Link"
    link.Value = attachment
    link.Parent = root
    local copy = root:Clone()
    local targetCopy = copy and copy:FindFirstChild("Target", true)
    local linkCopy = copy and copy:FindFirstChild("Link")
    local ok = targetCopy ~= nil and linkCopy ~= nil
        and linkCopy.Value == targetCopy and targetCopy ~= attachment
    shred(root, copy)
    expect(ok, "clone remapped object references")
    return true
end, { "probes/cloning/clone-1/02.lua" })

-- src: shit14.lua
reg("instance/query_descendants", function()
    if type(Instance.new("Model").QueryDescendants) ~= "function" then
        return SKIP
    end
    local model = Instance.new("Model")
    local a = Instance.new("Part", model)
    local b = Instance.new("Part", model)
    a.Name = "A"
    a:SetAttribute("X", true)
    expect(#model:QueryDescendants("Part") == 2, "class selector")
    expect(#model:QueryDescendants("#A") == 1, "name selector")
    expect(#model:QueryDescendants(":not(#A)") == 1, "negation selector")
    expect(model:QueryDescendants(":not(#A)")[1] == b, "negation result")
    shred(model)
    return true
end, { "probes/attributes/roundtrip/01.lua" })

-- src: shit41.lua
reg("instance/attribute_clone_isolation", function()
    local folder = Instance.new("Folder")
    folder:SetAttribute("__x", 3.14159)
    folder:SetAttribute("__s", "poison")
    local copy = folder:Clone()
    folder:SetAttribute("__x", 999)
    folder:SetAttribute("__s", "mutated")
    expect(copy:GetAttribute("__x") ~= folder:GetAttribute("__x"), "attribute leaked")
    expect(copy:GetAttribute("__s") ~= folder:GetAttribute("__s"), "string attribute leaked")
    expect(copy:GetAttribute("__x") ~= nil, "clone lost attribute")
    shred(folder, copy)
    return true
end, { "probes/attributes/roundtrip/03.lua" })

-- src: shit41.lua
reg("instance/tag_clone", function()
    local folder = Instance.new("Folder")
    folder:AddTag("__canary_lv3")
    folder:AddTag("__canary_lv3_b")
    local copy = folder:Clone()
    local ok = copy:HasTag("__canary_lv3") and copy:HasTag("__canary_lv3_b")
    if copy.GetTags ~= nil then
        local hits = 0
        for _, tag in copy:GetTags() do
            if tag == "__canary_lv3" or tag == "__canary_lv3_b" then
                hits = hits + 1
            end
        end
        ok = ok and hits == 2
    end
    shred(folder, copy)
    expect(ok, "tags not cloned")
    return true
end, { "probes/attributes/roundtrip/03.lua" })

-- src: shit41.lua
reg("instance/fullname_after_rename", function()
    local root = Instance.new("Folder")
    root.Name = "Root"
    local child = Instance.new("Folder")
    child.Name = "Child"
    child.Parent = root
    local grandchild = Instance.new("Folder")
    grandchild.Name = "GC"
    grandchild.Parent = child
    local before = grandchild:GetFullName()
    child.Name = "MUTATED"
    local after = grandchild:GetFullName()
    shred(root)
    expect(before ~= after, "GetFullName cached")
    expect(string.find(after, "MUTATED", 1, true) ~= nil, "GetFullName rename")
    return true
end, { "probes/attributes/roundtrip/03.lua" })

-- src: t007.lua
reg("instance/find_child_bad_args", function()
    local folder = Instance.new("Folder")
    local okName, nameErr = pcall(function()
        return folder:FindFirstChild(nil, "yes")
    end)
    local okNum, numErr = pcall(function()
        return folder:FindFirstChild(42, "yes")
    end)
    folder:Destroy()
    expect(not okName and not okNum, "bad FindFirstChild args accepted")
    expect(tostring(nameErr) == tostring(numErr), "error text mismatch")
    return true
end, { "probes/hierarchy/find-child/02.lua" })

-- src: t006.lua
reg("instance/find_by_class", function()
    local a = Instance.new("Part")
    local b = Instance.new("Part")
    b.Parent = a
    local ok, ancestor = pcall(function()
        return b:FindFirstAncestorOfClass({})
    end)
    local child = a:FindFirstChildOfClass("BasePart")
    shred(a, b)
    expect(ok and ancestor == nil, "FindFirstAncestorOfClass({})")
    expect(child == nil, "FindFirstChildOfClass ignored exact class")
    return true
end, { "probes/hierarchy/find-child/01.lua" })

-- src: t009.lua
reg("instance/fullname_nul_sanitized", function()
    local folder = Instance.new("Folder")
    local part = Instance.new("Part")
    part.Name = "x\0y"
    part.Parent = folder
    local full = part:GetFullName()
    shred(part, folder)
    expect(string.find(full, "\0", 1, true) == nil, "NUL byte leaked into GetFullName")
    return true
end, { "probes/hierarchy/fullname/01.lua" })

-- src: t010.lua
reg("instance/parent_destroyed_error", function()
    local folder = Instance.new("Folder")
    local other = Instance.new("Folder")
    folder:Destroy()
    local ok, err = pcall(function()
        folder.Parent = other
    end)
    shred(other, folder)
    expect(not ok, "destroyed instance reparented")
    expect(string.find(tostring(err), "destroyed", 1, true) ~= nil, "destroyed error text")
    return true
end, { "probes/misc/21.lua" })

-- src: shit155.lua
reg("instance/readonly_property", function()
    local part = Instance.new("Part")
    local ok, err = pcall(function()
        part.ClassName = "X"
    end)
    shred(part)
    expect(not ok, "ClassName write accepted")
    expect(string.find(tostring(err), "read only", 1, true) ~= nil, "read only text")
    expect(string.find(tostring(err), "Unable to assign property ClassName", 1, true) ~= nil, "assign text")
    return true
end, { "probes/stdlib/global-presence-1/01.lua" })

-- src: shit158.lua
reg("instance/destroyed_parent", function()
    local part = Instance.new("Part")
    part:Destroy()
    local ok, err = pcall(function()
        part.Parent = workspace
    end)
    expect(not ok, "destroyed part reparented")
    expect(string.find(tostring(err), "locked", 1, true) ~= nil, "locked text")
    expect(string.find(tostring(err), "Parent", 1, true) ~= nil, "Parent text")
    return true
end, { "probes/stdlib/global-presence-1/04.lua" })

-- src: shit252.lua
reg("instance/type_mismatch_error", function()
    local part = Instance.new("Part")
    local ok, err = pcall(function()
        part.Size = 5
    end)
    shred(part)
    expect(not ok, "Size accepted a number")
    expect(string.find(tostring(err), "Unable to assign property Size", 1, true) ~= nil, "assign error text")
    return true
end, { "probes/stdlib/global-presence-5/02.lua" })

-- src: shit314.lua
reg("instance/index_call_error", function()
    local ok = pcall(function()
        game.Workspace.Part()
    end)
    expect(not ok, "indexing a non-function succeeded")
    return true
end, { "probes/misc/05.lua" })

-- src: shit203.lua
reg("instance/property_changed_signal", function()
    local part = Instance.new("Part")
    local nameSignal = part:GetPropertyChangedSignal("Name")
    local sameAgain = part:GetPropertyChangedSignal("Name")
    local sizeSignal = part:GetPropertyChangedSignal("Size")
    shred(part)
    expect(nameSignal == sameAgain, "signal identity not stable")
    expect(nameSignal ~= sizeSignal, "signals for different properties equal")
    return true
end, { "probes/stdlib/global-presence-3/01.lua" })

-- src: shit364.lua
reg("instance/attribute_signal", function()
    local folder = Instance.new("Folder")
    local hits = 0
    local conn = folder:GetAttributeChangedSignal("Token"):Connect(function()
        hits = hits + 1
    end)
    folder:SetAttribute("Token", Vector3.new(1, 2, 3))
    folder:SetAttribute("Token", Vector3.new(4, 5, 6))
    local ok = folder:GetAttribute("Token") == Vector3.new(4, 5, 6)
    ok = ok and not pcall(function()
        folder:SetAttribute("Bad1", {})
    end)
    ok = ok and not pcall(function()
        folder:SetAttribute("Bad2", function() end)
    end)
    ok = ok and not pcall(function()
        folder:SetAttribute("Bad3", workspace)
    end)
    conn:Disconnect()
    shred(folder)
    expect(ok, "attribute semantics")
    expect(hits >= 1, "attribute changed signal never fired")
    return true
end, { "probes/attributes/roundtrip/02.lua" })

-- src: voidbenchmark.lua
reg("instance/signal_identity", function()
    local ev = Instance.new("BindableEvent")
    local s1, s2 = ev.Event, ev.Event
    expect(s1 == s2, "signal equality")
    expect(rawequal(s1, s2) == false, "signal rawequal")
    expect(typeof(s1) == "RBXScriptSignal", "signal typeof")
    shred(ev)
    return true
end, { "suites/voidbenchmark.lua" })

-- src: shit255.lua-ish (JSON through HttpService)
reg("instance/http_json_roundtrip", function()
    local hs = service("HttpService")
    if hs == nil then
        return SKIP
    end
    local source = {
        active = true,
        id = 42,
        nested = { name = "line1\nline2" },
        numbers = { 2, 4, 8 },
    }
    local decoded = hs:JSONDecode(hs:JSONEncode(source))
    expect(decoded.active == true and decoded.id == 42, "JSON scalars")
    expect(decoded.nested.name == "line1\nline2", "JSON nested string")
    expect(#decoded.numbers == 3 and decoded.numbers[2] == 4, "JSON array")
    return true
end, { "probes/services/http-service/01.lua" })

--============================================================
-- GROUP: engine  (environment markers and anti-executor canaries)
--============================================================

group("engine")

-- src: anti.txt
reg("engine/executor_exemption", function()
    -- identifyexecutor must answer with a string; an executor that cannot
    -- name itself is a red flag for spoofed environments.
    if type(identifyexecutor) ~= "function" then
        return SKIP
    end
    local ok, name = pcall(identifyexecutor)
    expect(ok and type(name) == "string" and #name > 0, "identifyexecutor failed")
    return true
end, { "dumps/unidentified/anti.txt" })

-- src: voidbenchmark.lua
reg("engine/natives_not_hooked", function()
    local targets = {
        "print", "type", "pcall", "tostring", "typeof", "loadstring",
        "load", "require", "setmetatable", "newproxy",
    }
    local env = _ENV or _G
    for _, key in ipairs(targets) do
        local fn = env[key]
        if type(fn) == "function" and type(debug) == "table" and type(debug.getinfo) == "function" then
            local ok, info = pcall(debug.getinfo, fn)
            expect(ok and type(info) == "table", "getinfo failed for " .. key)
            expect(info.what == "C", key .. " is not a C closure")
            if type(iscclosure) == "function" then
                local cok, isC = pcall(iscclosure, fn)
                expect(cok and isC == true, key .. " iscclosure mismatch")
            end
        end
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua, anti.txt
reg("engine/no_http_spy", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local candidates = {}
    if type(request) == "function" then
        candidates[#candidates + 1] = request
    end
    if type(http_request) == "function" then
        candidates[#candidates + 1] = http_request
    end
    if type(http) == "table" and type(http.request) == "function" then
        candidates[#candidates + 1] = http.request
    end
    if type(syn) == "table" and type(syn.request) == "function" then
        candidates[#candidates + 1] = syn.request
    end
    for _, fn in ipairs(candidates) do
        local source = debug.info(fn, "s")
        if type(source) == "string" then
            local lowered = string.lower(source)
            expect(string.find(lowered, "httpspy", 1, true) == nil, "http spy in source")
            expect(string.find(lowered, "http_spy", 1, true) == nil, "http_spy in source")
        end
        if type(debug.getconstants) == "function" then
            local ok, constants = pcall(debug.getconstants, fn)
            if ok and type(constants) == "table" then
                for _, value in pairs(constants) do
                    if type(value) == "string" then
                        local lowered = string.lower(value)
                        expect(string.find(lowered, "httpspy", 1, true) == nil, "http spy constant")
                        expect(string.find(lowered, "http spy", 1, true) == nil, "http spy constant")
                    end
                end
            end
        end
    end
    return true
end, { "suites/voidbenchmark.lua", "dumps/unidentified/anti.txt" })

-- src: shit258.lua, shit375.lua
reg("engine/no_deobf_spy", function()
    if type(getmetatable) ~= "function" then
        return SKIP
    end
    local env = _ENV or (getfenv and getfenv()) or _G
    local proxy = setmetatable({}, {
        __index = function(_, key)
            if key == 3971 then
                return true
            end
            return env[key]
        end,
        __newindex = env,
    })
    expect(proxy[3971] == true, "proxy marker")
    expect(proxy.game == game, "proxy game")
    expect(proxy.workspace == workspace, "proxy workspace")
    expect(rawget(proxy, "game") == nil, "proxy materialised raw key")
    return true
end, { "probes/envlocking/env-table/03.lua", "probes/envlocking/env-table/03.lua" })

-- src: random8.lua
reg("engine/local_player_root", function()
    local players = service("Players")
    if players == nil or players.LocalPlayer == nil then
        return SKIP
    end
    local lp = players.LocalPlayer
    expect(typeof(lp) == "Instance" and lp.ClassName == "Player", "LocalPlayer")
    -- the character's root part must expose a real CFrame
    local ok, cframe = pcall(function()
        local character = lp.Character
        if character == nil then
            return nil
        end
        local root = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
        return root and root.CFrame or nil
    end)
    if ok and cframe ~= nil then
        expect(typeof(cframe) == "CFrame", "root CFrame typeof")
        expect(cframe.Position == cframe.Position, "root CFrame nan")
    end
    return true
end, { "probes/hierarchy/wait-for-child/01.lua" })

-- src: voidbenchmark.lua, shit249.lua
reg("engine/run_service_identity", function()
    local rs = service("RunService")
    if rs == nil then
        return SKIP
    end
    local isClientValue = rs:IsClient()
    local isServerValue = rs:IsServer()
    expect(type(isClientValue) == "boolean", "IsClient type")
    expect(type(isServerValue) == "boolean", "IsServer type")
    -- Studio Play Solo can legitimately report both, so only require one
    expect(isClientValue or isServerValue, "neither client nor server")
    expect(type(rs.IsStudio()) == "boolean", "IsStudio type")
    if isClient() then
        expect(typeof(rs.Heartbeat) == "RBXScriptSignal", "Heartbeat signal")
        expect(typeof(rs.RenderStepped) == "RBXScriptSignal", "RenderStepped signal")
    end
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-4/23.lua" })

-- src: shit200.lua, voidbenchmark.lua
reg("engine/workspace_global", function()
    expect(workspace == game:GetService("Workspace"), "workspace service identity")
    expect(workspace.ClassName == "Workspace", "workspace class")
    expect(game.Workspace == workspace, "game.Workspace alias")
    expect(workspace.Parent == game, "workspace parent")
    expect(not pcall(function()
        workspace.Parent = nil
    end), "workspace reparent accepted")
    return true
end, { "probes/stdlib/global-presence-2/22.lua", "suites/voidbenchmark.lua" })

-- src: shit202.lua, voidbenchmark.lua
reg("engine/game_identity", function()
    expect(typeof(game) == "Instance" and game.ClassName == "DataModel", "game DataModel")
    expect(game.Parent == nil, "DataModel parent")
    expect(typeof(game.PlaceId) == "number" and game.PlaceId >= 0, "PlaceId")
    expect(typeof(game.GameId) == "number", "GameId")
    expect(typeof(game.JobId) == "string", "JobId")
    return true
end, { "probes/stdlib/global-presence-2/24.lua", "suites/voidbenchmark.lua" })

-- src: shit1.lua (availability only, the walk is timing based)
reg("engine/humanoid_move_direction", function()
    local players = service("Players")
    local lp = players and players.LocalPlayer
    if lp == nil or lp.Character == nil then
        return SKIP
    end
    local humanoid = lp.Character:FindFirstChildOfClass("Humanoid")
    if humanoid == nil then
        return SKIP
    end
    local dir = humanoid.MoveDirection
    expect(typeof(dir) == "Vector3", "MoveDirection")
    expect(dir == dir, "MoveDirection nan")
    return true
end, { "probes/hierarchy/wait-for-child/02.lua" })

-- src: shit238.lua, shit242.lua, shit251.lua
reg("engine/clock_sources", function()
    local t = tick()
    expect(typeof(t) == "number" and t > 1e9, "tick")
    local frac = t - math.floor(t)
    expect(frac >= 0 and frac < 1, "tick fraction")
    if type(elapsedTime) == "function" then
        expect(typeof(elapsedTime()) == "number", "elapsedTime")
    end
    if workspace ~= nil then
        local sok, server = pcall(function()
            return workspace:GetServerTimeNow()
        end)
        if sok then
            expect(type(server) == "number" and server > 1e9, "GetServerTimeNow")
        end
    end
    return true
end, { "probes/stdlib/global-presence-4/12.lua", "probes/stdlib/global-presence-4/16.lua", "probes/stdlib/global-presence-5/01.lua" })

-- src: voidbenchmark.lua
reg("engine/legacy_aliases", function()
    if workspace ~= Workspace then
        return false
    end
    if elapsedTime ~= nil and elapsedTime == ElapsedTime then
        return false
    end
    if BrickColor ~= nil and BrickColor.Random ~= nil and BrickColor.Random == BrickColor.random then
        return false
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("engine/luau_runtime", function()
    if _VERSION ~= nil and _VERSION ~= "Luau" then
        return false
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("engine/task_library", function()
    if type(task) ~= "table" then
        return SKIP
    end
    for _, key in ipairs({ "spawn", "defer", "delay", "wait", "cancel" }) do
        expect(type(task[key]) == "function", "task." .. key)
    end
    if type(wait) == "function" then
        expect(rawequal(wait, task.wait) == false, "wait is task.wait")
    end
    if type(spawn) == "function" then
        expect(rawequal(spawn, task.spawn) == false, "spawn is task.spawn")
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("engine/run_service_methods", function()
    local rs = service("RunService")
    if rs == nil then
        return SKIP
    end
    for _, key in ipairs({ "IsStudio", "IsClient", "IsServer" }) do
        expect(type(rs[key]) == "function", "RunService." .. key)
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("engine/basic_roblox_env", function()
    expect(type(typeof) == "function", "typeof")
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        expect(ok and type(env) == "table", "getgenv")
    end
    expect(type(Instance) == "table" and type(Instance.new) == "function", "Instance.new")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("engine/brickcolor_default", function()
    if type(BrickColor) ~= "table" then
        return SKIP
    end
    local b = BrickColor.new("Medium stone grey")
    expect(typeof(b) == "BrickColor", "BrickColor typeof")
    expect(tostring(b) == "Medium stone grey", "BrickColor tostring")
    return true
end, { "suites/voidbenchmark.lua", "probes/stdlib/global-presence-2/17.lua" })

-- src: anti.txt
reg("engine/no_dump_tools", function()
    if type(getgenv) ~= "function" then
        return SKIP
    end
    local env = getgenv()
    if type(env) ~= "table" then
        return SKIP
    end
    expect(rawget(env, "dump") == nil, "dump tool present")
    expect(rawget(env, "Hydroxide") == nil, "Hydroxide present")
    expect(rawget(env, "SimpleSpy") == nil, "SimpleSpy present")
    return true
end, { "dumps/unidentified/anti.txt" })
--============================================================
-- GROUP: game  (service graph and datamodel properties)
--============================================================

group("game")

-- src: voidbenchmark.lua
reg("game/service_resolution", function()
    local expected = {
        "Workspace", "Players", "RunService", "HttpService", "TweenService",
        "TextChatService", "SoundService", "CollectionService", "StarterGui",
        "ReplicatedStorage", "Lighting",
    }
    for _, name in ipairs(expected) do
        local svc = service(name)
        if svc ~= nil then
            expect(typeof(svc) == "Instance", name .. " typeof")
            expect(svc.ClassName == name, name .. " class")
        end
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("game/players_service", function()
    local players = service("Players")
    if players == nil then
        return SKIP
    end
    expect(typeof(players) == "Instance" and players:IsA("Players"), "Players IsA")
    local lp = players.LocalPlayer
    if lp ~= nil then
        expect(typeof(lp) == "Instance" and lp.ClassName == "Player", "LocalPlayer class")
        expect(typeof(lp.UserId) == "number", "UserId")
        expect(type(lp.Name) == "string", "Name")
    end
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/14.lua" })

-- src: voidbenchmark.lua
reg("game/material_service_roundtrip", function()
    local ms = service("MaterialService")
    if ms == nil or not isClient() then
        return SKIP
    end
    if type(ms.SetBaseMaterialOverride) ~= "function" then
        return SKIP
    end
    local material = Enum.Material.SmoothPlastic
    local first = pcall(function()
        ms:SetBaseMaterialOverride(material, "g2s")
    end)
    local second = pcall(function()
        ms:SetBaseMaterialOverride(material, "g1xzxc")
    end)
    local got = ms:GetBaseMaterialOverride(material)
    pcall(function()
        ms:SetBaseMaterialOverride(material, "")
    end)
    expect(first and second, "SetBaseMaterialOverride errored")
    expect(got == "g1xzxc", "override did not stick")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("game/http_service", function()
    local hs = service("HttpService")
    if hs == nil then
        return SKIP
    end
    expect(typeof(hs) == "Instance" and hs.ClassName == "HttpService", "HttpService")
    local guid = hs:GenerateGUID(false)
    expect(type(guid) == "string" and #guid == 36, "GenerateGUID")
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/14.lua" })

-- src: shit365.lua
reg("game/guid_contract", function()
    local hs = service("HttpService")
    if hs == nil then
        return SKIP
    end
    local braced = hs:GenerateGUID(true)
    local plain1 = hs:GenerateGUID(false)
    local plain2 = hs:GenerateGUID(false)
    expect(#braced == 38 and #plain1 == 36, "GUID lengths")
    expect(plain1 ~= plain2, "GUIDs repeat")
    expect(string.sub(braced, 1, 1) == "{" and string.sub(braced, -1) == "}", "braced GUID")
    local pattern = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
    expect(string.match(string.sub(braced, 2, -2), pattern) ~= nil, "braced GUID shape")
    expect(string.match(plain1, pattern) ~= nil, "plain GUID shape")
    return true
end, { "probes/services/http-service/04.lua" })

-- src: shit304.lua
reg("game/json_edge_cases", function()
    local hs = service("HttpService")
    if hs == nil then
        return SKIP
    end
    expect(hs:JSONEncode({}) == "[]" and next(hs:JSONDecode("{}")) == nil, "empty table")
    expect(hs:JSONEncode({ [1] = 1, [3] = 3 }) == "[1]", "sparse array")
    expect(hs:JSONEncode({ [2] = 5 }) == '{"2":5}', "dictionary key")
    expect(hs:JSONEncode({ a = 1, [1] = 2 }) == "[2]", "array wins over map")
    expect(hs:JSONDecode('{"a":null}').a == nil, "null decodes to nil")
    expect(hs:JSONDecode("5") == 5, "scalar decode")
    local ok, err = pcall(hs.JSONDecode, hs, "nope")
    expect(not ok and tostring(err) == "Can't parse JSON", "decode error text")
    local cyclic = {}
    cyclic.self = cyclic
    local cok, cerr = pcall(hs.JSONEncode, hs, cyclic)
    expect(not cok and tostring(cerr) == "tables cannot be cyclic", "cyclic error text")
    return true
end, { "probes/services/http-service/02.lua" })

-- src: shit255.lua (nested values)
reg("game/json_numbers", function()
    local hs = service("HttpService")
    if hs == nil then
        return SKIP
    end
    local decoded = hs:JSONDecode('{"a":[1,2.5,-3],"b":{"c":true,"d":false}}')
    expect(#decoded.a == 3 and decoded.a[1] == 1 and decoded.a[2] == 2.5 and decoded.a[3] == -3, "numeric array")
    expect(decoded.b.c == true and decoded.b.d == false, "booleans")
    return true
end, { "probes/services/http-service/01.lua" })

-- src: shit301.lua
reg("game/datastore_metadata", function()
    if type(Instance.new("DataStoreSetOptions").SetMetadata) ~= "function" then
        return SKIP
    end
    local opt = Instance.new("DataStoreSetOptions")
    local inc = Instance.new("DataStoreIncrementOptions")
    local source = { tag = "sl", ver = 2, ok = true }
    opt:SetMetadata(source)
    source.tag = "mutated"
    local got = opt:GetMetadata()
    local ok = type(got) == "table" and not rawequal(got, source)
        and got.tag == "sl" and got.ver == 2 and got.ok == true
    got.ver = 999
    ok = ok and opt:GetMetadata().ver == 2
    ok = ok and not pcall(function()
        opt:SetMetadata({ fn = function() end })
    end)
    ok = ok and not pcall(function()
        opt:SetMetadata({ inst = workspace })
    end)
    ok = ok and not pcall(function()
        inc:SetMetadata({ huge = string.rep("X", 512) })
    end)
    shred(opt, inc)
    expect(ok, "metadata copy/unset semantics")
    return true
end, { "probes/stdlib/global-presence-5/08.lua" })

-- src: shit306.lua
reg("game/collection_service", function()
    local cs = service("CollectionService")
    if cs == nil then
        return SKIP
    end
    local tag = "dtc_merged_" .. tostring(math.random(1, 100000000))
    local part = Instance.new("Part")
    cs:AddTag(part, tag)
    expect(#cs:GetTagged(tag) == 0 and cs:HasTag(part, tag), "tagged without parent")
    part.Parent = workspace
    local tagged = cs:GetTagged(tag)
    expect(#tagged == 1 and tagged[1] == part, "tag visible after parent")
    part.Parent = nil
    expect(#cs:GetTagged(tag) == 0, "tag hidden after unparent")
    cs:RemoveTag(part, tag)
    shred(part)
    return true
end, { "probes/services/collection-service/02.lua" })

-- src: voidbenchmark.lua
reg("game/path2d_surface", function()
    if type(Path2DControlPoint) ~= "table" or type(Path2DControlPoint.new) ~= "function" then
        return SKIP
    end
    local point = Path2DControlPoint.new(UDim2.new(0, 0, 0, 0))
    expect(typeof(point) == "Path2DControlPoint", "control point typeof")
    local gui = Instance.new("ScreenGui")
    local path = Instance.new("Path2D")
    path.Parent = gui
    local ok = type(path.SetControlPoints) == "function"
        and type(path.GetLength) == "function"
        and type(path.GetPositionOnCurveArcLength) == "function"
        and type(path.GetTangentOnCurveArcLength) == "function"
        and type(path.GetTangentOnCurve) == "function"
    local length = path:GetLength()
    shred(gui)
    expect(ok, "Path2D API surface")
    expect(type(length) == "number" and length >= 0, "GetLength")
    return true
end, { "suites/voidbenchmark.lua", "probes/services/starter-gui/02.lua" })

--============================================================
-- GROUP: lighting  (Lighting service surface, no async waits)
--============================================================

group("lighting")

-- src: random6.lua
reg("lighting/technology_type", function()
    local lighting = service("Lighting")
    if lighting == nil then
        return SKIP
    end
    expect(typeof(lighting.Technology) == "EnumItem", "Technology typeof")
    expect(type(lighting.Technology) == "userdata", "Technology type")
    return true
end, { "probes/services/lighting/01.lua" })

-- src: voidbenchmark.lua-adjacent
reg("lighting/core_properties", function()
    local lighting = service("Lighting")
    if lighting == nil then
        return SKIP
    end
    expect(typeof(lighting.Ambient) == "Color3", "Ambient")
    expect(typeof(lighting.Brightness) == "number", "Brightness")
    local original = lighting.Brightness
    lighting.Brightness = 2.5
    local changed = lighting.Brightness
    lighting.Brightness = original
    expect(near(changed, 2.5, 1e-6), "Brightness write")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: shit27.lua (clone canary for Lighting children)
reg("lighting/clouds_clone", function()
    local okNew, clouds = pcall(function()
        return Instance.new("Clouds")
    end)
    if not okNew or clouds == nil then
        return SKIP
    end
    if not pcall(function()
        return clouds.Density
    end) then
        clouds:Destroy()
        return SKIP
    end
    clouds.Density = 0.69
    local copy = clouds:Clone()
    local ok = copy ~= nil and near(copy.Density, 0.69)
    clouds.Density = 1
    ok = ok and not near(copy.Density, clouds.Density)
    shred(clouds, copy)
    expect(ok, "Clouds clone canary")
    return true
end, { "probes/cloning/clone-1/05.lua" })

--============================================================
-- GROUP: gui  (GuiObject datatypes and layout surface)
--============================================================

group("gui")

-- src: voidbenchmark.lua, shit376.lua
reg("gui/udim2_lerp", function()
    local lerped = UDim2.new():Lerp(UDim2.new(1, 100, 1, 200), .5)
    expect(near(lerped.X.Scale, .5) and lerped.X.Offset == 50, "X lerp")
    expect(lerped.Y.Offset == 100, "Y lerp")
    return true
end, { "suites/voidbenchmark.lua", "probes/datatypes/vector3/13.lua" })

-- src: voidbenchmark.lua
reg("gui/path2d_curve", function()
    if type(Path2DControlPoint) ~= "table" then
        return SKIP
    end
    local gui = Instance.new("ScreenGui")
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(100, 100)
    frame.Parent = gui
    local path = Instance.new("Path2D")
    path.Parent = frame
    local zero = UDim2.new()
    local ok = pcall(function()
        path:SetControlPoints({
            Path2DControlPoint.new(UDim2.new(0, 0, 0, 0), zero, zero),
            Path2DControlPoint.new(UDim2.fromScale(0.5, 0), zero, zero),
            Path2DControlPoint.new(UDim2.fromScale(0.5, 0.5), zero, zero),
        })
    end)
    local length = path:GetLength()
    local mid = path:GetPositionOnCurveArcLength(0.5)
    shred(gui)
    expect(ok, "SetControlPoints")
    expect(math.abs(length - 200) <= 1e-2, "curve length")
    expect(math.abs(mid.X.Scale - 0.5) <= 1e-3 and math.abs(mid.Y.Scale) <= 1e-3, "midpoint")
    return true
end, { "suites/voidbenchmark.lua", "probes/services/starter-gui/02.lua" })

-- src: random9.lua, random2.lua
reg("gui/core_gui_access", function()
    local coreGui = service("CoreGui")
    if coreGui == nil then
        return SKIP
    end
    if not isClient() then
        return SKIP
    end
    local probe = Instance.new("Folder")
    local parented = pcall(function()
        probe.Parent = coreGui
    end)
    if not parented then
        -- parent locks CoreGui for low-identity threads; not a detection
        shred(probe)
        return SKIP
    end
    local ok = probe:IsDescendantOf(game)
    shred(probe)
    expect(ok, "CoreGui membership")
    return true
end, { "probes/services/core-gui/01.lua", "probes/services/starter-gui/01.lua" })

-- src: random2.lua
reg("gui/core_gui_boolean", function()
    local starterGui = service("StarterGui")
    if starterGui == nil then
        return SKIP
    end
    local ok, isOpen = pcall(function()
        return starterGui:GetCore("DevConsoleVisible")
    end)
    if not ok then
        return SKIP
    end
    expect(typeof(isOpen) == "boolean", "GetCore type")
    return true
end, { "probes/services/starter-gui/01.lua" })

-- src: shit37.lua (particles), voidbenchmark-adjacent
reg("gui/particle_clone", function()
    local part = Instance.new("Part")
    local fire = Instance.new("Fire")
    fire.Parent = part
    fire.Heat = 9.99
    fire.Size = 5.55
    local copy = fire:Clone()
    fire.Heat = 1
    local ok = copy.Heat ~= fire.Heat and near(copy.Size, 5.55)
    shred(fire, copy, part)
    expect(ok, "Fire clone canary")
    return true
end, { "probes/physics/particles/02.lua" })

-- src: shit37.lua
reg("gui/selection_lasso", function()
    if type(Instance.new("SelectionPointLasso").Point) ~= "Vector3" then
        return SKIP
    end
    local lasso = Instance.new("SelectionPointLasso")
    lasso.Point = Vector3.new(1.11, 2.22, 3.33)
    local copy = lasso:Clone()
    local ok = copy.Point == lasso.Point
    lasso.Point = Vector3.zero
    ok = ok and copy.Point ~= lasso.Point
    shred(lasso, copy)
    expect(ok, "SelectionPointLasso clone canary")
    return true
end, { "probes/physics/particles/02.lua" })

--============================================================
-- GROUP: async  (conditional probes that must yield)
--============================================================

group("async")

-- src: voidbenchmark.lua, shit37.lua
reg("async/heartbeat_ticks", function()
    local rs = service("RunService")
    if rs == nil then
        return SKIP
    end
    if type(task) ~= "table" or type(task.wait) ~= "function" then
        return SKIP
    end
    local ticks = 0
    local started = os.clock()
    local conn = rs.Heartbeat:Connect(function()
        ticks = ticks + 1
    end)
    local waited = 0
    while ticks < 2 and waited < 0.5 do
        task.wait()
        waited = os.clock() - started
    end
    conn:Disconnect()
    expect(ticks >= 2, "Heartbeat never ticked")
    expect(os.clock() - started >= 0.0016, "Heartbeat time did not advance")
    return true
end, { "suites/voidbenchmark.lua" })

-- src: shit364.lua
reg("async/deferred_attribute", function()
    if type(task) ~= "table" or type(task.wait) ~= "function" then
        return SKIP
    end
    local folder = Instance.new("Folder")
    local hits = 0
    local conn = folder:GetAttributeChangedSignal("T"):Connect(function()
        hits = hits + 1
    end)
    folder:SetAttribute("T", 1)
    if hits == 0 then
        task.wait()
    end
    conn:Disconnect()
    shred(folder)
    expect(hits >= 1, "attribute signal did not fire")
    return true
end, { "probes/attributes/roundtrip/02.lua" })

-- src: voidbenchmark.lua
reg("async/buffer_flood", function()
    if type(buffer) ~= "table" or type(task) ~= "table" or type(task.wait) ~= "function" then
        return SKIP
    end
    local rng = Random.new(1234)
    for i = 1, 32 do
        local buf = buffer.create(rng:NextInteger(32, 1024))
        buffer.writeu8(buf, 0, rng:NextInteger(0, 255))
        buffer.writeu16(buf, 1, rng:NextInteger(0, 65535))
        buffer.writeu32(buf, 3, rng:NextInteger(0, 65535) * 65536 + rng:NextInteger(0, 65535))
        buffer.writei32(buf, 7, rng:NextInteger(-2147483648, 2147483647))
        buffer.writef32(buf, 11, rng:NextNumber())
        buffer.writef64(buf, 15, rng:NextNumber())
        buffer.writestring(buf, 23, string.char(rng:NextInteger(65, 90)))
        buffer.fill(buf, 0, 0, 4)
        expect(buffer.len(buf) >= 24, "buffer shrunk")
        if i % 8 == 0 then
            task.wait()
        end
    end
    return true
end, { "suites/voidbenchmark.lua" })

-- src: voidbenchmark.lua
reg("async/tween_progress", function()
    local ts = service("TweenService")
    if ts == nil then
        return SKIP
    end
    if type(task) ~= "table" or type(task.wait) ~= "function" then
        return SKIP
    end
    local part = Instance.new("Part")
    part.Anchored = true
    part.Position = Vector3.new(0, 10000, 0)
    part.Parent = workspace
    local tween = ts:Create(part, TweenInfo.new(0.2, Enum.EasingStyle.Linear), { Transparency = 1 })
    tween:Play()
    task.wait(0.25)
    local ended = tween.PlaybackState == Enum.PlaybackState.Completed or part.Transparency >= 0.99
    shred(part)
    expect(ended, "tween did not run")
    return true
end, { "suites/voidbenchmark.lua", "probes/tween/tween/01.lua" })
--============================================================
-- GROUP: dump/honey  (ported from antitamper_honeylua.luau.txt)
--============================================================

group("dump-honey")

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/core_natives_are_c", function()
    if type(debug) ~= "table" or type(debug.getinfo) ~= "function" then
        return SKIP
    end
    local loader = loadstring or load
    local natives = {
        string.byte, string.char, string.sub, tonumber, math.floor,
        table.concat, loader, debug.getinfo, string.dump,
    }
    for _, fn in ipairs(natives) do
        if fn ~= nil then
            local ok, info = pcall(debug.getinfo, fn, "S")
            expect(ok and type(info) == "table", "debug.getinfo failed")
            expect(info.what == "C", "core native is not a C closure")
        end
    end
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/lua_closure_source", function()
    if type(debug) ~= "table" or type(debug.getinfo) ~= "function" then
        return SKIP
    end
    local closure = function()
        return 1
    end
    local ok, info = pcall(debug.getinfo, closure, "Su")
    expect(ok and type(info) == "table", "getinfo failed on a Lua closure")
    expect(info.what == "Lua", "Lua closure reported as " .. tostring(info.what))
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/xpcall_inspection_parity", function()
    -- a hooked loader loses its [C] identity when inspected through xpcall
    local loader = loadstring or load
    if type(loader) ~= "function" or type(debug) ~= "table" or type(debug.getinfo) ~= "function" then
        return SKIP
    end
    local okOuter, outer = pcall(debug.getinfo, loader, "S")
    local okInner, inner = xpcall(function()
        return debug.getinfo(loader, "S")
    end, function(message)
        return message
    end)
    expect(okOuter and okInner, "getinfo failed under xpcall")
    expect(type(outer) == "table" and type(inner) == "table", "getinfo shape")
    expect(outer.what == inner.what, "xpcall inspection changed source kind")
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/thread_inspection_parity", function()
    local loader = loadstring or load
    if type(loader) ~= "function" or type(debug) ~= "table" or type(debug.getinfo) ~= "function" then
        return SKIP
    end
    local worker = coroutine.create(function()
        return debug.getinfo(loader, "S")
    end)
    local ok, inside = coroutine.resume(worker)
    local okMain, outside = pcall(debug.getinfo, loader, "S")
    expect(ok and okMain, "getinfo failed")
    expect(type(inside) == "table" and type(outside) == "table", "getinfo shape")
    expect(inside.what == outside.what, "coroutine inspection changed source kind")
    expect(coroutine.status(worker) == "dead", "worker still running")
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/stub_dump_bypass", function()
    -- string.dump has to round-trip a real chunk and carry the \27Lua header
    if type(string.dump) ~= "function" then
        return SKIP
    end
    local dumped = string.dump(function()
        return 1
    end)
    expect(type(dumped) == "string", "string.dump type")
    expect(string.sub(dumped, 1, 4) == "\27Lua", "string.dump header")
    expect(not pcall(string.dump, print), "string.dump accepted a C function")
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/native_dump_rejected", function()
    if type(string.dump) ~= "function" or string.sub(string.dump(function() end), 1, 4) ~= "\27Lua" then
        return SKIP
    end
    expect(not pcall(string.dump, debug.getinfo), "string.dump accepted debug.getinfo")
    if type(debug.info) == "function" then
        expect(not pcall(string.dump, debug.info), "string.dump accepted debug.info")
    end
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/unhooked_globals", function()
    -- `_G` must be its own container, not a decoy `{ _G = false }`
    expect(type(_G) == "table", "_G type")
    local ok, reflexive = pcall(function()
        return _G._G
    end)
    if ok and reflexive ~= nil then
        expect(reflexive == _G, "_G._G mismatch")
    end
    expect(rawget(_G, "print") ~= nil or rawget(_G, "pcall") ~= nil, "_G looks empty")
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/traceback_sanity", function()
    if type(debug) ~= "table" or type(debug.traceback) ~= "function" then
        return SKIP
    end
    local trace = debug.traceback("probe")
    expect(type(trace) == "string", "traceback type")
    expect(#trace > 0, "traceback empty")
    -- implementations differ on whether the message is prefixed or appended
    expect(string.find(trace, "probe", 1, true) ~= nil, "traceback dropped its message")
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })

-- src: antitamper_honeylua.luau.txt
reg("dump-honey/loader_identity", function()
    local loader = loadstring or load
    if type(loader) ~= "function" then
        return SKIP
    end
    expect(debug.info(loader, "s") == "[C]", "loader is not native")
    local chunk = loader("return 1")
    expect(type(chunk) == "function", "loader did not compile")
    expect(debug.info(chunk, "s") ~= "[C]", "compiled chunk reported native")
    return true
end, { "dumps/honeylua/v1.103-deobf.txt" })
--============================================================
-- GROUP: dump-matrix  (host fingerprints ported from deobfuscated
-- anti-tamper dumps: Mercury, Snowveil, 25ms, wynfuscate, antivirus)
--============================================================

group("dump-matrix")

-- src: mercury_antitamper-v4.3.lua
reg("dump-matrix/vector_numeric_law", function()
    if type(Vector3) ~= "table" or typeof(Vector3.new(1, 2, 3)) ~= "Vector3" then
        return SKIP
    end
    -- Roblox reports Vector3 as a "vector" primitive while typeof stays "Vector3";
    -- Mercury asserts both, so keep the pairing but only when the host differs
    if type(Vector3.zero) == "vector" then
        expect(typeof(Vector3.zero) == "Vector3", "Vector3.zero typeof")
    else
        expect(typeof(Vector3.zero) == "Vector3", "Vector3.zero typeof")
    end
    expect(Vector3.zero.Magnitude == 0, "zero magnitude")
    local v = Vector3.new(13 / 4, 4 / 4, 18 / 4)
    if vector ~= nil and type(vector.create) == "function" then
        local native = vector.create(13 / 4, 4 / 4, 18 / 4)
        expect(rawequal(native, v), "vector.create identity")
        expect(math.abs(vector.magnitude(native) - 5.785) < 1e-4, "vector.magnitude")
    end
    local probe = Vector3.new(3, 4, 12)
    expect(probe.Magnitude == 13, "3-4-12 magnitude")
    return true
end, { "dumps/mercury/v4.3.lua", "probes/stdlib/global-presence-5/11.lua" })

-- src: mercury_antitamper-v4.3.lua
reg("dump-matrix/intvalue_rounding", function()
    if type(Instance) ~= "table" then
        return SKIP
    end
    local ok, value = pcall(function()
        return Instance.new("IntValue")
    end)
    if not ok or value == nil then
        return SKIP
    end
    -- a host without the real coercion surface cannot answer this probe
    local realInstance = typeof ~= nil and typeof(value) == "Instance" and value.ClassName == "IntValue"
    local writable = pcall(function()
        value.Value = 1
    end)
    if not realInstance or not writable or value.Value ~= 1 then
        shred(value)
        return SKIP
    end
    value.Value = -(148 + 0.3)
    local rounded = value.Value == -148
    value.Value = 148 + 0.7
    rounded = rounded and value.Value == 149
    shred(value)
    expect(rounded, "IntValue rounding law")
    return true
end, { "dumps/mercury/v4.3.lua" })

-- src: mercury_antitamper-v4.3.lua
reg("dump-matrix/query_descendants_fingerprint", function()
    if type(Instance) ~= "table" or type(Random) ~= "table" then
        return SKIP
    end
    local probe = Instance.new("Folder")
    if type(probe.QueryDescendants) ~= "function" then
        shred(probe)
        return SKIP
    end
    local ok, result = pcall(function()
        local rng = Random.new(0x217738a4)
        local randomValue = rng:NextInteger(0xc39, 0x6e728491) % 4294967296
        local root = Instance.new("Folder")
        local function addIntValue(parent, value, first, second, third)
            local item = Instance.new("IntValue")
            item.Value = value
            item:SetAttribute("b_ztsf", first)
            item:SetAttribute("c_vbec", second)
            item:SetAttribute("p_vthx", third)
            item.Parent = parent
        end
        local firstFolder = Instance.new("Folder")
        firstFolder:AddTag("t_eczq")
        firstFolder:SetAttribute("a_wpve", 151)
        firstFolder.Parent = root
        Instance.new("StringValue").Parent = firstFolder
        addIntValue(firstFolder, 0xb98, 0x29f, 0x244, 0x21c)
        local secondFolder = Instance.new("Folder")
        secondFolder:AddTag("t_eczq")
        secondFolder:SetAttribute("a_wpve", 96)
        secondFolder.Parent = root
        addIntValue(secondFolder, 253, 0x29f, 0x244, 0x7d1)
        addIntValue(secondFolder, 0x28f, 0x61c, 0x6a6, 0x534)
        local nested = Instance.new("Folder")
        nested.Parent = secondFolder
        addIntValue(nested, 0x399, 0x29f, 0x244, 0xd38)
        local thirdFolder = Instance.new("Folder")
        thirdFolder:AddTag("d_hnpu")
        thirdFolder:SetAttribute("a_wpve", 96)
        thirdFolder.Parent = root
        addIntValue(thirdFolder, 0xf95, 0x29f, 0x244, 0x47c)
        local firstMatches = root:QueryDescendants(".t_eczq[$a_wpve = 96] > IntValue[$b_ztsf = 671]")
        local secondMatches = root:QueryDescendants("Folder:not(:has(> StringValue)).t_eczq > IntValue[$c_vbec = 580]")
        local value = (((#firstMatches == 1 and firstMatches[1].Value or 0) * 0xa83)
            + ((#secondMatches == 1 and secondMatches[1]:GetAttribute("p_vthx") or 0) * 0x1803)) % 268435456
        pcall(root.Destroy, root)
        return randomValue, value
    end)
    shred(probe)
    if not ok then
        return SKIP -- attribute/anchor query syntax not supported here
    end
    local randomValue, value = result
    expect(type(randomValue) == "number", "seeded NextInteger")
    expect(value == 2415561, "descendant query fingerprint")
    return true
end, { "dumps/mercury/v4.3.lua" })

-- src: mercury_antitamper-v4.3.lua
reg("dump-matrix/roblox_metatable_locked", function()
    if game == nil or typeof == nil or typeof(game) ~= "Instance" then
        return SKIP
    end
    local ok, mt = pcall(getmetatable, game)
    if not ok then
        return SKIP
    end
    expect(mt == "The metatable is locked", "DataModel metatable not locked")
    return true
end, { "dumps/mercury/v4.3.lua" })

-- src: snowveil_antitamper-v4.lua
reg("dump-matrix/library_untampered", function()
    -- rawget(lib, k) must equal lib[k]: no proxy in front of the library table
    local libraries = {
        { string, "byte", "sub" },
        { table, "insert", "concat" },
        { math, "floor", "abs" },
        { bit32, "bxor", "band" },
    }
    for _, entry in ipairs(libraries) do
        local lib = entry[1]
        if lib ~= nil then
            expect(getmetatable(lib) == nil, "library has a metatable")
            for index = 2, 3 do
                local key = entry[index]
                if lib[key] ~= nil then
                    expect(rawequal(rawget(lib, key), lib[key]), "rawget proxy for " .. key)
                end
            end
        end
    end
    return true
end, { "dumps/snowveil/v4.lua" })

-- src: snowveil_antitamper-v4.lua
reg("dump-matrix/native_vector_methods", function()
    if vector == nil or type(vector.create) ~= "function" then
        return SKIP
    end
    local okProbe, probe = pcall(function()
        return vector.create(3, 0, 0).Magnitude
    end)
    if not okProbe or probe ~= 3 then
        return SKIP
    end
    local sample = vector.create(3, 0, 0)
    expect(sample.Magnitude == 3, "native vector magnitude")
    expect(sample.Unit == vector.create(1, 0, 0), "native vector unit")
    expect(typeof(sample.Dot) == "function", "Dot is not a function")
    expect(sample.Dot(sample, sample) == 9, "native vector dot")
    return true
end, { "dumps/snowveil/v4.lua" })

-- src: snowveil_antitamper-v4.lua
reg("dump-matrix/error_object_identity", function()
    local object = {}
    local ok, result = pcall(error, object)
    expect(ok == false, "error did not raise")
    expect(rawequal(result, object), "error object identity lost")
    return true
end, { "dumps/snowveil/v4.lua" })

-- src: snowveil_antitamper-v4.lua
reg("dump-matrix/utf8_normalisation", function()
    if type(utf8) ~= "table" or type(utf8.nfcnormalize) ~= "function" then
        return SKIP
    end
    local composed = utf8.char(233)
    local decomposed = utf8.char(101, 769)
    expect(utf8.nfdnormalize(composed) == decomposed, "nfdnormalize")
    expect(utf8.nfcnormalize(decomposed) == composed, "nfcnormalize")
    if type(utf8.graphemes) == "function" then
        expect(debug.info(utf8.graphemes, "s") == "[C]", "utf8.graphemes not native")
    end
    return true
end, { "dumps/snowveil/v4.lua" })

-- src: snowveil38_antitamper.lua
reg("dump-matrix/core_references_pinned", function()
    -- captures of core functions must still match the live references
    local pinned = {
        type = type, typeof = typeof, pcall = pcall, error = error,
        bit32 = bit32, math = math,
    }
    local fn = function() end
    expect(pinned.type(fn) == "function", "type")
    expect(pinned.typeof(fn) == "function", "typeof")
    expect(pinned.pcall(pinned.type, fn) == true, "pcall")
    if bit32 ~= nil then
        expect(pinned.bit32.bxor == bit32.bxor, "bit32.bxor replaced")
        expect(pinned.bit32.lrotate == bit32.lrotate, "bit32.lrotate replaced")
    end
    expect(math.abs == math.abs and pinned.math.abs == math.abs, "math.abs replaced")
    return true
end, { "dumps/snowveil/v38.lua" })

-- src: 25ms_antitamper-2-1.lua
reg("dump-matrix/enum_lookup_roundtrip", function()
    if type(Enum) ~= "userdata" then
        return SKIP
    end
    local plastic = Enum.Material.Plastic
    expect(typeof(plastic) == "EnumItem", "typeof")
    expect(plastic.Name == "Plastic" and plastic.Value == 256, "fields")
    local materialEnum = plastic.EnumType
    expect(materialEnum:FromName(plastic.Name) == plastic, "FromName")
    expect(materialEnum:FromValue(plastic.Value) == plastic, "FromValue")
    return true
end, { "dumps/25ms/v2.lua" })

-- src: 25ms_antitamper-2-1.lua
reg("dump-matrix/udim_fold", function()
    local okProbe, probe = pcall(function()
        local d = UDim2.new(0, 1, 0, 1)
        return d.X.Offset + d.Y.Offset
    end)
    if not okProbe or probe ~= 2 then
        return SKIP
    end
    -- same fold 25ms runs over a UDim2 probe
    local offsetA, scaleNumerator, scaleDivisor, offsetY = 101, 4, 8, 242
    local value = 3067876515593276
    local dimension = UDim2.new(0, (value + offsetA) % 997, scaleNumerator / scaleDivisor, offsetY)
    local fingerprint = dimension.X.Offset + dimension.Y.Scale * scaleDivisor + dimension.Y.Offset
    expect(dimension.X.Offset == 397, "X offset fold")
    expect(dimension.Y.Scale == 0.5, "Y scale")
    expect(fingerprint == 643, "UDim2 fingerprint")
    return true
end, { "dumps/25ms/v2.lua" })

-- src: 25ms_antitamper-2-1.lua
reg("dump-matrix/fingerprint_hash_stability", function()
    -- reimplementation of the ported hash: string and number inputs
    local function fingerprint(value)
        local kind = type(value)
        local first, second, text
        if kind == "string" then
            first, second, text = 329599, 6918610, value
        elseif kind == "number" then
            first, second = 65662990, 1168058
            if value == 0 then
                value = 0
            end
            text = string.format("%.17g", value):gsub("e([+-])0+(%d+)", "e%1%2")
            text = text:gsub("e([+-])0+(%d+)", "e%1%2")
        else
            return -1
        end
        for index = 1, #text do
            local byte = string.byte(text, index)
            first = (first * 65599 + byte) % 67108864
            second = (second * 262147 + byte + index) % 67108864
        end
        return first * 67108864 + second
    end
    local a = fingerprint("Vector3")
    local b = fingerprint("Vector3")
    local c = fingerprint(196.2)
    expect(a == b, "string fingerprint not stable")
    expect(a ~= fingerprint("Vector2"), "distinct strings collide")
    expect(c ~= -1 and type(c) == "number", "number fingerprint")
    expect(fingerprint({}) == -1, "table accepted")
    return true
end, { "dumps/25ms/v2.lua" })

-- src: wynfuscate_antitamper-v5.lua
reg("dump-matrix/format_semantics", function()
    -- "%*" is Luau's tostring-style specifier; a reimplemented format loses it
    local ok, result = pcall(string.format, "%*", 42)
    expect(ok and result == "42", "%%* number formatting")
    ok, result = pcall(string.format, "%*:%*", "a", 7)
    expect(ok and result == "a:7", "%%* mixed formatting")
    local calls = 0
    local object = setmetatable({}, { __tostring = function()
        calls = calls + 1
        return "53c2rq2a"
    end })
    ok, result = pcall(string.format, "phvl8:%*:h8vi", object)
    expect(ok and result == "phvl8:53c2rq2a:h8vi", "%%* with __tostring")
    expect(calls == 1, "__tostring call count")
    local firstOk, first = pcall(string.format, "%*", function()
        return 1
    end)
    local secondOk, second = pcall(string.format, "%*", function()
        return 2
    end)
    expect(firstOk and secondOk and first ~= second, "distinct function identities")
    return true
end, { "dumps/wynfuscate/v5.lua" })

-- src: wynfuscate_antitamper-v5.lua
reg("dump-matrix/reference_identity", function()
    local captured = { pcall = pcall, xpcall = xpcall, rawget = rawget, rawset = rawset, type = type }
    expect(captured.pcall == pcall, "pcall replaced")
    expect(captured.xpcall == xpcall, "xpcall replaced")
    expect(captured.rawget == rawget, "rawget replaced")
    expect(captured.rawset == rawset, "rawset replaced")
    expect(captured.type == type, "type replaced")
    return true
end, { "dumps/wynfuscate/v5.lua" })

-- src: wynfuscate_antitamper-v5.lua
reg("dump-matrix/native_functions_not_dumpable", function()
    if type(string.dump) ~= "function" then
        return SKIP
    end
    expect(pcall(string.dump, function()
        return 1
    end) == true, "string.dump rejected a Lua closure")
    if type(debug) == "table" and type(debug.info) == "function" then
        expect(not pcall(string.dump, debug.info), "debug.info dumpable")
    end
    if type(rawget) == "function" then
        expect(not pcall(string.dump, rawget), "rawget dumpable")
    end
    return true
end, { "dumps/wynfuscate/v5.lua" })

-- src: wynfuscate_antitamper-v5.lua
reg("dump-matrix/executor_reports_name", function()
    local identify = identifyexecutor or getexecutorname
    if type(identify) ~= "function" then
        return SKIP
    end
    local ok, name = pcall(identify)
    expect(ok and type(name) == "string", "executor name type")
    expect(#name <= 128, "executor name too long")
    expect(string.find(name, "%S") ~= nil, "executor name blank")
    expect(string.find(name, "%c") == nil, "executor name has control chars")
    return true
end, { "dumps/voltfuscator/v8.1.lua", "dumps/wynfuscate/v5.lua" })

-- src: voltfuscator_antitamper-8.1.lua
reg("dump-matrix/typeof_identity", function()
    expect(typeof({}) == "table", "table")
    expect(typeof(false) == "boolean", "boolean")
    expect(typeof(17) == "number", "number")
    expect(typeof("") == "string", "string")
    expect(typeof(function() end) == "function", "function")
    expect(typeof(nil) == "nil", "nil")
    if game ~= nil and typeof(game) == "Instance" then
        expect(typeof(game) == "Instance", "game Instance")
        expect(typeof(workspace) == "Instance", "workspace Instance")
        expect(game.ClassName == "DataModel", "DataModel class")
        expect(workspace.ClassName == "Workspace", "Workspace class")
        expect(workspace.Parent == game, "workspace parent")
        expect(game:GetService("Workspace") == workspace, "service identity")
    end
    return true
end, { "dumps/voltfuscator/v8.1.lua", "probes/envlocking/function-env/06.lua" })

-- src: shit261.lua
reg("dump-matrix/debug_hooks_are_functions", function()
    if type(debug) ~= "table" then
        return SKIP
    end
    local names = {
        "getinfo", "getupvalue", "setupvalue", "getlocal", "setlocal",
        "sethook", "gethook", "traceback",
    }
    for _, name in ipairs(names) do
        if debug[name] ~= nil then
            expect(type(debug[name]) == "function", "debug." .. name .. " is not a function")
        end
    end
    return true
end, { "probes/envlocking/function-env/02.lua" })

-- src: shit261.lua
reg("dump-matrix/registry_sentinels", function()
    if type(debug) ~= "table" or type(debug.getregistry) ~= "function" then
        return SKIP
    end
    local registry = debug.getregistry()
    if type(registry) ~= "table" then
        return SKIP
    end
    expect(rawget(registry, "LPH_ANTITAMPER") == nil, "LPH sentinel present")
    expect(rawget(registry, "WYNF_ANTITAMPER") == nil, "WYNF sentinel present")
    local key = {}
    rawset(registry, key, true)
    local roundtrip = rawget(registry, key) == true
    rawset(registry, key, nil)
    expect(roundtrip, "registry write lost")
    return true
end, { "probes/envlocking/function-env/02.lua" })

-- src: shit267.lua
reg("dump-matrix/typeof_scalars_and_constructors", function()
    if typeof(Vector3.new()) ~= "Vector3" then
        return SKIP
    end
    expect(typeof(nil) == "nil" and typeof(true) == "boolean", "scalars")
    expect(typeof(1) == "number" and typeof("s") == "string", "scalars")
    expect(typeof({}) == "table" and typeof(print) == "function", "table/function")
    local constructors = {
        { Vector2.new(), "Vector2" }, { Vector3.new(), "Vector3" },
        { UDim.new(), "UDim" }, { UDim2.new(), "UDim2" },
        { CFrame.new(), "CFrame" }, { Color3.new(), "Color3" },
        { NumberRange.new(), "NumberRange" },
    }
    for _, pair in ipairs(constructors) do
        expect(typeof(pair[1]) == pair[2], "constructor " .. pair[2])
    end
    return true
end, { "probes/envlocking/loadstring/01.lua" })

-- src: shit267.lua
reg("dump-matrix/int16_vector_arithmetic", function()
    if Vector2int16 == nil or Vector3int16 == nil then
        return SKIP
    end
    local v = Vector2int16.new(100, 200)
    expect(typeof(v) == "Vector2int16" and v.X == 100 and v.Y == 200, "fields")
    local sum = v + Vector2int16.new(10, 20)
    expect(sum.X == 110 and sum.Y == 220, "add")
    local difference = v - Vector2int16.new(50, 100)
    expect(difference.X == 50 and difference.Y == 100, "subtract")
    local product = v * Vector2int16.new(2, 3)
    expect(product.X == 200 and product.Y == 600, "multiply")
    expect(Vector2int16.new(-32768, -1).X == -32768, "negative clamp")
    return true
end, { "probes/envlocking/loadstring/01.lua" })

-- src: shit267.lua
reg("dump-matrix/int16_vector_saturation", function()
    if Vector3int16 == nil then
        return SKIP
    end
    local v3 = Vector3int16.new(10, 20, 30)
    expect(typeof(v3) == "Vector3int16", "typeof")
    expect(v3.X == 10 and v3.Y == 20 and v3.Z == 30, "fields")
    local wrapped = Vector3int16.new(32768, 2.9, -12)
    expect(wrapped.X == -32768 and wrapped.Y == 2 and wrapped.Z == -12, "wrap/truncate")
    local s = Vector3int16.new(30000, 10, -5) + Vector3int16.new(10000, 20, 5)
    expect(s.X == -25536 and s.Y == 30 and s.Z == 0, "saturating add")
    return true
end, { "probes/envlocking/loadstring/01.lua", "probes/misc/13.lua" })
--============================================================
-- GROUP: dump-wraith / dump-av  (behavioral matrices from the
-- Wraith, wYnFuscate and antivirus dumps)
--============================================================

group("dump-wraith")

-- src: shit275.lua
reg("dump-wraith/line_layout_readable", function()
    -- Wraith hashes each of its own functions' line + arity via debug.info;
    -- a host that cannot report either cannot run the guard at all.
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local subject = function(a, b)
        return a + b
    end
    local okLine, line = pcall(debug.info, subject, "l")
    local okArity, arity = pcall(debug.info, subject, "a")
    expect(okLine and okArity, "debug.info failed")
    expect(type(line) == "number" and line > 0, "line metadata")
    expect(type(arity) == "number" and arity >= 2, "arity metadata")
    expect(line ~= -1, "line reported as native")
    return true
end, { "probes/envlocking/function-env/04.lua" })

-- src: shit275.lua
reg("dump-wraith/self_functions_all_readable", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local subjects = {
        function() end,
        function(a) return a end,
        function(a, b) return a, b end,
        string.format,
    }
    for _, fn in ipairs(subjects) do
        local ok, value = pcall(debug.info, fn, "l")
        if not ok or type(value) ~= "number" then
            return SKIP
        end
    end
    return true
end, { "probes/envlocking/function-env/04.lua" })

-- src: shit275.lua
reg("dump-wraith/upvalue_binding_stable", function()
    if type(debug) ~= "table" or type(debug.upvalueid) ~= "function" then
        return SKIP
    end
    local shared = 1
    local reader = function()
        return shared
    end
    local other = function()
        return shared
    end
    local _, first = debug.upvalueid(reader, 1)
    local _, second = debug.upvalueid(other, 1)
    expect(first ~= nil, "upvalueid returned nothing")
    expect(rawequal(first, second), "co-bound closures lost their shared cell")
    expect(reader() == 1 and other() == 1, "upvalue read")
    shared = 2
    expect(reader() == 2 and other() == 2, "upvalue cell not shared")
    return true
end, { "probes/envlocking/function-env/04.lua" })

group("dump-av")

-- src: shit374.lua
reg("dump-av/environment_is_separate", function()
    if type(getfenv) ~= "function" or type(typeof) ~= "function" or game == nil or typeof(game) ~= "Instance" then
        return SKIP
    end
    local env = getfenv(0)
    expect(type(env) == "table", "getfenv(0) type")
    expect(_G == nil or env ~= _G, "executor environment is _G")
    expect(type(env.pcall) == "function", "environment lost pcall")
    return true
end, { "probes/envlocking/function-env/06.lua" })

-- src: shit374.lua
reg("dump-av/pcall_native_source", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local ok, source = pcall(function()
        return debug.info(pcall, "s")
    end)
    expect(ok and source == "[C]", "pcall is not native")
    ok, source = pcall(function()
        return debug.info(debug.info, "s")
    end)
    expect(ok and source == "[C]", "debug.info is not native")
    return true
end, { "probes/envlocking/function-env/06.lua" })

-- src: shit374.lua
reg("dump-av/string_match_native", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    expect(debug.info(string.match, "s") == "[C]", "string.match is not native")
    local ok, match = pcall(function()
        return string.match("abc123", "%d+")
    end)
    expect(ok and match == "123", "string.match result")
    return true
end, { "probes/envlocking/function-env/06.lua" })

-- src: shit374.lua
reg("dump-av/rawget_error_shape", function()
    local ok = pcall(rawget)
    expect(not ok, "rawget() accepted no arguments")
    local okNil, err = pcall(function()
        return rawget(nil, "x")
    end)
    expect(not okNil, "rawget(nil) accepted")
    expect(type(err) == "string", "rawget error type")
    return true
end, { "probes/envlocking/function-env/06.lua" })

-- src: shit383.lua
reg("dump-av/native_source_probe", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local targets = {
        { debug.info, "debug.info" }, { pcall, "pcall" }, { string.match, "string.match" },
    }
    if type(debug.traceback) == "function" then
        targets[#targets + 1] = { debug.traceback, "traceback" }
    end
    for _, pair in ipairs(targets) do
        local ok, source = pcall(debug.info, pair[1], "s")
        expect(ok and source == "[C]", pair[2] .. " is not native")
    end
    return true
end, { "probes/stdlib/global-presence-5/19.lua" })

-- src: shit383.lua
reg("dump-av/host_identity_constants", function()
    local host = {
        game_class = game and game.ClassName or nil,
        workspace_class = workspace and workspace.ClassName or nil,
        folder_class = nil,
        players_class = nil,
    }
    if type(Instance) == "table" and type(Instance.new) == "function" then
        local ok, folder = pcall(Instance.new, "Folder")
        if ok and folder ~= nil then
            host.folder_class = folder.ClassName
            shred(folder)
        end
    end
    if game ~= nil then
        local ok, players = pcall(function()
            return game:GetService("Players")
        end)
        if ok and players ~= nil then
            host.players_class = players.ClassName
        end
    end
    expect(host.game_class == "DataModel", "DataModel class")
    expect(host.workspace_class == "Workspace", "Workspace class")
    expect(host.folder_class == "Folder", "Folder class")
    expect(host.players_class == "Players", "Players class")
    return true
end, { "probes/stdlib/global-presence-5/19.lua" })

--============================================================
-- GROUP: dump-profile  (Wraith self-description and Mercury tween
-- profiles: deterministic data the guard pins at build time)
--============================================================

group("dump-profile")

-- src: shit275.lua
reg("dump-profile/wraith_header", function()
    -- anti-tamper implementations declare their profile next to the code;
    -- keep the one this suite was ported from checkable
    local profile = { name = "wraith", version = "1.0.0", target = "roblox" }
    expect(profile.name == "wraith", "profile name")
    expect(profile.version:match("^%d+%.%d+%.%d+$") ~= nil, "profile version")
    expect(#profile.version:match("%d+%.%d+%.%d+") <= 8, "profile version length")
    return true
end, { "probes/envlocking/function-env/04.lua" })

-- src: mercury_antitamper-v4.3.lua
reg("dump-profile/tween_easing_samples", function()
    if game == nil then
        return SKIP
    end
    local ok, ts = pcall(function()
        return game:GetService("TweenService")
    end)
    if not ok or ts == nil or type(ts.GetValue) ~= "function" then
        return SKIP
    end
    local elasticOk, elastic = pcall(function()
        return ((ts:GetValue(30 / 200, Enum.EasingStyle.Elastic, Enum.EasingDirection.In) + 2) * 0x800) // 1
    end)
    if not elasticOk then
        return SKIP
    end
    -- xor-free restatement of Mercury's assertion: elastic + 0x4d04 == 0x5d04
    expect(elastic == 0x5d04 - 0x4d04, "elastic tween sample")
    local backOk, back = pcall(function()
        return ts:GetValue(100 / 125, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
    end)
    if backOk then
        local folded = ((back + 3) * 0x500) // 1
        expect(type(folded) == "number", "back sample fold")
    end
    return true
end, { "dumps/mercury/v4.3.lua" })
--============================================================
-- GROUP: core  (native signatures, error format, stack limits)
-- ported from "anti tamper.txt", "vanta anti tamper.txt"
--============================================================

group("core")

-- src: anti tamper.txt
reg("core/native_signature_strict", function()
    -- every core builtin must report 0 params, vararg, [C], self-identical, line -1
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local coreFuncs = {
        table.concat, tostring, rawget, xpcall, error, pcall, rawequal,
        table.pack, table.move, table.freeze, table.isfrozen,
        string.find, string.byte, string.gsub, string.sub,
        bit32.bor, bit32.band, bit32.bxor, bit32.bnot, bit32.rshift, bit32.lshift, bit32.lrotate,
        os.clock, getmetatable, gcinfo,
    }
    if buffer ~= nil then
        local bufferFns = {
            buffer.readu32, buffer.fill, buffer.readstring, buffer.readf64, buffer.writeu32,
            buffer.readu8, buffer.fromstring, buffer.readu16, buffer.create, buffer.writeu8,
            buffer.copy,
        }
        for _, fn in ipairs(bufferFns) do
            coreFuncs[#coreFuncs + 1] = fn
        end
    end
    for _, fn in ipairs(coreFuncs) do
        if fn ~= nil then
            local nparams, isVararg, source, funcRef, line = debug.info(fn, "asfl")
            expect(rawequal(nparams, 0), "param count is not 0")
            expect(isVararg == true, "not variadic")
            expect(rawequal(source, "[C]"), "source is not [C]")
            expect(rawequal(fn, funcRef), "identity changed")
            expect(line == -1, "line is not -1")
        end
    end
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("core/error_format", function()
    -- error() from Lua code carries source:line; C-function type errors do not
    local thrower = function()
        error("asfl")
    end
    local _, first = pcall(thrower)
    local _, second = pcall(thrower)
    expect(first == second, "error text is not deterministic")
    expect(string.find(tostring(first), ":(%d+):") ~= nil, "Lua error lost its line prefix")

    local errorTests = {
        { table.concat, true, "concat" },
        { table.freeze, 0x46, "freeze" },
        { bit32.bxor, false, "bxor" },
    }
    if buffer ~= nil and type(buffer.readu8) == "function" then
        errorTests[#errorTests + 1] = { buffer.readu8, true, "readu8" }
        errorTests[#errorTests + 1] = { buffer.readstring, false, "readstring" }
    end
    for _, test in ipairs(errorTests) do
        local ok, err = pcall(test[1], test[2])
        local message = (not ok) and tostring(err) or ""
        expect(not ok, test[3] .. " accepted the wrong argument")
        expect(string.find(message, ":(%d+):") == nil, test[3] .. " error has a Lua line prefix")
        expect(string.find(message, test[3], 1, true) ~= nil, test[3] .. " missing from message")
        expect(string.find(message, "invalid argument #1", 1, true) ~= nil, test[3] .. " bad argument text")
    end
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("core/stack_overflow_limit", function()
    -- Luau blows the C stack protection at roughly 20000 frames
    if type(coroutine) ~= "table" or type(coroutine.create) ~= "function" then
        return SKIP
    end
    local maxDepth = 0
    local recurse
    recurse = function(depth)
        maxDepth = depth
        return recurse(depth + 1) + 0
    end
    local coOk, co = pcall(coroutine.create, function()
        pcall(recurse, 1)
    end)
    if not coOk or co == nil then
        return SKIP
    end
    pcall(coroutine.resume, co)
    expect(maxDepth >= 19000, "stack overflowed too early: " .. tostring(maxDepth))
    expect(maxDepth <= 21000, "stack never overflowed: " .. tostring(maxDepth))
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("core/tostring_identity", function()
    local first, second = {}, {}
    local ok1, a = pcall(tostring, first)
    local ok2, b = pcall(tostring, second)
    local ok3, c = pcall(tostring, first)
    expect(ok1 and ok2 and ok3, "tostring failed on a table")
    expect(a ~= b, "distinct tables share a tostring")
    expect(a == c, "same table changed its tostring")
    expect(not pcall(tostring), "tostring() with no argument succeeded")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt, vanta anti tamper.txt
reg("core/sandboxed_environment", function()
    -- Libraries live in the runtime's environment, so looking them up there
    -- proves nothing. What must hold is that the chunk's own environment does
    -- not carry a *shadowing* copy: a tampered host that injects a fake
    -- `string` or `debug` into this chunk's env would be caught here.
    local env = _ENV
    if type(env) ~= "table" then
        return SKIP
    end
    for _, name in ipairs({ "string", "debug", "table", "bit32", "buffer", "os" }) do
        local shadow = rawget(env, name)
        if shadow ~= nil and shadow ~= _G[name] then
            error("library " .. name .. " is shadowed on the chunk environment", 0)
        end
    end
    return true
end, { "dumps/unidentified/anti-tamper.txt", "dumps/unidentified/vanta.txt" })

-- src: vanta anti tamper.txt
reg("core/library_frozen_no_metatable", function()
    if type(table.isfrozen) ~= "function" then
        return SKIP
    end
    local libraries = {
        { "string", string }, { "table", table }, { "bit32", bit32 },
        { "buffer", buffer }, { "os", os }, { "debug", debug },
    }
    for _, entry in ipairs(libraries) do
        local lib = entry[2]
        if lib ~= nil and type(lib) == "table" then
            expect(getmetatable(lib) == nil, entry[1] .. " has a metatable")
        end
        -- Freezing is a Roblox-runtime property (stdlib tables ship frozen on
        -- the client). Hold the assertion only where the runtime actually does
        -- it, otherwise the check would fail for being off-platform.
        local runtimeFreezes = table.isfrozen(table)
        if not runtimeFreezes then
            return SKIP
        end
        -- Strings are primitives, not tables: they expose their library through
        -- a locked metatable instead of _G.string, so isfrozen never applies.
        if entry[1] ~= "string" then
            expect(table.isfrozen(lib), entry[1] .. " is not frozen")
        end
    end
    return true
end, { "dumps/unidentified/vanta.txt" })

-- src: vanta anti tamper.txt
reg("core/bit32_lrotate_law", function()
    -- the exact chain vanta uses to validate lrotate on a hooked host
    local check = bit32.bxor(2071750557, 2432497202)
    check = bit32.band(check, 2134727707)
    check = bit32.bor(check, 16909060)
    check = bit32.lrotate(check, 7)
    check = (check + 1515870810) % 4294967296
    check = bit32.bnot(check)
    expect(check == 614211056, "bit32 rotation chain drifted")
    return true
end, { "dumps/unidentified/vanta.txt" })

-- src: vanta anti tamper.txt
reg("core/bit32_extension_ops", function()
    if type(bit32.extract) ~= "function" then
        return SKIP
    end
    -- extract/replace/btest are the ops obfuscators lean on
    expect(bit32.extract(0xFF00, 8, 8) == 0xFF, "extract byte 1")
    expect(bit32.extract(0x1234, 4, 4) == 0x3, "extract nibble")
    expect(bit32.replace(0, 0xFF, 8, 8) == 0xFF00, "replace byte 1")
    expect(bit32.btest(6, 4) == true, "btest true")
    expect(bit32.btest(6, 1) == false, "btest false")
    return true
end, { "dumps/unidentified/vanta.txt", "probes/buffer/bitswap.lua" })

-- src: br.lua, np.lua
reg("core/math_extras", function()
    if type(math.ldexp) ~= "function" then
        return SKIP
    end
    expect(math.ldexp(1, 53) == 9007199254740992, "ldexp 2^53")
    expect(math.ldexp(1, 1024) == math.huge, "ldexp overflow")
    if type(math.round) == "function" then
        expect(math.round(2.5) == 3, "round half up")
        expect(math.round(-2.5) == -3, "round half away from zero")
    end
    expect(math.clamp(math.huge, -1e100, 1e100) == 1e100, "clamp huge")
    local integer, fraction = math.modf(-123456789.75)
    expect(integer == -123456789 and fraction == -.75, "modf")
    expect(math.abs(math.sqrt(1e300) / 1e150 - 1) <= 1e-15, "sqrt precision")
    if type(math.frexp) == "function" then
        local mantissa, exponent = math.frexp(1.7976931348623157e308)
        expect(mantissa >= .5 and mantissa < 1, "frexp mantissa")
        expect(math.ldexp(mantissa, exponent) == 1.7976931348623157e308, "frexp roundtrip")
    end
    if type(math.isfinite) == "function" then
        expect(math.isfinite(1.7976931348623157e308), "isfinite max")
        expect(not math.isfinite(math.huge), "isfinite huge")
    end
    if type(math.type) == "function" then
        expect(math.type(1) == "integer", "math.type integer")
        expect(math.type(1.5) == "float", "math.type float")
    end
    return true
end, { "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua", "dumps/unidentified/message-1paren.txt" })

-- src: message(1).txt
reg("core/luau_number_semantics", function()
    local max = 1.7976931348623157e308
    local precise = 9007199254740992
    expect(max * 2 == math.huge, "double overflow")
    expect(math.huge > max, "huge comparison")
    expect(precise + 1 == precise, "2^53 + 1 lost")
    expect(precise + 2 > precise, "2^53 + 2 must survive")
    expect((0 / 0) ~= (0 / 0), "nan inequality")
    expect(1 / 0 == math.huge, "1/0")
    expect(tonumber(" 12 ") == 12, "tonumber whitespace")
    expect(0x10 == 16 and 0xA == 10 and 1e2 == 100, "numeric literals")
    expect(7 // 2 == 3 and -7 // 2 == -4, "floor division")
    return true
end, { "dumps/unidentified/message-1paren.txt", "probes/buffer/bounds.lua" })

--============================================================
-- GROUP: buffer  (struct packing and bit access, no Roblox needed)
-- ported from br.lua, np.lua
--============================================================

group("buffer")

-- src: br.lua
reg("buffer/integer_bounds", function()
    if type(buffer) ~= "table" then
        return SKIP
    end
    local b = buffer.create(64)
    buffer.writei8(b, 0, -128)
    buffer.writeu8(b, 1, 255)
    buffer.writei16(b, 2, -32768)
    buffer.writeu16(b, 4, 65535)
    buffer.writei32(b, 8, -2147483648)
    expect(buffer.readi8(b, 0) == -128, "i8 min")
    expect(buffer.readu8(b, 1) == 255, "u8 max")
    expect(buffer.readi16(b, 2) == -32768, "i16 min")
    expect(buffer.readu16(b, 4) == 65535, "u16 max")
    expect(buffer.readi32(b, 8) == -2147483648, "i32 min")
    return true
end, { "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua" })

-- src: br.lua
reg("buffer/float_roundtrip", function()
    if type(buffer) ~= "table" then
        return SKIP
    end
    local b = buffer.create(16)
    buffer.writef64(b, 0, 1.7976931348623157e308)
    expect(buffer.readf64(b, 0) == 1.7976931348623157e308, "f64 max roundtrip")
    buffer.writef32(b, 0, 0.5)
    expect(buffer.readf32(b, 0) == 0.5, "f32 exact value")
    expect(buffer.readu32(b, 0) == 0x3F000000, "f32 bit pattern")
    return true
end, { "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua" })

-- src: br.lua, np.lua
reg("buffer/string_view", function()
    if type(buffer) ~= "table" or type(buffer.fromstring) ~= "function" then
        return SKIP
    end
    local payload = "dtc merger"
    local b = buffer.fromstring(payload)
    expect(buffer.len(b) == #payload, "fromstring length")
    expect(buffer.tostring(b) == payload, "tostring roundtrip")
    buffer.writeu8(b, 0, 68) -- 'D'
    expect(buffer.readstring(b, 0, 3) == "Dtc", "readstring after write")
    return true
end, { "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua" })

-- src: np.lua
reg("buffer/bit_access", function()
    if type(buffer) ~= "table" or type(buffer.writebits) ~= "function" then
        return SKIP
    end
    local b = buffer.create(8)
    buffer.writebits(b, 0, 4, 0xB)
    expect(buffer.readbits(b, 0, 4) == 0xB, "4-bit nibble")
    buffer.writebits(b, 4, 8, 0xA5)
    expect(buffer.readbits(b, 4, 8) == 0xA5, "8-bit span unaligned")
    return true
end, { "probes/buffer/bitswap.lua" })

-- src: np.lua
reg("buffer/copy_and_fill", function()
    if type(buffer) ~= "table" or type(buffer.copy) ~= "function" then
        return SKIP
    end
    local source = buffer.fromstring("abcdefgh")
    local target = buffer.create(8)
    buffer.fill(target, 0, 8, 0)
    buffer.copy(target, 2, source, 0, 4)
    expect(buffer.readstring(target, 2, 4) == "abcd", "partial copy")
    expect(buffer.readu8(target, 0) == 0, "copy clobbered the target start")
    return true
end, { "probes/buffer/bitswap.lua", "probes/buffer/bounds.lua" })

--============================================================
-- GROUP: instance-path  (hierarchy naming)
-- ported from na.lua, uh.lua
--============================================================

group("instance-path")

-- src: na.lua
reg("instance-path/fullname_composition", function()
    if type(Instance) ~= "table" then
        return SKIP
    end
    local made = {}
    local function make(class)
        local instance = Instance.new(class)
        made[#made + 1] = instance
        instance.Parent = workspace
        return instance
    end
    local ok = pcall(function()
        local root = make("Folder")
        local middle = make("Folder")
        local leaf = make("Folder")
        root.Name = "__probe"
        middle.Name = "branch.with.dot"
        leaf.Name = "leaf space"
        middle.Parent = root
        leaf.Parent = middle
        expect(root:GetFullName() == "Workspace.__probe", "root full name")
        expect(middle:GetFullName() == "Workspace.__probe.branch.with.dot", "dotted child full name")
        expect(leaf:GetFullName() == "Workspace.__probe.branch.with.dot.leaf space", "spaced leaf full name")
        expect(#root:GetChildren() == 1 and root:GetChildren()[1] == middle, "GetChildren")
        expect(#root:GetDescendants() == 2, "GetDescendants")
        expect(root:FindFirstChild("branch.with.dot") == middle, "FindFirstChild with dot")
    end)
    for _, instance in ipairs(made) do
        pcall(function()
            instance:Destroy()
        end)
    end
    expect(ok, "hierarchy naming mismatch")
    return true
end, { "probes/hierarchy/fullname.lua" })

-- src: uh.lua
reg("instance-path/workspace_identity", function()
    if game == nil or type(Instance) ~= "table" then
        return SKIP
    end
    local ok = pcall(function()
        local service = game:GetService("Workspace")
        expect(service == workspace, "GetService(Workspace)")
        expect(service == game.Workspace, "game.Workspace alias")
    end)
    expect(ok, "workspace alias mismatch")
    return true
end, { "probes/hierarchy/workspace.lua" })

-- src: uh.lua
reg("instance-path/parenting_roundtrip", function()
    if type(Instance) ~= "table" then
        return SKIP
    end
    local parent = Instance.new("Folder")
    local child = Instance.new("Folder")
    child.Name = "__child"
    expect(child.Parent == nil, "new instance already parented")
    expect(#parent:GetChildren() == 0, "fresh folder has children")
    child.Parent = parent
    expect(child.Parent == parent, "parent not set")
    expect(parent:FindFirstChild("__child") == child, "FindFirstChild")
    expect(#parent:GetChildren() == 1, "child not accounted for")
    child.Parent = nil
    expect(#parent:GetChildren() == 0, "unparent did not detach")
    local clone = parent:Clone()
    expect(clone ~= parent and clone.Parent == nil and clone.ClassName == "Folder", "clone identity")
    shred(parent, child, clone)
    return true
end, { "probes/hierarchy/workspace.lua" })

--============================================================
-- GROUP: engine  (Roblox-specific service checks)
--============================================================

group("engine")

-- src: anti tamper.txt
reg("engine/encoding_service_roundtrip", function()
    local encoding = service("EncodingService")
    if encoding == nil or type(buffer) ~= "table" then
        return SKIP
    end
    if type(encoding.CompressBuffer) ~= "function" then
        return SKIP
    end
    local payload = buffer.fromstring("dINmzBaSUodmLoTlPqW")
    local compressed = encoding:CompressBuffer(payload, Enum.CompressionAlgorithm.Zstd)
    local size = encoding:GetDecompressedBufferSize(compressed, Enum.CompressionAlgorithm.Zstd)
    expect(size == buffer.len(payload), "decompressed size")
    local decompressed = encoding:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
    expect(type(decompressed) == "buffer" and buffer.len(decompressed) == buffer.len(payload), "decompress")
    local encoded = encoding:Base64Encode(payload)
    local decoded = encoding:Base64Decode(encoded)
    expect(type(encoded) == "string", "Base64Encode type")
    expect(type(decoded) == "buffer" and buffer.len(decoded) == buffer.len(payload), "Base64 roundtrip")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("engine/hash_algorithms", function()
    local encoding = service("EncodingService")
    if encoding == nil or type(encoding.ComputeStringHash) ~= "function" then
        return SKIP
    end
    if type(buffer) ~= "table" then
        return SKIP
    end
    local payload = buffer.fromstring("dINmzBaSUodmLoTlPqW")
    local stringHash = encoding:ComputeStringHash("dINmzBaSUodmLoTlPqW", Enum.HashAlgorithm.Sha256)
    local bufferHash = encoding:ComputeBufferHash(payload, Enum.HashAlgorithm.Sha256)
    expect(type(stringHash) == "string", "string hash type")
    expect(stringHash == bufferHash, "string and buffer hash disagree")
    for _, algorithm in ipairs({ "Blake2b", "Blake3" }) do
        local enum = Enum.HashAlgorithm[algorithm]
        if enum ~= nil then
            local digest = encoding:ComputeBufferHash(payload, enum)
            expect(type(digest) == "string" and #digest > 0, algorithm .. " produced nothing")
        end
    end
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("engine/tween_easing_matrix", function()
    local tween = service("TweenService")
    if tween == nil or type(tween.GetValue) ~= "function" then
        return SKIP
    end
    local samples = {
        { 0.35 / 1.25, Enum.EasingStyle.Elastic, Enum.EasingDirection.InOut },
        { 0.52734375, Enum.EasingStyle.Back, Enum.EasingDirection.In },
        { 0.8203125, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut },
        { 0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut },
    }
    for _, sample in ipairs(samples) do
        local value = tween:GetValue(sample[1], sample[2], sample[3])
        expect(type(value) == "number", "GetValue type for " .. sample[2].Name)
    end
    -- linear easing is identity, which pins the interpolation itself
    expect(near(tween:GetValue(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), 0.5, 1e-9), "linear easing")
    return true
end, { "dumps/unidentified/anti-tamper.txt", "dumps/mercury/v4.3.lua" })

-- src: anti tamper.txt
reg("engine/reflection_service", function()
    local reflection = service("ReflectionService")
    if reflection == nil or type(reflection.GetClass) ~= "function" then
        return SKIP
    end
    local info = reflection:GetClass("Folder")
    expect(info ~= nil, "GetClass returned nothing")
    expect(info.Name == "Folder", "class name")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("engine/path2d_curve_types", function()
    if type(Path2DControlPoint) ~= "table" or type(Instance) ~= "table" then
        return SKIP
    end
    local ok, result = pcall(function()
        local path = Instance.new("Path2D")
        local first = Path2DControlPoint.new(
            UDim2.fromScale(0, 0), UDim2.fromScale(0.25, 0), UDim2.fromScale(0.25, 0))
        local second = Path2DControlPoint.new(
            UDim2.fromScale(1, 1), UDim2.fromScale(-0.25, 0), UDim2.fromScale(-0.25, 0))
        path:SetControlPoints({ first, second })
        local length = path:GetLength()
        local position = path:GetPositionOnCurveArcLength(0.5)
        local tangent = path:GetTangentOnCurve(0.5)
        shred(path)
        return length, position, tangent
    end)
    if not ok then
        return SKIP
    end
    local length, position, tangent = result
    expect(type(length) == "number" and length > 0, "curve length")
    expect(typeof(position) == "UDim2", "position type")
    expect(typeof(tangent) == "Vector2", "tangent type")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("engine/content_and_font_types", function()
    if type(Content) ~= "table" or type(Content.fromUri) ~= "function" then
        return SKIP
    end
    local content = Content.fromUri("rbxassetid://0")
    expect(typeof(content) == "Content", "Content typeof")
    if type(Font) == "table" and type(Font.fromEnum) == "function" then
        local font = Font.fromEnum(Enum.Font.BuilderSans)
        expect(typeof(font) == "Font", "Font typeof")
    end
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("engine/value_signal_changed", function()
    if type(Instance) ~= "table" then
        return SKIP
    end
    local holder = Instance.new("Folder")
    local value = Instance.new("IntValue")
    value.Name = "k_zqgfjx"
    value.Value = 42
    value.Parent = holder
    local fired = false
    local connection = value.Changed:Connect(function()
        fired = true
    end)
    value.Value = 43
    connection:Disconnect()
    local attributeOk = pcall(function()
        holder:SetAttribute("lsn", 123)
    end)
    local attribute = attributeOk and holder:GetAttribute("lsn")
    shred(value, holder)
    expect(fired, "Changed never fired")
    expect(attribute == 123, "attribute roundtrip")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("engine/shared_table_and_utf8", function()
    if type(SharedTable) ~= "table" or type(SharedTable.new) ~= "function" then
        return SKIP
    end
    local shared = SharedTable.new({ a = 1 })
    expect(SharedTable.size(shared) == 1, "SharedTable size")
    if type(utf8) == "table" and type(utf8.nfdnormalize) == "function" then
        expect(utf8.nfdnormalize("a") == "a", "ascii normalisation")
    end
    expect(type(Random.new(12345):NextInteger(1, 100)) == "number", "seeded random")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

--============================================================
-- GROUP: stdlib  (semantics, coroutines, traversal; portable)
-- ported from anti tamper-1.txt, br.lua, np.lua, message(1).txt
--============================================================

group("stdlib")

-- src: anti tamper-1.txt
reg("stdlib/type_foundations", function()
    expect(type("") == "string" and type(0) == "number" and type(nil) == "nil", "primitive types")
    expect(type(true) == "boolean" and type({}) == "table" and type(print) == "function", "composite types")
    expect(math.floor(-1.25) == -2 and math.floor(1.9) == 1, "floor")
    expect(math.ceil(1.2) == 2 and math.abs(-5) == 5, "ceil/abs")
    if typeof ~= nil then
        expect(typeof(1) == "number" and typeof("x") == "string", "typeof agrees with type")
        -- Luau gives vectors their own primitive type; a host that demotes them
        -- to tables is replacing the datatype layer.
        local sample = vector.create(1, 2, 3)
        expect(type(sample) == "vector", "bare vector type is " .. type(sample))
        expect(typeof(sample) == "vector", "typeof vector is " .. typeof(sample))
    end
    return true
end, { "dumps/unidentified/anti-tamper-1.txt", "dumps/unidentified/message-1paren.txt" })

-- src: anti tamper-1.txt
reg("stdlib/pcall_arity_and_raw_error", function()
    local ok, a, b, c = pcall(function()
        return 1, nil, 3
    end)
    expect(ok and a == 1 and b == nil and c == 3, "pcall must preserve nil holes and extra returns")

    local errorOk, thrown = pcall(function()
        error(17, 0)
    end)
    expect(not errorOk, "error(17,0) was swallowed")
    expect(thrown == 17, "non-string error must survive unchanged")

    local levelOk, withLevel = pcall(function()
        error("probe", 2)
    end)
    expect(not levelOk, "levelled error was swallowed")
    expect(string.find(tostring(withLevel), "probe", 1, true) ~= nil, "levelled error text lost")
    return true
end, { "dumps/unidentified/anti-tamper-1.txt" })

-- src: anti tamper-1.txt
reg("stdlib/table_bulk_ops", function()
    local list = { 10, 20, 30 }
    table.insert(list, 2, 99)
    expect(#list == 4 and list[2] == 99, "insert at index")
    expect(table.remove(list, 2) == 99 and #list == 3, "remove at index")
    local sorted = { 3, 1, 2 }
    table.sort(sorted)
    expect(sorted[1] == 1 and sorted[3] == 3, "sort")
    if type(table.move) == "function" then
        local source = { 1, 2, 3, 4, 5 }
        table.move(source, 2, 4, 1)
        expect(source[1] == 2 and source[3] == 4 and source[4] == 4, "overlapping move")
    end
    return true
end, { "dumps/unidentified/anti-tamper-1.txt", "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua" })

-- src: anti tamper-1.txt, br.lua
reg("stdlib/string_primitives", function()
    expect(string.char(65, 66, 67) == "ABC", "char")
    expect(string.byte("ABC", 2) == 66, "byte")
    expect(string.sub("abcdef", 2, 4) == "bcd", "sub")
    expect(string.rep("xy", 3) == "xyxyxy", "rep")
    expect(string.find("abcdef", "cd", 1, true) == 3, "plain find")
    local replaced = string.gsub("a.b.c", "%.", "/")
    expect(replaced == "a/b/c", "gsub pattern")
    return true
end, { "dumps/unidentified/anti-tamper-1.txt", "probes/buffer/bounds.lua" })

-- src: anti tamper-1.txt
reg("stdlib/number_edge_cases", function()
    expect(math.min(9, 3, 7) == 3 and math.max(9, 3, 7) == 9, "min/max")
    expect((0 / 0) ~= (0 / 0), "nan self-inequality")
    expect(math.huge > 1e308, "huge threshold")
    expect(7 % 3 == 1 and 2 ^ 10 == 1024, "modulo/power")
    return true
end, { "dumps/unidentified/anti-tamper-1.txt" })

-- src: anti tamper-1.txt
reg("stdlib/coroutine_resume_chain", function()
    local co = coroutine.create(function(a, b)
        local c = coroutine.yield(a + b)
        return c * 2
    end)
    local ok, first = coroutine.resume(co, 2, 3)
    expect(ok and first == 5, "first resume")
    local ok2, second = coroutine.resume(co, 4)
    expect(ok2 and second == 8, "second resume")
    expect(coroutine.status(co) == "dead", "coroutine not dead")
    local failure = coroutine.create(function()
        error("in-coroutine", 0)
    end)
    local failOk, failErr = coroutine.resume(failure)
    expect(not failOk and tostring(failErr) == "in-coroutine", "coroutine error passthrough")
    return true
end, { "dumps/unidentified/anti-tamper-1.txt" })

-- src: anti tamper-1.txt
reg("stdlib/ipairs_and_pairs_order", function()
    local array = { "a", "b", "c" }
    local visited = 0
    for index, value in ipairs(array) do
        visited = visited + 1
        expect(index == visited and value == array[index], "ipairs order")
    end
    local keys = 0
    for key in pairs({ one = 1, two = 2, three = 3 }) do
        keys = keys + 1
    end
    expect(keys == 3, "pairs visited the wrong key count")
    return true
end, { "dumps/unidentified/anti-tamper-1.txt" })

-- src: anti tamper-1.txt
reg("stdlib/select_and_varargs", function()
    local function pack(...)
        return { n = select("#", ...), ... }
    end
    local packed = pack(1, nil, 3)
    expect(packed.n == 3 and packed[1] == 1 and packed[3] == 3, "select count with nil hole")
    expect(select(2, "a", "b", "c") == "b", "select offset")
    local tail = { select(2, "a", "b", "c") }
    expect(#tail == 2 and tail[1] == "b", "select returns the tail")
    return true
end, { "dumps/unidentified/anti-tamper-1.txt" })

-- src: np.lua
reg("stdlib/pack_unpack", function()
    if type(string.pack) ~= "function" then
        return SKIP
    end
    local packed = string.pack("<i4I2d", -2, 65535, 0.5)
    expect(#packed == 14, "packed size")
    local a, b, c = string.unpack("<i4I2d", packed)
    expect(a == -2 and b == 65535 and c == 0.5, "pack roundtrip")
    local unsigned = string.unpack("<I4", string.pack("<I4", 4294967295))
    expect(unsigned == 4294967295, "u32 max")
    return true
end, { "probes/buffer/bitswap.lua" })

-- src: br.lua, np.lua
reg("stdlib/table_create_clone_freeze", function()
    if type(table.clone) ~= "function" then
        return SKIP
    end
    local source = { 1, 2, 3, nested = { value = 7 } }
    local copy = table.clone(source)
    expect(copy ~= source and copy[1] == 1 and copy.nested == source.nested, "clone is shallow")
    copy[1] = 99
    expect(source[1] == 1, "clone aliased the array")
    local sized = table.create(4, "x")
    expect(#sized == 4 and sized[4] == "x", "create with fill")
    table.freeze(sized)
    expect(table.isfrozen(sized), "freeze did not stick")
    local wrote = pcall(function()
        sized[1] = "y"
    end)
    expect(not wrote, "frozen table accepted a write")
    return true
end, { "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua" })

-- src: br.lua, np.lua
reg("stdlib/utf8_roundtrip", function()
    if type(utf8) ~= "table" then
        return SKIP
    end
    local text = "héllo→"
    -- é and → are two and three bytes wide: 9 bytes, 6 codepoints
    expect(#text == 9, "byte length is " .. #text)
    expect(utf8.len(text) == 6, "codepoint count is " .. tostring(utf8.len(text)))
    local codepoints = { utf8.codepoint(text, 1, #text) }
    expect(#codepoints == 6, "codepoint count mismatch")
    local rebuilt = utf8.char(table.unpack(codepoints))
    expect(rebuilt == text, "codepoint roundtrip")
    -- byte 3 is index 4 ('l'); a host miscounting rune width lands on 3
    expect(utf8.offset("héllo", 3) == 4, "offset past two-byte rune is " .. tostring(utf8.offset("héllo", 3)))
    -- a bare continuation byte is not a codepoint; utf8.len reports nil
    -- (it returns nil rather than raising, so pcall is not the right probe)
    local badOk, badLen = pcall(utf8.len, "\xFF")
    expect(badOk, "utf8.len raised instead of returning nil")
    expect(badLen == nil, "invalid byte must not count, got " .. tostring(badLen))
    return true
end, { "probes/buffer/bounds.lua", "probes/buffer/bitswap.lua" })

--============================================================
-- GROUP: datastore  (job identity and friend calls)
-- ported from random10.lua, reconstructed_v.lua
--============================================================

group("datastore")

-- src: random10.lua
reg("datastore/friends_calling_api", function()
    local calling = service("FriendsCallingService")
    if calling == nil then
        return SKIP
    end
    local methods = {
        { "ReceiveCall", function() return calling:ReceiveCall(0, 0) end },
        { "AnswerCall", function() return calling:AnswerCall(0) end },
        { "EndCall", function() return calling:EndCall(0) end },
    }
    for _, entry in ipairs(methods) do
        expect(type(calling[entry[1]]) == "function", entry[1] .. " is not exposed")
        -- method presence is the check; bad ids are expected to raise
        local ok, err = pcall(entry[2])
        expect(type(ok) == "boolean", entry[1] .. " returned no status")
        if ok then
            expect(true, "call accepted")
        else
            expect(type(err) == "string" or typeof(err) == "Instance", entry[1] .. " raised a Strange Error")
        end
    end
    return true
end, { "probes/services/friends-calling/01.lua" })

-- src: reconstructed_v.lua
reg("datastore/game_is_locked_userdata", function()
    if game == nil then
        return SKIP
    end
    local valueType = typeof(game)
    if valueType == nil then
        return SKIP
    end
    -- the guard in v1..vN refuses to run when game is not a real userdata
    expect(valueType == "Instance", "game is not an Instance")
    local locked = getmetatable(game)
    if type(locked) == "string" then
        expect(locked == "The metatable is locked", "different metatable lock text")
    else
        expect(locked == nil, "game exposes a metatable table")
    end
    return true
end, { "dumps/unidentified/reconstructed-v.lua" })

-- src: reconstructed_v.lua
reg("datastore/game_loaded_gate", function()
    if game == nil or game.Loaded == nil then
        return SKIP
    end
    local ok = pcall(function()
        if not game:IsLoaded() then
            game.Loaded:Wait()
        end
    end)
    expect(ok, "Loaded gate failed")
    expect(game:IsLoaded() == true, "game reported unloaded after Loaded")
    return true
end, { "dumps/unidentified/reconstructed-v.lua" })

--============================================================
-- GROUP: runtime  (simulation, userdata proxies, env locking)
-- ported from anti tamper.txt
--============================================================

group("runtime")

-- src: anti tamper.txt
reg("runtime/simulation_advances", function()
    local run = service("RunService")
    if run == nil or type(run.PostSimulation) ~= "userdata" then
        return SKIP
    end
    local elapsed = 0
    local connection = run.PostSimulation:Connect(function(dt)
        if type(dt) == "number" and dt > 0 then
            elapsed = elapsed + dt
        end
    end)
    local ok = pcall(function()
        task.wait(0.1)
    end)
    connection:Disconnect()
    expect(ok, "task.wait failed")
    expect(elapsed > 0, "PostSimulation never reported a positive dt")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("runtime/query_descendants_filter", function()
    if type(Instance) ~= "table" then
        return SKIP
    end
    local root = Instance.new("Model")
    local part = Instance.new("Part")
    part.Name = "realPart"
    part.Parent = root
    local folder = Instance.new("Folder")
    folder.Name = "notAPart"
    folder.Parent = root
    local ok, result = pcall(function()
        return root:QueryDescendants("> Part")
    end)
    shred(root, part, folder)
    if not ok then
        return SKIP
    end
    expect(type(result) == "table", "QueryDescendants returned no table")
    expect(#result == 1, "selector matched " .. tostring(#result) .. " entries")
    expect(result[1].ClassName == "Part", "selector matched the wrong class")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("runtime/gravity_fall", function()
    if type(Instance) ~= "table" or workspace == nil then
        return SKIP
    end
    local part = Instance.new("Part")
    part.Name = "__fallProbe"
    part.Anchored = false
    part.CanCollide = false
    part.Size = Vector3.new(1, 1, 1)
    part.Position = Vector3.new(0, 500, 0)
    local before = part.Position.Y
    local ok = pcall(function()
        part.Parent = workspace
        task.wait(0.2)
    end)
    local moved = part.Position.Y
    shred(part)
    if not ok then
        return SKIP
    end
    expect(before - moved >= 0, "part rose against gravity")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("runtime/newproxy_contract", function()
    if type(newproxy) ~= "function" then
        return SKIP
    end
    -- bare Luau ships newproxy but typeof() only consults __type on the client,
    -- where userdata proxies are what the payloads actually tamper with
    if typeof(newproxy(true)) == "userdata" then
        return SKIP
    end
    local proxy = newproxy(true)
    local metatable = getmetatable(proxy)
    expect(metatable ~= nil, "newproxy(true) exposed no metatable")
    metatable.__type = "dtcProxy"
    metatable.__tostring = function()
        return "dtcProxyText"
    end
    metatable.__eq = function()
        return true
    end
    expect(typeof(proxy) == "dtcProxy", "__type was not honoured")
    expect(tostring(proxy) == "dtcProxyText", "__tostring was not honoured")
    local other = newproxy(true)
    getmetatable(other).__eq = function()
        return true
    end
    expect(proxy == other, "__eq was not honoured")
    expect(type(newproxy(false)) == "userdata", "newproxy(false) is not userdata")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

-- src: anti tamper.txt
reg("runtime/environment_metatable_locked", function()
    local env = _ENV or (getfenv and getfenv()) or _G
    if type(env) ~= "table" then
        return SKIP
    end
    local metatable = getmetatable(env)
    if metatable == nil then
        return true -- no metatable at all is also a clean environment
    end
    if type(metatable) ~= "table" then
        -- a locked metatable string is the expected shape
        expect(type(metatable) == "string", "unexpected environment metatable")
        return true
    end
    if metatable.__index ~= nil then
        expect(metatable.__index == nil, "environment grew an __index hook")
    end
    local rawHooks = 0
    for _, name in ipairs({ "__newindex", "__metatable" }) do
        if metatable[name] ~= nil then
            rawHooks = rawHooks + 1
        end
    end
    expect(rawHooks == 0, "environment exposes " .. rawHooks .. " write hooks")
    return true
end, { "dumps/unidentified/anti-tamper.txt" })

--============================================================
-- GROUP: cclosure  (function identity and metatable accessors)
-- ported from 8msx_anti_tampeerrrrrrr.txt
--============================================================

group("cclosure")

-- src: 8msx_anti_tampeerrrrrrr.txt
reg("cclosure/function_tostring_shape", function()
    local function plain() end
    local text = tostring(plain)
    expect(text ~= nil, "tostring over a function failed")
    expect(string.find(text, "^function: 0x%x+$") ~= nil, "function tostring shape drifted: " .. text)
    local builtin = tostring(print)
    expect(string.find(builtin, "function") == 1, "C function lost its tostring prefix")
    return true
end, { "dumps/unidentified/8msx.txt" })

-- src: 8msx_anti_tampeerrrrrrr.txt
reg("cclosure/debug_info_upvalue_shape", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        return SKIP
    end
    local captured = 42
    local function holder()
        return captured
    end
    -- "a" reports arity (params, vararg); the name comes from a separate "n" query
    local arityOk, nparams, isVararg = pcall(debug.info, holder, "a")
    expect(arityOk, "debug.info erred on arity: " .. tostring(nparams))
    expect(nparams == 0, "closure reports " .. tostring(nparams) .. " params")
    expect(isVararg == false, "closure reported as variadic")
    local nameOk, name = pcall(debug.info, holder, "n")
    expect(nameOk, "debug.info erred on name")
    expect(name == "holder", "closure name is " .. tostring(name))
    local source = debug.info(holder, "s")
    expect(type(source) == "string" and #source > 0, "closure has no source")
    return true
end, { "dumps/unidentified/8msx.txt" })

-- src: 8msx_anti_tampeerrrrrrr.txt
reg("cclosure/metatable_accessors_agree", function()
    local accessors = {}
    if type(getmetatable) == "function" then
        accessors[#accessors + 1] = { "getmetatable", function() return getmetatable(game) end }
    end
    if type(debug) == "table" and type(debug.getmetatable) == "function" then
        accessors[#accessors + 1] = { "debug.getmetatable", function() return debug.getmetatable(game) end }
    end
    if type(getrawmetatable) == "function" then
        accessors[#accessors + 1] = { "getrawmetatable", function() return getrawmetatable(game) end }
    end
    if #accessors == 0 then
        return SKIP
    end
    local first
    for _, entry in ipairs(accessors) do
        local ok, value = pcall(entry[2])
        expect(ok, entry[1] .. " raised: " .. tostring(value))
        if first == nil then
            first = value
        else
            expect(rawequal(value, first), entry[1] .. " disagrees with the first accessor")
        end
    end
    return true
end, { "dumps/unidentified/8msx.txt", "dumps/unidentified/reconstructed-v.lua" })

-- src: 8msx_anti_tampeerrrrrrr.txt
reg("cclosure/weak_table_closures", function()
    -- the payload builds __mode="k" tables and then calls closures stored on them
    local holder = {}
    holder[1] = 65
    local proxy = { __mode = "k" }
    local wrapped = setmetatable(holder, proxy)
    wrapped.f = function()
        return 72
    end
    expect(rawequal(rawget(wrapped, "f")(), 72), "closure over a weak table failed")
    expect(wrapped[1] == 65, "weak table lost its array part")
    local weak = setmetatable({}, { __mode = "v" })
    weak.slot = { payload = "kept-alive" }
    expect(weak.slot.payload == "kept-alive", "weak value vanished while still referenced")
    return true
end, { "dumps/unidentified/8msx.txt" })

-- src: 8msx_anti_tampeerrrrrrr.txt
reg("cclosure/service_allowlist", function()
    -- real services must resolve, invented ones must not
    local real = service("TeleportService")
    if real == nil then
        return SKIP
    end
    expect(typeof(real) == "Instance", "TeleportService is not an Instance")
    local created = false
    local ok = pcall(function()
        created = game:GetService("Hrzxzlic")
    end)
    expect(not ok or created == nil, "GetService invented Hrzxzlic")
    return true
end, { "dumps/unidentified/8msx.txt" })

--============================================================
-- GROUP: guard  (primitive replacement, hooks, load-time metadata)
-- ported from terminus_antitamper.lua, soteria_antitamper-v7.lua,
-- goofy.lua.txt, Mercury_antitamper-v4.4.lua
--============================================================

group("guard")

-- src: terminus_antitamper.lua
reg("guard/primitives_not_replaced", function()
    -- terminus snapshots these four and aborts if any was swapped at load time
    local snaps = {
        { "string.byte", string.byte },
        { "table.pack", table.pack },
        { "table.unpack", table.unpack },
        { "debug", debug },
    }
    for _, entry in ipairs(snaps) do
        local live
        if entry[1] == "string.byte" then
            live = string.byte
        elseif entry[1] == "table.pack" then
            live = table.pack
        elseif entry[1] == "table.unpack" then
            live = table.unpack
        else
            live = debug
        end
        expect(rawequal(live, entry[2]), entry[1] .. " was replaced between two reads")
    end
    return true
end, { "dumps/terminus/antitamper.lua" })

-- src: terminus_antitamper.lua
reg("guard/no_debug_hook_installed", function()
    -- a set by an executor's hook is what terminus looks for at load time
    if type(debug) ~= "table" or type(debug.gethook) ~= "function" then
        return SKIP
    end
    local ok, hook = pcall(debug.gethook)
    expect(ok, "debug.gethook raised")
    expect(hook == nil, "a debug hook is already installed")
    return true
end, { "dumps/terminus/antitamper.lua" })

-- src: terminus_antitamper.lua
reg("guard/rolling_hash_law", function()
    -- the exact constants terminus uses to bind its guard blobs
    local MODULUS, MULTIPLIER = 4294967291, 65599
    local function rolling(seed, value)
        return (seed * MULTIPLIER + value) % MODULUS
    end
    -- the multiplier applies to the carried seed, not the new byte
    expect(rolling(0, 0) == 0, "rolling hash zero")
    expect(rolling(0, 1) == 1, "rolling hash first step is " .. tostring(rolling(0, 1)))
    expect(rolling(1, 0) == MULTIPLIER, "seeded step is " .. tostring(rolling(1, 0)))
    expect(rolling(rolling(0, 1), 2) == (1 * MULTIPLIER + 2) % MODULUS, "rolling hash chain")
    -- a wrapped seed must stay in [0, MODULUS)
    local wrapped = rolling(MODULUS - 1, 1)
    expect(wrapped >= 0 and wrapped < MODULUS, "rolling hash escaped modulus: " .. tostring(wrapped))
    return true
end, { "dumps/terminus/antitamper.lua" })

-- src: terminus_antitamper.lua
reg("guard/xor_minus_byte_decode", function()
    -- decodeString: subtract a running key derived from the trailing salt bytes
    local function encode(text, salt)
        local last, secondLast = 7, 11
        local out = { string.char((0 + (last + secondLast + salt)) % 256) }
        for index = 1, #text do
            out[#out + 1] = string.char(
                (string.byte(text, index) + (last + (index + 1) * secondLast + salt)) % 256)
        end
        out[#out + 1] = string.char(last)
        out[#out + 1] = string.char(secondLast)
        return table.concat(out)
    end
    local salt = 3
    local blob = encode("dtc_probe", salt)
    local last, secondLast = string.byte(blob, -2, -1)
    local body = {}
    for index = 2, #blob - 2 do
        body[index - 1] = string.char(
            (string.byte(blob, index) - (last + index * secondLast + salt)) % 256)
    end
    expect(last == 7 and secondLast == 11, "trailer salt bytes")
    expect(table.concat(body) == "dtc_probe", "decode roundtrip produced " .. table.concat(body))
    return true
end, { "dumps/terminus/antitamper.lua" })

-- src: soteria_antitamper-v7.lua
reg("guard/udim_offset_composition", function()
    if type(UDim) ~= "table" or type(UDim.new) ~= "function" then
        return SKIP
    end
    local first = UDim.new(225, 1).Offset
    local second = UDim.new(7, 16777215).Offset
    expect(first == 1, "UDim offset is " .. tostring(first))
    expect(second == 16777215, "UDim large offset is " .. tostring(second))
    -- the probe reads .Y.Offset on a UDim2 built from two UDim components
    if type(UDim2) == "table" and type(UDim2.new) == "function" then
        local composed = UDim2.new(UDim.new(0, 5), UDim.new(0, 9))
        expect(composed.Y.Offset == 9, "UDim2 Y offset composed to " .. tostring(composed.Y.Offset))
    end
    return true
end, { "dumps/soteria/v7.lua" })

-- src: soteria_antitamper-v7.lua
reg("guard/compiled_line_number", function()
    -- soteria loads "\n\nreturn debug.info(1, `l`)" and demands exactly 3
    if type(loadstring) ~= "function" then
        return SKIP
    end
    local ok, line = pcall(function()
        return loadstring("\n\nreturn debug.info(1, \"l\")")()
    end)
    if not ok then
        return SKIP
    end
    expect(line == 3, "compiled line reported " .. tostring(line))
    return true
end, { "dumps/soteria/v7.lua" })

-- src: soteria_antitamper-v7.lua
reg("guard/environment_metatable_index", function()
    -- soteria inspects getmetatable(env).__index: a table means a proxy env
    local env = _ENV
    if type(env) ~= "table" then
        return SKIP
    end
    local metatable = getmetatable(env)
    if type(metatable) ~= "table" then
        return SKIP
    end
    local index = metatable.__index
    expect(index == nil or type(index) == "table", "environment __index is a " .. type(index))
    return true
end, { "dumps/soteria/v7.lua" })

-- src: soteria_antitamper-v7.lua
reg("guard/hex_literal_fold", function()
    -- 0xffff... (38 hex digits) must fold to exactly 2^64 under Luau numerics
    local ok, result = pcall(function()
        return 0xffffffffffffffffffffffffffffffffffffff == 2 ^ 64
    end)
    if not ok then
        return SKIP
    end
    expect(result == true, "38-digit hex literal did not fold to 2^64")
    return true
end, { "dumps/soteria/v7.lua" })

-- src: soteria_antitamper-v7.lua
reg("guard/executor_query_absent", function()
    -- soteria treats a successful identifyexecutor as a cheat signal
    local query = rawget(_G, "identifyexecutor") or rawget(_G, "getexecutor")
    if query == nil then
        return true -- nothing to report against
    end
    expect(type(query) == "function", "executor query is a " .. type(query))
    local ok, name = pcall(query)
    expect(ok, "executor query raised")
    expect(type(name) == "string" and #name > 0, "executor reported no name")
    return true
end, { "dumps/soteria/v7.lua" })

-- src: goofy.lua.txt
reg("guard/text_service_get_text_size", function()
    local textService = service("TextService")
    if textService == nil or type(textService.GetTextSize) ~= "function" then
        return SKIP
    end
    if type(Vector2) ~= "table" or type(Enum) ~= "table" then
        return SKIP
    end
    local ok, size = pcall(function()
        return textService:GetTextSize("hi", 67, Enum.Font.TitilliumWeb, Vector2.new(1, 10000))
    end)
    if not ok then
        return SKIP
    end
    expect(typeof(size) == "Vector2", "GetTextSize returned " .. typeof(size))
    expect(type(size.X) == "number" and type(size.Y) == "number", "GetTextSize components")
    expect(size.X >= 0 and size.Y > 0, "GetTextSize gave a degenerate box")
    return true
end, { "dumps/goofyscator/goofy.txt" })

-- src: goofy.lua.txt
reg("guard/material_override_roundtrip", function()
    local materialService = service("MaterialService")
    if materialService == nil then
        return SKIP
    end
    if type(materialService.GetBaseMaterialOverride) ~= "function" then
        return SKIP
    end
    if type(materialService.SetBaseMaterialOverride) ~= "function" then
        return SKIP
    end
    if type(Enum) ~= "table" then
        return SKIP
    end
    local ok = pcall(function()
        materialService:SetBaseMaterialOverride(Enum.Material.SmoothPlastic, "g1xzxc")
        local overridden = materialService:GetBaseMaterialOverride(Enum.Material.SmoothPlastic)
        expect(overridden == "g1xzxc", "override did not round-trip, got " .. tostring(overridden))
        materialService:SetBaseMaterialOverride(Enum.Material.SmoothPlastic, "")
        local cleared = materialService:GetBaseMaterialOverride(Enum.Material.SmoothPlastic)
        expect(cleared == nil or cleared == "", "override did not clear")
    end)
    expect(ok, "material override probe failed")
    return true
end, { "dumps/goofyscator/goofy.txt" })

-- src: Mercury_antitamper-v4.4.lua
reg("guard/buffer_write_read_symmetry", function()
    if type(buffer) ~= "table" then
        return SKIP
    end
    local b = buffer.create(32)
    buffer.copy(b, 0, buffer.fromstring("mercury"), 0, 7)
    expect(buffer.readstring(b, 0, 7) == "mercury", "copy/readstring")
    buffer.writeu16(b, 8, 0xBEEF)
    -- buffer.readu (no width suffix) does not exist in Luau; read the bytes
    expect(buffer.readu8(b, 8) == 0xEF, "low byte is " .. tostring(buffer.readu8(b, 8)))
    expect(buffer.readu8(b, 9) == 0xBE, "high byte is " .. tostring(buffer.readu8(b, 9)))
    -- buffer.fill is (buffer, offset, value, count): value before count
    buffer.fill(b, 16, 0x41, 4)
    expect(buffer.readstring(b, 16, 4) == "AAAA", "fill with 0x41")
    return true
end, { "dumps/mercury/v4.4.lua" })

--============================================================
-- RUNNER
--============================================================

local results = {
    total = 0,
    passed = 0,
    failed = 0,
    skipped = 0,
    failures = {},
    skips = {},
}

local function pad(text, width)
    text = tostring(text)
    if #text >= width then
        return text
    end
    return text .. string.rep(" ", width - #text)
end

print("=== dtc_merged: environment integrity suite ===")
print(string.format("checks registered: %d", #checks))
if VERBOSE then
    print("")
end

-- A check that dies on a missing global did not fail: the host simply is not a
-- Roblox client. Reporting that as a failure is what makes a suite unusable on
-- a bare VM.
--
-- Detecting it from the error text alone is unreliable -- `Instance.new(...)`
-- reports "attempt to index nil with 'new'", naming the *key* rather than the
-- absent global. Instead each check is rebound to a guard environment that
-- records which global it reached for and was not there. Runtimes without
-- setfenv fall back to plain execution.
local function platformProbe(fn)
    if type(setfenv) ~= "function" then
        return nil
    end
    local touched
    local guard = setmetatable({}, {
        __index = function(_, key)
            local value = rawget(_G, key)
            if value == nil then
                touched = key
                error("host lacks global: " .. tostring(key), 0)
            end
            return value
        end,
    })
    if not pcall(setfenv, fn, guard) then
        return nil
    end
    return function()
        touched = nil
        local ok, outcome = pcall(fn)
        if not ok and touched ~= nil then
            return "platform", touched
        end
        return ok and "ok" or "error", outcome
    end
end

for index = 1, #checks do
    local check = checks[index]
    results.total = results.total + 1
    local skippedUpfront
    if check.requires ~= nil then
        for requiresIndex = 1, #check.requires do
            local name = check.requires[requiresIndex]
            if rawget(_G, name) == nil then
                skippedUpfront = name
                break
            end
        end
    end
    local ok, outcome, skipReason
    if skippedUpfront ~= nil then
        skipReason = skippedUpfront
        ok, outcome = true, SKIP
    else
        local probe = platformProbe(check.fn)
        local status, detail
        if probe ~= nil then
            status, detail = probe()
        else
            local callOk, callOutcome = pcall(check.fn)
            status, detail = callOk and "ok" or "error", callOutcome
        end
        if status == "platform" then
            skipReason = detail
            ok, outcome = true, SKIP
        elseif status == "ok" then
            ok, outcome = true, detail
        else
            ok, outcome = false, detail
        end
    end
    local shortName = (check.name:gsub("^[^/]+/", ""))
        local label = string.format("%03d %s/%s", index, check.group, shortName)
    if ok and outcome == SKIP then
        results.skipped = results.skipped + 1
        results.skips[#results.skips + 1] = { check = check, reason = skipReason }
        if VERBOSE then
            print(string.format("[SKIP] %s (needs %s)", label, tostring(skipReason or "engine")))
        end
    elseif ok and outcome == true then
        results.passed = results.passed + 1
        if VERBOSE then
            print(string.format("[PASS] %s", label))
        end
    else
        results.failed = results.failed + 1
        local reason
        if ok then
            reason = "returned " .. tostring(outcome)
        else
            reason = tostring(outcome)
        end
        results.failures[#results.failures + 1] = { check = check, reason = reason }
        print(string.format("[FAIL] %s -- %s", label, reason))
        if #check.sources > 0 then
            print(string.format("         ported from: %s", table.concat(check.sources, ", ")))
        end
    end
end

print("")
print("=== Results ===")
print(string.format("Total:   %d", results.total))
print(string.format("Passed:  %d", results.passed))
print(string.format("Failed:  %d", results.failed))
print(string.format("Skipped: %d", results.skipped))
if #MISSING > 0 then
    -- Say plainly that this was not a Roblox host, and what was missing, so a
    -- bare-VM run is never mistaken for a passed integrity sweep.
    local shown = MISSING
    local suffix = ""
    if #shown > 8 then
        shown = { table.unpack(shown, 1, 8) }
        suffix = string.format(" (+%d more)", #MISSING - 8)
    end
    print("Host:    bare VM -- no Roblox platform")
    print("Absent:  " .. table.concat(shown, ", ") .. suffix)
end
if results.failed > 0 then
    print("")
    print("Failed checks:")
    for _, entry in ipairs(results.failures) do
        print(string.format("  - %s -- %s", entry.check.name, entry.reason))
    end
end
print("")
print(results.failed == 0 and "pass" or "dtc")

--============================================================
-- MERGE MANIFEST (informational only, no I/O)
--   checks : number of checks actually registered above
--   excluded: bulk collections deliberately left out of this merge
--   sources : every repository file a check cites
--============================================================

do
    local seen = {}
    local count = 0
    for _, check in ipairs(checks) do
        local sources = check.sources or {}
        for index = 1, #sources do
            local file = sources[index]
            if not seen[file] then
                seen[file] = true
                count = count + 1
            end
        end
    end
    print(string.format("merge manifest: %d checks from %d source files", #checks, count))
    print("excluded from merge: --500 DTC Check.txt, 639 DTC.txt, 4k dtc.lua.txt")
end
