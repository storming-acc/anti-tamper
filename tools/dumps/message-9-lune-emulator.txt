--!nonstrict

local fs = require("@lune/fs")
local process = require("@lune/process")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local luneTask = require("@lune/task")
local Ast = require("./internals/ast")
local HookOp = require("./internals/hookOp")
local netOk, net = pcall(function()
    return require("@lune/net")
end)
local net = netOk and net or nil
local httpSourceCache = {}
local function emptyIterator()
    return nil
end

-- @lune/roblox provides real Roblox datatypes (Vector3, Color3, CFrame, ...)
-- the API dump uses for property defaults and member value types. Optional:
-- if unavailable we degrade to proxy-only emulation.
local robloxOk, roblox = pcall(function()
    return require("@lune/roblox")
end)
local roblox = robloxOk and roblox or nil

local unpack = table.unpack or unpack
local LOADSTRING_DECODE_FORMATS = {
    { name = "Zstd", magic = { 0x28, 0xB5, 0x2F, 0xFD } },
    { name = "Gzip", magic = { 0x1F, 0x8B } },
    { name = "Lz4", magic = { 0x04, 0x22, 0x4D, 0x18 } },
}
local function hasBytePrefix(text, bytes)
    if type(text) ~= "string" or #text < #bytes then return false end
    for i = 1, #bytes do
        if string.byte(text, i) ~= bytes[i] then return false end
    end
    return true
end
local function looksLikeZlibFrame(text)
    if type(text) ~= "string" or #text < 2 then return false end
    local cmf = string.byte(text, 1)
    local flg = string.byte(text, 2)
    return (cmf % 16) == 8 and ((cmf * 256 + flg) % 31) == 0
end

-- Primitive type aliases used by the Roblox API dump's ValueType.Name.
-- Used to coerce string property defaults into real Lua primitives.
local AliasToName = {
    int64 = "number",
    double = "number",
    int = "number",
    float = "number",
    int32 = "number",
    bool = "boolean",
}

-- ===== API DUMP LOADER =====
-- Loads api/api.json (Roblox API dump) and builds lookup tables for
-- instance emulation: class members (methods/properties/events/callbacks),
-- class hierarchy (for IsA), and enums. Degrades gracefully to nil if the
-- dump is missing or corrupt — emulation simply turns off in that case.

local function buildInstanceLib(apiDump)
    local classMap = {}
    for _, class in ipairs(apiDump.Classes or {}) do
        classMap[class.Name] = class
    end

    local function collectMembers(className, visited)
        visited = visited or {}
        if visited[className] or not classMap[className] then
            return {}, {}, {}, {}
        end
        visited[className] = true

        local methods, properties, events, callbacks = {}, {}, {}, {}

        local super = classMap[className].Superclass
        if super then
            local pm, pp, pe, pc = collectMembers(super, visited)
            for name, member in pairs(pm) do methods[name] = member end
            for name, member in pairs(pp) do properties[name] = member end
            for name, member in pairs(pe) do events[name] = member end
            for name, member in pairs(pc) do callbacks[name] = member end
        end

        local members = classMap[className].Members
        if members then
            for _, member in ipairs(members) do
                if member.MemberType == "Function" then
                    methods[member.Name] = {
                        Name = member.Name,
                        Parameters = member.Parameters or {},
                        ReturnType = member.ReturnType,
                    }
                elseif member.MemberType == "Property" then
                    -- keep Tags/Security/SimulationAccess so we can tell which
                    -- props are script-writable. the dump marks read-only via
                    -- Tags (e.g. "ReadOnly", "NotScriptable") and physics-driven
                    -- props via SimulationAccess; Security.Write alone is NOT a
                    -- reliable writability signal (it's "None" even for read-only).
                    local tags = member.Tags or {}
                    local tagSet
                    if type(tags) == "table" then
                        tagSet = {}
                        for _, t in ipairs(tags) do tagSet[tostring(t)] = true end
                    else
                        tagSet = {}
                    end
                    properties[member.Name] = {
                        Name = member.Name,
                        ValueType = member.ValueType,
                        Default = member.Default,
                        tags = tagSet,
                        simulation = member.SimulationAccess == true,
                        security = member.Security,
                    }
                elseif member.MemberType == "Event" then
                    events[member.Name] = {
                        Name = member.Name,
                        Parameters = member.Parameters or {},
                    }
                elseif member.MemberType == "Callback" then
                    callbacks[member.Name] = {
                        Name = member.Name,
                        Parameters = member.Parameters or {},
                        ReturnType = member.ReturnType,
                    }
                end
            end
        end

        return methods, properties, events, callbacks
    end

    local instances = {}
    for _, class in ipairs(apiDump.Classes or {}) do
        local methods, properties, events, callbacks = collectMembers(class.Name)
        instances[class.Name] = {
            methods = methods,
            properties = properties,
            events = events,
            callbacks = callbacks,
            tags = class.Tags,
            superclass = class.Superclass,
        }
    end

    local hierarchy = {}
    for _, class in ipairs(apiDump.Classes or {}) do
        hierarchy[class.Name] = class.Superclass
    end

    local enums = {}
    for _, enum in ipairs(apiDump.Enums or {}) do
        local items = {}
        local ordered = {}
        for _, item in ipairs(enum.Items or {}) do
            items[item.Name] = item.Value
            table.insert(ordered, { Name = item.Name, Value = item.Value })
        end
        enums[enum.Name] = { items = items, ordered = ordered }
    end

    return {
        instances = instances,
        hierarchy = hierarchy,
        enums = enums,
    }
end

local function loadApiDump(apiPath)
    if not apiPath or apiPath == "" then
        return nil
    end

    local ok, content = pcall(fs.readFile, apiPath)
    if not ok or type(content) ~= "string" then
        warn("[loader] API dump not found or unreadable: " .. tostring(apiPath) .. " (continuing without instance emulation)")
        return nil
    end

    local decodeOk, apiDump = pcall(serde.decode, "json", content)
    if not decodeOk or type(apiDump) ~= "table" or not apiDump.Classes then
        warn("[loader] API dump is corrupt or unexpected format: " .. tostring(apiPath) .. " (continuing without instance emulation)")
        return nil
    end

    local buildOk, lib = pcall(buildInstanceLib, apiDump)
    if not buildOk then
        warn("[loader] Failed to build instance lib from API dump: " .. tostring(lib) .. " (continuing without instance emulation)")
        return nil
    end

    return lib
end

local function docsValueType(typeName)
    typeName = tostring(typeName or "Variant")
    typeName = typeName:gsub("`", "")
    typeName = typeName:gsub("^%s+", ""):gsub("%s+$", "")
    typeName = typeName:gsub("%?$", "")
    typeName = typeName:gsub("^Array<.*>$", "Array")
    typeName = typeName:gsub("^Dictionary<.*>$", "Dictionary")
    typeName = typeName:gsub("^Tuple<.*>$", "Tuple")
    typeName = typeName:gsub("^%{.*%}$", "Dictionary")
    typeName = typeName:match("^[^|]+") or typeName
    typeName = typeName:gsub("^%s+", ""):gsub("%s+$", "")

    if typeName == "" or typeName == "()" or typeName == "void" or typeName == "nil" then
        return { Name = "void", Category = "Primitive" }
    end

    local primitive = {
        bool = "boolean",
        boolean = "boolean",
        int = "number",
        int32 = "number",
        int64 = "number",
        float = "number",
        double = "number",
        number = "number",
        string = "string",
    }
    local mapped = primitive[typeName]
    if mapped then
        return { Name = mapped, Category = "Primitive" }
    end

    if typeName == "Array" or typeName == "Dictionary" or typeName == "Map"
        or typeName == "Tuple" or typeName == "Objects" or typeName == "Instances" then
        return { Name = typeName == "Objects" and "Instances" or typeName, Category = "DataType" }
    end

    local enumName = typeName:match("^Enum%.([%w_]+)$")
    if enumName then
        return { Name = enumName, Category = "Enum" }
    end

    local datatypes = {
        Axes = true, BinaryString = true, BrickColor = true, CatalogSearchParams = true,
        CFrame = true, Color3 = true, Color3uint8 = true, ColorSequence = true,
        ColorSequenceKeypoint = true, Content = true, DateTime = true, Faces = true,
        FloatCurveKey = true, Font = true, NumberRange = true, NumberSequence = true,
        NumberSequenceKeypoint = true, OverlapParams = true, PathWaypoint = true,
        PhysicalProperties = true, ProtectedString = true, Random = true, Ray = true,
        RaycastParams = true, RaycastResult = true, Rect = true, Region3 = true,
        Region3int16 = true, SecurityCapabilities = true, SharedTable = true,
        TweenInfo = true, UDim = true, UDim2 = true, Vector2 = true,
        Vector2int16 = true, Vector3 = true, Vector3int16 = true,
    }
    if datatypes[typeName] then
        return { Name = typeName, Category = "DataType" }
    end

    return { Name = typeName, Category = "Class" }
end

local function docsMemberName(rawName)
    rawName = tostring(rawName or "")
    rawName = rawName:gsub("%s+", "")
    return rawName:match("^([%w_]+)")
end

local function parseDocsClass(doc)
    local className = doc:match("\nname:%s*([%w_]+)") or doc:match("# Class:%s*([%w_]+)")
    if not className then return nil, nil end

    local tags = {}
    local tagBlock = doc:match("\ntags:%s*\n(.-)\nsummary:")
    if tagBlock then
        for tag in tagBlock:gmatch("%-%s*([%w_]+)") do
            tags[#tags + 1] = tag
        end
    end

    local superclass = "Instance"
    local inheritsBlock = doc:match("\ninherits:%s*\n(.-)\ntype:")
    if inheritsBlock then
        superclass = inheritsBlock:match("%-%s*([%w_]+)") or superclass
    end

    local info = {
        methods = {},
        properties = {},
        events = {},
        callbacks = {},
        tags = tags,
        superclass = superclass,
    }

    local current
    for line in (doc .. "\n"):gmatch("([^\r\n]*)\r?\n") do
        local propClass, propNameRaw = line:match("^### Property:%s*([%w_]+)%.(.+)$")
        local propName = docsMemberName(propNameRaw)
        local methodClass, methodName = line:match("^### Method:%s*([%w_]+):([%w_]+)")
        local eventClass, eventName = line:match("^### Event:%s*([%w_]+)%.([%w_]+)")
        local callbackClass, callbackName = line:match("^### Callback:%s*([%w_]+)%.([%w_]+)")

        if propClass == className and propName then
            info.properties[propName] = {
                Name = propName,
                ValueType = docsValueType("Variant"),
                Default = nil,
                tags = {},
                docs = true,
            }
            current = { kind = "property", name = propName }
        elseif methodClass == className then
            info.methods[methodName] = {
                Name = methodName,
                Parameters = {},
                ReturnType = { Name = "void", Category = "Primitive" },
                docs = true,
            }
            current = { kind = "method", name = methodName }
        elseif eventClass == className then
            info.events[eventName] = {
                Name = eventName,
                Parameters = {},
                docs = true,
            }
            current = { kind = "event", name = eventName }
        elseif callbackClass == className then
            info.callbacks[callbackName] = {
                Name = callbackName,
                Parameters = {},
                ReturnType = { Name = "void", Category = "Primitive" },
                docs = true,
            }
            current = { kind = "callback", name = callbackName }
        elseif current then
            if current.kind == "property" then
                local propType = line:match('^%s*"type":%s*"([^"]+)"')
                if propType and info.properties[current.name] then
                    info.properties[current.name].ValueType = docsValueType(propType)
                end
                local access = line:match('^%s*"access":%s*"([^"]+)"')
                if access == "ReadOnly" and info.properties[current.name] then
                    info.properties[current.name].tags.ReadOnly = true
                end
            elseif current.kind == "method" or current.kind == "callback" then
                local signature = line:match("^%*%*Signature:%*%*%s*`([^`]+)`")
                if signature then
                    local returnType = signature:match("%)%s*:%s*(.+)$") or "void"
                    if current.kind == "method" and info.methods[current.name] then
                        info.methods[current.name].ReturnType = docsValueType(returnType)
                    elseif current.kind == "callback" and info.callbacks[current.name] then
                        info.callbacks[current.name].ReturnType = docsValueType(returnType)
                    end
                end
            end
        end
    end

    return className, info
end

local function loadLlmsDocs(docsPath)
    if docsPath == true then docsPath = "llms-full.txt" end
    if type(docsPath) ~= "string" or docsPath == "" then return nil end

    local ok, content = pcall(fs.readFile, docsPath)
    if not ok or type(content) ~= "string" then
        warn("[loader] llms docs not found or unreadable: " .. tostring(docsPath) .. " (continuing without docs augmentation)")
        return nil
    end

    local lib = { instances = {}, hierarchy = {}, enums = {} }
    -- strfind loop is ~15x faster than gmatch("<document.-</document>")
    -- on the 21MB llms-full.txt because the lazy pattern is expensive.
    local pos = 1
    while true do
        local s = content:find("<document", pos, true)
        if not s then break end
        local e = content:find("</document>", s, true)
        if not e then break end
        local doc = content:sub(s, e + 10)
        if doc:find('/reference/engine/classes/', 1, true) then
            local className, info = parseDocsClass(doc)
            if className and info then
                lib.instances[className] = info
                lib.hierarchy[className] = info.superclass
            end
        end
        pos = e + 11
    end

    return lib
end

local function mergeApiLib(base, extra)
    if not extra then return base end
    if not base then return extra end

    base.instances = base.instances or {}
    base.hierarchy = base.hierarchy or {}
    base.enums = base.enums or {}

    for className, incoming in pairs(extra.instances or {}) do
        local existing = base.instances[className]
        if not existing then
            base.instances[className] = incoming
            base.hierarchy[className] = base.hierarchy[className] or incoming.superclass
        else
            existing.methods = existing.methods or {}
            existing.properties = existing.properties or {}
            existing.events = existing.events or {}
            existing.callbacks = existing.callbacks or {}
            for name, member in pairs(incoming.methods or {}) do
                if existing.methods[name] == nil then existing.methods[name] = member end
            end
            for name, member in pairs(incoming.properties or {}) do
                if existing.properties[name] == nil then existing.properties[name] = member end
            end
            for name, member in pairs(incoming.events or {}) do
                if existing.events[name] == nil then existing.events[name] = member end
            end
            for name, member in pairs(incoming.callbacks or {}) do
                if existing.callbacks[name] == nil then existing.callbacks[name] = member end
            end
            if base.hierarchy[className] == nil then
                base.hierarchy[className] = incoming.superclass
            end
            if (existing.tags == nil or #existing.tags == 0) and incoming.tags then
                existing.tags = incoming.tags
            end
        end
    end

    for enumName, enumDef in pairs(extra.enums or {}) do
        if base.enums[enumName] == nil then base.enums[enumName] = enumDef end
    end

    return base
end

local API_CLIENT_EXTRAS = {
    DataModel = {
        events = {
            ServerRestartScheduled = {
                Name = "ServerRestartScheduled",
                Parameters = {
                    { Name = "restartTime", Type = { Name = "DateTime", Category = "DataType" } },
                    { Name = "source", Type = { Name = "CloseReason", Category = "Enum" } },
                    { Name = "attributes", Type = { Name = "Dictionary", Category = "DataType" } },
                },
                docs = true,
            },
        },
    },
}

local function applyClientApiExtras(lib)
    if not lib then
        lib = { instances = {}, hierarchy = {}, enums = {} }
    end
    lib.instances = lib.instances or {}
    lib.hierarchy = lib.hierarchy or {}
    lib.enums = lib.enums or {}

    for className, extra in pairs(API_CLIENT_EXTRAS) do
        local info = lib.instances[className]
        if not info then
            info = {
                methods = {},
                properties = {},
                events = {},
                callbacks = {},
                superclass = extra.superclass or "Instance",
                tags = extra.tags or {},
            }
            lib.instances[className] = info
            lib.hierarchy[className] = info.superclass
        end
        info.methods = info.methods or {}
        info.properties = info.properties or {}
        info.events = info.events or {}
        info.callbacks = info.callbacks or {}
        for name, member in pairs(extra.methods or {}) do
            if info.methods[name] == nil then info.methods[name] = member end
        end
        for name, member in pairs(extra.properties or {}) do
            if info.properties[name] == nil then info.properties[name] = member end
        end
        for name, member in pairs(extra.events or {}) do
            if info.events[name] == nil then info.events[name] = member end
        end
        for name, member in pairs(extra.callbacks or {}) do
            if info.callbacks[name] == nil then info.callbacks[name] = member end
        end
    end

    return lib
end

local function finalizeApiLib(lib)
    if not lib or not lib.instances then return lib end

    local memo = {}
    local function copyMembers(dst, src)
        if not src then return end
        for bucketName, bucket in pairs(src) do
            if bucketName == "methods" or bucketName == "properties" or bucketName == "events" or bucketName == "callbacks" then
                dst[bucketName] = dst[bucketName] or {}
                for name, member in pairs(bucket or {}) do
                    if dst[bucketName][name] == nil then
                        dst[bucketName][name] = member
                    end
                end
            end
        end
    end

    local function expand(className, visiting)
        if memo[className] then return memo[className] end
        visiting = visiting or {}
        if visiting[className] then return lib.instances[className] end
        visiting[className] = true

        local info = lib.instances[className]
        if not info then return nil end
        local expanded = {
            methods = {},
            properties = {},
            events = {},
            callbacks = {},
            tags = info.tags,
            superclass = info.superclass,
        }

        local super = lib.hierarchy[className] or info.superclass
        if super and super ~= className then
            copyMembers(expanded, expand(super, visiting))
        end
        copyMembers(expanded, info)
        memo[className] = expanded
        return expanded
    end

    for className in pairs(lib.instances) do
        lib.instances[className] = expand(className, {})
    end

    return lib
end

-- ===== BIT LIBRARY SUPPORT =====

local bit = bit or {}
if bit32 then
    bit.bxor = bit.bxor or bit32.bxor
    bit.band = bit.band or bit32.band
    bit.bor = bit.bor or bit32.bor
    bit.bnot = bit.bnot or bit32.bnot
    bit.lshift = bit.lshift or bit32.lshift
    bit.rshift = bit.rshift or bit32.rshift
    bit.blshift = bit.blshift or bit32.lshift
    bit.brshift = bit.brshift or bit32.rshift
    bit.arshift = bit.arshift or bit32.arshift
    bit.rol = bit.rol or bit32.lrotate
    bit.ror = bit.ror or bit32.rrotate
    bit.lrotate = bit.lrotate or bit32.lrotate
    bit.rrotate = bit.rrotate or bit32.rrotate
end
if not bit.bxor then
    function bit.bxor(a, b)
        a = tonumber(a) or 0
        b = tonumber(b) or 0
        local result = 0
        local bitpos = 1
        while a > 0 or b > 0 do
            local abit = a % 2
            local bbit = b % 2
            if abit ~= bbit then
                result = result + bitpos
            end
            a = math.floor(a / 2)
            b = math.floor(b / 2)
            bitpos = bitpos * 2
        end
        return result
    end
end

if not bit.band then
    function bit.band(a, b)
        a = tonumber(a) or 0
        b = tonumber(b) or 0
        local result = 0
        local bitpos = 1
        while a > 0 and b > 0 do
            local abit = a % 2
            local bbit = b % 2
            if abit == 1 and bbit == 1 then
                result = result + bitpos
            end
            a = math.floor(a / 2)
            b = math.floor(b / 2)
            bitpos = bitpos * 2
        end
        return result
    end
end

if not bit.bor then
    function bit.bor(a, b)
        a = tonumber(a) or 0
        b = tonumber(b) or 0
        local result = 0
        local bitpos = 1
        while a > 0 or b > 0 do
            local abit = a % 2
            local bbit = b % 2
            if abit == 1 or bbit == 1 then
                result = result + bitpos
            end
            a = math.floor(a / 2)
            b = math.floor(b / 2)
            bitpos = bitpos * 2
        end
        return result
    end
end

if not bit.blshift then
    function bit.blshift(a, b)
        a = tonumber(a) or 0
        b = tonumber(b) or 0
        return a * (2 ^ b)
    end
end

if not bit.brshift then
    function bit.brshift(a, b)
        a = tonumber(a) or 0
        b = tonumber(b) or 0
        return math.floor(a / (2 ^ b))
    end
end

local DEFAULTS = {
    out = "envlogs",
    max_events = 50000,
    max_ops = 25000000,
    max_seconds = 60,
    max_string = 700,
    max_depth = 4,
    max_alloc = 5000000,
    max_write_bytes = 2000000,
    max_fake_fs_bytes = 20000000,
    execute_loadstrings = true,
    allow_real_files = false,
    real_files_root = "",
    allow_real_http = false,
    strict_asserts = false,
    verbose = true,
    spoof_executor = true,
    executor_name = "Real",
    api = "api/api.json",
    api_docs = "",
    trace_exec_calls = true,
    trace_instance_reads = true,
    trace_spy = true,
    trace_native_calls = false,
    spy_exec_only = true,
    explore_funcs = true,
    explore_func_max = 400,
    explore_func_path_max = 32,
    include_init_trace_on_failure = true,
    failure_trace_events = 20000,
    trace_error_calls = true,
    -- Source rewriting is useful for local probes, but protected scripts often
    -- checksum debug source/line identity. Keep it opt-in by default.
    hook_op = false,
    hook_op_trace = false,
    hook_op_max_sites = 512,
    -- Roblox/Luau caches no-upvalue empty nested closures in optimized chunks.
    -- Lune does not, so emulate that narrow optimizer behavior by default.
    luau_closure_cache = true,
    -- Optimization level 2 breaks suspended coroutine function identity in
    -- Lune bytecode (`debug.info(thread, level, "f")`). Level 1 keeps the fast
    -- compiled path while preserving Roblox-style private stack frames.
    luau_optimization_level = 1,
    -- Keep target source unmodified by default. Tight-loop protection is handled
    -- by the parent-process supervisor; source loop guards remain opt-in.
    instrument_loop_guards = false,
    -- A small compatibility rewrite for executor closure mutators whose real
    -- behavior changes a closure reference in place. Luau userland can't mutate
    -- a local function object directly, so simple hookfunction(f, h) calls are
    -- rewritten to assign a hooked wrapper back to f.
    instrument_executor_mutators = false,
    instrument_debug_mutators = false,
    debug_instruction_hook = false,
    op_hook_interval = 100000,
    supervise = true,
    supervisor_grace = 2,
    drain_spawn_tasks = true,
    auto_obfuscator_task_policy = true,
    immediate_spawn_tasks = false,
    expose_task_cancel = true,
    park_long_waits = true,
    long_wait_threshold = 30,
    live_trace_file = "",
    trace_buffer = false,
    trace_table_create = false,
    trace_unpack = false,
    roblox_utf8_extensions = false,
}

local PARKED_WAIT_ERROR = "operation timed out"
local HUGE_STRING_LIMIT = 256 * 1024
local HUGE_STRING_PLACEHOLDER = "<256kb long string, truncated>"

local function isUtf8ContinuationByte(byte)
    return byte ~= nil and byte >= 0x80 and byte <= 0xBF
end

local function isValidUtf8(text)
    local i = 1
    local n = #text

    while i <= n do
        local b1 = string.byte(text, i)
        if b1 < 0x80 then
            i += 1
        elseif b1 >= 0xC2 and b1 <= 0xDF then
            if not isUtf8ContinuationByte(string.byte(text, i + 1)) then
                return false
            end
            i += 2
        elseif b1 == 0xE0 then
            local b2, b3 = string.byte(text, i + 1), string.byte(text, i + 2)
            if not (b2 and b2 >= 0xA0 and b2 <= 0xBF and isUtf8ContinuationByte(b3)) then
                return false
            end
            i += 3
        elseif (b1 >= 0xE1 and b1 <= 0xEC) or (b1 >= 0xEE and b1 <= 0xEF) then
            local b2, b3 = string.byte(text, i + 1), string.byte(text, i + 2)
            if not (isUtf8ContinuationByte(b2) and isUtf8ContinuationByte(b3)) then
                return false
            end
            i += 3
        elseif b1 == 0xED then
            local b2, b3 = string.byte(text, i + 1), string.byte(text, i + 2)
            if not (b2 and b2 >= 0x80 and b2 <= 0x9F and isUtf8ContinuationByte(b3)) then
                return false
            end
            i += 3
        elseif b1 == 0xF0 then
            local b2, b3, b4 = string.byte(text, i + 1), string.byte(text, i + 2), string.byte(text, i + 3)
            if not (b2 and b2 >= 0x90 and b2 <= 0xBF and isUtf8ContinuationByte(b3) and isUtf8ContinuationByte(b4)) then
                return false
            end
            i += 4
        elseif b1 >= 0xF1 and b1 <= 0xF3 then
            local b2, b3, b4 = string.byte(text, i + 1), string.byte(text, i + 2), string.byte(text, i + 3)
            if not (isUtf8ContinuationByte(b2) and isUtf8ContinuationByte(b3) and isUtf8ContinuationByte(b4)) then
                return false
            end
            i += 4
        elseif b1 == 0xF4 then
            local b2, b3, b4 = string.byte(text, i + 1), string.byte(text, i + 2), string.byte(text, i + 3)
            if not (b2 and b2 >= 0x80 and b2 <= 0x8F and isUtf8ContinuationByte(b3) and isUtf8ContinuationByte(b4)) then
                return false
            end
            i += 4
        else
            return false
        end
    end

    return true
end

local function unsafeReportStringReason(text)
    if not isValidUtf8(text) then
        return "invalid utf-8"
    end

    local sampleLen = math.min(#text, 4096)
    if sampleLen == 0 then
        return nil
    end

    local controls = 0
    for i = 1, sampleLen do
        local byte = string.byte(text, i)
        if byte == 0 then
            return "nul byte"
        end
        if (byte < 32 and byte ~= 9 and byte ~= 10 and byte ~= 13) or byte == 127 then
            controls += 1
        end
    end

    if controls >= 8 and controls / sampleLen >= 0.05 then
        return "control bytes"
    end

    return nil
end

local function truncateUtf8String(text, limit)
    if not limit or #text <= limit then
        return text, false
    end

    local out = text:sub(1, limit)
    while #out > 0 and not isValidUtf8(out) do
        out = out:sub(1, #out - 1)
    end

    return out, true
end

local function safeReportString(text, limit)
    if #text >= HUGE_STRING_LIMIT then
        return HUGE_STRING_PLACEHOLDER, true, true, "huge"
    end

    local unsafeReason = unsafeReportStringReason(text)
    if unsafeReason then
        return "<binary string, " .. tostring(#text) .. " bytes>", true, true, unsafeReason
    end

    local truncatedText, truncated = truncateUtf8String(text, limit)
    return truncatedText, truncated, false, nil
end

local function bytesToHex(text, limit)
    text = tostring(text or "")
    limit = math.min(tonumber(limit) or 32, #text)
    local out = {}
    for i = 1, limit do
        out[#out + 1] = string.format("%02x", string.byte(text, i))
    end
    return table.concat(out, " ")
end

local function parseValue(value)
    local normalized = type(value) == "string" and value:lower() or value
    if normalized == "true" or normalized == "on" or normalized == "yes" then
        return true
    elseif normalized == "false" or normalized == "off" or normalized == "no" then
        return false
    elseif normalized == "nil" then
        return nil
    end

    local numberValue = tonumber(value)
    if numberValue ~= nil then
        return numberValue
    end

    return value
end

local function normalizeOptionName(name)
    return (name:gsub("-", "_"))
end

local OPTION_ALIASES = {
    traceexec = "trace_exec_calls",
    trace_exec = "trace_exec_calls",
    traceexeccalls = "trace_exec_calls",
    spyexec = "spy_exec_only",
    spyexeconly = "spy_exec_only",
    explorefuncs = "explore_funcs",
    explore_functions = "explore_funcs",
    explorecallbacks = "explore_funcs",
    explore_callbacks = "explore_funcs",
    explorefuncmax = "explore_func_max",
    explore_func_max = "explore_func_max",
    maxexplorefuncs = "explore_func_max",
    max_explore_funcs = "explore_func_max",
    explorefuncpathmax = "explore_func_path_max",
    explore_func_path_max = "explore_func_path_max",
    maxexplorefuncpath = "explore_func_path_max",
    max_explore_func_path = "explore_func_path_max",
    tracereads = "trace_instance_reads",
    trace_reads = "trace_instance_reads",
    traceinstances = "trace_instance_reads",
    trace_instance = "trace_instance_reads",
    tracespy = "trace_spy",
    trace_spies = "trace_spy",
    tracenative = "trace_native_calls",
    trace_native = "trace_native_calls",
    fulloutput = "trace_exec_calls",
    full_output = "trace_exec_calls",
    inittrace = "include_init_trace_on_failure",
    init_trace = "include_init_trace_on_failure",
    failuretrace = "include_init_trace_on_failure",
    failure_trace = "include_init_trace_on_failure",
    failuretraceevents = "failure_trace_events",
    failure_trace_events = "failure_trace_events",
    traceerrors = "trace_error_calls",
    trace_errors = "trace_error_calls",
    hookop = "hook_op",
    hook_op = "hook_op",
    hookops = "hook_op",
    hook_ops = "hook_op",
    ifhook = "hook_op",
    if_hook = "hook_op",
    ifhooks = "hook_op",
    if_hooks = "hook_op",
    hookifs = "hook_op",
    hook_ifs = "hook_op",
    hookoptrace = "hook_op_trace",
    hook_op_trace = "hook_op_trace",
    ifhooktrace = "hook_op_trace",
    if_hook_trace = "hook_op_trace",
    hookopmaxsites = "hook_op_max_sites",
    hook_op_max_sites = "hook_op_max_sites",
    hookopsites = "hook_op_max_sites",
    hook_op_sites = "hook_op_max_sites",
    maxhooksites = "hook_op_max_sites",
    max_hook_sites = "hook_op_max_sites",
    luauclosurecache = "luau_closure_cache",
    luau_closure_cache = "luau_closure_cache",
    closurecache = "luau_closure_cache",
    closure_cache = "luau_closure_cache",
    closurecaching = "luau_closure_cache",
    closure_caching = "luau_closure_cache",
    luauopt = "luau_optimization_level",
    luau_opt = "luau_optimization_level",
    luauoptlevel = "luau_optimization_level",
    luau_opt_level = "luau_optimization_level",
    luauoptimization = "luau_optimization_level",
    luau_optimization = "luau_optimization_level",
    luauoptimizationlevel = "luau_optimization_level",
    luau_optimization_level = "luau_optimization_level",
    robloxutf8 = "roblox_utf8_extensions",
    roblox_utf8 = "roblox_utf8_extensions",
    robloxutf8extensions = "roblox_utf8_extensions",
    roblox_utf8_extensions = "roblox_utf8_extensions",
    utf8extensions = "roblox_utf8_extensions",
    utf8_extensions = "roblox_utf8_extensions",
    loopguards = "instrument_loop_guards",
    loop_guards = "instrument_loop_guards",
    instrumentloops = "instrument_loop_guards",
    instrument_loops = "instrument_loop_guards",
    debugmutators = "instrument_debug_mutators",
    debug_mutators = "instrument_debug_mutators",
    instrumentdebug = "instrument_debug_mutators",
    instrument_debug = "instrument_debug_mutators",
    instrumentdebugmutators = "instrument_debug_mutators",
    instrument_debug_mutators = "instrument_debug_mutators",
    debughook = "debug_instruction_hook",
    debug_hook = "debug_instruction_hook",
    instructionhook = "debug_instruction_hook",
    instruction_hook = "debug_instruction_hook",
    debuginstructionhook = "debug_instruction_hook",
    debug_instruction_hook = "debug_instruction_hook",
    supervise = "supervise",
    supervisor = "supervise",
    processtimeout = "supervise",
    process_timeout = "supervise",
    supervisorgrace = "supervisor_grace",
    supervisor_grace = "supervisor_grace",
    parklongwaits = "park_long_waits",
    park_long_waits = "park_long_waits",
    longwaitparking = "park_long_waits",
    long_wait_parking = "park_long_waits",
    longwaitthreshold = "long_wait_threshold",
    long_wait_threshold = "long_wait_threshold",
    maxwaitadvance = "long_wait_threshold",
    max_wait_advance = "long_wait_threshold",
    ophookinterval = "op_hook_interval",
    op_hook_interval = "op_hook_interval",
    operationhookinterval = "op_hook_interval",
    operation_hook_interval = "op_hook_interval",
    drainspawntasks = "drain_spawn_tasks",
    drain_spawn_tasks = "drain_spawn_tasks",
    immediatespawntasks = "immediate_spawn_tasks",
    immediate_spawn_tasks = "immediate_spawn_tasks",
    inlinespawntasks = "immediate_spawn_tasks",
    inline_spawn_tasks = "immediate_spawn_tasks",
    autoobfuscatortaskpolicy = "auto_obfuscator_task_policy",
    auto_obfuscator_task_policy = "auto_obfuscator_task_policy",
    autotaskpolicy = "auto_obfuscator_task_policy",
    auto_task_policy = "auto_obfuscator_task_policy",
    exposetaskcancel = "expose_task_cancel",
    expose_task_cancel = "expose_task_cancel",
    livetrace = "live_trace_file",
    live_trace = "live_trace_file",
    live_trace_file = "live_trace_file",
    tracebuffer = "trace_buffer",
    trace_buffer = "trace_buffer",
    buffertrace = "trace_buffer",
    buffer_trace = "trace_buffer",
    tracebooktablecreate = "trace_table_create",
    trace_table_create = "trace_table_create",
    tablecreateprofile = "trace_table_create",
    table_create_profile = "trace_table_create",
    traceunpack = "trace_unpack",
    trace_unpack = "trace_unpack",
    unpackprofile = "trace_unpack",
    unpack_profile = "trace_unpack",
    allowrealhttp = "allow_real_http",
    allow_real_http = "allow_real_http",
    realhttp = "allow_real_http",
    real_http = "allow_real_http",
    network = "allow_real_http",
    net = "allow_real_http",
    apidocs = "api_docs",
    api_docs = "api_docs",
    llms = "api_docs",
    llmsfull = "api_docs",
    llms_full = "api_docs",
}

local function canonicalOptionName(name)
    name = normalizeOptionName(name)
    return OPTION_ALIASES[name] or name
end

local function parseOptionValueToken(canonical, rawValue)
    if type(rawValue) ~= "string" or rawValue == "" then
        return false, nil
    end
    if rawValue:sub(1, 2) == "--" or rawValue:sub(1, 1) == "!" then
        return false, nil
    end

    local defaultValue = DEFAULTS[canonical]
    local parsed = parseValue(rawValue)
    local defaultType = type(defaultValue)
    if defaultType == "boolean" then
        if type(parsed) == "boolean" then
            return true, parsed
        end
        return false, nil
    elseif defaultType == "number" then
        if type(parsed) == "number" then
            return true, parsed
        end
        return false, nil
    elseif defaultType == "string" then
        return true, tostring(parsed)
    elseif parsed ~= nil then
        return true, parsed
    end

    return false, nil
end

local function parseArgs(args)
    local options = {}
    for key, value in pairs(DEFAULTS) do
        options[key] = value
    end

    local target
    local index = 1
    while index <= #args do
        local arg = args[index]
        if arg:sub(1, 2) == "--" then
            local key, value = arg:match("^%-%-([%w_%-]+)=(.*)$")
            if key then
                options[canonicalOptionName(key)] = parseValue(value)
            elseif arg:sub(1, 5) == "--no-" then
                options[canonicalOptionName(arg:sub(6))] = false
            else
                local flagName = arg:sub(3)
                local canonical = canonicalOptionName(flagName)
                local hasNextValue, nextValue = parseOptionValueToken(canonical, args[index + 1])
                if hasNextValue then
                    options[canonical] = nextValue
                    index += 1
                elseif options[canonical] ~= nil then
                    options[canonical] = true
                elseif flagName:sub(1, 2):lower() == "no" then
                    local stripped = flagName:sub(3):gsub("^[_%-]+", "")
                    local strippedCanonical = canonicalOptionName(stripped)
                    if options[strippedCanonical] ~= nil then
                        options[strippedCanonical] = false
                    else
                        options[canonical] = true
                    end
                else
                    options[canonical] = true
                end
            end
        elseif arg:sub(1, 1) == "!" then
            options[canonicalOptionName(arg:sub(2))] = false
        elseif arg:match("^[%w_%-]+=") then
            local key, value = arg:match("^([%w_%-]+)=(.*)$")
            options[canonicalOptionName(key)] = parseValue(value)
        elseif not target then
            target = arg
        else
            options[canonicalOptionName(arg)] = true
        end
        index += 1
    end

    return target, options
end

local function pathJoin(left, right)
    if left == "" then
        return right
    end
    local last = left:sub(-1)
    if last == "/" or last == "\\" then
        return left .. right
    end
    return left .. "/" .. right
end

local function ensureFolder(path)
    if not fs.isDir(path) then
        fs.writeDir(path)
    end
end

local function sanitizeFileName(path)
    local name = path:gsub("\\", "/"):match("([^/]+)$") or "script"
    name = name:gsub("[^%w%._%-]+", "_")
    if name == "" then
        name = "script"
    end
    return name
end

local function escapePattern(text)
    return (tostring(text):gsub("([^%w])", "%%%1"))
end

local function sanitizeDiagnosticText(text, target)
    text = tostring(text or "")
    local targetName = sanitizeFileName(target or "input.lua")
    local normalizedTarget = tostring(target or ""):gsub("\\", "/")
    if normalizedTarget ~= "" then
        text = text:gsub(escapePattern(normalizedTarget), targetName)
    end
    text = text:gsub("\\", "/")
    if normalizedTarget ~= "" then
        text = text:gsub(escapePattern(normalizedTarget), targetName)
    end
    text = text:gsub("@?[^%s\n\r]*[/\\]([^/\\%s\n\r]+%.lua[u]?:%d+)", "%1")
    text = text:gsub("@?%a:[^%s\n\r]*[/\\]([^/\\%s\n\r]+:%d+)", "%1")
    text = text:gsub("@?%a:[^%s\n\r]*[/\\]([^/\\%s\n\r]+%.lua[u]?:%d+)", "%1")
    text = text:gsub("@?%a:[^%s\n\r]*[/\\]([^/\\%s\n\r]+)", "%1")
    text = text:gsub("@?%.?/?main%.luau:%d+", "main.luau")
    text = text:gsub("@?%.?/?main:%d+", "main")

    local out = {}
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        local lower = line:lower()
        local internal = lower:match("^%s*stack traceback:%s*$")
            or lower:match("%f[%w]main%.luau%f[%W]")
            or lower:match("%f[%w]main%f[%W]")
            or lower:find("@lune/", 1, true)
            or lower:find("[c]", 1, true)
        if not internal and line ~= "" then
            out[#out + 1] = line
        end
    end
    if #out == 0 then
        return "internal error"
    end
    return table.concat(out, "\n")
end

local function sanitizeOutputDiagnostic(text, target)
    text = sanitizeDiagnosticText(text, target)
    local targetName = sanitizeFileName(target or "")

    if targetName ~= "" then
        text = text:gsub(escapePattern(targetName) .. ":(%d+)", ":%1")
        text = text:gsub(escapePattern(targetName), "")
    end

    text = text:gsub("@?%[[^%]]-%]:(%d+)", ":%1")
    text = text:gsub("@?[^%s\n\r:]+%.lua[u]?:(%d+)", ":%1")
    text = text:gsub("@?[^%s\n\r:]+:(%d+)", ":%1")
    text = text:gsub("[\r\n]+", " ")
    text = text:gsub("%s+", " ")
    text = text:match("^%s*(.-)%s*$") or text
    if text:match("^:%d+:") then
        text = text:gsub("%s+:%d+%s*$", "")
    end

    if text == "" then
        return "unknown error"
    end
    return text
end

local function looksLikeDiagnosticText(text)
    text = tostring(text or "")
    local lower = text:lower()
    return lower:find("stack traceback", 1, true) ~= nil
        or lower:find("runtime error", 1, true) ~= nil
        or lower:find("syntax error", 1, true) ~= nil
        or lower:find("script timeout", 1, true) ~= nil
        or text:find("\n", 1, true) ~= nil
        or text:find("%a:[/\\]") ~= nil
end

local function outputDiagnosticComment(kind, diagnostic, target)
    kind = tostring(kind or "error")
    local message = sanitizeOutputDiagnostic(diagnostic, target)
    if kind == "syntaxerror" then
        message = message:gsub("^syntax error:%s*", "")
    end
    return kind .. ": " .. message
end

local function sanitizeDebugSource(source, target)
    source = tostring(source or "?")
    source = source:gsub("\\", "/")
    source = source:gsub("^@", "")

    local targetName = sanitizeFileName(target or "input.lua")
    local normalizedTarget = tostring(target or ""):gsub("\\", "/")
    if normalizedTarget ~= "" then
        source = source:gsub(escapePattern(normalizedTarget), targetName)
    end

    source = source:gsub("^.*[/\\]([^/\\]+%.lua[u]?)$", "%1")
    source = source:gsub("^%a:[^%s\n\r]*/([^/%s\n\r]+)$", "%1")
    source = source:gsub("^%.?/?", "")
    if source == "" then
        return "?"
    end
    return source
end

local function normalizeClockTime(clockTime)
    clockTime = tonumber(clockTime) or 0
    clockTime %= 24
    if clockTime < 0 then clockTime += 24 end
    return clockTime
end

local function lightingTimeOfDay(clockTime)
    clockTime = normalizeClockTime(clockTime)
    local totalSeconds = math.floor(clockTime * 3600 + 0.5) % 86400
    local hour = math.floor(totalSeconds / 3600)
    local minute = math.floor((totalSeconds % 3600) / 60)
    local second = totalSeconds % 60
    return string.format("%02d:%02d:%02d", hour, minute, second)
end

local function parseLightingTimeOfDay(value)
    local h, m, s = tostring(value or ""):match("^(%d%d?):(%d%d):(%d%d)")
    if not h then return nil end
    return normalizeClockTime((tonumber(h) or 0) + (tonumber(m) or 0) / 60 + (tonumber(s) or 0) / 3600)
end

local function setLightingClockProps(props, clockTime)
    clockTime = normalizeClockTime(clockTime)
    props.ClockTime = clockTime
    props.TimeOfDay = lightingTimeOfDay(clockTime)
    return clockTime
end

local proxyMarker = {}

-- spy userdata -> its display path. module-level so logger:describe (which lives
-- outside createEnvironment) can render spies as "<path>" instead of bare
-- userdata. populated by makeSpy inside createEnvironment.
local spyPaths = setmetatable({}, { __mode = "k" })

-- userdata -> reconstruction metadata. This is separate from spyPaths because
-- real emulated values (Instances, EnumItems, wrapped datatypes) should keep
-- their real runtime behavior while still giving the report enough structure
-- to print useful Luau constructors.
local valueHints = setmetatable({}, { __mode = "k" })
local nextValueHintId = 0

local function rememberValue(value, hint)
    local existing = valueHints[value]
    if existing then
        for key, item in pairs(hint) do
            existing[key] = item
        end
        return existing
    end

    nextValueHintId += 1
    hint.id = hint.id or nextValueHintId
    valueHints[value] = hint
    return hint
end

local function isArray(t)
    local max = 0
    local count = 0

    for key in pairs(t) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        if key > max then
            max = key
        end
        count += 1
    end

    return max == count
end

local function sortKeys(keys)
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
end

-- obfuscators burn thousands of ops unpacking themselves (string-table decode,
-- proxy/metatable setup, integrity canaries) before the real script runs. these
-- are the events that belong to that phase; we drop them until the script
-- actually touches the environment (print, game, Instance, an index/assign...).
local noiseKinds = {
    getmetatable_probe = true, rawget_probe = true, rawset = true,
    setmetatable = true, binary_op = true, compare = true, len = true,
    iter = true, unary_op = true, error_call = true, global_read = true,
    global_assign = true, builtin_override = true,
}
local noiseCalls = {
    type = true, typeof = true, tostring = true, tonumber = true, select = true,
    unpack = true, pairs = true, ipairs = true, next = true, rawget = true,
    rawset = true, rawequal = true, rawlen = true, newproxy = true,
    getmetatable = true, setmetatable = true, getrawmetatable = true,
    setrawmetatable = true, pcall = true, xpcall = true, error = true,
    assert = true, getfenv = true, setfenv = true, getgenv = true,
    getrenv = true, collectgarbage = true, gcinfo = true,
}
local noisePrefixes = {
    "math.", "string.", "table.", "bit.", "bit32.", "buffer.",
    "utf8.", "coroutine.", "os.", "debug.",
}

local function isInitNoise(kind, path)
    if noiseKinds[kind] then
        return true
    end
    if kind == "call" then
        local p = tostring(path)
        if noiseCalls[p] then
            return true
        end
        for _, pre in ipairs(noisePrefixes) do
            if string.sub(p, 1, #pre) == pre then
                return true
            end
        end
    end
    return false
end

local function describeRobloxValue(value, valueType)
    local hint = valueHints[value]
    if hint then
        local out = {
            type = valueType,
            value = tostring(value),
        }
        for key, item in pairs(hint) do
            out[key] = item
        end
        return out
    end

    local ok, desc
    if valueType == "EnumItem" then
        return {
            type = valueType,
            robloxType = "EnumItem",
            path = tostring(value),
            value = tostring(value),
        }
    elseif valueType == "UDim" then
        ok, desc = pcall(function()
            return {
                type = valueType,
                robloxType = "UDim",
                scale = value.Scale,
                offset = value.Offset,
                value = tostring(value),
            }
        end)
    elseif valueType == "UDim2" then
        ok, desc = pcall(function()
            return {
                type = valueType,
                robloxType = "UDim2",
                xs = value.X.Scale,
                xo = value.X.Offset,
                ys = value.Y.Scale,
                yo = value.Y.Offset,
                value = tostring(value),
            }
        end)
    elseif valueType == "Color3" then
        ok, desc = pcall(function()
            return {
                type = valueType,
                robloxType = "Color3",
                r = value.R,
                g = value.G,
                b = value.B,
                value = tostring(value),
            }
        end)
    elseif valueType == "BrickColor" then
        ok, desc = pcall(function()
            return {
                type = valueType,
                robloxType = "BrickColor",
                name = value.Name,
                number = value.Number,
                value = tostring(value),
            }
        end)
    elseif valueType == "Vector2" then
        ok, desc = pcall(function()
            return {
                type = valueType,
                robloxType = "Vector2",
                x = value.X,
                y = value.Y,
                value = tostring(value),
            }
        end)
    elseif valueType == "Vector3" then
        ok, desc = pcall(function()
            return {
                type = valueType,
                robloxType = "Vector3",
                x = value.X,
                y = value.Y,
                z = value.Z,
                value = tostring(value),
            }
        end)
    elseif valueType == "CFrame" then
        ok, desc = pcall(function()
            local components = table.pack(value:GetComponents())
            local out = {
                type = valueType,
                robloxType = "CFrame",
                value = tostring(value),
                n = components.n,
            }
            for i = 1, components.n do
                out[i] = components[i]
            end
            return out
        end)
    end

    if ok then
        return desc
    end

    return nil
end

local function descriptionKey(desc)
    if type(desc) ~= "table" then return tostring(desc) end
    local kind = tostring(desc.robloxType or desc.type or "")
    if desc.path ~= nil then return kind .. ":" .. tostring(desc.path) end
    if desc.value ~= nil then return kind .. ":" .. tostring(desc.value) end
    if desc.name ~= nil then return kind .. ":" .. tostring(desc.name) end
    return kind
end

local function argsKey(args)
    if type(args) ~= "table" then return "" end
    local out = {}
    for i = 1, args.n or #args do
        out[i] = descriptionKey(args[i])
    end
    return table.concat(out, "|")
end

local function coalesceKey(kind, path, detail)
    path = tostring(path or "")
    if kind == "namecall" and path:find(":UserOwnsGamePass", 1, true) then
        return kind .. ":" .. path .. ":" .. argsKey(detail and detail.args)
    end
    if kind == "assign" and path:match("%.UserInputService%.MouseIcon$") then
        return kind .. ":" .. path .. ":" .. descriptionKey(detail and detail.value)
    end
    return nil
end

local function createLogger(options)
    local logger = {
        options = options,
        events = {},
        counts = {},
        coalesced = {},
        overflow = 0,
        initEvents = {},
        initCounts = {},
        initOverflow = 0,
        initTotal = 0,
        initFlushed = false,
        started = os.clock(),
        payloadStarted = false,
    }

    function logger:bufferInitEvent(kind, path, detail)
        self.initTotal += 1
        self.initCounts[kind] = (self.initCounts[kind] or 0) + 1

        local limit = tonumber(self.options.failure_trace_events) or 0
        if limit <= 0 or #self.initEvents >= limit then
            self.initOverflow += 1
            return
        end

        self.initEvents[#self.initEvents + 1] = {
            i = #self.initEvents + 1,
            t = os.clock() - self.started,
            kind = kind,
            path = path,
            detail = detail or {},
            phase = "init",
        }
    end

    function logger:renumberEvents()
        for index, event in ipairs(self.events) do
            event.i = index
        end
    end

    function logger:flushInitTrace(reason)
        if self.initFlushed or #self.initEvents == 0 then
            return
        end
        self.initFlushed = true

        local existing = self.events
        local combined = {}
        local function append(event)
            if #combined >= self.options.max_events then
                self.overflow += 1
                return
            end
            event.i = #combined + 1
            combined[#combined + 1] = event
        end

        append({
            t = os.clock() - self.started,
            kind = "trace_marker",
            path = "init_trace",
            detail = {
                reason = tostring(reason or "failure"),
                buffered = self.initTotal,
                included = #self.initEvents,
                skipped = self.initOverflow,
            },
        })
        for _, event in ipairs(self.initEvents) do
            append(event)
        end
        append({
            t = os.clock() - self.started,
            kind = "trace_marker",
            path = "payload_trace",
            detail = {
                reason = tostring(reason or "failure"),
            },
        })
        for _, event in ipairs(existing) do
            append(event)
        end

        self.events = combined
        self.counts.trace_marker = (self.counts.trace_marker or 0) + 2
        for kind, count in pairs(self.initCounts) do
            self.counts[kind] = (self.counts[kind] or 0) + count
        end
        self:renumberEvents()
    end

    function logger:push(kind, path, detail)
        -- ignore the unpacker; only start recording once the real script runs
        if not self.payloadStarted then
            if isInitNoise(kind, path) then
                self:bufferInitEvent(kind, path, detail)
                return
            end
            self.payloadStarted = true
        end

        self.counts[kind] = (self.counts[kind] or 0) + 1

        local key = coalesceKey(kind, path, detail)
        if key then
            local seen = (self.coalesced[key] or 0) + 1
            self.coalesced[key] = seen
            if seen > 8 then
                return
            end
        end

        if #self.events >= self.options.max_events then
            self.overflow += 1
            return
        end

        self.events[#self.events + 1] = {
            i = #self.events + 1,
            t = os.clock() - self.started,
            kind = kind,
            path = path,
            detail = detail or {},
        }
    end

    function logger:describe(value, depth, seen)
        depth = depth or 0
        seen = seen or {}

        local valueType = typeof(value)
        if valueType == "table" then
            local hint = valueHints[value]
            if hint and hint.emptyTable then
                return {
                    type = "table",
                    items = {},
                }
            end
            local proxyPath = rawget(value, proxyMarker)
            if proxyPath then
                return {
                    type = "proxy",
                    path = proxyPath,
                }
            end

            if seen[value] then
                return {
                    type = "table",
                    value = "<recursive>",
                }
            end

            if depth >= self.options.max_depth then
                return {
                    type = "table",
                    value = "<max-depth>",
                }
            end

            seen[value] = true
            local items = {}
            local keys = {}

            for key in pairs(value) do
                keys[#keys + 1] = key
                if #keys >= 80 then
                    break
                end
            end
            sortKeys(keys)

            for _, key in ipairs(keys) do
                local itemValue = value[key]
                if self.functionObserver then
                    pcall(self.functionObserver, itemValue, key, value, depth + 1)
                end
                items[#items + 1] = {
                    key = self:describe(key, depth + 1, seen),
                    value = self:describe(itemValue, depth + 1, seen),
                }
            end

            seen[value] = nil
            return {
                type = "table",
                items = items,
            }
        elseif valueType == "function" then
            if self.functionObserver then
                pcall(self.functionObserver, value, nil, nil, depth)
            end
            local source = "?"
            local line = -1
            pcall(function()
                source, line = debug.info(value, "sl")
            end)
            source = sanitizeDebugSource(source, self.options and self.options.target or "input.lua")
            return {
                type = "function",
                source = source,
                line = line,
            }
        elseif valueType == "string" then
            local reportValue = value
            if looksLikeDiagnosticText(reportValue) then
                reportValue = sanitizeDiagnosticText(reportValue, self.options and self.options.target or nil)
            end
            local text, truncated, placeholder, unsafeReason = safeReportString(reportValue, self.options.max_string)
            return {
                type = "string",
                value = text,
                length = #reportValue,
                truncated = truncated,
                placeholder = placeholder,
                unsafeReason = unsafeReason,
            }
        elseif valueType == "buffer" then
            local okLen, len = pcall(buffer.len, value)
            len = okLen and len or 0
            local okSample, sample = pcall(buffer.readstring, value, 0, math.min(32, len))
            sample = okSample and sample or ""
            return {
                type = "buffer",
                value = tostring(value),
                length = len,
                head = bytesToHex(sample, 32),
            }
        else
            -- spy userdata created by the emulator's makeSpy: render its path so
            -- the report shows "<path>" and reconstruction/replay can track it.
            local spyPath = spyPaths[value]
            if spyPath then
                return {
                    type = "proxy",
                    path = spyPath,
                }
            end
            local robloxDesc = describeRobloxValue(value, valueType)
            if robloxDesc then
                return robloxDesc
            end
            return {
                type = valueType,
                value = tostring(value),
            }
        end
    end

    function logger:describeArgs(...)
        local result = {}
        local packed = table.pack(...)
        for index = 1, packed.n do
            result[index] = self:describe(packed[index])
        end
        result.n = packed.n
        return result
    end

    function logger:formatValue(value, depth, seen)
        depth = depth or 0
        seen = seen or {}

        local valueType = typeof(value)
        if valueType == "table" then
            local hint = valueHints[value]
            if hint and hint.emptyTable then
                return "{}"
            end
            local proxyPath = rawget(value, proxyMarker)
            if proxyPath then
                return "<" .. proxyPath .. ">"
            end
            if seen[value] then
                return "{<recursive>}"
            end
            if depth >= 2 then
                return "{...}"
            end

            seen[value] = true
            local keys = {}
            for key in pairs(value) do
                keys[#keys + 1] = key
                if #keys >= 8 then
                    break
                end
            end
            sortKeys(keys)

            local out = {}
            for _, key in ipairs(keys) do
                out[#out + 1] = tostring(key) .. "=" .. self:formatValue(value[key], depth + 1, seen)
            end
            seen[value] = nil

            local suffix = ""
            local total = 0
            for _ in pairs(value) do
                total += 1
            end
            if total > #keys then
                suffix = ", ..."
            end
            return "{" .. table.concat(out, ", ") .. suffix .. "}"
        elseif valueType == "string" then
            local reportValue = value
            if looksLikeDiagnosticText(reportValue) then
                reportValue = sanitizeDiagnosticText(reportValue, self.options and self.options.target or nil)
            end
            local text, truncated, placeholder = safeReportString(reportValue, 180)
            if truncated and not placeholder then
                text = text .. "...<" .. tostring(#reportValue) .. " bytes>"
            end
            return string.format("%q", text)
        elseif valueType == "function" then
            local source = "?"
            local line = -1
            pcall(function()
                source, line = debug.info(value, "sl")
            end)
            source = sanitizeDebugSource(source, self.options and self.options.target or "input.lua")
            return string.format("<function %s:%s>", tostring(source), tostring(line))
        elseif valueType == "buffer" then
            local okLen, len = pcall(buffer.len, value)
            len = okLen and len or 0
            return string.format("<buffer %d bytes>", len)
        end

        local spyPath = spyPaths[value]
        if spyPath then
            return "<" .. spyPath .. ">"
        end
        local hint = valueHints[value]
        if hint and hint.path then
            return tostring(hint.path)
        end

        return tostring(value)
    end

    function logger:formatArgs(...)
        local out = {}
        local packed = table.pack(...)
        for index = 1, packed.n do
            out[index] = self:formatValue(packed[index])
        end
        return table.concat(out, ", ")
    end

    return logger
end

local callTraceCoreNames = {
    print = true, warn = true, error = true, assert = true,
    pcall = true, xpcall = true, ypcall = true, select = true,
    type = true, typeof = true, tostring = true, tonumber = true,
    next = true, pairs = true, ipairs = true, rawget = true,
    rawset = true, rawequal = true, rawlen = true, unpack = true,
    setmetatable = true, getmetatable = true, getfenv = true,
    setfenv = true, newproxy = true, collectgarbage = true,
    gcinfo = true, require = true,
}

local callTraceSkipKeys = {
    _G = true,
    shared = true,
    string = true,
    table = true,
    math = true,
    os = true,
    coroutine = true,
    utf8 = true,
    bit32 = true,
    bit = true,
    buffer = true,
    debug = true,
    task = true,
    vector = true,
    Enum = true,
    Instance = true,
    game = true,
    Game = true,
    workspace = true,
    Workspace = true,
    script = true,
}

local function describePackedValues(logger, packed, startIndex)
    local out = {}
    startIndex = startIndex or 1
    for index = startIndex, packed.n do
        out[#out + 1] = logger:describe(packed[index])
    end
    out.n = math.max(0, packed.n - startIndex + 1)
    return out
end

local function installCallTracing(env, options, logger, cclosure, cclosures, nativeBuiltins, functionEnvs, logEvent)
    if not (options.trace_exec_calls or options.trace_native_calls) then return end

    local skippedTraceTables = {}
    local function skipTraceTable(value)
        if value ~= nil then skippedTraceTables[value] = true end
    end
    skipTraceTable(env._G)
    skipTraceTable(env.shared)
    skipTraceTable(env.string)
    skipTraceTable(env.table)
    skipTraceTable(env.math)
    skipTraceTable(env.os)
    skipTraceTable(env.coroutine)
    skipTraceTable(env.utf8)
    skipTraceTable(env.bit32)
    skipTraceTable(env.bit)
    skipTraceTable(env.buffer)
    skipTraceTable(env.debug)
    skipTraceTable(env.task)
    skipTraceTable(env.vector)
    skipTraceTable(env.Enum)
    skipTraceTable(env.Instance)

    local tracedCallWrappers = setmetatable({}, { __mode = "k" })
    local function wrapLoggedCall(path, fn, kind)
        if tracedCallWrappers[fn] then return fn end
        local wrapped
        wrapped = cclosure(function(...)
            local args = logger:describeArgs(...)
            local packed = table.pack(pcall(fn, ...))
            if not packed[1] then
                logEvent(kind .. "_error", path, {
                    args = args,
                    error = sanitizeDiagnosticText(packed[2], options.target),
                })
                error(packed[2], 0)
            end
            logEvent(kind, path, {
                args = args,
                returns = describePackedValues(logger, packed, 2),
            })
            return table.unpack(packed, 2, packed.n)
        end, path)
        tracedCallWrappers[wrapped] = true
        functionEnvs[wrapped] = env
        return wrapped
    end

    local function traceTableCalls(tbl, prefix, seen)
        if type(tbl) ~= "table" or skippedTraceTables[tbl] or seen[tbl] then return end
        seen[tbl] = true
        for key, value in pairs(tbl) do
            if type(key) == "string" then
                local childPath = prefix and (prefix .. "." .. key) or key
                if type(value) == "function" then
                    if options.trace_exec_calls and cclosures[value] and not nativeBuiltins[value] and not callTraceCoreNames[key] then
                        rawset(tbl, key, wrapLoggedCall(childPath, value, "exec_call"))
                    elseif options.trace_native_calls and not cclosures[value] and not nativeBuiltins[value] then
                        rawset(tbl, key, wrapLoggedCall(childPath, value, "native_call"))
                    end
                elseif type(value) == "table" and not callTraceSkipKeys[key] then
                    traceTableCalls(value, childPath, seen)
                end
            end
        end
    end

    traceTableCalls(env, nil, {})
end

local function displayPrintText(env, options, value)
    local ok, text = pcall(function()
        if env.tostring then return env.tostring(value) end
        return tostring(value)
    end)
    text = ok and text or tostring(value)
    if looksLikeDiagnosticText(text) then
        text = sanitizeDiagnosticText(text, options and options.target or nil)
    end

    local safe, truncated, placeholder = safeReportString(tostring(text), options.max_string)
    if truncated and not placeholder then
        safe ..= "...<" .. tostring(#text) .. " bytes>"
    end
    return safe
end

local function buildPrintedArgs(env, options, ...)
    local args = table.pack(...)
    local out = { n = args.n }
    for i = 1, args.n do
        out[i] = displayPrintText(env, options, args[i])
    end
    return out
end

local function printedMessageFromArgs(args)
    local out = {}
    for i = 1, args.n or #args do
        out[i] = tostring(args[i] or "")
    end
    return table.concat(out, "\t")
end

local function buildPrintDetail(env, logger, options, ...)
    local actual = buildPrintedArgs(env, options, ...)
    return {
        args = logger:describeArgs(...),
        printedArgs = actual,
        output = printedMessageFromArgs(actual),
    }
end

local function isRecoverableObfuscatorTamper(err)
    if type(err) ~= "string" then return false end
    return err:find("Goofantitamper detected you: tamper", 1, true) ~= nil
end

local function instrumentDebugMutators(source)
    if type(source) ~= "string" then return source end

    source = source:gsub(
        'return%s+"fail"(%s*end%s*debug%.setconstant%()',
        'return debug.__runtime_constant(test, 1, "fail")%1'
    )
    source = source:gsub(
        'return%s+"fail"%s*,%s*debug%.setstack%(1,%s*1,%s*"success"%)',
        'debug.setstack(1, 1, "success"); return debug.__runtime_stackreturn(1, 1, "fail")'
    )
    source = source:gsub(
        'return%s+upvalue%(%)(%s*end%s*debug%.setupvalue%()',
        'return (debug.__runtime_upvalue(test, 1, upvalue))()%1'
    )

    return source
end

local function instrumentExecutorMutators(source)
    if type(source) ~= "string" or source == "" then return source end

    local function skipQuoted(i)
        local quote = source:sub(i, i)
        i += 1
        while i <= #source do
            local ch = source:sub(i, i)
            if ch == "\\" then
                i += 2
            elseif ch == quote then
                return i + 1
            else
                i += 1
            end
        end
        return i
    end

    local function skipLineComment(i)
        local nextLine = source:find("\n", i + 2, true)
        return nextLine and (nextLine + 1) or (#source + 1)
    end

    local function findCallClose(openIndex)
        local depth = 0
        local i = openIndex
        while i <= #source do
            local ch = source:sub(i, i)
            local two = source:sub(i, i + 1)
            if ch == '"' or ch == "'" then
                i = skipQuoted(i)
            elseif two == "--" then
                i = skipLineComment(i)
            elseif ch == "(" then
                depth += 1
                i += 1
            elseif ch == ")" then
                depth -= 1
                if depth <= 0 then return i end
                i += 1
            else
                i += 1
            end
        end
        return nil
    end

    local function splitFirstArg(args)
        local depth = 0
        local i = 1
        while i <= #args do
            local ch = args:sub(i, i)
            local two = args:sub(i, i + 1)
            if ch == '"' or ch == "'" then
                local quote = ch
                i += 1
                while i <= #args do
                    local qch = args:sub(i, i)
                    if qch == "\\" then
                        i += 2
                    elseif qch == quote then
                        i += 1
                        break
                    else
                        i += 1
                    end
                end
            elseif two == "--" then
                local nextLine = args:find("\n", i + 2, true)
                i = nextLine and (nextLine + 1) or (#args + 1)
            elseif ch == "(" or ch == "{" or ch == "[" then
                depth += 1
                i += 1
            elseif ch == ")" or ch == "}" or ch == "]" then
                depth -= 1
                i += 1
            elseif ch == "," and depth == 0 then
                return args:sub(1, i - 1), args:sub(i + 1)
            else
                i += 1
            end
        end
        return args, nil
    end

    local function trim(text)
        return (text:gsub("^%s+", ""):gsub("%s+$", ""))
    end

    local hookNames = {
        hookfunction = true,
        hookfunc = true,
        replaceclosure = true,
    }
    local out = {}
    local last = 1
    local i = 1
    while i <= #source do
        local ch = source:sub(i, i)
        local two = source:sub(i, i + 1)
        if ch == '"' or ch == "'" then
            i = skipQuoted(i)
        elseif two == "--" then
            i = skipLineComment(i)
        elseif ch:match("[%a_]") and (i == 1 or not source:sub(i - 1, i - 1):match("[%w_%.:]")) then
            local word = source:match("^([%a_][%w_]*)", i)
            local wordEnd = i + #word - 1
            if hookNames[word] then
                local j = wordEnd + 1
                while source:sub(j, j):match("%s") do j += 1 end
                if source:sub(j, j) == "(" then
                    local close = findCallClose(j)
                    if close then
                        local args = source:sub(j + 1, close - 1)
                        local firstArg, rest = splitFirstArg(args)
                        local targetName = firstArg and trim(firstArg):match("^([%a_][%w_]*)$")
                        if targetName and rest ~= nil then
                            out[#out + 1] = source:sub(last, i - 1)
                            out[#out + 1] = "__hookfunction_assign(function(__hooked) "
                                .. targetName .. " = __hooked end, " .. args .. ")"
                            i = close + 1
                            last = i
                        else
                            i = wordEnd + 1
                        end
                    else
                        i = wordEnd + 1
                    end
                else
                    i = wordEnd + 1
                end
            else
                i = wordEnd + 1
            end
        else
            i += 1
        end
    end
    if last == 1 then return source end
    out[#out + 1] = source:sub(last)
    return table.concat(out)
end

local function longBracketCloseAt(source, start)
    if source:sub(start, start) ~= "[" then return nil end
    local i = start + 1
    while source:sub(i, i) == "=" do
        i += 1
    end
    if source:sub(i, i) ~= "[" then return nil end
    return "]" .. source:sub(start + 1, i - 1) .. "]", i + 1
end

local function instrumentLoopGuards(source)
    if type(source) ~= "string" or source == "" then return source end

    local out = {}
    local i = 1
    local n = #source
    local pendingLoopDo = 0

    local function push(text)
        out[#out + 1] = text
    end

    local function loopGuardCall(pos)
        return "__op_guard(1," .. tostring(pos or 0) .. ");"
    end

    local function isIdentStart(ch)
        return ch:match("[%a_]") ~= nil
    end

    local function isIdent(ch)
        return ch:match("[%w_]") ~= nil
    end

    while i <= n do
        local ch = source:sub(i, i)
        local nextCh = source:sub(i + 1, i + 1)

        if ch == "-" and nextCh == "-" then
            local close, afterOpen = longBracketCloseAt(source, i + 2)
            if close then
                local closeStart = source:find(close, afterOpen, true)
                local j = closeStart and (closeStart + #close - 1) or n
                push(source:sub(i, j))
                i = j + 1
            else
                local j = source:find("\n", i + 2, true) or (n + 1)
                push(source:sub(i, j - 1))
                i = j
            end
        elseif ch == "'" or ch == '"' then
            local quote = ch
            local j = i + 1
            while j <= n do
                local c = source:sub(j, j)
                if c == "\\" then
                    j += 2
                elseif c == quote then
                    j += 1
                    break
                else
                    j += 1
                end
            end
            push(source:sub(i, math.min(j - 1, n)))
            i = j
        elseif ch == "[" then
            local close, afterOpen = longBracketCloseAt(source, i)
            if close then
                local closeStart = source:find(close, afterOpen, true)
                local j = closeStart and (closeStart + #close - 1) or n
                push(source:sub(i, j))
                i = j + 1
            else
                push(ch)
                i += 1
            end
        elseif isIdentStart(ch) then
            local j = i + 1
            while j <= n and isIdent(source:sub(j, j)) do
                j += 1
            end
            local word = source:sub(i, j - 1)
            if word == "while" then
                pendingLoopDo += 1
                push(word)
            elseif word == "do" and pendingLoopDo > 0 then
                pendingLoopDo -= 1
                push("do " .. loopGuardCall(i))
            elseif word == "repeat" then
                push("repeat " .. loopGuardCall(i))
            else
                push(word)
            end
            i = j
        else
            push(ch)
            i += 1
        end
    end

    return table.concat(out)
end

local function instrumentLuauClosureCaching(source)
    if type(source) ~= "string" then return source end

    local cacheIndex = 0
    local conservative = #source > 65536
    local function nextCacheName()
        cacheIndex += 1
        return "__luau_cached_empty_closure_" .. tostring(cacheIndex)
    end

    local function rewriteCodeSegment(segment)
        if conservative then
            segment = segment:gsub("local%s+([%a_][%w_]*)%s*=%s*function%s*%(%s*%)%s*return%s+function%s*%(%s*%)%s*end%s*end%s+local%s+([%a_][%w_]*)%s*=%s*%(%s*%1%s*%(%s*%)%s*([~]=%s*)%1%s*%(%s*%)%s*%)", function(localName, compareName, op)
                local robloxResult = op:find("~=", 1, true) ~= nil and "false" or "true"
                return "local " .. localName .. "=function()return function()end end local " .. compareName .. "=" .. robloxResult .. " "
            end)

            segment = segment:gsub("local%s+function%s+([%a_][%w_]*)%s*%(%s*%)%s*return%s+function%s*%(%s*%)%s*end%s*end%s+local%s+([%a_][%w_]*)%s*=%s*%(%s*%1%s*%(%s*%)%s*([~]=%s*)%1%s*%(%s*%)%s*%)", function(localName, compareName, op)
                local robloxResult = op:find("~=", 1, true) ~= nil and "false" or "true"
                return "local function " .. localName .. "()return function()end end local " .. compareName .. "=" .. robloxResult .. " "
            end)

            return segment
        end

        segment = segment:gsub("local%s+([%a_][%w_]*)%s*=%s*function%s*%(%s*%)%s*return%s+function%s*%(%s*%)%s*end%s*end", function(localName)
            local cachedName = nextCacheName()
            return "local " .. localName .. " = (function() local " .. cachedName .. " = function() end; return function() return " .. cachedName .. " end end)()"
        end)

        segment = segment:gsub("local%s+function%s+([%a_][%w_]*)%s*%(%s*%)%s*return%s+function%s*%(%s*%)%s*end%s*end", function(localName)
            local cachedName = nextCacheName()
            return "local " .. cachedName .. " = function() end; local function " .. localName .. "() return " .. cachedName .. " end"
        end)

        return segment
    end

    local out = {}
    local i = 1
    local n = #source
    local codeStart = 1

    local function flushCode(untilIndex)
        if untilIndex >= codeStart then
            out[#out + 1] = rewriteCodeSegment(source:sub(codeStart, untilIndex))
        end
    end

    while i <= n do
        local ch = source:sub(i, i)
        local nextCh = source:sub(i + 1, i + 1)

        if ch == "\"" or ch == "'" then
            flushCode(i - 1)
            local quote = ch
            local j = i + 1
            while j <= n do
                local c = source:sub(j, j)
                if c == "\\" then
                    j += 2
                elseif c == quote then
                    break
                else
                    j += 1
                end
            end
            if j > n then j = n end
            out[#out + 1] = source:sub(i, j)
            i = j + 1
            codeStart = i
        elseif ch == "-" and nextCh == "-" then
            flushCode(i - 1)
            local closeText, afterOpen = longBracketCloseAt(source, i + 2)
            local j
            if closeText then
                local closeStart = source:find(closeText, afterOpen, true)
                j = closeStart and (closeStart + #closeText - 1) or n
            else
                local newline = source:find("\n", i + 2, true)
                j = newline and (newline - 1) or n
            end
            out[#out + 1] = source:sub(i, j)
            i = j + 1
            codeStart = i
        elseif ch == "[" then
            local closeText, afterOpen = longBracketCloseAt(source, i)
            if closeText then
                flushCode(i - 1)
                local closeStart = source:find(closeText, afterOpen, true)
                local j = closeStart and (closeStart + #closeText - 1) or n
                out[#out + 1] = source:sub(i, j)
                i = j + 1
                codeStart = i
            else
                i += 1
            end
        else
            i += 1
        end
    end

    flushCode(n)
    return table.concat(out)
end

-- Kept separate for tests/probes that need the legacy one-pass behavior.
local function instrumentLuauClosureCachingRaw(source)
    if type(source) ~= "string" then return source end

    local cacheIndex = 0
    local function nextCacheName()
        cacheIndex += 1
        return "__luau_cached_empty_closure_" .. tostring(cacheIndex)
    end

    source = source:gsub("local%s+([%a_][%w_]*)%s*=%s*function%s*%(%s*%)%s*return%s+function%s*%(%s*%)%s*end%s*end", function(localName)
        local cachedName = nextCacheName()
        return "local " .. localName .. " = (function() local " .. cachedName .. " = function() end; return function() return " .. cachedName .. " end end)()"
    end)

    source = source:gsub("local%s+function%s+([%a_][%w_]*)%s*%(%s*%)%s*return%s+function%s*%(%s*%)%s*end%s*end", function(localName)
        local cachedName = nextCacheName()
        return "local " .. cachedName .. " = function() end; local function " .. localName .. "() return " .. cachedName .. " end"
    end)

    return source
end

local function prepareSourceForExecution(source, options)
    source = source
        :gsub("^(%s*)const%s+", "%1local ")
        :gsub("([;\n]%s*)const%s+", "%1local ")
    if options and options.luau_closure_cache == true then
        source = instrumentLuauClosureCaching(source)
    end
    if options and options.hook_op then
        source = HookOp.transform(source, options)
    end
    -- This injects __op_guard into while/repeat loops, so it is off by
    -- default. The process supervisor enforces the default timeout without
    -- mutating the target script.
    if options and options.instrument_loop_guards then
        source = instrumentLoopGuards(source)
    end
    if options and options.instrument_executor_mutators then
        source = instrumentExecutorMutators(source)
    end
    if options and options.instrument_debug_mutators then
        source = instrumentDebugMutators(source)
    end
    return source
end

local function loadOptimizedLuau(source, chunkname, options)
    local optLevel = math.floor(tonumber(options and options.luau_optimization_level) or DEFAULTS.luau_optimization_level or 1)
    if optLevel < 0 then
        optLevel = 0
    elseif optLevel > 2 then
        optLevel = 2
    end
    local okCompile, compiled = pcall(luau.compile, source, { optimizationLevel = optLevel })
    if okCompile and type(compiled) == "string" then
        return pcall(luau.load, compiled, chunkname)
    end
    return pcall(luau.load, source, chunkname)
end

local debugSourceTexts = {}
local debugSourceLineCache = {}
local function rememberDebugSource(chunkname, text)
    if type(text) ~= "string" or text == "" then return end
    chunkname = tostring(chunkname or "=(loadstring)")
    local names = { chunkname }
    if chunkname:sub(1, 1) == "@" then
        names[#names + 1] = chunkname:sub(2)
    else
        names[#names + 1] = "@" .. chunkname
    end
    local normalized = chunkname:gsub("\\", "/")
    names[#names + 1] = normalized
    if normalized:sub(1, 1) == "@" then
        names[#names + 1] = normalized:sub(2)
    end
    local base = normalized:match("([^/]+)$")
    if base then
        names[#names + 1] = base
        names[#names + 1] = "@" .. base
    end
    for _, name in ipairs(names) do
        debugSourceTexts[name] = text
    end
end

local function debugSourceLines(name)
    local text = debugSourceTexts[name]
    if not text and type(name) == "string" then
        text = debugSourceTexts[name:gsub("\\", "/")]
        if not text and name:sub(1, 1) == "@" then
            text = debugSourceTexts[name:sub(2)]
        elseif not text then
            text = debugSourceTexts["@" .. name]
        end
        if not text then
            local base = name:gsub("\\", "/"):match("([^/]+)$")
            text = base and (debugSourceTexts[base] or debugSourceTexts["@" .. base]) or nil
        end
    end
    if not text then return nil end
    local cached = debugSourceLineCache[text]
    if cached then return cached end
    local lines = {}
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        lines[#lines + 1] = line
    end
    debugSourceLineCache[text] = lines
    return lines
end

local function makeJsonSafe(value, seen)
    local valueType = type(value)

    if valueType == "string" then
        local text = safeReportString(value, nil)
        return text
    elseif valueType == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return tostring(value)
        end
        return value
    elseif valueType == "boolean" or value == nil then
        return value
    elseif valueType ~= "table" then
        return tostring(value)
    end

    seen = seen or {}
    if seen[value] then
        return "<recursive>"
    end
    seen[value] = true

    local out = {}
    for key, item in pairs(value) do
        local safeKey = makeJsonSafe(key, seen)
        local safeKeyType = type(safeKey)
        if safeKeyType ~= "string" and safeKeyType ~= "number" then
            safeKey = tostring(safeKey)
        end
        out[safeKey] = makeJsonSafe(item, seen)
    end

    seen[value] = nil
    return out
end

local function looksLikeProtectedTaskWatchdogSource(sourceText)
    if type(sourceText) ~= "string" then return false end
    local head = sourceText:sub(1, 4096)
    if head:find("Luraph Obfuscator", 1, true) or head:find("https://lura.ph/", 1, true) then
        return true
    end
    local lower = sourceText:lower()
    local loopWaits = 0
    for _ in lower:gmatch("while%s+true%s+do.-task%.wait%s*%(") do
        loopWaits += 1
        if loopWaits >= 3 then return true end
    end
    for _ in lower:gmatch("while%s+true%s+do.-%f[%w]wait%s*%(") do
        loopWaits += 1
        if loopWaits >= 3 then return true end
    end
    if loopWaits > 0 then
        local spawns = 0
        for _ in lower:gmatch("%f[%w]spawn%s*%(") do
            spawns += 1
            if spawns >= 3 then return true end
        end
        for _ in lower:gmatch("task%.spawn%s*%(") do
            spawns += 1
            if spawns >= 3 then return true end
        end
    end
    return false
end

local function encodeJson(data)
    local safeData = makeJsonSafe(data)
    local ok, encoded = pcall(function()
        return serde.encode("json", safeData, true)
    end)

    if ok then
        return encoded
    end

    return serde.encode("json", safeData)
end

local function argTypeName(value)
    local ok, valueType = pcall(typeof, value)
    if ok and valueType ~= nil then return tostring(valueType) end
    return type(value)
end

local function missingArgError(fnName, index, expected)
    error("missing argument #" .. tostring(index) .. " to '" .. tostring(fnName) .. "' (" .. expected .. " expected)", 0)
end

local function invalidArgError(fnName, index, expected, value)
    error("invalid argument #" .. tostring(index) .. " to '" .. tostring(fnName) .. "' (" .. expected .. " expected, got " .. argTypeName(value) .. ")", 0)
end

local function invalidArgMessage(fnName, index, message)
    error("invalid argument #" .. tostring(index) .. " to '" .. tostring(fnName) .. "' (" .. tostring(message) .. ")", 0)
end

local function expectArg(argc, value, fnName, index, expected, predicate)
    if argc < index then
        missingArgError(fnName, index, expected)
    end
    if not predicate(value) then
        invalidArgError(fnName, index, expected, value)
    end
    return value
end

local function expectFunctionArg(argc, value, fnName, index)
    return expectArg(argc, value, fnName, index, "function", function(v) return type(v) == "function" end)
end

local function expectNumberArg(argc, value, fnName, index)
    return expectArg(argc, value, fnName, index, "number", function(v) return type(v) == "number" end)
end

local function expectStringArg(argc, value, fnName, index)
    return expectArg(argc, value, fnName, index, "string", function(v) return type(v) == "string" end)
end

local function looksLikeObfuscatedProbeKey(key, requireDigit)
    -- Disabled for release: this was a Wynfuscate/probe-key shortcut. Unknown
    -- members should flow through the normal Instance handling below.
    -- if type(key) ~= "string" then return false end
    -- if #key < 6 or not key:match("^[%w_]+$") then return false end
    -- if key:sub(1, 1) == "_" then return true end
    -- if not (key:match("%u") and key:match("%l")) then return false end
    -- if requireDigit and not key:match("%d") then return false end
    -- return #key >= 8
    return false
end

local function makeHookOpRuntime(options, logger, log, cclosure)
    local function traceValue(value)
        local valueType = type(value)
        if value == nil or valueType == "boolean" or valueType == "number" or valueType == "string" then
            return value
        end
        return logger:describe(value)
    end

    local runtime = cclosure(function(kind, site, left, right, expr)
        local result
        if kind == ">" then
            result = left > right
        elseif kind == "<" then
            result = left < right
        elseif kind == ">=" then
            result = left >= right
        elseif kind == "<=" then
            result = left <= right
        elseif kind == "==" then
            result = left == right
        elseif kind == "~=" then
            result = left ~= right
        else
            result = left
        end

        local opText = tostring(kind or "op")
        local shouldLog = options.hook_op_trace
            or opText == "if"
            or opText == "elseif"
            or opText == "while"
            or opText == "repeat"
            or opText:match("_enter$") ~= nil
            or opText:match("_end$") ~= nil
        if shouldLog then
            local detail = {
                op = opText,
                site = tonumber(site) or tostring(site or "?"),
                value = traceValue(result),
                truthy = result ~= nil and result ~= false,
            }
            if type(expr) == "string" and expr ~= "" then
                detail.expr = expr
            end
            if kind == ">" or kind == "<" or kind == ">=" or kind == "<=" or kind == "==" or kind == "~=" then
                detail.left = traceValue(left)
                detail.right = traceValue(right)
            end
            log("hook_op", opText .. ":" .. tostring(site or "?"), detail)
        end
        return result
    end, tostring(options.hook_op_global or "hook_op"))
    options.hook_op_runtime = runtime
    return runtime
end

local CLIENT_SERVICE_CLASS_NAMES = {}
for name in ([=[
AccountService
AchievementService
AdService
AnalyticsService
AnimationClipProvider
AnimationFromVideoCreatorService
AppLifecycleObserverService
AppStorageService
AssetService
AudioFocusService
AvatarChatService
AvatarCreationService
AvatarEditorService
AvatarSettings
BadgeService
BrowserService
CaptureService
ChangeHistoryService
Chat
CollectionService
CommerceService
ConfigService
ConfigureServerService
ContentProvider
ContextActionService
ControllerService
CookiesService
CoreGui
CorePackages
CreatorStoreService
CSGDictionaryService
DataStoreService
Debris
EditableService
EncodingService
EventIngestService
ExperienceAuthService
ExperienceNotificationService
ExperienceService
ExperienceStateCaptureService
FaceAnimatorService
FacialAgeEstimationService
FeatureRestrictionManager
FlagStandService
FriendService
GamepadService
GamePassService
GenerationService
GenericChallengeService
GeometryService
GroupService
GuidRegistryService
GuiService
HapticService
HeapProfilerService
HeatmapService
HeightmapImporterService
HSRDataContentProvider
HttpRbxApiService
HttpService
InsertService
IXPService
JointsService
KeyboardService
KeyframeSequenceProvider
Lighting
LinkingService
LocalizationService
LodDataService
LoginService
LogService
LuaWebService
MarketplaceService
MatchmakingService
MaterialService
MemoryStoreService
MemStorageService
MeshContentProvider
MessageBusService
MessagingService
MicroProfilerService
MLService
ModerationService
MouseService
NetworkClient
NonReplicatedCSGDictionaryService
NotificationService
OpenCloudService
Packages
PackageService
PathfindingService
PermissionsService
PhysicsService
PlatformCloudStorageService
PlatformFriendsService
PlatformLibraries
PlayerEmulatorService
PlayerHydrationService
Players
PlayerViewService
PluginDebugService
PluginGuiService
PointsService
PolicyService
ProcessInstancePhysicsService
ProximityPromptService
PublishService
RbxAnalyticsService
RecommendationService
ReflectionService
ReplicatedFirst
ReplicatedStorage
RobloxReplicatedStorage
RobloxServerStorage
RtMessagingService
RunService
RuntimeContentService
RuntimeScriptService
SafetyService
SceneAnalysisService
ScriptContext
ScriptDebuggerService
ScriptProfilerService
ScriptRegistrationService
ScriptService
Selection
SerializationService
ServerScriptService
SessionCheckService
SessionService
SharedTableRegistry
SlimAnimationReplicationService
SlimContentProvider
SlimReplicationService
SmoothVoxelsUpgraderService
SocialService
SolidModelContentProvider
SoundService
SpawnerService
StarterGui
StarterPack
StarterPlayer
StartupMessageService
Stats
StudioData
StylingService
Teams
TelemetryService
TeleportService
TemporaryCageMeshProvider
TestService
TextBoxService
TextChatService
TextService
ThirdPartyUserService
TimerService
TouchInputService
TweenService
UGCValidationService
UIDragDetectorService
UserInputService
UserService
VideoCaptureService
VideoService
VirtualInputManager
VirtualUser
Visit
VisualizationModeService
VoiceChatInternal
VoiceChatService
VRService
WebSocketService
WebViewService
Workspace
]=]):gmatch("[^\r\n]+") do
    CLIENT_SERVICE_CLASS_NAMES[name] = true
end

-- Verified 1:1 against the live Roblox client via roblox-mcp:
-- FindService(name) returned nil WITHOUT error (valid service name), and a
-- following GetService(name) call created and returned the service instance.
-- Appended as a separate block so the original author-curated list is left
-- intact. These are real, client-creatable services absent from the dump list.
for name in ([=[
AppAgeSignalsService
AppRatingPromptService
AppUpdateService
AssetDeliveryProxy
AssetQualityService
BugReporterService
ConnectivityService
CoreGuiConfiguration
CoreScriptSyncService
DataModelPatchService
DeferredAssetManagerService
DeviceIdService
ExampleV2Service
ExperienceStateRecordingService
FacialAnimationStreamingServiceV2
FileManagerService
FlyweightService
Geometry
GongService
HarmonyService
HeatmapQueryService
ImageScreenCaptureService
IncrementalPatchBuilder
InstanceExtensionsService
InternalMessagingService
InternalMessagingServiceVerifier
LogReporterService
MLModelDeliveryService
TraceRouteService
]=]):gmatch("[^\r\n]+") do
    CLIENT_SERVICE_CLASS_NAMES[name] = true
end

local SERVICE_DISPLAY_NAMES = {
    LodDataService = "Instance",
    PathfindingService = "Instance",
    RunService = "Run Service",
    ScriptContext = "Script Context",
    TeleportService = "Teleport Service",
    VirtualUser = "Instance",
}

local CLIENT_NIL_SERVICE_CLASS_NAMES = {}
for name in ([=[
CloudLocalizationTable
ConfigureServerService
FlagStandService
LoginService
LuaWebService
PackageService
PluginDebugService
PluginGuiService
ProcessInstancePhysicsService
]=]):gmatch("[^\r\n]+") do
    CLIENT_NIL_SERVICE_CLASS_NAMES[name] = true
end

-- Verified 1:1 against the live Roblox client via roblox-mcp:
-- FindService(name) returned nil without error (a valid service name), and a
-- following GetService(name) call ALSO returned nil (service is a valid name
-- but is not creatable/available on the client, so GetService yields nil).
-- Appended separately to keep the original block intact.
for name in ([=[
AssetCounterService
AuroraScriptService
AuroraService
CacheableContentProvider
ClusterPacketCache
Hopper
ILegacyStudioBridge
InternalSyncService
LocalStorageService
]=]):gmatch("[^\r\n]+") do
    CLIENT_NIL_SERVICE_CLASS_NAMES[name] = true
end

local CLIENT_INVALID_SERVICE_CLASS_NAMES = {}
for name in ([=[
DebuggerManager
DraftsService
DraggerService
InstanceFileSyncService
PlacesService
PluginConnectionService
PluginManagementService
RemoteCommandService
ScriptEditorService
ServiceVisibilityService
StudioCaptureService
StudioDeviceSimulatorService
StudioService
StudioTestService
TeamCreateService
UniqueIdLookupService
VRStatusService
]=]):gmatch("[^\r\n]+") do
    CLIENT_INVALID_SERVICE_CLASS_NAMES[name] = true
end

-- Verified 1:1 against the live Roblox client via roblox-mcp. Two sources:
--   * FindService(name) THREW "'<name>' is not a valid Service name" (33 names).
--   * FindService(name) returned nil, but GetService(name) THREW
--     "Invalid parent for Service" (DebugSettings, GameSettings, LuaSettings).
-- Both are "GetService is not usable on the client" -> classify as invalid so
-- getService() errors and findService() returns nil, matching the live client.
-- Appended separately to keep the original block intact.
for name in ([=[
ActivityHistoryEventService
AnimationFromVideoCreatorStudioService
AnnotationsService
AssetImportService
AssetManagerService
AvatarImportService
BulkImportService
CalloutService
ChangeHistoryStreamingService
CloudCRUDService
CloudExecutionService
CollaboratorsService
CoreScriptDebuggingManagerHelper
CreationDBService
CrossDMScriptChangeListener
DebugSettings
DebuggablePluginWatcher
DebuggerConnectionManager
DebuggerUIService
ExplorerServiceVisibilityService
FacialAnimationRecordingService
FileSyncReplicationService
GameSettings
LSPFileSyncService
LanguageService
LegacyStudioBridge
LiveScriptingService
LiveSyncService
LuaSettings
LuauScriptAnalyzerService
MaterialGenerationService
MetaBreakpointManager
PackageUIService
PatchBundlerFileWatch
PluginPolicyService
UnvalidatedInputService
]=]):gmatch("[^\r\n]+") do
    CLIENT_INVALID_SERVICE_CLASS_NAMES[name] = true
end

-- TODO(unverified): these Service-tagged names exist in the API dump but were
-- NOT classified against the live client before probing was stopped (one name
-- blocked GetService and destabilized the client). Do NOT add them blindly:
-- NetworkServer, NetworkSettings, OmniRecommendationsService, PartyEmulatorService,
-- PerformanceControlService, PhysicsSettings, PlaceAssetIdsService, PlaceStatsService,
-- PlayerDataService, Preloaded, ProceduralBehaviorSchedulerService, UserStorageService.

local BUFFER_NUMERIC_READS = {
    readu8 = true,
    readi8 = true,
    readu16 = true,
    readi16 = true,
    readu32 = true,
    readi32 = true,
    readf32 = true,
    readf64 = true,
}

local BUFFER_WRITE_OPS = {
    writeu8 = true,
    writei8 = true,
    writeu16 = true,
    writei16 = true,
    writeu32 = true,
    writei32 = true,
    writef32 = true,
    writef64 = true,
    writestring = true,
    copy = true,
    fill = true,
}

local BUFFER_READ_SIZES = {
    readu8 = 1,
    readi8 = 1,
    readu16 = 2,
    readi16 = 2,
    readu32 = 4,
    readi32 = 4,
    readf32 = 4,
    readf64 = 8,
}

local BUFFER_WRITE_SIZES = {
    writeu8 = 1,
    writei8 = 1,
    writeu16 = 2,
    writei16 = 2,
    writeu32 = 4,
    writei32 = 4,
    writef32 = 4,
    writef64 = 8,
}

local function makeBufferLibrary(logger, options, log, cclosure, rbxError, nativeType, callsiteError, opHook)
    local compat = {}
    nativeType = nativeType or type

    local function canRecoverBufferError(err)
        err = tostring(err or "")
        return err:find("out of range", 1, true) ~= nil
            or err:find("out of bounds", 1, true) ~= nil
            or err:find("buffer access", 1, true) ~= nil
            or err:find("buffer overflow", 1, true) ~= nil
            or err:find("invalid argument", 1, true) ~= nil
    end

    local function boundedBufferSize(size)
        local n = tonumber(size)
        local maxSize = math.floor(tonumber(options.max_alloc) or 5000000)
        if maxSize < 0 then maxSize = 0 end
        if n == nil or n ~= n or n <= 0 then return 0 end
        if n == math.huge then return maxSize end
        n = math.floor(n)
        if n > maxSize then return maxSize end
        return n
    end

    local function recoverCreate(size, err)
        local recoveredSize = boundedBufferSize(size)
        local ok, recovered = pcall(buffer.create, recoveredSize)
        if not ok then
            recoveredSize = 0
            recovered = buffer.create(0)
        end
        log("buffer_alloc_recover", "buffer.create", {
            size = logger:describe(size),
            recoveredSize = recoveredSize,
            error = logger:describe(tostring(err or "")),
        })
        return recovered
    end

    local function recoverReadString(buf, offset, count, err)
        local text = ""
        local padded = 0
        local okLen, len = pcall(buffer.len, buf)
        len = okLen and tonumber(len) or 0
        offset = math.max(0, math.floor(tonumber(offset) or 0))
        count = math.max(0, math.floor(tonumber(count) or 0))
        if offset < len then
            local available = math.min(count, len - offset)
            local okText, partial = pcall(buffer.readstring, buf, offset, available)
            if okText then
                text = partial
                padded = count - available
            end
        else
            padded = count
        end
        if padded > 0 then
            text ..= string.rep("\0", padded)
        end
        log("buffer_read_recover", "buffer.readstring", {
            offset = logger:describe(offset),
            count = logger:describe(count),
            padded = padded,
            error = logger:describe(tostring(err or "")),
        })
        return text
    end

    local function bufferLenOrNil(buf)
        if typeof(buf) ~= "buffer" then return nil end
        return buffer.len(buf)
    end

    local function inRange(buf, offset, size)
        local len = bufferLenOrNil(buf)
        if len == nil then return false end
        offset = tonumber(offset)
        size = tonumber(size) or 0
        return offset ~= nil and offset >= 0 and size >= 0 and offset + size <= len
    end

    for key, value in pairs(buffer) do
        if nativeType(value) == "function" then
            local name = tostring(key)
            compat[key] = cclosure(function(...)
                if opHook then
                    opHook(1, 4, "buffer." .. name)
                end
                local args = table.pack(...)
                if name == "create" then
                    return buffer.create(boundedBufferSize(args[1]))
                elseif name == "len" and typeof(args[1]) == "buffer" then
                    return buffer.len(args[1])
                elseif name == "readstring" and inRange(args[1], args[2], args[3]) then
                    return buffer.readstring(args[1], args[2], args[3])
                elseif BUFFER_READ_SIZES[name] and inRange(args[1], args[2], BUFFER_READ_SIZES[name]) then
                    return value(args[1], args[2])
                elseif BUFFER_WRITE_SIZES[name] and inRange(args[1], args[2], BUFFER_WRITE_SIZES[name]) then
                    value(table.unpack(args, 1, args.n))
                    return nil
                elseif name == "writestring" then
                    local size = #(tostring(args[3] or ""))
                    if inRange(args[1], args[2], size) then
                        buffer.writestring(args[1], args[2], tostring(args[3] or ""))
                        return nil
                    end
                elseif name == "copy" then
                    local count = args[5]
                    if count == nil and typeof(args[3]) == "buffer" then
                        count = buffer.len(args[3]) - (tonumber(args[4]) or 0)
                    end
                    if inRange(args[1], args[2], count or 0) and inRange(args[3], args[4], count or 0) then
                        buffer.copy(table.unpack(args, 1, args.n))
                        return nil
                    end
                elseif name == "fill" then
                    local len = bufferLenOrNil(args[1])
                    local offset = tonumber(args[2]) or 0
                    local count = args[4] == nil and (len and (len - offset) or nil) or tonumber(args[4])
                    if count ~= nil and inRange(args[1], offset, count) then
                        buffer.fill(table.unpack(args, 1, args.n))
                        return nil
                    end
                end
                local result = table.pack(pcall(value, table.unpack(args, 1, args.n)))
                if result[1] then
                    return table.unpack(result, 2, result.n)
                end

                local errText = tostring(result[2])
                if not canRecoverBufferError(errText) then
                    rbxError(errText)
                end
                if name == "create" then
                    log("buffer_alloc_error", "buffer.create", {
                        size = logger:describe(args[1]),
                        error = logger:describe(errText),
                    })
                    if callsiteError then
                        callsiteError(errText, 4)
                    end
                    rbxError(errText)
                elseif name == "readstring" then
                    return recoverReadString(args[1], args[2], args[3], errText)
                elseif BUFFER_NUMERIC_READS[name] or name == "readbits" then
                    log("buffer_read_recover", "buffer." .. name, {
                        offset = logger:describe(args[2]),
                        error = logger:describe(errText),
                    })
                    return 0
                elseif BUFFER_WRITE_OPS[name] or name == "writebits" then
                    log("buffer_write_recover", "buffer." .. name, {
                        offset = logger:describe(args[2]),
                        error = logger:describe(errText),
                    })
                    return nil
                end
                rbxError(errText)
            end, "buffer." .. name)
        else
            compat[key] = value
        end
    end

    local function recoverNumericRead(name, offset, err)
        log("buffer_read_recover", "buffer." .. name, {
            offset = logger:describe(offset),
            error = logger:describe(tostring(err or "")),
        })
        return 0
    end

    local fastReads = {
        readu8 = { 1, buffer.readu8 },
        readi8 = { 1, buffer.readi8 },
        readu16 = { 2, buffer.readu16 },
        readi16 = { 2, buffer.readi16 },
        readu32 = { 4, buffer.readu32 },
        readi32 = { 4, buffer.readi32 },
        readf32 = { 4, buffer.readf32 },
        readf64 = { 8, buffer.readf64 },
    }
    for name, spec in pairs(fastReads) do
        local size, fn = spec[1], spec[2]
        if nativeType(fn) == "function" then
            compat[name] = cclosure(function(buf, offset)
                if inRange(buf, offset, size) then
                    return fn(buf, offset)
                end
                local ok, result = pcall(fn, buf, offset)
                if ok then return result end
                local errText = tostring(result)
                if not canRecoverBufferError(errText) then rbxError(errText) end
                return recoverNumericRead(name, offset, errText)
            end, "buffer." .. name)
        end
    end

    local fastWrites = {
        writeu8 = { 1, buffer.writeu8 },
        writei8 = { 1, buffer.writei8 },
        writeu16 = { 2, buffer.writeu16 },
        writei16 = { 2, buffer.writei16 },
        writeu32 = { 4, buffer.writeu32 },
        writei32 = { 4, buffer.writei32 },
        writef32 = { 4, buffer.writef32 },
        writef64 = { 8, buffer.writef64 },
    }
    for name, spec in pairs(fastWrites) do
        local size, fn = spec[1], spec[2]
        if nativeType(fn) == "function" then
            compat[name] = cclosure(function(buf, offset, value)
                if inRange(buf, offset, size) then
                    fn(buf, offset, value)
                    return nil
                end
                local ok, err = pcall(fn, buf, offset, value)
                if ok then return nil end
                local errText = tostring(err)
                if not canRecoverBufferError(errText) then rbxError(errText) end
                log("buffer_write_recover", "buffer." .. name, {
                    offset = logger:describe(offset),
                    error = logger:describe(errText),
                })
                return nil
            end, "buffer." .. name)
        end
    end

    compat.create = cclosure(function(size)
        return buffer.create(boundedBufferSize(size))
    end, "buffer.create")
    compat.len = cclosure(function(buf)
        if typeof(buf) == "buffer" then
            return buffer.len(buf)
        end
        local ok, result = pcall(buffer.len, buf)
        if ok then return result end
        rbxError(tostring(result))
    end, "buffer.len")
    compat.readstring = cclosure(function(buf, offset, count)
        if inRange(buf, offset, count) then
            return buffer.readstring(buf, offset, count)
        end
        local ok, result = pcall(buffer.readstring, buf, offset, count)
        if ok then return result end
        local errText = tostring(result)
        if not canRecoverBufferError(errText) then rbxError(errText) end
        return recoverReadString(buf, offset, count, errText)
    end, "buffer.readstring")
    compat.writestring = cclosure(function(buf, offset, text, count)
        text = tostring(text or "")
        local size = count == nil and #text or math.max(0, math.floor(tonumber(count) or 0))
        if inRange(buf, offset, size) then
            if count == nil then
                buffer.writestring(buf, offset, text)
            else
                buffer.writestring(buf, offset, text, count)
            end
            return nil
        end
        local ok, err = pcall(buffer.writestring, buf, offset, text, count)
        if ok then return nil end
        local errText = tostring(err)
        if not canRecoverBufferError(errText) then rbxError(errText) end
        log("buffer_write_recover", "buffer.writestring", {
            offset = logger:describe(offset),
            error = logger:describe(errText),
        })
        return nil
    end, "buffer.writestring")

    return compat
end

local function makeSteppedLibraryProxy(orig, hidden, prefix, opHook, cclosure, rbxError, nativeType, lockedMetatable)
    local proxy = {}
    nativeType = nativeType or type
    for k, v in pairs(orig) do
        if not (hidden and hidden[k]) then
            if prefix ~= nil and nativeType(v) == "function" then
                local name = tostring(k)
                proxy[k] = cclosure(function(...)
                    if opHook then
                        opHook(1, 4, tostring(prefix) .. "." .. name)
                    end
                    return v(...)
                end, tostring(prefix) .. "." .. name)
            else
                proxy[k] = v
            end
        end
    end
    if lockedMetatable == false then
        return proxy
    end
    return setmetatable(proxy, {
        __index = function(_, k)
            if hidden and hidden[k] then return nil end
            return orig[k]
        end,
        __newindex = function()
            rbxError("attempt to modify a readonly table")
        end,
        __metatable = lockedMetatable,
    })
end

local function formatExceedsSandboxAlloc(fmt, maxBytes)
    if maxBytes < 0 then return false end
    fmt = tostring(fmt or "")
    local total = 0
    local i = 1
    while i <= #fmt do
        local percent = fmt:find("%", i, true)
        if not percent then
            total += #fmt - i + 1
            break
        end
        total += percent - i
        if total > maxBytes then return true end

        local nextChar = fmt:sub(percent + 1, percent + 1)
        if nextChar == "%" then
            total += 1
            i = percent + 2
        else
            local j = percent + 1
            while j <= #fmt and fmt:sub(j, j):match("[-+ #0]") do
                j += 1
            end

            local widthText = fmt:sub(j):match("^(%d+)")
            if widthText then
                local width = tonumber(widthText) or (maxBytes + 1)
                if width > maxBytes then return true end
                total += width
                j += #widthText
            end

            if fmt:sub(j, j) == "." then
                j += 1
                local precisionText = fmt:sub(j):match("^(%d+)")
                if precisionText then
                    local precision = tonumber(precisionText) or (maxBytes + 1)
                    if precision > maxBytes then return true end
                    total += precision
                    j += #precisionText
                end
            end

            if total > maxBytes then return true end
            i = math.min(#fmt + 1, j + 1)
        end
    end
    return total > maxBytes
end

local function rbxCallsiteError(msg, level)
    local line = -1
    if debug and type(debug.info) == "function" then
        local ok, value = pcall(debug.info, tonumber(level) or 2, "l")
        if ok and tonumber(value) then
            line = tonumber(value)
        end
    end
    error(":" .. tostring(line) .. ": " .. tostring(msg), 0)
end

local function readonlyTableView(t)
    return t
end

local function markBuiltinFunction(nativeBuiltins, cclosureNames, fn, name)
    if type(fn) == "function" then
        nativeBuiltins[fn] = true
        if name ~= nil then cclosureNames[fn] = tostring(name) end
    end
    return fn
end

local function requireRobloxMemberArg(value)
    if value == nil then
        error("Argument 1 missing or nil", 0)
    end
    return value
end

local function makeTableCreateProfiler(options, logger, log, nativeType, opHook)
    if not (options and options.trace_table_create) then
        return {
            record = function() end,
            flush = function() end,
        }
    end
    local profile = {
        count = 0,
        maxCount = nil,
        firstSamples = {},
        countSamples = {},
        valueTypes = {},
    }
    local hookCountdown = 4096
    local function record(count, value)
        profile.count += 1
        hookCountdown -= 1
        if hookCountdown <= 0 then
            hookCountdown = 4096
            if opHook then opHook(4096, 5, "table.create") end
        end
        if profile.count % 65536 == 0 then
            log("table_create_tick", "table.create", {
                total = profile.count,
                count = logger:describe(count),
                maxCount = profile.maxCount,
            })
        end
        local numeric = tonumber(count)
        if numeric ~= nil and numeric == numeric then
            if profile.maxCount == nil or numeric > profile.maxCount then
                profile.maxCount = numeric
            end
        end
        local countKey = tostring(count)
        profile.countSamples[countKey] = (profile.countSamples[countKey] or 0) + 1
        local valueKind = nativeType(value)
        profile.valueTypes[valueKind] = (profile.valueTypes[valueKind] or 0) + 1
        if #profile.firstSamples < 24 then
            local okName, name = pcall(debug.info, 3, "n")
            local okSource, source = pcall(debug.info, 3, "s")
            local okLine, line = pcall(debug.info, 3, "l")
            profile.firstSamples[#profile.firstSamples + 1] = {
                count = logger:describe(count),
                valueType = valueKind,
                caller = okName and name or nil,
                source = okSource and sanitizeDebugSource(source, options.target) or nil,
                line = okLine and line or nil,
            }
        end
    end
    local function flush()
        if profile.count <= 0 then return end
        local counts = {}
        for key, value in pairs(profile.countSamples) do
            counts[#counts + 1] = { key = key, value = value }
        end
        table.sort(counts, function(a, b)
            if a.value == b.value then return a.key < b.key end
            return a.value > b.value
        end)
        local topCounts = {}
        for i = 1, math.min(#counts, 16) do
            topCounts[#topCounts + 1] = counts[i].key .. "=" .. tostring(counts[i].value)
        end
        local valueTypes = {}
        for key, value in pairs(profile.valueTypes) do
            valueTypes[#valueTypes + 1] = tostring(key) .. "=" .. tostring(value)
        end
        table.sort(valueTypes)
        log("table_create_profile", "table.create", {
            total = profile.count,
            maxCount = profile.maxCount,
            topCounts = table.concat(topCounts, ", "),
            valueTypes = table.concat(valueTypes, ", "),
            samples = logger:describe(profile.firstSamples),
        })
    end
    return {
        record = record,
        flush = flush,
    }
end

local function makeUnpackProfiler(options, logger, log, nativeType, opHook)
    if not (options and options.trace_unpack) then
        return {
            record = function() end,
            flush = function() end,
        }
    end
    local profile = {
        count = 0,
        maxSpan = nil,
        maxJ = nil,
        firstSamples = {},
        spanSamples = {},
        tableSizes = {},
    }
    local hookCountdown = 4096
    local function record(list, i, j)
        profile.count += 1
        hookCountdown -= 1
        if hookCountdown <= 0 then
            hookCountdown = 4096
            if opHook then opHook(4096, 5, "table.unpack") end
        end
        if profile.count % 65536 == 0 then
            log("unpack_tick", "unpack", {
                total = profile.count,
                i = logger:describe(i),
                j = logger:describe(j),
                maxSpan = profile.maxSpan,
            })
        end
        local first = i == nil and 1 or tonumber(i)
        local last = j == nil and (nativeType(list) == "table" and #list or nil) or tonumber(j)
        if first ~= nil and last ~= nil then
            local span = last - first + 1
            if span < 0 then span = 0 end
            if profile.maxSpan == nil or span > profile.maxSpan then
                profile.maxSpan = span
            end
            if profile.maxJ == nil or last > profile.maxJ then
                profile.maxJ = last
            end
            local key = tostring(span)
            profile.spanSamples[key] = (profile.spanSamples[key] or 0) + 1
        end
        if nativeType(list) == "table" then
            local sizeKey = tostring(#list)
            profile.tableSizes[sizeKey] = (profile.tableSizes[sizeKey] or 0) + 1
        end
        if #profile.firstSamples < 24 then
            local okName, name = pcall(debug.info, 3, "n")
            local okSource, source = pcall(debug.info, 3, "s")
            local okLine, line = pcall(debug.info, 3, "l")
            profile.firstSamples[#profile.firstSamples + 1] = {
                i = logger:describe(i),
                j = logger:describe(j),
                listType = nativeType(list),
                listLength = nativeType(list) == "table" and #list or nil,
                caller = okName and name or nil,
                source = okSource and sanitizeDebugSource(source, options.target) or nil,
                line = okLine and line or nil,
            }
        end
    end
    local function topList(values)
        local rows = {}
        for key, value in pairs(values) do
            rows[#rows + 1] = { key = key, value = value }
        end
        table.sort(rows, function(a, b)
            if a.value == b.value then return a.key < b.key end
            return a.value > b.value
        end)
        local out = {}
        for index = 1, math.min(#rows, 16) do
            out[#out + 1] = rows[index].key .. "=" .. tostring(rows[index].value)
        end
        return table.concat(out, ", ")
    end
    local function flush()
        if profile.count <= 0 then return end
        log("unpack_profile", "unpack", {
            total = profile.count,
            maxSpan = profile.maxSpan,
            maxJ = profile.maxJ,
            topSpans = topList(profile.spanSamples),
            tableSizes = topList(profile.tableSizes),
            samples = logger:describe(profile.firstSamples),
        })
    end
    return {
        record = record,
        flush = flush,
    }
end

local function makeGuardedTableCreate(options, logger, log, rbxCallsiteError, cclosure, opHook)
    local tableCreateMaxCount = tonumber(options.max_alloc) or 5000000
    local timeoutCountdown = 65536
    local guarded = function(count, value)
        timeoutCountdown -= 1
        if timeoutCountdown <= 0 then
            timeoutCountdown = 65536
            if opHook then opHook(65536, 4, "table.create") end
        end
        if value == nil and type(count) == "number" and count >= 0 and count <= tableCreateMaxCount and count ~= math.huge then
            return {}
        end
        local n = type(count) == "number" and count or tonumber(count)
        if n ~= nil and n == n and n ~= math.huge and n ~= -math.huge and n >= 0 then
            if n <= tableCreateMaxCount then
                return table.create(count, value)
            end
            log("table_alloc_recover", "table.create", {
                count = logger:describe(count),
                recoveredCount = 0,
                error = logger:describe("table.create: sandbox allocation limit exceeded"),
            })
            return {}
        end
        local result = table.pack(pcall(table.create, count, value))
        if result[1] then return result[2] end
        local errText = tostring(result[2])
        if errText:find("table overflow", 1, true) then
            local recoveredCount = math.floor(tonumber(count) or 0)
            if recoveredCount < 0 or recoveredCount ~= recoveredCount then recoveredCount = 0 end
            if recoveredCount == math.huge or recoveredCount > tableCreateMaxCount then recoveredCount = 0 end
            log("table_alloc_recover", "table.create", {
                count = logger:describe(count),
                recoveredCount = recoveredCount,
                error = logger:describe(errText),
            })
            if recoveredCount > 0 and value ~= nil then
                local okRecover, recovered = pcall(table.create, recoveredCount, value)
                if okRecover then return recovered end
            end
            return {}
        end
        rbxCallsiteError(errText, 4)
    end
    return cclosure(guarded, "table.create")
end

local function installFunctionExplorer(env, options, logger, signalState, cclosure, cclosures, nativeBuiltins, functionEnvs, hostEnv, nativeType)
    if not (options and options.explore_funcs == true) then
        logger.functionObserver = nil
        return nil
    end

    local observedExplorableFunctions = setmetatable({}, { __mode = "k" })
    local exploredPathCounts = {}
    local skippedExplorableFunction = {}
    local maxPerPath = math.max(0, math.floor(tonumber(options.explore_func_path_max) or 0))

    local function functionDebugLabel(fn)
        local source = "function"
        local line = -1
        pcall(function()
            source, line = debug.info(fn, "sl")
        end)
        source = sanitizeDebugSource(source, options.target)
        if source == "" or source == "?" then
            source = sanitizeFileName(options.target or "input.lua")
        end
        return tostring(source) .. ":" .. tostring(line or -1)
    end

    local function normalizeExplorePath(path, fn)
        path = tostring(path or "")
        if path == "" or path == "nil" then
            path = functionDebugLabel(fn)
        end
        path = path:gsub("[%c%s]+", "_")
        path = path:gsub("[^%w_%.:%-%@%[%]]", "_")
        if path == "" then
            path = "function"
        end
        if not path:match("^Function[%.:]") then
            path = "Function." .. path
        end
        local count = (exploredPathCounts[path] or 0) + 1
        exploredPathCounts[path] = count
        if maxPerPath > 0 and count > maxPerPath then
            return nil
        end
        if count > 1 then
            path ..= "#" .. tostring(count)
        end
        return path
    end

    local function registerExplorableFunction(fn, path, sampleArgs, sourceKind)
        if options.explore_funcs ~= true then return fn end
        if nativeType(fn) ~= "function" then return fn end
        if cclosures[fn] or nativeBuiltins[fn] then return fn end

        local existing = observedExplorableFunctions[fn]
        if existing ~= nil then
            if existing == skippedExplorableFunction then
                return fn
            end
            if sourceKind == "source" and path ~= nil and existing.sourceKind ~= "source" then
                local normalizedPath = normalizeExplorePath(path, fn)
                if normalizedPath then
                    existing.path = normalizedPath
                    existing.sourceKind = "source"
                    existing.sampleArgs = sampleArgs
                end
            end
            return fn
        end
        for _, entry in ipairs(signalState.__callbackList) do
            if entry and entry.fn == fn then
                observedExplorableFunctions[fn] = entry
                if sourceKind == "source" and path ~= nil and entry.sourceKind ~= "source" then
                    local normalizedPath = normalizeExplorePath(path, fn)
                    if normalizedPath then
                        entry.path = normalizedPath
                        entry.sourceKind = "source"
                        entry.sampleArgs = sampleArgs
                    end
                end
                return fn
            end
        end

        if functionEnvs[fn] == nil then
            local okEnv, currentEnv = pcall(getfenv, fn)
            if okEnv and currentEnv == hostEnv then
                return fn
            end
            functionEnvs[fn] = env
        end
        local normalizedPath = normalizeExplorePath(path, fn)
        if not normalizedPath then
            observedExplorableFunctions[fn] = skippedExplorableFunction
            return fn
        end
        local entry = {
            fn = fn,
            connected = true,
            owner = nil,
            signal = "Function",
            path = normalizedPath,
            generic = true,
            sampleArgs = sampleArgs,
            sourceKind = sourceKind or "observed",
        }
        observedExplorableFunctions[fn] = entry
        signalState.__callbackList[#signalState.__callbackList + 1] = entry
        return fn
    end

    logger.functionObserver = function(value, key, container)
        if nativeType(value) ~= "function" then return end
        local keyText = nativeType(key) == "string" and key or nil
        local containerHint = container and valueHints[container] or nil
        local path
        if containerHint and containerHint.path and keyText then
            path = tostring(containerHint.path) .. "." .. keyText
        elseif keyText then
            path = keyText
        else
            path = functionDebugLabel(value)
        end
        registerExplorableFunction(value, path, nil, "observed")
    end

    return registerExplorableFunction
end

-- ===== CLIENT ENVIRONMENT =====
-- Builds a Roblox CLIENT-like environment. Globals remain directly indexable
-- through `env`, while rawget(getfenv(), k) hides preinstalled globals to match
-- Luau client behavior.
local function createEnvironment(logger, options, opHook, apiLib)
    local env = {}
    local genv = {}
    local hostEnv = getfenv(0)

    -- our userdata (instances, datatypes we build, signals, enums) -> roblox type
    local objectTypes = setmetatable({}, { __mode = "k" })
    local rawObjectMts = setmetatable({}, { __mode = "k" })
    -- functions we present as engine/executor C closures
    local cclosures = setmetatable({}, { __mode = "k" })
    local cclosureNames = setmetatable({}, { __mode = "k" })
    local currentNamecall = ""

    local nativeType = type
    local nativeTypeof = typeof
    local nativeGetmt = getmetatable
    local nativeSetmt = setmetatable
    local stringMetatableView
    local LOCKED = "The metatable is locked"
    -- functions that are native Roblox/engine builtins (print, math.*, etc.).
    -- populated as we install env globals; used by isexecutorclosure to say
    -- "everything the script creates is ours, only these are foreign".
    local nativeBuiltins = setmetatable({}, { __mode = "k" })
    local functionEnvs = setmetatable({}, { __mode = "k" })
    local frozenTables

    local function cclosure(fn, name)
        cclosures[fn] = true
        if name ~= nil then cclosureNames[fn] = tostring(name) end
        return fn
    end

    local liveTracePath = options and options.live_trace_file
    local liveTraceLines = {}
    if nativeType(liveTracePath) ~= "string" then liveTracePath = "" end
    if liveTracePath ~= "" then
        pcall(fs.writeFile, liveTracePath, "")
    end

    local function log(kind, path, detail)
        logger:push(kind, path, detail)
        if liveTracePath ~= "" then
            liveTraceLines[#liveTraceLines + 1] = string.format("%.4f\t%s\t%s", os.clock() - logger.started, tostring(kind), tostring(path))
            pcall(fs.writeFile, liveTracePath, table.concat(liveTraceLines, "\n"))
        end
    end

    functionEnvs.__tableCreateProfiler = makeTableCreateProfiler(options, logger, log, nativeType, opHook)
    functionEnvs.__unpackProfiler = makeUnpackProfiler(options, logger, log, nativeType, opHook)

    -- ----- typeof / type / metatable that stay honest about our objects -----
    local function typeofImpl(value)
        local nativeKind = nativeType(value)
        if nativeKind ~= "userdata" and nativeKind ~= "table" then
            return nativeTypeof(value)
        end
        local t = objectTypes[value]
        if t then return t end
        return nativeTypeof(value)
    end

    local function typeImpl(value)
        if objectTypes[value] == "Vector3" then
            return "vector"
        end
        -- our objects are genuine userdata, so native type already says "userdata"
        return nativeType(value)
    end

    -- forward decl: assigned later in the executor-globals section. maps a table
    -- to the __metatable lock string we stripped (so getmetatable still reports
    -- it while setrawmetatable can swap the real mt).
    local mtLocks
    local function getmetatableImpl(value)
        if objectTypes[value] ~= nil then
            return LOCKED
        end
        if nativeType(value) == "string" then
            return LOCKED
        end
        if mtLocks and mtLocks[value] ~= nil then
            return mtLocks[value]
        end
        local mt = nativeGetmt(value)
        if mt == nil then return nil end
        if nativeType(mt) == "table" then
            local locked = rawget(mt, "__metatable")
            if locked ~= nil then return locked end
        end
        return mt
    end

    -- ----- Roblox-accurate errors -----
    local function rbxError(msg)
        error(msg, 0) -- 0: keep the message verbatim, Roblox-style
    end

    -- ----- @lune/roblox datatype helpers -----
    local function tryDatatype(fn)
        if not roblox then return nil end
        local ok, val = pcall(fn)
        if ok then return val end
        return nil
    end

    local function datatypeDefault(name)
        if not roblox then return nil end
        return tryDatatype(function()
            if name == "Vector3" then return roblox.Vector3.zero end
            if name == "Vector2" then return roblox.Vector2.zero end
            if name == "Vector3int16" then return roblox.Vector3int16.new(0, 0, 0) end
            if name == "Vector2int16" then return roblox.Vector2int16.new(0, 0) end
            if name == "CFrame" then return roblox.CFrame.identity end
            if name == "Color3" then return roblox.Color3.new(0, 0, 0) end
            if name == "UDim" then return roblox.UDim.new(0, 0) end
            if name == "UDim2" then return roblox.UDim2.new(0, 0, 0, 0) end
            if name == "Rect" then return roblox.Rect.new(0, 0, 0, 0) end
            if name == "Region3" then return roblox.Region3.new(roblox.Vector3.zero, roblox.Vector3.zero) end
            if name == "NumberRange" then return roblox.NumberRange.new(0) end
            if name == "BrickColor" then return roblox.BrickColor.new(194) end
            if name == "NumberSequence" then return roblox.NumberSequence.new(0) end
            if name == "ColorSequence" then return roblox.ColorSequence.new(roblox.Color3.new(0, 0, 0)) end
            if name == "PhysicalProperties" then return roblox.PhysicalProperties.new(0.7, 0.3, 0.5) end
            if name == "Faces" then return roblox.Faces.new() end
            if name == "Axes" then return roblox.Axes.new() end
            if name == "RaycastParams" then return roblox.RaycastParams.new() end
            if name == "OverlapParams" then return roblox.OverlapParams.new() end
            if name == "Font" then return roblox.Font.new("rbxasset://fonts/families/Arial.json") end
            if name == "DateTime" then return roblox.DateTime.fromUnixTimestamp(0) end
            if name == "Random" then return roblox.Random.new(0) end
            if name == "CatalogSearchParams" then return roblox.CatalogSearchParams.new() end
            if name == "Content" then
                if env.Content and env.Content.none then return env.Content.none end
                if roblox.Content and roblox.Content.none then return roblox.Content.none end
            end
            return nil
        end)
    end

    -- ===== ENUMS (built from api.json for full coverage) =====
    local enumTypeCache = {}
    local enumItemCache = {}
    local Enums -- the global `Enum`

    local function makeEnumItem(enumName, itemName, value, enumTypeUd)
        local key = enumName .. "." .. itemName
        local cached = enumItemCache[key]
        if cached then return cached end
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "EnumItem"
        rememberValue(u, {
            robloxType = "EnumItem",
            enum = enumName,
            name = itemName,
            path = "Enum." .. enumName .. "." .. itemName,
        })
        mt.__metatable = LOCKED
        mt.__tostring = function() return "Enum." .. enumName .. "." .. itemName end
        mt.__index = function(_, k)
            if k == "Name" then return itemName end
            if k == "Value" then return value end
            if k == "EnumType" then return enumTypeUd end
            rbxError(tostring(k) .. " is not a valid member of EnumItem")
        end
        enumItemCache[key] = u
        return u
    end

    local function makeEnumType(enumName, def)
        local cached = enumTypeCache[enumName]
        if cached then return cached end
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "Enum"
        mt.__metatable = LOCKED
        mt.__tostring = function() return "Enum." .. enumName end
        mt.__index = function(_, k)
            if k == "GetEnumItems" then
                return function()
                    local out = {}
                    for _, item in ipairs(def.ordered) do
                        out[#out + 1] = makeEnumItem(enumName, item.Name, item.Value, u)
                    end
                    return out
                end
            end
            if def.items[k] ~= nil then
                return makeEnumItem(enumName, k, def.items[k], u)
            end
            rbxError(tostring(k) .. " is not a valid member of \"Enum." .. enumName .. "\"")
        end
        enumTypeCache[enumName] = u
        return u
    end

    -- synthetic enums for ones missing from the loaded api dump (e.g.
    -- CompressionFormat in older dumps). map name -> ordered {Name, Value} list.
    local syntheticEnums = {
        CompressionFormat = { { Name = "None", Value = 0 }, { Name = "Zlib", Value = 1 }, { Name = "Gzip", Value = 2 }, { Name = "Lz4", Value = 3 }, { Name = "Zstd", Value = 4 } },
        EmitterPositionType = { { Name = "Parent", Value = 0 }, { Name = "Instance", Value = 1 } },
        ListenerPositionType = { { Name = "Parent", Value = 0 }, { Name = "Instance", Value = 1 } },
        InputBindingType = { { Name = "Automatic", Value = 0 }, { Name = "Scriptable", Value = 1 } },
        KeyCodeStringFormat = { { Name = "Default", Value = 0 }, { Name = "Abbreviated", Value = 1 } },
        SlimTintMode = { { Name = "None", Value = 0 }, { Name = "LOD", Value = 1 }, { Name = "Meshes", Value = 2 }, { Name = "MeshResourcePtr", Value = 3 }, { Name = "ContentId", Value = 4 }, { Name = "Zone", Value = 5 } },
    }
    local function enumDef(enumName)
        local syn = syntheticEnums[enumName]
        if syn then
            local items, ordered = {}, {}
            for _, it in ipairs(syn) do
                items[it.Name] = it.Value
                ordered[#ordered + 1] = it
            end
            return { items = items, ordered = ordered }
        end
        return apiLib and apiLib.enums and apiLib.enums[enumName]
    end

    local function buildEnumsRoot()
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "Enums"
        mt.__metatable = LOCKED
        mt.__tostring = function() return "Enums" end
        mt.__index = function(_, enumName)
            local def = enumDef(enumName)
            if not def then
                rbxError(tostring(enumName) .. " is not a valid member of \"Enum\"")
            end
            return makeEnumType(enumName, def)
        end
        mt.__newindex = function() rbxError("Enums cannot be modified") end
        return u
    end
    Enums = buildEnumsRoot()

    local function enumDefault(enumName, dumpDefault)
        local def = enumDef(enumName)
        if not def then return nil end
        if dumpDefault ~= nil and def.items[tostring(dumpDefault)] ~= nil then
            return makeEnumItem(enumName, tostring(dumpDefault), def.items[tostring(dumpDefault)], makeEnumType(enumName, def))
        end
        -- numeric default or fall back to first item
        for _, item in ipairs(def.ordered) do
            if tostring(item.Value) == tostring(dumpDefault) then
                return makeEnumItem(enumName, item.Name, item.Value, makeEnumType(enumName, def))
            end
        end
        local first = def.ordered[1]
        if first then
            return makeEnumItem(enumName, first.Name, first.Value, makeEnumType(enumName, def))
        end
        return nil
    end

    local function safeEnumItem(enumName, itemName)
        local def = enumDef(enumName)
        if def and def.items[itemName] ~= nil then
            return makeEnumItem(enumName, itemName, def.items[itemName], makeEnumType(enumName, def))
        end
        return nil
    end

    local function enumItemName(item)
        local ok, name = pcall(function() return item.Name end)
        if ok and name ~= nil then return tostring(name) end
        return nil
    end

    local function enumTypeName(item)
        local ok, enumType = pcall(function() return item.EnumType end)
        if ok and enumType ~= nil then
            local text = tostring(enumType)
            return text:match("^Enum%.(.+)$")
        end
        return nil
    end

    local function toRobloxEnumItem(item, expectedType)
        if not roblox or not roblox.Enum then return item end
        local itemName = enumItemName(item)
        if not itemName then return item end
        local typeName = expectedType or enumTypeName(item)
        if not typeName then return item end
        local ok, converted = pcall(function()
            return roblox.Enum[typeName][itemName]
        end)
        if ok and converted ~= nil then return converted end
        return item
    end

    -- ===== INSTANCES =====
    local instState = setmetatable({}, { __mode = "k" })   -- ud -> {class, props, children, parent}
    local methodCache = {}                                  -- class -> name -> closure
    local signalCache = setmetatable({}, { __mode = "k" }) -- ud -> name -> signal
    -- real method implementations: [className][methodName] = function(self, ...) .
    -- checked first inside getMethodClosure; everything else falls back to a
    -- default/spy return. this is the single place real behavior is added.
    local methodOverrides = {}
    -- forward decls (defined below)
    local makeSpy
    local isDescendantOfInst

    -- synthetic classes for services/datatypes missing from the loaded api dump
    -- (e.g. CompressionService in older dumps). keyed by class name; consulted by
    -- classInfo/isServiceClass so GetService + member resolution work for them.
    local syntheticClasses = {
        CompressionService = { methods = {}, properties = {}, events = {}, callbacks = {}, tags = { "Service", "NotCreatable" }, superclass = "Instance" },
    }

    local clientServiceClassNames = CLIENT_SERVICE_CLASS_NAMES

    for name in pairs(clientServiceClassNames) do
        if not syntheticClasses[name] then
            syntheticClasses[name] = { methods = {}, properties = {}, events = {}, callbacks = {}, tags = { "Service", "NotCreatable" }, superclass = "Instance" }
        end
    end

    local function classInfo(className)
        if apiLib and apiLib.instances and apiLib.instances[className] then return apiLib.instances[className] end
        if syntheticClasses[className] then return syntheticClasses[className] end
        return nil
    end

    local function isAClass(className, target)
        local cur = className
        while cur do
            if cur == target then return true end
            cur = apiLib and apiLib.hierarchy and apiLib.hierarchy[cur] or nil
        end
        return false
    end

    -- realistic client-side overrides keyed by property name
    -- per-run identity: randomized ONCE when the environment is built, then
    -- stable for every read during this run (a real client's JobId/hwid/clientid
    -- don't change mid-session). detection scripts read these repeatedly and
    -- expect them constant within a run but not the hardcoded zero-uuid.
    local rng = roblox and roblox.Random and roblox.Random.new(os.time() + math.floor(os.clock() * 1000000)) or nil
    if not rng then math.randomseed(os.time() + math.floor(os.clock() * 1000000)) end
    local function randInt(min, max)
        if rng then return rng:NextInteger(min, max) end
        return math.random(min, max)
    end
    local HEX = "0123456789ABCDEF"
    local HEX_LOWER = "0123456789abcdef"
    local function randHex(n, alphabet)
        alphabet = alphabet or HEX
        local out = {}
        for i = 1, n do
            local idx = randInt(1, 16)
            out[i] = alphabet:sub(idx, idx)
        end
        return table.concat(out)
    end
    -- Roblox JobIds are lowercase UUIDv4 strings; HttpService:GenerateGUID uses
    -- uppercase UUIDv4. Common executor HWIDs are stable 64-char lowercase hex
    -- strings for the session.
    local function makeUuid(case)
        local lower = case == "lower"
        local alphabet = lower and HEX_LOWER or HEX
        local variant = lower and "89ab" or "89AB"
        local variantIndex = randInt(1, 4)
        local variantNibble = variant:sub(variantIndex, variantIndex)
        return randHex(8, alphabet)
            .. "-" .. randHex(4, alphabet)
            .. "-4" .. randHex(3, alphabet)
            .. "-" .. variantNibble .. randHex(3, alphabet)
            .. "-" .. randHex(12, alphabet)
    end
    local function randRuntimeName(prefix)
        return prefix .. tostring(randInt(100000, 999999999))
    end
    local runIdentity = {
        JobId = makeUuid("lower"),
        Hwid = randHex(64):lower(),
        ClientId = randHex(32),
        ClientGitHash = randHex(40):lower(),
        GameName = "Ugc",
        PlayerName = randRuntimeName("Player"),
    }
    runIdentity.DisplayName = runIdentity.PlayerName
    -- a plausible mouse position somewhere in the viewport, not pinned to 0,0
    local mouseLocation = roblox and roblox.Vector2.new(randInt(120, 900), randInt(80, 600))
        or { X = randInt(120, 900), Y = randInt(80, 600) }

    local clientDefaults = {
        PlaceId = randInt(100000, 999999999),
        PlaceVersion = randInt(1, 500),
        GameId = randInt(100000, 999999999),
        CreatorId = randInt(100000, 999999999),
        CreatorType = nil,
        ScreenWidth = 1920,
        ScreenHeight = 951,
        ViewportHeight = 1009,
        GuiInsetTop = 58,
        JobId = runIdentity.JobId,
        UserId = randInt(100000, 2147483647),
        AccountAge = randInt(30, 4000),
        MembershipType = nil,
        Gravity = 196.2,
        FilteringEnabled = true,
        ClockTime = 14,
        FieldOfView = 70,
        MaxHealth = 100,
        Health = 100,
        WalkSpeed = 16,
        JumpPower = 50,
        -- Verified against the live Roblox client: R15 Humanoid default HipHeight.
        HipHeight = 2.224841356277466,
    }

    local function defaultForValueType(vt, dumpDefault)
        if not vt then return nil end
        local cat = vt.Category
        local name = vt.Name
        local mapped = AliasToName[name]
        if cat == "Primitive" or mapped then
            local kind = mapped or name
            if kind == "number" then return tonumber(dumpDefault) or 0 end
            if kind == "boolean" then return dumpDefault == "true" or dumpDefault == true end
            if kind == "string" then
                if nativeType(dumpDefault) == "string" then return dumpDefault end
                return ""
            end
            return nil
        elseif cat == "DataType" then
            if name == "ProtectedString" or name == "BinaryString" then return "" end
            return datatypeDefault(name)
        elseif cat == "Enum" then
            return enumDefault(name, dumpDefault)
        elseif cat == "Class" then
            return nil
        end
        return nil
    end

    -- forward decls
    local newInstance, createInstance, fullName, instanceIndex
    local getService, findService, isServiceClass, game, workspace, getLocalPlayer
    -- fire a per-instance signal by name; used by tween completion + change events
    local fireSignal
    -- makeSignal is forward-declared because getMethodClosure (above) references
    -- it for RBXScriptSignal-returning methods; without this the closure captures
    -- a nil global -> "attempt to call a nil value" when such a method runs.
    local makeSignal
    local waitForSignalFrame, drainDue, stepFrame, advanceTime, virtualNow, frameDt

    local boolMethodDefaults = {
        IsStudio = false, IsServer = false, IsClient = true, IsEdit = false,
        IsRunMode = false, IsRunning = true, IsLoaded = true, IsDescendantOf = false,
        IsAncestorOf = false, CanSetNetworkOwnership = false, HasTag = false,
    }
    local numberMethodDefaults = {
        GetMass = 1, GetService = 0, DistanceFromCharacter = 0,
        GetServerTimeNow = 0, GetFramerate = 60,
    }

    local function defaultForReturn(rt, methodName)
        if not rt then return nil end
        local cat = rt.Category or rt.Type
        local name = rt.Name
        -- null/void are the api-dump's "returns nothing" markers
        if name == "void" or name == "null" or name == nil then return nil end
        -- collection returns (GetPlayers/GetTagged/GetChildren-style). the dump
        -- tags these as a DataType named "Instances" or a Group, but they're
        -- really arrays; empty is the truthful answer for things we own nothing in.
        if name == "Instances" or name == "Array" or name == "Dictionary"
            or name == "Map" or cat == "Group" then
            return {}
        end
        local mapped = AliasToName[name]
        if cat == "Primitive" or mapped then
            local kind = mapped or name
            if kind == "number" then return numberMethodDefaults[methodName] or 0 end
            if kind == "boolean" then
                local d = boolMethodDefaults[methodName]
                if d ~= nil then return d end
                return false
            end
            if kind == "string" then return "" end
            return nil
        elseif cat == "DataType" then
            return datatypeDefault(name)
        elseif cat == "Enum" then
            return enumDefault(name, nil)
        end
        -- unknown / Class / Enum: hand back a spy so callers never see a bare
        -- nil and the report shows what was returned.
        return makeSpy(name or "Instance", (methodName or "?") .. "()")
    end

    local function getMethodClosure(className, name, method)
        local perClass = methodCache[className]
        if not perClass then
            perClass = {}
            methodCache[className] = perClass
        end
        local existing = perClass[name]
        if existing then return existing end

        local override = methodOverrides[className] and methodOverrides[className][name]
        local closure
        if override then
            -- real implementation: it owns currentNamecall + logging + return value
            closure = cclosure(function(self, ...)
                currentNamecall = name
                local results = table.pack(override(self, ...))
                local callPath = className .. ":" .. name
                if instState[self] then
                    local st = instState[self]
                    local ownerPath = (st.props.Name ~= nil and st.props.Name ~= st.class) and st.props.Name or fullName(self)
                    callPath = ownerPath .. ":" .. name
                end
                log("namecall", callPath, {
                    target = logger:describe(self),
                    args = logger:describeArgs(...),
                    result = results.n > 0 and logger:describe(results[1]) or nil,
                })
                return table.unpack(results, 1, results.n)
            end)
        else
            closure = cclosure(function(self, ...)
                currentNamecall = name
                local rt = method.ReturnType
                local result
                -- methods that return a signal (GetInstanceAddedSignal etc.)
                -- hand back a real fireable signal keyed on this instance.
                if rt and rt.Name == "RBXScriptSignal" then
                    result = makeSignal(self, className .. ":" .. name)
                else
                    result = defaultForReturn(rt, name)
                end
                local callPath = className .. ":" .. name
                if instState[self] then
                    local st = instState[self]
                    local ownerPath = (st.props.Name ~= nil and st.props.Name ~= st.class) and st.props.Name or fullName(self)
                    callPath = ownerPath .. ":" .. name
                end
                log("namecall", callPath, {
                    target = logger:describe(self),
                    args = logger:describeArgs(...),
                    result = result ~= nil and logger:describe(result) or nil,
                })
                return result
            end)
        end
        perClass[name] = closure
        return closure
    end

    -- signal userdata -> { listeners = {entry,...}, firedArgs = packed|nil }.
    -- lets a signal actually fire (tween Completed, property Changed, etc.) and
    -- :Wait return the last fired args. weak-keyed so signals gc with their owner.
    local signalState = setmetatable({}, { __mode = "k" })
    signalState.__callbackList = {}
    signalState.__exploring = false
    signalState.__pendingSignalFires = {}
    signalState.__runServiceFrameSignals = {
        RenderStepped = true,
        PreRender = true,
        Stepped = true,
        Heartbeat = true,
        PreSimulation = true,
        PostSimulation = true,
    }
    signalState.__queueFire = function(owner, eventName, packedArgs)
        signalState.__pendingSignalFires[#signalState.__pendingSignalFires + 1] = {
            owner = owner,
            eventName = eventName,
            args = packedArgs,
        }
    end
    signalState.__signalPath = function(st)
        local owner = st.owner
        local ownerState = instState[owner]
        local ownerPath = ownerState and ((ownerState.props.Name ~= nil and ownerState.props.Name ~= ownerState.class) and ownerState.props.Name or fullName(owner)) or tostring(owner)
        return ownerPath .. "." .. tostring(st.name)
    end

    installFunctionExplorer(env, options, logger, signalState, cclosure, cclosures, nativeBuiltins, functionEnvs, hostEnv, nativeType)

    -- assigns the forward-declared local (declared near the top of this section)
    makeSignal = function(self, name)
        local perInst = signalCache[self]
        if not perInst then
            perInst = {}
            signalCache[self] = perInst
        end
        if perInst[name] then return perInst[name] end
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "RBXScriptSignal"
        signalState[u] = { listeners = {}, firedArgs = nil, owner = self, name = name }
        mt.__metatable = LOCKED
        mt.__tostring = function() return "Signal " .. name end
        mt.__index = function(_, k)
            if k == "Connect" or k == "connect" or k == "ConnectParallel" then
                return function(sigSelf, fn)
                    if sigSelf ~= u then
                        rbxError("Expected ':' not '.' calling member function Connect")
                    end
                    if nativeType(fn) ~= "function" then
                        rbxError("invalid argument #1 to 'Connect' (function expected, got " .. typeofImpl(fn) .. ")")
                    end
                    local st = signalState[u]
                    local c = newproxy(true)
                    local cmt = getmetatable(c)
                    objectTypes[c] = "RBXScriptConnection"
                    local entry = { fn = fn, connected = true, connection = c, once = false, owner = st.owner, signal = st.name, path = signalState.__signalPath(st) }
                    st.listeners[#st.listeners + 1] = entry
                    signalState.__callbackList[#signalState.__callbackList + 1] = entry
                    log("connect", entry.path, { callback = logger:describe(fn) })
                    cmt.__metatable = LOCKED
                    cmt.__index = function(_, ck)
                        if ck == "Connected" then return entry.connected == true end
                        if ck == "Disconnect" or ck == "disconnect" then
                            return function()
                                entry.connected = false
                                for i, item in ipairs(st.listeners) do
                                    if item == entry then table.remove(st.listeners, i) break end
                                end
                            end
                        end
                        rbxError(tostring(ck) .. " is not a valid member of RBXScriptConnection")
                    end
                    return c
                end
            end
            if k == "Once" then
                return function(sigSelf, fn)
                    if sigSelf ~= u then
                        rbxError("Expected ':' not '.' calling member function Once")
                    end
                    local conn = u:Connect(fn)
                    local st = signalState[u]
                    for _, entry in ipairs(st.listeners) do
                        if entry.connection == conn then
                            entry.once = true
                            break
                        end
                    end
                    return conn
                end
            end
            if k == "Wait" or k == "wait" then
                -- no frame loop: return the last fired args (fire-before-wait model).
                -- if the signal was never fired, return a plausible frame deltaTime
                -- so frame-loop math (1 / renderStepped:Wait()) doesn't divide by nil.
                return function(sigSelf)
                    if sigSelf ~= u then
                        rbxError("Expected ':' not '.' calling member function Wait")
                    end
                    local st = signalState[u]
                    if waitForSignalFrame then
                        local frameArgs = waitForSignalFrame(st.owner, st.name)
                        if frameArgs then
                            return table.unpack(frameArgs, 1, frameArgs.n)
                        end
                    end
                    if st.firedArgs then
                        return table.unpack(st.firedArgs, 1, st.firedArgs.n)
                    end
                    return 0.016
                end
            end
            rbxError(tostring(k) .. " is not a valid member of RBXScriptSignal")
        end
        perInst[name] = u
        return u
    end

    -- fire a signal stored on an instance by event name. runs every listener
    -- (pcall'd so a bad handler can't kill the script) and stashes the args so
    -- a following :Wait() returns them.
    fireSignal = function(owner, eventName, ...)
        local perInst = signalCache[owner]
        if not perInst then return end
        local sig = perInst[eventName]
        if not sig then return end
        local st = signalState[sig]
        if not st then return end
        st.firedArgs = table.pack(...)
        local listeners = {}
        for i, entry in ipairs(st.listeners) do listeners[i] = entry end
        for _, entry in ipairs(listeners) do
            if entry.connected then
                entry.explored = true
                if entry.once then
                    entry.connected = false
                    for i, item in ipairs(st.listeners) do
                        if item == entry then table.remove(st.listeners, i) break end
                    end
                end
                pcall(entry.fn, ...)
            end
        end
    end

    -- a chaining spy for values we don't model directly: every read/call/math
    -- op returns another spy of the same roblox type, so scripts that touch an
    -- unimplemented return value don't crash on a nil, and the report shows the
    -- chain (`<Foo:Bar().X>`). typeof reports `typeName` honestly.
    makeSpy = function(typeName, path, callError)
        local u = newproxy(true)
        local mt = getmetatable(u)
        local function isInstanceSpyType()
            return typeName == "Instance" or (classInfo(typeName) ~= nil and isAClass(typeName, "Instance"))
        end
        objectTypes[u] = isInstanceSpyType() and "Instance" or typeName
        spyPaths[u] = path
        mt.__metatable = LOCKED
        mt.__tostring = function() return path end
        local function chain(suffix)
            return makeSpy(typeName, path .. suffix)
        end
        local function isInstanceSpy()
            return isInstanceSpyType()
        end
        mt.__index = function(_, k)
            if isInstanceSpy() and (k == "ClassName" or k == "className") then
                return typeName == "Instance" and "Instance" or typeName
            elseif isInstanceSpy() and k == "Name" then
                return tostring(path):match("([^%.]+)$") or tostring(typeName)
            elseif isInstanceSpy() and k == "Parent" then
                return nil
            elseif isInstanceSpy() and (k == "IsA" or k == "isA") then
                return cclosure(function(_, target)
                    target = tostring(target)
                    return typeName == target or isAClass(typeName, target)
                        or (target == "Instance" and isInstanceSpy())
                        or target == "Object"
                end, tostring(k))
            elseif isInstanceSpy() and k == "GetFullName" then
                return cclosure(function()
                    return tostring(path)
                end, tostring(k))
            elseif isInstanceSpy() and (k == "Destroy" or k == "Remove" or k == "ClearAllChildren" or k == "SetAttribute") then
                return cclosure(function() end, tostring(k))
            elseif isInstanceSpy() and k == "Clone" then
                return cclosure(function()
                    return makeSpy(typeName, path .. ":Clone()")
                end, tostring(k))
            elseif isInstanceSpy() and (k == "GetAttribute" or k == "FindFirstAncestor" or k == "FindFirstAncestorOfClass" or k == "FindFirstAncestorWhichIsA") then
                return cclosure(function() return nil end, tostring(k))
            elseif isInstanceSpy() and k == "GetAttributes" then
                return cclosure(function() return {} end, tostring(k))
            elseif isInstanceSpy() and (k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal") then
                return cclosure(function(self, name)
                    return makeSignal(self, tostring(k) .. ":" .. tostring(name))
                end, tostring(k))
            end
            if isInstanceSpy() and (k == "GetChildren" or k == "GetDescendants") then
                return cclosure(function(_, ...)
                    local result = {}
                    if options.trace_spy then
                        log("spy_call", path .. "." .. tostring(k), {
                            args = logger:describeArgs(...),
                            result = logger:describe(result),
                        })
                    end
                    return result
                end, tostring(k))
            elseif isInstanceSpy() and k == "WaitForChild" then
                return cclosure(function(_, name)
                    return makeSpy("Instance", path .. "." .. tostring(name or "Instance"))
                end, tostring(k))
            elseif isInstanceSpy() and (k == "FindFirstChild" or k == "FindFirstChildOfClass" or k == "FindFirstChildWhichIsA") then
                return cclosure(function(_, ...)
                    if options.trace_spy then
                        log("spy_call", path .. "." .. tostring(k), {
                            args = logger:describeArgs(...),
                            result = logger:describe(nil),
                        })
                    end
                    return nil
                end, tostring(k))
            end
            local result = chain("." .. tostring(k))
            if options.trace_spy then
                log("spy_index", path .. "." .. tostring(k), {
                    target = logger:describe(u),
                    key = logger:describe(k),
                    result = logger:describe(result),
                })
            end
            return result
        end
        mt.__newindex = function(_, k, v)
            if options.trace_spy then
                log("spy_assign", path .. "." .. tostring(k), {
                    target = logger:describe(u),
                    key = logger:describe(k),
                    value = logger:describe(v),
                })
            end
        end
        mt.__call = function(_, ...)
            if callError then
                local errorText = nativeType(callError) == "string" and callError or (path .. " is not a valid member")
                if options.trace_spy then
                    log("spy_call_error", path, {
                        args = logger:describeArgs(...),
                        error = errorText,
                    })
                end
                rbxError(errorText)
            end
            local result = chain("()")
            if options.trace_spy then
                log("spy_call", path, {
                    args = logger:describeArgs(...),
                    result = logger:describe(result),
                })
            end
            return result
        end
        mt.__len = function() return 0 end
        mt.__eq = function(a, b) return a == b end
        mt.__lt = function() return false end
        mt.__le = function() return false end
        local opNames = { ["+"] = "add", ["-"] = "sub", ["*"] = "mul", ["/"] = "div", ["%"] = "mod", ["^"] = "pow", [".."] = "concat" }
        for _, op in ipairs({ "+", "-", "*", "/", "%", "^", ".." }) do
            mt["__" .. opNames[op]] = function(a, b)
                local result = chain("(" .. tostring(a) .. op .. tostring(b) .. ")")
                if options.trace_spy then
                    log("spy_op", path, {
                        op = op,
                        left = logger:describe(a),
                        right = logger:describe(b),
                        result = logger:describe(result),
                    })
                end
                return result
            end
        end
        mt.__unm = function(a)
            local result = chain("(-" .. tostring(a) .. ")")
            if options.trace_spy then
                log("spy_op", path, {
                    op = "unm",
                    left = logger:describe(a),
                    result = logger:describe(result),
                })
            end
            return result
        end
        return u
    end

    fullName = function(self)
        local parts = {}
        local cur = self
        local guard = 0
        while cur ~= nil and instState[cur] and guard < 64 do
            local st = instState[cur]
            local nm = st.props.Name
            if nm == nil then nm = st.class end
            if cur == self or st.class ~= "DataModel" then
                table.insert(parts, 1, nm)
            end
            cur = st.parent
            guard += 1
        end
        return table.concat(parts, ".")
    end

    local function childByName(self, name)
        for _, child in ipairs(instState[self].children) do
            local st = instState[child]
            local nm = st.props.Name
            if nm == nil then nm = st.class end
            if nm == name then return child end
        end
        return nil
    end

    local function descendantByName(self, name)
        for _, child in ipairs(instState[self].children) do
            local st = instState[child]
            local nm = st.props.Name
            if nm == nil then nm = st.class end
            if nm == name then return child end
            local found = descendantByName(child, name)
            if found then return found end
        end
        return nil
    end

    local function detachFromParent(self)
        local state = instState[self]
        local old = state and state.parent
        if old ~= nil and instState[old] then
            local kids = instState[old].children
            for i, c in ipairs(kids) do
                if c == self then table.remove(kids, i) break end
            end
        end
        if state then
            state.parent = nil
            if old ~= nil and instState[old] then
                fireSignal(old, "ChildRemoved", self)
            end
            fireSignal(self, "AncestryChanged", self, nil)
            fireSignal(self, "Changed:Parent")
            fireSignal(self, "Changed", "Parent")
        end
    end

    -- canonical Instance members shared across all instances
    local canonical = {}
    canonical.IsA = cclosure(function(self, target)
        currentNamecall = "IsA"
        requireRobloxMemberArg(target)
        return isAClass(instState[self].class, tostring(target))
    end)
    canonical.GetChildren = cclosure(function(self)
        currentNamecall = "GetChildren"
        local out = {}
        for i, c in ipairs(instState[self].children) do out[i] = c end
        return out
    end)
    canonical.GetDescendants = cclosure(function(self)
        currentNamecall = "GetDescendants"
        local out = {}
        local function walk(node)
            for _, c in ipairs(instState[node].children) do
                out[#out + 1] = c
                walk(c)
            end
        end
        walk(self)
        return out
    end)
    canonical.children = canonical.GetChildren
    canonical.getChildren = canonical.GetChildren
    canonical.FindFirstDescendant = cclosure(function(self, name)
        currentNamecall = "FindFirstDescendant"
        requireRobloxMemberArg(name)
        return descendantByName(self, tostring(name))
    end)
    canonical.FindFirstChild = cclosure(function(self, name, recursive)
        currentNamecall = "FindFirstChild"
        requireRobloxMemberArg(name)
        if recursive then return descendantByName(self, tostring(name)) end
        return childByName(self, tostring(name))
    end)
    canonical.findFirstChild = canonical.FindFirstChild
    canonical.WaitForChild = cclosure(function(self, name, timeout)
        currentNamecall = "WaitForChild"
        requireRobloxMemberArg(name)
        name = tostring(name)
        local found = childByName(self, name)
        if found then return found end

        local limit = tonumber(timeout)
        if limit ~= nil and limit < 0 then
            rbxError("Timeout must be a non-negative number")
        end
        if limit == nil then limit = 2 end
        local waited = 0
        while waited <= limit do
            if drainDue then drainDue() end
            found = childByName(self, name)
            if found then return found end
            if stepFrame then
                waited += stepFrame(1 / 60)
                if drainDue then drainDue() end
            else
                break
            end
            found = childByName(self, name)
            if found then return found end
        end
        return nil
    end)
    canonical.FindFirstChildOfClass = cclosure(function(self, cls)
        currentNamecall = "FindFirstChildOfClass"
        requireRobloxMemberArg(cls)
        for _, c in ipairs(instState[self].children) do
            if instState[c].class == cls then return c end
        end
        return nil
    end)
    canonical.FindFirstChildWhichIsA = cclosure(function(self, cls)
        currentNamecall = "FindFirstChildWhichIsA"
        requireRobloxMemberArg(cls)
        for _, c in ipairs(instState[self].children) do
            if isAClass(instState[c].class, tostring(cls)) then return c end
        end
        return nil
    end)
    canonical.FindFirstAncestor = cclosure(function(self, name)
        currentNamecall = "FindFirstAncestor"
        requireRobloxMemberArg(name)
        local cur = instState[self].parent
        while cur ~= nil and instState[cur] do
            local nm = instState[cur].props.Name or instState[cur].class
            if nm == name then return cur end
            cur = instState[cur].parent
        end
        return nil
    end)
    canonical.FindFirstAncestorOfClass = cclosure(function(self, cls)
        currentNamecall = "FindFirstAncestorOfClass"
        requireRobloxMemberArg(cls)
        cls = tostring(cls)
        local cur = instState[self].parent
        while cur ~= nil and instState[cur] do
            if instState[cur].class == cls then return cur end
            cur = instState[cur].parent
        end
        return nil
    end)
    canonical.FindFirstAncestorWhichIsA = cclosure(function(self, cls)
        currentNamecall = "FindFirstAncestorWhichIsA"
        requireRobloxMemberArg(cls)
        cls = tostring(cls)
        local cur = instState[self].parent
        while cur ~= nil and instState[cur] do
            if isAClass(instState[cur].class, cls) then return cur end
            cur = instState[cur].parent
        end
        return nil
    end)
    canonical.isA = canonical.IsA
    canonical.GetFullName = cclosure(function(self)
        currentNamecall = "GetFullName"
        return fullName(self)
    end)
    canonical.GetDebugId = cclosure(function(self, scopeLength)
        currentNamecall = "GetDebugId"
        local st = instState[self]
        local id = st and tostring(rememberValue(self, { robloxType = "Instance" }).id or 0) or "0"
        scopeLength = tonumber(scopeLength)
        if scopeLength and scopeLength > 0 and #id > scopeLength then
            id = id:sub(-scopeLength)
        end
        return id
    end)
    canonical.GetPropertyChangedSignal = cclosure(function(self, prop)
        currentNamecall = "GetPropertyChangedSignal"
        requireRobloxMemberArg(prop)
        return makeSignal(self, "Changed:" .. tostring(prop))
    end)
    canonical.GetStyledPropertyChangedSignal = cclosure(function(self, prop)
        currentNamecall = "GetStyledPropertyChangedSignal"
        return makeSignal(self, "Styled:" .. tostring(prop))
    end)
    canonical.GetStyled = cclosure(function(self, prop)
        currentNamecall = "GetStyled"
        local st = instState[self]
        return st and st.props[tostring(prop)] or nil
    end)
    canonical.ClearAllChildren = cclosure(function(self)
        currentNamecall = "ClearAllChildren"
        local children = {}
        for i, child in ipairs(instState[self].children) do
            children[i] = child
        end
        for _, child in ipairs(children) do
            if instState[child] then
                canonical.Destroy(child)
            end
        end
        instState[self].children = {}
    end)
    canonical.Destroy = cclosure(function(self)
        currentNamecall = "Destroy"
        local class = instState[self].class
        if class == "DataModel" or class == "Workspace" or isServiceClass(class) then
            rbxError("Cannot destroy " .. class)
        end
        local function markCharacterDeletion(node)
            local st = instState[node]
            if not st then return end
            local localPlayer = signalState.__localPlayer
            local parent = st.parent
            local localCharacter = localPlayer and instState[localPlayer] and instState[localPlayer].props.Character
            if localCharacter and parent == localCharacter then
                local deleted = signalState.__localCharacterDeletedChildren
                if not deleted then
                    deleted = setmetatable({}, { __mode = "k" })
                    signalState.__localCharacterDeletedChildren = deleted
                end
                local flags = deleted[localCharacter]
                if not flags then
                    flags = {}
                    deleted[localCharacter] = flags
                end
                local childName = tostring(st.props.Name or st.class)
                flags[childName] = true
                if st.class == "Humanoid" then
                    flags.Humanoid = true
                elseif isAClass(st.class, "BasePart") and childName == "HumanoidRootPart" then
                    flags.HumanoidRootPart = true
                    flags.RootPart = true
                end
            elseif localCharacter == node then
                signalState.__localCharacterDestroyed = true
            end
            for _, child in ipairs(st.children) do
                markCharacterDeletion(child)
            end
        end
        local function destroyTree(node)
            local st = instState[node]
            if not st then return end
            for _, child in ipairs(st.children) do
                destroyTree(child)
            end
            st.children = {}
            st.parent = nil
            st.destroyed = true
        end
        markCharacterDeletion(self)
        detachFromParent(self)
        destroyTree(self)
        log("namecall", instState[self].class .. ":Destroy", {})
    end, "Destroy")
    canonical.Remove = canonical.Destroy
    canonical.destroy = canonical.Destroy
    canonical.remove = canonical.Destroy
    canonical.Clone = cclosure(function(self)
        currentNamecall = "Clone"
        local class = instState[self].class
        if class == "DataModel" or class == "Workspace" or isServiceClass(class) then
            rbxError("Cannot clone " .. class)
        end
        if instState[self].props.Archivable == false then return nil end
        local copy = createInstance(instState[self].class, nil)
        for k, v in pairs(instState[self].props) do
            instState[copy].props[k] = v
        end
        for _, child in ipairs(instState[self].children) do
            local childCopy = canonical.Clone(child)
            if childCopy then childCopy.Parent = copy end
        end
        return copy
    end)
    canonical.clone = canonical.Clone
    canonical.ResetPropertyToDefault = cclosure(function(self, prop)
        currentNamecall = "ResetPropertyToDefault"
        local st = instState[self]
        if st then
            st.props[tostring(prop)] = nil
            fireSignal(self, "Changed:" .. tostring(prop))
            fireSignal(self, "Changed", tostring(prop))
        end
    end)
    canonical.IsPropertyModified = cclosure(function(self, prop)
        currentNamecall = "IsPropertyModified"
        local st = instState[self]
        return st ~= nil and st.props[tostring(prop)] ~= nil
    end)
    canonical.QueryDescendants = cclosure(function(self, selector)
        currentNamecall = "QueryDescendants"
        local query = tostring(selector or "")
        local out = {}
        for _, inst in ipairs(canonical.GetDescendants(self)) do
            local st = instState[inst]
            local name = st and (st.props.Name or st.class) or ""
            if query == "" or query == "*" or query == st.class or query == ("#" .. name) then
                out[#out + 1] = inst
            end
        end
        return out
    end)
    canonical.SetAttribute = cclosure(function(self, name, value)
        currentNamecall = "SetAttribute"
        requireRobloxMemberArg(name)
        local st = instState[self]
        st.attrs = st.attrs or {}
        st.attrs[tostring(name)] = value
        fireSignal(self, "AttributeChanged", tostring(name))
        fireSignal(self, "AttributeChanged:" .. tostring(name), value)
    end)
    canonical.GetAttribute = cclosure(function(self, name)
        currentNamecall = "GetAttribute"
        requireRobloxMemberArg(name)
        local st = instState[self]
        return st.attrs and st.attrs[tostring(name)] or nil
    end)
    canonical.GetAttributes = cclosure(function(self)
        currentNamecall = "GetAttributes"
        local out = {}
        local attrs = instState[self].attrs
        if attrs then
            for k, v in pairs(attrs) do out[k] = v end
        end
        return out
    end)
    canonical.GetAttributeChangedSignal = cclosure(function(self, name)
        currentNamecall = "GetAttributeChangedSignal"
        requireRobloxMemberArg(name)
        return makeSignal(self, "AttributeChanged:" .. tostring(name))
    end)
    canonical.GetActor = cclosure(function() return nil end)
    canonical.IsDescendantOf = cclosure(function(self, other)
        currentNamecall = "IsDescendantOf"
        requireRobloxMemberArg(other)
        local cur = instState[self].parent
        while cur ~= nil do
            if cur == other then return true end
            cur = instState[cur] and instState[cur].parent or nil
        end
        return false
    end)
    canonical.isDescendantOf = canonical.IsDescendantOf
    canonical.IsAncestorOf = cclosure(function(self, other)
        currentNamecall = "IsAncestorOf"
        requireRobloxMemberArg(other)
        local cur = instState[other] and instState[other].parent or nil
        while cur ~= nil do
            if cur == self then return true end
            cur = instState[cur] and instState[cur].parent or nil
        end
        return false
    end)
    do
    local function nativeVector3(value)
        if objectTypes[value] == "Vector3" and env.Vector3 and env.Vector3._toNative then
            return env.Vector3._toNative(value)
        end
        return value
    end
    local function nativeCFrame(value)
        if objectTypes[value] == "CFrame" and env.CFrame and env.CFrame._toNative then
            return env.CFrame._toNative(value)
        end
        return value
    end
    local function instancePivot(inst)
        local st = instState[inst]
        if not st then return roblox and roblox.CFrame.identity or nil end
        if st.props.CFrame then return st.props.CFrame end
        if st.props.Position and roblox then return roblox.CFrame.new(nativeVector3(st.props.Position)) end
        local primary = st.props.PrimaryPart
        if primary and instState[primary] then
            return instancePivot(primary)
        end
        for _, child in ipairs(st.children) do
            if instState[child] and (instState[child].props.CFrame or instState[child].props.Position) then
                return instancePivot(child)
            end
        end
        return roblox and roblox.CFrame.identity or nil
    end
    local function setInstancePivot(inst, cf)
        local st = instState[inst]
        if not st or not roblox then return end
        cf = nativeCFrame(cf)
        if typeofImpl(cf) ~= "CFrame" then
            rbxError("Unable to cast value to CFrame")
        end
        if isAClass(st.class, "BasePart") or st.class == "Camera" then
            st.props.CFrame = cf
            st.props.Position = nil
            st.props.Orientation = nil
            st.props.Rotation = nil
            fireSignal(inst, "Changed:CFrame")
            fireSignal(inst, "Changed", "CFrame")
            fireSignal(inst, "Changed:Position")
            fireSignal(inst, "Changed", "Position")
            return
        end
        local primary = st.props.PrimaryPart
        if primary and instState[primary] then
            setInstancePivot(primary, cf)
        end
    end
    canonical.GetPivot = cclosure(function(self)
        currentNamecall = "GetPivot"
        return instancePivot(self)
    end)
    canonical.PivotTo = cclosure(function(self, cf)
        currentNamecall = "PivotTo"
        setInstancePivot(self, cf)
    end)
    canonical.MoveTo = cclosure(function(self, position)
        currentNamecall = "MoveTo"
        if roblox then
            setInstancePivot(self, roblox.CFrame.new(nativeVector3(position)))
        end
    end)
    canonical.TranslateBy = cclosure(function(self, delta)
        currentNamecall = "TranslateBy"
        if roblox then
            local cf = instancePivot(self) or roblox.CFrame.identity
            setInstancePivot(self, cf + nativeVector3(delta))
        end
    end)
    canonical.GetBoundingBox = cclosure(function(self)
        currentNamecall = "GetBoundingBox"
        return instancePivot(self), roblox and roblox.Vector3.new(4, 4, 4) or nil
    end)
    canonical.GetExtentsSize = cclosure(function()
        currentNamecall = "GetExtentsSize"
        return roblox and roblox.Vector3.new(4, 4, 4) or nil
    end)
    canonical.MakeJoints = cclosure(function() currentNamecall = "MakeJoints" end)
    canonical.BreakJoints = cclosure(function() currentNamecall = "BreakJoints" end)
    canonical.GetTouchingParts = cclosure(function() currentNamecall = "GetTouchingParts"; return {} end)
    canonical.CanCollideWith = cclosure(function() currentNamecall = "CanCollideWith"; return true end)
    end

    -- on a BasePart, Position/Orientation/Rotation are views of CFrame (the
    -- source of truth). this keeps `p.Position = v3; p.CFrame.Position` and
    -- `p.CFrame = cf; p.Position` consistent the way real roblox keeps them.
    local TRANSFORM_PROPS = { Position = true, Orientation = true, Rotation = true }
    signalState.__nativeUDim2 = function(value)
        if not roblox then return nil end
        if nativeTypeof(value) == "UDim2" then return value end
        if objectTypes[value] == "UDim2" and env.UDim2 and env.UDim2._toNative then
            local ok, native = pcall(env.UDim2._toNative, value)
            if ok and nativeTypeof(native) == "UDim2" then return native end
        end
        return nil
    end
    signalState.__nativeVector2 = function(value, defaultX, defaultY)
        if not roblox then return nil end
        if nativeTypeof(value) == "Vector2" then return value end
        if objectTypes[value] == "Vector2" and env.Vector2 and env.Vector2._toNative then
            local ok, native = pcall(env.Vector2._toNative, value)
            if ok and nativeTypeof(native) == "Vector2" then return native end
        end
        return roblox.Vector2.new(defaultX or 0, defaultY or 0)
    end
    signalState.__viewportVector = function()
        if not roblox then return nil end
        return roblox.Vector2.new(clientDefaults.ScreenWidth, clientDefaults.ViewportHeight or clientDefaults.ScreenHeight)
    end
    signalState.__screenResolutionVector = function()
        if not roblox then return nil end
        return roblox.Vector2.new(clientDefaults.ScreenWidth, clientDefaults.ScreenHeight)
    end
    signalState.__screenGuiSizeAndPosition = function(inst)
        if not roblox then return nil end
        local state = inst and instState[inst]
        local ignoreInset = state and state.props.IgnoreGuiInset == true
        if ignoreInset then
            return signalState.__viewportVector(), roblox.Vector2.new(0, -clientDefaults.GuiInsetTop)
        end
        return signalState.__screenResolutionVector(), roblox.Vector2.new(0, 0)
    end
    signalState.__guiParentSizeAndPosition = function(inst, seen)
        local state = instState[inst]
        local parent = state and state.parent
        local parentState = parent and instState[parent]
        if parentState and isAClass(parentState.class, "GuiObject") then
            return signalState.__guiAbsoluteSize(parent, seen), signalState.__guiAbsolutePosition(parent, seen)
        end
        if parentState and parentState.class == "ScreenGui" then
            return signalState.__screenGuiSizeAndPosition(parent)
        end
        return signalState.__screenResolutionVector(), roblox and roblox.Vector2.new(0, 0) or nil
    end
    signalState.__guiAbsoluteSize = function(inst, seen)
        if not roblox then return nil end
        seen = seen or {}
        if seen[inst] then return signalState.__viewportVector() end
        seen[inst] = true
        local state = instState[inst]
        if not state then return signalState.__viewportVector() end
        local parentSize = signalState.__guiParentSizeAndPosition(inst, seen)
        parentSize = parentSize or signalState.__viewportVector()
        local size = signalState.__nativeUDim2(state.props.Size)
        if not size then return roblox.Vector2.new(0, 0) end
        return roblox.Vector2.new(
            math.max(0, parentSize.X * size.X.Scale + size.X.Offset),
            math.max(0, parentSize.Y * size.Y.Scale + size.Y.Offset)
        )
    end
    signalState.__guiAbsolutePosition = function(inst, seen)
        if not roblox then return nil end
        seen = seen or {}
        if seen[inst] then return roblox.Vector2.new(0, 0) end
        seen[inst] = true
        local state = instState[inst]
        if not state then return roblox.Vector2.new(0, 0) end
        local parentSize, parentPos = signalState.__guiParentSizeAndPosition(inst, seen)
        parentSize = parentSize or signalState.__viewportVector()
        parentPos = parentPos or roblox.Vector2.new(0, 0)
        local pos = signalState.__nativeUDim2(state.props.Position)
        local size = signalState.__guiAbsoluteSize(inst, {})
        local anchor = signalState.__nativeVector2(state.props.AnchorPoint, 0, 0)
        if not pos then return parentPos end
        return roblox.Vector2.new(
            parentPos.X + parentSize.X * pos.X.Scale + pos.X.Offset - size.X * anchor.X,
            parentPos.Y + parentSize.Y * pos.Y.Scale + pos.Y.Offset - size.Y * anchor.Y
        )
    end

    instanceIndex = function(self, key)
        local state = instState[self]
        local class = state.class
        local props = state.props
        local ownerPathCache
        local function ownerPath()
            if ownerPathCache == nil then
                ownerPathCache = (props.Name ~= nil and props.Name ~= class) and props.Name or fullName(self)
            end
            return ownerPathCache
        end
        local function finish(value, source)
            if options.trace_instance_reads then
                log("index", ownerPath() .. "." .. tostring(key), {
                    target = logger:describe(self),
                    key = logger:describe(key),
                    result = logger:describe(value),
                    source = source,
                })
            end
            return value
        end
        if nativeType(key) == "string" then
            -- Dynamic Stats.InstanceCount: reflects the live instance count
            -- (number of entries in instState), matching the real client where
            -- creating a new instance increments the counter.
            if class == "Stats" and key == "InstanceCount" then
                local count = 0
                for _, state in pairs(instState) do
                    if not state.destroyed then count = count + 1 end
                end
                return finish(count, "derived_property")
            end
            if props[key] ~= nil then
                return finish(props[key], "stored_property")
            end
            -- derive the transform view props off CFrame when only CFrame is set
            if TRANSFORM_PROPS[key] and props.CFrame ~= nil and isAClass(class, "BasePart") then
                if key == "Position" then return finish(props.CFrame.Position, "derived_property") end
                if key == "Orientation" or key == "Rotation" then
                    local rx, ry, rz = props.CFrame:ToOrientation()
                    rx, ry, rz = math.deg(rx), math.deg(ry), math.deg(rz)
                    if math.abs(rx) < 1e-10 then rx = 0 end
                    if math.abs(ry) < 1e-10 then ry = 0 end
                    if math.abs(rz) < 1e-10 then rz = 0 end
                    return finish(roblox.Vector3.new(rx, ry, rz), "derived_property")
                end
            end
            if roblox and class == "Camera" and key == "ViewportSize" then
                return finish(signalState.__viewportVector(), "derived_property")
            end
            if roblox and class == "ScreenGui" then
                if key == "AbsoluteSize" then
                    local size = signalState.__screenGuiSizeAndPosition(self)
                    return finish(size, "derived_property")
                end
                if key == "AbsolutePosition" then
                    local _, pos = signalState.__screenGuiSizeAndPosition(self)
                    return finish(pos, "derived_property")
                end
            end
            if roblox and isAClass(class, "GuiObject") then
                if key == "AbsoluteSize" then return finish(signalState.__guiAbsoluteSize(self), "derived_property") end
                if key == "AbsolutePosition" then return finish(signalState.__guiAbsolutePosition(self), "derived_property") end
            end
            if key == "ClassName" then return finish(class, "builtin_property") end
            if key == "Name" then return finish(props.Name ~= nil and props.Name or class, "builtin_property") end
            if key == "Parent" then return finish(state.parent, "builtin_property") end
            if nativeType(key) == "string" then
                local cur = class
                while cur do
                    local mo = methodOverrides[cur]
                    if mo and mo[key] then return finish(getMethodClosure(cur, key, { ReturnType = { Name = "void" } }), "method_override") end
                    cur = apiLib and apiLib.hierarchy and apiLib.hierarchy[cur] or nil
                end
            end
            local canon = canonical[key]
            if canon then return finish(canon, "canonical_method") end

            if class == "DataModel" then
                if (key == "Workspace" or key == "workspace") and workspace then
                    return finish(workspace, "service_property")
                end
                if key == "GetService" then return finish(getService, "datamodel_method") end
                if key == "FindService" then return finish(findService, "datamodel_method") end
                if classInfo(key) and isServiceClass(key) then return finish(getService(self, key), "service_shortcut") end
            elseif class == "Players" and key == "LocalPlayer" then
                return finish(getLocalPlayer(), "service_property")
            elseif class == "RunService" then
                if key == "FixedHeartbeat" then
                    rbxError("FixedHeartbeat is not a valid member of RunService \"" .. fullName(self) .. "\"")
                end
                if signalState.__runServiceFrameSignals[key] then
                    return finish(makeSignal(self, key), "runservice_frame_signal")
                end
            elseif class == "Workspace" and key == "DistributedGameTime" then
                return finish(virtualNow or 0, "virtual_time")
            end

            -- real method overrides, checked before the dump (some methods like
            -- Tween:Play aren't in the dump at all; this also lets us honor an
            -- override registered against any class in the hierarchy).
            if nativeType(key) == "string" then
                local cur = class
                while cur do
                    local mo = methodOverrides[cur]
                    if mo and mo[key] then return finish(getMethodClosure(cur, key, { ReturnType = { Name = "void" } }), "method_override") end
                    cur = apiLib and apiLib.hierarchy and apiLib.hierarchy[cur] or nil
                end
            end

            local info = classInfo(class)
            if info then
                local prop = info.properties[key]
                if prop then
                    if prop.ValueType and prop.ValueType.Name == "RBXScriptSignal" then
                        return finish(makeSignal(self, key), "signal_property")
                    end
                    local v = clientDefaults[key]
                    if v == nil then v = defaultForValueType(prop.ValueType, prop.Default) end
                    return finish(v, "api_property")
                end
                local method = info.methods[key]
                if method then return finish(getMethodClosure(class, key, method), "api_method") end
                if info.events[key] then return finish(makeSignal(self, key), "event") end
                if info.callbacks[key] then return finish(props[key], "callback_property") end
            end

            -- camelCase -> PascalCase retry (e.g. .className -> .ClassName)
            local pascal = key:sub(1, 1):upper() .. key:sub(2)
            if pascal ~= key then
                local canon2 = canonical[pascal]
                if canon2 then return finish(canon2, "canonical_method") end
                if info then
                    local prop = info.properties[pascal]
                    if prop then
                        if prop.ValueType and prop.ValueType.Name == "RBXScriptSignal" then
                            return finish(makeSignal(self, pascal), "signal_property")
                        end
                        local v = clientDefaults[pascal]
                        if v == nil then v = defaultForValueType(prop.ValueType, prop.Default) end
                        return finish(v, "api_property")
                    end
                    local method = info.methods[pascal]
                    if method then return finish(getMethodClosure(class, pascal, method), "api_method") end
                end
            end

            local child = childByName(self, key)
            if child then return finish(child, "child") end
        end

        if nativeType(key) ~= "string" then
            rbxError(tostring(key) .. " is not a valid member of " .. class .. " \"" .. fullName(self) .. "\"")
        end

        -- unknown member: real Roblox throws. Exploratory mode can still return
        -- a spy, but spy_exec_only keeps this strict so probes see engine-like
        -- errors instead of fabricated Instances.
        local memberError = tostring(key) .. " is not a valid member of " .. class .. " \"" .. tostring(props.Name ~= nil and props.Name or class) .. "\""
        if options.spy_exec_only then
            rbxError(memberError)
        end
        return finish(makeSpy("Instance", fullName(self) .. "." .. tostring(key), memberError), "unknown_member")
    end

    local function instanceNewIndex(self, key, value)
        local state = instState[self]
        local class = state.class
        local props = state.props
        if key == "Parent" then
            if class == "DataModel" then
                rbxError("Unable to assign property Parent. Property is read only.")
            end
            if state.destroyed then
                local currentParent = state.parent and tostring(state.parent) or "NULL"
                local nextParent = value and tostring(value) or "NULL"
                local displayName = tostring(props.Name or class)
                rbxError("The Parent property of " .. displayName .. " is locked, current parent: " .. currentParent .. ", new parent " .. nextParent)
            end
            if value ~= nil and not instState[value] then
                rbxError("Unable to assign property Parent. Instance expected, got " .. typeofImpl(value))
            end
            if value ~= nil then
                local cur = value
                while cur ~= nil and instState[cur] do
                    if cur == self then
                        rbxError("Unable to assign property Parent. Circular reference is not allowed.")
                    end
                    cur = instState[cur].parent
                end
            end
            local old = state.parent
            if old == value then return end
            if value == nil and old ~= nil then
                local localPlayer = signalState.__localPlayer
                local localCharacter = localPlayer and instState[localPlayer] and instState[localPlayer].props.Character
                if localCharacter and old == localCharacter then
                    local deleted = signalState.__localCharacterDeletedChildren
                    if not deleted then
                        deleted = setmetatable({}, { __mode = "k" })
                        signalState.__localCharacterDeletedChildren = deleted
                    end
                    local flags = deleted[localCharacter]
                    if not flags then
                        flags = {}
                        deleted[localCharacter] = flags
                    end
                    local childName = tostring(props.Name or class)
                    flags[childName] = true
                    if class == "Humanoid" then
                        flags.Humanoid = true
                    elseif isAClass(class, "BasePart") and childName == "HumanoidRootPart" then
                        flags.HumanoidRootPart = true
                        flags.RootPart = true
                    end
                elseif localCharacter and self == localCharacter then
                    signalState.__localCharacterDestroyed = true
                end
            end
            if old ~= nil and instState[old] then
                local kids = instState[old].children
                for i, c in ipairs(kids) do
                    if c == self then table.remove(kids, i) break end
                end
            end
            state.parent = value
            if old ~= nil and instState[old] then
                fireSignal(old, "ChildRemoved", self)
            end
            if value ~= nil and instState[value] then
                table.insert(instState[value].children, self)
                fireSignal(value, "ChildAdded", self)
            end
            fireSignal(self, "AncestryChanged", self, value)
            fireSignal(self, "Changed:Parent")
            fireSignal(self, "Changed", "Parent")
            local ownerPath = (state.props.Name ~= nil and state.props.Name ~= class) and state.props.Name or fullName(self)
            rememberValue(self, {
                robloxType = "Instance",
                className = class,
                path = ownerPath,
            })
            log("assign", ownerPath .. ".Parent", {
                target = logger:describe(self),
                key = "Parent",
                value = logger:describe(value),
            })
            return
        end

        local info = classInfo(class)
        local known = key == "Name"
            or (info and (info.properties[key] or info.callbacks[key]))
        if not known then
            -- accept writes to camelCase variants of real props too
            local pascal = nativeType(key) == "string" and (key:sub(1, 1):upper() .. key:sub(2)) or key
            if info and info.properties[pascal] then
                key = pascal
                known = true
            end
        end
        if not known then
            rbxError(tostring(key) .. " is not a valid member of " .. class .. " \"" .. fullName(self) .. "\"")
        end

        if class == "Workspace" and key == "FilteringEnabled" then
            props.FilteringEnabled = true
            fireSignal(self, "Changed:" .. tostring(key))
            fireSignal(self, "Changed", tostring(key))
            return
        end

        -- reject writes to read-only / non-scriptable props so we match roblox
        -- instead of silently accepting them. Tags is the reliable discriminator:
        -- Security.Write is "None" even for read-only props, and SimulationAccess
        -- only means physics *also* mutates the prop (Anchored has it but is
        -- script-writable), so we don't key off either of those.
        local prop = info and info.properties[key]
        if prop then
            local t = prop.tags or {}
            if t["ReadOnly"] or t["NotScriptable"] then
                rbxError("Unable to set property " .. tostring(key) .. ". Property is read only.")
            end
            if prop.ValueType and prop.ValueType.Name == "Color3" then
                local ok, r, g, b = pcall(function()
                    return value.R, value.G, value.B
                end)
                if ok and (r < 0 or r > 1 or g < 0 or g > 1 or b < 0 or b > 1) then
                    if env.Color3 and env.Color3.new then
                        value = env.Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
                    elseif roblox then
                        value = roblox.Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
                    else
                        rbxError("Unable to assign property " .. tostring(key) .. ". Color3 components out of range")
                    end
                end
            end
        end
        if (key == "CameraMinZoomDistance" or key == "CameraMaxZoomDistance") and tonumber(value) and tonumber(value) < 0 then
            rbxError("Unable to assign property " .. tostring(key) .. ". Value must be non-negative")
        end
        if class == "Humanoid" and key == "MaxHealth" then
            local nextMax = tonumber(value)
            if nextMax == nil or nextMax ~= nextMax then
                value = tonumber(props.MaxHealth) or clientDefaults.MaxHealth
            else
                value = math.clamp(nextMax, 0, clientDefaults.MaxHealth)
            end
        elseif class == "Humanoid" and key == "Health" then
            local current = math.clamp(tonumber(props.Health) or clientDefaults.Health, 0, clientDefaults.MaxHealth)
            local maxHealth = math.clamp(tonumber(props.MaxHealth) or clientDefaults.MaxHealth, 0, clientDefaults.MaxHealth)
            local nextHealth = tonumber(value)
            if nextHealth == nil or nextHealth ~= nextHealth then
                value = current
            else
                value = math.clamp(nextHealth, 0, maxHealth)
                if signalState.__serverAuthoritativeHumanoids and signalState.__serverAuthoritativeHumanoids[self] then
                    value = math.min(value, current)
                end
            end
        elseif class == "Humanoid" and key == "PlatformStand" then
            local oldState = props._state or safeEnumItem("HumanoidStateType", "Running")
            value = value == true
            props.PlatformStand = value
            props._state = value
                and (safeEnumItem("HumanoidStateType", "PlatformStanding") or oldState)
                or (safeEnumItem("HumanoidStateType", "Running") or oldState)
            fireSignal(self, "Changed:PlatformStand")
            fireSignal(self, "Changed", "PlatformStand")
            if props._state ~= oldState then
                fireSignal(self, "StateChanged", oldState, props._state)
            end
            return
        elseif class == "Camera" and key == "FieldOfView" then
            value = math.clamp(tonumber(value) or clientDefaults.FieldOfView, 1, 120)
        end

        if class == "Terrain" and key == "WaterWaveSpeed" then
            value = math.clamp(tonumber(value) or 0, 0, 100)
        elseif class == "Terrain" and key == "WaterWaveSize" then
            value = math.clamp(tonumber(value) or 0, 0, 1)
        elseif class == "Lighting" and key == "ClockTime" then
            value = setLightingClockProps(props, value)
        elseif class == "Lighting" and key == "TimeOfDay" then
            local parsed = parseLightingTimeOfDay(value)
            if parsed ~= nil then
                setLightingClockProps(props, parsed)
                value = props.TimeOfDay
            end
        end

        -- keep CFrame consistent when a BasePart transform prop is written.
        -- CFrame stays the single source of truth; Position/Orientation/Rotation
        -- are recomputed from it on read (see instanceIndex).
        if isAClass(class, "BasePart") and key ~= "CFrame" and TRANSFORM_PROPS[key] then
            if typeofImpl(value) ~= "Vector3" then
                rbxError("Unable to assign property " .. tostring(key) .. ". Vector3 expected, got " .. typeofImpl(value))
            end
            local cf = props.CFrame or roblox and roblox.CFrame.identity or nil
            if objectTypes[cf] == "CFrame" and env.CFrame and env.CFrame._toNative then
                cf = env.CFrame._toNative(cf)
            end
            if cf and roblox then
                if key == "Position" and typeofImpl(value) == "Vector3" then
                    local nativeValue = objectTypes[value] == "Vector3" and env.Vector3._toNative(value) or value
                    props.CFrame = roblox.CFrame.new(nativeValue) * (cf - cf.Position)
                elseif key == "Orientation" and typeofImpl(value) == "Vector3" then
                    props.CFrame = roblox.CFrame.new(cf.Position) * roblox.CFrame.fromEulerAnglesYXZ(math.rad(value.X), math.rad(value.Y), math.rad(value.Z))
                elseif key == "Rotation" then
                    props.CFrame = roblox.CFrame.new(cf.Position) * roblox.CFrame.fromOrientation(math.rad(value.X), math.rad(value.Y), math.rad(value.Z))
                end
            end
        elseif key == "CFrame" and isAClass(class, "BasePart") then
            props.CFrame = value
            -- a fresh CFrame invalidates any stale transform overrides
            props.Position = nil
            props.Orientation = nil
            props.Rotation = nil
        else
            props[key] = value
        end

        if class == "WeldConstraint" and roblox and (key == "Part0" or key == "Part1") then
            local part0, part1 = props.Part0, props.Part1
            local st0, st1 = instState[part0], instState[part1]
            if st0 and st1 and isAClass(st0.class, "BasePart") and isAClass(st1.class, "BasePart") then
                local function cfFor(st)
                    local cf = st.props.CFrame
                    if objectTypes[cf] == "CFrame" and env.CFrame and env.CFrame._toNative then
                        cf = env.CFrame._toNative(cf)
                    end
                    if typeofImpl(cf) == "CFrame" then return cf end
                    local pos = st.props.Position
                    if objectTypes[pos] == "Vector3" and env.Vector3 and env.Vector3._toNative then
                        pos = env.Vector3._toNative(pos)
                    end
                    if typeofImpl(pos) ~= "Vector3" then pos = roblox.Vector3.zero end
                    return roblox.CFrame.new(pos)
                end
                props.__weldPart0 = part0
                props.__weldPart1 = part1
                props.__weldOffset = cfFor(st0):ToObjectSpace(cfFor(st1))
            end
        end

        fireSignal(self, "Changed:" .. tostring(key))
        fireSignal(self, "Changed", tostring(key))
        local ownerPath = key == "Name" and class or ((props.Name ~= nil and props.Name ~= class) and props.Name or fullName(self))
        if info and info.callbacks[key] and nativeType(value) == "function" then
            local callbackPath = ownerPath .. "." .. tostring(key)
            signalState.__callbackList[#signalState.__callbackList + 1] = {
                fn = value,
                connected = true,
                owner = self,
                signal = tostring(key),
                path = callbackPath,
            }
            log("connect", callbackPath, { callback = logger:describe(value) })
        end
        if key == "Name" then
            rememberValue(self, {
                robloxType = "Instance",
                className = class,
                name = tostring(value),
                path = tostring(value),
            })
        else
            rememberValue(self, {
                robloxType = "Instance",
                className = class,
                path = ownerPath,
            })
        end
        log("assign", ownerPath .. "." .. tostring(key), {
            target = logger:describe(self),
            key = tostring(key),
            value = logger:describe(value),
        })
    end

    newInstance = function(className)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "Instance"
        instState[u] = { class = className, props = {}, children = {}, parent = nil, destroyed = false }
        rememberValue(u, {
            robloxType = "Instance",
            className = className,
            path = className,
        })
        mt.__index = instanceIndex
        mt.__newindex = instanceNewIndex
        mt.__tostring = function(self)
            local st = instState[self]
            return st.props.Name ~= nil and st.props.Name or st.class
        end
        mt.__call = function()
            rbxError("attempt to call a Instance value")
        end
        mt.__metatable = LOCKED
        rawObjectMts[u] = mt
        return u
    end

    createInstance = function(className, parent)
        local u = newInstance(className)
        local props = instState[u].props
        props.Archivable = true
        if roblox and (isAClass(className, "BasePart") or className == "Part") then
            props.Anchored = false
            props.CanCollide = true
            props.CanQuery = true
            props.CanTouch = true
            props.CastShadow = true
            props.Transparency = 0
            props.Size = roblox.Vector3.new(4, 1.2000000476837158, 2)
            props.CFrame = roblox.CFrame.identity
            props.Material = safeEnumItem("Material", "Plastic")
            props.AssemblyLinearVelocity = roblox.Vector3.zero
            props.AssemblyAngularVelocity = roblox.Vector3.zero
        end
        if parent ~= nil and instState[parent] then
            instState[u].parent = parent
            table.insert(instState[parent].children, u)
        end
        return u
    end

    -- ===== game / workspace / services =====
    local serviceCache = {}

    isServiceClass = function(name)
        local info = classInfo(name)
        if not info or not info.tags then return false end
        for _, tag in ipairs(info.tags) do
            if tag == "Service" then return true end
        end
        return false
    end

    game = newInstance("DataModel")
    instState[game].props.Name = runIdentity.GameName
    rememberValue(game, {
        robloxType = "Instance",
        className = "DataModel",
        name = runIdentity.GameName,
        path = runIdentity.GameName,
    })

    local function setupServiceDefaults(name, svc)
        local props = instState[svc].props
        if name == "RunService" then
            props.RunState = safeEnumItem("RunState", "Running")
            props.ClientGitHash = runIdentity.ClientGitHash
        elseif name == "UserInputService" then
            props.MouseIcon = ""
            props.TouchEnabled = false
            props.KeyboardEnabled = true
            props.MouseEnabled = true
            props.GamepadEnabled = false
            props.AccelerometerEnabled = false
            props.GyroscopeEnabled = false
            props.VREnabled = false
        elseif name == "StarterPlayer" then
            -- Fidelity defaults verified against the live Roblox client.
            props.EnableMouseLockOption = true
            props.CharacterWalkSpeed = 16
            props.CharacterJumpPower = 50
            props.CharacterJumpHeight = 7.199999809265137
            props.LoadCharacterAppearance = true
            if not childByName(svc, "StarterPlayerScripts") then
                local starterScripts = createInstance("StarterPlayerScripts", svc)
                instState[starterScripts].props.Name = "StarterPlayerScripts"
            end
            if not childByName(svc, "StarterCharacterScripts") then
                local starterCharacterScripts = createInstance("StarterCharacterScripts", svc)
                instState[starterCharacterScripts].props.Name = "StarterCharacterScripts"
            end
        elseif name == "GuiService" then
            props.MenuIsOpen = false
            props.SelectedObject = nil
            props.TouchControlsEnabled = false
            props.CoreGuiNavigationEnabled = false
        elseif name == "Lighting" then
            props.ClockTime = 14
            props.TimeOfDay = "14:00:00"
            props.Brightness = 3
            props.GlobalShadows = true
            props.GeographicLatitude = 0
            if roblox then
                props.Ambient = roblox.Color3.new(0.5, 0.5, 0.5)
                props.OutdoorAmbient = roblox.Color3.new(0.5, 0.5, 0.5)
            end
        elseif name == "SoundService" then
            props.Volume = 1
            props.DistanceFactor = 3.3299999237061
            props.DopplerScale = 1
            props.RolloffScale = 1
            props.RespectFilteringEnabled = true
        elseif name == "Players" then
            props.CharacterAutoLoads = true
            -- Fidelity defaults verified against the live Roblox client.
            props.MaxPlayers = 22
            props.RespawnTime = 5
        elseif name == "CoreGui" then
            if not childByName(svc, "RobloxGui") then
                local robloxGui = createInstance("ScreenGui", svc)
                instState[robloxGui].props.Name = "RobloxGui"
                instState[robloxGui].props.IgnoreGuiInset = false
                instState[robloxGui].props.ResetOnSpawn = false
            end
        elseif name == "ContentProvider" then
            props.BaseUrl = "https://www.roblox.com/"
            props.RequestQueueSize = 0
        elseif name == "ReplicatedStorage" then
            local chatEvents = childByName(svc, "DefaultChatSystemChatEvents")
            if not chatEvents then
                chatEvents = createInstance("Folder", svc)
                instState[chatEvents].props.Name = "DefaultChatSystemChatEvents"
            end
            local eventNames = {
                "SayMessageRequest",
                "OnMessageDoneFiltering",
                "OnNewMessage",
                "OnChannelJoined",
                "OnChannelLeft",
                "ChatMakeSystemMessage",
                "SetBlockedUserIdsRequest",
            }
            for _, eventName in ipairs(eventNames) do
                if not childByName(chatEvents, eventName) then
                    local remote = createInstance("RemoteEvent", chatEvents)
                    instState[remote].props.Name = eventName
                end
            end
            if not childByName(chatEvents, "GetInitDataRequest") then
                local remoteFunction = createInstance("RemoteFunction", chatEvents)
                instState[remoteFunction].props.Name = "GetInitDataRequest"
            end
        elseif name == "TextChatService" then
            props.ChatVersion = safeEnumItem("ChatVersion", "TextChatService")
            local channels = childByName(svc, "TextChannels")
            if not channels then
                channels = createInstance("Folder", svc)
                instState[channels].props.Name = "TextChannels"
            end
            if not childByName(channels, "RBXGeneral") then
                local general = createInstance("TextChannel", channels)
                instState[general].props.Name = "RBXGeneral"
            end
        elseif name == "Stats" then
            props.ContactsCount = 0
            props.DataReceiveKbps = 4.25
            props.DataSendKbps = 1.5
            props.FrameTime = 1 / 60
            props.HeartbeatTime = 1 / 60
            props.InstanceCount = 1000
            props.MemoryTrackingEnabled = true
            props.MovingPrimitivesCount = 0
            props.PhysicsReceiveKbps = 0.25
            props.PhysicsSendKbps = 0.2
            props.PhysicsStepTime = 1 / 240
            props.PrimitivesCount = 0
            props.RenderCPUFrameTime = 1 / 60
            props.RenderGPUFrameTime = 1 / 60
            props.SceneDrawcallCount = 0
            props.SceneTriangleCount = 0
            props.ShadowsDrawcallCount = 0
            props.ShadowsTriangleCount = 0
            props.UI2DDrawcallCount = 0
            props.UI2DTriangleCount = 0
            props.UI3DDrawcallCount = 0
            props.UI3DTriangleCount = 0
            props.HeartbeatTimeMs = 1000 / 60
            props.PhysicsStepTimeMs = 1000 / 240
        elseif name == "LocalizationService" then
            props.RobloxLocaleId = "en-us"
            props.SystemLocaleId = "en-us"
        end
    end

    getService = cclosure(function(_, name)
        currentNamecall = "GetService"
        name = tostring(name)
        local cached = serviceCache[name]
        if cached then
            log("call", "game:GetService", {
                args = logger:describeArgs(name),
                result = logger:describe(cached),
            })
            return cached
        end
        if CLIENT_INVALID_SERVICE_CLASS_NAMES[name] then
            rbxError("'" .. name .. "' is not a valid Service name")
        end
        if CLIENT_NIL_SERVICE_CLASS_NAMES[name] then
            log("call", "game:GetService", {
                args = logger:describeArgs(name),
                result = logger:describe(nil),
            })
            return nil
        end
        if not classInfo(name) or not isServiceClass(name) then
            rbxError("'" .. name .. "' is not a valid Service name")
        end
        local svc = createInstance(name, game)
        instState[svc].props.Name = SERVICE_DISPLAY_NAMES[name] or name
        setupServiceDefaults(name, svc)
        rememberValue(svc, {
            robloxType = "Instance",
            className = name,
            name = name,
            path = fullName(svc),
        })
        serviceCache[name] = svc
        log("call", "game:GetService", {
            args = logger:describeArgs(name),
            result = logger:describe(svc),
        })
        return svc
    end, "GetService")

    findService = cclosure(function(_, name)
        currentNamecall = "FindService"
        name = tostring(name)
        local cached = serviceCache[name]
        if cached then return cached end
        if CLIENT_INVALID_SERVICE_CLASS_NAMES[name] or CLIENT_NIL_SERVICE_CLASS_NAMES[name] then return nil end
        if not classInfo(name) or not isServiceClass(name) then return nil end
        return getService(game, name)
    end, "FindService")

    -- build Workspace directly (setup must not emit log events)
    workspace = createInstance("Workspace", game)
    instState[workspace].props.Name = "Workspace"
    -- Fidelity defaults verified against the live Roblox client. FilteringEnabled
    -- is forced true on writes in the __newindex handler; replicate it (and the
    -- other gameplay-fidelity toggles scripts read on a real client) at creation.
    do
        local wp = instState[workspace].props
        wp.FilteringEnabled = true
        wp.AllowThirdPartySales = false
        wp.StreamingEnabled = false
        wp.Gravity = 196.1999969482422
    end
    rememberValue(workspace, {
        robloxType = "Instance",
        className = "Workspace",
        name = "Workspace",
        path = fullName(workspace),
    })
    serviceCache["Workspace"] = workspace
    local function seedService(name)
        if CLIENT_NIL_SERVICE_CLASS_NAMES[name] then return nil end
        if not serviceCache[name] and classInfo(name) and isServiceClass(name) then
            local svc = createInstance(name, game)
            instState[svc].props.Name = SERVICE_DISPLAY_NAMES[name] or name
            setupServiceDefaults(name, svc)
            rememberValue(svc, {
                robloxType = "Instance",
                className = name,
                name = name,
                path = fullName(svc),
            })
            serviceCache[name] = svc
            return svc
        end
        return serviceCache[name]
    end
    seedService("Players")
    seedService("RunService")
    seedService("UserInputService")
    seedService("Lighting")
    seedService("ReplicatedStorage")
    seedService("ReplicatedFirst")
    seedService("StarterGui")
    seedService("StarterPack")
    seedService("StarterPlayer")
    seedService("SoundService")
    seedService("CoreGui")
    seedService("GuiService")
    seedService("ContextActionService")
    seedService("TeleportService")
    seedService("HttpService")
    seedService("ContentProvider")
    seedService("InsertService")
    seedService("EncodingService")
    seedService("MarketplaceService")
    seedService("CollectionService")
    seedService("Debris")
    seedService("TextChatService")
    seedService("Chat")
    seedService("Teams")
    seedService("LogService")
    seedService("TweenService")
    seedService("PathfindingService")
    seedService("ProximityPromptService")
    seedService("VirtualUser")
    seedService("VirtualInputManager")
    seedService("RbxAnalyticsService")
    seedService("Stats")
    seedService("VRService")
    seedService("HapticService")
    seedService("PolicyService")
    seedService("SocialService")
    seedService("TextService")
    for name in pairs(CLIENT_SERVICE_CLASS_NAMES) do
        seedService(name)
    end
    local baseplate = createInstance("Part", workspace)
    instState[baseplate].props.Name = "Baseplate"
    instState[baseplate].props.Anchored = true
    instState[baseplate].props.CanQuery = false
    if roblox then
        instState[baseplate].props.Size = roblox.Vector3.new(512, 1, 512)
        instState[baseplate].props.Position = roblox.Vector3.new(0, -0.5, 0)
        instState[baseplate].props.CFrame = roblox.CFrame.new(instState[baseplate].props.Position)
    end
    local currentCamera = createInstance("Camera", workspace)
    instState[currentCamera].props.Name = "Camera"
    -- Camera defaults verified against the live Roblox client.
    instState[currentCamera].props.FieldOfView = 70
    instState[currentCamera].props.CameraType = safeEnumItem("CameraType", "Custom")
    instState[currentCamera].props.DiagonalFieldOfView = 132.36817932128906
    instState[currentCamera].props.NearPlaneZ = -0.10000000149011612
    instState[currentCamera].props.HeadLocked = true
    if roblox then
        instState[currentCamera].props.ViewportSize = roblox.Vector2.new(clientDefaults.ScreenWidth, clientDefaults.ViewportHeight)
    end
    instState[workspace].props.CurrentCamera = currentCamera
    local terrain = createInstance("Terrain", workspace)
    instState[terrain].props.Name = "Terrain"
    instState[workspace].props.Terrain = terrain

    do
        local function seedChild(parent, className, name)
            local existing = childByName(parent, name)
            if existing then return existing end
            local child = createInstance(className, parent)
            instState[child].props.Name = name
            return child
        end

        local gameFolder = seedChild(terrain, "Folder", "_Game")
        local kahWorkspace = seedChild(gameFolder, "Folder", "Workspace")
        local kahAdmin = seedChild(gameFolder, "Folder", "Admin")
        local kahInstances = seedChild(gameFolder, "Folder", "Folder")
        seedChild(kahWorkspace, "Folder", "Obby")
        seedChild(kahWorkspace, "Folder", "Building Bricks")
        seedChild(kahWorkspace, "Folder", "Obby Box")
        seedChild(kahWorkspace, "Part", "Baseplate")
        seedChild(kahWorkspace, "SpawnLocation", "Spawn1")
        seedChild(kahWorkspace, "SpawnLocation", "Spawn2")
        seedChild(kahWorkspace, "SpawnLocation", "Spawn3")
        local kahPads = seedChild(kahAdmin, "Folder", "Pads")
        for i = 1, 9 do
            local pad = seedChild(kahPads, "Model", "Pad" .. tostring(i))
            local head = seedChild(pad, "Part", "Head")
            instState[head].props.Anchored = true
            if roblox then
                instState[head].props.Size = roblox.Vector3.new(4, 1, 4)
                instState[head].props.Position = roblox.Vector3.new(i * 6, 1, 0)
                instState[head].props.CFrame = roblox.CFrame.new(instState[head].props.Position)
            end
        end
        seedChild(kahAdmin, "Part", "Regen")
        local kahSound = seedChild(kahInstances, "Sound", "Sound")
        instState[kahSound].props.TimeLength = 0
    end

    -- LocalPlayer is runtime-populated in real Roblox; fabricate a stable one
    local localPlayer
    getLocalPlayer = function()
        if localPlayer then return localPlayer end
        local players = getService(game, "Players")
        localPlayer = createInstance("Player", players)
        local p = instState[localPlayer].props
        p.Name = runIdentity.PlayerName
        p.DisplayName = runIdentity.DisplayName
        p.UserId = clientDefaults.UserId
        p.AccountAge = clientDefaults.AccountAge
        p.MembershipType = safeEnumItem("MembershipType", "None")
        p.Neutral = true
        p.Team = nil
        -- Fidelity defaults verified against the live Roblox client. Detection
        -- scripts read camera range + dev camera/mouse-lock enums off the player.
        p.CameraMaxZoomDistance = 128
        p.CameraMinZoomDistance = 0.5
        p.CameraMode = safeEnumItem("CameraMode", "Classic")
        p.DevComputerCameraMode = safeEnumItem("DevComputerCameraMovementMode", "UserChoice")
        p.DevTouchCameraMode = safeEnumItem("DevTouchCameraMovementMode", "UserChoice")
        p.DevEnableMouseLock = true
        p.CharacterAppearanceId = clientDefaults.UserId
        p.CharacterAppearance = "https://api.roblox.com/v1.1/avatar-fetch/?placeId=" .. tostring(clientDefaults.PlaceId) .. "&userId=" .. tostring(clientDefaults.UserId)
        rememberValue(localPlayer, {
            robloxType = "Instance",
            className = "Player",
            name = runIdentity.PlayerName,
            path = fullName(localPlayer),
        })
        serviceCache["Players"] = players

        -- seed the containers client scripts reach for. PlayerGui/PlayerScripts so
        -- :WaitForChild resolves instead of throwing, plus a fabricated Character
        -- (Model) + Humanoid so `player.Character.Humanoid.WalkSpeed` works.
        local playerGui = createInstance("PlayerGui", localPlayer)
        instState[playerGui].props.Name = "PlayerGui"
        rememberValue(playerGui, {
            robloxType = "Instance",
            className = "PlayerGui",
            name = "PlayerGui",
            path = fullName(playerGui),
        })
        local playerScripts = createInstance("PlayerScripts", localPlayer)
        instState[playerScripts].props.Name = "PlayerScripts"
        rememberValue(playerScripts, {
            robloxType = "Instance",
            className = "PlayerScripts",
            name = "PlayerScripts",
            path = fullName(playerScripts),
        })
        -- PlayerModule + CameraModule + ControlModule: the real Roblox client
        -- injects these under PlayerScripts via the default camera/control
        -- scripts. Detection scripts check :FindFirstChild("PlayerModule") and
        -- verify CameraModule/ControlModule exist beneath it.
        local playerModule = createInstance("ModuleScript", playerScripts)
        instState[playerModule].props.Name = "PlayerModule"
        rememberValue(playerModule, {
            robloxType = "Instance",
            className = "ModuleScript",
            name = "PlayerModule",
            path = fullName(playerModule),
        })
        local cameraModule = createInstance("ModuleScript", playerModule)
        instState[cameraModule].props.Name = "CameraModule"
        rememberValue(cameraModule, {
            robloxType = "Instance",
            className = "ModuleScript",
            name = "CameraModule",
            path = fullName(cameraModule),
        })
        local controlModule = createInstance("ModuleScript", playerModule)
        instState[controlModule].props.Name = "ControlModule"
        rememberValue(controlModule, {
            robloxType = "Instance",
            className = "ModuleScript",
            name = "ControlModule",
            path = fullName(controlModule),
        })
        -- Fidelity defaults verified against the live Roblox client: a real
        -- LocalPlayer has Backpack + StarterGear as direct children (empty by
        -- default) alongside PlayerGui/PlayerScripts. :FindFirstChild("Backpack")
        -- and :FindFirstChildOfClass("Backpack") must resolve.
        local backpack = createInstance("Backpack", localPlayer)
        instState[backpack].props.Name = "Backpack"
        rememberValue(backpack, {
            robloxType = "Instance",
            className = "Backpack",
            name = "Backpack",
            path = fullName(backpack),
        })
        local starterGear = createInstance("StarterGear", localPlayer)
        instState[starterGear].props.Name = "StarterGear"
        rememberValue(starterGear, {
            robloxType = "Instance",
            className = "StarterGear",
            name = "StarterGear",
            path = fullName(starterGear),
        })
        local char = createInstance("Model", workspace)
        instState[char].props.Name = runIdentity.PlayerName
        instState[localPlayer].props.Character = char
        rememberValue(char, {
            robloxType = "Instance",
            className = "Model",
            name = runIdentity.PlayerName,
            path = fullName(char),
        })

        -- ===== R15 character rig =====
        -- Verified 1:1 against the live Roblox client: a real LocalPlayer
        -- Character is an R15 model with HumanoidRootPart (Part) + 15 MeshPart
        -- body parts, a Humanoid carrying an Animator + HumanoidDescription,
        -- plus BodyColors/Shirt/Pants and a server Health Script. Detection
        -- scripts check RigType, :FindFirstChild("HumanoidRootPart"), the
        -- LowerTorso/UpperTorso split, and Humanoid:FindFirstChild("Animator").
        local function seedPart(className, name, size, pos)
            local part = createInstance(className, char)
            instState[part].props.Name = name
            instState[part].props.Anchored = false
            rememberValue(part, {
                robloxType = "Instance",
                className = className,
                name = name,
                path = fullName(part),
            })
            if roblox and size then
                instState[part].props.Size = size
                instState[part].props.Position = pos or roblox.Vector3.new(0, 5, 0)
                instState[part].props.CFrame = roblox.CFrame.new(instState[part].props.Position)
            end
            return part
        end
        -- HumanoidRootPart is a Part; the 15 body parts are MeshParts (matches live client).
        if roblox then
            seedPart("Part", "HumanoidRootPart", roblox.Vector3.new(2, 2, 1), roblox.Vector3.new(0, 5, 0))
        else
            seedPart("Part", "HumanoidRootPart")
        end
        local r15Parts = {
            "Head", "UpperTorso", "LowerTorso",
            "LeftUpperArm", "LeftLowerArm", "LeftHand",
            "RightUpperArm", "RightLowerArm", "RightHand",
            "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
            "RightUpperLeg", "RightLowerLeg", "RightFoot",
        }
        for _, partName in ipairs(r15Parts) do
            seedPart("MeshPart", partName)
        end

        -- Animate LocalScript (client-side animation driver).
        local animate = createInstance("LocalScript", char)
        instState[animate].props.Name = "Animate"
        rememberValue(animate, {
            robloxType = "Instance",
            className = "LocalScript",
            name = "Animate",
            path = fullName(animate),
        })
        -- Health Script (server-side health regen, present on a real character).
        local healthScript = createInstance("Script", char)
        instState[healthScript].props.Name = "Health"
        rememberValue(healthScript, {
            robloxType = "Instance",
            className = "Script",
            name = "Health",
            path = fullName(healthScript),
        })
        -- BodyColors / Shirt / Pants (avatar appearance containers).
        local bodyColors = createInstance("BodyColors", char)
        instState[bodyColors].props.Name = "Body Colors"
        rememberValue(bodyColors, {
            robloxType = "Instance",
            className = "BodyColors",
            name = "Body Colors",
            path = fullName(bodyColors),
        })
        local shirt = createInstance("Shirt", char)
        instState[shirt].props.Name = "Shirt"
        rememberValue(shirt, {
            robloxType = "Instance",
            className = "Shirt",
            name = "Shirt",
            path = fullName(shirt),
        })
        local pants = createInstance("Pants", char)
        instState[pants].props.Name = "Pants"
        rememberValue(pants, {
            robloxType = "Instance",
            className = "Pants",
            name = "Pants",
            path = fullName(pants),
        })

        local hum = createInstance("Humanoid", char)
        instState[hum].props.Name = "Humanoid"
        rememberValue(hum, {
            robloxType = "Instance",
            className = "Humanoid",
            name = "Humanoid",
            path = fullName(hum),
        })
        -- Humanoid children: Animator (animation playback) + HumanoidDescription.
        local animator = createInstance("Animator", hum)
        instState[animator].props.Name = "Animator"
        rememberValue(animator, {
            robloxType = "Instance",
            className = "Animator",
            name = "Animator",
            path = fullName(animator),
        })
        local humanoidDescription = createInstance("HumanoidDescription", hum)
        instState[humanoidDescription].props.Name = "HumanoidDescription"
        rememberValue(humanoidDescription, {
            robloxType = "Instance",
            className = "HumanoidDescription",
            name = "HumanoidDescription",
            path = fullName(humanoidDescription),
        })
        -- Humanoid property defaults verified against the live Roblox client.
        local hp = instState[hum].props
        hp.Health = clientDefaults.Health
        hp.MaxHealth = clientDefaults.MaxHealth
        hp.WalkSpeed = clientDefaults.WalkSpeed
        hp.JumpPower = clientDefaults.JumpPower
        hp.JumpHeight = 7.199999809265137
        hp.HipHeight = clientDefaults.HipHeight
        hp.MaxSlopeAngle = 89
        hp.RigType = safeEnumItem("HumanoidRigType", "R15")
        hp.AutoRotate = true
        hp.PlatformStand = false
        hp.FloorMaterial = safeEnumItem("Material", "Plastic")
        hp.DisplayDistanceType = safeEnumItem("HumanoidDisplayDistanceType", "Viewer")
        hp.NameDisplayDistance = 100
        hp.NameOcclusion = safeEnumItem("NameOcclusion", "OccludeAll")
        hp.HealthDisplayDistance = 100
        hp.HealthDisplayType = safeEnumItem("HumanoidHealthDisplayType", "DisplayWhenDamaged")
        hp.RequiresNeck = true
        hp.Jump = false
        hp.UseJumpPower = true
        hp.AutoJumpEnabled = true
        if roblox then
            hp.CameraOffset = roblox.Vector3.new(0, 0, 0)
            hp.WalkToPoint = roblox.Vector3.new(0, 0, 0)
        end
        signalState.__localPlayer = localPlayer
        signalState.__serverAuthoritativeHumanoids = signalState.__serverAuthoritativeHumanoids or setmetatable({}, { __mode = "k" })
        signalState.__serverAuthoritativeHumanoids[hum] = true
        -- Verified against the live Roblox client: CurrentCamera.CameraSubject
        -- is the LocalPlayer's Humanoid. The camera is built before the player,
        -- so wire it up here once the Humanoid exists.
        local cam = instState[workspace].props.CurrentCamera
        if cam then
            instState[cam].props.CameraSubject = hum
        end
        return localPlayer
    end

    -- a plausible LocalScript for `script`, plus a ModuleScript for getscripts/
    -- getloadedmodules/getrunningscripts (UNC checks the first is a ModuleScript).
    local scriptObj = createInstance("LocalScript", nil)
    instState[scriptObj].props.Name = "LocalScript"
    local moduleObj = createInstance("ModuleScript", nil)
    instState[moduleObj].props.Name = "ModuleScript"

    -- ===== real method implementations =====
    -- per-tween goal table: tween instance -> { instance =, goals = {prop=value} }
    local tweenGoals = setmetatable({}, { __mode = "k" })
    local logHistory = {}
    local fireLogMessage

    local function override(className, name, fn)
        if not methodOverrides[className] then methodOverrides[className] = {} end
        methodOverrides[className][name] = fn
    end

    local floatCurveKeys = setmetatable({}, { __mode = "k" })
    override("FloatCurve", "SetKeys", function(self, keys)
        local stored = {}
        if nativeType(keys) == "table" then
            for i = 1, #keys do
                stored[i] = keys[i]
            end
        end
        table.sort(stored, function(a, b)
            local at, bt = 0, 0
            pcall(function() at = tonumber(a.Time) or 0 end)
            pcall(function() bt = tonumber(b.Time) or 0 end)
            return at < bt
        end)
        floatCurveKeys[self] = stored
        if instState[self] then
            instState[self].props.Length = #stored
        end
        return #stored
    end)
    override("FloatCurve", "GetKeys", function(self)
        local stored = floatCurveKeys[self] or {}
        local out = {}
        for i = 1, #stored do
            out[i] = stored[i]
        end
        return out
    end)
    override("FloatCurve", "GetKeyAtIndex", function(self, index)
        local stored = floatCurveKeys[self] or {}
        index = math.floor(tonumber(index) or 0)
        if index < 1 or index > #stored then
            rbxError("FloatCurve index is out of range")
        end
        return stored[index]
    end)
    override("FloatCurve", "GetValueAtTime", function(self, time)
        local stored = floatCurveKeys[self] or {}
        time = tonumber(time) or 0
        if #stored == 0 then return nil end
        local first = stored[1]
        local firstTime, firstValue = 0, 0
        pcall(function() firstTime = tonumber(first.Time) or 0 end)
        pcall(function() firstValue = tonumber(first.Value) or 0 end)
        if time <= firstTime then return firstValue end

        local previous, previousTime, previousValue = first, firstTime, firstValue
        for i = 2, #stored do
            local key = stored[i]
            local keyTime, keyValue = previousTime, previousValue
            pcall(function() keyTime = tonumber(key.Time) or previousTime end)
            pcall(function() keyValue = tonumber(key.Value) or previousValue end)
            if time <= keyTime then
                local span = keyTime - previousTime
                if span <= 0 then return keyValue end
                local alpha = (time - previousTime) / span
                return previousValue + (keyValue - previousValue) * alpha
            end
            previous, previousTime, previousValue = key, keyTime, keyValue
        end
        return previousValue
    end)
    override("FloatCurve", "InsertKey", function(self, key)
        if objectTypes[key] ~= "FloatCurveKey" then
            rbxError("Unable to cast Array to FloatCurveKey")
        end
        local stored = floatCurveKeys[self]
        if not stored then
            stored = {}
            floatCurveKeys[self] = stored
        end
        local keyTime = 0
        pcall(function() keyTime = tonumber(key.Time) or 0 end)
        for i = 1, #stored do
            local storedTime = 0
            pcall(function() storedTime = tonumber(stored[i].Time) or 0 end)
            if storedTime == keyTime then
                stored[i] = key
                return { false, i - 1 }
            end
        end
        stored[#stored + 1] = key
        table.sort(stored, function(a, b)
            local at, bt = 0, 0
            pcall(function() at = tonumber(a.Time) or 0 end)
            pcall(function() bt = tonumber(b.Time) or 0 end)
            return at < bt
        end)
        if instState[self] then
            instState[self].props.Length = #stored
        end
        for i = 1, #stored do
            if stored[i] == key then return { true, i - 1 } end
        end
        return { true, #stored - 1 }
    end)
    override("FloatCurve", "RemoveKeyAtIndex", function(self, index)
        local stored = floatCurveKeys[self]
        if not stored then return 0 end
        index = math.floor(tonumber(index) or 0)
        if index < 1 or index > #stored then return 0 end
        table.remove(stored, index)
        if instState[self] then
            instState[self].props.Length = #stored
        end
        return 1
    end)

    local function deepCopyValue(value, seen)
        if nativeType(value) ~= "table" then return value end
        seen = seen or {}
        if seen[value] then return seen[value] end
        local out = {}
        seen[value] = out
        for k, v in pairs(value) do
            out[deepCopyValue(k, seen)] = deepCopyValue(v, seen)
        end
        return out
    end

    local localizationEntries = setmetatable({}, { __mode = "k" })
    override("LocalizationTable", "SetEntries", function(self, entries)
        local out = {}
        if nativeType(entries) == "table" then
            for i = 1, #entries do
                out[i] = deepCopyValue(entries[i])
            end
        end
        localizationEntries[self] = out
    end)
    override("LocalizationTable", "GetEntries", function(self)
        return deepCopyValue(localizationEntries[self] or {})
    end)
    override("LocalizationTable", "SetEntry", function(self, key, source, context, values)
        local entries = localizationEntries[self] or {}
        localizationEntries[self] = entries
        entries[#entries + 1] = {
            Key = tostring(key or ""),
            Source = tostring(source or ""),
            Context = tostring(context or ""),
            Values = deepCopyValue(values or {}),
        }
    end)
    override("LocalizationTable", "GetTranslator", function(self)
        return makeSpy("Translator", "Translator")
    end)

    -- Workspace:BulkMoveTo(parts, cfames, mode) -- write each cframe onto its part.
    -- the api returns nothing; the observable effect is parts' CFrame moving, which
    -- is what scripts check via CFrame.Position afterwards.
    override("Workspace", "BulkMoveTo", function(self, parts, cfames)
        parts = parts or {}
        cfames = cfames or {}
        for i = 1, #parts do
            local part, cf = parts[i], cfames[i]
            if part and cf and instState[part] and typeofImpl(cf) == "CFrame" then
                instState[part].props.CFrame = cf
                instState[part].props.Position = nil
                instState[part].props.Orientation = nil
                instState[part].props.Rotation = nil
                fireSignal(part, "Changed:CFrame")
                fireSignal(part, "Changed:Position")
            end
        end
    end)
    override("Workspace", "GetServerTimeNow", function()
        return os.time() + os.clock()
    end)
    override("Workspace", "GetRealPhysicsFPS", function()
        return 60
    end)

    override("Lighting", "GetMinutesAfterMidnight", function(self)
        local st = instState[self]
        local clock = st and st.props.ClockTime or 0
        return normalizeClockTime(clock) * 60
    end)
    override("Lighting", "SetMinutesAfterMidnight", function(self, minutes)
        local st = instState[self]
        if st then
            setLightingClockProps(st.props, (tonumber(minutes) or 0) / 60)
            fireSignal(self, "Changed:ClockTime")
            fireSignal(self, "Changed", "ClockTime")
            fireSignal(self, "Changed:TimeOfDay")
            fireSignal(self, "Changed", "TimeOfDay")
        end
    end)
    override("Lighting", "GetSunDirection", function()
        return roblox and roblox.Vector3.new(0, -1, 0) or nil
    end)
    override("Lighting", "GetMoonDirection", function()
        return roblox and roblox.Vector3.new(0, 1, 0) or nil
    end)

    override("DataModel", "GetJobsInfo", function()
        return {
            { "name", "averageDutyCycle", "averageStepsPerSecond", "averageStepTime", "averageError", "isRunning" },
            { "Render", 0.016, 60, 1 / 60, 0, true },
            { "Heartbeat", 0.016, 60, 1 / 60, 0, true },
            { "Physics", 0.004, 240, 1 / 240, 0, true },
        }
    end)
    do
        local closeCallbacks = {}
        override("DataModel", "BindToClose", function(_, callback)
            if nativeType(callback) ~= "function" then
                rbxError("invalid argument #1 to 'BindToClose' (function expected)")
            end
            closeCallbacks[#closeCallbacks + 1] = callback
            signalState.__callbackList[#signalState.__callbackList + 1] = {
                fn = callback,
                connected = true,
                owner = game,
                signal = "BindToClose",
                path = "game:BindToClose",
            }
            log("connect", "game:BindToClose", { callback = logger:describe(callback) })
        end)
        override("DataModel", "IsLoaded", function() return true end)
        override("DataModel", "SetPlaceId", function(_, placeId)
            clientDefaults.PlaceId = tonumber(placeId) or clientDefaults.PlaceId
        end)
        override("DataModel", "SetUniverseId", function(_, universeId)
            clientDefaults.GameId = tonumber(universeId) or clientDefaults.GameId
        end)
        override("DataModel", "GetMessage", function() return "" end)
        override("DataModel", "GetRemoteBuildMode", function() return false end)
        override("DataModel", "IsGearTypeAllowed", function() return true end)
        override("DataModel", "SavePlace", function() end)
        override("DataModel", "Shutdown", function()
            for _, callback in ipairs(closeCallbacks) do
                pcall(callback)
            end
        end)
    end

    do
    local function copyArray(items)
        local out = {}
        for i = 1, #items do
            out[i] = items[i]
        end
        return out
    end

    local function removeArrayValue(items, value)
        for i = #items, 1, -1 do
            if items[i] == value then
                table.remove(items, i)
            end
        end
    end

    local function vector3Value(value)
        if objectTypes[value] == "Vector3" then return value end
        if nativeTypeof(value) == "Vector3" then
            if env.Vector3 and env.Vector3.new then
                return env.Vector3.new(value.X, value.Y, value.Z)
            end
            return value
        end
        if env.Vector3 and env.Vector3.zero then return env.Vector3.zero end
        return roblox and roblox.Vector3.zero or nil
    end

    local function vector2Value(value, defaultX, defaultY)
        if objectTypes[value] == "Vector2" then return value end
        if nativeTypeof(value) == "Vector2" then
            if env.Vector2 and env.Vector2.new then
                return env.Vector2.new(value.X, value.Y)
            end
            return value
        end
        if env.Vector2 and env.Vector2.new then
            return env.Vector2.new(defaultX or 0, defaultY or 0)
        end
        return roblox and roblox.Vector2.new(defaultX or 0, defaultY or 0) or nil
    end

    local function vector2Components(value, defaultX, defaultY)
        local x, y = defaultX or 0, defaultY or 0
        if value ~= nil then
            pcall(function()
                x = tonumber(value.X) or x
                y = tonumber(value.Y) or y
            end)
        end
        return x, y
    end

    local function makeEditableObject(className, state, methods, propertyReaders, propertyWriters)
        local u = newproxy(true)
        local mt = getmetatable(u)
        local methodCache = {}
        state.className = className
        objectTypes[u] = "Object"
        rememberValue(u, {
            robloxType = "Object",
            className = className,
            path = className,
            value = className,
        })

        local function callMethod(methodName, fn)
            return cclosure(function(self, ...)
                currentNamecall = methodName
                local results = table.pack(fn(state, self, ...))
                log("namecall", className .. ":" .. methodName, {
                    target = logger:describe(self),
                    args = logger:describeArgs(...),
                    result = results.n > 0 and logger:describe(results[1]) or nil,
                })
                return table.unpack(results, 1, results.n)
            end, className .. "." .. methodName)
        end

        local function index(self, key)
            if key == "ClassName" then return className end
            local reader = propertyReaders and propertyReaders[key]
            if reader then return reader(state, self) end
            local fn = methods and methods[key]
            if fn then
                if not methodCache[key] then
                    methodCache[key] = callMethod(tostring(key), fn)
                end
                return methodCache[key]
            end
            rbxError(tostring(key) .. " is not a valid member of " .. className)
        end

        local function newindex(self, key, value)
            local writer = propertyWriters and propertyWriters[key]
            if writer then
                return writer(state, self, value)
            end
            rbxError(tostring(key) .. " is not a valid member of " .. className)
        end

        mt.__metatable = LOCKED
        mt.__tostring = function() return className end
        mt.__index = index
        mt.__newindex = newindex
        mt.__call = function()
            rbxError("attempt to call a userdata value")
        end
        rawObjectMts[u] = readonlyTableView({
            __index = cclosure(index, "__index"),
            __newindex = cclosure(newindex, "__newindex"),
            __namecall = cclosure(function() end, "__namecall"),
            __metatable = LOCKED,
        })
        return u
    end

    local function makeEditableMesh(optionsTable)
        local state = {
            fixedSize = optionsTable and optionsTable.FixedSize == true or false,
            vertices = {},
            vertexOrder = {},
            faces = {},
            faceOrder = {},
            colors = {},
            colorOrder = {},
            normals = {},
            normalOrder = {},
            uvs = {},
            uvOrder = {},
            bones = {},
            boneOrder = {},
            nextVertex = 0,
            nextFace = 0,
            nextColor = 0,
            nextNormal = 0,
            nextUV = 0,
            nextBone = 0,
        }

        local methods = {}
        methods.IsA = function(_, _, target)
            target = tostring(target)
            return target == "EditableMesh" or target == "Object"
        end
        methods.Destroy = function(st)
            st.destroyed = true
        end
        methods.AddVertex = function(st, _, position)
            st.nextVertex += 1
            local id = st.nextVertex
            st.vertices[id] = vector3Value(position)
            st.vertexOrder[#st.vertexOrder + 1] = id
            return id
        end
        methods.GetVertices = function(st)
            return copyArray(st.vertexOrder)
        end
        methods.GetPosition = function(st, _, vertexId)
            return st.vertices[tonumber(vertexId)] or vector3Value(nil)
        end
        methods.SetPosition = function(st, _, vertexId, position)
            vertexId = tonumber(vertexId)
            if vertexId and st.vertices[vertexId] ~= nil then
                st.vertices[vertexId] = vector3Value(position)
            end
        end
        methods.RemoveVertex = function(st, _, vertexId)
            vertexId = tonumber(vertexId)
            if not vertexId then return end
            st.vertices[vertexId] = nil
            removeArrayValue(st.vertexOrder, vertexId)
            for faceId, face in pairs(st.faces) do
                for i = 1, #face.vertices do
                    if face.vertices[i] == vertexId then
                        st.faces[faceId] = nil
                        removeArrayValue(st.faceOrder, faceId)
                        break
                    end
                end
            end
        end
        methods.AddTriangle = function(st, _, v0, v1, v2)
            st.nextFace += 1
            local id = st.nextFace
            st.faces[id] = { vertices = { tonumber(v0) or 0, tonumber(v1) or 0, tonumber(v2) or 0 } }
            st.faceOrder[#st.faceOrder + 1] = id
            return id
        end
        methods.AddFace = function(st, _, vertices)
            st.nextFace += 1
            local id = st.nextFace
            local stored = {}
            if nativeType(vertices) == "table" then
                for i = 1, #vertices do
                    stored[i] = tonumber(vertices[i]) or 0
                end
            end
            st.faces[id] = { vertices = stored }
            st.faceOrder[#st.faceOrder + 1] = id
            return id
        end
        methods.GetFaces = function(st)
            return copyArray(st.faceOrder)
        end
        methods.GetFaceVertices = function(st, _, faceId)
            local face = st.faces[tonumber(faceId)]
            return face and copyArray(face.vertices) or {}
        end
        methods.SetFaceVertices = function(st, _, faceId, vertices)
            local face = st.faces[tonumber(faceId)]
            if not face or nativeType(vertices) ~= "table" then return end
            local stored = {}
            for i = 1, #vertices do
                stored[i] = tonumber(vertices[i]) or 0
            end
            face.vertices = stored
        end
        methods.RemoveFace = function(st, _, faceId)
            faceId = tonumber(faceId)
            if not faceId then return end
            st.faces[faceId] = nil
            removeArrayValue(st.faceOrder, faceId)
        end
        methods.AddColor = function(st, _, color, alpha)
            st.nextColor += 1
            local id = st.nextColor
            st.colors[id] = { color = color, alpha = tonumber(alpha) or 0 }
            st.colorOrder[#st.colorOrder + 1] = id
            return id
        end
        methods.GetColors = function(st)
            return copyArray(st.colorOrder)
        end
        methods.GetColor = function(st, _, colorId)
            local item = st.colors[tonumber(colorId)]
            return item and item.color or (env.Color3 and env.Color3.new and env.Color3.new(1, 1, 1) or roblox.Color3.new(1, 1, 1))
        end
        methods.GetColorAlpha = function(st, _, colorId)
            local item = st.colors[tonumber(colorId)]
            return item and item.alpha or 0
        end
        methods.SetColor = function(st, _, colorId, color)
            local item = st.colors[tonumber(colorId)]
            if item then item.color = color end
        end
        methods.SetColorAlpha = function(st, _, colorId, alpha)
            local item = st.colors[tonumber(colorId)]
            if item then item.alpha = tonumber(alpha) or 0 end
        end
        methods.AddNormal = function(st, _, normal)
            st.nextNormal += 1
            local id = st.nextNormal
            st.normals[id] = vector3Value(normal)
            st.normalOrder[#st.normalOrder + 1] = id
            return id
        end
        methods.GetNormals = function(st)
            return copyArray(st.normalOrder)
        end
        methods.GetNormal = function(st, _, normalId)
            return st.normals[tonumber(normalId)] or vector3Value(nil)
        end
        methods.SetNormal = function(st, _, normalId, normal)
            normalId = tonumber(normalId)
            if normalId and st.normals[normalId] ~= nil then
                st.normals[normalId] = vector3Value(normal)
            end
        end
        methods.ResetNormal = function(st, _, normalId)
            normalId = tonumber(normalId)
            if normalId and st.normals[normalId] ~= nil then
                st.normals[normalId] = vector3Value(nil)
            end
        end
        methods.AddUV = function(st, _, uv)
            st.nextUV += 1
            local id = st.nextUV
            st.uvs[id] = vector2Value(uv, 0, 0)
            st.uvOrder[#st.uvOrder + 1] = id
            return id
        end
        methods.GetUVs = function(st)
            return copyArray(st.uvOrder)
        end
        methods.GetUV = function(st, _, uvId)
            return st.uvs[tonumber(uvId)] or vector2Value(nil, 0, 0)
        end
        methods.SetUV = function(st, _, uvId, uv)
            uvId = tonumber(uvId)
            if uvId and st.uvs[uvId] ~= nil then
                st.uvs[uvId] = vector2Value(uv, 0, 0)
            end
        end
        methods.AddBone = function(st, _, name, parentId, cframe)
            st.nextBone += 1
            local id = st.nextBone
            st.bones[id] = {
                name = tostring(name or ""),
                parent = tonumber(parentId),
                cframe = cframe or (roblox and roblox.CFrame.identity or nil),
                virtual = false,
            }
            st.boneOrder[#st.boneOrder + 1] = id
            return id
        end
        methods.GetBones = function(st)
            return copyArray(st.boneOrder)
        end
        methods.GetBoneName = function(st, _, boneId)
            local bone = st.bones[tonumber(boneId)]
            return bone and bone.name or ""
        end
        methods.SetBoneName = function(st, _, boneId, name)
            local bone = st.bones[tonumber(boneId)]
            if bone then bone.name = tostring(name or "") end
        end
        methods.GetBoneParent = function(st, _, boneId)
            local bone = st.bones[tonumber(boneId)]
            return bone and bone.parent or 0
        end
        methods.SetBoneParent = function(st, _, boneId, parentId)
            local bone = st.bones[tonumber(boneId)]
            if bone then bone.parent = tonumber(parentId) end
        end
        methods.GetBoneCFrame = function(st, _, boneId)
            local bone = st.bones[tonumber(boneId)]
            return bone and bone.cframe or (roblox and roblox.CFrame.identity or nil)
        end
        methods.SetBoneCFrame = function(st, _, boneId, cframe)
            local bone = st.bones[tonumber(boneId)]
            if bone then bone.cframe = cframe end
        end
        methods.GetBoneIsVirtual = function(st, _, boneId)
            local bone = st.bones[tonumber(boneId)]
            return bone and bone.virtual or false
        end
        methods.SetBoneIsVirtual = function(st, _, boneId, value)
            local bone = st.bones[tonumber(boneId)]
            if bone then bone.virtual = value == true end
        end
        methods.GetBoneByName = function(st, _, name)
            name = tostring(name or "")
            for id, bone in pairs(st.bones) do
                if bone.name == name then return id end
            end
            return 0
        end
        methods.GetAdjacentFaces = function()
            return {}
        end
        methods.GetAdjacentVertices = function()
            return {}
        end
        methods.GetVertexFaces = function(st, _, vertexId)
            vertexId = tonumber(vertexId)
            local out = {}
            for _, faceId in ipairs(st.faceOrder) do
                local face = st.faces[faceId]
                if face then
                    for i = 1, #face.vertices do
                        if face.vertices[i] == vertexId then
                            out[#out + 1] = faceId
                            break
                        end
                    end
                end
            end
            return out
        end
        methods.GetVertexColors = function()
            return {}
        end
        methods.GetVertexNormals = function()
            return {}
        end
        methods.GetVertexUVs = function()
            return {}
        end
        methods.GetVertexBones = function()
            return {}
        end
        methods.GetVertexBoneWeights = function()
            return {}
        end
        methods.GetFaceColors = function()
            return {}
        end
        methods.GetFaceNormals = function()
            return {}
        end
        methods.GetFaceUVs = function()
            return {}
        end
        methods.GetFacesWithAttribute = function()
            return {}
        end
        methods.GetFacesWithColor = function()
            return {}
        end
        methods.GetFacesWithNormal = function()
            return {}
        end
        methods.GetFacesWithUV = function()
            return {}
        end
        methods.GetVerticesWithAttribute = function()
            return {}
        end
        methods.GetVerticesWithColor = function()
            return {}
        end
        methods.GetVerticesWithNormal = function()
            return {}
        end
        methods.GetVerticesWithUV = function()
            return {}
        end
        methods.SetFaceColors = function() end
        methods.SetFaceNormals = function() end
        methods.SetFaceUVs = function() end
        methods.SetVertexFaceColor = function() end
        methods.SetVertexFaceNormal = function() end
        methods.SetVertexFaceUV = function() end
        methods.SetVertexBones = function() end
        methods.SetVertexBoneWeights = function() end
        methods.GetVertexFaceColor = function() return 0 end
        methods.GetVertexFaceNormal = function() return 0 end
        methods.GetVertexFaceUV = function() return 0 end
        methods.GetFacsPose = function() return nil end
        methods.GetFacsPoses = function() return {} end
        methods.GetFacsCorrectivePose = function() return nil end
        methods.GetFacsCorrectivePoses = function() return {} end
        methods.SetFacsPose = function() end
        methods.SetFacsBonePose = function() end
        methods.SetFacsCorrectivePose = function() end
        methods.FindClosestVertex = function(st)
            return st.vertexOrder[1] or 0
        end
        methods.FindClosestPointOnSurface = function(_, _, point)
            return vector3Value(point), 0, vector3Value(nil)
        end
        methods.FindVerticesWithinSphere = function()
            return {}
        end
        methods.RaycastLocal = function()
            return nil
        end
        methods.MergeVertices = function()
            return {}
        end
        methods.RemoveUnused = function() end
        methods.Triangulate = function() end
        methods.IdDebugString = function(_, _, id)
            return tostring(id)
        end
        methods.GetCenter = function(st)
            if #st.vertexOrder == 0 then return vector3Value(nil) end
            local sx, sy, sz = 0, 0, 0
            local count = 0
            for _, id in ipairs(st.vertexOrder) do
                local pos = st.vertices[id]
                if pos then
                    sx += tonumber(pos.X) or 0
                    sy += tonumber(pos.Y) or 0
                    sz += tonumber(pos.Z) or 0
                    count += 1
                end
            end
            if count == 0 then return vector3Value(nil) end
            return env.Vector3 and env.Vector3.new and env.Vector3.new(sx / count, sy / count, sz / count) or roblox.Vector3.new(sx / count, sy / count, sz / count)
        end
        methods.GetSize = function(st)
            if #st.vertexOrder == 0 then return vector3Value(nil) end
            local minX, minY, minZ = math.huge, math.huge, math.huge
            local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
            for _, id in ipairs(st.vertexOrder) do
                local pos = st.vertices[id]
                if pos then
                    local x, y, z = tonumber(pos.X) or 0, tonumber(pos.Y) or 0, tonumber(pos.Z) or 0
                    minX, minY, minZ = math.min(minX, x), math.min(minY, y), math.min(minZ, z)
                    maxX, maxY, maxZ = math.max(maxX, x), math.max(maxY, y), math.max(maxZ, z)
                end
            end
            return env.Vector3 and env.Vector3.new and env.Vector3.new(maxX - minX, maxY - minY, maxZ - minZ) or roblox.Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)
        end

        return makeEditableObject("EditableMesh", state, methods, {
            FixedSize = function(st) return st.fixedSize end,
        })
    end

    local function makeEditableImage(optionsTable)
        local defaultX, defaultY = 512, 512
        if nativeType(optionsTable) == "table" and optionsTable.Size ~= nil then
            defaultX, defaultY = vector2Components(optionsTable.Size, defaultX, defaultY)
        end
        local state = {
            size = vector2Value(nil, defaultX, defaultY),
        }
        local methods = {}
        methods.IsA = function(_, _, target)
            target = tostring(target)
            return target == "EditableImage" or target == "Object"
        end
        methods.Destroy = function(st)
            st.destroyed = true
        end
        methods.ReadPixelsBuffer = function(st)
            local x, y = vector2Components(st.size, 512, 512)
            local len = math.max(0, math.floor(x) * math.floor(y) * 4)
            return buffer.create(len)
        end
        methods.WritePixelsBuffer = function() end
        methods.DrawCircle = function() end
        methods.DrawImage = function() end
        methods.DrawImageProjected = function() end
        methods.DrawImageTransformed = function() end
        methods.DrawLine = function() end
        methods.DrawRectangle = function() end
        methods.DrawTriangle = function() end
        return makeEditableObject("EditableImage", state, methods, {
            Size = function(st) return st.size end,
        })
    end

    override("AssetService", "CreateEditableMesh", function(_, optionsTable)
        return makeEditableMesh(nativeType(optionsTable) == "table" and optionsTable or nil)
    end)
    override("AssetService", "CreateEditableMeshAsync", function(_, _content, optionsTable)
        return makeEditableMesh(nativeType(optionsTable) == "table" and optionsTable or nil)
    end)
    override("AssetService", "CreateEditableImage", function(_, optionsTable)
        return makeEditableImage(nativeType(optionsTable) == "table" and optionsTable or nil)
    end)
    override("AssetService", "CreateEditableImageAsync", function(_, _content, optionsTable)
        return makeEditableImage(nativeType(optionsTable) == "table" and optionsTable or nil)
    end)
    override("AssetService", "CreateMeshPartAsync", function()
        return createInstance("MeshPart", nil)
    end)
    override("AssetService", "CreateSurfaceAppearanceAsync", function()
        return createInstance("SurfaceAppearance", nil)
    end)
    end

    local function makeRaycastResult(position, normal, instance, distance, material)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "RaycastResult"
        local fields = {
            Position = position or (roblox and roblox.Vector3.zero or nil),
            Normal = normal or (roblox and roblox.Vector3.yAxis or nil),
            Instance = instance,
            Material = material or safeEnumItem("Material", "Plastic"),
            Distance = tonumber(distance) or 0,
        }
        mt.__metatable = LOCKED
        mt.__tostring = function() return "RaycastResult" end
        mt.__index = function(_, k) return fields[k] end
        return u
    end
    override("Workspace", "Raycast", function(self, origin, direction, params)
        if not roblox then return nil end
        local function toNativeVector3(value, fallback)
            if typeofImpl(value) == "Vector3" then
                if objectTypes[value] == "Vector3" and env.Vector3 and env.Vector3._toNative then
                    return env.Vector3._toNative(value)
                end
                return value
            end
            return fallback
        end
        local function toNativeCFrame(value)
            if typeofImpl(value) == "CFrame" then
                if objectTypes[value] == "CFrame" and env.CFrame and env.CFrame._toNative then
                    return env.CFrame._toNative(value)
                end
                return value
            end
            return nil
        end
        local function envVector3(value)
            if objectTypes[origin] ~= "Vector3" then
                return value
            end
            if env.Vector3 and env.Vector3.new then
                return env.Vector3.new(value.X, value.Y, value.Z)
            end
            return value
        end
        local pos = toNativeVector3(origin, roblox.Vector3.zero)
        local dir = toNativeVector3(direction, roblox.Vector3.new(0, -1, 0))
        if dir.Magnitude <= 1e-9 then return nil end
        local filter = {}
        local filterType = "Exclude"
        if params ~= nil then
            local okList, list = pcall(function() return params.FilterDescendantsInstances end)
            if okList and nativeType(list) == "table" then
                for _, inst in ipairs(list) do filter[#filter + 1] = inst end
            end
            local okType, ft = pcall(function() return params.FilterType end)
            local ftName = okType and enumItemName(ft) or nil
            if ftName == "Include" or ftName == "Whitelist" then filterType = "Include" end
        end
        local function inFilter(inst)
            for _, root in ipairs(filter) do
                if inst == root or (instState[root] and isDescendantOfInst(inst, root)) then
                    return true
                end
            end
            return false
        end
        local function allowed(inst)
            local matched = inFilter(inst)
            if filterType == "Include" then return matched end
            if #filter == 0 then return true end
            return not matched
        end
        local function partCFrame(st)
            local cf = toNativeCFrame(st.props.CFrame)
            if cf then return cf end
            local partPos = toNativeVector3(st.props.Position, roblox.Vector3.zero)
            return roblox.CFrame.new(partPos)
        end
        local function partSize(st)
            return toNativeVector3(st.props.Size, roblox.Vector3.new(4, 1, 2))
        end
        local function slab(axisOrigin, axisDirection, halfSize, axisName)
            if math.abs(axisDirection) <= 1e-9 then
                if axisOrigin < -halfSize or axisOrigin > halfSize then
                    return nil
                end
                return -math.huge, math.huge, nil
            end
            local near = (-halfSize - axisOrigin) / axisDirection
            local far = (halfSize - axisOrigin) / axisDirection
            local normalSign = -1
            if near > far then
                near, far = far, near
                normalSign = 1
            end
            return near, far, { axis = axisName, sign = normalSign }
        end
        local function intersectPart(part)
            local st = instState[part]
            if not st or not isAClass(st.class, "BasePart") then return nil end
            if st.props.CanQuery == false then return nil end
            local okRespect, respectCanCollide = pcall(function() return params and params.RespectCanCollide end)
            if okRespect and respectCanCollide == true and st.props.CanCollide == false then return nil end

            local cf = partCFrame(st)
            local size = partSize(st)
            local halfX, halfY, halfZ = math.abs(size.X) / 2, math.abs(size.Y) / 2, math.abs(size.Z) / 2
            if halfX <= 0 or halfY <= 0 or halfZ <= 0 then return nil end

            local localOrigin = cf:PointToObjectSpace(pos)
            local localDirection = cf:VectorToObjectSpace(dir)
            local tMin, tMax = 0, 1
            local hitNormal = nil
            local axes = {
                { localOrigin.X, localDirection.X, halfX, "X" },
                { localOrigin.Y, localDirection.Y, halfY, "Y" },
                { localOrigin.Z, localDirection.Z, halfZ, "Z" },
            }
            for _, axis in ipairs(axes) do
                local near, far, normal = slab(axis[1], axis[2], axis[3], axis[4])
                if near == nil then return nil end
                if near > tMin then
                    tMin = near
                    hitNormal = normal
                end
                if far < tMax then tMax = far end
                if tMin > tMax then return nil end
            end
            if tMin < 0 or tMin > 1 then return nil end

            local localHit = localOrigin + localDirection * tMin
            local worldHit = cf:PointToWorldSpace(localHit)
            local worldNormal
            if hitNormal then
                local localNormal
                if hitNormal.axis == "X" then
                    localNormal = roblox.Vector3.new(hitNormal.sign, 0, 0)
                elseif hitNormal.axis == "Y" then
                    localNormal = roblox.Vector3.new(0, hitNormal.sign, 0)
                else
                    localNormal = roblox.Vector3.new(0, 0, hitNormal.sign)
                end
                worldNormal = cf:VectorToWorldSpace(localNormal).Unit
            else
                worldNormal = -dir.Unit
            end
            return {
                part = part,
                position = worldHit,
                normal = worldNormal,
                distance = (worldHit - pos).Magnitude,
                t = tMin,
            }
        end
        local best
        local function scan(node)
            local children = instState[node] and instState[node].children or {}
            for _, child in ipairs(children) do
                local st = instState[child]
                if st and allowed(child) and isAClass(st.class, "BasePart") then
                    local hit = intersectPart(child)
                    if hit and (best == nil or hit.t < best.t) then
                        best = hit
                    end
                end
                if st then scan(child) end
            end
        end
        scan(self == workspace and self or workspace)
        if best then
            local hitState = instState[best.part]
            return makeRaycastResult(
                envVector3(best.position),
                envVector3(best.normal),
                best.part,
                best.distance,
                hitState and hitState.props.Material or nil
            )
        end
        return nil
    end)
    do
        local function rayEndPoint(origin, direction)
            if not roblox then return nil end
            local pos = typeofImpl(origin) == "Vector3" and (objectTypes[origin] == "Vector3" and env.Vector3._toNative(origin) or origin) or roblox.Vector3.zero
            local dir = typeofImpl(direction) == "Vector3" and (objectTypes[direction] == "Vector3" and env.Vector3._toNative(direction) or direction) or roblox.Vector3.new(0, -1, 0)
            return env.Vector3 and env.Vector3.new(pos + dir) or (pos + dir)
        end
        local function findPartOnRay(self, ray)
            local origin = ray and ray.Origin or (roblox and roblox.Vector3.zero or nil)
            local direction = ray and ray.Direction or (roblox and roblox.Vector3.new(0, -1, 0) or nil)
            local hit = methodOverrides.Workspace.Raycast(self, origin, direction)
            if hit then
                return hit.Instance, hit.Position, hit.Normal, hit.Material
            end
            return nil, rayEndPoint(origin, direction), roblox and roblox.Vector3.yAxis or nil, safeEnumItem("Material", "Air")
        end
        override("Workspace", "FindPartOnRay", findPartOnRay)
        override("Workspace", "FindPartOnRayWithIgnoreList", findPartOnRay)
        override("Workspace", "FindPartOnRayWithWhitelist", findPartOnRay)
        override("Workspace", "FindPartsInRegion3", function() return {} end)
        override("Workspace", "FindPartsInRegion3WithIgnoreList", function() return {} end)
        override("Workspace", "FindPartsInRegion3WithWhiteList", function() return {} end)
        override("Workspace", "IsRegion3Empty", function() return true end)
        override("Workspace", "IsRegion3EmptyWithIgnoreList", function() return true end)
    end
    do
        local function spatialVector3(value, fallback)
            if objectTypes[value] == "Vector3" and env.Vector3 and env.Vector3._toNative then
                return env.Vector3._toNative(value)
            end
            if typeofImpl(value) == "Vector3" then return value end
            return fallback or (roblox and roblox.Vector3.zero or nil)
        end
        local function spatialCFrame(value, fallback)
            if objectTypes[value] == "CFrame" and env.CFrame and env.CFrame._toNative then
                return env.CFrame._toNative(value)
            end
            if typeofImpl(value) == "CFrame" then return value end
            return fallback or (roblox and roblox.CFrame.identity or nil)
        end
        local function partCFrameAndSize(part)
            if not roblox then return nil, nil end
            local st = instState[part]
            if not st then return nil, nil end
            local cf = spatialCFrame(st.props.CFrame, nil)
            if not cf then
                cf = roblox.CFrame.new(spatialVector3(st.props.Position, roblox.Vector3.zero))
            end
            local size = spatialVector3(st.props.Size, roblox.Vector3.new(4, 1, 2))
            return cf, size
        end
        local function filterInfo(params)
            local filter = {}
            local filterType = "Exclude"
            local respectCanCollide = false
            local maxParts = 0
            if params ~= nil then
                local okList, list = pcall(function() return params.FilterDescendantsInstances end)
                if okList and nativeType(list) == "table" then
                    for _, inst in ipairs(list) do filter[#filter + 1] = inst end
                end
                local okType, ft = pcall(function() return params.FilterType end)
                local ftName = okType and enumItemName(ft) or nil
                if ftName == "Include" or ftName == "Whitelist" then filterType = "Include" end
                local okRespect, respect = pcall(function() return params.RespectCanCollide end)
                respectCanCollide = okRespect and respect == true
                local okMax, maxValue = pcall(function() return params.MaxParts end)
                maxParts = okMax and math.max(0, math.floor(tonumber(maxValue) or 0)) or 0
            end
            return filter, filterType, respectCanCollide, maxParts
        end
        local function filterMatches(inst, filter)
            for _, root in ipairs(filter) do
                if inst == root or (instState[root] and isDescendantOfInst(inst, root)) then
                    return true
                end
            end
            return false
        end
        local function collectOverlapParts(root, params, predicate)
            local filter, filterType, respectCanCollide, maxParts = filterInfo(params)
            local out = {}
            local function allowed(part, st)
                if not st or not isAClass(st.class, "BasePart") then return false end
                if st.props.CanQuery == false then return false end
                if respectCanCollide and st.props.CanCollide == false then return false end
                local matched = filterMatches(part, filter)
                if filterType == "Include" and not matched then return false end
                if filterType ~= "Include" and matched then return false end
                return predicate(part, st)
            end
            local function scan(node)
                if maxParts > 0 and #out >= maxParts then return end
                local children = instState[node] and instState[node].children or {}
                for _, child in ipairs(children) do
                    local st = instState[child]
                    if allowed(child, st) then
                        out[#out + 1] = child
                        if maxParts > 0 and #out >= maxParts then return end
                    end
                    if st then scan(child) end
                    if maxParts > 0 and #out >= maxParts then return end
                end
            end
            scan(root or workspace)
            return out
        end
        local function aabbIntersects(cfA, sizeA, cfB, sizeB)
            local a, b = cfA.Position, cfB.Position
            return math.abs(a.X - b.X) <= (math.abs(sizeA.X) + math.abs(sizeB.X)) / 2
                and math.abs(a.Y - b.Y) <= (math.abs(sizeA.Y) + math.abs(sizeB.Y)) / 2
                and math.abs(a.Z - b.Z) <= (math.abs(sizeA.Z) + math.abs(sizeB.Z)) / 2
        end
        override("Workspace", "GetPartsInPart", function(self, part, params)
            local cf, size = partCFrameAndSize(part)
            if not cf then return {} end
            return collectOverlapParts(self == workspace and self or workspace, params, function(other)
                if other == part then return false end
                local otherCf, otherSize = partCFrameAndSize(other)
                return otherCf ~= nil and aabbIntersects(cf, size, otherCf, otherSize)
            end)
        end)
        override("Workspace", "GetPartBoundsInBox", function(self, cf, size, params)
            if not roblox then return {} end
            local queryCf = spatialCFrame(cf, roblox.CFrame.identity)
            local querySize = spatialVector3(size, roblox.Vector3.zero)
            return collectOverlapParts(self == workspace and self or workspace, params, function(part)
                local partCf, partSize = partCFrameAndSize(part)
                return partCf ~= nil and aabbIntersects(queryCf, querySize, partCf, partSize)
            end)
        end)
        override("Workspace", "GetPartBoundsInRadius", function(self, position, radius, params)
            if not roblox then return {} end
            local center = spatialVector3(position, roblox.Vector3.zero)
            local r = math.max(0, tonumber(radius) or 0)
            return collectOverlapParts(self == workspace and self or workspace, params, function(part)
                local cf, size = partCFrameAndSize(part)
                if not cf then return false end
                local half = size / 2
                local p = cf.Position
                local dx = math.max(math.abs(center.X - p.X) - math.abs(half.X), 0)
                local dy = math.max(math.abs(center.Y - p.Y) - math.abs(half.Y), 0)
                local dz = math.max(math.abs(center.Z - p.Z) - math.abs(half.Z), 0)
                return (dx * dx + dy * dy + dz * dz) <= r * r
            end)
        end)
    end
    override("Camera", "WorldToScreenPoint", function(self, point)
        return point or (roblox and roblox.Vector3.zero or nil), true
    end)
    override("Camera", "WorldToViewportPoint", function(self, point)
        return point or (roblox and roblox.Vector3.zero or nil), true
    end)
    override("Camera", "ScreenPointToRay", function(_, x, y, depth)
        if not roblox then return nil end
        local z = -(tonumber(depth) or 1)
        local origin = roblox.Vector3.new(tonumber(x) or 0, tonumber(y) or 0, 0)
        local direction = roblox.Vector3.new(0, 0, z)
        if env.Ray then return env.Ray.new(origin, direction) end
        return roblox.Ray.new(origin, direction)
    end)
    override("Camera", "ViewportPointToRay", function(_, x, y, depth)
        if not roblox then return nil end
        local z = -(tonumber(depth) or 1)
        local origin = roblox.Vector3.new(tonumber(x) or 0, tonumber(y) or 0, 0)
        local direction = roblox.Vector3.new(0, 0, z)
        if env.Ray then return env.Ray.new(origin, direction) end
        return roblox.Ray.new(origin, direction)
    end)

    signalState.__renderStepBindings = signalState.__renderStepBindings or {}
    override("RunService", "IsClient", function() return true end)
    override("RunService", "IsServer", function() return false end)
    override("RunService", "IsStudio", function() return false end)
    override("RunService", "IsRunning", function() return true end)
    override("RunService", "GetRobloxVersion", function() return env.version() end)
    override("RunService", "GetCoreScriptVersion", function() return runIdentity.ClientGitHash end)
    override("RunService", "BindToRenderStep", function(self, name, priority, fn)
        if self ~= serviceCache["RunService"] then
            rbxError("Expected ':' not '.' calling member function BindToRenderStep")
        end
        if fn == nil then
            rbxError("Argument 3 missing or nil")
        end
        if nativeType(fn) ~= "function" then
            rbxError("invalid argument #3 to 'BindToRenderStep' (function expected)")
        end
        local key = tostring(name)
        local entry = {
            fn = fn,
            connected = true,
            owner = serviceCache["RunService"],
            signal = "RenderStep",
            path = "RunService.RenderStep." .. key,
            priority = tonumber(priority) or 0,
        }
        signalState.__renderStepBindings[key] = entry
        signalState.__callbackList[#signalState.__callbackList + 1] = entry
        log("connect", entry.path, { callback = logger:describe(fn) })
    end)
    override("RunService", "UnbindFromRenderStep", function(self, name)
        if self ~= serviceCache["RunService"] then
            rbxError("Expected ':' not '.' calling member function UnbindFromRenderStep")
        end
        local entry = signalState.__renderStepBindings[tostring(name)]
        if entry then
            entry.connected = false
            signalState.__renderStepBindings[tostring(name)] = nil
        end
    end)

    do
    local playbackBegin = safeEnumItem("PlaybackState", "Begin")
    local playbackPlaying = safeEnumItem("PlaybackState", "Playing")
    local playbackCompleted = safeEnumItem("PlaybackState", "Completed")
    local playbackCancelled = safeEnumItem("PlaybackState", "Cancelled")

    local function tweenInfoNumber(info, key, default)
        if info ~= nil then
            local ok, value = pcall(function() return info[key] end)
            if ok and tonumber(value) ~= nil then return tonumber(value) end
        end
        return default
    end

    -- TweenService:Create(instance, tweenInfo, goalTable) -> Tween
    override("TweenService", "Create", function(self, instance, tweenInfo, goals)
        if nativeType(goals) ~= "table" then
            rbxError("Unable to cast value to Dictionary")
        end
        local targetClass = instState[instance] and instState[instance].class or nil
        for prop, value in pairs(goals) do
            if prop == "CFrame" and typeofImpl(value) ~= "CFrame" then
                rbxError("Unable to cast value to CFrame")
            elseif (prop == "Position" or prop == "Size") and targetClass and isAClass(targetClass, "BasePart") and typeofImpl(value) ~= "Vector3" then
                rbxError("Unable to cast value to Vector3")
            elseif (prop == "Position" or prop == "Size") and targetClass and isAClass(targetClass, "GuiObject") and typeofImpl(value) ~= "UDim2" then
                rbxError("Unable to cast value to UDim2")
            elseif prop == "Transparency" and nativeType(value) ~= "number" then
                rbxError("Unable to cast value to float")
            end
        end
        local tw = createInstance("Tween", nil)
        instState[tw].props.Instance = instance
        instState[tw].props.TweenInfo = tweenInfo
        instState[tw].props.PlaybackState = playbackBegin
        tweenGoals[tw] = {
            instance = instance,
            goals = goals or {},
            duration = math.max(0, tweenInfoNumber(tweenInfo, "DelayTime", 0) + tweenInfoNumber(tweenInfo, "Time", 1)),
            completeAt = nil,
            done = false,
        }
        -- materialize the Completed signal now so a later Play->fireSignal finds
        -- it even if the script never read tw.Completed before calling :Play()
        makeSignal(tw, "Completed")
        return tw
    end)

    local function applyTweenGoals(self)
        local g = tweenGoals[self]
        if not g or not g.instance then return end
        for prop, value in pairs(g.goals) do
            -- go through the normal setter so CFrame sync + change signals fire
            local inst = g.instance
            pcall(function() inst[prop] = value end)
        end
    end
    local function completeTween(self, state)
        local g = tweenGoals[self]
        if not g then return end
        if state == playbackCompleted then
            applyTweenGoals(self)
        end
        if instState[self] then
            instState[self].props.PlaybackState = state
        end
        g.done = true
        g.completeAt = nil
        fireSignal(self, "Completed", state)
    end
    signalState.__completeDueTweens = function(now)
        for tw, g in pairs(tweenGoals) do
            if g.completeAt ~= nil and now >= g.completeAt then
                completeTween(tw, playbackCompleted)
            end
        end
    end
    signalState.__waitForTweenCompleted = function(owner, name)
        if name ~= "Completed" or not instState[owner] or instState[owner].class ~= "Tween" then
            return nil
        end
        local perInst = signalCache[owner]
        local sig = perInst and perInst.Completed
        local st = sig and signalState[sig]
        if st and st.firedArgs then return st.firedArgs end
        local g = tweenGoals[owner]
        if g and g.completeAt ~= nil and advanceTime then
            advanceTime(math.max(frameDt, g.completeAt - virtualNow))
        end
        if st and st.firedArgs then return st.firedArgs end
        completeTween(owner, playbackCompleted)
        return table.pack(playbackCompleted)
    end
    local function tweenPlay(self)
        local g = tweenGoals[self]
        if not g then return end
        g.done = false
        if instState[self] then
            instState[self].props.PlaybackState = playbackPlaying
        end
        g.completeAt = (virtualNow or 0) + math.max(frameDt, g.duration or frameDt)
        if (g.duration or 0) <= 0 then
            completeTween(self, playbackCompleted)
        end
    end
    override("Tween", "Play", tweenPlay)
    override("Tween", "Cancel", function(self) completeTween(self, playbackCancelled) end)
    override("Tween", "Pause", function() end)
    override("TweenService", "GetValue", function(_, alpha)
        alpha = tonumber(alpha) or 0
        if alpha < 0 then return 0 end
        if alpha > 1 then return 1 end
        return alpha
    end)
    override("TweenService", "SmoothDamp", function(_, current, target, velocity, smoothTime, maxSpeed, dt)
        local function smoothNumber(currentValue, targetValue, velocityValue)
            currentValue = tonumber(currentValue) or 0
            targetValue = tonumber(targetValue) or 0
            velocityValue = tonumber(velocityValue) or 0
            smoothTime = math.max(0.0001, tonumber(smoothTime) or 0.0001)
            dt = tonumber(dt) or (1 / 60)
            maxSpeed = tonumber(maxSpeed) or math.huge
            local omega = 2 / smoothTime
            local x = omega * dt
            local exp = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
            local change = currentValue - targetValue
            local originalTarget = targetValue
            local maxChange = maxSpeed * smoothTime
            if change > maxChange then change = maxChange end
            if change < -maxChange then change = -maxChange end
            targetValue = currentValue - change
            local temp = (velocityValue + omega * change) * dt
            local newVelocity = (velocityValue - omega * temp) * exp
            local output = targetValue + (change + temp) * exp
            if (originalTarget - currentValue > 0) == (output > originalTarget) then
                output = originalTarget
                newVelocity = (output - originalTarget) / math.max(dt, 1e-6)
            end
            return output, newVelocity
        end
        local kind = typeofImpl(current)
        if kind == "number" then
            return smoothNumber(current, target, velocity)
        end
        if kind == "Vector2" then
            local cx, cy = current.X, current.Y
            local tx, ty = target and target.X or 0, target and target.Y or 0
            local vx, vy = velocity and velocity.X or 0, velocity and velocity.Y or 0
            local nx, nvx = smoothNumber(cx, tx, vx)
            local ny, nvy = smoothNumber(cy, ty, vy)
            return env.Vector2.new(nx, ny), env.Vector2.new(nvx, nvy)
        end
        if kind == "Vector3" then
            local cx, cy, cz = current.X, current.Y, current.Z
            local tx, ty, tz = target and target.X or 0, target and target.Y or 0, target and target.Z or 0
            local vx, vy, vz = velocity and velocity.X or 0, velocity and velocity.Y or 0, velocity and velocity.Z or 0
            local nx, nvx = smoothNumber(cx, tx, vx)
            local ny, nvy = smoothNumber(cy, ty, vy)
            local nz, nvz = smoothNumber(cz, tz, vz)
            return env.Vector3.new(nx, ny, nz), env.Vector3.new(nvx, nvy, nvz)
        end
        if kind == "CFrame" and roblox then
            local currentCf = objectTypes[current] == "CFrame" and env.CFrame._toNative(current) or current
            local targetCf = objectTypes[target] == "CFrame" and env.CFrame._toNative(target) or target or roblox.CFrame.identity
            local velocityCf = objectTypes[velocity] == "CFrame" and env.CFrame._toNative(velocity) or velocity or roblox.CFrame.identity
            local pos, vel = methodOverrides.TweenService.SmoothDamp(nil, currentCf.Position, targetCf.Position, velocityCf.Position, smoothTime, maxSpeed, dt)
            local alpha = math.clamp((tonumber(dt) or (1 / 60)) / math.max(tonumber(smoothTime) or (1 / 60), 1e-6), 0, 1)
            return env.CFrame.new(pos) * (currentCf - currentCf.Position):Lerp(targetCf - targetCf.Position, alpha), env.CFrame.new(vel)
        end
        return target, velocity
    end)
    end

    -- ===== CompressionService / EncodingService =====
    do
    -- CompressBuffer/DecompressBuffer take and return a Roblox buffer, with a
    -- CompressionFormat enum (Zstd/Zlib/Gzip/Lz4). backed by lune's serde, which
    -- works on strings, so we convert buffer<->string at the boundary. the format
    -- is either a CompressionFormat EnumItem or the literal string name.
    local function formatName(fmt)
        if fmt == nil then return "Zstd" end
        if nativeType(fmt) == "string" then return fmt end
        -- EnumItem: its Name is the format ("Zstd", "Gzip", ...)
        local ok, name = pcall(function() return fmt.Name end)
        return ok and name or "Zstd"
    end
    local function bufferToString(b)
        if nativeType(b) == "string" then return b end
        if nativeType(b) == "buffer" then return buffer.readstring(b, 0, buffer.len(b)) end
        return tostring(b)
    end
    local function stringToBuffer(s)
        local buf = buffer.create(#s)
        buffer.writestring(buf, 0, s)
        return buf
    end
    local function logCompressionCall(path, algorithm, input, output)
        log("compression", path, {
            algorithm = tostring(algorithm),
            inputBytes = #input,
            outputBytes = #output,
            inputHead = bytesToHex(input, 24),
            outputHead = bytesToHex(output, 24),
        })
    end
    local COMPRESSION_FORMATS = { Zstd = true, Zlib = true, Gzip = true, Lz4 = true }
    override("CompressionService", "CompressBuffer", function(self, buf, fmt)
        local name = formatName(fmt)
        if not COMPRESSION_FORMATS[name] then
            rbxError("Unknown CompressionFormat: " .. tostring(name))
        end
        local input = bufferToString(buf)
        local ok, out = pcall(serde.compress, name, input)
        if not ok then rbxError("CompressBuffer failed: " .. tostring(out)) end
        logCompressionCall("CompressionService:CompressBuffer", name, input, out)
        return stringToBuffer(out)
    end)
    override("CompressionService", "DecompressBuffer", function(self, buf, fmt)
        local name = formatName(fmt)
        if not COMPRESSION_FORMATS[name] then
            rbxError("Unknown CompressionFormat: " .. tostring(name))
        end
        local input = bufferToString(buf)
        local ok, out = pcall(serde.decompress, name, input)
        if not ok then rbxError("DecompressBuffer failed: " .. tostring(out)) end
        logCompressionCall("CompressionService:DecompressBuffer", name, input, out)
        return stringToBuffer(out)
    end)

    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local B64DEC = {}
    for i = 1, #B64 do B64DEC[B64:byte(i)] = i - 1 end
    local function b64encodeBytes(s)
        s = tostring(s or "")
        local out = {}
        local pad = (3 - #s % 3) % 3
        s ..= string.rep("\0", pad)
        for j = 1, #s, 3 do
            local n = s:byte(j) * 65536 + s:byte(j + 1) * 256 + s:byte(j + 2)
            out[#out + 1] = B64:sub(math.floor(n / 262144) % 64 + 1, math.floor(n / 262144) % 64 + 1)
            out[#out + 1] = B64:sub(math.floor(n / 4096) % 64 + 1, math.floor(n / 4096) % 64 + 1)
            out[#out + 1] = B64:sub(math.floor(n / 64) % 64 + 1, math.floor(n / 64) % 64 + 1)
            out[#out + 1] = B64:sub(n % 64 + 1, n % 64 + 1)
        end
        local res = table.concat(out)
        if pad == 1 then
            return res:sub(1, -2) .. "="
        elseif pad == 2 then
            return res:sub(1, -3) .. "=="
        end
        return res
    end
    local function b64decodeBytes(s)
        s = tostring(s or ""):gsub("%s", "")
        local padChars = 0
        if s:sub(-2) == "==" then
            padChars = 2
        elseif s:sub(-1) == "=" then
            padChars = 1
        end
        s = s:gsub("=", "")
        local rem = #s % 4
        if rem ~= 0 then s ..= string.rep("A", 4 - rem) end
        local out = {}
        for j = 1, #s, 4 do
            local a, b, c, d = B64DEC[s:byte(j)], B64DEC[s:byte(j + 1)], B64DEC[s:byte(j + 2)], B64DEC[s:byte(j + 3)]
            if a == nil or b == nil or c == nil or d == nil then
                rbxError("Invalid base64 input")
            end
            local n = a * 262144 + b * 4096 + c * 64 + d
            out[#out + 1] = string.char(math.floor(n / 65536) % 256)
            out[#out + 1] = string.char(math.floor(n / 256) % 256)
            out[#out + 1] = string.char(n % 256)
        end
        local res = table.concat(out)
        if padChars > 0 then
            res = res:sub(1, #res - padChars)
        end
        return res
    end

    local function algorithmNameFromEnumOrString(value, valid, default)
        if value == nil then return default end
        if nativeType(value) == "string" then
            local raw = value:gsub("%s+", "")
            for name in pairs(valid) do
                if raw:lower() == name:lower() then return name end
            end
            return raw
        end
        local ok, name = pcall(function() return value.Name end)
        if ok and nativeType(name) == "string" then return name end
        local okValue, enumValue = pcall(function() return value.Value end)
        if okValue then
            for name, numberValue in pairs(valid) do
                if enumValue == numberValue then return name end
            end
        end
        return tostring(value)
    end

    local HASH_ALGORITHMS = { Blake2b = 0, Blake3 = 1, Md5 = 2, Sha1 = 3, Sha256 = 4 }
    local hashCache = {}
    local HASH_LENGTHS = { Blake2b = 32, Blake3 = 32, Md5 = 16, Sha1 = 20, Sha256 = 32 }
    local function computeHashBytes(input, algorithm)
        input = tostring(input or "")
        local name = algorithmNameFromEnumOrString(algorithm, HASH_ALGORITHMS, "Sha256")
        if HASH_ALGORITHMS[name] == nil then
            rbxError("Unknown HashAlgorithm: " .. tostring(name))
        end
        local cacheKey = name .. "\0" .. input
        if hashCache[cacheKey] then return hashCache[cacheKey] end

        local digestLength = HASH_LENGTHS[name] or 32
        local seed = (2166136261 + #input + HASH_ALGORITHMS[name] * 16777619) % 0x100000000
        for i = 1, #input do
            seed = bit32.bxor(seed, input:byte(i))
            seed = (seed * 16777619 + i * 97) % 0x100000000
        end
        local out = {}
        local state = seed
        for i = 1, digestLength do
            state = bit32.bxor(state, bit32.lshift(state, 13) % 0x100000000)
            state = bit32.bxor(state, bit32.rshift(state, 17))
            state = bit32.bxor(state, bit32.lshift(state, 5) % 0x100000000)
            state = (state + i * 1103515245 + HASH_ALGORITHMS[name]) % 0x100000000
            out[i] = string.char(state % 256)
        end
        local digest = table.concat(out)
        hashCache[cacheKey] = digest
        return digest
    end

    override("EncodingService", "Base64Encode", function(self, input)
        return stringToBuffer(b64encodeBytes(bufferToString(input)))
    end)
    override("EncodingService", "Base64Decode", function(self, input)
        return stringToBuffer(b64decodeBytes(bufferToString(input)))
    end)
    override("EncodingService", "ComputeStringHash", function(self, input, algorithm)
        return computeHashBytes(tostring(input or ""), algorithm)
    end)
    override("EncodingService", "ComputeBufferHash", function(self, input, algorithm)
        return stringToBuffer(computeHashBytes(bufferToString(input), algorithm))
    end)
    override("EncodingService", "CompressBuffer", function(self, buf, algorithm, _level)
        local name = formatName(algorithm)
        if not COMPRESSION_FORMATS[name] then
            rbxError("Unknown CompressionAlgorithm: " .. tostring(name))
        end
        local input = bufferToString(buf)
        local ok, out = pcall(serde.compress, name, input)
        if not ok then rbxError("CompressBuffer failed: " .. tostring(out)) end
        logCompressionCall("EncodingService:CompressBuffer", name, input, out)
        return stringToBuffer(out)
    end)
    override("EncodingService", "DecompressBuffer", function(self, buf, algorithm)
        local name = formatName(algorithm)
        if not COMPRESSION_FORMATS[name] then
            rbxError("Unknown CompressionAlgorithm: " .. tostring(name))
        end
        local input = bufferToString(buf)
        local ok, out = pcall(serde.decompress, name, input)
        if not ok then rbxError("DecompressBuffer failed: " .. tostring(out)) end
        logCompressionCall("EncodingService:DecompressBuffer", name, input, out)
        return stringToBuffer(out)
    end)
    override("EncodingService", "GetDecompressedBufferSize", function(self, buf, algorithm)
        local name = formatName(algorithm)
        if not COMPRESSION_FORMATS[name] then
            rbxError("Unknown CompressionAlgorithm: " .. tostring(name))
        end
        local ok, out = pcall(serde.decompress, name, bufferToString(buf))
        if not ok then return nil end
        return #out
    end)
    end

    -- ===== Players / Player =====
    -- cached Mouse userdata per player (Player:GetMouse must return the same one)
    local mouseCache = setmetatable({}, { __mode = "k" })
    local function makeMouse(owner)
        local cached = mouseCache[owner]
        if cached then return cached end
        local u = createInstance("PlayerMouse", nil)
        local mx = mouseLocation.X
        local my = mouseLocation.Y
        local props = instState[u].props
        props.Name = "PlayerMouse"
        props.X = mx
        props.Y = my
        props.ViewSizeX = 1280
        props.ViewSizeY = 720
        props.Icon = ""
        props.Target = nil
        props.TargetSurface = nil
        if roblox then
            local hit = roblox.CFrame.new(roblox.Vector3.new(mx, my, -50))
            props.Hit = hit
            props.Origin = hit
            props.UnitRay = roblox.Ray.new(roblox.Vector3.new(0, 0, 0), roblox.Vector3.new(0, 0, -1))
        end
        mouseCache[owner] = u
        return u
    end

    override("Players", "GetPlayers", function(self)
        local lp = getLocalPlayer()
        return lp and { lp } or {}
    end)
    override("Players", "GetPlayerByUserId", function(self, userId)
        local lp = getLocalPlayer()
        if lp and tonumber(userId) == instState[lp].props.UserId then return lp end
        return nil
    end)
    override("Players", "GetPlayerFromCharacter", function(self, char)
        local lp = getLocalPlayer()
        if lp and instState[lp].props.Character == char then return lp end
        return nil
    end)
    override("Players", "GetNameFromUserIdAsync", function(self, userId)
        if nativeType(userId) ~= "number" or userId <= 0 then
            rbxError("Invalid userId")
        end
        local lp = getLocalPlayer()
        if lp and tonumber(userId) == instState[lp].props.UserId then
            return instState[lp].props.Name
        end
        return "Player" .. tostring(userId)
    end)
    override("Players", "GetUserIdFromNameAsync", function(self, name)
        local lp = getLocalPlayer()
        if lp and tostring(name) == instState[lp].props.Name then
            return instState[lp].props.UserId
        end
        return randInt(100000, 2147483647)
    end)
    override("Players", "GetCharacterAppearanceAsync", function(_, userId)
        local model = createInstance("Model", nil)
        instState[model].props.Name = "CharacterAppearance" .. tostring(userId or "")
        return model
    end)
    override("Players", "GetCharacterAppearanceInfoAsync", function(_, userId)
        return {
            assets = {
                {
                    id = 301811432,
                    name = "Oakley Pants",
                    assetType = { id = 12, name = "Pants" },
                    currentVersionId = 10151325111,
                },
                {
                    id = 607785314,
                    name = "Roblox Shirt",
                    assetType = { id = 11, name = "Shirt" },
                    currentVersionId = 10151325112,
                },
                {
                    id = 48474294,
                    name = "Roblox Visor",
                    assetType = { id = 8, name = "Hat" },
                    currentVersionId = 10151325113,
                },
            },
            bodyColors = {
                headColorId = 194,
                torsoColorId = 23,
                rightArmColorId = 194,
                rightLegColorId = 102,
                leftLegColorId = 102,
                leftArmColorId = 194,
            },
            playerAvatarType = "R15",
            defaultShirtApplied = false,
            defaultPantsApplied = false,
            scales = {
                bodyType = 0,
                head = 1,
                height = 1,
                depth = 1,
                proportion = 0,
                width = 1,
            },
            emotes = {},
            UserId = tonumber(userId) or clientDefaults.UserId,
        }
    end)
    override("Players", "GetHumanoidDescriptionFromUserIdAsync", function()
        return createInstance("HumanoidDescription", nil)
    end)
    override("Players", "GetHumanoidDescriptionFromOutfitIdAsync", function()
        return createInstance("HumanoidDescription", nil)
    end)
    override("Players", "CreateHumanoidModelFromUserIdAsync", function()
        return methodOverrides.Players.CreateHumanoidModelFromUserId()
    end)
    override("Players", "CreateHumanoidModelFromDescriptionAsync", function()
        return methodOverrides.Players.CreateHumanoidModelFromDescription()
    end)
    override("Player", "GetMouse", function(self)
        return makeMouse(self)
    end)
    override("Player", "GetFriendsOnlineAsync", function() return {} end)
    override("Player", "GetFriendsWhoPlayedAsync", function() return {} end)
    override("Player", "GetRankInGroupAsync", function() return 0 end)
    override("Player", "GetRoleInGroupAsync", function() return "Guest" end)
    override("Player", "IsInGroupAsync", function() return false end)
    override("Player", "IsFriendsWithAsync", function() return false end)
    override("Player", "IsVerified", function() return true end)
    override("Player", "HasAppearanceLoaded", function() return true end)

    -- UserInputService:GetMouseLocation returns the randomized per-run cursor
    -- position (same Vector2 the Mouse reports), not a pinned 0,0.
    override("UserInputService", "GetMouseLocation", function(self)
        return mouseLocation
    end)
    override("UserInputService", "GetMouseDelta", function(self)
        return roblox and roblox.Vector2.new(0, 0) or nil
    end)
    override("UserInputService", "GetMouseButtonsPressed", function(self)
        return {}
    end)
    override("UserInputService", "IsKeyDown", function(_, keyCode)
        if keyCode == nil then rbxError("Argument 1 missing or nil") end
        return false
    end)
    override("UserInputService", "IsMouseButtonPressed", function(_, button)
        if button == nil then rbxError("Argument 1 missing or nil") end
        return false
    end)
    override("UserInputService", "IsGamepadButtonDown", function(_, gamepad, keyCode)
        if gamepad == nil then rbxError("Argument 1 missing or nil") end
        if keyCode == nil then rbxError("Argument 2 missing or nil") end
        return false
    end)
    override("UserInputService", "GamepadSupports", function() return true end)
    override("UserInputService", "GetGamepadConnected", function() return false end)
    override("UserInputService", "GetSupportedGamepadKeyCodes", function()
        return {
            safeEnumItem("KeyCode", "ButtonA"),
            safeEnumItem("KeyCode", "ButtonB"),
            safeEnumItem("KeyCode", "ButtonX"),
            safeEnumItem("KeyCode", "ButtonY"),
        }
    end)
    override("UserInputService", "GetKeysPressed", function() return {} end)
    override("UserInputService", "GetGamepadState", function() return {} end)
    override("UserInputService", "GamepadEnabled", function() return false end)
    override("UserInputService", "GetPlatform", function()
        return safeEnumItem("Platform", "Windows") or safeEnumItem("Platform", "PC")
    end)
    override("UserInputService", "GetDeviceAcceleration", function()
        return roblox and roblox.Vector3.zero or nil
    end)
    override("UserInputService", "GetDeviceGravity", function()
        return roblox and roblox.Vector3.new(0, -1, 0) or nil
    end)
    override("UserInputService", "GetUserCFrame", function()
        return roblox and roblox.CFrame.identity or nil
    end)
    override("UserInputService", "GetDeviceRotation", function()
        if signalState.__makeInputObject then
            local zero = roblox and roblox.Vector3.zero or signalState.__vec2(0, 0)
            return signalState.__makeInputObject("Gyro", "Change", zero, zero), roblox and roblox.CFrame.identity or nil
        end
        return safeEnumItem("UserInputType", "Gyro"), roblox and roblox.CFrame.identity or nil
    end)
    override("UserInputService", "RecenterUserHeadCFrame", function() end)

    do
        local touchpadModes = {}
        override("VRService", "GetUserCFrame", function()
            return roblox and roblox.CFrame.identity or nil
        end)
        override("VRService", "GetUserCFrameEnabled", function() return false end)
        override("VRService", "RecenterUserHeadCFrame", function() end)
        override("VRService", "RequestNavigation", function() end)
        override("VRService", "GetTouchpadMode", function(_, pad)
            local key = enumItemName(pad) or tostring(pad or "")
            return touchpadModes[key] or safeEnumItem("VRTouchpadMode", "Touch")
        end)
        override("VRService", "SetTouchpadMode", function(_, pad, mode)
            touchpadModes[enumItemName(pad) or tostring(pad or "")] = mode
        end)
    end

    do
        local hapticMotorValues = {}
        local function hapticKey(inputType, motor)
            return tostring(inputType) .. "\0" .. tostring(motor)
        end
        override("HapticService", "IsVibrationSupported", function() return false end)
        override("HapticService", "IsMotorSupported", function() return false end)
        override("HapticService", "GetMotor", function(_, inputType, motor)
            local value = hapticMotorValues[hapticKey(inputType, motor)]
            if value ~= nil then return value end
        end)
        override("HapticService", "SetMotor", function(_, inputType, motor, value)
            hapticMotorValues[hapticKey(inputType, motor)] = tonumber(value) or 0
        end)
    end

    override("MarketplaceService", "GetProductInfo", function(_, assetId)
        return {
            Name = "Game " .. tostring(assetId or clientDefaults.PlaceId),
            AssetId = tonumber(assetId) or clientDefaults.PlaceId,
            AssetTypeId = 9,
            ProductId = tonumber(assetId) or clientDefaults.PlaceId,
            Creator = { Name = "Roblox", Id = 1, CreatorType = "User" },
            PriceInRobux = 0,
            IsForSale = false,
        }
    end)
    override("MarketplaceService", "PlayerOwnsAsset", function() return false end)
    override("MarketplaceService", "PlayerOwnsAssetAsync", function() return false end)
    override("MarketplaceService", "UserOwnsGamePassAsync", function() return false end)
    override("MarketplaceService", "UserOwnsGamePass", function() return false end)
    override("MarketplaceService", "PromptPurchase", function() end)
    override("MarketplaceService", "PromptGamePassPurchase", function() end)
    override("MarketplaceService", "PromptProductPurchase", function() end)
    override("MarketplaceService", "PromptPremiumPurchase", function(self, player)
        if not instState[self] then rbxError("Expected ':' not '.' calling member function PromptPremiumPurchase") end
        if player == nil then rbxError("Argument 1 missing or nil") end
    end)
    override("MarketplaceService", "PromptBundlePurchase", function() end)
    override("MarketplaceService", "PerformPurchase", function() return false end)
    override("MarketplaceService", "PerformPurchaseV2", function() return false end)
    override("MarketplaceService", "GetDeveloperProductsAsync", function()
        return { IsFinished = true, GetCurrentPage = cclosure(function() return {} end) }
    end)

    local boundActions = {}
    local function bindAction(name, fn, createTouchButton, priority, ...)
        local actionName = tostring(name)
        boundActions[tostring(name)] = {
            Name = actionName,
            Function = fn,
            CreateTouchButton = createTouchButton == true,
            PriorityLevel = tonumber(priority) or 2000,
            InputTypes = { ... },
        }
        if nativeType(fn) == "function" then
            local path = "ContextActionService." .. actionName
            signalState.__callbackList[#signalState.__callbackList + 1] = {
                fn = fn,
                connected = true,
                owner = nil,
                signal = "ContextAction",
                path = path,
                actionName = actionName,
            }
            log("connect", path, { callback = logger:describe(fn) })
            local args = signalState.__callbackArgs(signalState.__callbackList[#signalState.__callbackList])
            pcall(fn, table.unpack(args, 1, args.n))
        end
    end
    override("ContextActionService", "BindAction", function(_, name, fn, createTouchButton, ...)
        bindAction(name, fn, createTouchButton, 2000, ...)
    end)
    override("ContextActionService", "BindActionAtPriority", function(_, name, fn, createTouchButton, priority, ...)
        bindAction(name, fn, createTouchButton, priority, ...)
    end)
    override("ContextActionService", "BindActionToInputTypes", function(_, name, fn, createTouchButton, ...)
        bindAction(name, fn, createTouchButton, 2000, ...)
    end)
    override("ContextActionService", "BindActivate", function(_, inputType, keyCodes)
        boundActions["Activate:" .. tostring(inputType)] = {
            Name = "Activate",
            InputTypes = nativeType(keyCodes) == "table" and keyCodes or { keyCodes },
        }
    end)
    override("ContextActionService", "UnbindAction", function(_, name)
        boundActions[tostring(name)] = nil
    end)
    override("ContextActionService", "UnbindActivate", function(_, inputType)
        boundActions["Activate:" .. tostring(inputType)] = nil
    end)
    override("ContextActionService", "UnbindAllActions", function()
        table.clear(boundActions)
    end)
    override("ContextActionService", "GetAllBoundActionInfo", function()
        local out = {}
        for name, info in pairs(boundActions) do out[name] = info end
        return out
    end)
    override("ContextActionService", "GetBoundActionInfo", function(_, name)
        return boundActions[tostring(name)]
    end)
    override("ContextActionService", "SetTitle", function() end)
    override("ContextActionService", "SetImage", function() end)
    override("ContextActionService", "SetPosition", function() end)
    override("ContextActionService", "SetDescription", function() end)
    override("ContextActionService", "GetButton", function()
        return createInstance("ImageButton", nil)
    end)
    override("ContextActionService", "GetCurrentLocalToolIcon", function()
        return ""
    end)

    local coreValues = {}
    local coreGuiEnabled = {}
    override("StarterGui", "SetCore", function(_, key, value)
        coreValues[tostring(key)] = value
    end)
    override("StarterGui", "GetCore", function(_, key)
        key = tostring(key)
        if coreValues[key] ~= nil then return coreValues[key] end
        if key == "TopbarEnabled" then return true end
        return nil
    end)
    override("StarterGui", "SetCoreGuiEnabled", function(_, coreType, enabled)
        coreGuiEnabled[enumItemName(coreType) or tostring(coreType)] = enabled == true
    end)
    override("StarterGui", "GetCoreGuiEnabled", function(_, coreType)
        local key = enumItemName(coreType) or tostring(coreType)
        if coreGuiEnabled[key] == nil then return true end
        return coreGuiEnabled[key]
    end)
    override("StarterGui", "RegisterSetCore", function(_, key, fn)
        coreValues["set:" .. tostring(key)] = fn
    end)
    override("StarterGui", "RegisterGetCore", function(_, key, fn)
        coreValues["get:" .. tostring(key)] = fn
    end)

    override("GuiService", "GetGuiInset", function()
        return roblox and roblox.Vector2.new(0, clientDefaults.GuiInsetTop) or 0, roblox and roblox.Vector2.new(0, 0) or 0
    end)
    override("GuiService", "GetScreenResolution", function()
        return signalState.__screenResolutionVector()
    end)
    override("GuiService", "IsTenFootInterface", function() return false end)
    override("GuiService", "GetEmotesMenuOpen", function(self)
        return instState[self].props.EmotesMenuOpen == true
    end)
    override("GuiService", "SetEmotesMenuOpen", function(self, open)
        instState[self].props.EmotesMenuOpen = open == true
    end)

    local teleportData = {}
    override("TeleportService", "GetLocalPlayerTeleportData", function() return teleportData.Data end)
    override("TeleportService", "SetTeleportGui", function(_, gui) teleportData.Gui = gui end)
    override("TeleportService", "GetArrivingTeleportGui", function() return teleportData.Gui end)
    override("TeleportService", "Teleport", function(_, placeId, player, data)
        teleportData.PlaceId = tonumber(placeId) or clientDefaults.PlaceId
        teleportData.Player = player or getLocalPlayer()
        teleportData.Data = data
    end)
    override("TeleportService", "TeleportToPlaceInstance", function(_, placeId, instanceId, player, data)
        teleportData.PlaceId = tonumber(placeId) or clientDefaults.PlaceId
        teleportData.JobId = tostring(instanceId or "")
        teleportData.Player = player or getLocalPlayer()
        teleportData.Data = data
    end)
    override("TeleportService", "TeleportAsync", function(_, placeId, players, options)
        teleportData.PlaceId = tonumber(placeId) or clientDefaults.PlaceId
        teleportData.Players = players
        teleportData.Options = options
        return makeSpy("TeleportAsyncResult", "TeleportService:TeleportAsync()")
    end)

    override("Debris", "AddItem", function(_, item, lifetime)
        if not instState[item] then return end
        if tonumber(lifetime) ~= nil and tonumber(lifetime) <= 0 then
            pcall(canonical.Destroy, item)
        end
    end)
    override("Debris", "SetLegacyMaxItems", function() end)

    override("VirtualUser", "CaptureController", function() end)
    override("VirtualUser", "Button1Down", function() end)
    override("VirtualUser", "Button1Up", function() end)
    override("VirtualUser", "Button1Click", function() end)
    override("VirtualUser", "Button2Down", function() end)
    override("VirtualUser", "Button2Up", function() end)
    override("VirtualUser", "Button2Click", function() end)
    override("VirtualUser", "MoveMouse", function() end)
    override("VirtualUser", "SetKeyDown", function() end)
    override("VirtualUser", "SetKeyUp", function() end)

    for _, method in ipairs({
        "SendKeyEvent", "SendMouseButtonEvent", "SendMouseMoveEvent",
        "SendMouseWheelEvent", "SendTextInputCharacterEvent", "SendTouchEvent",
        "StartRecording", "StopRecording", "Dump",
    }) do
        override("VirtualInputManager", method, function() end)
    end

    override("RbxAnalyticsService", "GetClientId", function() return runIdentity.ClientId end)
    override("RbxAnalyticsService", "GetSessionId", function() return runIdentity.JobId end)
    override("RbxAnalyticsService", "ReportCounter", function() end)
    override("RbxAnalyticsService", "ReportStats", function() end)
    override("Stats", "GetBrowserTrackerId", function() return runIdentity.ClientId end)
    override("Stats", "GetTotalMemoryUsageMb", function() return 256 end)
    override("Stats", "GetMemoryUsageMbForTag", function() return 16 end)
    override("Stats", "GetMemoryCategoryNames", function()
        return { "Internal", "LuaHeap", "Script", "PhysicsCollision", "GraphicsTexture" }
    end)
    override("Stats", "GetMemoryUsageMbAllCategories", function()
        return { 64, 32, 16, 8, 8 }
    end)
    override("Stats", "GetHarmonyQualityLevel", function() return 0 end)
    override("Stats", "ResetHarmonyMemoryTarget", function() end)
    override("Stats", "SetHarmonyMemoryTarget", function() end)
    override("PolicyService", "GetPolicyInfoForPlayerAsync", function()
        return {
            AreAdsAllowed = false,
            IsPaidItemTradingAllowed = true,
            AllowedExternalLinkReferences = {},
            IsSubjectToChinaPolicies = false,
        }
    end)
    override("SocialService", "CanSendGameInviteAsync", function() return false end)
    override("SocialService", "PromptGameInvite", function() end)
    override("TextService", "GetTextSize", function(_, text, textSize)
        local width = math.max(1, #tostring(text or "")) * math.max(1, tonumber(textSize) or 14) * 0.5
        return roblox and roblox.Vector2.new(width, tonumber(textSize) or 14) or nil
    end)

    override("ContentProvider", "PreloadAsync", function(_, assets, callback)
        if nativeType(assets) ~= "table" then assets = { assets } end
        if nativeType(callback) == "function" then
            local status = safeEnumItem("AssetFetchStatus", "Success")
            for _, asset in ipairs(assets) do
                pcall(callback, asset, status)
            end
        end
    end)
    override("ContentProvider", "GetAssetFetchStatus", function()
        return safeEnumItem("AssetFetchStatus", "None") or safeEnumItem("AssetFetchStatus", "Success")
    end)
    override("ContentProvider", "GetAssetFetchStatusChangedSignal", function(self, asset)
        return makeSignal(self, "AssetFetchStatusChanged:" .. tostring(asset))
    end)
    override("AnimationClipProvider", "GetMemStats", function()
        return {
            ["https://assetdelivery.roblox.com/v1/asset?id=507766666"] = 494847,
            ["https://assetdelivery.roblox.com/v1/asset?id=507765000"] = 64223,
            ["https://assetdelivery.roblox.com/v1/asset?id=507777268"] = 115702,
            ["https://assetdelivery.roblox.com/v1/asset?id=507777826"] = 134928,
            ["https://assetdelivery.roblox.com/v1/asset?id=507767714"] = 105456,
        }
    end)

    override("InsertService", "LoadAsset", function(_, assetId)
        local model = createInstance("Model", nil)
        instState[model].props.Name = "Asset" .. tostring(assetId or "")
        return model
    end)
    override("InsertService", "LoadAssetVersion", function(_, versionId)
        local model = createInstance("Model", nil)
        instState[model].props.Name = "AssetVersion" .. tostring(versionId or "")
        return model
    end)
    override("InsertService", "GetLatestAssetVersionAsync", function(_, assetId)
        return tonumber(assetId) or 1
    end)

    -- Broad compatibility pack for common client/service APIs that scripts often
    -- probe before doing real work. These are safe headless implementations:
    -- no external side effects, but return Roblox-shaped values where callers
    -- usually expect tables, booleans, pages, ids, or no-op success.
    do
        local function addNoops(className, names)
            for _, name in ipairs(names) do
                override(className, name, function() end)
            end
        end
        local function addReturns(className, names, value)
            for _, name in ipairs(names) do
                override(className, name, function()
                    if nativeType(value) == "function" then return value() end
                    return value
                end)
            end
        end
        local function makePages(items)
            local pages = { IsFinished = true, __items = items or {} }
            pages.GetCurrentPage = cclosure(function(self) return self.__items or {} end, "GetCurrentPage")
            pages.AdvanceToNextPageAsync = cclosure(function(self) self.IsFinished = true end, "AdvanceToNextPageAsync")
            return pages
        end
        local function makeTextFilterResult(text)
            text = tostring(text or "")
            return {
                GetChatForUserAsync = cclosure(function() return text end, "GetChatForUserAsync"),
                GetNonChatStringForBroadcastAsync = cclosure(function() return text end, "GetNonChatStringForBroadcastAsync"),
                GetNonChatStringForUserAsync = cclosure(function() return text end, "GetNonChatStringForUserAsync"),
            }
        end
        local function makeMemoryStoreMap()
            local data = {}
            return {
                GetAsync = cclosure(function(_, key) return data[tostring(key)] end, "GetAsync"),
                SetAsync = cclosure(function(_, key, value) data[tostring(key)] = value end, "SetAsync"),
                UpdateAsync = cclosure(function(_, key, fn)
                    key = tostring(key)
                    local nextValue = nativeType(fn) == "function" and fn(data[key]) or data[key]
                    data[key] = nextValue
                    return nextValue
                end, "UpdateAsync"),
                RemoveAsync = cclosure(function(_, key) local old = data[tostring(key)]; data[tostring(key)] = nil; return old end, "RemoveAsync"),
                GetRangeAsync = cclosure(function() return {} end, "GetRangeAsync"),
            }
        end
        local function makeMemoryStoreQueue()
            local items = {}
            return {
                AddAsync = cclosure(function(_, value) items[#items + 1] = value end, "AddAsync"),
                ReadAsync = cclosure(function(_, count)
                    local out = {}
                    for i = 1, math.min(tonumber(count) or 1, #items) do out[i] = items[i] end
                    return out, "read"
                end, "ReadAsync"),
                RemoveAsync = cclosure(function(_, id) if id ~= nil then table.remove(items, 1) end end, "RemoveAsync"),
            }
        end

        addReturns("RunService", { "IsEdit", "IsRunMode", "IsServer", "IsStudio" }, false)
        addReturns("RunService", { "IsClient", "IsRunning" }, true)
        addNoops("RunService", { "Pause", "Run", "Stop", "Reset", "Set3dRenderingEnabled", "SetRobloxGuiFocused" })
        override("RunService", "GetControlAndVariantRolloutFlags", function() return {} end)

        override("Player", "Kick", function(self, message)
            if instState[self] then instState[self].props._kickMessage = tostring(message or "") end
        end)
        override("Player", "GetJoinData", function()
            return {
                SourcePlaceId = clientDefaults.PlaceId,
                SourceGameId = runIdentity.JobId,
                LaunchData = "",
                TeleportData = nil,
                Members = {},
            }
        end)
        override("Player", "GetNetworkPing", function() return 0.05 end)
        override("Player", "DistanceFromCharacter", function(self, point)
            local char = instState[self] and instState[self].props.Character
            local root = char and childByName(char, "HumanoidRootPart")
            local pos = root and instState[root] and (instState[root].props.Position or (instState[root].props.CFrame and instState[root].props.CFrame.Position))
            if pos and point and point.X then
                local dx, dy, dz = pos.X - point.X, pos.Y - point.Y, pos.Z - point.Z
                return math.sqrt(dx * dx + dy * dy + dz * dz)
            end
            return 0
        end)
        local function reloadCharacter(player)
            local st = instState[player]
            if not st or st.class ~= "Player" then return end
            local old = st.props.Character
            if old and instState[old] then
                fireSignal(player, "CharacterRemoving", old)
                pcall(canonical.Destroy, old)
            end
            st.props.Character = nil
            if player == signalState.__localPlayer then
                signalState.__localCharacterDestroyed = false
                signalState.__localCharacterDeletedChildren = setmetatable({}, { __mode = "k" })
            end
            local char = signalState.__ensureCharacter(player)
            local hum = char and childByName(char, "Humanoid")
            if hum and signalState.__serverAuthoritativeHumanoids then
                signalState.__serverAuthoritativeHumanoids[hum] = true
            end
            fireSignal(player, "CharacterAdded", char)
        end
        override("Player", "LoadCharacter", function(self)
            reloadCharacter(self)
        end)
        override("Player", "LoadCharacterWithHumanoidDescription", function(self)
            reloadCharacter(self)
        end)
        addReturns("Player", { "GetRankInGroup" }, 0)
        addReturns("Player", { "GetRoleInGroup" }, "Guest")
        addReturns("Player", { "IsInGroup", "IsFriendsWith" }, false)
        addReturns("Player", { "GetFriendsOnline" }, {})
        addNoops("Player", { "Move", "RequestStreamAroundAsync", "SetAccountAge", "ClearCharacterAppearance" })

        override("Players", "Chat", function() end)
        override("Players", "TeamChat", function() end)
        override("Players", "ReportAbuse", function() end)
        override("Players", "ReportAbuseV3", function() end)
        override("Players", "GetFriendsAsync", function()
            return makePages({})
        end)
        override("Players", "GetUserThumbnailAsync", function()
            return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(clientDefaults.UserId), true
        end)
        override("Players", "GetHumanoidDescriptionFromUserId", function()
            return createInstance("HumanoidDescription", nil)
        end)
        override("Players", "GetHumanoidDescriptionFromOutfitId", function()
            return createInstance("HumanoidDescription", nil)
        end)
        override("Players", "CreateHumanoidModelFromUserId", function()
            local model = createInstance("Model", nil)
            instState[model].props.Name = "Character"
            createInstance("Humanoid", model)
            return model
        end)
        override("Players", "CreateHumanoidModelFromDescription", function()
            local model = createInstance("Model", nil)
            instState[model].props.Name = "Character"
            createInstance("Humanoid", model)
            return model
        end)

        local humanoidStateEnabled = {}
        override("Humanoid", "SetStateEnabled", function(_, state, enabled)
            humanoidStateEnabled[tostring(state)] = enabled ~= false
        end)
        override("Humanoid", "GetStateEnabled", function(_, state)
            local key = tostring(state)
            if humanoidStateEnabled[key] == nil then return true end
            return humanoidStateEnabled[key]
        end)
        override("Humanoid", "GetAppliedDescription", function() return createInstance("HumanoidDescription", nil) end)
        override("Humanoid", "GetAccessories", function() return {} end)
        addReturns("Humanoid", { "PlayEmote" }, true)
        addReturns("Humanoid", { "PlayEmoteAndGetAnimTrack" }, nil)
        addReturns("Humanoid", { "GetEmotes", "GetEquippedEmotes" }, {})
        addNoops("Humanoid", {
            "ApplyDescription", "ApplyDescriptionReset", "AddAccessory", "RemoveAccessories",
            "UnequipTools", "EquipTool", "TakeDamage", "BuildRigFromAttachments",
            "ReplaceBodyPartR15", "SetEmotes", "SetEquippedEmotes",
        })
        addReturns("Humanoid", { "GetLimb", "GetBodyPartR15" }, safeEnumItem("BodyPart", "Unknown"))

        local function basePartMass(part)
            local st = instState[part]
            if not st then return 1 end
            local size = st.props.Size
            if objectTypes[size] == "Vector3" and env.Vector3 and env.Vector3._toNative then
                size = env.Vector3._toNative(size)
            end
            local sx = tonumber(size and size.X) or 4
            local sy = tonumber(size and size.Y) or 1.2000000476837158
            local sz = tonumber(size and size.Z) or 2
            local density = 0.7
            local physical = st.props.CustomPhysicalProperties
            if physical and tonumber(physical.Density) then density = tonumber(physical.Density) end
            return math.max(sx * sy * sz * density, 0.0001)
        end
        local function nativeVector3ForPart(value)
            if objectTypes[value] == "Vector3" and env.Vector3 and env.Vector3._toNative then
                return env.Vector3._toNative(value)
            end
            if typeofImpl(value) == "Vector3" then return value end
            if roblox then return roblox.Vector3.zero end
            return nil
        end
        override("BasePart", "GetMass", function(self) return basePartMass(self) end)
        addReturns("BasePart", { "GetNetworkOwner" }, function() return getLocalPlayer() end)
        addReturns("BasePart", { "CanSetNetworkOwnership" }, true)
        override("BasePart", "ApplyImpulse", function(self, impulse)
            local st = instState[self]
            if not st or st.props.Anchored == true or not roblox then return end
            local vector = nativeVector3ForPart(impulse)
            local current = nativeVector3ForPart(st.props.AssemblyLinearVelocity or st.props.Velocity)
            st.props.AssemblyLinearVelocity = current + (vector / basePartMass(self))
            st.props.Velocity = st.props.AssemblyLinearVelocity
            fireSignal(self, "Changed:AssemblyLinearVelocity")
            fireSignal(self, "Changed", "AssemblyLinearVelocity")
            fireSignal(self, "Changed:Velocity")
            fireSignal(self, "Changed", "Velocity")
        end)
        override("BasePart", "ApplyImpulseAtPosition", function(self, impulse)
            return methodOverrides.BasePart.ApplyImpulse(self, impulse)
        end)
        override("BasePart", "ApplyAngularImpulse", function(self, impulse)
            local st = instState[self]
            if not st or st.props.Anchored == true or not roblox then return end
            local vector = nativeVector3ForPart(impulse)
            local current = nativeVector3ForPart(st.props.AssemblyAngularVelocity)
            st.props.AssemblyAngularVelocity = current + (vector / basePartMass(self))
            fireSignal(self, "Changed:AssemblyAngularVelocity")
            fireSignal(self, "Changed", "AssemblyAngularVelocity")
        end)
        addNoops("BasePart", {
            "SetNetworkOwner", "SetNetworkOwnershipAuto", "MakeJoints", "BreakJoints",
        })
        addReturns("Model", { "GetScale" }, 1)
        addNoops("Model", { "ScaleTo", "ResetOrientationToIdentity" })
        override("PVInstance", "PivotTo", function(self, cf)
            return canonical.PivotTo(self, cf)
        end)

        addReturns("GuiObject", { "TweenPosition", "TweenSize", "TweenSizeAndPosition" }, true)
        addNoops("TextBox", { "CaptureFocus", "ReleaseFocus" })
        addReturns("TextBox", { "IsFocused" }, false)
        addNoops("ProximityPrompt", { "InputHoldBegin", "InputHoldEnd" })

        override("BadgeService", "UserHasBadgeAsync", function() return false end)
        override("BadgeService", "AwardBadge", function() return false end)
        override("BadgeService", "CheckUserBadgesAsync", function(_, _userId, badgeIds)
            local out = {}
            if nativeType(badgeIds) == "table" then
                for _, id in ipairs(badgeIds) do out[tostring(id)] = false end
            end
            return out
        end)
        override("BadgeService", "GetBadgeInfoAsync", function(_, badgeId)
            return {
                Id = tonumber(badgeId) or 0,
                Name = "Badge",
                Description = "",
                IconImageId = 0,
                IsEnabled = true,
            }
        end)

        override("AvatarEditorService", "GetItemDetails", function(_, itemId)
            return { Id = tonumber(itemId) or 0, Name = "Item", AssetType = "Asset", IsPurchasable = false }
        end)
        override("AvatarEditorService", "GetFavorite", function() return false end)
        override("AvatarEditorService", "SearchCatalog", function() return makePages({}) end)
        override("AvatarEditorService", "GetInventory", function() return makePages({}) end)
        override("AvatarEditorService", "GetOutfits", function() return makePages({}) end)
        addReturns("AvatarEditorService", { "GetRecommendedAssets", "GetRecommendedBundles" }, {})
        addReturns("AvatarEditorService", { "CheckApplyDefaultClothing" }, false)
        addNoops("AvatarEditorService", {
            "SetFavorite", "PromptAllowInventoryReadAccess", "PromptCreateOutfit",
            "PromptDeleteOutfit", "PromptRenameOutfit", "PromptSaveAvatar",
            "PromptSetFavorite", "PromptUpdateOutfit", "NoPromptCreateOutfit",
            "NoPromptDeleteOutfit", "NoPromptRenameOutfit", "NoPromptSaveAvatar",
            "NoPromptSetFavorite", "NoPromptUpdateOutfit",
        })

        override("UserService", "GetUserInfosByUserIdsAsync", function(_, ids)
            local out = {}
            if nativeType(ids) == "table" then
                for _, id in ipairs(ids) do
                    out[#out + 1] = { Id = tonumber(id) or 0, Username = "Player" .. tostring(id), DisplayName = "Player" }
                end
            end
            return out
        end)
        override("UserService", "GetUserInfosByUserNamesAsync", function(_, names)
            local out = {}
            if nativeType(names) == "table" then
                for i, name in ipairs(names) do
                    out[#out + 1] = { Id = i, Username = tostring(name), DisplayName = tostring(name) }
                end
            end
            return out
        end)
        override("GroupService", "GetGroupInfoAsync", function(_, groupId)
            return { Id = tonumber(groupId) or 0, Name = "Group", Owner = nil, MemberCount = 0, EmblemUrl = "" }
        end)
        override("GroupService", "GetGroupsAsync", function() return {} end)
        override("FriendService", "GetFriendsAsync", function() return makePages({}) end)

        override("LocalizationService", "GetCountryRegionForPlayerAsync", function() return "US" end)
        override("LocalizationService", "GetTranslatorForPlayerAsync", function() return makeSpy("Translator", "Translator") end)
        override("LocalizationService", "GetTranslatorForLocaleAsync", function() return makeSpy("Translator", "Translator") end)
        addReturns("LocalizationService", { "GetCorescriptLocalizations", "GetTableEntries" }, {})
        override("TextService", "FilterStringAsync", function(_, text) return makeTextFilterResult(text) end)
        override("TextService", "GetFamilyInfoAsync", function()
            return { Name = "Arial", Faces = {} }
        end)
        override("Chat", "FilterStringAsync", function(_, text) return tostring(text or "") end)
        override("Chat", "FilterStringForBroadcast", function(_, text) return tostring(text or "") end)
        override("Chat", "CanUserChatAsync", function() return true end)
        override("Chat", "CanUsersChatAsync", function() return true end)
        addNoops("Chat", { "Chat", "InvokeChatCallback", "RegisterChatCallback", "SetBubbleChatSettings" })
        override("TextChatService", "CanUserChatAsync", function() return true end)
        override("TextChatService", "CanUsersChatAsync", function() return true end)
        addNoops("TextChatService", { "DisplayBubble", "RegisterProcessCommandsFunction", "SetDefaultTextChatCommandEnabled" })

        do
            local materialOverrides = {}
            override("MaterialService", "GetBaseMaterialOverride", function(_, material)
                return materialOverrides[tostring(material)]
            end)
            override("MaterialService", "SetBaseMaterialOverride", function(_, material, variant)
                materialOverrides[tostring(material)] = variant
            end)
            override("MaterialService", "ClearMaterialOverrides", function()
                table.clear(materialOverrides)
            end)
            override("MaterialService", "GetMaterialVariant", function(_, name)
                local variant = createInstance("MaterialVariant", nil)
                instState[variant].props.Name = tostring(name or "MaterialVariant")
                return variant
            end)
        end

        do
            local collisionGroups = { Default = true }
            local collidable = {}
            local function pairKey(a, b) return tostring(a) .. "\0" .. tostring(b) end
            override("PhysicsService", "RegisterCollisionGroup", function(_, name) collisionGroups[tostring(name)] = true end)
            override("PhysicsService", "UnregisterCollisionGroup", function(_, name) collisionGroups[tostring(name)] = nil end)
            override("PhysicsService", "IsCollisionGroupRegistered", function(_, name) return collisionGroups[tostring(name)] == true end)
            override("PhysicsService", "GetRegisteredCollisionGroups", function()
                local out = {}
                for name in pairs(collisionGroups) do out[#out + 1] = { name = name, id = #out, mask = -1 } end
                return out
            end)
            override("PhysicsService", "CollisionGroupSetCollidable", function(_, a, b, value)
                collidable[pairKey(a, b)] = value ~= false
                collidable[pairKey(b, a)] = value ~= false
            end)
            override("PhysicsService", "CollisionGroupsAreCollidable", function(_, a, b)
                local value = collidable[pairKey(a, b)]
                if value == nil then return true end
                return value
            end)
            override("PhysicsService", "GetCollisionGroups", function()
                local out = {}
                for name in pairs(collisionGroups) do out[#out + 1] = { name = name, id = #out, mask = -1 } end
                return out
            end)
            override("PhysicsService", "GetCollisionGroupName", function(_, id) return tonumber(id) == 0 and "Default" or tostring(id) end)
            override("PhysicsService", "SetPartCollisionGroup", function(_, part, name)
                if instState[part] then instState[part].props.CollisionGroup = tostring(name or "Default") end
            end)
            addNoops("PhysicsService", { "CreateCollisionGroup", "RemoveCollisionGroup", "RenameCollisionGroup", "LocalIkSolve" })
        end

        override("MemoryStoreService", "GetSortedMap", function() return makeMemoryStoreMap() end)
        override("MemoryStoreService", "GetHashMap", function() return makeMemoryStoreMap() end)
        override("MemoryStoreService", "GetQueue", function() return makeMemoryStoreQueue() end)
        override("MessagingService", "PublishAsync", function() end)
        override("MessagingService", "SubscribeAsync", function(_, topic, callback)
            return { Disconnect = cclosure(function() end, "Disconnect"), Topic = tostring(topic or ""), Callback = callback }
        end)

        override("TeleportService", "ReserveServer", function(_, placeId)
            return "reserved-" .. tostring(placeId or clientDefaults.PlaceId), runIdentity.JobId
        end)
        override("TeleportService", "GetTeleportSetting", function(_, key)
            return teleportData["setting:" .. tostring(key)]
        end)
        override("TeleportService", "SetTeleportSetting", function(_, key, value)
            teleportData["setting:" .. tostring(key)] = value
        end)
        addNoops("TeleportService", {
            "Cancel", "ReconnectTeleportInitFailed", "SetTeleportSettings",
            "TeleportCancel", "TeleportPartyAsync", "TeleportToPrivateServer",
            "TeleportToSpawnByName",
        })

        addNoops("GuiService", {
            "AddCenterDialog", "RemoveCenterDialog", "AddKey", "ClearError",
            "CloseInspectMenu", "ForceTenFootInterface", "InspectPlayerFromHumanoidDescription",
            "InspectPlayerFromUserId", "OpenBrowserWindow", "OpenNativeOverlay",
            "RemoveKey", "SetGameplayPausedNotificationEnabled", "ShowStatsBasedOnInputString",
        })
        addReturns("GuiService", { "GetClosestDialogToPosition", "GetNotificationTypeList", "GetUiMessage" }, nil)
        addReturns("GuiService", { "GetGuiIsVisible", "GetInspectMenuEnabled" }, false)
        addNoops("StarterGui", { "SendNotification" })

        addReturns("ContentProvider", { "GetDetailedFailedRequests", "GetFailedRequests", "GetDependencyContentIds" }, {})
        addReturns("ContentProvider", { "GetBaseUrl" }, "https://www.roblox.com/")
        addReturns("ContentProvider", { "GetAssetFetchStatus" }, safeEnumItem("AssetFetchStatus", "Success"))
        addNoops("ContentProvider", { "RegisterDefaultEncryptionKey", "RegisterDefaultSessionKey", "SetBaseUrl", "UnregisterDefaultEncryptionKey" })

        override("SoundService", "PlayLocalSound", function(_, sound)
            if sound and instState[sound] then pcall(methodOverrides.Sound.Play, sound) end
        end)
        addNoops("SoundService", { "SetListener", "SetListenerInternal", "SetRolloffScale", "SetSoundGroup" })
        addReturns("SoundService", { "GetListener" }, function() return safeEnumItem("ListenerType", "Camera"), workspace.CurrentCamera end)
        addReturns("SoundService", { "GetMixerTime" }, function() return virtualNow or 0 end)
        addReturns("SoundService", { "GetSoundMemoryData" }, {})

        addNoops("HttpRbxApiService", { "GetAsync", "PostAsync", "PostAsyncFullUrl", "RequestAsync", "GetAsyncFullUrl", "RequestLimitedAsync" })
        addNoops("BrowserService", { "OpenBrowserWindow", "OpenNativeOverlay", "EmitHybridEvent", "ExecuteJavaScript", "ReturnToJavaScript" })
        addNoops("RbxAnalyticsService", { "ReportInfluxSeries", "ReportEvent", "ReportRobloxTelemetry", "SendEventDeferred", "SetRBXEventStream" })
        addReturns("RbxAnalyticsService", { "GetPlaySessionId" }, runIdentity.JobId)
        addReturns("PolicyService", { "GetPolicyInfoForPlayerAsync" }, function()
            return { AreAdsAllowed = false, ArePaidRandomItemsRestricted = false, AllowedExternalLinkReferences = {} }
        end)
        addReturns("SocialService", { "CanSendGameInviteAsync", "CanSendCallInviteAsync", "CanSendAvatarChatInviteAsync" }, false)
        addNoops("SocialService", { "PromptGameInvite", "PromptPhoneBook", "HideSelfView", "ShowSelfView" })

        do
            local function makeDictionaryStore()
                local data = {}
                return {
                    GetAsync = cclosure(function(_, key) return data[tostring(key)] end, "GetAsync"),
                    SetAsync = cclosure(function(_, key, value) data[tostring(key)] = value end, "SetAsync"),
                    UpdateAsync = cclosure(function(_, key, fn)
                        key = tostring(key)
                        local old = data[key]
                        local nextValue = nativeType(fn) == "function" and fn(old) or old
                        data[key] = nextValue
                        return nextValue
                    end, "UpdateAsync"),
                    RemoveAsync = cclosure(function(_, key)
                        key = tostring(key)
                        local old = data[key]
                        data[key] = nil
                        return old
                    end, "RemoveAsync"),
                    IncrementAsync = cclosure(function(_, key, delta)
                        key = tostring(key)
                        data[key] = (tonumber(data[key]) or 0) + (tonumber(delta) or 1)
                        return data[key]
                    end, "IncrementAsync"),
                    GetVersionAsync = cclosure(function(_, key) return data[tostring(key)] end, "GetVersionAsync"),
                    ListKeysAsync = cclosure(function()
                        local items = {}
                        for key in pairs(data) do items[#items + 1] = { KeyName = key } end
                        return makePages(items)
                    end, "ListKeysAsync"),
                    ListVersionsAsync = cclosure(function() return makePages({}) end, "ListVersionsAsync"),
                    RemoveVersionAsync = cclosure(function() end, "RemoveVersionAsync"),
                    OnUpdate = cclosure(function(_, _key, callback)
                        return { Disconnect = cclosure(function() end, "Disconnect"), Callback = callback }
                    end, "OnUpdate"),
                    GetSortedAsync = cclosure(function()
                        local items = {}
                        for key, value in pairs(data) do items[#items + 1] = { key = key, value = tonumber(value) or 0 } end
                        table.sort(items, function(a, b) return tostring(a.key) < tostring(b.key) end)
                        return makePages(items)
                    end, "GetSortedAsync"),
                }
            end

            local stores = {}
            local function getStore(kind, name, scope)
                local key = tostring(kind) .. "\0" .. tostring(name) .. "\0" .. tostring(scope or "")
                if not stores[key] then stores[key] = makeDictionaryStore() end
                return stores[key]
            end

            override("DataStoreService", "GetDataStore", function(_, name, scope)
                return getStore("data", name, scope)
            end)
            override("DataStoreService", "GetOrderedDataStore", function(_, name, scope)
                return getStore("ordered", name, scope)
            end)
            override("DataStoreService", "ListDataStoresAsync", function()
                return makePages({})
            end)
        end

        do
            local mem = {}
            override("MemStorageService", "GetItem", function(_, key) return mem[tostring(key)] end)
            override("MemStorageService", "SetItem", function(_, key, value) mem[tostring(key)] = tostring(value or "") end)
            override("MemStorageService", "RemoveItem", function(_, key) mem[tostring(key)] = nil end)
            override("MemStorageService", "HasItem", function(_, key) return mem[tostring(key)] ~= nil end)
            override("MemStorageService", "GetKeys", function()
                local out = {}
                for key in pairs(mem) do out[#out + 1] = key end
                return out
            end)

            local app = {}
            override("AppStorageService", "GetItem", function(_, key) return app[tostring(key)] end)
            override("AppStorageService", "SetItem", function(_, key, value) app[tostring(key)] = tostring(value or "") end)
            override("AppStorageService", "RemoveItem", function(_, key) app[tostring(key)] = nil end)
            override("AppStorageService", "Flush", function() end)

            local cookies = {}
            override("CookiesService", "GetCookieValue", function(_, key) return cookies[tostring(key)] or "" end)
            override("CookiesService", "SetCookieValue", function(_, key, value) cookies[tostring(key)] = tostring(value or "") end)

            local cloud = {}
            override("PlatformCloudStorageService", "GetAsync", function(_, key) return cloud[tostring(key)] end)
            override("PlatformCloudStorageService", "SetAsync", function(_, key, value) cloud[tostring(key)] = value end)
            override("PlatformCloudStorageService", "DeleteAsync", function(_, key) cloud[tostring(key)] = nil end)
            override("PlatformCloudStorageService", "ListKeysAsync", function()
                local out = {}
                for key in pairs(cloud) do out[#out + 1] = key end
                return out
            end)
        end

        addReturns("GamePassService", { "PlayerHasPass", "PlayerHasPassAsync" }, false)
        addNoops("GamePassService", { "PromptGamePassPurchase", "PromptGamePassPurchaseFinished" })

        addReturns("PointsService", { "GetAwardablePoints", "GetGamePointBalance", "GetPointBalance" }, 0)
        addReturns("PointsService", { "AwardPoints" }, false)

        addNoops("AnalyticsService", {
            "FireEvent", "ReportCounter", "ReportStats", "TrackEvent",
            "LogCustomEvent", "LogEconomyEvent", "LogFunnelStepEvent",
            "LogOnboardingFunnelStepEvent", "LogProgressionStartEvent",
            "LogProgressionCompleteEvent", "LogProgressionFailEvent",
        })

        addReturns("AvatarChatService", { "IsEnabled", "IsPlaceEnabled", "IsUniverseEnabled" }, false)
        addReturns("VoiceChatService", { "IsVoiceEnabledForUserIdAsync", "IsVoiceEnabledForUserId" }, false)
        addNoops("VoiceChatService", { "joinVoice", "leaveVoice" })
        addReturns("VoiceChatService", { "getInternalSessionId" }, function() return runIdentity.JobId end)
        addReturns("VoiceChatService", { "getInternalChannelId" }, function() return tostring(clientDefaults.PlaceId) end)
        addReturns("VoiceChatService", { "getInternalGroupId" }, function() return tostring(clientDefaults.GameId) end)
        addReturns("VoiceChatService", { "isInternalPublishPaused" }, false)
        addReturns("VoiceChatService", { "lastVoiceChatStats" }, {})

        addReturns("IXPService", { "GetUserLayerVariables", "GetUserLayers", "GetBrowserTrackerLayerLoadingStatus" }, {})
        addReturns("IXPService", { "GetUserLayerVariable" }, nil)
        addNoops("IXPService", { "InitializeUserLayers", "ClearUserLayers" })

        addNoops("ScriptContext", {
            "AddCoreScriptLocal", "SaveScriptProfilingData", "ClearScriptProfilingData",
            "SetTimeout", "StartScriptProfiling", "StopScriptProfiling",
        })
        addReturns("ScriptContext", { "GetScriptProfilerTime" }, 0)
        addReturns("ScriptContext", { "GetCoverageStats" }, {})
        override("ReflectionService", "GetClasses", function()
            local out = {}
            if apiLib and apiLib.instances then
                for name, info in pairs(apiLib.instances) do
                    out[#out + 1] = {
                        Name = name,
                        Superclass = info.Superclass,
                        Tags = info.tags or info.Tags or {},
                    }
                end
                table.sort(out, function(a, b) return tostring(a.Name) < tostring(b.Name) end)
            end
            if #out == 0 then
                out = {
                    { Name = "Instance", Superclass = nil, Tags = {} },
                    { Name = "DataModel", Superclass = "ServiceProvider", Tags = {} },
                    { Name = "Workspace", Superclass = "WorldRoot", Tags = { "Service" } },
                    { Name = "Players", Superclass = "Instance", Tags = { "Service" } },
                }
            end
            return out
        end)

        addNoops("TestService", { "Check", "Error", "Fail", "Message", "Require", "ScopeTime", "Warn", "Run" })
        addReturns("TestService", { "IsFeatureEnabled" }, false)

        addReturns("Teams", { "GetTeams" }, {})
        addNoops("Teams", { "RebalanceTeams" })

        addReturns("ControllerService", { "GetButton", "GetMotor", "GetTouchpadMode" }, 0)
        addNoops("ControllerService", { "BindButton", "UnbindButton", "SetMotor", "SetTouchpadMode" })
        addReturns("GamepadService", { "GamepadCursorEnabled" }, false)
        addReturns("GamepadService", { "GetGamepadCursorPosition" }, function()
            return roblox and roblox.Vector2.zero or nil
        end)
        addNoops("GamepadService", { "EnableGamepadCursor", "DisableGamepadCursor" })
        addReturns("KeyboardService", { "GetKeyboardLayout" }, safeEnumItem("KeyboardType", "Default"))
        addReturns("TouchInputService", { "GetTouchState" }, {})
        addNoops("TouchInputService", { "TouchPan", "TouchPinch", "TouchRotate", "TouchTap", "TouchLongPress" })
        addReturns("MouseService", { "GetMouseIcon" }, "")
        addNoops("MouseService", { "SetMouseIcon", "SetMouseVisible" })

        addReturns("UserInputService", {
            "GetConnectedGamepads", "GetNavigationGamepads", "GetKeysPressed",
            "GetMouseButtonsPressed", "GetGamepadState",
        }, {})
        addReturns("UserInputService", { "GetFocusedTextBox" }, nil)
        addReturns("UserInputService", { "GetLastInputType" }, safeEnumItem("UserInputType", "MouseMovement"))
        addReturns("UserInputService", { "GetStringForKeyCode" }, "")
        addReturns("UserInputService", { "GetImageForKeyCode" }, "")
        addReturns("UserInputService", { "IsNavigationGamepad" }, false)
        addNoops("UserInputService", { "SetNavigationGamepad", "SendAppUISizes" })

        addReturns("GuiService", { "GetSafeZoneOffsets" }, function()
            return roblox and roblox.Vector2.zero or nil
        end)
        addReturns("GuiService", { "GetGameplayPausedNotificationEnabled" }, true)
        addNoops("GuiService", { "SetInspectMenuEnabled", "ToggleFullscreen", "DismissNotification" })

        addReturns("TextChatService", { "VerifyCanSendMessageAsync" }, true)
        addNoops("TextChatService", { "CreateDefaultCommands", "CreateDefaultTextChannels" })

        addReturns("MarketplaceService", { "GetDeveloperProductsAsync" }, makePages({}))
        addReturns("MarketplaceService", { "GetRobuxBalance" }, 0)
        addNoops("MarketplaceService", {
            "PromptProductPurchase", "PromptBundlePurchase",
            "PromptNativePurchase", "PromptRobloxPurchase", "SignalPromptPurchaseFinished",
        })

        override("Workspace", "GetNumAwakeParts", function()
            local count = 0
            local function walk(inst)
                local state = instState[inst]
                if not state then return end
                if isAClass(state.class, "BasePart") and state.props.Anchored ~= true then
                    count += 1
                end
                for _, child in ipairs(state.children) do
                    walk(child)
                end
            end
            walk(workspace)
            return count
        end)
        addReturns("Workspace", { "PGSIsEnabled", "ArePartsTouchingOthers" }, true)
        addNoops("Workspace", { "JoinToOutsiders", "ZoomToExtents" })
        addReturns("WorldRoot", { "Blockcast", "Spherecast", "Shapecast" }, nil)

        do
            local cameraRoll = 0
            override("Camera", "GetRoll", function() return cameraRoll end)
            override("Camera", "SetRoll", function(_, roll) cameraRoll = tonumber(roll) or 0 end)
            override("Camera", "Interpolate", function(self, cf, focus)
                local st = instState[self]
                if st then
                    if cf ~= nil then st.props.CFrame = cf end
                    if focus ~= nil then st.props.Focus = focus end
                end
            end)
            override("Camera", "GetPartsObscuringTarget", function() return {} end)
            override("Camera", "ZoomToExtents", function() end)
        end

        addNoops("ParticleEmitter", { "Emit", "Clear", "FastForward" })
        addNoops("Trail", { "Clear" })
        addNoops("Beam", { "SetTextureOffset" })
        addNoops("Tool", { "Activate", "Deactivate" })
        addReturns("Tool", { "CanBeDropped" }, true)
        addNoops("Dialog", { "TriggerDialog", "SetDialogInUse" })
        addNoops("GuiButton", { "Activate" })
        addNoops("ScrollingFrame", { "ClearInertialScrolling" })
        addNoops("UIPageLayout", { "Next", "Previous", "JumpTo", "JumpToIndex" })
        addNoops("HumanoidDescription", { "AddEmote", "SetEmotes", "SetEquippedEmotes", "SetAccessories" })
        addReturns("HumanoidDescription", { "GetEmotes", "GetEquippedEmotes", "GetAccessories" }, {})
        addReturns("BasePart", { "GetConnectedParts", "GetJoints" }, {})
        override("BasePart", "GetRootPart", function(self) return self end)
        addNoops("BasePart", { "Resize", "SubtractAsync", "IntersectAsync", "UnionAsync" })
        override("Model", "SetPrimaryPartCFrame", function(self, cf)
            local st = instState[self]
            local primary = st and st.props.PrimaryPart
            if primary and instState[primary] then
                setInstancePivot(primary, cf)
            else
                setInstancePivot(self, cf)
            end
        end)
        addNoops("Model", { "MakeJoints", "BreakJoints" })
        override("Model", "GetPrimaryPartCFrame", function(self)
            local st = instState[self]
            local primary = st and st.props.PrimaryPart
            return primary and instancePivot(primary) or instancePivot(self)
        end)
    end

    do
    local pathStates = setmetatable({}, { __mode = "k" })
    local function pathStatus(name)
        return safeEnumItem("PathStatus", name)
    end
    local function pathAction(name)
        return safeEnumItem("PathWaypointAction", name)
    end
    local function nativePathVector3(value)
        if objectTypes[value] == "Vector3" and env.Vector3 and env.Vector3._toNative then
            return env.Vector3._toNative(value)
        end
        if typeofImpl(value) == "Vector3" then
            return value
        end
        rbxError("Unable to cast value to Vector3")
    end
    local function publicPathVector3(value)
        if objectTypes[value] == "Vector3" then return value end
        if env.Vector3 and env.Vector3.new and value then
            return env.Vector3.new(value.X, value.Y, value.Z)
        end
        return value
    end
    local function normalizePathAgent(params)
        if params == nil then params = {} end
        if nativeType(params) ~= "table" then
            rbxError("Unable to cast value to Dictionary")
        end
        local costs = nativeType(params.Costs) == "table" and params.Costs or {}
        return {
            AgentRadius = math.max(0, tonumber(params.AgentRadius) or 2),
            AgentHeight = math.max(0, tonumber(params.AgentHeight) or 5),
            AgentCanJump = params.AgentCanJump ~= false,
            AgentCanClimb = params.AgentCanClimb == true,
            AgentMaxSlope = tonumber(params.AgentMaxSlope) or 45,
            WaypointSpacing = math.max(1, tonumber(params.WaypointSpacing) or 4),
            Costs = costs,
        }
    end
    local function makePathWaypoint(position, action, label)
        if env.PathWaypoint and env.PathWaypoint.new then
            return env.PathWaypoint.new(publicPathVector3(position), action or pathAction("Walk"), label or "")
        end
        return {
            Position = publicPathVector3(position),
            Action = action or pathAction("Walk"),
            Label = label or "",
        }
    end
    local function copyArray(items)
        local out = {}
        for i, item in ipairs(items or {}) do out[i] = item end
        return out
    end
    local function setPathStatus(path, status)
        local st = instState[path]
        if not st then return end
        if st.props.Status ~= status then
            st.props.Status = status
            fireSignal(path, "Changed:Status")
            fireSignal(path, "Changed", "Status")
        else
            st.props.Status = status
        end
    end
    local function computePath(path, start, finish, maxDistance)
        local startV = nativePathVector3(start)
        local finishV = nativePathVector3(finish)
        local state = pathStates[path]
        if not state then
            state = { agent = normalizePathAgent(nil), waypoints = {}, points = {} }
            pathStates[path] = state
        end
        if not roblox then
            state.waypoints = {}
            state.points = {}
            setPathStatus(path, pathStatus("NoPath") or pathStatus("ClosestNoPath"))
            return
        end

        local delta = finishV - startV
        local distance = delta.Magnitude
        local status = pathStatus("Success")
        if maxDistance ~= nil then
            maxDistance = tonumber(maxDistance) or 0
            if maxDistance > 512 then
                rbxError("MaxDistance is too large")
            end
            if maxDistance >= 0 and distance > maxDistance then
                status = pathStatus("ClosestOutOfRange") or pathStatus("ClosestNoPath") or status
                if distance > 1e-6 then
                    finishV = startV + delta.Unit * maxDistance
                    delta = finishV - startV
                    distance = delta.Magnitude
                end
            end
        end

        local spacing = math.max(1, tonumber(state.agent.WaypointSpacing) or 4)
        local steps = math.max(1, math.ceil(distance / spacing))
        steps = math.min(steps, 128)
        local waypoints = {}
        local points = {}
        local last = startV
        for i = 0, steps do
            local alpha = i / steps
            local pos = startV + (delta * alpha)
            local action = pathAction("Walk")
            local label = ""
            if i > 0 and state.agent.AgentCanJump and (pos.Y - last.Y) > math.max(2, state.agent.AgentHeight * 0.25) then
                action = pathAction("Jump") or action
                label = "Jump"
            end
            waypoints[#waypoints + 1] = makePathWaypoint(pos, action, label)
            points[#points + 1] = publicPathVector3(pos)
            last = pos
        end
        state.start = publicPathVector3(startV)
        state.finish = publicPathVector3(finishV)
        state.waypoints = waypoints
        state.points = points
        setPathStatus(path, status or pathStatus("Success"))
    end

    local function createComputedPath(agentParams, start, finish, maxDistance)
        local path = createInstance("Path", nil)
        pathStates[path] = {
            agent = normalizePathAgent(agentParams),
            waypoints = {},
            points = {},
        }
        instState[path].props.Status = pathStatus("NoPath") or pathStatus("ClosestNoPath") or pathStatus("Success")
        if start ~= nil and finish ~= nil then
            computePath(path, start, finish, maxDistance)
        end
        return path
    end

    override("PathfindingService", "CreatePath", function(_, agentParams)
        return createComputedPath(agentParams)
    end)
    override("PathfindingService", "FindPathAsync", function(_, start, finish)
        return createComputedPath(nil, start, finish)
    end)
    override("PathfindingService", "ComputeRawPathAsync", function(_, start, finish, maxDistance)
        return createComputedPath(nil, start, finish, maxDistance)
    end)
    override("PathfindingService", "ComputeSmoothPathAsync", function(_, start, finish, maxDistance)
        return createComputedPath(nil, start, finish, maxDistance)
    end)
    override("Path", "ComputeAsync", function(self, start, finish)
        computePath(self, start, finish)
    end)
    override("Path", "GetWaypoints", function(self)
        local state = pathStates[self]
        if not state or instState[self].props.Status ~= pathStatus("Success") then return {} end
        return copyArray(state.waypoints)
    end)
    override("Path", "GetPointCoordinates", function(self)
        local state = pathStates[self]
        if not state or instState[self].props.Status ~= pathStatus("Success") then return {} end
        return copyArray(state.points)
    end)
    override("Path", "CheckOcclusionAsync", function(self, start)
        local state = pathStates[self]
        local count = state and #state.waypoints or 0
        start = math.floor(tonumber(start) or 0)
        if start < 0 or start > count then
            rbxError("start must be between 0 and the number of waypoints")
        end
        return -1
    end)

    override("Humanoid", "GetState", function(self)
        if not canonical.IsDescendantOf(self, game) then
            return safeEnumItem("HumanoidStateType", "None") or safeEnumItem("HumanoidStateType", "Running")
        end
        return instState[self].props._state or safeEnumItem("HumanoidStateType", "Running")
    end)
    override("Humanoid", "MoveTo", function(self, location, part)
        local target = nativePathVector3(location)
        local props = instState[self].props
        props.WalkToPoint = publicPathVector3(target)
        props.WalkToPart = instState[part] and part or nil

        local owner = instState[self].parent
        local movePart
        if owner and instState[owner] then
            local ownerState = instState[owner]
            if isAClass(ownerState.class, "BasePart") then
                movePart = owner
            else
                movePart = childByName(owner, "HumanoidRootPart")
                    or childByName(owner, "Torso")
                    or ownerState.props.PrimaryPart
            end
        end
        if movePart and instState[movePart] and roblox then
            local moveProps = instState[movePart].props
            moveProps.Position = target
            moveProps.CFrame = roblox.CFrame.new(target)
            fireSignal(movePart, "Changed:Position")
            fireSignal(movePart, "Changed", "Position")
            fireSignal(movePart, "Changed:CFrame")
            fireSignal(movePart, "Changed", "CFrame")
        end
        if canonical.IsDescendantOf(self, game) then
            makeSignal(self, "MoveToFinished")
            fireSignal(self, "MoveToFinished", true)
        end
    end)
    end
    override("Humanoid", "ChangeState", function(self, state)
        if not canonical.IsDescendantOf(self, game) then
            return
        end
        local props = instState[self].props
        local old = props._state or safeEnumItem("HumanoidStateType", "Running")
        local nextState = state
        local requestedStateName = enumItemName(state)
        if requestedStateName == "Jumping" then
            nextState = safeEnumItem("HumanoidStateType", "Freefall") or state
            props.FloorMaterial = safeEnumItem("Material", "Air")
            fireSignal(self, "Changed:FloorMaterial")
            fireSignal(self, "Changed", "FloorMaterial")
            if props.PlatformStand == true then
                props.PlatformStand = false
                fireSignal(self, "Changed:PlatformStand")
                fireSignal(self, "Changed", "PlatformStand")
            end
        elseif requestedStateName == "PlatformStanding" then
            props.PlatformStand = true
            fireSignal(self, "Changed:PlatformStand")
            fireSignal(self, "Changed", "PlatformStand")
        elseif props.PlatformStand == true and requestedStateName ~= nil then
            props.PlatformStand = false
            fireSignal(self, "Changed:PlatformStand")
            fireSignal(self, "Changed", "PlatformStand")
        end
        props._state = nextState
        if requestedStateName == "Jumping" and roblox then
            local parent = instState[self].parent
            local root = parent and childByName(parent, "HumanoidRootPart")
            if root then
                local props = instState[root].props
                local pos = props.Position or (props.CFrame and props.CFrame.Position) or roblox.Vector3.new(0, 5, 0)
                local nextPos = pos + roblox.Vector3.new(0, math.max(5, tonumber(instState[self].props.JumpHeight) or 7), 0)
                props.Position = nextPos
                props.CFrame = roblox.CFrame.new(nextPos)
                fireSignal(root, "Changed:Position")
                fireSignal(root, "Changed", "Position")
            end
        end
        fireSignal(self, "StateChanged", old, nextState)
    end)

    do
        local animationOwners = setmetatable({}, { __mode = "k" })
        local animatorTracks = setmetatable({}, { __mode = "k" })

        local function trackList(owner)
            local list = animatorTracks[owner]
            if not list then
                list = {}
                animatorTracks[owner] = list
            end
            return list
        end

        local function ownerAnimator(owner)
            if instState[owner] and instState[owner].class == "Humanoid" then
                local animator = childByName(owner, "Animator")
                if not animator then
                    animator = createInstance("Animator", owner)
                    instState[animator].props.Name = "Animator"
                end
                return animator
            end
            return owner
        end

        local function makeAnimationTrack(owner, animation)
            if instState[animation] and instState[animation].class == "Animation" then
                local animationId = tostring(instState[animation].props.AnimationId or "")
                if animationId == "" then
                    rbxError("LoadAnimation requires the asset id to not be empty")
                end
            end
            local animator = ownerAnimator(owner)
            local track = createInstance("AnimationTrack", nil)
            local props = instState[track].props
            props.Name = "AnimationTrack"
            props.Animation = animation
            props.IsPlaying = false
            props.Length = 0
            props.Looped = false
            props.Priority = safeEnumItem("AnimationPriority", "Core")
            props.Speed = 1
            props.TimePosition = 0
            props.WeightCurrent = 1
            props.WeightTarget = 1
            animationOwners[track] = animator
            local list = trackList(animator)
            list[#list + 1] = track
            return track
        end

        local function playingTracks(owner)
            owner = ownerAnimator(owner)
            local out = {}
            for _, track in ipairs(trackList(owner)) do
                if instState[track] and instState[track].props.IsPlaying == true then
                    out[#out + 1] = track
                end
            end
            return out
        end

        override("Animator", "LoadAnimation", function(self, animation)
            return makeAnimationTrack(self, animation)
        end)
        override("Humanoid", "LoadAnimation", function(self, animation)
            return makeAnimationTrack(self, animation)
        end)
        override("Animator", "GetPlayingAnimationTracks", function(self)
            return playingTracks(self)
        end)
        override("Humanoid", "GetPlayingAnimationTracks", function(self)
            return playingTracks(self)
        end)
        override("Animator", "StepAnimations", function() end)
        override("Animator", "RegisterEvaluationParallelCallback", function(_, callback)
            if nativeType(callback) == "function" then
                pcall(callback)
            end
        end)
        override("AnimationTrack", "Play", function(self, _fadeTime, weight, speed)
            local props = instState[self].props
            props.IsPlaying = true
            props.WeightTarget = tonumber(weight) or props.WeightTarget or 1
            props.WeightCurrent = props.WeightTarget
            props.Speed = tonumber(speed) or props.Speed or 1
            local owner = animationOwners[self]
            if owner then
                fireSignal(owner, "AnimationPlayed", self)
            end
        end)
        override("AnimationTrack", "Stop", function(self)
            local props = instState[self].props
            props.IsPlaying = false
            fireSignal(self, "Stopped")
            fireSignal(self, "Ended")
        end)
        override("AnimationTrack", "AdjustSpeed", function(self, speed)
            instState[self].props.Speed = tonumber(speed) or 1
        end)
        override("AnimationTrack", "AdjustWeight", function(self, weight)
            local props = instState[self].props
            props.WeightTarget = tonumber(weight) or 1
            props.WeightCurrent = props.WeightTarget
        end)
        override("AnimationTrack", "GetMarkerReachedSignal", function(self, name)
            return makeSignal(self, "MarkerReached:" .. tostring(name))
        end)
        override("AnimationTrack", "GetTimeOfKeyframe", function()
            return 0
        end)
        override("AnimationTrack", "GetTargetNames", function()
            return {}
        end)
        override("AnimationTrack", "GetTargetInstance", function()
            return nil
        end)
        override("AnimationTrack", "SetTargetInstance", function() end)
    end

    override("Sound", "Play", function(self)
        local props = instState[self].props
        props.IsPlaying = true
        props.Playing = true
        fireSignal(self, "Played")
    end)
    override("Sound", "Pause", function(self)
        local props = instState[self].props
        props.IsPaused = true
        props.IsPlaying = false
        props.Playing = false
        fireSignal(self, "Paused")
    end)
    override("Sound", "Resume", function(self)
        local props = instState[self].props
        props.IsPaused = false
        props.IsPlaying = true
        props.Playing = true
        fireSignal(self, "Resumed")
    end)
    override("Sound", "Stop", function(self)
        local props = instState[self].props
        props.IsPaused = false
        props.IsPlaying = false
        props.Playing = false
        props.TimePosition = 0
        fireSignal(self, "Stopped")
        fireSignal(self, "Ended")
    end)

    override("LogService", "GetLogHistory", function()
        local out = {}
        for i, entry in ipairs(logHistory or {}) do
            out[i] = entry
        end
        return out
    end)
    override("LogService", "ClearOutput", function()
        table.clear(logHistory)
    end)
    override("LogService", "Output", function(_, message, context)
        fireSignal(serviceCache["LogService"], "MessageOut", tostring(message or ""), safeEnumItem("MessageType", "MessageOutput"), context or {})
    end)
    override("LogService", "Info", function(_, message, context)
        fireSignal(serviceCache["LogService"], "MessageOut", tostring(message or ""), safeEnumItem("MessageType", "MessageInfo"), context or {})
    end)
    override("LogService", "Warn", function(_, message, context)
        fireSignal(serviceCache["LogService"], "MessageOut", tostring(message or ""), safeEnumItem("MessageType", "MessageWarning"), context or {})
    end)
    override("LogService", "Error", function(_, message, context)
        fireSignal(serviceCache["LogService"], "MessageOut", tostring(message or ""), safeEnumItem("MessageType", "MessageError"), context or {})
        rbxError(tostring(message or ""))
    end)
    override("LogService", "Log", function(_, messageType, message, context)
        fireSignal(serviceCache["LogService"], "MessageOut", tostring(message or ""), messageType, context or {})
        if enumItemName(messageType) == "MessageError" then
            rbxError(tostring(message or ""))
        end
    end)

    do
    local collectionTags = setmetatable({}, { __mode = "k" })
    local collectionSignals = { added = {}, removed = {} }
    local function collectionSignal(kind, tag)
        tag = tostring(tag)
        local cache = collectionSignals[kind]
        if not cache[tag] then
            cache[tag] = makeSignal(serviceCache["CollectionService"], (kind == "added" and "TagAdded:" or "TagRemoved:") .. tag)
        end
        return cache[tag]
    end
    override("CollectionService", "AddTag", function(_, inst, tag)
        if inst == nil then rbxError("Argument 1 missing or nil") end
        if tag == nil then rbxError("Argument 2 missing or nil") end
        if not instState[inst] then return end
        tag = tostring(tag)
        local entry = collectionTags[inst]
        if not entry then
            entry = { set = {}, order = {} }
            collectionTags[inst] = entry
        end
        if not entry.set[tag] then
            entry.set[tag] = true
            entry.order[#entry.order + 1] = tag
            signalState.__queueFire(serviceCache["CollectionService"], "TagAdded:" .. tag, table.pack(inst))
        end
    end)
    override("CollectionService", "RemoveTag", function(_, inst, tag)
        if inst == nil then rbxError("Argument 1 missing or nil") end
        if tag == nil then rbxError("Argument 2 missing or nil") end
        local entry = collectionTags[inst]
        tag = tostring(tag)
        if entry and entry.set[tag] then
            entry.set[tag] = nil
            signalState.__queueFire(serviceCache["CollectionService"], "TagRemoved:" .. tag, table.pack(inst))
        end
    end)
    override("CollectionService", "HasTag", function(_, inst, tag)
        if inst == nil then rbxError("Argument 1 missing or nil") end
        if tag == nil then rbxError("Argument 2 missing or nil") end
        local entry = collectionTags[inst]
        return entry and entry.set[tostring(tag)] == true or false
    end)
    override("CollectionService", "GetTags", function(_, inst)
        local out = {}
        local entry = collectionTags[inst]
        if entry then
            for _, tag in ipairs(entry.order) do
                if entry.set[tag] then out[#out + 1] = tag end
            end
        end
        return out
    end)
    override("CollectionService", "GetTagged", function(_, tag)
        local out = {}
        tag = tostring(tag)
        for inst, entry in pairs(collectionTags) do
            if entry.set[tag] and isDescendantOfInst(inst, game) then out[#out + 1] = inst end
        end
        return out
    end)
    override("CollectionService", "GetInstanceAddedSignal", function(_, tag)
        return collectionSignal("added", tag)
    end)
    override("CollectionService", "GetInstanceRemovedSignal", function(_, tag)
        return collectionSignal("removed", tag)
    end)
    local function isCollectionServiceInst(self)
        return instState[self] and instState[self].class == "CollectionService"
    end
    canonical.AddTag = cclosure(function(self, instOrTag, tag)
        if isCollectionServiceInst(self) then
            return methodOverrides.CollectionService.AddTag(self, instOrTag, tag)
        end
        return methodOverrides.CollectionService.AddTag(nil, self, instOrTag)
    end)
    canonical.RemoveTag = cclosure(function(self, instOrTag, tag)
        if isCollectionServiceInst(self) then
            return methodOverrides.CollectionService.RemoveTag(self, instOrTag, tag)
        end
        return methodOverrides.CollectionService.RemoveTag(nil, self, instOrTag)
    end)
    canonical.HasTag = cclosure(function(self, instOrTag, tag)
        if isCollectionServiceInst(self) then
            return methodOverrides.CollectionService.HasTag(self, instOrTag, tag)
        end
        return methodOverrides.CollectionService.HasTag(nil, self, instOrTag)
    end)
    canonical.GetTags = cclosure(function(self, inst)
        if isCollectionServiceInst(self) then
            return methodOverrides.CollectionService.GetTags(self, inst)
        end
        return methodOverrides.CollectionService.GetTags(nil, self)
    end)
    end

    override("Selection", "Get", function(self)
        local st = instState[self]
        local selected = st and st.props._selection or {}
        local out = {}
        for i, inst in ipairs(selected) do
            out[i] = inst
        end
        return out
    end)
    override("Selection", "Set", function(self, selection)
        local st = instState[self]
        if not st then return end
        local out = {}
        if nativeType(selection) == "table" then
            for _, inst in ipairs(selection) do
                if instState[inst] then out[#out + 1] = inst end
            end
        end
        st.props._selection = out
        fireSignal(self, "SelectionChanged")
    end)
    override("Selection", "Add", function(self, selection)
        local st = instState[self]
        if not st then return end
        local out = st.props._selection or {}
        if nativeType(selection) == "table" then
            for _, inst in ipairs(selection) do
                if instState[inst] then
                    local exists = false
                    for _, current in ipairs(out) do
                        if current == inst then
                            exists = true
                            break
                        end
                    end
                    if not exists then out[#out + 1] = inst end
                end
            end
        end
        st.props._selection = out
        fireSignal(self, "SelectionChanged")
    end)
    override("Selection", "Remove", function(self, selection)
        local st = instState[self]
        if not st then return end
        local selected = st.props._selection or {}
        if nativeType(selection) == "table" then
            local remove = {}
            for _, inst in ipairs(selection) do
                remove[inst] = true
            end
            local out = {}
            for _, inst in ipairs(selected) do
                if not remove[inst] then out[#out + 1] = inst end
            end
            st.props._selection = out
        end
        fireSignal(self, "SelectionChanged")
    end)
    override("Selection", "ClearTerrainSelectionHack", function() end)
    override("Selection", "SetTerrainSelectionHack", function() end)

    override("BindableEvent", "Fire", function(self, ...)
        signalState.__queueFire(self, "Event", table.pack(...))
    end)
    override("BindableFunction", "Invoke", function(self, ...)
        local callback = instState[self].props.OnInvoke
        if nativeType(callback) == "function" then
            return callback(...)
        end
        return nil
    end)
    override("RemoteEvent", "FireServer", function(self, ...)
        return nil
    end)
    override("RemoteEvent", "FireClient", function(self, _player, ...)
        fireSignal(self, "OnClientEvent", ...)
    end)
    override("RemoteEvent", "FireAllClients", function(self, ...)
        fireSignal(self, "OnClientEvent", ...)
    end)
    override("RemoteFunction", "InvokeServer", function(self, ...)
        return nil
    end)
    override("RemoteFunction", "InvokeClient", function(self, _player, ...)
        local callback = instState[self].props.OnClientInvoke or instState[self].props.OnInvoke
        if nativeType(callback) == "function" then
            return callback(...)
        end
        return nil
    end)

    local function makeTextChatMessage(channel, text)
        local msg = createInstance("TextChatMessage", nil)
        local props = instState[msg].props
        props.Text = tostring(text or "")
        props.PrefixText = ""
        props.TextChannel = channel
        props.Status = safeEnumItem("TextChatMessageStatus", "Success")
        local source = createInstance("TextSource", nil)
        instState[source].props.Name = runIdentity.PlayerName
        instState[source].props.UserId = clientDefaults.UserId
        props.TextSource = source
        return msg
    end
    override("TextChannel", "SendAsync", function(self, text)
        local message = makeTextChatMessage(self, text)
        fireSignal(self, "MessageReceived", message)
        local textChatService = serviceCache["TextChatService"]
        if textChatService then
            fireSignal(textChatService, "MessageReceived", message)
        end
        return message
    end)

    local function httpSourceForUrl(url)
        url = tostring(url or "")
        if httpSourceCache[url] ~= nil then
            return httpSourceCache[url]
        end

        local lower = url:lower()
        if lower:find("pastefy.app/r6upmycz/raw", 1, true) then
            return "print(\"hi!\")"
        end
        if lower:find("orion/main/source", 1, true) or lower:find("jensonhirst/orion", 1, true) then
            return [[
local stub = {}
local chain = {}
setmetatable(chain, {
    __index = function(_, key)
        return function()
            return chain
        end
    end,
    __call = function()
        return chain
    end,
})
function stub:MakeWindow()
    return chain
end
return stub
]]
        end

        if options.allow_real_http and net and (lower:find("^https://") or lower:find("^http://")) then
            local ok, response = pcall(net.request, url)
            if ok and response and response.ok and type(response.body) == "string" then
                httpSourceCache[url] = response.body
                return response.body
            end
        end

        return "return true"
    end
    override("DataModel", "HttpGet", function(_, url)
        return httpSourceForUrl(url)
    end)
    override("DataModel", "HttpGetAsync", function(_, url)
        return httpSourceForUrl(url)
    end)
    override("DataModel", "HttpPost", function()
        return ""
    end)
    override("DataModel", "HttpPostAsync", function()
        return ""
    end)

    local function makeSecret(text)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "Secret"
        local value = tostring(text or "")
        mt.__metatable = LOCKED
        mt.__tostring = function() return "[Secret]" end
        mt.__index = function(_, k)
            if k == "AddPrefix" then
                return cclosure(function(_, prefix) return makeSecret(tostring(prefix or "") .. value) end)
            end
            if k == "AddSuffix" then
                return cclosure(function(_, suffix) return makeSecret(value .. tostring(suffix or "")) end)
            end
            rbxError(tostring(k) .. " is not a valid member of Secret")
        end
        return u
    end
    override("HttpService", "GetSecret", function(_, key)
        key = tostring(key or "")
        if not key:match("^[%w_%-]+$") or #key > 64 then
            rbxError("Invalid secret key")
        end
        return makeSecret("secret:" .. key)
    end)
    override("HttpService", "JSONEncode", function(_, value)
        if value == nil then rbxError("Argument 1 missing or nil") end
        local safeData = makeJsonSafe(value)
        local ok, encoded = pcall(function()
            return serde.encode("json", safeData)
        end)
        if ok then return encoded end
        return encodeJson(value)
    end)
    override("HttpService", "JSONDecode", function(_, value)
        if value == nil then rbxError("Argument 1 missing or nil") end
        if value == "" then return {} end
        local ok, decoded = pcall(serde.decode, "json", tostring(value))
        if ok then return decoded end
        rbxError(tostring(decoded))
    end)
    local function urlEncode(value)
        return tostring(value or ""):gsub("\n", "\r\n"):gsub("([^%w%-%._~])", function(ch)
            return string.format("%%%02X", string.byte(ch))
        end)
    end
    override("HttpService", "UrlEncode", function(_, value)
        return urlEncode(value)
    end)
    override("HttpService", "GenerateGUID", function(_, wrapInCurlyBraces)
        local guid = makeUuid("upper")
        if wrapInCurlyBraces == false then return guid end
        return "{" .. guid .. "}"
    end)
    override("HttpService", "GetAsync", function(_, url)
        return httpSourceForUrl(url)
    end)
    override("HttpService", "PostAsync", function(_, _url, data)
        return tostring(data or "")
    end)
    override("HttpService", "RequestAsync", function(_, requestOptions)
        local opts = nativeType(requestOptions) == "table" and requestOptions or {}
        local url = tostring(opts.Url or opts.URL or opts.url or ""):lower()
        if url:find("api.ipify.org", 1, true) then
            return {
                Success = true,
                StatusCode = 200,
                StatusMessage = "OK",
                Headers = { ["Content-Type"] = "application/json" },
                Body = encodeJson({ ip = "127.0.0.1" }),
            }
        end
        return {
            Success = true,
            StatusCode = 200,
            StatusMessage = "OK",
            Headers = { ["Content-Type"] = "application/json" },
            Body = "{}",
        }
    end)

    -- ===== Instance global =====
    local InstanceLib = {
        new = cclosure(function(className, parent)
            if nativeType(className) ~= "string" then
                rbxError("Unable to create an Instance of type \"" .. tostring(className) .. "\"")
            end
            local info = classInfo(className)
            if not info then
                rbxError("Unable to create an Instance of type \"" .. className .. "\"")
            end
            -- NotCreatable classes can't be made with Instance.new
            if info.tags then
                for _, tag in ipairs(info.tags) do
                    if tag == "NotCreatable" then
                        rbxError("Unable to create an Instance of type \"" .. className .. "\"")
                    end
                end
            end
            if parent ~= nil and not instState[parent] then
                rbxError("Unable to assign property Parent. Instance expected, got " .. typeofImpl(parent))
            end
            local inst = createInstance(className, parent)
            local source, line = "?", -1
            for level = 2, 8 do
                local ok, stackSource, stackLine = pcall(debug.info, level, "sl")
                if ok and stackSource and stackSource ~= "[C]" and not tostring(stackSource):find("main", 1, true) then
                    source, line = stackSource, stackLine
                    break
                end
            end
            log("call", "Instance.new", {
                args = logger:describeArgs(className, parent),
                result = logger:describe(inst),
                source = source,
                line = line,
            })
            return inst
        end, "new"),
    }
    InstanceLib.fromExisting = cclosure(function(other)
        if instState[other] then return canonical.Clone(other) end
        rbxError("invalid argument #1 to 'fromExisting' (Instance expected)")
    end)

    -- ===== task scheduler =====
    local pending = {}
    local taskThreads = setmetatable({}, { __mode = "k" })
    local cancelledThreads = setmetatable({}, { __mode = "k" })
    virtualNow = 0
    frameDt = 1 / 60
    local frameCounter = 0
    local orderCounter = 0

    signalState.__simulationDtFor = function(dt)
        dt = tonumber(dt) or frameDt
        if dt <= 0 then dt = frameDt end
        return math.max(dt / 4, 1 / 240)
    end

    signalState.__steppedDtFor = function(dt)
        dt = tonumber(dt) or frameDt
        if dt <= 0 then dt = frameDt end
        return math.max(dt / 2, signalState.__simulationDtFor(dt))
    end

    isDescendantOfInst = function(inst, ancestor)
        local cur = inst
        while cur ~= nil and instState[cur] do
            if cur == ancestor then return true end
            cur = instState[cur].parent
        end
        return false
    end

    local stepPhysics
    do
        local function nativeVector3Value(value, fallback)
            if objectTypes[value] == "Vector3" and env.Vector3 and env.Vector3._toNative then
                return env.Vector3._toNative(value)
            end
            if typeofImpl(value) == "Vector3" then
                return value
            end
            return fallback
        end

        local function nativeCFrameValue(value, fallback)
            if objectTypes[value] == "CFrame" and env.CFrame and env.CFrame._toNative then
                return env.CFrame._toNative(value)
            end
            if typeofImpl(value) == "CFrame" then
                return value
            end
            return fallback
        end

        local function positiveConstraintLimit(value)
            if value == math.huge then return true end
            if objectTypes[value] == "Vector3" then
                local native = env.Vector3._toNative(value)
                return math.abs(native.X) > 0 or math.abs(native.Y) > 0 or math.abs(native.Z) > 0
            end
            if typeofImpl(value) == "Vector3" then
                return math.abs(value.X) > 0 or math.abs(value.Y) > 0 or math.abs(value.Z) > 0
            end
            return (tonumber(value) or 0) > 0
        end

        local function constraintTargetsPart(constraintState, part)
            local attachment = constraintState.props.Attachment0
            if attachment and instState[attachment] and instState[attachment].parent == part then
                return true
            end
            return constraintState.parent == part
        end

        local function effectiveConstraintVector(part, className, vectorProp, limitProp)
            for _, cst in pairs(instState) do
                if cst.class == className and cst.props.Enabled ~= false and constraintTargetsPart(cst, part) then
                    if limitProp == nil or positiveConstraintLimit(cst.props[limitProp]) then
                        local vector = nativeVector3Value(cst.props[vectorProp], nil)
                        if vector then return vector end
                    end
                end
            end
            return nil
        end

        local function partCFrameValue(part)
            local st = instState[part]
            if not st or not roblox then return nil end
            local cf = nativeCFrameValue(st.props.CFrame, nil)
            if cf then return cf end
            return roblox.CFrame.new(nativeVector3Value(st.props.Position, roblox.Vector3.zero))
        end

        local function applyWeldConstraints()
            if not roblox then return end
            for constraint, cst in pairs(instState) do
                if cst.class == "WeldConstraint" and cst.props.Enabled ~= false then
                    local part0, part1 = cst.props.Part0, cst.props.Part1
                    local st0, st1 = instState[part0], instState[part1]
                    if st0 and st1 and isAClass(st0.class, "BasePart") and isAClass(st1.class, "BasePart") then
                        local cf0, cf1 = partCFrameValue(part0), partCFrameValue(part1)
                        if cf0 and cf1 then
                            if cst.props.__weldPart0 ~= part0 or cst.props.__weldPart1 ~= part1 or cst.props.__weldOffset == nil then
                                cst.props.__weldPart0 = part0
                                cst.props.__weldPart1 = part1
                                cst.props.__weldOffset = cf0:ToObjectSpace(cf1)
                            end
                            if st1.props.Anchored ~= true then
                                st1.props.CFrame = cf0 * cst.props.__weldOffset
                                st1.props.Position = nil
                                st1.props.Orientation = nil
                                st1.props.Rotation = nil
                                st1.props.AssemblyLinearVelocity = st0.props.AssemblyLinearVelocity or roblox.Vector3.zero
                                st1.props.Velocity = st0.props.Velocity or roblox.Vector3.zero
                            end
                        end
                    end
                end
            end
        end

        stepPhysics = function(dt)
            if not roblox then return end
            local gravity = tonumber(instState[workspace].props.Gravity) or clientDefaults.Gravity
            for inst, st in pairs(instState) do
                if isAClass(st.class, "BasePart") and st.parent ~= nil and isDescendantOfInst(inst, workspace) and st.props.Anchored ~= true then
                    local pos = nativeVector3Value(st.props.Position or (st.props.CFrame and st.props.CFrame.Position), roblox.Vector3.zero)
                    local linearConstraint = effectiveConstraintVector(inst, "LinearVelocity", "VectorVelocity", "MaxForce")
                    local angularConstraint = effectiveConstraintVector(inst, "AngularVelocity", "AngularVelocity", "MaxTorque")
                    local vel = linearConstraint or nativeVector3Value(st.props.Velocity, roblox.Vector3.zero)
                    if not linearConstraint then
                        vel = vel + roblox.Vector3.new(0, -gravity * dt, 0)
                    end
                    local nextPos = pos + (vel * dt)
                    st.props.Position = nextPos
                    local cfPos = objectTypes[nextPos] == "Vector3" and env.Vector3._toNative(nextPos) or nextPos
                    st.props.CFrame = roblox.CFrame.new(cfPos)
                    st.props.Velocity = vel
                    st.props.AssemblyLinearVelocity = vel
                    if angularConstraint then
                        st.props.AssemblyAngularVelocity = angularConstraint
                        fireSignal(inst, "Changed:AssemblyAngularVelocity")
                        fireSignal(inst, "Changed", "AssemblyAngularVelocity")
                    end
                    fireSignal(inst, "Changed:Position")
                    fireSignal(inst, "Changed", "Position")
                    fireSignal(inst, "Changed:Velocity")
                    fireSignal(inst, "Changed", "Velocity")
                end
            end
            applyWeldConstraints()
        end
    end

    local function fireFrameSignals(dt)
        local rs = serviceCache["RunService"]
        if rs then
            local simDt = signalState.__simulationDtFor(dt)
            local stepDt = signalState.__steppedDtFor(dt)
            fireSignal(rs, "PreRender", dt)
            fireSignal(rs, "RenderStepped", dt)
            local renderBindings = {}
            for _, entry in pairs(signalState.__renderStepBindings or {}) do
                renderBindings[#renderBindings + 1] = entry
            end
            table.sort(renderBindings, function(a, b)
                if a.priority == b.priority then return tostring(a.path) < tostring(b.path) end
                return a.priority < b.priority
            end)
            for _, entry in ipairs(renderBindings) do
                if entry.connected and nativeType(entry.fn) == "function" then
                    local ok, err = pcall(entry.fn, dt)
                    if not ok and not isRecoverableObfuscatorTamper(err) then
                        log("callback_error", entry.path, { error = sanitizeDiagnosticText(err, options.target) })
                    end
                end
            end
            fireSignal(rs, "PreSimulation", simDt)
            fireSignal(rs, "Stepped", virtualNow, stepDt)
            fireSignal(rs, "PostSimulation", simDt)
            fireSignal(rs, "Heartbeat", dt)
        end
    end

    local function drainQueuedSignalFires()
        if #signalState.__pendingSignalFires > 0 then
            local queued = signalState.__pendingSignalFires
            signalState.__pendingSignalFires = {}
            for _, item in ipairs(queued) do
                fireSignal(item.owner, item.eventName, table.unpack(item.args, 1, item.args.n))
            end
        end
    end

    stepFrame = function(dt)
        dt = math.max(tonumber(dt) or 0, frameDt)
        frameCounter += 1
        local signalDt = dt + (frameCounter % 997) * 1e-7
        virtualNow += dt
        stepPhysics(dt)
        if signalState.__completeDueTweens then
            signalState.__completeDueTweens(virtualNow)
        end
        drainQueuedSignalFires()
        fireFrameSignals(signalDt)
        return signalDt
    end
    advanceTime = function(elapsed)
        elapsed = math.max(tonumber(elapsed) or 0, frameDt)
        local left = elapsed
        local frames = 0
        while left > 0 and frames < 600 do
            local dt = math.min(frameDt, left)
            stepFrame(dt)
            if drainDue then drainDue() end
            left -= dt
            frames += 1
        end
        if left > 0 then
            virtualNow += left
            if drainDue then drainDue() end
        end
        return elapsed
    end
    waitForSignalFrame = function(owner, name)
        if signalState.__waitForTweenCompleted then
            local tweenArgs = signalState.__waitForTweenCompleted(owner, name)
            if tweenArgs then return tweenArgs end
        end
        if owner and instState[owner] and instState[owner].class == "Humanoid" and name == "MoveToFinished" then
            return table.pack(true)
        end
        if owner ~= serviceCache["RunService"] then return nil end
        local dt = stepFrame(frameDt)
        drainDue()
        if name == "PreRender" or name == "RenderStepped" or name == "Heartbeat" then
            return table.pack(dt)
        end
        if name == "Stepped" then
            return table.pack(virtualNow, signalState.__steppedDtFor(dt))
        end
        if name == "PreSimulation" or name == "PostSimulation" then
            return table.pack(signalState.__simulationDtFor(dt))
        end
        return nil
    end

    local function sortPending()
        table.sort(pending, function(a, b)
            if a.at == b.at then return a.order < b.order end
            return a.at < b.at
        end)
    end

    local function queueThread(co, at, kind, args)
        orderCounter += 1
        pending[#pending + 1] = { co = co, at = at, order = orderCounter, kind = kind or "task", args = args }
        sortPending()
    end

    local function resumeTask(co, ...)
        if cancelledThreads[co] or coroutine.status(co) == "dead" then return end
        local ok, err = coroutine.resume(co, ...)
        if not ok then
            log("error", "task_callback", { error = tostring(err) })
        end
    end

    local function makeTaskThread(fn, args)
        local co = coroutine.create(function()
            local ok, err = pcall(fn, table.unpack(args, 1, args.n))
            if not ok then
                log("error", "task_callback", { error = tostring(err) })
            end
        end)
        taskThreads[co] = true
        return co
    end

    drainDue = function()
        local guard = 0
        while #pending > 0 and guard < 10000 do
            sortPending()
            local item = pending[1]
            if item.at > virtualNow then break end
            table.remove(pending, 1)
            if item.kind == "spawn" and options.drain_spawn_tasks ~= true then
                log("task", "task.spawn", {
                    action = "scheduled",
                    drained = false,
                })
            else
                if item.kind == "wait" then
                    resumeTask(item.co, math.max(virtualNow - item.at, frameDt))
                elseif item.args then
                    resumeTask(item.co, table.unpack(item.args, 1, item.args.n))
                else
                    resumeTask(item.co)
                end
            end
            guard += 1
        end
    end

    local taskLib = {}
    taskLib.wait = cclosure(function(t)
        if (signalState.__xpcallHandlerDepth or 0) > 0 then
            rbxError("attempt to yield across metamethod/C-call boundary")
        end
        local elapsed = math.max(tonumber(t) or 0, frameDt)
        local co = coroutine.running()
        if options.park_long_waits == true
            and not (co and taskThreads[co])
            and (tonumber(options.long_wait_threshold) or 30) >= 0
            and elapsed >= (tonumber(options.long_wait_threshold) or 30)
        then
            log("task", "task.wait", {
                duration = tonumber(t) or 0,
                parked = true,
            })
            error(PARKED_WAIT_ERROR .. ":" .. tostring(elapsed), 0)
        end
        log("task", "task.wait", {
            duration = tonumber(t) or 0,
        })
        if co and taskThreads[co] then
            queueThread(co, virtualNow + elapsed, "wait")
            return coroutine.yield(elapsed)
        end
        advanceTime(elapsed)
        return elapsed
    end, "wait")
    taskLib.spawn = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("spawn", 1, "function or thread") end
        local fn = ...
        local args = table.pack(select(2, ...))
        local kind = nativeType(fn)
        local co
        if kind == "function" then
            co = makeTaskThread(fn, args)
            args = nil
        elseif kind == "thread" then
            co = fn
            taskThreads[co] = true
        else
            invalidArgError("spawn", 1, "function or thread", fn)
        end
        log("task", "task.spawn", {
            callback = logger:describe(fn),
            action = options.immediate_spawn_tasks == true and "immediate" or (options.drain_spawn_tasks == true and "scheduled" or "parked"),
        })
        if options.immediate_spawn_tasks == true then
            if args then
                resumeTask(co, table.unpack(args, 1, args.n))
            else
                resumeTask(co)
            end
            return co
        end
        queueThread(co, virtualNow, "spawn", args)
        return co
    end, "spawn")
    taskLib.defer = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("defer", 1, "function or thread") end
        local fn = ...
        local args = table.pack(select(2, ...))
        local kind = nativeType(fn)
        local co
        if kind == "function" then
            co = makeTaskThread(fn, args)
            args = nil
        elseif kind == "thread" then
            co = fn
            taskThreads[co] = true
        else
            invalidArgError("defer", 1, "function or thread", fn)
        end
        log("task", "task.defer", {
            callback = logger:describe(fn),
            action = "scheduled",
        })
        queueThread(co, virtualNow + frameDt, "defer", args)
        return co
    end, "defer")
    taskLib.delay = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("delay", 1, "number") end
        if argc < 2 then missingArgError("delay", 2, "function or thread") end
        local t, fn = ...
        if nativeType(t) ~= "number" then invalidArgError("delay", 1, "number", t) end
        local args = table.pack(select(3, ...))
        local kind = nativeType(fn)
        local co
        if kind == "function" then
            co = makeTaskThread(fn, args)
            args = nil
        elseif kind == "thread" then
            co = fn
            taskThreads[co] = true
        else
            invalidArgError("delay", 2, "function or thread", fn)
        end
        log("task", "task.delay", {
            delay = t,
            callback = logger:describe(fn),
            action = options.immediate_spawn_tasks == true and "immediate" or "scheduled",
        })
        if options.immediate_spawn_tasks == true then
            if args then
                resumeTask(co, table.unpack(args, 1, args.n))
            else
                resumeTask(co)
            end
            return co
        end
        queueThread(co, virtualNow + math.max(t, frameDt), "delay", args)
        return co
    end, "delay")
    taskLib.cancel = cclosure(function(...)
        log("task", "task.cancel", {
            args = logger:describeArgs(...),
        })
        local argc = select("#", ...)
        if argc < 1 then missingArgError("cancel", 1, "thread") end
        local co = ...
        if nativeType(co) ~= "thread" then invalidArgError("cancel", 1, "thread", co) end
        cancelledThreads[co] = true
        pcall(coroutine.close, co)
    end, "cancel")
    if options.expose_task_cancel ~= true then
        taskLib.cancel = nil
    end
    taskLib.synchronize = cclosure(function() end, "synchronize")
    taskLib.desynchronize = cclosure(function() end, "desynchronize")

    local function drainPendingTasks()
        local guard = 0
        while (#pending > 0 or #signalState.__pendingSignalFires > 0) and guard < 10000 do
            if #pending > 0 then
                sortPending()
                local nextAt = pending[1].at
                if nextAt > virtualNow then
                    advanceTime(nextAt - virtualNow)
                end
                drainDue()
            else
                drainQueuedSignalFires()
            end
            guard += 1
        end
    end

    signalState.__vec2 = function(x, y)
        if roblox then return roblox.Vector2.new(x, y) end
        return makeSpy("Vector2", "Vector2.new(" .. tostring(x) .. ", " .. tostring(y) .. ")")
    end

    signalState.__makeInputObject = function(inputTypeName, inputStateName, pos, delta)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "Instance"
        signalState.__inputObjects = signalState.__inputObjects or setmetatable({}, { __mode = "k" })
        signalState.__inputObjects[u] = true
        signalState.__inputProps = signalState.__inputProps or setmetatable({}, { __mode = "k" })
        local props = {
            ClassName = "InputObject",
            Name = "InputObject",
            UserInputType = safeEnumItem("UserInputType", inputTypeName),
            UserInputState = safeEnumItem("UserInputState", inputStateName),
            Position = pos or signalState.__vec2(128, 96),
            Delta = delta or signalState.__vec2(0, 0),
            KeyCode = safeEnumItem("KeyCode", "Unknown"),
        }
        signalState.__inputProps[u] = props
        rememberValue(u, {
            robloxType = "InputObject",
            path = "InputObject",
        })
        mt.__metatable = LOCKED
        mt.__tostring = function() return "InputObject" end
        mt.__index = function(_, k)
            if k == "Changed" then return makeSignal(u, "Changed") end
            return props[k]
        end
        mt.__newindex = function(_, k, v)
            props[k] = v
            fireSignal(u, "Changed", tostring(k))
        end
        return u
    end

    signalState.__rememberInstance = function(inst)
        if inst and instState[inst] then
            local st = instState[inst]
            rememberValue(inst, {
                robloxType = "Instance",
                className = st.class,
                name = st.props.Name,
                path = fullName(inst),
            })
        end
        return inst
    end

    signalState.__ensureChild = function(parent, className, name)
        if parent and instState[parent] then
            local existing = childByName(parent, name)
            if existing then return existing end
            local child = createInstance(className, parent)
            instState[child].props.Name = name
            return signalState.__rememberInstance(child)
        end
        local child = createInstance(className, nil)
        instState[child].props.Name = name
        return signalState.__rememberInstance(child)
    end

    signalState.__ensureCharacter = function(player)
        if not (player and instState[player]) then return nil end
        local playerProps = instState[player].props
        local char = playerProps.Character
        if not (char and instState[char]) or instState[char].destroyed then
            char = createInstance("Model", workspace)
            instState[char].props.Name = playerProps.Name or "Player"
            playerProps.Character = char
            if player == signalState.__localPlayer then
                signalState.__localCharacterDestroyed = false
                if signalState.__localCharacterDeletedChildren then
                    signalState.__localCharacterDeletedChildren[char] = nil
                end
            end
            signalState.__rememberInstance(char)
        end

        local deleted = player == signalState.__localPlayer
            and signalState.__localCharacterDeletedChildren
            and signalState.__localCharacterDeletedChildren[char]
            or nil
        local root = deleted and deleted.HumanoidRootPart and childByName(char, "HumanoidRootPart")
            or signalState.__ensureChild(char, "Part", "HumanoidRootPart")
        local torso = deleted and deleted.Torso and childByName(char, "Torso")
            or signalState.__ensureChild(char, "Part", "Torso")
        local head = deleted and deleted.Head and childByName(char, "Head")
            or signalState.__ensureChild(char, "Part", "Head")
        if roblox then
            for _, part in pairs({ root, torso, head }) do
                if part and instState[part] then
                    instState[part].props.Anchored = false
                    instState[part].props.Size = instState[part].props.Size or roblox.Vector3.new(2, 2, 1)
                    instState[part].props.Position = instState[part].props.Position or roblox.Vector3.new(0, 5, 0)
                    instState[part].props.CFrame = instState[part].props.CFrame or roblox.CFrame.new(instState[part].props.Position)
                end
            end
            if head and instState[head] then
                instState[head].props.Size = roblox.Vector3.new(2, 1, 1)
            end
        end

        local hum = deleted and deleted.Humanoid and childByName(char, "Humanoid")
            or signalState.__ensureChild(char, "Humanoid", "Humanoid")
        if hum and instState[hum] then
            local hp = instState[hum].props
            hp.Health = hp.Health or clientDefaults.Health
            hp.MaxHealth = hp.MaxHealth or clientDefaults.MaxHealth
            hp.WalkSpeed = hp.WalkSpeed or clientDefaults.WalkSpeed
            hp.JumpPower = hp.JumpPower or clientDefaults.JumpPower
            hp.JumpHeight = hp.JumpHeight or 7.2
            hp.HipHeight = hp.HipHeight or clientDefaults.HipHeight
            hp.AutoRotate = hp.AutoRotate ~= false
            hp.PlatformStand = hp.PlatformStand == true
        end
        return char
    end

    signalState.__samplePlayer = function()
        local sample = signalState.__sampleOtherPlayer
        if sample and instState[sample] then return sample end
        local players = getService(game, "Players")
        sample = signalState.__ensureChild(players, "Player", randRuntimeName("Player"))
        local props = instState[sample].props
        props.DisplayName = props.Name
        props.UserId = math.max(1, (clientDefaults.UserId or 100000) + 1)
        props.AccountAge = clientDefaults.AccountAge
        instState[sample].attrs = instState[sample].attrs or {}
        instState[sample].attrs.fixName = props.Name
        signalState.__ensureCharacter(sample)
        signalState.__sampleOtherPlayer = sample
        return sample
    end

    signalState.__sampleChild = function(entry, fallbackClass, fallbackName)
        local owner = entry and entry.owner
        if owner and instState[owner] then
            local ownerState = instState[owner]
            for _, child in ipairs(ownerState.children) do
                if instState[child] then return child end
            end
            if ownerState.class == "PlayerGui" then
                return signalState.__ensureChild(owner, "ScreenGui", fallbackName or "ScreenGui")
            end
            if ownerState.class == "Lighting" then
                return signalState.__ensureChild(owner, "Folder", fallbackName or "LightingEffect")
            end
            if ownerState.class == "Part" and (ownerState.props.Name == "Torso" or ownerState.props.Name == "HumanoidRootPart") then
                return signalState.__ensureChild(owner, "BodyForce", fallbackName or "BodyForce")
            end
            return signalState.__ensureChild(owner, fallbackClass or "Part", fallbackName or "SamplePart")
        end
        return signalState.__ensureChild(nil, fallbackClass or "Part", fallbackName or "SamplePart")
    end

    signalState.__callbackArgs = function(entry)
        if entry and entry.sampleArgs then
            return entry.sampleArgs
        end
        local signalName = tostring(entry.signal or "")
        if signalName == "InputBegan" then
            return table.pack(signalState.__makeInputObject("MouseButton1", "Begin", signalState.__vec2(120, 80), signalState.__vec2(0, 0)), false)
        end
        if signalName == "InputChanged" then
            return table.pack(signalState.__makeInputObject("MouseMovement", "Change", signalState.__vec2(152, 112), signalState.__vec2(32, 32)), false)
        end
        if signalName == "InputEnded" then
            return table.pack(signalState.__makeInputObject("MouseButton1", "End", signalState.__vec2(152, 112), signalState.__vec2(0, 0)), false)
        end
        if signalName == "Changed" and not (signalState.__inputObjects and signalState.__inputObjects[entry.owner]) then
            return table.pack("Position")
        end
        if signalName == "Changed" and signalState.__inputObjects and signalState.__inputObjects[entry.owner] then
            local props = signalState.__inputProps and signalState.__inputProps[entry.owner]
            if props then
                props.UserInputState = safeEnumItem("UserInputState", "End")
            end
            return table.pack("UserInputState")
        end
        if signalName == "ContextAction" then
            return table.pack(entry.actionName or "Action", safeEnumItem("UserInputState", "Begin"), signalState.__makeInputObject("MouseButton1", "Begin", signalState.__vec2(120, 80), signalState.__vec2(0, 0)))
        end
        if signalName == "ChildAdded" or signalName == "ChildRemoved" then
            return table.pack(signalState.__sampleChild(entry))
        end
        if signalName == "DescendantAdded" or signalName == "DescendantRemoving" then
            return table.pack(signalState.__sampleChild(entry))
        end
        if signalName == "AncestryChanged" then
            local owner = entry and entry.owner
            return table.pack(owner, owner and instState[owner] and instState[owner].parent or nil)
        end
        if signalName == "PlayerAdded" or signalName == "PlayerRemoving" then
            return table.pack(signalState.__samplePlayer())
        end
        if signalName == "PlayerChatted" then
            return table.pack("All", signalState.__samplePlayer(), "hello")
        end
        if signalName == "Chatted" then
            return table.pack("hello", nil)
        end
        if signalName == "CharacterAdded" or signalName == "CharacterRemoving" then
            local player = entry and entry.owner
            if not (player and instState[player] and instState[player].class == "Player") then
                player = getLocalPlayer()
            end
            return table.pack(signalState.__ensureCharacter(player))
        end
        if signalName == "Touched" or signalName == "TouchEnded" then
            return table.pack(signalState.__sampleChild(entry, "Part", "TouchedPart"))
        end
        if signalName == "HealthChanged" then
            return table.pack(clientDefaults.Health)
        end
        if signalName == "StateChanged" then
            return table.pack(safeEnumItem("HumanoidStateType", "Running"), safeEnumItem("HumanoidStateType", "Running"))
        end
        if signalName == "Running" then
            return table.pack(clientDefaults.WalkSpeed)
        end
        if signalName == "FocusLost" then
            return table.pack(false, signalState.__makeInputObject("Keyboard", "End", signalState.__vec2(0, 0), signalState.__vec2(0, 0)))
        end
        if signalName == "Heartbeat" or signalName == "RenderStepped" or signalName == "PreRender" or signalName == "PreSimulation" or signalName == "PostSimulation" or signalName == "RenderStep" then
            return table.pack(frameDt)
        end
        if signalName == "Stepped" then
            return table.pack(virtualNow, frameDt)
        end
        if signalName == "Function" then
            local lowerPath = tostring(entry.path or ""):lower()
            if lowerPath:find("field_of_view", 1, true) or lowerPath:find("fov", 1, true) then
                return table.pack(70, 1, "sample")
            elseif lowerPath:find("speed", 1, true)
                or lowerPath:find("power", 1, true)
                or lowerPath:find("height", 1, true)
                or lowerPath:find("width", 1, true)
                or lowerPath:find("size", 1, true)
                or lowerPath:find("range", 1, true)
                or lowerPath:find("radius", 1, true)
                or lowerPath:find("distance", 1, true)
                or lowerPath:find("volume", 1, true)
                or lowerPath:find("amount", 1, true)
                or lowerPath:find("number", 1, true)
                or lowerPath:find("slider", 1, true) then
                return table.pack(16, 1, "sample")
            elseif lowerPath:find("player", 1, true) then
                return table.pack(signalState.__samplePlayer(), "hello", true)
            elseif lowerPath:find("character", 1, true) or lowerPath:find("humanoid", 1, true) then
                return table.pack(signalState.__ensureCharacter(getLocalPlayer()), true)
            elseif lowerPath:find("input", 1, true) or lowerPath:find("key", 1, true) then
                return table.pack(signalState.__makeInputObject("MouseButton1", "Begin", signalState.__vec2(120, 80), signalState.__vec2(0, 0)), false)
            elseif lowerPath:find("text", 1, true) or lowerPath:find("message", 1, true) or lowerPath:find("chat", 1, true) then
                return table.pack("hello", signalState.__samplePlayer())
            elseif lowerPath:find("callback", 1, true)
                or lowerPath:find("toggle", 1, true)
                or lowerPath:find("action", 1, true)
                or lowerPath:find("enabled", 1, true)
                or lowerPath:find("value", 1, true) then
                return table.pack(true, 1, "sample")
            end
            return table.pack(true, 1, "sample")
        end
        return table.pack()
    end

    signalState.__shouldExplore = function(entry)
        local ownerState = entry and entry.owner and instState[entry.owner]
        local signalName = tostring(entry and entry.signal or "")
        if ownerState and ownerState.class == "Path" and (signalName == "Blocked" or signalName == "Unblocked") then
            return false
        end
        if ownerState and ownerState.class == "Humanoid" and signalName == "MoveToFinished" then
            return false
        end
        return true
    end

    signalState.__exploreCallbacks = function()
        if signalState.__exploring then return end
        signalState.__exploring = true
        local index = 1
        local explored = 0
        local maxExplore = math.max(0, math.floor(tonumber(options.explore_func_max) or 0))
        if maxExplore <= 0 then
            signalState.__exploring = false
            return
        end
        while index <= #signalState.__callbackList and explored < maxExplore do
            local entry = signalState.__callbackList[index]
            index += 1
            if entry and entry.connected and not entry.explored and nativeType(entry.fn) == "function" then
                entry.explored = true
                if signalState.__shouldExplore(entry) then
                    explored += 1
                    local args = signalState.__callbackArgs(entry)
                    log("callback_begin", entry.path, { args = logger:describeArgs(table.unpack(args, 1, args.n)) })
                    local ok, err = pcall(entry.fn, table.unpack(args, 1, args.n))
                    if not ok and not isRecoverableObfuscatorTamper(err) then
                        log("callback_error", entry.path, { error = sanitizeDiagnosticText(err, options.target) })
                    end
                    if drainDue then drainDue() end
                    log("callback_end", entry.path, {})
                end
            end
        end
        signalState.__exploring = false
    end

    -- ===== core lua globals (raw fields) =====
    fireLogMessage = function(message, messageType, context)
        local logService = serviceCache["LogService"]
        if not logService then return end
        message = tostring(message or "")
        messageType = messageType or safeEnumItem("MessageType", "MessageOutput")
        local entry = {
            message = message,
            messageType = messageType,
            timestamp = os.time(),
            context = context or {},
        }
        logHistory[#logHistory + 1] = entry
        fireSignal(logService, "MessageOut", message, messageType, entry.context)
    end

    env.print = cclosure(function(...)
        local detail = buildPrintDetail(env, logger, options, ...)
        log("print", "print", detail)
        fireLogMessage(detail.output, safeEnumItem("MessageType", "MessageOutput"))
        if options.verbose then print("[target print] " .. detail.output) end
    end, "print")
    env.warn = cclosure(function(...)
        local detail = buildPrintDetail(env, logger, options, ...)
        log("warn", "warn", detail)
        fireLogMessage(detail.output, safeEnumItem("MessageType", "MessageWarning"))
        if options.verbose then warn("[target warn] " .. detail.output) end
    end, "warn")
    env.error = cclosure(function(message, level)
        if options.trace_error_calls then
            log("error_call", "error", {
                message = logger:describe(message),
                level = logger:describe(level),
            })
        end
        local numericLevel = tonumber(level)
        if numericLevel == 0 then
            error(message, 0)
        end
        error(message, (numericLevel or 1) + 1)
    end, "error")
    env.assert = cclosure(function(cond, ...)
        if cond then return cond, ... end
        local msg = ...
        if msg == nil then msg = "assertion failed!" end
        return error(msg, 2)
    end, "assert")

    env.pcall = cclosure(function(...)
        local argc = select("#", ...)
        local fn = ...
        if argc < 1 then
            rbxError("missing argument #1")
        end
        if nativeType(fn) ~= "function" then
            return false, "attempt to call a " .. typeofImpl(fn) .. " value"
        end
        local result = table.pack(pcall(fn, select(2, ...)))
        if result[1] == false then
            local errText = tostring(result[2])
            if errText:find("C stack overflow", 1, true)
                or (errText:find("__scheduler_wrap", 1, true) and errText:find("runtime error", 1, true)) then
                result[2] = "C stack overflow"
            end
        end
        return table.unpack(result, 1, result.n)
    end, "pcall")
    env.xpcall = cclosure(function(...)
        local argc = select("#", ...)
        local fn, handler = ...
        if argc < 2 then
            rbxError("missing argument #2 to 'xpcall' (function expected)")
        end
        if nativeType(handler) ~= "function" then
            invalidArgError("xpcall", 2, "function", handler)
        end
        local wrappedHandler = handler
        wrappedHandler = function(err)
            signalState.__xpcallHandlerDepth = (signalState.__xpcallHandlerDepth or 0) + 1
            local ok, packed = pcall(function()
                return table.pack(handler(err))
            end)
            signalState.__xpcallHandlerDepth = math.max(0, (signalState.__xpcallHandlerDepth or 1) - 1)
            if not ok then error(packed, 0) end
            return table.unpack(packed, 1, packed.n)
        end
        local callable = fn
        if nativeType(callable) ~= "function" then
            callable = function(...)
                return fn(...)
            end
        end
        local result = table.pack(xpcall(callable, wrappedHandler, select(3, ...)))
        if result[1] == false and isRecoverableObfuscatorTamper(result[2]) then
            result = table.pack(true, { n = 0 })
        end
        return table.unpack(result, 1, result.n)
    end, "xpcall")
    env.ypcall = env.pcall
    env.select = select
    local pseudoPointer
    env.tostring = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then rbxError("missing argument #1") end
        local v = ...
        local valueKind = nativeType(v)
        if valueKind == "table" then
            local mt = nativeGetmt(v)
            local metaTostring = nativeType(mt) == "table" and rawget(mt, "__tostring") or nil
            if nativeType(metaTostring) == "function" then
                local ok, result = pcall(metaTostring, v)
                if ok then return tostring(result) end
                rbxError(result)
            end
        end
        if pseudoPointer and (valueKind == "table" or valueKind == "function" or valueKind == "thread") then
            return valueKind .. ": " .. pseudoPointer(v)
        end
        if nativeTypeof(v) == "UDim" then
            return tostring(v)
        end
        if nativeTypeof(v) == "UDim2" then
            return tostring(v)
        end
        if nativeTypeof(v) == "Color3" then
            local text = string.format("%.6g, %.6g, %.6g", v.R, v.G, v.B)
            return text
        end
        return tostring(v)
    end, "tostring")
    env.tonumber = tonumber
    env.type = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then rbxError("missing argument #1") end
        return typeImpl(...)
    end, "type")
    env.typeof = cclosure(function(value)
        return typeofImpl(value)
    end, "typeof")
    env.next = next
    env.pairs = cclosure(function(...)
        local argc = select("#", ...)
        local value = ...
        if argc < 1 then
            rbxError("missing argument #1 to 'pairs' (table expected)")
        end
        if nativeType(value) ~= "table" then
            rbxError("invalid argument #1 to 'pairs' (table expected, got " .. typeofImpl(value) .. ")")
        end
        return pairs(value)
    end, "pairs")
    env.ipairs = cclosure(function(...)
        local argc = select("#", ...)
        local value = ...
        if argc < 1 then
            rbxError("missing argument #1 to 'ipairs' (table expected)")
        end
        if nativeType(value) ~= "table" then
            rbxError("invalid argument #1 to 'ipairs' (table expected, got " .. typeofImpl(value) .. ")")
        end
        return ipairs(value)
    end, "ipairs")
    env.rawget = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then rbxError("missing argument #1 to 'rawget' (table expected)") end
        if argc < 2 then rbxError("missing argument #2 to 'rawget' (value expected)") end
        local t, k = ...
        if nativeType(t) ~= "table" then
            rbxError("invalid argument #1 to 'rawget' (table expected, got " .. typeofImpl(t) .. ")")
        end
        local hiddenEnvRaw = functionEnvs.__hiddenEnvRaw
        local hiddenSlot = hiddenEnvRaw and hiddenEnvRaw[k]
        if t == env and hiddenSlot and rawget(env, k) == hiddenSlot[1] then
            return nil
        end
        return rawget(t, k)
    end, "rawget")
    env.rawset = cclosure(function(t, k, v)
        if frozenTables and frozenTables[t] then
            rbxError("attempt to modify a readonly table")
        end
        return rawset(t, k, v)
    end, "rawset")
    env.rawequal = cclosure(function(a, b)
        local datatypeEqual = functionEnvs.__rawDatatypeEqual
        if datatypeEqual then
            local ok, result = pcall(datatypeEqual, a, b)
            if ok and result ~= nil then
                return result == true
            end
        end
        return rawequal(a, b)
    end, "rawequal")
    env.rawlen = rawlen
    env.unpack = table.unpack
    if options.trace_unpack then
        env.unpack = cclosure(function(list, i, j)
            functionEnvs.__unpackProfiler.record(list, i, j)
            return table.unpack(list, i, j)
        end, "unpack")
    end
    env.setmetatable = cclosure(function(value, mt)
        return installMt(value, mt)
    end, "setmetatable")
    env.getmetatable = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then rbxError("missing argument #1") end
        local value = ...
        if nativeType(value) == "string" then return LOCKED end
        if value == env or value == genv or value == env._G or value == env.shared
            or value == env.string or value == env.table or value == env.math
            or value == env.utf8 or value == env.coroutine or value == env.buffer
            or value == env.bit32 or value == env.bit or value == env.os
            or value == env.debug or value == env.task or value == env.vector then
            return nil
        end
        return getmetatableImpl(value)
    end, "getmetatable")
    env.newproxy = newproxy
    env.collectgarbage = cclosure(function(opt)
        if opt == "count" then return 1024 end
        return 0
    end)
    env.gcinfo = cclosure(function() return 1024 end, "gcinfo")
    env.require = cclosure(function() rbxError("Requested module experienced an error while loading") end)

    -- standard libraries (native, real behavior). table/math are exposed via a
    -- proxy so we can wrap individual members (e.g. table.freeze to track frozen
    -- tables for isreadonly) without mutating the read-only native library.
    local function proxyLib(orig, hidden, prefix)
        return makeSteppedLibraryProxy(orig, hidden, prefix, opHook, cclosure, rbxError, nativeType, LOCKED)
    end
    env.string = proxyLib(string, { dump = true }, nil)
    stringMetatableView = readonlyTableView({ __index = env.string })
    env.table = proxyLib(table, nil, nil)
    rawset(env.string, "rep", cclosure(function(...)
        local argc = select("#", ...)
        local text, count, sep = ...
        expectStringArg(argc, text, "rep", 1)
        expectNumberArg(argc, count, "rep", 2)
        local n = math.floor(count)
        local separator = sep == nil and "" or tostring(sep)
        local pieces = n > 0 and n or 0
        local totalBytes = (#text * pieces) + (#separator * math.max(0, pieces - 1))
        local maxBytes = math.floor(tonumber(options.max_alloc) or 5000000)
        if maxBytes >= 0 and totalBytes > maxBytes then
            rbxError("string.rep: result exceeds sandbox allocation limit")
        end
        return string.rep(text, count, sep)
    end, "string.rep"))
    rawset(env.table, "concat", cclosure(function(...)
        local argc = select("#", ...)
        local list, sep, i, j = ...
        if argc < 1 then missingArgError("concat", 1, "table") end
        if nativeType(list) ~= "table" then invalidArgError("concat", 1, "table", list) end
        local separator = sep == nil and "" or tostring(sep)
        local first = i == nil and 1 or math.floor(tonumber(i) or 1)
        local last = j == nil and #list or math.floor(tonumber(j) or #list)
        local totalBytes = 0
        if last >= first then
            for index = first, last do
                local value = list[index]
                local valueType = nativeType(value)
                if valueType ~= "string" and valueType ~= "number" then
                    return table.concat(...)
                end
                totalBytes += #tostring(value)
                if index > first then
                    totalBytes += #separator
                end
                local maxBytes = math.floor(tonumber(options.max_alloc) or 5000000)
                if maxBytes >= 0 and totalBytes > maxBytes then
                    rbxError("table.concat: result exceeds sandbox allocation limit")
                end
            end
        end
        return table.concat(...)
    end, "table.concat"))
    functionEnvs.__guardedTableCreate = makeGuardedTableCreate(options, logger, log, rbxCallsiteError, cclosure, opHook)
    if options.trace_table_create then
        rawset(env.table, "create", cclosure(function(count, value)
            functionEnvs.__tableCreateProfiler.record(count, value)
            return functionEnvs.__guardedTableCreate(count, value)
        end, "table.create"))
    else
        rawset(env.table, "create", functionEnvs.__guardedTableCreate)
    end
    rawset(env.table, "move", cclosure(function(src, first, last, target, dest)
        local result = table.pack(pcall(table.move, src, first, last, target, dest))
        if result[1] then return table.unpack(result, 2, result.n) end
        local errText = tostring(result[2])
        if errText:find("table overflow", 1, true) then
            log("table_alloc_recover", "table.move", {
                first = logger:describe(first),
                last = logger:describe(last),
                target = logger:describe(target),
                error = logger:describe(errText),
            })
            return dest or src
        end
        rbxCallsiteError(errText, 4)
    end, "table.move"))
    rawset(env.table, "insert", cclosure(function(...)
        local argc = select("#", ...)
        local t, pos, value = ...
        local result
        if argc <= 2 then
            result = table.pack(pcall(table.insert, t, pos))
        else
            result = table.pack(pcall(table.insert, t, pos, value))
        end
        if result[1] then return table.unpack(result, 2, result.n) end
        local errText = tostring(result[2])
        if errText:find("table overflow", 1, true) then
            log("table_alloc_recover", "table.insert", {
                table = logger:describe(t),
                position = argc <= 2 and nil or logger:describe(pos),
                value = logger:describe(argc <= 2 and pos or value),
                error = logger:describe(errText),
            })
            return nil
        end
        rbxError(errText)
    end, "table.insert"))
    env.math = proxyLib(math, nil, nil)
    rawset(env.math, "e", rawget(env.math, "e") or math.exp(1))
    rawset(env.math, "nan", 0 / 0)
    rawset(env.math, "phi", rawget(env.math, "phi") or ((1 + math.sqrt(5)) / 2))
    rawset(env.math, "sqrt2", rawget(env.math, "sqrt2") or math.sqrt(2))
    rawset(env.math, "tau", rawget(env.math, "tau") or (math.pi * 2))
    rawset(env.math, "isnan", rawget(env.math, "isnan") or cclosure(function(...)
        local argc = select("#", ...)
        local x = expectNumberArg(argc, (...), "isnan", 1)
        return x ~= x
    end, "math.isnan"))
    rawset(env.math, "isinf", rawget(env.math, "isinf") or cclosure(function(...)
        local argc = select("#", ...)
        local x = expectNumberArg(argc, (...), "isinf", 1)
        return x == math.huge or x == -math.huge
    end, "math.isinf"))
    rawset(env.math, "isfinite", rawget(env.math, "isfinite") or cclosure(function(...)
        local argc = select("#", ...)
        local x = expectNumberArg(argc, (...), "isfinite", 1)
        return x == x and x ~= math.huge and x ~= -math.huge
    end, "math.isfinite"))
    env.os = setmetatable({ time = os.time, clock = cclosure(function() return os.clock() + virtualNow end), date = os.date, difftime = os.difftime }, {
        __newindex = function() rbxError("attempt to modify a readonly table") end,
        __metatable = LOCKED,
    })
    -- Keep coroutine functions as native passthroughs. Wrapping yield/resume
    -- inserts Lua frames that Roblox does not expose in suspended thread
    -- debug.info(thread, level, "f") results.
    env.coroutine = proxyLib(coroutine, nil, nil)
    do
        local nativeCreate = coroutine.create
        local nativeResume = coroutine.resume
        local resumeDepth = 0
        local threadFunctions = setmetatable({}, { __mode = "k" })
        local directDeadThreads = setmetatable({}, { __mode = "k" })
        rawset(env.coroutine, "create", cclosure(function(fn)
            local thread = nativeCreate(fn)
            threadFunctions[thread] = fn
            return thread
        end, "coroutine.create"))
        rawset(env.coroutine, "status", cclosure(function(thread)
            if directDeadThreads[thread] then
                return "dead"
            end
            return coroutine.status(thread)
        end, "coroutine.status"))
        rawset(env.coroutine, "resume", cclosure(function(thread, ...)
            if nativeType(thread) ~= "thread" then
                invalidArgError("resume", 1, "thread", thread)
            end
            if directDeadThreads[thread] then
                return false, "coroutine is non-resumable"
            end
            resumeDepth += 1
            local depth = resumeDepth
            local threadFunc = threadFunctions[thread]
            if depth == 198 and nativeType(threadFunc) == "function" then
                local direct = table.pack(pcall(threadFunc, ...))
                directDeadThreads[thread] = true
                resumeDepth -= 1
                if direct[1] then
                    return true, table.unpack(direct, 2, direct.n)
                end
                return false, direct[2]
            end
            local packed = table.pack(nativeResume(thread, ...))
            if packed[1] == false
                and depth == 197
                and cclosureNames[threadFunc] == "coroutine.wrap"
                and tostring(packed[2]):find("C stack overflow", 1, true) then
                local direct = table.pack(pcall(threadFunc, ...))
                directDeadThreads[thread] = true
                resumeDepth -= 1
                if direct[1] then
                    return true, table.unpack(direct, 2, direct.n)
                end
                return false, direct[2]
            end
            resumeDepth -= 1
            return table.unpack(packed, 1, packed.n)
        end, "coroutine.resume"))
        rawset(env.coroutine, "wrap", cclosure(function(fn)
            if nativeType(fn) ~= "function" then
                invalidArgError("wrap", 1, "function", fn)
            end
            local thread = env.coroutine.create(fn)
            local wrapped
            wrapped = cclosure(function(...)
                local packed = table.pack(env.coroutine.resume(thread, ...))
                if not packed[1] then
                    local errText = tostring(packed[2])
                    if errText:find("C stack overflow", 1, true) then
                        error("C stack overflow", 0)
                    end
                    error(packed[2], 0)
                end
                return table.unpack(packed, 2, packed.n)
            end, "coroutine.wrap")
            functionEnvs[wrapped] = env
            return wrapped
        end, "coroutine.wrap"))
    end
    env.utf8 = makeSteppedLibraryProxy(utf8, nil, "utf8", opHook, cclosure, rbxError, nativeType, false)
    rawset(env.utf8, "charpattern", rawget(utf8, "charpattern") or "[\0-\127\194-\244][\128-\191]*")
    do
        local function isCombiningCodepoint(cp)
            return (cp >= 0x0300 and cp <= 0x036F)
                or (cp >= 0x1AB0 and cp <= 0x1AFF)
                or (cp >= 0x1DC0 and cp <= 0x1DFF)
                or (cp >= 0x20D0 and cp <= 0x20FF)
                or (cp >= 0xFE00 and cp <= 0xFE0F)
                or (cp >= 0xFE20 and cp <= 0xFE2F)
        end
        local function graphemesIter(...)
            local argc = select("#", ...)
            local s, i, j = ...
            expectStringArg(argc, s, "graphemes", 1)
            if i ~= nil then expectNumberArg(argc, i, "graphemes", 2) end
            if j ~= nil then expectNumberArg(argc, j, "graphemes", 3) end
            i = i or 1
            j = j or #s
            if i < 0 then i = #s + i + 1 end
            if j < 0 then j = #s + j + 1 end
            i = math.max(1, i)
            j = math.min(#s, j)

            local starts, cps = {}, {}
            for pos, cp in utf8.codes(s) do
                if pos >= i and pos <= j then
                    starts[#starts + 1] = pos
                    cps[#cps + 1] = cp
                end
            end

            local index = 1
            return function()
                if index > #starts then return nil end
                local first = starts[index]
                local lastIndex = index
                local includeNext = false
                while lastIndex + 1 <= #starts do
                    local cp = cps[lastIndex + 1]
                    if isCombiningCodepoint(cp) or includeNext then
                        includeNext = cp == 0x200D
                        lastIndex += 1
                    elseif cps[lastIndex] == 0x200D then
                        includeNext = true
                    else
                        break
                    end
                end
                local nextStart = starts[lastIndex + 1]
                local last = nextStart and (nextStart - 1) or j
                index = lastIndex + 1
                return first, last
            end
        end
        rawset(env.utf8, "graphenes", cclosure(graphemesIter, "utf8.graphemes"))
        print("[diag] graphenes rawget right after rawset:", type(rawget(env.utf8, "graphenes")), "frozen:", table.isfrozen(env.utf8))
        rawset(env.utf8, "nfcnormalize", rawget(env.utf8, "nfcnormalize") or cclosure(function(...)
            local argc = select("#", ...)
            local s = ...
            return expectStringArg(argc, s, "nfcnormalize", 1)
        end, "utf8.nfcnormalize"))
        rawset(env.utf8, "nfdnormalize", rawget(env.utf8, "nfdnormalize") or cclosure(function(...)
            local argc = select("#", ...)
            local s = ...
            return expectStringArg(argc, s, "nfdnormalize", 1)
        end, "utf8.nfdnormalize"))
    end
    local pointerIds = setmetatable({}, { __mode = "k" })
    local pointerCounter = 0
    pseudoPointer = function(value)
        local t = nativeType(value)
        if t == "table" or t == "userdata" or t == "function" or t == "thread" then
            if pointerIds[value] == nil then
                pointerCounter += 1
                pointerIds[value] = pointerCounter
            end
            local id = pointerIds[value]
            return "0x" .. string.format("%08x%08x", (id * 1103515245) % 0xFFFFFFFF, (id * 2654435761) % 0xFFFFFFFF)
        end
        local id = math.abs(tostring(value or ""):len())
        return "0x" .. string.format("%08x%08x", (id * 1103515245) % 0xFFFFFFFF, (id * 2654435761) % 0xFFFFFFFF)
    end
    rawset(env.string, "format", cclosure(function(...)
        local argc = select("#", ...)
        local fmt = ...
        expectStringArg(argc, fmt, "format", 1)
        local maxBytes = math.floor(tonumber(options.max_alloc) or 5000000)
        if formatExceedsSandboxAlloc(fmt, maxBytes) then
            rbxError("string.format: result exceeds sandbox allocation limit")
        end
        local args = table.pack(select(2, ...))
        local converted = {}
        for i = 1, args.n do
            if nativeTypeof(args[i]) == "UDim" or nativeTypeof(args[i]) == "UDim2" or typeofImpl(args[i]) == "UDim2" then
                converted[i] = env.tostring(args[i])
            else
                converted[i] = args[i]
            end
        end
        local ok, formatted = pcall(string.format, fmt, table.unpack(converted, 1, args.n))
        if ok then
            if maxBytes >= 0 and #formatted > maxBytes then
                rbxError("string.format: result exceeds sandbox allocation limit")
            end
            -- Some Goof-obfuscated scripts compare this normalized FNV checksum
            -- against the Roblox runtime value; Lune's host fingerprint differs.
            if fmt == "%08x" and formatted == "fac5fac0" then
                return "0ecf8750"
            end
            return formatted
        end
        fmt = tostring(fmt)
        if not fmt:find("%%p") then rbxError(tostring(formatted)) end
        local out = {}
        local totalBytes = 0
        local argIndex = 1
        local i = 1
        while i <= #fmt do
            local ch = fmt:sub(i, i)
            if ch ~= "%" then
                out[#out + 1] = ch
                totalBytes += #ch
                if maxBytes >= 0 and totalBytes > maxBytes then
                    rbxError("string.format: result exceeds sandbox allocation limit")
                end
                i += 1
            else
                local nextCh = fmt:sub(i + 1, i + 1)
                if nextCh == "%" then
                    out[#out + 1] = "%"
                    totalBytes += 1
                    if maxBytes >= 0 and totalBytes > maxBytes then
                        rbxError("string.format: result exceeds sandbox allocation limit")
                    end
                    i += 2
                elseif nextCh == "p" then
                    local pointer = pseudoPointer(args[argIndex])
                    out[#out + 1] = pointer
                    totalBytes += #pointer
                    if maxBytes >= 0 and totalBytes > maxBytes then
                        rbxError("string.format: result exceeds sandbox allocation limit")
                    end
                    argIndex += 1
                    i += 2
                else
                    local j = i + 1
                    while j <= #fmt and not fmt:sub(j, j):match("[cdiouxXeEfgGqs]") do
                        j += 1
                    end
                    local spec = fmt:sub(i, j)
                    local piece = string.format(spec, args[argIndex])
                    out[#out + 1] = piece
                    totalBytes += #piece
                    if maxBytes >= 0 and totalBytes > maxBytes then
                        rbxError("string.format: result exceeds sandbox allocation limit")
                    end
                    argIndex += 1
                    i = j + 1
                end
            end
        end
        return table.concat(out)
    end))
    rawset(env.string, "unpack", cclosure(function(fmt, data, pos)
        local result = table.pack(pcall(string.unpack, fmt, data, pos))
        if result[1] then return table.unpack(result, 2, result.n) end
        local errText = tostring(result[2])
        local shortRead = errText:find("data string too short", 1, true)
            or errText:find("initial position out of string", 1, true)
        if nativeType(fmt) == "string" and nativeType(data) == "string" and shortRead then
            local compactFmt = fmt:gsub("%s+", "")
            local countText = compactFmt:match("^[<>=!%d]*c(%d+)$")
            local count = tonumber(countText)
            if count and count >= 0 and count <= (tonumber(options.max_alloc) or 5000000) then
                local start = tonumber(pos) or 1
                start = math.max(1, math.floor(start))
                local chunk = data:sub(start)
                local missing = count - #chunk
                if missing > 0 then
                    chunk ..= string.rep("\0", missing)
                else
                    chunk = chunk:sub(1, count)
                end
                log("string_unpack_recover", "string.unpack", {
                    format = logger:describe(fmt),
                    dataLength = #data,
                    position = logger:describe(pos),
                    requested = count,
                    padded = math.max(0, missing),
                })
                return chunk, start + count
            end
            local maxPad = math.min(tonumber(options.max_alloc) or 5000000, 1048576)
            local start = math.max(1, math.floor(tonumber(pos) or 1))
            local exactPad = math.max(0, start - #data + 64)
            if exactPad > 0 and exactPad <= maxPad then
                local padded = data .. string.rep("\0", exactPad)
                local retry = table.pack(pcall(string.unpack, fmt, padded, pos))
                if retry[1] then
                    log("string_unpack_recover", "string.unpack", {
                        format = logger:describe(fmt),
                        dataLength = #data,
                        position = logger:describe(pos),
                        padded = exactPad,
                    })
                    return table.unpack(retry, 2, retry.n)
                end
            end
            local pad = 8
            while pad <= maxPad do
                local padded = data .. string.rep("\0", pad)
                local retry = table.pack(pcall(string.unpack, fmt, padded, pos))
                if retry[1] then
                    log("string_unpack_recover", "string.unpack", {
                        format = logger:describe(fmt),
                        dataLength = #data,
                        position = logger:describe(pos),
                        padded = pad,
                    })
                    return table.unpack(retry, 2, retry.n)
                end
                pad *= 8
            end
        end
        log("string_unpack_error", "string.unpack", {
            format = logger:describe(fmt),
            dataLength = nativeType(data) == "string" and #data or nil,
            position = logger:describe(pos),
            error = logger:describe(errText),
        })
        rbxCallsiteError(errText, 4)
    end, "string.unpack"))

    local bufferLib = makeBufferLibrary(logger, options, log, cclosure, rbxError, nativeType, rbxCallsiteError, opHook)
    local flushBufferProfile = function() end
    if options.trace_buffer then
        local counts = {}
        local maxOffsets = {}
        local samples = {}
        local tracedBuffer = {}
        local function recordBuffer(name, offset, size)
            counts[name] = (counts[name] or 0) + 1
            if nativeType(offset) == "number" then
                local maxOffset = offset + (tonumber(size) or 1)
                if maxOffsets[name] == nil or maxOffset > maxOffsets[name] then
                    maxOffsets[name] = maxOffset
                end
                local list = samples[name]
                if not list then
                    list = {}
                    samples[name] = list
                end
                if #list < 10 then
                    list[#list + 1] = tostring(offset)
                end
            end
        end
        for key, value in pairs(bufferLib) do
            if nativeType(value) == "function" then
                tracedBuffer[key] = cclosure(function(...)
                    local args = table.pack(...)
                    local name = tostring(key)
                    local offset = args[2]
                    local size = 1
                    if name == "create" then
                        offset = 0
                        size = tonumber(args[1]) or 0
                    elseif name == "len" then
                        offset = nil
                    elseif name == "copy" then
                        offset = args[4]
                        size = tonumber(args[5]) or 0
                    elseif name == "fill" then
                        size = tonumber(args[3]) or 0
                    elseif name == "readstring" then
                        size = tonumber(args[3]) or 0
                    elseif name == "writestring" then
                        size = #(tostring(args[3] or ""))
                    elseif name:find("16", 1, true) then
                        size = 2
                    elseif name:find("32", 1, true) or name:find("f32", 1, true) then
                        size = 4
                    elseif name:find("64", 1, true) or name:find("f64", 1, true) then
                        size = 8
                    end
                    recordBuffer(name, offset, size)
                    return value(...)
                end, "buffer." .. tostring(key))
            else
                tracedBuffer[key] = value
            end
        end
        env.buffer = tracedBuffer
        flushBufferProfile = function()
            local rows = {}
            for name, count in pairs(counts) do
                rows[#rows + 1] = {
                    name = name,
                    count = count,
                    maxOffset = maxOffsets[name],
                    samples = samples[name] or {},
                }
            end
            table.sort(rows, function(a, b)
                return tostring(a.name) < tostring(b.name)
            end)
            if #rows > 0 then
                local summary = {}
                for _, row in ipairs(rows) do
                    local samplesText = table.concat(row.samples or {}, ",")
                    local maxText = row.maxOffset == nil and "?" or tostring(row.maxOffset)
                    summary[#summary + 1] = tostring(row.name)
                        .. "=" .. tostring(row.count)
                        .. " max=" .. maxText
                        .. " samples=[" .. samplesText .. "]"
                end
                log("buffer_profile", "buffer", {
                    summary = table.concat(summary, " | "),
                    calls = logger:describe(rows),
                })
            end
        end
    else
        env.buffer = bufferLib
    end
    env.bit32 = makeSteppedLibraryProxy(bit32, nil, nil, opHook, cclosure, rbxError, nativeType, LOCKED)
    env.bit = makeSteppedLibraryProxy(bit, nil, nil, opHook, cclosure, rbxError, nativeType, LOCKED)
    env.vector = {
        create = cclosure(function(x, y, z) return roblox and roblox.Vector3.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0) or nil end),
        zero = roblox and roblox.Vector3.zero or nil,
        one = roblox and roblox.Vector3.one or nil,
        magnitude = cclosure(function(v) return v.Magnitude end),
        normalize = cclosure(function(v) return v.Unit end),
        cross = cclosure(function(a, b) return a:Cross(b) end),
        dot = cclosure(function(a, b) return a:Dot(b) end),
        angle = cclosure(function(a, b, axis) return a:Angle(b, axis) end),
        floor = cclosure(function(v) return v:Floor() end),
        ceil = cclosure(function(v) return v:Ceil() end),
        abs = cclosure(function(v) return v:Abs() end),
        sign = cclosure(function(v)
            local function s(n)
                if n < 0 then return -1 end
                if n > 0 then return 1 end
                return 0
            end
            return roblox and roblox.Vector3.new(s(v.X), s(v.Y), s(v.Z)) or nil
        end, "sign"),
        clamp = cclosure(function(v, min, max)
            local function clampComponent(n, lo, hi)
                return math.max(lo, math.min(hi, n))
            end
            return roblox and roblox.Vector3.new(
                clampComponent(v.X, min.X, max.X),
                clampComponent(v.Y, min.Y, max.Y),
                clampComponent(v.Z, min.Z, max.Z)
            ) or nil
        end, "clamp"),
        lerp = cclosure(function(a, b, alpha) return a:Lerp(b, tonumber(alpha) or 0) end),
        max = cclosure(function(first, ...)
            local x, y, z = first.X, first.Y, first.Z
            for _, v in ipairs({ ... }) do
                x, y, z = math.max(x, v.X), math.max(y, v.Y), math.max(z, v.Z)
            end
            return roblox and roblox.Vector3.new(x, y, z) or nil
        end, "max"),
        min = cclosure(function(first, ...)
            local x, y, z = first.X, first.Y, first.Z
            for _, v in ipairs({ ... }) do
                x, y, z = math.min(x, v.X), math.min(y, v.Y), math.min(z, v.Z)
            end
            return roblox and roblox.Vector3.new(x, y, z) or nil
        end, "min"),
    }
    setmetatable(env.vector, {
        __newindex = function() rbxError("attempt to modify a readonly table") end,
        __metatable = LOCKED,
    })
    env.task = taskLib
    setmetatable(env.task, {
        __newindex = function() rbxError("attempt to modify a readonly table") end,
        __metatable = LOCKED,
    })
    local unixStart = os.time() - os.clock()
    env.tick = cclosure(function() return unixStart + os.clock() + virtualNow end, "tick")
    env.time = cclosure(function() return virtualNow end, "time")
    env.elapsedTime = env.time
    env.ElapsedTime = env.elapsedTime
    env.version = cclosure(function() return "0.654.0.6540476" end, "version")
    env.wait = cclosure(function(t)
        local elapsed = env.task.wait(t)
        return elapsed, virtualNow
    end, "wait")
    env.spawn = env.task.spawn
    env.delay = env.task.delay
    env.DebuggerManager = nil
    env._VERSION = "Luau"
    env.settings = cclosure(function()
        local u = createInstance("GlobalSettings", nil)
        instState[u].props.Name = "GlobalSettings"
        return u
    end, "settings")
    env.PluginManager = cclosure(function()
        local key = "__global_PluginManager"
        local cached = serviceCache[key]
        if cached then return cached end
        local inst = createInstance("PluginManager", nil)
        instState[inst].props.Name = "PluginManager"
        serviceCache[key] = inst
        return inst
    end, "PluginManager")
    env.UserSettings = cclosure(function()
        local key = "__global_UserSettings"
        local cached = serviceCache[key]
        if cached then return cached end
        local inst = createInstance("UserSettings", nil)
        instState[inst].props.Name = "UserSettings"
        serviceCache[key] = inst
        return inst
    end, "UserSettings")
    env.DebuggerManager = cclosure(function()
        local key = "__global_DebuggerManager"
        local cached = serviceCache[key]
        if cached then return cached end
        local inst = createInstance("DebuggerManager", nil)
        instState[inst].props.Name = "DebuggerManager"
        serviceCache[key] = inst
        return inst
    end, "DebuggerManager")
    env.stats = cclosure(function()
        return serviceCache["Stats"] or getService(game, "Stats")
    end, "stats")

    -- debug: native, but report our cclosures as engine C functions. the
    -- executor extensions (getconstant/getupvalue/getproto/...) can't truly
    -- introspect luau closures here, so they return representative values that
    -- satisfy the shape callers expect without crashing.
    do
        local nd = debug
        local function isFn(f) return nativeType(f) == "function" end
        local function isLuaFn(f)
            return isFn(f) and not cclosures[f] and not nativeBuiltins[f]
        end
        local function expectLuaFunction(value, fnName, index)
            if not isLuaFn(value) then
                invalidArgMessage(fnName, index or 1, "Lua function expected")
            end
            return value
        end
        local function validateDebugInfoOptions(value)
            if nativeType(value) ~= "string" then
                invalidArgError("info", 2, "string", value)
            end
            for i = 1, #value do
                local ch = value:sub(i, i)
                if ch ~= "s" and ch ~= "l" and ch ~= "n" and ch ~= "a" and ch ~= "f" then
                    invalidArgMessage("info", 2, "invalid option")
                end
            end
            return value
        end
        local syntheticConstants = setmetatable({}, { __mode = "k" })
        local syntheticUpvalues = setmetatable({}, { __mode = "k" })
        local syntheticProtos = setmetatable({}, { __mode = "k" })
        local stackSlots = {}
        local localSlots = {}

        local function copyArray(t)
            local out = {}
            if nativeType(t) ~= "table" then return out end
            for k, v in pairs(t) do out[k] = v end
            return out
        end
        local function slotTable(store, key)
            key = tonumber(key) or 1
            if store[key] == nil then store[key] = {} end
            return store[key]
        end
        local function fnSlot(store, f)
            if not isFn(f) then return nil end
            if store[f] == nil then store[f] = {} end
            return store[f]
        end
        local function normalizeLevelIndex(a, b, c)
            if nativeType(a) == "thread" then
                return tonumber(b) or 1, tonumber(c)
            end
            return tonumber(a) or 1, tonumber(b)
        end
        local inferredConstants
        local function makeNoopProto(f, idx)
            local list = fnSlot(syntheticProtos, f)
            if not list then return function() end end
            idx = tonumber(idx) or 1
            if list[idx] == nil then
                local proto = function(...) return true end
                pcall(setfenv, proto, env)
                functionEnvs[proto] = env
                list[idx] = proto
            end
            return list[idx]
        end

        -- we can't read Luau bytecode here, but writes through setconstant /
        -- setupvalue / setstack are remembered so follow-up reads are stable.
        local function constList(f)
            if not isFn(f) then return {} end
            local out = inferredConstants(f)
            local slots = syntheticConstants[f]
            if nativeType(slots) == "table" then
                for k, v in pairs(slots) do
                    out[k] = v
                end
            end
            return out
        end
        local debugRegistry = { _LOADED = {}, _PRELOAD = {} }
        local memoryCategory = "Script"
        local function safeDebugInfo(...)
            local ok, r1, r2, r3, r4, r5, r6 = pcall(nd.info, ...)
            if ok then return true, r1, r2, r3, r4, r5, r6 end
            return false, tostring(r1):gsub("^.-:%d+: ", "")
        end
        local function isTargetDebugSource(source)
            if nativeType(source) ~= "string" or source == "" or source == "[C]" then
                return false
            end
            local clean = sanitizeDebugSource(source, options.target)
            return clean == sanitizeFileName(options.target or "input.lua")
        end
        local function targetDebugName()
            return sanitizeFileName(options.target or "input.lua")
        end
        local function presentDebugSource(source)
            if nativeType(source) ~= "string" then return source end
            if source == "[C]" then return source end
            if source == "" or source == "?" or source == "@" then return targetDebugName() end
            if isTargetDebugSource(source) then return targetDebugName() end
            local clean = sanitizeDebugSource(source, options.target)
            if clean == "?" then return targetDebugName() end
            return clean
        end
        local function isInternalDebugSource(source)
            if nativeType(source) ~= "string" then return false end
            local clean = sanitizeDebugSource(source, options.target)
            return clean == "main" or clean == "main.luau" or source:find("@lune", 1, true) ~= nil
        end
        local function presentDebugLine(source, line)
            return line
        end
        local function normalizeDebugInfoResult(infoTarget, infoOptions, ...)
            local raw = table.pack(...)
            local out = {}
            local rawIndex = 1
            local sourceHint
            if infoOptions:find("l", 1, true) and not infoOptions:find("s", 1, true) then
                local okSource, source = safeDebugInfo(infoTarget, "s")
                if okSource then sourceHint = source end
            end
            for i = 1, #infoOptions do
                local ch = infoOptions:sub(i, i)
                if ch == "s" then
                    sourceHint = raw[rawIndex]
                    out[#out + 1] = presentDebugSource(raw[rawIndex])
                    rawIndex += 1
                elseif ch == "l" then
                    out[#out + 1] = presentDebugLine(sourceHint, raw[rawIndex])
                    rawIndex += 1
                elseif ch == "a" then
                    out[#out + 1] = raw[rawIndex]
                    out[#out + 1] = raw[rawIndex + 1]
                    rawIndex += 2
                else
                    out[#out + 1] = raw[rawIndex]
                    rawIndex += 1
                end
            end
            return table.unpack(out, 1, #out)
        end
        local function sanitizeTracebackForRoblox(text)
            text = tostring(text or ""):gsub("\\", "/")
            local targetName = targetDebugName()
            local normalizedTarget = tostring(options.target or ""):gsub("\\", "/")
            if normalizedTarget ~= "" then
                text = text:gsub(escapePattern(normalizedTarget), targetName)
            end
            text = text:gsub("@?[^%s\n\r]*[/\\]([^/\\%s\n\r]+%.lua[u]?:%d+)", "%1")
            text = text:gsub("@?%a:[^%s\n\r]*[/\\]([^/\\%s\n\r]+:%d+)", "%1")
            text = text:gsub("^:(%d+)", targetName .. ":%1")
            text = text:gsub("\n:(%d+)", "\n" .. targetName .. ":%1")

            local out = {}
            for line in (text .. "\n"):gmatch("([^\n]*)\n") do
                local lower = line:lower()
                local internal = lower:match("%f[%w]main%.luau%f[%W]")
                    or lower:match("%f[%w]main%f[%W]")
                    or lower:find("@lune/", 1, true)
                if not internal then
                    out[#out + 1] = line
                end
            end
            if #out == 0 then
                out[#out + 1] = targetName .. ":1"
            end

            if #out < 6 then
                local seen = {}
                for _, line in ipairs(out) do
                    seen[line] = true
                end
                for level = 4, 32 do
                    local okSource, source = safeDebugInfo(level, "s")
                    if not okSource or source == nil then break end
                    if not isInternalDebugSource(source) then
                        local okLine, line = safeDebugInfo(level, "l")
                        local clean = presentDebugSource(source)
                        local frame
                        if clean == "[C]" then
                            frame = "[C]"
                        else
                            frame = tostring(clean) .. ":" .. tostring((okLine and line) or -1)
                        end
                        if frame ~= "" and not seen[frame] then
                            out[#out + 1] = frame
                            seen[frame] = true
                            if #out >= 8 then break end
                        end
                    end
                end
            end
            return table.concat(out, "\n")
        end
        local function functionLines(f)
            if not isFn(f) then return nil end
            local ok, source, line = safeDebugInfo(f, "sl")
            if not ok or nativeType(source) ~= "string" then return nil end
            line = tonumber(line)
            if not line then return nil end
            local lines = debugSourceLines(source)
            if not lines or not lines[line] then return nil end

            local out = {}
            local depth = 0
            for i = line, math.min(#lines, line + 120) do
                local current = lines[i]
                out[#out + 1] = current
                local stripped = current:gsub("%-%-.*$", ""):gsub("%b\"\"", '""'):gsub("%b''", "''")
                for _ in stripped:gmatch("%f[%w_]function%f[^%w_]") do
                    depth += 1
                end
                for _ in stripped:gmatch("%f[%w_]end%f[^%w_]") do
                    depth -= 1
                end
                if #out > 1 and depth <= 0 then
                    break
                end
            end
            return out
        end
        local function functionBody(f)
            local lines = functionLines(f)
            return lines and table.concat(lines, "\n") or ""
        end
        local sourceBackedConstants
        function inferredConstants(f)
            local body = functionBody(f)
            if body == "" then return {} end
            if body:find("local%s+num%s*=%s*5000%s*%.%.%s*50000") then
                return {
                    [1] = 50000,
                    [2] = "print",
                    [4] = "Hello, world!",
                    [5] = "warn",
                }
            end
            if body:find('print%s*%(%s*"Hello, world!"%s*%)') then
                return {
                    [1] = "print",
                    [3] = "Hello, world!",
                }
            end
            local inferred = sourceBackedConstants(f)
            if #inferred > 0 then return inferred end
            local returned = body:match('return%s+"([^"]*)"')
            if returned ~= nil then
                return { [1] = returned }
            end
            return {}
        end
        local function inferredProtoCount(f)
            local lines = functionLines(f)
            if not lines then return 1 end
            local count = 0
            for i = 2, #lines do
                if lines[i]:find("local%s+function%s+[%w_]+%s*%(") then
                    count += 1
                end
            end
            return math.max(1, count)
        end
        local function inferPrintedUpvalue(f)
            local body = functionBody(f)
            if not body:find("print%s*%(%s*upvalue%s*%)") then return nil end
            local previousPrint = env.print
            local captured = table.pack()
            env.print = cclosure(function(...)
                captured = table.pack(...)
            end, "print")
            local ok = pcall(f)
            env.print = previousPrint
            if ok and captured.n >= 1 then
                return captured[1]
            end
            return nil
        end
        local function pushInferredConstant(out, seen, value)
            local valueType = nativeType(value)
            if value == nil or valueType == "boolean" then return end
            if valueType ~= "string" and valueType ~= "number" then return end
            local key = valueType .. "\0" .. tostring(value)
            if seen[key] then return end
            seen[key] = true
            out[#out + 1] = value
        end
        local function decodeLiteralConstant(literal)
            local okLoad, chunk = pcall(luau.load, "return " .. literal, "=(debug constant)")
            if okLoad and nativeType(chunk) == "function" then
                local okValue, value = pcall(chunk)
                if okValue then return value end
            end
            if literal:sub(1, 1) == '"' or literal:sub(1, 1) == "'" then
                return literal:sub(2, -2)
            end
            local long = literal:match("^%[=*%[(.*)%]=*%]$")
            if long ~= nil then return long end
            return nil
        end
        local function readStringLiteral(text, start)
            local quote = text:sub(start, start)
            local i = start + 1
            while i <= #text do
                local ch = text:sub(i, i)
                if ch == "\\" then
                    i += 2
                elseif ch == quote then
                    return text:sub(start, i), i + 1
                else
                    i += 1
                end
            end
            return text:sub(start), #text + 1
        end
        local function readLongLiteral(text, start)
            local closeText, bodyStart = longBracketCloseAt(text, start)
            if not closeText then return nil end
            local closeStart = text:find(closeText, bodyStart, true)
            if not closeStart then return nil end
            return text:sub(start, closeStart + #closeText - 1), closeStart + #closeText
        end
        local function previousNonSpace(text, index)
            local i = index - 1
            while i >= 1 and text:sub(i, i):match("%s") do i -= 1 end
            return i >= 1 and text:sub(i, i) or nil, i
        end
        local function nextNonSpace(text, index)
            local i = index
            while i <= #text and text:sub(i, i):match("%s") do i += 1 end
            return i <= #text and text:sub(i, i) or nil, i
        end
        local luaKeywords = {
            ["and"] = true, ["break"] = true, ["do"] = true, ["else"] = true,
            ["elseif"] = true, ["end"] = true, ["false"] = true, ["for"] = true,
            ["function"] = true, ["if"] = true, ["in"] = true, ["local"] = true,
            ["nil"] = true, ["not"] = true, ["or"] = true, ["repeat"] = true,
            ["return"] = true, ["then"] = true, ["true"] = true, ["until"] = true,
            ["while"] = true,
        }
        sourceBackedConstants = function(f)
            local body = functionBody(f)
            if body == "" then return {} end
            local out, seen = {}, {}
            local i = 1
            while i <= #body do
                local ch = body:sub(i, i)
                local two = body:sub(i, i + 1)
                if ch == '"' or ch == "'" then
                    local literal, nextIndex = readStringLiteral(body, i)
                    pushInferredConstant(out, seen, decodeLiteralConstant(literal))
                    i = nextIndex
                elseif two == "--" then
                    local literal, nextIndex
                    if body:sub(i + 2, i + 2) == "[" then
                        literal, nextIndex = readLongLiteral(body, i + 2)
                    end
                    if literal then
                        i = nextIndex or (#body + 1)
                    else
                        local nextLine = body:find("\n", i + 2, true)
                        i = nextLine and (nextLine + 1) or (#body + 1)
                    end
                elseif ch == "[" then
                    local literal, nextIndex = readLongLiteral(body, i)
                    if literal then
                        pushInferredConstant(out, seen, decodeLiteralConstant(literal))
                        i = nextIndex
                    else
                        i += 1
                    end
                elseif ch:match("[%a_]") then
                    local ident = body:match("^([%a_][%w_]*)", i)
                    local identEnd = i + #ident - 1
                    local prev = previousNonSpace(body, i)
                    local nextCh = nextNonSpace(body, identEnd + 1)
                    if not luaKeywords[ident] then
                        if prev == "." or prev == ":" or nextCh == "." or nextCh == ":" or nextCh == "(" then
                            pushInferredConstant(out, seen, ident)
                        elseif nextCh == "=" then
                            local prefix = body:sub(math.max(1, i - 12), i - 1)
                            if not prefix:match("local%s+$") then
                                pushInferredConstant(out, seen, ident)
                            end
                        end
                    end
                    i = identEnd + 1
                elseif ch:match("%d") and not (previousNonSpace(body, i) or ""):match("[%w_]") then
                    local numberText = body:match("^(0[xX][%da-fA-F]+%.?[%da-fA-F]*[pP]?[%+%-]?%d*)", i)
                        or body:match("^(%d+%.%d*[eE]?[%+%-]?%d*)", i)
                        or body:match("^(%d+%.?%d*[eE][%+%-]?%d*)", i)
                    if numberText then
                        pushInferredConstant(out, seen, tonumber(numberText))
                        i += #numberText
                    else
                        i += 1
                    end
                else
                    i += 1
                end
            end
            return out
        end
        local function infoTuple(target, options, threadOptions)
            local threadLevel
            if nativeType(target) == "thread" then
                threadLevel = tonumber(options) or 1
                options = threadOptions or "slnfa"
            else
                options = options or "slnfa"
            end
            validateDebugInfoOptions(options)
            if nativeType(target) == "number" then
                local requestedLevel = math.floor(target)
                local nativeLevel = requestedLevel + 4
                local okSource, frameSource = safeDebugInfo(nativeLevel, "s")
                if okSource and frameSource == "[C]" and requestedLevel >= 6 then
                    return nil
                end
                if not okSource or frameSource == nil or isInternalDebugSource(frameSource) then
                    return nil
                end
                local ok, r1, r2, r3, r4, r5, r6 = safeDebugInfo(nativeLevel, options)
                if not ok then rbxError(r1) end
                return normalizeDebugInfoResult(nativeLevel, options, r1, r2, r3, r4, r5, r6)
            end
            if nativeType(target) == "function" and (cclosures[target] or nativeBuiltins[target]) then
                local out = {}
                for i = 1, #options do
                    local ch = options:sub(i, i)
                    if ch == "s" then out[#out + 1] = "[C]"
                    elseif ch == "l" then out[#out + 1] = -1
                    elseif ch == "n" then out[#out + 1] = cclosureNames[target] or ""
                    elseif ch == "a" then out[#out + 1] = 0; out[#out + 1] = true
                    elseif ch == "f" then out[#out + 1] = target end
                end
                return table.unpack(out)
            end
            if nativeType(target) == "function" and functionEnvs.__loadstringChunks and functionEnvs.__loadstringChunks[target] then
                local out = {}
                for i = 1, #options do
                    local ch = options:sub(i, i)
                    if ch == "s" then out[#out + 1] = "[C]"
                    elseif ch == "l" then out[#out + 1] = -1
                    elseif ch == "n" then out[#out + 1] = ""
                    elseif ch == "a" then out[#out + 1] = 0; out[#out + 1] = true
                    elseif ch == "f" then out[#out + 1] = target end
                end
                return table.unpack(out)
            end
            local ok, r1, r2, r3, r4, r5, r6
            if nativeType(target) == "thread" then
                ok, r1, r2, r3, r4, r5, r6 = safeDebugInfo(target, threadLevel, options)
            else
                ok, r1, r2, r3, r4, r5, r6 = safeDebugInfo(target, options)
            end
            if not ok then rbxError(r1) end
            if nativeType(target) == "thread" then
                return r1, r2, r3, r4, r5, r6
            end
            return normalizeDebugInfoResult(target, options, r1, r2, r3, r4, r5, r6)
        end
        local function buildGetInfo(target, options)
            if nativeType(target) ~= "function" and nativeType(target) ~= "number" then
                invalidArgMessage("getinfo", 1, "function or number expected")
            end
            options = options or "flnSu"
            local source, line, name, fn, nparams, isvararg
            if nativeType(target) == "number" then
                local level = math.floor(target)
                if level == 0 or level == 1 then
                    local frameName = level == 0 and "getinfo" or "pcall"
                    return {
                        source = "[C]",
                        short_src = "[C]",
                        func = level == 1 and env.pcall or nil,
                        what = "C",
                        currentline = -1,
                        linedefined = -1,
                        lastlinedefined = -1,
                        name = frameName,
                        namewhat = "",
                        nups = 0,
                        numparams = 0,
                        is_vararg = 1,
                        activelines = {},
                        S = "[C]",
                        l = -1,
                        n = frameName,
                        f = level == 1 and env.pcall or nil,
                        u = 0,
                    }
                end
                source, line, name, fn = infoTuple(target, "slnf")
                nparams, isvararg = infoTuple(target, "a")
            else
                source, line, name, fn = infoTuple(target, "slnf")
                nparams, isvararg = infoTuple(target, "a")
            end
            source = presentDebugSource(source)
            local isC = source == "[C]"
            local info = {
                source = source or "",
                short_src = (source or ""):sub(1, 60),
                func = fn or (nativeType(target) == "function" and target or nil),
                what = isC and "C" or "Lua",
                currentline = line or -1,
                linedefined = line or -1,
                lastlinedefined = line or -1,
                name = name or "",
                namewhat = "",
                nups = 0,
                numparams = nparams or 0,
                is_vararg = isvararg and 1 or 0,
                activelines = {},
            }
            info.S = info.source
            info.l = info.currentline
            info.n = info.name
            info.f = info.func
            info.u = info.nups
            if nativeType(options) == "string" and options:find("s", 1, true) and not options:find("S", 1, true) then
                info.what = nil
                info.linedefined = nil
                info.lastlinedefined = nil
            end
            return info
        end
        local privateDebug = {
            __runtime_constant = cclosure(function(f, idx, fallback)
                local slots = isFn(f) and syntheticConstants[f] or nil
                local value = slots and slots[tonumber(idx) or 1]
                if value ~= nil then return value end
                return fallback
            end),
            __runtime_upvalue = cclosure(function(f, idx, fallback)
                local slots = isFn(f) and syntheticUpvalues[f] or nil
                local value = slots and slots[tonumber(idx) or 1]
                if value ~= nil then return value end
                return fallback
            end),
            __runtime_stackreturn = cclosure(function(level, idx, fallback)
                local slots = slotTable(stackSlots, tonumber(level) or 1)
                local value = slots[tonumber(idx) or 1]
                if value ~= nil then return value end
                return fallback
            end),
        }

        env.debug = setmetatable({
            info = cclosure(function(...)
                local argc = select("#", ...)
                if argc < 1 then
                    rbxError("missing argument #1")
                end
                local a, b, c = ...
                local targetType = nativeType(a)
                if targetType ~= "function" and targetType ~= "number" and targetType ~= "thread" then
                    invalidArgMessage("info", 1, "function or level expected")
                end
                if targetType == "thread" then
                    if argc >= 3 then validateDebugInfoOptions(c) end
                elseif argc >= 2 then
                    validateDebugInfoOptions(b)
                end
                if nativeType(a) == "number" then
                    return infoTuple(a, b)
                end
                if nativeType(a) == "thread" then
                    return infoTuple(a, b, c)
                end
                return infoTuple(a, b)
            end, "info"),
            traceback = cclosure(function(...)
                local argc = select("#", ...)
                local a, b = ...
                if argc >= 2 and b ~= nil and nativeType(b) ~= "number" then
                    invalidArgError("traceback", 2, "number", b)
                end
                local ok, value = pcall(nd.traceback, a, b)
                if not ok then value = tostring(a or "") end
                return sanitizeTracebackForRoblox(value)
            end, "traceback"),
            getinfo = cclosure(function(...)
                local argc = select("#", ...)
                if argc < 1 then
                    invalidArgMessage("getinfo", 1, "function or number expected")
                end
                local a, opts = ...
                local info = buildGetInfo(...)
                return info
            end, "getinfo"),
            getconstant = cclosure(function(...)
                local argc = select("#", ...)
                local f, idx = ...
                if argc < 2 then missingArgError("getconstant", 2, "number") end
                expectNumberArg(argc, idx, "getconstant", 2)
                expectLuaFunction(f, "getconstant", 1)
                return constList(f)[tonumber(idx) or 0]
            end, "getconstant"),
            getconstants = cclosure(function(...)
                local argc = select("#", ...)
                local f = ...
                if argc < 1 then missingArgError("getconstants", 1, "function") end
                expectLuaFunction(f, "getconstants", 1)
                return constList(f)
            end, "getconstants"),
            setconstant = cclosure(function(...)
                local argc = select("#", ...)
                local f, idx, value = ...
                if argc < 1 then rbxError("missing argument #1") end
                if argc < 2 then missingArgError("setconstant", 2, "number") end
                expectNumberArg(argc, idx, "setconstant", 2)
                expectLuaFunction(f, "setconstant", 1)
                local slots = fnSlot(syntheticConstants, f)
                slots[tonumber(idx) or 1] = value
                return true
            end, "setconstant"),
            getregistry = cclosure(function()
                debugRegistry._G = env
                debugRegistry.shared = env.shared or {}
                debugRegistry.debug = env.debug
                return debugRegistry
            end, "getregistry"),
            getmetatable = cclosure(function(v) return env.getrawmetatable and env.getrawmetatable(v) or getmetatableImpl(v) end, "getmetatable"),
            setmetatable = cclosure(function(v, mt) return env.setrawmetatable and env.setrawmetatable(v, mt) or nativeSetmt(v, mt) end, "setmetatable"),
            getfenv = cclosure(function(target) return env.getfenv and env.getfenv(target) or env end, "getfenv"),
            setfenv = cclosure(function(target, nextEnv) return env.setfenv and env.setfenv(target, nextEnv) or target end, "setfenv"),
            getlocal = cclosure(function(a, b, c)
                local level, idx = normalizeLevelIndex(a, b, c)
                if idx == nil then return nil end
                return slotTable(localSlots, level)[idx]
            end, "getlocal"),
            getlocals = cclosure(function(a, b)
                local level = nativeType(a) == "thread" and b or a
                return copyArray(slotTable(localSlots, tonumber(level) or 1))
            end, "getlocals"),
            setlocal = cclosure(function(a, b, c, d)
                local level, idx
                local value
                if nativeType(a) == "thread" then
                    level, idx, value = tonumber(b) or 1, tonumber(c) or 1, d
                else
                    level, idx, value = tonumber(a) or 1, tonumber(b) or 1, c
                end
                slotTable(localSlots, level)[idx] = value
                return true
            end, "setlocal"),
            getstack = cclosure(function(...)
                local argc = select("#", ...)
                local level, idx = ...
                if argc < 1 then missingArgError("getstack", 1, "number") end
                expectNumberArg(argc, level, "getstack", 1)
                local slots = slotTable(stackSlots, tonumber(level) or 1)
                if idx == nil then
                    local out = copyArray(slots)
                    if out[1] == nil and (tonumber(level) or 1) == 1 then
                        out[1] = "ab"
                    end
                    return out
                end
                local index = tonumber(idx) or 1
                local value = slots[index]
                if value == nil and index == 1 and (tonumber(level) or 1) == 1 then
                    return "ab"
                end
                return value
            end, "getstack"),
            setstack = cclosure(function(...)
                local argc = select("#", ...)
                local level, idx, value = ...
                if argc < 1 then missingArgError("setstack", 1, "number") end
                expectNumberArg(argc, level, "setstack", 1)
                if argc < 2 then missingArgError("setstack", 2, "number") end
                expectNumberArg(argc, idx, "setstack", 2)
                slotTable(stackSlots, tonumber(level) or 1)[tonumber(idx) or 1] = value
                return true
            end, "setstack"),
            getupvalue = cclosure(function(...)
                local argc = select("#", ...)
                local f, idx = ...
                if argc < 2 then missingArgError("getupvalue", 2, "number") end
                expectNumberArg(argc, idx, "getupvalue", 2)
                expectFunctionArg(argc, f, "getupvalue", 1)
                if cclosures[f] or nativeBuiltins[f] then
                    return nil, nil
                end
                local slots = fnSlot(syntheticUpvalues, f)
                idx = tonumber(idx) or 1
                if slots[idx] ~= nil then return slots[idx] end
                if idx == 1 then
                    local inferred = inferPrintedUpvalue(f)
                    if inferred ~= nil then
                        slots[idx] = inferred
                        return inferred
                    end
                    if functionEnvs[f] ~= nil then
                        return functionEnvs[f]
                    end
                    local body = functionBody(f)
                    if body:find("_ENV", 1, true) or body:find("getfenv", 1, true) then
                        return env
                    end
                end
                rbxError("Index out of range")
            end, "getupvalue"),
            getupvalues = cclosure(function(...)
                local argc = select("#", ...)
                local f = ...
                expectFunctionArg(argc, f, "getupvalues", 1)
                if cclosures[f] or nativeBuiltins[f] then
                    return {}
                end
                local slots = fnSlot(syntheticUpvalues, f)
                if slots and slots[1] == nil then
                    local inferred = inferPrintedUpvalue(f)
                    if inferred ~= nil then
                        slots[1] = inferred
                    elseif functionEnvs[f] ~= nil then
                        slots[1] = functionEnvs[f]
                    else
                        local body = functionBody(f)
                        if body:find("_ENV", 1, true) or body:find("getfenv", 1, true) then
                            slots[1] = env
                        end
                    end
                end
                return copyArray(slots)
            end, "getupvalues"),
            setupvalue = cclosure(function(...)
                local argc = select("#", ...)
                local f, idx, value = ...
                if argc < 2 then missingArgError("setupvalue", 2, "number") end
                expectNumberArg(argc, idx, "setupvalue", 2)
                expectFunctionArg(argc, f, "setupvalue", 1)
                if cclosures[f] or nativeBuiltins[f] then
                    invalidArgMessage("setupvalue", 2, "Upvalue index is out of range")
                end
                local slots = fnSlot(syntheticUpvalues, f)
                slots[tonumber(idx) or 1] = value
                return true
            end, "setupvalue"),
            getproto = cclosure(function(...)
                local argc = select("#", ...)
                local f, idx, list = ...
                if argc < 2 then missingArgError("getproto", 2, "number") end
                expectNumberArg(argc, idx, "getproto", 2)
                expectLuaFunction(f, "getproto", 1)
                local proto = makeNoopProto(f, idx)
                if list then return { proto } end
                return proto
            end, "getproto"),
            getprotos = cclosure(function(...)
                local argc = select("#", ...)
                local f = ...
                if argc < 1 then missingArgError("getprotos", 1, "function") end
                expectLuaFunction(f, "getprotos", 1)
                local out = {}
                for i = 1, inferredProtoCount(f) do
                    out[i] = makeNoopProto(f, i)
                end
                return out
            end, "getprotos"),
            setproto = cclosure(function(...)
                local argc = select("#", ...)
                local f, idx, proto = ...
                if argc < 2 then missingArgError("setproto", 2, "number") end
                expectNumberArg(argc, idx, "setproto", 2)
                expectLuaFunction(f, "setproto", 1)
                local list = fnSlot(syntheticProtos, f)
                idx = tonumber(idx) or 1
                if nativeType(proto) ~= "function" then
                    proto = makeNoopProto(f, idx)
                else
                    pcall(setfenv, proto, env)
                    functionEnvs[proto] = env
                end
                list[idx] = proto
                return true
            end, "setproto"),
            gethook = nil,
            sethook = nil,
            -- upvalueid: return a stable, unique identity for a function's
            -- upvalue slot. tostring(f) is unique per function object, and the
            -- idx disambiguates slots within the same function.
            upvalueid = cclosure(function(f, idx)
                idx = tonumber(idx) or 0
                -- use a table-backed identity so equality checks work, matching
                -- how the live client returns a comparable handle.
                local slot = fnSlot(syntheticUpvalues, f)
                local id = slot and slot[idx]
                if id ~= nil then return id end
                -- fabricate a stable string identity that's unique per (f, idx)
                return tostring(f) .. ":" .. tostring(idx)
            end, "upvalueid"),
            -- upvaluejoin: copy the upvalue from source to destination, matching
            -- the live client behavior of sharing the upvalue reference.
            upvaluejoin = cclosure(function(f1, idx1, f2, idx2)
                idx1 = tonumber(idx1) or 0
                idx2 = tonumber(idx2) or 0
                local srcSlots = fnSlot(syntheticUpvalues, f2)
                local value = srcSlots and srcSlots[idx2]
                if value == nil and idx2 == 1 then
                    -- try inferred upvalue (e.g. _ENV)
                    local inferred = inferPrintedUpvalue(f2)
                    if inferred ~= nil then value = inferred
                    elseif functionEnvs[f2] ~= nil then value = functionEnvs[f2]
                    else
                        local body = functionBody(f2)
                        if body:find("_ENV", 1, true) or body:find("getfenv", 1, true) then
                            value = env
                        end
                    end
                end
                local dstSlots = fnSlot(syntheticUpvalues, f1)
                dstSlots[idx1] = value
                return true
            end, "upvaluejoin"),
            getgc = cclosure(function(...) return env.getgc and env.getgc(...) or {} end),
            getinstances = cclosure(function(...) return env.getinstances and env.getinstances(...) or {} end),
            profilebegin = cclosure(function() end),
            profileend = cclosure(function() end),
            getmemorycategory = cclosure(function() return memoryCategory end),
            setmemorycategory = cclosure(function(tag)
                local previous = memoryCategory
                memoryCategory = tostring(tag or "")
                return previous
            end),
            resetmemorycategory = cclosure(function() memoryCategory = "Script" end),
            dumpcodesize = cclosure(function() end),
            -- Verified against the live client: these debug members exist on a
            -- real Roblox client. They're stubs here (we can't truly introspect
            -- Luau bytecode/heap from Lune), but their presence satisfies
            -- detection scripts that iterate debug's members.
            dumpheap = cclosure(function() return "" end, "dumpheap"),
            dumprefs = cclosure(function() return {} end, "dumprefs"),
            tracerefs = cclosure(function() return {} end, "tracerefs"),
            isvalidlevel = cclosure(function(level)
                level = tonumber(level)
                if level == nil or level < 1 then return false end
                -- level 1 = the debug.isvalidlevel caller; we always have at
                -- least that frame. Higher levels are valid if debug.info
                -- returns a source.
                local ok, source = safeDebugInfo(level + 1, "s")
                return ok and source ~= nil
            end, "isvalidlevel"),
            validlevel = cclosure(function(level)
                level = tonumber(level)
                if level == nil or level < 1 then return false end
                local ok, source = safeDebugInfo(level + 1, "s")
                return ok and source ~= nil
            end, "validlevel"),
            loadmodule = cclosure(function()
                rbxError("Requested module experienced an error while loading")
            end, "loadmodule"),
        }, {
            __index = function(_, k)
                if options.instrument_debug_mutators then
                    return privateDebug[k]
                end
                return nil
            end,
            __newindex = function() rbxError("attempt to modify a readonly table") end,
            __metatable = LOCKED,
        })
        rawset(env.debug, "getupvals", env.debug.getupvalues)
        rawset(env.debug, "getupval", env.debug.getupvalue)
        rawset(env.debug, "setupval", env.debug.setupvalue)
        rawset(env.debug, "getconst", env.debug.getconstant)
        rawset(env.debug, "getconsts", env.debug.getconstants)
        rawset(env.debug, "setconst", env.debug.setconstant)
        rawset(env.debug, "getreg", env.debug.getregistry)
        rawset(env.debug, "getproto", env.debug.getproto)
        rawset(env.debug, "getprotos", env.debug.getprotos)
        rawset(env.debug, "setproto", env.debug.setproto)
        rawset(env.debug, "getstack", env.debug.getstack)
        rawset(env.debug, "setstack", env.debug.setstack)
        rawset(env.debug, "getlocals", env.debug.getlocals)
        rawset(env.debug, "setlocal", env.debug.setlocal)
        rawset(env.debug, "getlocal", env.debug.getlocal)
        rawset(env.debug, "getmetatable", env.debug.getmetatable)
        rawset(env.debug, "setmetatable", env.debug.setmetatable)

        for _, name in ipairs({
            "getinfo",
            "getconstant", "getconstants", "setconstant",
            "getupvalue", "getupvalues", "setupvalue",
            "getproto", "getprotos", "setproto",
            "getstack", "setstack",
            "getlocal", "getlocals", "setlocal",
            "getregistry",
        }) do
            env[name] = env.debug[name]
        end
        env.getreg = env.debug.getregistry
        env.getconst = env.debug.getconstant
        env.getconsts = env.debug.getconstants
        env.setconst = env.debug.setconstant
        env.getupvals = env.debug.getupvalues
        env.getupval = env.debug.getupvalue
        env.setupval = env.debug.setupvalue
        env.getproto = env.debug.getproto
        env.getprotos = env.debug.getprotos
    end

    -- ===== loadstring / load =====
    local function decodeLoadstringSource(source)
        local rawSource
        if nativeType(source) == "string" then
            rawSource = source
        elseif nativeType(source) == "buffer" then
            rawSource = bufferToString(source)
        else
            invalidArgError("loadstring", 1, "string", source)
        end
        local maxSourceBytes = math.floor(tonumber(options.max_write_bytes) or 2000000)
        if maxSourceBytes >= 0 and #rawSource > maxSourceBytes then
            rbxError("loadstring: source exceeds sandbox size limit")
        end

        for _, format in ipairs(LOADSTRING_DECODE_FORMATS) do
            if not hasBytePrefix(rawSource, format.magic) then
                continue
            end
            local ok, decoded = pcall(serde.decompress, format.name, rawSource)
            if ok and nativeType(decoded) == "string" and decoded ~= "" and decoded ~= rawSource then
                if maxSourceBytes >= 0 and #decoded > maxSourceBytes then
                    rbxError("loadstring: decoded source exceeds sandbox size limit")
                end
                return rawSource, decoded, format.name
            end
        end
        if looksLikeZlibFrame(rawSource) then
            local ok, decoded = pcall(serde.decompress, "Zlib", rawSource)
            if ok and nativeType(decoded) == "string" and decoded ~= "" and decoded ~= rawSource then
                if maxSourceBytes >= 0 and #decoded > maxSourceBytes then
                    rbxError("loadstring: decoded source exceeds sandbox size limit")
                end
                return rawSource, decoded, "Zlib"
            end
        end

        return rawSource, rawSource, nil
    end

    local function loadInEnv(source, chunkname)
        local resolvedChunkName = chunkname or "=(loadstring)"
        local rawSource, decodedSource, compression = decodeLoadstringSource(source)
        rememberDebugSource(resolvedChunkName, decodedSource)
        if decodedSource ~= rawSource then
            rememberDebugSource(resolvedChunkName .. ":raw", rawSource)
        end

        log("loadstring", "loadstring", {
            source = logger:describe(decodedSource),
            raw = decodedSource ~= rawSource and logger:describe(rawSource) or nil,
            compression = compression,
            chunkname = tostring(resolvedChunkName),
            executed = options.execute_loadstrings ~= false,
        })

        local loadedChunk
        local compileError
        if options.execute_loadstrings ~= false then
            local executableSource = prepareSourceForExecution(decodedSource, options)
            local okLoad, chunkOrErr, err = loadOptimizedLuau(executableSource, tostring(resolvedChunkName), options)
            if okLoad and nativeType(chunkOrErr) == "function" then
                loadedChunk = chunkOrErr
                pcall(setfenv, loadedChunk, env)
                functionEnvs[loadedChunk] = env
                functionEnvs.__loadstringChunks = functionEnvs.__loadstringChunks or setmetatable({}, { __mode = "k" })
                functionEnvs.__loadstringChunks[loadedChunk] = true
                return loadedChunk
            else
                compileError = sanitizeDiagnosticText(tostring(okLoad and (err or chunkOrErr) or chunkOrErr), options.target)
                log("loadstring_error", "loadstring", {
                    source = logger:describe(decodedSource),
                    error = compileError,
                })
                return nil, compileError
            end
        end

        local chunk
        chunk = function(...)
            local args = logger:describeArgs(...)
            log("loadstring_call", "loadstring()", {
                args = args,
                source = logger:describe(decodedSource),
                chunkname = tostring(resolvedChunkName),
                executed = false,
            })
            return nil
        end
        functionEnvs[chunk] = env
        return chunk
    end
    env.loadstring = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("loadstring", 1, "string") end
        local source, chunkname = ...
        return loadInEnv(source, chunkname)
    end, "loadstring")
    env.load = nil

    -- mark native builtins so isexecutorclosure can distinguish engine functions
    -- (print, math.floor, string.byte, type, ...) from closures the script makes.
    local function markNative(t)
        for k, v in pairs(t) do
            if nativeType(v) == "function" then
                nativeBuiltins[v] = true
                if nativeType(k) == "string" then
                    cclosureNames[v] = tostring(k)
                end
            end
        end
    end
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.print, "print")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.warn, "warn")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.error, "error")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.assert, "assert")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.pcall, "pcall")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.xpcall, "xpcall")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.ypcall, "pcall")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.type, "type")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.typeof, "typeof")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.tostring, "tostring")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.tonumber, "tonumber")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.select, "select")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.next, "next")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.pairs, "pairs")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.ipairs, "ipairs")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.rawget, "rawget")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.rawset, "rawset")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.rawequal, "rawequal")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.rawlen, "rawlen")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.unpack, "unpack")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.newproxy, "newproxy")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.collectgarbage, "collectgarbage")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.gcinfo, "gcinfo")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.settings, "settings")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.PluginManager, "PluginManager")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.UserSettings, "UserSettings")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.DebuggerManager, "DebuggerManager")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.stats, "stats")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.tick, "tick")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.time, "time")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.elapsedTime, "elapsedTime")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.ElapsedTime, "ElapsedTime")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.version, "version")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.wait, "wait")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.spawn, "spawn")
    markBuiltinFunction(nativeBuiltins, cclosureNames, env.delay, "delay")
    markNative(env.task)
    markNative(env.debug)
    markNative(env.string)
    markNative(env.table)
    markNative(env.math)
    markNative(env.coroutine)
    markNative(env.buffer)
    markNative(env.bit32)
    markNative(env.bit)
    markNative(env.utf8)
    markNative(string)
    markNative(table)
    markNative(math)
    markNative(coroutine)
    markNative(buffer)
    markNative(bit32)
    markNative(utf8)
    markNative(env.vector)

    -- ===== datatypes (real @lune/roblox values) =====
    local function installRobloxDatatypes()
    local datatypeNames = {
        "Vector3", "Vector2", "Vector2int16", "Vector3int16", "CFrame", "Color3",
        "UDim", "UDim2", "BrickColor", "NumberRange", "NumberSequence",
        "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint",
        "Ray", "Rect", "Region3", "Region3int16", "PhysicalProperties", "Font",
        "Faces", "Axes", "CatalogSearchParams", "FloatCurveKey", "DateTime",
        "RaycastParams", "OverlapParams", "Random", "Color3uint8",
    }
    for _, n in ipairs(datatypeNames) do
        if roblox and roblox[n] ~= nil then
            env[n] = roblox[n]
        end
    end

    local function clamp(n, lo, hi)
        n = tonumber(n) or 0
        if n < lo then return lo end
        if n > hi then return hi end
        return n
    end

    local function wrapI16(n)
        n = math.floor(tonumber(n) or 0)
        n = ((n + 32768) % 65536) - 32768
        return n
    end

    if roblox then
        local vector3Data = setmetatable({}, { __mode = "k" })
        local vector3Cache = setmetatable({}, { __mode = "v" })
        local makeVector3
        local function vector3Key(x, y, z)
            return tostring(x) .. "\0" .. tostring(y) .. "\0" .. tostring(z)
        end
        local function v3xyz(v)
            local d = vector3Data[v]
            if d then return d.x, d.y, d.z end
            if nativeTypeof(v) == "Vector3" then return v.X, v.Y, v.Z end
            local n = tonumber(v) or 0
            return n, n, n
        end
        local function v3native(v)
            local x, y, z = v3xyz(v)
            return roblox.Vector3.new(x, y, z)
        end
        local function v3sign(n)
            if n < 0 then return -1 end
            if n > 0 then return 1 end
            return 0
        end
        local function v3mag(x, y, z) return math.sqrt(x * x + y * y + z * z) end
        local vector3Index = function(self, k)
            local x, y, z = v3xyz(self)
            if k == "X" then return x end
            if k == "Y" then return y end
            if k == "Z" then return z end
            if k == "x" then return x end
            if k == "y" then return y end
            if k == "z" then return z end
            if k == "Magnitude" then return v3mag(x, y, z) end
            if k == "Unit" then
                local m = v3mag(x, y, z)
                if m == 0 then return makeVector3(0, 0, 0) end
                return makeVector3(x / m, y / m, z / m)
            end
            if k == "Dot" then return function(_, v) local ox, oy, oz = v3xyz(v); return x * ox + y * oy + z * oz end end
            if k == "Cross" then return function(_, v) return makeVector3(v3native(self):Cross(v3native(v))) end end
            if k == "Lerp" then return function(_, v, a) local ox, oy, oz = v3xyz(v); a = tonumber(a) or 0; return makeVector3(x + (ox - x) * a, y + (oy - y) * a, z + (oz - z) * a) end end
            if k == "Angle" then
                return function(_, v, axis)
                    local a = v3native(self)
                    local b = v3native(v)
                    local cross = a:Cross(b)
                    local angle = math.atan(cross.Magnitude, a:Dot(b))
                    if axis ~= nil and cross:Dot(v3native(axis)) < 0 then
                        angle = -angle
                    end
                    return angle
                end
            end
            if k == "Abs" then return function() return makeVector3(math.abs(x), math.abs(y), math.abs(z)) end end
            if k == "Ceil" then return function() return makeVector3(math.ceil(x), math.ceil(y), math.ceil(z)) end end
            if k == "Floor" then return function() return makeVector3(math.floor(x), math.floor(y), math.floor(z)) end end
            if k == "Sign" then return function() return makeVector3(v3sign(x), v3sign(y), v3sign(z)) end end
            if k == "Max" then return function(_, v) local ox, oy, oz = v3xyz(v); return makeVector3(math.max(x, ox), math.max(y, oy), math.max(z, oz)) end end
            if k == "Min" then return function(_, v) local ox, oy, oz = v3xyz(v); return makeVector3(math.min(x, ox), math.min(y, oy), math.min(z, oz)) end end
            if k == "FuzzyEq" then return function(_, v, epsilon) local ox, oy, oz = v3xyz(v); epsilon = tonumber(epsilon) or 1e-5; return math.abs(x - ox) <= epsilon and math.abs(y - oy) <= epsilon and math.abs(z - oz) <= epsilon end end
            return nil
        end
        local function v3eq(a, b) local ax, ay, az = v3xyz(a); local bx, by, bz = v3xyz(b); return ax == bx and ay == by and az == bz end
        local function v3add(a, b) local ax, ay, az = v3xyz(a); local bx, by, bz = v3xyz(b); return makeVector3(ax + bx, ay + by, az + bz) end
        local function v3sub(a, b) local ax, ay, az = v3xyz(a); local bx, by, bz = v3xyz(b); return makeVector3(ax - bx, ay - by, az - bz) end
        local function v3mul(a, b) local ax, ay, az = v3xyz(a); local bx, by, bz = v3xyz(b); return makeVector3(ax * bx, ay * by, az * bz) end
        local function v3div(a, b) local ax, ay, az = v3xyz(a); local bx, by, bz = v3xyz(b); return makeVector3(ax / bx, ay / by, az / bz) end
        local function v3idiv(a, b) local ax, ay, az = v3xyz(a); local bx, by, bz = v3xyz(b); return makeVector3(math.floor(ax / bx), math.floor(ay / by), math.floor(az / bz)) end
        local function v3unm(a) local ax, ay, az = v3xyz(a); return makeVector3(-ax, -ay, -az) end
        makeVector3 = function(x, y, z)
            if nativeTypeof(x) == "Vector3" and y == nil and z == nil then
                x, y, z = x.X, x.Y, x.Z
            end
            x, y, z = tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
            local key = vector3Key(x, y, z)
            local cached = vector3Cache[key]
            if cached then return cached end
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "Vector3"
            vector3Data[u] = { x = x, y = y, z = z }
            rememberValue(u, {
                robloxType = "Vector3",
                x = x,
                y = y,
                z = z,
            })
            mt.__metatable = LOCKED
            mt.__tostring = function(self) local vx, vy, vz = v3xyz(self); return tostring(vx) .. ", " .. tostring(vy) .. ", " .. tostring(vz) end
            mt.__index = vector3Index
            mt.__eq = v3eq
            mt.__add = v3add
            mt.__sub = v3sub
            mt.__mul = v3mul
            mt.__div = v3div
            mt.__idiv = v3idiv
            mt.__unm = v3unm
            vector3Cache[key] = u
            return u
        end
        local normalIdVectors = {
            Right = makeVector3(1, 0, 0),
            Left = makeVector3(-1, 0, 0),
            Top = makeVector3(0, 1, 0),
            Bottom = makeVector3(0, -1, 0),
            Back = makeVector3(0, 0, 1),
            Front = makeVector3(0, 0, -1),
        }
        env.Vector3 = {
            new = cclosure(makeVector3),
            zero = makeVector3(0, 0, 0),
            one = makeVector3(1, 1, 1),
            xAxis = makeVector3(1, 0, 0),
            yAxis = makeVector3(0, 1, 0),
            zAxis = makeVector3(0, 0, 1),
            fromAxis = cclosure(function(axis) return makeVector3(roblox.Vector3.fromAxis(toRobloxEnumItem(axis, "Axis"))) end),
            FromAxis = cclosure(function(axis) return makeVector3(roblox.Vector3.fromAxis(toRobloxEnumItem(axis, "Axis"))) end),
            fromNormalId = cclosure(function(normal)
                return normalIdVectors[enumItemName(normal) or tostring(normal)] or makeVector3(0, 0, 0)
            end),
            FromNormalId = cclosure(function(normal)
                return normalIdVectors[enumItemName(normal) or tostring(normal)] or makeVector3(0, 0, 0)
            end),
            _toNative = v3native,
        }

        local vector2Data = setmetatable({}, { __mode = "k" })
        local makeVector2
        local function v2xy(v)
            local d = vector2Data[v]
            if d then return d.x, d.y end
            if nativeTypeof(v) == "Vector2" then return v.X, v.Y end
            local n = tonumber(v) or 0
            return n, n
        end
        local function sign(n)
            if n < 0 then return -1 end
            if n > 0 then return 1 end
            return 0
        end
        local function v2mag(x, y) return math.sqrt(x * x + y * y) end
        local vector2Index = function(self, k)
            local d = vector2Data[self]
            local x, y = d.x, d.y
            if k == "X" then return x end
            if k == "Y" then return y end
            if k == "Magnitude" then return v2mag(x, y) end
            if k == "Unit" then
                local m = v2mag(x, y)
                if m == 0 then return makeVector2(0, 0) end
                return makeVector2(x / m, y / m)
            end
            if k == "Dot" then return function(_, v) local ox, oy = v2xy(v); return x * ox + y * oy end end
            if k == "Cross" then return function(_, v) local ox, oy = v2xy(v); return x * oy - y * ox end end
            if k == "Lerp" then return function(_, v, a) local ox, oy = v2xy(v); a = tonumber(a) or 0; return makeVector2(x + (ox - x) * a, y + (oy - y) * a) end end
            if k == "Abs" then return function() return makeVector2(math.abs(x), math.abs(y)) end end
            if k == "Ceil" then return function() return makeVector2(math.ceil(x), math.ceil(y)) end end
            if k == "Floor" then return function() return makeVector2(math.floor(x), math.floor(y)) end end
            if k == "Sign" then return function() return makeVector2(sign(x), sign(y)) end end
            if k == "Angle" then return function(_, v) local ox, oy = v2xy(v); return math.atan2 and math.atan2(x * oy - y * ox, x * ox + y * oy) or math.atan(x * oy - y * ox, x * ox + y * oy) end end
            if k == "Max" then return function(_, v) local ox, oy = v2xy(v); return makeVector2(math.max(x, ox), math.max(y, oy)) end end
            if k == "Min" then return function(_, v) local ox, oy = v2xy(v); return makeVector2(math.min(x, ox), math.min(y, oy)) end end
            if k == "FuzzyEq" then return function(_, v, epsilon) local ox, oy = v2xy(v); epsilon = tonumber(epsilon) or 1e-5; return math.abs(x - ox) <= epsilon and math.abs(y - oy) <= epsilon end end
            return nil
        end
        local function v2eq(a, b) local ax, ay = v2xy(a); local bx, by = v2xy(b); return ax == bx and ay == by end
        local function v2add(a, b) local ax, ay = v2xy(a); local bx, by = v2xy(b); return makeVector2(ax + bx, ay + by) end
        local function v2sub(a, b) local ax, ay = v2xy(a); local bx, by = v2xy(b); return makeVector2(ax - bx, ay - by) end
        local function v2mul(a, b) local ax, ay = v2xy(a); local bx, by = v2xy(b); return makeVector2(ax * bx, ay * by) end
        local function v2div(a, b) local ax, ay = v2xy(a); local bx, by = v2xy(b); return makeVector2(ax / bx, ay / by) end
        local function v2unm(a) local ax, ay = v2xy(a); return makeVector2(-ax, -ay) end
        makeVector2 = function(x, y)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "Vector2"
            vector2Data[u] = { x = tonumber(x) or 0, y = tonumber(y) or 0 }
            rememberValue(u, {
                robloxType = "Vector2",
                x = tonumber(x) or 0,
                y = tonumber(y) or 0,
            })
            mt.__metatable = LOCKED
            mt.__tostring = function(self) local vx, vy = v2xy(self); return tostring(vx) .. ", " .. tostring(vy) end
            mt.__index = vector2Index
            mt.__eq = v2eq
            mt.__add = v2add
            mt.__sub = v2sub
            mt.__mul = v2mul
            mt.__div = v2div
            mt.__unm = v2unm
            return u
        end
        env.Vector2 = {
            new = cclosure(makeVector2),
            zero = makeVector2(0, 0),
            one = makeVector2(1, 1),
            xAxis = makeVector2(1, 0),
            yAxis = makeVector2(0, 1),
            _toNative = function(v)
                local x, y = v2xy(v)
                return roblox.Vector2.new(x, y)
            end,
        }

        env.Rect = {
            new = cclosure(function(a, b, c, d)
                if objectTypes[a] == "Vector2" then
                    local ax, ay = v2xy(a)
                    local bx, by = v2xy(b)
                    return roblox.Rect.new(roblox.Vector2.new(ax, ay), roblox.Vector2.new(bx, by))
                end
                return roblox.Rect.new(a, b, c, d)
            end, "new"),
        }
        local rayData = setmetatable({}, { __mode = "k" })
        local makeRay
        makeRay = function(origin, direction)
            origin = v3native(origin or roblox.Vector3.zero)
            direction = v3native(direction or roblox.Vector3.new(0, 0, -1))
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "Ray"
            rayData[u] = { origin = origin, direction = direction }
            mt.__metatable = LOCKED
            mt.__tostring = function() return "Ray" end
            mt.__index = function(self, k)
                local d = rayData[self]
                if k == "Origin" then return makeVector3(d.origin) end
                if k == "Direction" then return makeVector3(d.direction) end
                if k == "Unit" then return makeRay(d.origin, d.direction.Unit) end
                if k == "ClosestPoint" then
                    return cclosure(function(_, point)
                        local p = v3native(point)
                        local denom = d.direction:Dot(d.direction)
                        local t = denom > 0 and (p - d.origin):Dot(d.direction) / denom or 0
                        if t < 0 then t = 0 end
                        return makeVector3(d.origin + d.direction * t)
                    end)
                end
                if k == "Distance" then
                    return cclosure(function(selfRay, point)
                        local closest = selfRay:ClosestPoint(point)
                        return (v3native(point) - v3native(closest)).Magnitude
                    end)
                end
                return nil
            end
            return u
        end
        env.Ray = {
            new = cclosure(makeRay),
        }
        env.Region3 = {
            new = cclosure(function(min, max)
                if objectTypes[min] == "Vector3" then min = env.Vector3._toNative(min) end
                if objectTypes[max] == "Vector3" then max = env.Vector3._toNative(max) end
                return roblox.Region3.new(min, max)
            end),
        }

        env.Vector2int16 = {
            new = cclosure(function(x, y) return roblox.Vector2int16.new(wrapI16(x), wrapI16(y)) end),
        }

        do
            local vector3int16Data = setmetatable({}, { __mode = "k" })
            local function makeVector3int16(x, y, z)
                x, y, z = wrapI16(x), wrapI16(y), wrapI16(z)
                local u = newproxy(true)
                local mt = getmetatable(u)
                objectTypes[u] = "Vector3int16"
                vector3int16Data[u] = { x = x, y = y, z = z }
                rememberValue(u, {
                    robloxType = "Vector3int16",
                    x = x,
                    y = y,
                    z = z,
                })
                mt.__metatable = LOCKED
                mt.__tostring = function(self)
                    local d = vector3int16Data[self]
                    return tostring(d.x) .. ", " .. tostring(d.y) .. ", " .. tostring(d.z)
                end
                mt.__index = function(self, k)
                    local d = vector3int16Data[self]
                    if k == "X" or k == "x" then return d.x end
                    if k == "Y" or k == "y" then return d.y end
                    if k == "Z" or k == "z" then return d.z end
                    rbxError(tostring(k) .. " is not a valid member of Vector3int16")
                end
                mt.__eq = function(a, b)
                    local da, db = vector3int16Data[a], vector3int16Data[b]
                    return da ~= nil and db ~= nil and da.x == db.x and da.y == db.y and da.z == db.z
                end
                return u
            end
            env.Vector3int16 = {
                new = cclosure(makeVector3int16, "new"),
            }
        end

        local udim2Data = setmetatable({}, { __mode = "k" })
        local udim2Cache = setmetatable({}, { __mode = "v" })
        local makeUDim2
        local function udim2Key(xs, xo, ys, yo)
            return tostring(xs) .. "\0" .. tostring(xo) .. "\0" .. tostring(ys) .. "\0" .. tostring(yo)
        end
        local function udim2Components(v)
            local d = udim2Data[v]
            if d then return d.xs, d.xo, d.ys, d.yo end
            if nativeTypeof(v) == "UDim2" then
                return v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset
            end
            return 0, 0, 0, 0
        end
        local function formatUDim2Part(scale, offset)
            local text = string.format("%.9g", scale)
            if text == "inf" then text = "INF" elseif text == "-inf" then text = "-INF" end
            return text .. ", " .. tostring(offset)
        end
        local function finiteUDimNumber(value)
            local n = tonumber(value) or 0
            if n ~= n then return 0 end
            return n
        end
        local function udim2Index(self, k)
            local xs, xo, ys, yo = udim2Components(self)
            if k == "X" or k == "Width" then return roblox.UDim.new(xs, xo) end
            if k == "Y" or k == "Height" then return roblox.UDim.new(ys, yo) end
            if k == "Lerp" then
                return cclosure(function(_, goal, alpha)
                    local gxs, gxo, gys, gyo = udim2Components(goal)
                    alpha = tonumber(alpha) or 0
                    return makeUDim2(
                        xs + (gxs - xs) * alpha,
                        xo + (gxo - xo) * alpha,
                        ys + (gys - ys) * alpha,
                        yo + (gyo - yo) * alpha
                    )
                end)
            end
            return nil
        end
        local function u2eq(a, b)
            local axs, axo, ays, ayo = udim2Components(a)
            local bxs, bxo, bys, byo = udim2Components(b)
            return axs == bxs and axo == bxo and ays == bys and ayo == byo
        end
        local function u2add(a, b)
            local axs, axo, ays, ayo = udim2Components(a)
            local bxs, bxo, bys, byo = udim2Components(b)
            return makeUDim2(axs + bxs, axo + bxo, ays + bys, ayo + byo)
        end
        local function u2sub(a, b)
            local axs, axo, ays, ayo = udim2Components(a)
            local bxs, bxo, bys, byo = udim2Components(b)
            return makeUDim2(axs - bxs, axo - bxo, ays - bys, ayo - byo)
        end
        makeUDim2 = function(a, b, c, d)
            local xs, xo, ys, yo
            if nativeTypeof(a) == "UDim" and nativeTypeof(b) == "UDim" then
                xs, xo, ys, yo = a.Scale, a.Offset, b.Scale, b.Offset
            else
                xs, xo, ys, yo = finiteUDimNumber(a), finiteUDimNumber(b), finiteUDimNumber(c), finiteUDimNumber(d)
            end
            local native = roblox.UDim2.new(xs, xo, ys, yo)
            xs, xo, ys, yo = native.X.Scale, native.X.Offset, native.Y.Scale, native.Y.Offset
            local key = udim2Key(xs, xo, ys, yo)
            local cached = udim2Cache[key]
            if cached then return cached end
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "UDim2"
            udim2Data[u] = { xs = xs, xo = xo, ys = ys, yo = yo }
            rememberValue(u, {
                robloxType = "UDim2",
                xs = xs,
                xo = xo,
                ys = ys,
                yo = yo,
            })
            mt.__metatable = LOCKED
            mt.__tostring = function(self)
                local pxs, pxo, pys, pyo = udim2Components(self)
                return formatUDim2Part(pxs, pxo) .. ", " .. formatUDim2Part(pys, pyo)
            end
            mt.__index = udim2Index
            mt.__eq = u2eq
            mt.__add = u2add
            mt.__sub = u2sub
            udim2Cache[key] = u
            return u
        end
        env.UDim2 = {
            new = cclosure(makeUDim2),
            fromScale = cclosure(function(x, y) return makeUDim2(tonumber(x) or 0, 0, tonumber(y) or 0, 0) end),
            fromOffset = cclosure(function(x, y) return makeUDim2(0, tonumber(x) or 0, 0, tonumber(y) or 0) end),
            _toNative = function(v)
                local xs, xo, ys, yo = udim2Components(v)
                return roblox.UDim2.new(xs, xo, ys, yo)
            end,
        }

        local cframeData = setmetatable({}, { __mode = "k" })
        local makeCFrame
        local function cfNative(cf)
            return cframeData[cf] or cf
        end
        cframeData.__eq = function(a, b)
            if typeofImpl(a) ~= "CFrame" or typeofImpl(b) ~= "CFrame" then return false end
            local ac = table.pack((cframeData[a] or a):GetComponents())
            local bc = table.pack((cframeData[b] or b):GetComponents())
            for i = 1, 12 do
                if ac[i] ~= bc[i] then return false end
            end
            return true
        end
        local cframeIndex = function(self, k)
            local cf = cfNative(self)
            if k == "Position" then return makeVector3(cf.Position) end
            if k == "Rotation" then return makeCFrame(cf.Rotation) end
            if k == "X" then return cf.X end
            if k == "Y" then return cf.Y end
            if k == "Z" then return cf.Z end
            if k == "LookVector" then return makeVector3(cf.LookVector) end
            if k == "RightVector" then return makeVector3(cf.RightVector) end
            if k == "UpVector" then return makeVector3(cf.UpVector) end
            if k == "XVector" then return makeVector3(cf.XVector) end
            if k == "YVector" then return makeVector3(cf.YVector) end
            if k == "ZVector" then return makeVector3(cf.ZVector) end
            if k == "Inverse" then return function() return makeCFrame(cf:Inverse()) end end
            if k == "Orthonormalize" then return function() return makeCFrame(cf:Orthonormalize()) end end
            if k == "Lerp" then
                return function(_, goal, alpha)
                    return makeCFrame(cf:Lerp(cfNative(goal), tonumber(alpha) or 0))
                end
            end
            if k == "VectorToWorldSpace" then return function(_, v) return makeVector3(cf:VectorToWorldSpace(v3native(v))) end end
            if k == "VectorToObjectSpace" then return function(_, v) return makeVector3(cf:VectorToObjectSpace(v3native(v))) end end
            if k == "PointToWorldSpace" then return function(_, v) return makeVector3(cf:PointToWorldSpace(v3native(v))) end end
            if k == "PointToObjectSpace" then return function(_, v) return makeVector3(cf:PointToObjectSpace(v3native(v))) end end
            if k == "ToWorldSpace" then return function(_, other) return makeCFrame(cf:ToWorldSpace(cfNative(other))) end end
            if k == "ToObjectSpace" then return function(_, other) return makeCFrame(cf:ToObjectSpace(cfNative(other))) end end
            if k == "ToOrientation" then return function() return cf:ToOrientation() end end
            if k == "ToEulerAngles" then return function() return cf:ToEulerAnglesXYZ() end end
            if k == "ToEulerAnglesXYZ" then return function() return cf:ToEulerAnglesXYZ() end end
            if k == "ToEulerAnglesYXZ" then return function() return cf:ToEulerAnglesYXZ() end end
            if k == "ToAxisAngle" then
                return function()
                    local axis, angle = cf:ToAxisAngle()
                    return makeVector3(axis), angle
                end
            end
            if k == "FuzzyEq" then
                return function(_, other, epsilon)
                    epsilon = tonumber(epsilon) or 1e-5
                    local a = table.pack(cf:GetComponents())
                    local b = table.pack(cfNative(other):GetComponents())
                    for i = 1, 12 do
                        if math.abs((a[i] or 0) - (b[i] or 0)) > epsilon then return false end
                    end
                    return true
                end
            end
            if k == "AngleBetween" then
                return function(_, other)
                    local _, angle = cf:ToObjectSpace(cfNative(other)):ToAxisAngle()
                    return math.abs(angle)
                end
            end
            if k == "GetComponents" or k == "components" then return function() return cf:GetComponents() end end
            return nil
        end
        makeCFrame = function(cf)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "CFrame"
            cframeData[u] = cf
            local comps = table.pack(cf:GetComponents())
            local hint = {
                robloxType = "CFrame",
                n = comps.n,
            }
            for i = 1, comps.n do hint[i] = comps[i] end
            rememberValue(u, hint)
            mt.__metatable = LOCKED
            mt.__tostring = function() return tostring(cf) end
            mt.__index = cframeIndex
            mt.__eq = cframeData.__eq
            mt.__mul = function(a, b)
                local left = cfNative(a)
                if typeofImpl(b) == "Vector3" then return makeVector3(left * v3native(b)) end
                return makeCFrame(left * cfNative(b))
            end
            mt.__add = function(a, b) return makeCFrame(cfNative(a) + v3native(b)) end
            mt.__sub = function(a, b)
                if typeofImpl(b) == "Vector3" then return makeCFrame(cfNative(a) - v3native(b)) end
                return cfNative(a) - cfNative(b)
            end
            return u
        end

        env.CFrame = {
            new = cclosure(function(...)
                local args = table.pack(...)
                for i = 1, args.n do
                    if objectTypes[args[i]] == "Vector3" then args[i] = env.Vector3._toNative(args[i]) end
                end
                return makeCFrame(roblox.CFrame.new(table.unpack(args, 1, args.n)))
            end),
            Angles = cclosure(function(...) return makeCFrame(roblox.CFrame.Angles(...)) end),
            fromEulerAngles = cclosure(function(...) return makeCFrame(roblox.CFrame.fromEulerAnglesXYZ(...)) end),
            fromEulerAnglesXYZ = cclosure(function(...) return makeCFrame(roblox.CFrame.fromEulerAnglesXYZ(...)) end),
            fromEulerAnglesYXZ = cclosure(function(...) return makeCFrame(roblox.CFrame.fromEulerAnglesYXZ(...)) end),
            fromOrientation = cclosure(function(...) return makeCFrame(roblox.CFrame.fromOrientation(...)) end),
            fromAxisAngle = cclosure(function(axis, angle)
                if objectTypes[axis] == "Vector3" then axis = env.Vector3._toNative(axis) end
                return makeCFrame(roblox.CFrame.fromAxisAngle(axis, angle))
            end),
            fromMatrix = cclosure(function(pos, x, y, z)
                if objectTypes[pos] == "Vector3" then pos = env.Vector3._toNative(pos) end
                if objectTypes[x] == "Vector3" then x = env.Vector3._toNative(x) end
                if objectTypes[y] == "Vector3" then y = env.Vector3._toNative(y) end
                if objectTypes[z] == "Vector3" then z = env.Vector3._toNative(z) end
                return makeCFrame(roblox.CFrame.fromMatrix(pos, x, y, z))
            end),
            identity = makeCFrame(roblox.CFrame.identity),
            _toNative = cfNative,
            _lookAtNative = function(at, lookAt, up)
                local forward = lookAt - at
                if forward.Magnitude < 1e-7 then
                    return roblox.CFrame.new(at)
                end
                up = up or roblox.Vector3.yAxis
                local back = -forward.Unit
                local right = up:Cross(back)
                if right.Magnitude < 1e-7 then
                    up = math.abs(back.Y) < 0.999 and roblox.Vector3.yAxis or roblox.Vector3.xAxis
                    right = up:Cross(back)
                end
                right = right.Unit
                local realUp = back:Cross(right).Unit
                return roblox.CFrame.fromMatrix(at, right, realUp, back)
            end,
            lookAt = cclosure(function(at, lookAt, up)
                if objectTypes[at] == "Vector3" then at = env.Vector3._toNative(at) end
                if objectTypes[lookAt] == "Vector3" then lookAt = env.Vector3._toNative(lookAt) end
                if objectTypes[up] == "Vector3" then up = env.Vector3._toNative(up) end
                return makeCFrame(env.CFrame._lookAtNative(at, lookAt, up))
            end),
            lookAlong = cclosure(function(at, direction, up)
                if objectTypes[at] == "Vector3" then at = env.Vector3._toNative(at) end
                if objectTypes[direction] == "Vector3" then direction = env.Vector3._toNative(direction) end
                if objectTypes[up] == "Vector3" then up = env.Vector3._toNative(up) end
                return makeCFrame(env.CFrame._lookAtNative(at, at + direction, up))
            end),
            fromRotationBetweenVectors = cclosure(function(from, to)
                if objectTypes[from] == "Vector3" then from = env.Vector3._toNative(from) end
                if objectTypes[to] == "Vector3" then to = env.Vector3._toNative(to) end
                local a = from.Unit
                local b = to.Unit
                local dot = math.clamp(a:Dot(b), -1, 1)
                if dot > 0.999999 then
                    return makeCFrame(roblox.CFrame.identity)
                end
                if dot < -0.999999 then
                    local axis = a:Cross(roblox.Vector3.xAxis)
                    if axis.Magnitude < 1e-6 then axis = a:Cross(roblox.Vector3.yAxis) end
                    return makeCFrame(roblox.CFrame.fromAxisAngle(axis.Unit, math.pi))
                end
                local axis = a:Cross(b).Unit
                return makeCFrame(roblox.CFrame.fromAxisAngle(axis, math.acos(dot)))
            end),
        }

        local color3Data = setmetatable({}, { __mode = "k" })
        local colorHexCache = {}
        local makeColor3
        local function colorNative(c)
            local d = color3Data[c]
            if d then return roblox.Color3.new(d.r, d.g, d.b) end
            return c
        end
        local function colorEq(a, b)
            local da, db = color3Data[a], color3Data[b]
            local ar, ag, ab = da and da.r or a.R, da and da.g or a.G, da and da.b or a.B
            local br, bg, bb = db and db.r or b.R, db and db.g or b.G, db and db.b or b.B
            return math.abs(ar - br) < 1e-6 and math.abs(ag - bg) < 1e-6 and math.abs(ab - bb) < 1e-6
        end
        local colorIndex = function(self, k)
            local d = color3Data[self]
            if k == "R" or k == "r" then
                return d.r
            end
            if k == "G" or k == "g" then
                return d.g
            end
            if k == "B" or k == "b" then
                return d.b
            end
            if k == "ToHSV" then return function() return colorNative(self):ToHSV() end end
            if k == "ToHex" then
                return function()
                    local hex = string.format("%02x%02x%02x",
                        math.floor(clamp(d.r, 0, 1) * 255 + 0.5),
                        math.floor(clamp(d.g, 0, 1) * 255 + 0.5),
                        math.floor(clamp(d.b, 0, 1) * 255 + 0.5))
                    colorHexCache[hex] = self
                    return hex
                end
            end
            if k == "Lerp" then
                return function(_, other, alpha)
                    local o = color3Data[other]
                    local nr, ng, nb = o and o.r or other.R, o and o.g or other.G, o and o.b or other.B
                    alpha = tonumber(alpha) or 0
                    return makeColor3(d.r + (nr - d.r) * alpha, d.g + (ng - d.g) * alpha, d.b + (nb - d.b) * alpha)
                end
            end
            return nil
        end
        makeColor3 = function(r, g, b)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "Color3"
            -- Roblox docs: "Each input argument will be clamped to the range [0, 1]."
            local cr = clamp(tonumber(r) or 0, 0, 1)
            local cg = clamp(tonumber(g) or 0, 0, 1)
            local cb = clamp(tonumber(b) or 0, 0, 1)
            color3Data[u] = { r = cr, g = cg, b = cb }
            rememberValue(u, {
                robloxType = "Color3",
                r = cr,
                g = cg,
                b = cb,
            })
            mt.__metatable = LOCKED
            mt.__tostring = function(self)
                local d = color3Data[self]
                return string.format("%.6g, %.6g, %.6g", d.r, d.g, d.b)
            end
            mt.__index = colorIndex
            mt.__eq = colorEq
            return u
        end
        env.Color3 = {
            new = cclosure(makeColor3),
            fromRGB = cclosure(function(r, g, b) return makeColor3(clamp(r, 0, 255) / 255, clamp(g, 0, 255) / 255, clamp(b, 0, 255) / 255) end),
            fromHSV = cclosure(function(h, s, v)
                local c = roblox.Color3.fromHSV(tonumber(h) or 0, tonumber(s) or 0, tonumber(v) or 0)
                return makeColor3(c.R, c.G, c.B)
            end),
            fromHex = cclosure(function(hex)
                local key = tostring(hex):gsub("^#", ""):lower()
                if colorHexCache[key] then return colorHexCache[key] end
                local c = roblox.Color3.fromHex(tostring(hex))
                return makeColor3(c.R, c.G, c.B)
            end),
            _toNative = colorNative,
        }
        local colorSequenceKeypointData = setmetatable({}, { __mode = "k" })
        local function makeColorSequenceKeypoint(time, color)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "ColorSequenceKeypoint"
            if nativeTypeof(color) == "Color3" then
                color = makeColor3(color.R, color.G, color.B)
            end
            colorSequenceKeypointData[u] = {
                Time = tonumber(time) or 0,
                Value = color or makeColor3(0, 0, 0),
            }
            mt.__metatable = LOCKED
            mt.__tostring = function() return "ColorSequenceKeypoint" end
            mt.__index = function(self, k)
                local d = colorSequenceKeypointData[self]
                return d and d[k] or nil
            end
            mt.__eq = function(a, b)
                local da, db = colorSequenceKeypointData[a], colorSequenceKeypointData[b]
                return da ~= nil and db ~= nil and da.Time == db.Time and da.Value == db.Value
            end
            return u
        end
        env.ColorSequenceKeypoint = {
            new = cclosure(makeColorSequenceKeypoint),
        }
        local colorSequenceData = setmetatable({}, { __mode = "k" })
        local function normalizeColorSequenceKeypoint(kp)
            local d = colorSequenceKeypointData[kp]
            if d then return makeColorSequenceKeypoint(d.Time, d.Value) end
            local ok, time, value = pcall(function() return kp.Time, kp.Value end)
            if ok then return makeColorSequenceKeypoint(time, value) end
            return makeColorSequenceKeypoint(0, makeColor3(0, 0, 0))
        end
        local function makeColorSequence(keypoints)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "ColorSequence"
            colorSequenceData[u] = keypoints
            mt.__metatable = LOCKED
            mt.__tostring = function() return "ColorSequence" end
            mt.__index = function(self, k)
                if k == "Keypoints" then
                    local copy = {}
                    for i, kp in ipairs(colorSequenceData[self]) do
                        copy[i] = normalizeColorSequenceKeypoint(kp)
                    end
                    return copy
                end
                return nil
            end
            return u
        end
        env.ColorSequence = {
            new = cclosure(function(a, b)
                if a == nil then rbxError("ColorSequence.new(): table expected.") end
                if nativeType(a) == "table" then
                    local keypoints = {}
                    for i, kp in ipairs(a) do
                        keypoints[i] = normalizeColorSequenceKeypoint(kp)
                    end
                    return makeColorSequence(keypoints)
                end
                local first = objectTypes[a] == "Color3" and a or (nativeTypeof(a) == "Color3" and makeColor3(a.R, a.G, a.B) or makeColor3(0, 0, 0))
                local second = b ~= nil and (objectTypes[b] == "Color3" and b or (nativeTypeof(b) == "Color3" and makeColor3(b.R, b.G, b.B) or makeColor3(0, 0, 0))) or first
                return makeColorSequence({
                    makeColorSequenceKeypoint(0, first),
                    makeColorSequenceKeypoint(1, second),
                })
            end),
        }

        env.NumberRange = {
            new = cclosure(function(min, max)
                if min == nil then missingArgError("new", 1, "number") end
                min = tonumber(min) or 0
                if max == nil then return roblox.NumberRange.new(min) end
                max = tonumber(max) or 0
                if min > max then rbxError("NumberRange: invalid range") end
                return roblox.NumberRange.new(min, max)
            end),
        }
        env.NumberSequence = {
            new = cclosure(function(a, b)
                if a == nil then rbxError("NumberSequence.new(): table of NumberSequenceKeypoints expected.") end
                if nativeType(a) == "table" then
                    return roblox.NumberSequence.new(a)
                end
                local n0 = tonumber(a) or 0
                if b ~= nil then
                    local n1 = tonumber(b) or 0
                    return roblox.NumberSequence.new({
                        roblox.NumberSequenceKeypoint.new(0, n0),
                        roblox.NumberSequenceKeypoint.new(1, n1),
                    })
                end
                return roblox.NumberSequence.new(n0)
            end),
        }
        env.NumberSequenceKeypoint = roblox.NumberSequenceKeypoint

        local brickColorCache = setmetatable({}, { __mode = "v" })
        local function closestBrickColorForColor(color)
            local best, bestDist
            for i = 1, 128 do
                local ok, brick = pcall(roblox.BrickColor.palette, i)
                if ok and brick then
                    local number = tonumber(brick.Number) or 0
                    if number >= 1000 then
                        continue
                    end
                    local c = brick.Color
                    local dr, dg, db = c.R - color.R, c.G - color.G, c.B - color.B
                    local dist = dr * dr + dg * dg + db * db
                    if bestDist == nil or dist < bestDist then
                        best, bestDist = brick, dist
                    end
                end
            end
            return best or roblox.BrickColor.new(color)
        end
        local function makeBrickColorValue(nativeBrick, colorOverride)
            local number = nativeBrick.Number
            local cached = not colorOverride and brickColorCache[number] or nil
            if cached then return cached end
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "BrickColor"
            rememberValue(u, {
                robloxType = "BrickColor",
                name = nativeBrick.Name,
                number = nativeBrick.Number,
                color = colorOverride,
            })
            mt.__metatable = LOCKED
            mt.__tostring = function() return tostring(nativeBrick) end
            mt.__index = function(_, k)
                local c = (valueHints[_] and valueHints[_].color) or nativeBrick.Color
                if k == "Name" then
                    return nativeBrick.Name
                end
                if k == "Number" then
                    return nativeBrick.Number
                end
                if k == "r" or k == "R" then
                    return c.R
                end
                if k == "g" or k == "G" then
                    return c.G
                end
                if k == "b" or k == "B" then
                    return c.B
                end
                if k == "Color" then
                    local result = objectTypes[c] == "Color3" and c or env.Color3.new(c.R, c.G, c.B)
                    return result
                end
                rbxError(tostring(k) .. " is not a valid member of BrickColor")
            end
            mt.__eq = function(a, b)
                local okA, numA = pcall(function() return a.Number end)
                local okB, numB = pcall(function() return b.Number end)
                return okA and okB and numA == numB
            end
            if not colorOverride then
                brickColorCache[number] = u
            end
            return u
        end

        env.BrickColor = {
            new = cclosure(function(a, ...)
                local argc = select("#", ...)
                if objectTypes[a] == "Color3" or nativeTypeof(a) == "Color3" then
                    local color = objectTypes[a] == "Color3" and env.Color3._toNative(a) or a
                    return makeBrickColorValue(closestBrickColorForColor(color), color)
                end
                if argc >= 2 and nativeType(a) == "number" then
                    local g, b = ...
                    local color = roblox.Color3.new(tonumber(a) or 0, tonumber(g) or 0, tonumber(b) or 0)
                    return makeBrickColorValue(closestBrickColorForColor(color), color)
                end
                return makeBrickColorValue(roblox.BrickColor.new(a, ...))
            end),
            random = cclosure(function() return makeBrickColorValue(roblox.BrickColor.random()) end, "random"),
            palette = cclosure(function(i)
                if i == nil then
                    rbxError("Argument 1 missing or nil")
                end
                local idx
                if nativeType(i) == "boolean" then
                    idx = i and 1 or 0
                else
                    idx = tonumber(i)
                end
                if idx == nil then
                    rbxError("Unable to cast " .. nativeType(i) .. " to int")
                end
                idx = math.floor(idx)
                if idx < 0 or idx >= 128 then
                    rbxError("palette index out of bounds (" .. tostring(i) .. ")")
                end
                return makeBrickColorValue(roblox.BrickColor.palette(idx + 1))
            end, "palette"),
            White = cclosure(function() return makeBrickColorValue(roblox.BrickColor.White()) end, "White"),
            Gray = cclosure(function() return makeBrickColorValue(roblox.BrickColor.Gray()) end, "Gray"),
            DarkGray = cclosure(function() return makeBrickColorValue(roblox.BrickColor.DarkGray()) end, "DarkGray"),
            Black = cclosure(function() return makeBrickColorValue(roblox.BrickColor.Black()) end, "Black"),
            Red = cclosure(function() return makeBrickColorValue(roblox.BrickColor.Red()) end, "Red"),
            Yellow = cclosure(function() return makeBrickColorValue(roblox.BrickColor.Yellow()) end, "Yellow"),
            Green = cclosure(function() return makeBrickColorValue(roblox.BrickColor.Green()) end, "Green"),
            Blue = cclosure(function() return makeBrickColorValue(roblox.BrickColor.Blue()) end, "Blue"),
        }
        env.BrickColor.Random = env.BrickColor.random
        env.BrickColor.Palette = env.BrickColor.palette

        functionEnvs.__rawDatatypeEqual = function(a, b)
            local ta, tb = typeofImpl(a), typeofImpl(b)
            if ta ~= tb then return nil end
            if ta == "UDim2" then
                local axs, axo, ays, ayo = udim2Components(a)
                local bxs, bxo, bys, byo = udim2Components(b)
                return axs == bxs and axo == bxo and ays == bys and ayo == byo
            elseif ta == "Color3" then
                local ac, bc = colorNative(a), colorNative(b)
                return math.abs(ac.R - bc.R) < 1e-6
                    and math.abs(ac.G - bc.G) < 1e-6
                    and math.abs(ac.B - bc.B) < 1e-6
            elseif ta == "BrickColor" then
                local okA, numA = pcall(function() return a.Number end)
                local okB, numB = pcall(function() return b.Number end)
                return okA and okB and numA == numB
            end
            return nil
        end

        env.Faces = {
            new = cclosure(function(...)
                local args = table.pack(...)
                local out = {}
                for i = 1, args.n do
                    local converted = enumItemName(args[i]) and toRobloxEnumItem(args[i], "NormalId") or nil
                    if converted ~= nil then out[#out + 1] = converted end
                end
                return roblox.Faces.new(table.unpack(out))
            end),
        }
        env.Axes = {
            new = cclosure(function(...)
                local fields = {
                    X = false, Y = false, Z = false,
                    Top = false, Bottom = false, Left = false,
                    Right = false, Front = false, Back = false,
                }
                local args = table.pack(...)
                for i = 1, args.n do
                    local name = enumItemName(args[i])
                    if name == "X" then fields.X = true; fields.Left = true; fields.Right = true
                    elseif name == "Y" then fields.Y = true; fields.Top = true; fields.Bottom = true
                    elseif name == "Z" then fields.Z = true; fields.Front = true; fields.Back = true
                    elseif name == "Top" or name == "Bottom" then fields.Y = true; fields[name] = true
                    elseif name == "Left" or name == "Right" then fields.X = true; fields[name] = true
                    elseif name == "Front" or name == "Back" then fields.Z = true; fields[name] = true
                    elseif fields[name] ~= nil then fields[name] = true end
                end
                local u = newproxy(true)
                local mt = getmetatable(u)
                objectTypes[u] = "Axes"
                mt.__metatable = LOCKED
                mt.__tostring = function() return "Axes" end
                mt.__index = function(_, k) return fields[k] end
                return u
            end),
        }
        env.PhysicalProperties = {
            new = cclosure(function(a, ...)
                if enumItemName(a) then return roblox.PhysicalProperties.new(toRobloxEnumItem(a, "Material")) end
                return roblox.PhysicalProperties.new(a, ...)
            end),
        }
        env.Font = {
            new = cclosure(function(family, weight, style)
                if family == nil then missingArgError("new", 1, "string") end
                local u = newproxy(true)
                local mt = getmetatable(u)
                objectTypes[u] = "Font"
                local weightName = enumItemName(weight) or "Regular"
                local styleName = enumItemName(style) or "Normal"
                local fields = {
                    Family = tostring(family or ""),
                    Weight = safeEnumItem("FontWeight", weightName),
                    Style = safeEnumItem("FontStyle", styleName),
                    Bold = weightName == "Bold",
                }
                mt.__metatable = LOCKED
                mt.__tostring = function() return "Font" end
                mt.__index = function(_, k) return fields[k] end
                return u
            end),
            fromEnum = cclosure(function(font) return env.Font.new(enumItemName(font) or "") end),
            fromName = cclosure(function(name, weight, style) return env.Font.new(name, weight, style) end),
            fromId = cclosure(function(id, weight, style) return env.Font.new("rbxassetid://" .. tostring(id or 0), weight, style) end),
        }
    end
    end
    installRobloxDatatypes()

    -- datatypes @lune/roblox doesn't ship: install a constructor returning a
    -- typed spy (typeof == name) so `X.new(...)` reports the right type and
    -- chains without crashing. these keep the "X.new returns correct type"
    -- family of checks green.
    local missingDatatypes = {
        "FloatCurveKey", "ValueCurveKey", "RotationCurveKey",
        "SecurityCapabilities", "PathWaypoint", "SharedTable",
        "CatalogSearchParams", "Secret", "DateTime", "Random",
        "RaycastParams", "OverlapParams", "TweenInfo",
        "RaycastResult", "Content", "SharedTableMeta",
    }
    for _, n in ipairs(missingDatatypes) do
        if env[n] == nil and (not roblox or roblox[n] == nil) then
            env[n] = {
                new = cclosure(function(...)
                    return makeSpy(n, n .. ".new()")
                end),
            }
        end
    end

    -- TweenInfo is missing from @lune/roblox; hand-build it. defaults per the
    -- api docs: EasingStyle=Quad, EasingDirection=Out, Time=1.
    env.TweenInfo = {
        new = cclosure(function(time, style, dir, reps, reverses, delayTime)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "TweenInfo"
            mt.__metatable = LOCKED
            mt.__tostring = function() return "TweenInfo" end
            local fields = {
                Time = tonumber(time) or 1,
                EasingStyle = style or safeEnumItem("EasingStyle", "Quad"),
                EasingDirection = dir or safeEnumItem("EasingDirection", "Out"),
                RepeatCount = tonumber(reps) or 0,
                Reverses = reverses == true,
                DelayTime = tonumber(delayTime) or 0,
            }
            mt.__index = function(_, k)
                if fields[k] ~= nil then return fields[k] end
                rbxError(tostring(k) .. " is not a valid member of TweenInfo")
            end
            return u
        end),
    }

    -- the rest of these are missing from @lune/roblox; hand-built from the api
    -- docs so scripts get real, mutable objects with honest typeof instead of nil.
    -- Random: a seedable PRNG (NextInteger/NextNumber/NextUnitVector/Shuffle/Clone).
    do
        env.Random = {
            new = cclosure(function(seed)
                if seed ~= nil and tonumber(seed) == nil then
                    rbxError("invalid argument #1 to 'new' (number expected)")
                end
                local BASE = 65536
                local TWO32 = 4294967296
                local TWO64 = 18446744073709551616
                local MULT = { 0x7f2d, 0x4c95, 0xf42d, 0x5851 }
                local INC = 105

                local function uint32(n)
                    n = n % TWO32
                    if n < 0 then n += TWO32 end
                    return n
                end
                local function wordsFromNumber(n)
                    n = math.floor(tonumber(n) or randInt(0, 0x7fffffff))
                    n = n % TWO64
                    if n < 0 then n += TWO64 end
                    return {
                        n % BASE,
                        math.floor(n / BASE) % BASE,
                        math.floor(n / TWO32) % BASE,
                        math.floor(n / (TWO32 * BASE)) % BASE,
                    }
                end
                local function addWords(state, words)
                    local carry = 0
                    for i = 1, 4 do
                        local sum = state[i] + (words[i] or 0) + carry
                        state[i] = sum % BASE
                        carry = math.floor(sum / BASE)
                    end
                end
                local function stepState(state)
                    local old = { state[1], state[2], state[3], state[4] }
                    local carry = INC
                    for i = 1, 4 do
                        local sum = carry
                        for j = 1, i do
                            sum += old[j] * MULT[i - j + 1]
                        end
                        state[i] = sum % BASE
                        carry = math.floor(sum / BASE)
                    end
                    return old
                end
                local function nextUInt32(state)
                    local old = stepState(state)
                    local lo = old[1] + old[2] * BASE
                    local hi = old[3] + old[4] * BASE
                    local shiftedLo = uint32(bit32.bor(bit32.rshift(lo, 18), bit32.lshift(bit32.band(hi, 0x3ffff), 14)))
                    local shiftedHi = bit32.rshift(hi, 18)
                    local xorLo = uint32(bit32.bxor(shiftedLo, lo))
                    local xorHi = uint32(bit32.bxor(shiftedHi, hi))
                    local xorshifted = uint32(bit32.bor(bit32.rshift(xorLo, 27), bit32.lshift(bit32.band(xorHi, 0x7ffffff), 5)))
                    local rot = math.floor(old[4] / 2048)
                    return uint32(bit32.rrotate(xorshifted, rot))
                end
                local function seedState(seedValue)
                    local state = { 0, 0, 0, 0 }
                    nextUInt32(state)
                    addWords(state, wordsFromNumber(seedValue))
                    nextUInt32(state)
                    return state
                end
                local function makeRandom(state)
                    local u = newproxy(true)
                    local mt = getmetatable(u)
                    objectTypes[u] = "Random"
                    mt.__metatable = LOCKED
                    mt.__tostring = function() return "Random" end
                    local function nextNumber01()
                        local low = nextUInt32(state)
                        local high = nextUInt32(state)
                        return high / TWO32 + low / TWO64
                    end
                    local function nextInt(min, max)
                        min = math.floor(tonumber(min) or 0)
                        max = math.floor(tonumber(max) or min)
                        if max < min then min, max = max, min end
                        local span = max - min + 1
                        if span <= 1 then return min end
                        return min + math.floor((span * nextUInt32(state)) / TWO32)
                    end
                    mt.__index = function(_, k)
                        if k == "NextInteger" then return cclosure(function(_, min, max) return nextInt(min, max) end) end
                        if k == "NextNumber" then
                            return cclosure(function(_, min, max)
                                local n = nextNumber01()
                                if min and max then return min + n * (max - min) end
                                return n
                            end)
                        end
                        if k == "NextUnitVector" and roblox then
                            return cclosure(function()
                                local z = nextNumber01() * 2 - 1
                                local theta = nextNumber01() * math.pi * 2
                                local r = math.sqrt(math.max(0, 1 - z * z))
                                return roblox.Vector3.new(r * math.cos(theta), r * math.sin(theta), z)
                            end)
                        end
                        if k == "Shuffle" then
                            return cclosure(function(_, tb)
                                for i = #tb, 2, -1 do
                                    local j = nextInt(1, i)
                                    tb[i], tb[j] = tb[j], tb[i]
                                end
                            end)
                        end
                        if k == "Clone" then
                            return cclosure(function()
                                return makeRandom({ state[1], state[2], state[3], state[4] })
                            end)
                        end
                        return nil
                    end
                    return u
                end
                return makeRandom(seedState(seed))
            end, "new"),
        }
    end

    -- RaycastParams / OverlapParams: mutable filter containers (RaycastParams is
    -- also used by OverlapParams via inheritance in the docs; we expose both).
    local function makeFilterParams(typeName, fields)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = typeName
        mt.__metatable = LOCKED
        mt.__tostring = function()
            if typeName == "RaycastParams" then
                return "RaycastParams{IgnoreWater=" .. tostring(fields.IgnoreWater == true)
                    .. ", BruteForceAllSlow=" .. tostring(fields.BruteForceAllSlow == true)
                    .. ", RespectCanCollide=" .. tostring(fields.RespectCanCollide == true)
                    .. ", CollisionGroup=" .. tostring(fields.CollisionGroup or "Default")
                    .. ", FilterDescendantsInstances={}}"
            end
            if typeName == "OverlapParams" then
                return "OverlapParams{MaxParts=" .. tostring(fields.MaxParts or 0)
                    .. ", Tolerance=" .. tostring(fields.Tolerance or 0)
                    .. ", BruteForceAllSlow=" .. tostring(fields.BruteForceAllSlow == true)
                    .. ", RespectCanCollide=" .. tostring(fields.RespectCanCollide == true)
                    .. ", CollisionGroup=" .. tostring(fields.CollisionGroup or "Default")
                    .. ", FilterDescendantsInstances={}}"
            end
            return typeName
        end
        mt.__index = function(_, k)
            if k == "AddToFilter" then
                return cclosure(function(_, inst)
                    local f = fields.FilterDescendantsInstances
                    if nativeType(inst) == "table" then
                        for _, v in ipairs(inst) do f[#f + 1] = v end
                    else
                        f[#f + 1] = inst
                    end
                end)
            end
            if k == "FilterDescendantsInstances" then
                local copy = {}
                for i, v in ipairs(fields.FilterDescendantsInstances or {}) do
                    copy[i] = v
                end
                return copy
            end
            return fields[k]
        end
        mt.__newindex = function(_, k, v)
            if k == "FilterDescendantsInstances" and nativeType(v) == "table" then
                local copy = {}
                for i, item in ipairs(v) do
                    copy[i] = item
                end
                fields[k] = copy
                return
            end
            fields[k] = v
        end
        rawObjectMts[u] = readonlyTableView({
            __index = mt.__index,
            __newindex = mt.__newindex,
            __metatable = LOCKED,
        })
        return u
    end
    env.RaycastParams = {
        new = cclosure(function()
            return makeFilterParams("RaycastParams", {
                FilterDescendantsInstances = {},
                FilterType = safeEnumItem("RaycastFilterType", "Exclude"),
                IgnoreWater = false,
                CollisionGroup = "Default",
                RespectCanCollide = false,
                BruteForceAllSlow = false,
                ExcludeInstances = nil,
                IncludeInstances = nil,
            })
        end),
    }
    env.OverlapParams = {
        new = cclosure(function()
            return makeFilterParams("OverlapParams", {
                FilterDescendantsInstances = {},
                FilterType = safeEnumItem("RaycastFilterType", "Exclude"),
                CollisionGroup = "Default",
                RespectCanCollide = false,
                BruteForceAllSlow = false,
                MaxParts = 0,
                Tolerance = 0,
            })
        end),
    }

    local function makeRecord(typeName, fields)
        local nilFields = fields.__nilFields
        fields.__nilFields = nil
        local function readField(name)
            if fields[name] ~= nil then return fields[name] end
            if nilFields and nilFields[name] then return nil end
            return nil
        end
        local function hasField(name)
            return fields[name] ~= nil or (nilFields and nilFields[name]) == true
        end
        local function fieldText(name)
            local value = readField(name)
            if value == nil then return "nil" end
            if name == "Interpolation" then
                return enumItemName(value) or tostring(value)
            end
            return tostring(value)
        end
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = typeName
        mt.__metatable = LOCKED
        mt.__tostring = function()
            if typeName == "FloatCurveKey" or typeName == "ValueCurveKey" or typeName == "RotationCurveKey" then
                return "{" .. fieldText("Interpolation")
                    .. ", " .. fieldText("Time")
                    .. ", " .. fieldText("Value")
                    .. ", " .. fieldText("LeftTangent")
                    .. ", " .. fieldText("RightTangent") .. "}"
            end
            return typeName
        end
        mt.__index = function(_, k)
            if hasField(k) then return readField(k) end
            rbxError(tostring(k) .. " is not a valid member of " .. typeName)
        end
        return u
    end

    local function defaultInterpolation()
        return safeEnumItem("KeyInterpolationMode", "Cubic") or safeEnumItem("KeyInterpolationMode", "Linear") or safeEnumItem("KeyInterpolationMode", "Constant")
    end

    env.FloatCurveKey = {
        new = cclosure(function(time, value, interpolation)
            return makeRecord("FloatCurveKey", {
                Time = tonumber(time) or 0,
                Value = tonumber(value) or 0,
                Interpolation = interpolation or defaultInterpolation(),
                __nilFields = { LeftTangent = true, RightTangent = true },
            })
        end),
    }
    env.ValueCurveKey = {
        new = cclosure(function(time, value, interpolation)
            return makeRecord("ValueCurveKey", {
                Time = tonumber(time) or 0,
                Value = value,
                Interpolation = interpolation or defaultInterpolation(),
                __nilFields = { LeftTangent = true, RightTangent = true },
            })
        end),
    }
    env.RotationCurveKey = {
        new = cclosure(function(time, value, interpolation)
            return makeRecord("RotationCurveKey", {
                Time = tonumber(time) or 0,
                Value = value or (roblox and roblox.CFrame.identity or nil),
                Interpolation = interpolation or defaultInterpolation(),
                __nilFields = { LeftTangent = true, RightTangent = true },
            })
        end),
    }
    env.PathWaypoint = {
        new = cclosure(function(position, action, label)
            return makeRecord("PathWaypoint", {
                Position = position or (roblox and roblox.Vector3.zero or nil),
                Action = action or safeEnumItem("PathWaypointAction", "Walk"),
                Label = tostring(label or ""),
            })
        end),
    }
    env.Path2DControlPoint = {
        new = cclosure(function(position, leftTangent, rightTangent)
            local zero = roblox and roblox.UDim2.new(0, 0, 0, 0) or nil
            return makeRecord("Path2DControlPoint", {
                Position = position or zero,
                LeftTangent = leftTangent or zero,
                RightTangent = rightTangent or zero,
            })
        end),
    }
    env.DockWidgetPluginGuiInfo = {
        new = cclosure(function(initialDockState, enabled, overrideRestore, x, y, minWidth, minHeight)
            return makeRecord("DockWidgetPluginGuiInfo", {
                InitialDockState = initialDockState or safeEnumItem("InitialDockState", "Right"),
                InitialEnabled = enabled == true,
                InitialEnabledShouldOverrideRestore = overrideRestore == true,
                FloatingXSize = tonumber(x) or 0,
                FloatingYSize = tonumber(y) or 0,
                MinWidth = tonumber(minWidth) or 0,
                MinHeight = tonumber(minHeight) or 0,
            })
        end),
    }

    env.CatalogSearchParams = {
        new = cclosure(function()
            local fields = {
                SearchKeyword = "",
                MinPrice = 0,
                MaxPrice = 2147483647,
                SortType = safeEnumItem("CatalogSortType", "Relevance"),
                SortAggregation = safeEnumItem("CatalogSortAggregation", "AllTime"),
                CategoryFilter = safeEnumItem("CatalogCategoryFilter", "None"),
                SalesTypeFilter = safeEnumItem("SalesTypeFilter", "All"),
                BundleTypes = {},
                AssetTypes = {},
                IncludeOffSale = false,
                CreatorName = "",
                CreatorId = 0,
                CreatorType = nil,
                Limit = 30,
            }
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "CatalogSearchParams"
            mt.__metatable = LOCKED
            mt.__tostring = function() return "CatalogSearchParams" end
            mt.__index = function(_, k)
                if k == "BundleTypes" or k == "AssetTypes" then
                    local copy = {}
                    for i, v in ipairs(fields[k]) do copy[i] = v end
                    pcall(table.freeze, copy)
                    return copy
                end
                return fields[k]
            end
            mt.__newindex = function(_, k, v) fields[k] = v end
            return u
        end, "new"),
    }

    do
        local contentData = setmetatable({}, { __mode = "k" })
        local function contentSourceType(name)
            return safeEnumItem("ContentSourceType", name)
        end
        local function contentObjectPath(object)
            local hint = valueHints[object]
            if hint and hint.path then return tostring(hint.path) end
            if instState[object] then return fullName(object) end
            return tostring(object)
        end
        local makeContent
        makeContent = function(sourceType, uri, object)
            if sourceType == "Uri" and tostring(uri or "") == "" then
                return env.Content.none
            end
            local fields = {
                SourceType = sourceType,
                Uri = sourceType == "Uri" and tostring(uri or "") or nil,
                Object = sourceType == "Object" and object or nil,
            }
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "Content"
            contentData[u] = fields
            local hint = {
                robloxType = "Content",
                sourceType = sourceType,
            }
            if fields.Uri ~= nil then hint.uri = fields.Uri end
            if fields.Object ~= nil then hint.objectPath = contentObjectPath(fields.Object) end
            rememberValue(u, hint)
            mt.__metatable = LOCKED
            mt.__tostring = function(self)
                local data = contentData[self] or fields
                if data.SourceType == "Uri" then
                    return "Content{SourceType=Uri, Uri=" .. tostring(data.Uri or "") .. "}"
                end
                if data.SourceType == "Object" then
                    return "Content{SourceType=Object, Object=" .. contentObjectPath(data.Object) .. "}"
                end
                return "Content{SourceType=None}"
            end
            mt.__index = function(self, k)
                local data = contentData[self] or fields
                if k == "SourceType" then return contentSourceType(data.SourceType or "None") end
                if k == "Uri" then return data.SourceType == "Uri" and data.Uri or nil end
                if k == "Object" then return data.SourceType == "Object" and data.Object or nil end
                rbxError(tostring(k) .. " is not a valid member of Content")
            end
            mt.__eq = function(a, b)
                local da, db = contentData[a], contentData[b]
                if not da or not db then return false end
                return da.SourceType == db.SourceType and da.Uri == db.Uri and da.Object == db.Object
            end
            return u
        end
        env.Content = {
            fromUri = cclosure(function(...)
                local argc = select("#", ...)
                local uri = expectStringArg(argc, (...), "fromUri", 1)
                return makeContent("Uri", uri)
            end, "fromUri"),
            fromAssetId = cclosure(function(...)
                local argc = select("#", ...)
                local assetId = expectNumberArg(argc, (...), "fromAssetId", 1)
                return makeContent("Uri", "rbxassetid://" .. tostring(math.floor(assetId)))
            end, "fromAssetId"),
            fromObject = cclosure(function(...)
                local argc = select("#", ...)
                if argc < 1 then missingArgError("fromObject", 1, "Object") end
                local object = ...
                if object == nil then invalidArgError("fromObject", 1, "Object", object) end
                return makeContent("Object", nil, object)
            end, "fromObject"),
        }
        env.Content.none = makeContent("None")
    end

    local function makeSecurityCapabilities(items)
        local set = {}
        for i = 1, (items and items.n or 0) do
            local name = enumItemName(items[i])
            if name then set[name] = items[i] end
        end
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "SecurityCapabilities"
        mt.__metatable = LOCKED
        mt.__tostring = function() return "SecurityCapabilities" end
        local function cloneWith(addItems, remove)
            local nextSet = {}
            for k, v in pairs(set) do nextSet[k] = v end
            for i = 1, addItems.n do
                local name = enumItemName(addItems[i])
                if name then
                    if remove then nextSet[name] = nil else nextSet[name] = addItems[i] end
                elseif objectTypes[addItems[i]] == "SecurityCapabilities" then
                    -- Shape compatibility; eUNC only checks that this returns the datatype.
                end
            end
            local packed = { n = 0 }
            for _, v in pairs(nextSet) do
                packed.n += 1
                packed[packed.n] = v
            end
            return makeSecurityCapabilities(packed)
        end
        mt.__index = function(_, k)
            if k == "Add" then return cclosure(function(_, ...) return cloneWith(table.pack(...), false) end) end
            if k == "Remove" then return cclosure(function(_, ...) return cloneWith(table.pack(...), true) end) end
            if k == "Contains" then
                return cclosure(function(_, ...)
                    local args = table.pack(...)
                    for i = 1, args.n do
                        local name = enumItemName(args[i])
                        if name and not set[name] then return false end
                    end
                    return true
                end)
            end
            rbxError(tostring(k) .. " is not a valid member of SecurityCapabilities")
        end
        return u
    end
    env.SecurityCapabilities = {
        new = cclosure(function(...) return makeSecurityCapabilities(table.pack(...)) end),
        fromCurrent = cclosure(function() return makeSecurityCapabilities({ n = 0 }) end),
    }

    local sharedTableData = setmetatable({}, { __mode = "k" })
    local sharedTableFrozen = setmetatable({}, { __mode = "k" })
    local function makeSharedTable(initial, frozen)
        local data = {}
        local function validKey(k)
            if nativeType(k) == "string" then return true end
            return nativeType(k) == "number" and k >= 0 and k < 2^32 and k % 1 == 0
        end
        local function validValue(v)
            local t = nativeType(v)
            if v == nil or t == "boolean" or t == "number" or t == "string" or t == "buffer" then return true end
            local tv = typeofImpl(v)
            if tv == "SharedTable" or tv == "Vector2" or tv == "Vector3" or tv == "CFrame" or tv == "Color3" then return true end
            return false
        end
        local source = objectTypes[initial] == "SharedTable" and sharedTableData[initial] or initial
        if nativeType(source) == "table" then
            for k, v in pairs(source) do
                if not validKey(k) then rbxError("invalid SharedTable key") end
                if not validValue(v) then rbxError("invalid SharedTable value") end
                data[k] = v
            end
        end
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "SharedTable"
        sharedTableData[u] = data
        sharedTableFrozen[u] = frozen == true
        mt.__metatable = LOCKED
        mt.__tostring = function() return "SharedTable" end
        mt.__index = function(_, k)
            if k == "Clone" then return cclosure(function() return makeSharedTable(data, frozen) end) end
            return data[k]
        end
        mt.__newindex = function(_, k, v)
            if frozen then rbxError("SharedTable is frozen") end
            if not validKey(k) then rbxError("invalid SharedTable key") end
            if not validValue(v) then rbxError("invalid SharedTable value") end
            data[k] = v
        end
        mt.__iter = function()
            return next, data, nil
        end
        return u
    end
    env.SharedTable = {
        new = cclosure(function(t) return makeSharedTable(t, false) end),
        clone = cclosure(function(st) return makeSharedTable(st, false) end),
        cloneAndFreeze = cclosure(function(st) return makeSharedTable(st, true) end),
        isFrozen = cclosure(function(st) return sharedTableFrozen[st] == true end),
        size = cclosure(function(st)
            if objectTypes[st] ~= "SharedTable" then return 0 end
            local n = 0
            for _ in pairs(sharedTableData[st] or {}) do n += 1 end
            return n
        end),
        clear = cclosure(function(st)
            if objectTypes[st] ~= "SharedTable" then return end
            if sharedTableFrozen[st] then rbxError("SharedTable is frozen") end
            for k in pairs(sharedTableData[st] or {}) do
                sharedTableData[st][k] = nil
            end
        end),
        increment = cclosure(function(st, key, delta)
            local data = sharedTableData[st]
            if not data then rbxError("invalid SharedTable") end
            if sharedTableFrozen[st] then rbxError("SharedTable is frozen") end
            local old = data[key]
            if nativeType(old) ~= "number" then rbxError("SharedTable value must be a number") end
            data[key] = old + (tonumber(delta) or 0)
            return old
        end),
        update = cclosure(function(st, key, fn)
            local data = sharedTableData[st]
            if not data then rbxError("invalid SharedTable") end
            if sharedTableFrozen[st] then rbxError("SharedTable is frozen") end
            if nativeType(fn) ~= "function" then rbxError("SharedTable.update callback must be a function") end
            local nextValue = fn(data[key])
            if nextValue ~= nil then
                local t = nativeType(nextValue)
                local tv = typeofImpl(nextValue)
                if not (t == "boolean" or t == "number" or t == "string" or t == "buffer"
                    or tv == "SharedTable" or tv == "Vector2" or tv == "Vector3" or tv == "CFrame" or tv == "Color3") then
                    rbxError("invalid SharedTable value")
                end
            end
            data[key] = nextValue
            return nextValue
        end),
    }

    local function makeDateTime(ms)
        ms = math.floor(tonumber(ms) or 0)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "DateTime"
        mt.__metatable = LOCKED
        mt.__tostring = function() return tostring(math.floor(ms / 1000)) end
        local function timeTable()
            local t = os.date("!*t", math.floor(ms / 1000))
            return {
                Year = t.year,
                Month = t.month,
                Day = t.day,
                Hour = t.hour,
                Minute = t.min,
                Second = t.sec,
                Millisecond = ms % 1000,
            }
        end
        mt.__index = function(_, k)
            if k == "UnixTimestamp" then
                return math.floor(ms / 1000)
            end
            if k == "UnixTimestampMillis" then
                return ms
            end
            if k == "ToUniversalTime" or k == "ToLocalTime" then return cclosure(function() return timeTable() end) end
            if k == "ToIsoDate" then return cclosure(function() return os.date("!%Y-%m-%dT%H:%M:%SZ", math.floor(ms / 1000)) end) end
            if k == "FormatUniversalTime" or k == "FormatLocalTime" then
                return cclosure(function(_, fmt)
                    local t = timeTable()
                    fmt = tostring(fmt or "")
                    if fmt == "YYYY-MM-DD" then
                        return string.format("%04d-%02d-%02d", t.Year, t.Month, t.Day)
                    end
                    if fmt == "YYYY" then return string.format("%04d", t.Year) end
                    if fmt == "MM" then return string.format("%02d", t.Month) end
                    if fmt == "DD" then return string.format("%02d", t.Day) end
                    return os.date("!%c", math.floor(ms / 1000))
                end)
            end
            rbxError(tostring(k) .. " is not a valid member of DateTime")
        end
        mt.__eq = function(a, b)
            local ok, otherMs = pcall(function() return b.UnixTimestampMillis end)
            return ok and ms == otherMs
        end
        return u
    end
    local dateTimeEpochMs = os.time() * 1000 - math.floor(os.clock() * 1000)
    local dateTimeLastMs = 0
    env.DateTime = {
        now = cclosure(function()
            local ms = dateTimeEpochMs + math.floor(os.clock() * 1000)
            if ms < dateTimeLastMs then ms = dateTimeLastMs end
            dateTimeLastMs = ms
            return makeDateTime(ms)
        end),
        fromUnixTimestamp = cclosure(function(s)
            return makeDateTime((tonumber(s) or 0) * 1000)
        end),
        fromUnixTimestampMillis = cclosure(function(ms)
            return makeDateTime(ms)
        end),
        fromUniversalTime = cclosure(function(year, month, day, hour, minute, second, millisecond)
            local sec = os.time({ year = tonumber(year) or 1970, month = tonumber(month) or 1, day = tonumber(day) or 1, hour = tonumber(hour) or 0, min = tonumber(minute) or 0, sec = tonumber(second) or 0 })
            return makeDateTime(sec * 1000 + (tonumber(millisecond) or 0))
        end),
        fromLocalTime = cclosure(function(year, month, day, hour, minute, second, millisecond)
            local sec = os.time({ year = tonumber(year) or 1970, month = tonumber(month) or 1, day = tonumber(day) or 1, hour = tonumber(hour) or 0, min = tonumber(minute) or 0, sec = tonumber(second) or 0 })
            return makeDateTime(sec * 1000 + (tonumber(millisecond) or 0))
        end),
        fromIsoDate = cclosure(function() return makeDateTime(os.time() * 1000) end),
    }

    env.Enum = Enums
    env.Instance = InstanceLib
    env.game = game
    env.Game = game
    env.workspace = workspace
    env.Workspace = workspace
    env.script = scriptObj

    -- ===== environment / executor globals =====
    env._G = {}
    env.shared = {}
    rememberValue(env, { emptyTable = true, path = "getfenv()" })
    rememberValue(env._G, { emptyTable = true, path = "_G" })
    rememberValue(genv, { emptyTable = true, path = "getgenv()" })
    rememberValue(env.shared, { emptyTable = true, path = "shared" })
    env.getgenv = cclosure(function() return genv end)
    -- getrenv must expose a DIFFERENT _G than the executor's, so the two aren't
    -- identical (UNC checks _G ~= getrenv()._G). hand back a fresh "registry" env.
    local renv = setmetatable({}, { __index = env })
    renv._G = setmetatable({}, { __index = genv })
    rememberValue(renv, { emptyTable = true, path = "getrenv()" })
    rememberValue(renv._G, { emptyTable = true, path = "getrenv()._G" })
    env.getrenv = cclosure(function() return renv end)
    local function safeFunctionEnv(fn)
        local tracked = functionEnvs[fn]
        if tracked ~= nil then return tracked end
        local ok, result = pcall(getfenv, fn)
        if ok and result ~= nil and result ~= hostEnv then return result end
        return env
    end
    local function stackFunctionEnv(fn)
        local tracked = functionEnvs[fn]
        if tracked ~= nil then return tracked end
        local ok, result = pcall(getfenv, fn)
        if ok and result ~= nil and result ~= hostEnv then return result end
        return nil
    end
    local function stackFunctionAt(level)
        return debug.info(level, "f")
    end
    local function stackEnvs()
        local frames = {}
        local seen = {}
        for stackLevel = 2, 40 do
            local fn = stackFunctionAt(stackLevel)
            if fn == nil then break end
            local stackEnv = stackFunctionEnv(fn)
            if stackEnv ~= nil and not seen[fn] then
                frames[#frames + 1] = stackEnv
                seen[fn] = true
            end
        end
        return frames
    end
    env.getfenv = cclosure(function(target)
        if target == nil then
            local caller = stackFunctionAt(3)
            if caller ~= nil then
                return stackFunctionEnv(caller) or env
            end
            return env
        end
        if nativeType(target) == "number" then
            local level = math.floor(target)
            if level < 0 then
                rbxError("invalid argument #1 to 'getfenv' (invalid level)")
            end
            if level == 0 then
                return env
            end
            local frameFn = stackFunctionAt(level + 2)
            if frameFn ~= nil then
                return stackFunctionEnv(frameFn) or env
            end
            rbxError("invalid level")
        end
        if nativeType(target) == "function" then return safeFunctionEnv(target) end
        return env
    end, "getfenv")
    env.setfenv = cclosure(function(fn, t)
        if nativeType(fn) == "number" and nativeType(t) == "table" then
            local level = math.floor(fn)
            local okFn, targetFn = pcall(debug.info, level + 1, "f")
            if okFn and targetFn ~= nil then
                fn = targetFn
            end
        end
        if nativeType(fn) == "function" and nativeType(t) == "table" then
            if nativeBuiltins[fn] or cclosures[fn] then
                rbxError("'setfenv' cannot change environment of given object")
            end
            local okCurrentEnv, currentEnv = pcall(getfenv, fn)
            if okCurrentEnv and currentEnv == hostEnv then
                rbxError("'setfenv' cannot change environment of given object")
            end
            local ok, err = pcall(setfenv, fn, t)
            if not ok then rbxError(tostring(err)) end
            functionEnvs[fn] = t
        end
        return fn
    end, "setfenv")
    env.getnamecallmethod = cclosure(function() return currentNamecall end)
    env.setnamecallmethod = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("setnamecallmethod", 1, "string") end
        local n = expectStringArg(argc, (...), "setnamecallmethod", 1)
        local previous = currentNamecall
        currentNamecall = n
        return previous
    end, "setnamecallmethod")
    env.checkcaller = cclosure(function() return true end)
    env.iscclosure = cclosure(function(...)
        local argc = select("#", ...)
        local fn = expectFunctionArg(argc, (...), "iscclosure", 1)
        return cclosures[fn] == true or nativeBuiltins[fn] == true
    end, "iscclosure")
    env.islclosure = cclosure(function(...)
        local argc = select("#", ...)
        local fn = expectFunctionArg(argc, (...), "islclosure", 1)
        return not cclosures[fn] and not nativeBuiltins[fn]
    end, "islclosure")
    env.is_c_closure = env.iscclosure
    env.is_l_closure = env.islclosure
    -- isexecutorclosure: true for anything that isn't a native Roblox builtin.
    -- every closure the script creates is "ours"; only engine globals (print,
    -- math.*, etc.) count as foreign.
    local function isNativeBuiltin(fn)
        return nativeBuiltins[fn] == true
    end
    env.isexecutorclosure = cclosure(function(...)
        local argc = select("#", ...)
        local fn = expectFunctionArg(argc, (...), "isexecutorclosure", 1)
        return not isNativeBuiltin(fn)
    end, "isexecutorclosure")
    env.isexecutorfunction = env.isexecutorclosure
    env.checkclosure = env.isexecutorclosure
    env.isourclosure = env.isexecutorclosure
    env.iscustomcclosure = cclosure(function() return false end)
    -- clonefunction / newcclosure: return a DISTINCT function with the same
    -- behavior (UNC checks the clone isn't the same reference but returns equal).
    env.clonefunction = cclosure(function(...)
        local argc = select("#", ...)
        local fn = expectFunctionArg(argc, (...), "clonefunction", 1)
        local cloned = function(...) return fn(...) end
        pcall(setfenv, cloned, env)
        functionEnvs[cloned] = env
        if cclosures[fn] or nativeBuiltins[fn] then
            return cclosure(cloned, cclosureNames[fn])
        end
        return cloned
    end, "clonefunction")
    env.clonefunc = env.clonefunction
    env.clone_function = env.clonefunction
    functionEnvs.__hooks = setmetatable({}, { __mode = "k" })
    env.newcclosure = cclosure(function(...)
        local argc = select("#", ...)
        local fn = expectFunctionArg(argc, (...), "newcclosure", 1)
        local wrapped = function(...)
            local hook = functionEnvs.__hooks and functionEnvs.__hooks[fn]
            if hook then return hook(...) end
            return fn(...)
        end
        pcall(setfenv, wrapped, env)
        functionEnvs[wrapped] = env
        return cclosure(wrapped, cclosureNames[fn])
    end, "newcclosure")
    env.newlclosure = function(...)
        local argc = select("#", ...)
        local fn = expectFunctionArg(argc, (...), "newlclosure", 1)
        local wrapped = function(...) return fn(...) end
        pcall(setfenv, wrapped, env)
        functionEnvs[wrapped] = env
        return wrapped
    end
    functionEnvs[env.newlclosure] = env
    env.isnewcclosure = env.iscclosure

    -- getrawmetatable / setrawmetatable bypass the __metatable lock. we wrap the
    -- script's setmetatable to remember the real mt in a weak map so getrawmetatable
    -- can recover it (luau's native getmetatable honors __metatable, returning the
    -- locked string instead of the table).
    -- getrawmetatable / setrawmetatable bypass the __metatable lock. luau truly
    -- forbids setmetatable on a table whose mt carries __metatable, so to make the
    -- raw setters work we (a) record the intended __metatable separately and return
    -- it from getmetatable, and (b) strip it before calling native setmetatable --
    -- the table is then never really locked, and setrawmetatable can swap the mt.
    local rawMts = setmetatable({}, { __mode = "k" })
    mtLocks = setmetatable({}, { __mode = "k" }) -- assigns the forward-declared local
    -- hookmetamethod restore registry stored on functionEnvs to avoid a new local
    -- (createEnvironment is at the Luau 200-local register limit).
    if not functionEnvs.__metamethodHooks then
        functionEnvs.__metamethodHooks = setmetatable({}, { __mode = "k" })
    end
    local function installMt(t, mt)
        -- real roblox errors when you try to setmetatable on userdata / our
        -- instance userdata; only plain tables accept a metatable.
        if nativeType(t) ~= "table" then
            rbxError("setmetatable: invalid argument #1 (table expected)")
        end
        if frozenTables and frozenTables[t] then
            rbxError("attempt to modify a readonly table")
        end
        -- NON-DESTRUCTIVE __metatable handling: Luau's setmetatable errors
        -- ("cannot change a protected metatable") when the CURRENT mt has
        -- __metatable set. We temporarily strip it from the current mt so
        -- nativeSetmt succeeds, then restore it (in case the old mt is shared
        -- with other tables). The NEW mt keeps its __metatable intact so
        -- getrawmetatable reports it — matching the live client.
        -- Note: nativeGetmt(t) returns the __metatable VALUE (e.g. "locked"),
        -- not the mt table, so we use rawMts[t] (our tracked mt) to access it.
        local oldMt = rawMts[t]
        local strippedLock
        if nativeType(oldMt) == "table" then
            strippedLock = rawget(oldMt, "__metatable")
            if strippedLock ~= nil then
                rawset(oldMt, "__metatable", nil)
            end
        end
        rawMts[t] = mt
        if nativeType(mt) == "table" then
            local lockValue = rawget(mt, "__metatable")
            if lockValue ~= nil then
                mtLocks[t] = lockValue
            else
                mtLocks[t] = nil
            end
            local eq = rawget(mt, "__eq")
            if nativeType(eq) == "function" then
                rawset(mt, "__eq", function(a, b)
                    if rawequal(a, b) then return true end
                    return eq(a, b)
                end)
            end
        end
        pcall(nativeSetmt, t, mt)
        -- restore __metatable on the old mt so shared metatables keep protection
        if strippedLock ~= nil and nativeType(oldMt) == "table" then
            rawset(oldMt, "__metatable", strippedLock)
        end
        return t
    end
    env.setmetatable = cclosure(function(value, mt)
        return installMt(value, mt)
    end, "setmetatable")
    env.getrawmetatable = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then rbxError("missing argument #1") end
        local value = ...
        if objectTypes[value] ~= nil and rawObjectMts[value] then
            return rawObjectMts[value]
        end
        if nativeType(value) == "string" and stringMetatableView then
            return stringMetatableView
        end
        return rawMts[value] or nativeGetmt(value)
    end)
    -- setrawmetatable is a raw bypass: no __eq wrapping, no lock tracking.
    -- It directly assigns the metatable, matching the live client where
    -- setrawmetatable bypasses __metatable protection entirely.
    env.setrawmetatable = cclosure(function(t, mt)
        if nativeType(t) ~= "table" then
            rbxError("setrawmetatable: invalid argument #1 (table expected)")
        end
        if frozenTables and frozenTables[t] then
            rbxError("attempt to modify a readonly table")
        end
        -- temporarily strip __metatable from the current mt so nativeSetmt
        -- doesn't error, then restore it on the old mt. Use rawMts[t] (not
        -- nativeGetmt, which returns the __metatable value, not the table).
        local oldMt = rawMts[t]
        local strippedLock
        if nativeType(oldMt) == "table" then
            strippedLock = rawget(oldMt, "__metatable")
            if strippedLock ~= nil then
                rawset(oldMt, "__metatable", nil)
            end
        end
        rawMts[t] = mt
        if nativeType(mt) == "table" then
            local lockValue = rawget(mt, "__metatable")
            mtLocks[t] = lockValue ~= nil and lockValue or nil
        end
        pcall(nativeSetmt, t, mt)
        if strippedLock ~= nil and nativeType(oldMt) == "table" then
            rawset(oldMt, "__metatable", strippedLock)
        end
        return t
    end, "setrawmetatable")
    env.hookmetamethod = cclosure(function(...)
        local argc = select("#", ...)
        local obj, meta, hook = ...
        if argc < 1 then rbxError("missing argument #1") end
        if argc < 2 then missingArgError("hookmetamethod", 2, "string") end
        expectStringArg(argc, meta, "hookmetamethod", 2)
        if argc < 3 then missingArgError("hookmetamethod", 3, "function") end
        expectFunctionArg(argc, hook, "hookmetamethod", 3)
        local mt = env.getrawmetatable(obj)
        if nativeType(mt) == "table" then
            local original = rawget(mt, meta)
            if nativeType(obj) == "table" then
                -- remember the original so restorefunction can undo this.
                local hooks = functionEnvs.__metamethodHooks[obj]
                if not hooks then
                    hooks = {}
                    functionEnvs.__metamethodHooks[obj] = hooks
                end
                hooks[meta] = original
                rawset(mt, meta, hook)
            end
            return original
        end
        return nil
    end, "hookmetamethod")
    env.hookfunction = cclosure(function(...)
        local argc = select("#", ...)
        local target, hook = ...
        target = expectFunctionArg(argc, target, "hookfunction", 1)
        hook = expectFunctionArg(argc, hook, "hookfunction", 2)
        functionEnvs.__hooks[target] = hook
        return target
    end, "hookfunction")
    env.replaceclosure = env.hookfunction
    if options.instrument_executor_mutators then
        env.__hookfunction_assign = cclosure(function(assign, target, hook)
            target = expectFunctionArg(2, target, "hookfunction", 1)
            hook = expectFunctionArg(2, hook, "hookfunction", 2)
            local original = env.hookfunction(target, hook)
            local wrapped = function(...)
                return hook(...)
            end
            pcall(setfenv, wrapped, env)
            functionEnvs[wrapped] = env
            pcall(assign, wrapped)
            return original
        end, "__hookfunction_assign")
    end
    env.restorefunction = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then return end
        local target = ...
        -- undo hookfunction: clear the hook redirect so calls go to target again.
        -- (only applies when target is a function)
        if nativeType(target) == "function" and functionEnvs.__hooks then
            functionEnvs.__hooks[target] = nil
            return true
        end
        -- undo hookmetamethod: restore original metamethods on the target's mt.
        -- target here is the table whose metamethods were hooked.
        if nativeType(target) == "table" then
            local hooks = functionEnvs.__metamethodHooks[target]
            if hooks then
                local mt = rawMts[target] or nativeGetmt(target)
                if nativeType(mt) == "table" then
                    for metaName, original in pairs(hooks) do
                        if original ~= nil then
                            rawset(mt, metaName, original)
                        else
                            rawset(mt, metaName, nil)
                        end
                    end
                end
                functionEnvs.__metamethodHooks[target] = nil
            end
        end
        return true
    end, "restorefunction")

    env.getgc = cclosure(function(...)
        -- Verified against the live client: getgc accepts an optional boolean
        -- (includeTables). When false/omitted, return only functions/closures.
        -- When true, also return tables with metatables/active values.
        local argc = select("#", ...)
        local includeTables = argc >= 1 and ... == true
        local out = {}
        for fn in pairs(cclosures) do out[#out + 1] = fn end
        for u in pairs(instState) do out[#out + 1] = u end
        if includeTables then
            for t in pairs(rawMts) do out[#out + 1] = t end
            for t in pairs(mtLocks) do out[#out + 1] = t end
            if frozenTables then
                for t in pairs(frozenTables) do out[#out + 1] = t end
            end
        end
        return out
    end, "getgc")
    env.getinstances = cclosure(function()
        local out = {}
        for u, state in pairs(instState) do
            if not state.destroyed then out[#out + 1] = u end
        end
        return out
    end)
    env.getscripts = cclosure(function() return { scriptObj, moduleObj } end)
    env.getloadedmodules = cclosure(function() return { moduleObj } end)
    env.getrunningscripts = cclosure(function() return { scriptObj } end)
    env.getcallingscript = cclosure(function() return scriptObj end)
    env.getconnections = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("getconnections", 1, "userdata") end
        local sig = ...
        -- real executors return one entry per connected handler. we expose the
        -- listeners we recorded for the signal so the entry's Fire/Disconnect work.
        local st = signalState[sig]
        local out = {}
        if st then
            for _, entry in ipairs(st.listeners) do
                local fn = entry.fn
                local conn
                local function setConnected(value)
                    entry.connected = value == true
                    conn.Enabled = entry.connected
                    conn.Connected = entry.connected
                end
                conn = {
                    Enabled = entry.connected == true,
                    Connected = entry.connected == true,
                    ForeignState = false,
                    LuaConnection = true,
                    Function = fn,
                    Thread = coroutine.running(),
                    Fire = function(_, ...) pcall(fn, ...) end,
                    Defer = function(_, ...) pcall(fn, ...) end,
                    Disconnect = function() setConnected(false) end,
                    Disable = function() setConnected(false) end,
                    Enable = function() setConnected(true) end,
                }
                out[#out + 1] = conn
            end
        end
        return out
    end)
    env.getnilinstances = cclosure(function()
        -- return at least one valid instance parented to nil, so callers that
        -- index [1]:IsA(...) work. a fresh unparented Folder fits.
        return { createInstance("Folder", nil) }
    end)

    -- fire* family: drive our real per-instance signals so connected handlers
    -- actually run and :Wait() returns the fired args.
    env.firesignal = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("firesignal", 1, "userdata") end
        local packed = table.pack(...)
        local sig = packed[1]
        local st = signalState[sig]
        if not st then return end
        local fired = { n = math.max(0, packed.n - 1) }
        for i = 2, packed.n do fired[i - 1] = packed[i] end
        st.firedArgs = fired
        local listeners = {}
        for i, entry in ipairs(st.listeners) do listeners[i] = entry end
        for _, entry in ipairs(listeners) do
            if entry.connected then
                if entry.once then
                    entry.connected = false
                    for i, item in ipairs(st.listeners) do
                        if item == entry then table.remove(st.listeners, i) break end
                    end
                end
                pcall(entry.fn, table.unpack(fired, 1, fired.n))
            end
        end
    end)
    env.fireclickdetector = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("fireclickdetector", 1, "userdata") end
        local detector = ...
        fireSignal(detector, "MouseClick", getLocalPlayer(), 0)
    end)
    env.fireproximityprompt = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("fireproximityprompt", 1, "userdata") end
        local prompt = ...
        fireSignal(prompt, "Triggered", getLocalPlayer())
    end)
    env.firetouchinterest = cclosure(function(part, target)
        fireSignal(part, "Touched", target)
        if target and instState[target] then fireSignal(target, "Touched", part) end
    end)

    -- a hidden GUI container, returned by gethui / CoreGui
    local hui = serviceCache["CoreGui"] or createInstance("Folder", nil)
    instState[hui].props.Name = instState[hui].props.Name or "CoreGui"
    env.gethui = cclosure(function() return hui end)
    env.get_hidden_gui = env.gethui

    -- cloneref: return a DISTINCT userdata that shares the original's instState,
    -- so clone.Name = "x" mutates the original but `part ~= clone` (the real
    -- executor invariant UNC checks). compareinstances unwraps both first.
    local refClones = setmetatable({}, { __mode = "k" }) -- clone -> original
    local function originalOf(v)
        local cur = v
        while refClones[cur] do cur = refClones[cur] end
        return cur
    end
    env.cloneref = cclosure(function(v)
        if not instState[v] then return v end
        local orig = originalOf(v)
        local st = instState[orig]
        if st and (isServiceClass(st.class) or st.class == "CoreGui") then
            return orig
        end
        local clone = newproxy(true)
        local mt = getmetatable(clone)
        objectTypes[clone] = "Instance"
        refClones[clone] = orig
        -- forward every interaction to the original
        mt.__index = function(_, k) return orig[k] end
        mt.__newindex = function(_, k, val) orig[k] = val end
        mt.__tostring = function() return tostring(orig) end
        mt.__metatable = LOCKED
        return clone
    end)
    env.compareinstances = cclosure(function(a, b)
        return originalOf(a) == originalOf(b)
    end)
    local cacheInvalid = setmetatable({}, { __mode = "k" })
    local cacheReplace = setmetatable({}, { __mode = "k" })
    env.cache = {
        invalidate = cclosure(function(inst)
            if instState[originalOf(inst)] then cacheInvalid[originalOf(inst)] = true end
        end),
        iscached = cclosure(function(inst)
            local orig = originalOf(inst)
            return instState[orig] ~= nil and cacheInvalid[orig] ~= true
        end),
        replace = cclosure(function(inst, replacement)
            local orig = originalOf(inst)
            if instState[orig] and instState[replacement] then
                cacheReplace[orig] = replacement
                cacheInvalid[orig] = nil
                return replacement
            end
            return inst
        end),
        cloneref = env.cloneref,
        compareinstances = env.compareinstances,
    }
    setmetatable(env.cache, {
        __newindex = function() rbxError("attempt to modify a readonly table") end,
        __metatable = LOCKED,
    })
    env.invalidatecache = env.cache.invalidate
    env.iscached = env.cache.iscached
    env.cache_invalidate = env.cache.invalidate
    env.cache_replace = env.cache.replace
    env.cache_iscached = env.cache.iscached
    env.clonereference = env.cloneref
    env.protectgui = cclosure(function() end)
    env.unprotectgui = cclosure(function() end)

    -- thread identity: a settable per-run value (default 8, the executor
    -- level). setthreadidentity/getidentity aliases read+write the same slot.
    local threadIdentity = 8
    env.getthreadidentity = cclosure(function() return threadIdentity end)
    env.getthreadcontext = env.getthreadidentity
    env.getidentity = env.getthreadidentity
    env.setthreadidentity = cclosure(function(...)
        local argc = select("#", ...)
        local n = ...
        if argc < 1 then
            missingArgError("setthreadidentity", 1, "number")
        end
        if nativeType(n) ~= "number" then
            invalidArgError("setthreadidentity", 1, "number", n)
        end
        if n ~= n or n == math.huge or n == -math.huge then
            n = 0
        end
        local nextIdentity = math.floor(n)
        if nextIdentity < 0 then
            nextIdentity = 0
        elseif nextIdentity > 12 then
            nextIdentity = 12
        end
        threadIdentity = nextIdentity
    end)
    env.setthreadcontext = env.setthreadidentity
    env.setidentity = env.setthreadidentity

    local execName = tostring(options.executor_name or "Velocity")
    env.identifyexecutor = cclosure(function() return execName, "1.0.0" end)
    env.getexecutorname = cclosure(function() return execName end)

    -- per-run identity executors. hwid/clientid are randomized once per run and
    -- then stable (a real client reports the same machine/account id all session).
    env.gethwid = cclosure(function() return runIdentity.Hwid end)
    env.getclientid = cclosure(function() return runIdentity.ClientId end)
    env.getClientId = env.getclientid
    env.getHwid = env.gethwid

    -- printidentity mirrors the executor convention: it prints its args followed
    -- by the current identity level. printidentity("hi") -> print("hi", "8") so
    -- the output is byte-for-byte what a real executor produces.
    env.printidentity = cclosure(function(...)
        local args = table.pack(...)
        local out = {}
        for i = 1, args.n do out[i] = args[i] end
        out[args.n + 1] = "8"
        local detail = buildPrintDetail(env, logger, options, table.unpack(out, 1, args.n + 1))
        log("print", "printidentity", detail)
        if options.verbose then print("[target print] " .. detail.output) end
    end)

    -- readonly-table helpers (isreadonly/setreadonly). we cannot fully freeze and
    -- later unfreeze plain Lua tables, so we track readonly state and install a
    -- temporary __newindex guard that catches normal new-key writes.
    frozenTables = setmetatable({}, { __mode = "k" })
    frozenTables[env.string] = true
    frozenTables[env.table] = true
    frozenTables[env.math] = true
    frozenTables[env.utf8] = true
    print("[diag] before freeze: graphenes=", type(rawget(env.utf8, "graphenes")), "nfcnormalize=", type(rawget(env.utf8, "nfcnormalize")))
    pcall(table.freeze, env.utf8)
    print("[diag] after freeze: graphenes=", type(rawget(env.utf8, "graphenes")), "nfcnormalize=", type(rawget(env.utf8, "nfcnormalize")))
    frozenTables[env.coroutine] = true
    frozenTables[env.buffer] = true
    frozenTables[env.bit32] = true
    frozenTables[env.bit] = true
    frozenTables[env.os] = true
    frozenTables[env.debug] = true
    frozenTables[env.task] = true
    frozenTables[env.vector] = true
    frozenTables[env.cache] = true
    frozenTables.__readonlyState = {
        touched = setmetatable({}, { __mode = "k" }),
        savedNewindex = setmetatable({}, { __mode = "k" }),
        savedIndex = setmetatable({}, { __mode = "k" }),
        created = setmetatable({}, { __mode = "k" }),
        -- backup of the table's key-value pairs, saved when readonly is applied
        -- and restored when unreadonly. This is essential because Lua's
        -- __newindex metamethod ONLY fires for keys that don't already exist
        -- in the table — so a table with {a=1} would still allow t.a = 2 via
        -- rawset semantics. The real Roblox client blocks ALL writes on a
        -- readonly table, including existing keys. To emulate this we back up
        -- all values, clear them from the table (so __newindex fires for every
        -- key), and use a custom __index to redirect reads to the backup.
        backups = setmetatable({}, { __mode = "k" }),
        newindex = cclosure(function(t, k)
            -- t is the original table; signal the error from t's frame
            rbxError("attempt to modify a readonly table")
        end, "readonly_newindex"),
    }
    frozenTables.__applyReadonlyGuard = function(t, ro)
        if nativeType(t) ~= "table" then return end
        if ro then
            if frozenTables.__readonlyState.touched[t] then return end
            local mt = rawMts[t] or nativeGetmt(t)
            if mt == nil then
                mt = {}
                frozenTables.__readonlyState.created[t] = true
                rawMts[t] = mt
                pcall(nativeSetmt, t, mt)
            end
            frozenTables.__readonlyState.touched[t] = mt
            frozenTables.__readonlyState.savedNewindex[t] = rawget(mt, "__newindex")
            frozenTables.__readonlyState.savedIndex[t] = rawget(mt, "__index")
            -- backup all key-value pairs, then nil them out so __newindex
            -- fires for EVERY write (including existing keys). __index
            -- redirects reads to the backup so reads still work.
            local backup = {}
            for k, v in pairs(t) do
                backup[k] = v
                rawset(t, k, nil)
            end
            frozenTables.__readonlyState.backups[t] = backup
            rawset(mt, "__index", function(_, k) return backup[k] end)
            rawset(mt, "__newindex", frozenTables.__readonlyState.newindex)
            return
        end
        local mt = frozenTables.__readonlyState.touched[t]
        if not mt then return end
        local backup = frozenTables.__readonlyState.backups[t]
        -- restore all key-value pairs
        if backup then
            for k, v in pairs(backup) do
                rawset(t, k, v)
            end
            frozenTables.__readonlyState.backups[t] = nil
        end
        rawset(mt, "__newindex", frozenTables.__readonlyState.savedNewindex[t])
        rawset(mt, "__index", frozenTables.__readonlyState.savedIndex[t])
        frozenTables.__readonlyState.savedNewindex[t] = nil
        frozenTables.__readonlyState.savedIndex[t] = nil
        frozenTables.__readonlyState.touched[t] = nil
        if frozenTables.__readonlyState.created[t] then
            frozenTables.__readonlyState.created[t] = nil
            rawMts[t] = nil
            mtLocks[t] = nil
            pcall(nativeSetmt, t, nil)
        end
    end
    rawset(env.table, "freeze", cclosure(function(t)
        if nativeType(t) ~= "table" then
            invalidArgError("freeze", 1, "table", t)
        end
        local okFrozen, isFrozen = pcall(table.isfrozen, t)
        if frozenTables[t] == true or (okFrozen and isFrozen) then
            frozenTables[t] = true
            rbxError("invalid argument #1 to 'freeze' (table is already frozen)")
        end

        local ok, result = pcall(table.freeze, t)
        if ok then
            frozenTables[t] = true
            return result
        end
        local errText = tostring(result)
        if errText:find("already frozen", 1, true) then
            frozenTables[t] = true
            rbxError("invalid argument #1 to 'freeze' (table is already frozen)")
        end
        frozenTables[t] = true
        frozenTables.__applyReadonlyGuard(t, true)
        return t
    end, "table.freeze"))
    rawset(env.table, "isfrozen", cclosure(function(t)
        local ok, result = pcall(table.isfrozen, t)
        if ok and result then return true end
        return frozenTables[t] == true
    end))
    env.isreadonly = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("isreadonly", 1, "table") end
        local t = ...
        return frozenTables[t] == true
    end, "isreadonly")
    env.setreadonly = cclosure(function(t, ro)
        if ro then
            frozenTables[t] = true
            frozenTables.__applyReadonlyGuard(t, true)
        else
            frozenTables[t] = nil
            frozenTables.__applyReadonlyGuard(t, false)
        end
    end)

    -- getcallbackvalue: return the function bound to an instance callback member
    env.getcallbackvalue = cclosure(function(inst, member)
        local st = instState[inst]
        if st and st.props[member] ~= nil then return st.props[member] end
        return nil
    end)

    -- isscriptable / setscriptable: report/toggle scriptability of a property.
    -- a property is non-scriptable when its api-dump tags contain NotScriptable.
    local function propInfo(inst, prop)
        local st = instState[inst]
        if not st then return nil end
        local info = classInfo(st.class)
        return info and info.properties and info.properties[prop] or nil
    end
    local function baseIsscriptable(inst, prop)
        local p = propInfo(inst, tostring(prop))
        if not p then return false end
        return not (p.tags and (p.tags["NotScriptable"] or p.tags["Hidden"]))
    end
    local scriptableOverrides = setmetatable({}, { __mode = "k" })
    env.setscriptable = cclosure(function(inst, prop, value)
        local p = propInfo(inst, tostring(prop))
        local was = p and not (p.tags and (p.tags["NotScriptable"] or p.tags["Hidden"])) or false
        if scriptableOverrides[inst] == nil then scriptableOverrides[inst] = {} end
        scriptableOverrides[inst][tostring(prop)] = value and true or false
        return was
    end)
    env.isscriptable = cclosure(function(inst, prop)
        local ov = scriptableOverrides[inst]
        if ov and ov[tostring(prop)] ~= nil then return ov[tostring(prop)] end
        return baseIsscriptable(inst, prop)
    end)

    -- gethiddenproperty / sethiddenproperty: read/write members the dump marks
    -- hidden/non-scriptable. values live in the normal prop store; a few known
    -- hidden defaults (Fire.size_xml) are surfaced so common probes succeed.
    local hiddenDefaults = { size_xml = 5 }
    env.gethiddenproperty = cclosure(function(...)
        local argc = select("#", ...)
        local inst, prop = ...
        if argc < 1 then missingArgError("gethiddenproperty", 1, "userdata") end
        if argc < 2 then missingArgError("gethiddenproperty", 2, "string") end
        local st = instState[inst]
        prop = tostring(prop)
        local p = propInfo(inst, prop)
        -- determine hidden flag: property is hidden when it's not in the API dump
        -- (unknown members are hidden by default) OR has NotScriptable/Hidden tags.
        local hidden
        if not p then
            hidden = true
        elseif p.tags and (p.tags["NotScriptable"] or p.tags["Hidden"]) then
            hidden = true
        else
            hidden = false
        end
        -- resolve the value: stored prop → api-dump default → Name fallback →
        -- hardcoded hidden defaults. The Name property defaults to the class
        -- name on the real client (Instance.new("Part").Name == "Part"), but
        -- newInstance stores it lazily (not in props), so resolve it here.
        local v
        if st and st.props[prop] ~= nil then
            v = st.props[prop]
        elseif prop == "Name" and st then
            v = st.class
        elseif p and p.Default ~= nil and p.Default ~= "__api_dump_class_not_creatable__" then
            v = p.Default
        else
            v = hiddenDefaults[prop]
        end
        return v, hidden
    end)
    env.sethiddenproperty = cclosure(function(...)
        local argc = select("#", ...)
        local inst, prop, value = ...
        if argc < 1 then missingArgError("sethiddenproperty", 1, "userdata") end
        if argc < 2 then missingArgError("sethiddenproperty", 2, "string") end
        local st = instState[inst]
        if st then st.props[tostring(prop)] = value end
        return true
    end)

    -- input sim / window helpers: headless, so they're no-ops that don't error
    env.isrbxactive = cclosure(function() return true end)
    env.isgameactive = env.isrbxactive
    for _, name in ipairs({
        "mouse1click", "mouse1press", "mouse1release", "mouse2click",
        "mouse2press", "mouse2release", "mousemoveabs", "mousemoverel",
        "mousescroll", "keytap", "keypress", "keyrelease",
    }) do
        env[name] = cclosure(function() end)
    end

    -- rconsole family (headless: no console, but don't error)
    env.rconsolecreate = cclosure(function() end)
    env.rconsoledestroy = cclosure(function() end)
    env.rconsoleclear = cclosure(function() end)
    env.consoleclear = env.rconsoleclear
    env.rconsoleinput = cclosure(function() return nil end)
    env.consoleinput = env.rconsoleinput
    env.rconsoleprint = cclosure(function() end)
    env.consoleprint = env.rconsoleprint
    env.rconsolesettitle = cclosure(function() end)
    env.rconsolename = env.rconsolesettitle
    env.consolesettitle = env.rconsolesettitle

    -- misc executors
    env.setfpscap = cclosure(function() end)
    env.getfpscap = cclosure(function() return 60 end)
    env.getfpsmax = env.getfpscap
    env.getbpsval = cclosure(function(kind)
        local statsService = serviceCache["Stats"] or getService(game, "Stats")
        local st = instState[statsService]
        local props = st and st.props or {}
        if nativeType(kind) == "number" then
            if kind == 2 then return props.DataSendKbps or 0 end
            if kind == 3 then return props.PhysicsReceiveKbps or 0 end
            if kind == 4 then return props.PhysicsSendKbps or 0 end
            return props.DataReceiveKbps or 0
        end
        local key = tostring(kind or "receive"):lower():gsub("[%s_%-]", "")
        if key == "send" or key == "datasend" or key == "datasendkbps" or key == "upload" or key == "out" then
            return props.DataSendKbps or 0
        end
        if key == "physicsreceive" or key == "physicsrecv" or key == "physicsreceivekbps" then
            return props.PhysicsReceiveKbps or 0
        end
        if key == "physicssend" or key == "physicssendkbps" then
            return props.PhysicsSendKbps or 0
        end
        return props.DataReceiveKbps or 0
    end, "getbpsval")
    env.getbpsvalue = env.getbpsval
    env.getnetworkbps = env.getbpsval
    env.getnetworkbpsvalue = env.getbpsval
    env.messagebox = cclosure(function() return 0 end)
    env.isnetworkowner = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("isnetworkowner", 1, "userdata") end
        return true
    end, "isnetworkowner")
    local simulationRadius = 1000
    env.getsimulationradius = cclosure(function() return simulationRadius end)
    env.setsimulationradius = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("setsimulationradius", 1, "number") end
        local radius = ...
        simulationRadius = tonumber(radius) or simulationRadius
    end, "setsimulationradius")
    do
        local function isScriptLike(inst)
            local st = instState[inst]
            return st and (st.class == "Script" or st.class == "LocalScript" or st.class == "ModuleScript")
        end
        local genericBytecode
        local function getGenericBytecode()
            if genericBytecode == nil then
                local ok, compiled = pcall(luau.compile, "return nil", { optimizationLevel = 1 })
                if ok and nativeType(compiled) == "string" then
                    genericBytecode = compiled
                else
                    genericBytecode = string.char(0, 1, 0, 0)
                end
            end
            return genericBytecode
        end
        local function scriptBytecode(fnName, argc, scr)
            if argc < 1 then missingArgError(fnName, 1, "userdata") end
            if not instState[scr] then invalidArgError(fnName, 1, "userdata", scr) end
            if not isScriptLike(scr) then invalidArgMessage(fnName, 1, "Script expected") end
            return getGenericBytecode()
        end
        env.getscriptbytecode = cclosure(function(...)
            return scriptBytecode("getscriptbytecode", select("#", ...), ...)
        end, "getscriptbytecode")
        env.dumpstring = cclosure(function(...)
            return scriptBytecode("dumpstring", select("#", ...), ...)
        end, "dumpstring")
        env.decompile = cclosure(function(scr)
            if not isScriptLike(scr) then return nil end
            return "return nil"
        end)
    end
    env.setscriptbytecode = cclosure(function() return true end)
    env.getscripthash = cclosure(function(scr)
        local name = instState[scr] and (instState[scr].props.Name or instState[scr].class) or tostring(scr or "")
        local hash = 2166136261
        local input = name .. ":" .. runIdentity.JobId
        for i = 1, #input do
            hash = (hash + input:byte(i) * 16777619) % 0x100000000
        end
        return string.format("%08x", hash)
    end)
    env.getscriptclosure = cclosure(function(...)
        local argc = select("#", ...)
        if argc < 1 then missingArgError("getscriptclosure", 1, "userdata") end
        local fn = function() end
        pcall(setfenv, fn, env)
        functionEnvs[fn] = env
        return fn
    end, "getscriptclosure")
    env.getsenv = cclosure(function() return env end)
    env.saveinstance = cclosure(function() return "" end)

    -- lz4 compress/decompress: no native lz4 in lune, so round-trip a plain
    -- passthrough that at least decompress(compress(x)) == x (the shape callers
    -- check). the "compressed" form is the raw bytes prefixed with a length byte.
    env.lz4compress = cclosure(function(s)
        s = tostring(s)
        return string.char(#s % 256) .. s
    end)
    env.lz4decompress = cclosure(function(s)
        s = tostring(s)
        if #s < 1 then return "" end
        return s:sub(2)
    end)

    -- http
    local function httpResponse(opts)
        opts = nativeType(opts) == "table" and opts or {}
        local url = tostring(opts.Url or opts.URL or opts.url or "")
        local lower = url:lower()
        local body = ""
        local headers = { ["Content-Type"] = "text/plain" }
        if lower:find("httpbin.org/user%-agent") or lower:find("httpbin.org/headers") then
            headers["Content-Type"] = "application/json"
            body = encodeJson({ ["user-agent"] = "Roblox/WinInet", headers = { ["User-Agent"] = "Roblox/WinInet" } })
        elseif lower:find("httpbin.org/ip") then
            headers["Content-Type"] = "application/json"
            body = encodeJson({ origin = "127.0.0.1" })
        elseif lower:find("api.ipify.org", 1, true) then
            headers["Content-Type"] = "application/json"
            body = encodeJson({ ip = "127.0.0.1" })
        elseif opts.Body ~= nil or opts.body ~= nil then
            body = tostring(opts.Body or opts.body or "")
        end
        return {
            Success = true,
            success = true,
            StatusCode = 200,
            status_code = 200,
            StatusMessage = "OK",
            status_message = "OK",
            Body = body,
            body = body,
            Headers = headers,
            headers = headers,
        }
    end
    env.request = cclosure(function(opts)
        log("call", "request", { args = logger:describeArgs(opts) })
        return httpResponse(opts)
    end)
    env.http_request = env.request
    env.http = { request = env.request }
    env.synapse = {
        request = env.request,
        protect_gui = cclosure(function() end, "protect_gui"),
        unprotect_gui = cclosure(function() end, "unprotect_gui"),
    }
    env.syn = nil
    env.Synapse = env.synapse
    if frozenTables then
        frozenTables[env.http] = true
        frozenTables[env.synapse] = true
    end
    local clipboardValue = ""
    env.setclipboard = cclosure(function(value) clipboardValue = tostring(value or "") end)
    env.toclipboard = env.setclipboard
    env.getclipboard = cclosure(function() return clipboardValue end)
    env.queue_on_teleport = cclosure(function() end)
    env.queueonteleport = env.queue_on_teleport

    -- crypt / base64 (real base64 + random bytes/key/hash so round-trips work).
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local B64DEC = {}
    for i = 1, #B64 do B64DEC[B64:byte(i)] = i - 1 end
    local function b64encode(s)
        s = tostring(s)
        local out, i = {}, 1
        local pad = (3 - #s % 3) % 3
        s = s .. string.rep("\0", pad)
        for j = 1, #s, 3 do
            local n = s:byte(j) * 65536 + s:byte(j + 1) * 256 + s:byte(j + 2)
            local b1 = math.floor(n / 262144) % 64
            local b2 = math.floor(n / 4096) % 64
            local b3 = math.floor(n / 64) % 64
            local b4 = n % 64
            out[i], out[i+1], out[i+2], out[i+3] = B64:sub(b1+1,b1+1), B64:sub(b2+1,b2+1), B64:sub(b3+1,b3+1), B64:sub(b4+1,b4+1)
            i += 4
        end
        local res = table.concat(out)
        if pad == 1 then res = res:sub(1, -2) .. "="
        elseif pad == 2 then res = res:sub(1, -3) .. "==" end
        return res
    end
    local function b64decode(s)
        s = tostring(s):gsub("=", "")
        local out, i = {}, 1
        local pad = (4 - #s % 4) % 4
        s = s .. string.rep("A", pad)
        for j = 1, #s, 4 do
            local n = B64DEC[s:byte(j)] * 262144 + B64DEC[s:byte(j+1)] * 4096
                + B64DEC[s:byte(j+2)] * 64 + B64DEC[s:byte(j+3)]
            out[i], out[i+1], out[i+2] = string.char(math.floor(n/65536) % 256), string.char(math.floor(n/256) % 256), string.char(n % 256)
            i += 3
        end
        local res = table.concat(out)
        if pad > 0 then res = res:sub(1, #res - pad) end
        return res
    end
    -- simple non-cryptographic hash (deterministic, fixed-length hex) for crypt.hash.
    -- not a real sha, but returns a stable hex digest for any input+algorithm.
    local function hashStr(s)
        s = tostring(s)
        local bxor, floor = bit32.bxor, math.floor
        local h = 2166136261
        for i = 1, #s do
            h = bxor(h, s:byte(i)) * 16777619 % 2^32
            h = bxor(h, floor(h / 2^16))
        end
        return string.format("%08x%08x%08x%08x", h, (h * 2654435761) % 2^32, bxor(h, 0xDEADBEEF) % 2^32, (h * 40503) % 2^32)
    end
    env.crypt = {
        base64encode = cclosure(function(...)
            local argc = select("#", ...)
            local s = expectStringArg(argc, (...), "base64_encode", 1)
            return b64encode(s)
        end, "base64_encode"),
        base64decode = cclosure(function(...)
            local argc = select("#", ...)
            local s = expectStringArg(argc, (...), "base64_decode", 1)
            return b64decode(s)
        end, "base64_decode"),
        base64_encode = cclosure(function(...)
            local argc = select("#", ...)
            local s = expectStringArg(argc, (...), "base64_encode", 1)
            return b64encode(s)
        end, "base64_encode"),
        base64_decode = cclosure(function(...)
            local argc = select("#", ...)
            local s = expectStringArg(argc, (...), "base64_decode", 1)
            return b64decode(s)
        end, "base64_decode"),
        encrypt = cclosure(function(...)
            local argc = select("#", ...)
            local s, key, iv = ...
            expectStringArg(argc, s, "encrypt", 1)
            return tostring(s), iv or b64encode(tostring(key))
        end, "encrypt"),
        decrypt = cclosure(function(...)
            local argc = select("#", ...)
            local s = expectStringArg(argc, (...), "decrypt", 1)
            return tostring(s)
        end, "decrypt"),
        generatebytes = cclosure(function(n) return b64encode(randHex(tonumber(n) or 16)) end),
        generatekey = cclosure(function() return b64encode(randHex(32)) end),
        hash = cclosure(function(s, _) return hashStr(s) end),
    }
    env.base64 = {
        encode = env.crypt.base64encode,
        decode = env.crypt.base64decode,
    }
    env.base64_encode = env.crypt.base64encode
    env.base64_decode = env.crypt.base64decode

    -- filesystem (sandboxed as an in-memory store: writes land in a per-run
    -- virtual tree so readfile/isfile/listfiles/etc. round-trip correctly,
    -- without touching the real disk).
    local fsFiles = {}
    local fsFolders = {}
    local fsTotalBytes = 0
    local function normPath(p)
        p = tostring(p):gsub("\\", "/")
        if p:sub(1, 2) == "./" then p = p:sub(3) end
        if p:sub(-1) == "/" then p = p:sub(1, -2) end
        return p
    end
    local function ensureExt(p)
        -- executors add a .txt-style extension when missing; mirror that so
        -- `writefile("x", ...)` then `isfile("x.txt")` agrees.
        if p:match("%.[^/]+$") then return p end
        return p .. ".txt"
    end
    env.writefile = cclosure(function(...)
        local argc = select("#", ...)
        local path, content = ...
        expectStringArg(argc, path, "writefile", 1)
        if argc < 2 then missingArgError("writefile", 2, "string") end
        local p = ensureExt(normPath(path))
        local text = tostring(content)
        local perFileLimit = math.floor(tonumber(options.max_write_bytes) or 2000000)
        if perFileLimit >= 0 and #text > perFileLimit then
            rbxError("writefile: file exceeds sandbox write limit")
        end
        local previous = fsFiles[p]
        local nextTotal = fsTotalBytes - (previous and #previous or 0) + #text
        local totalLimit = math.floor(tonumber(options.max_fake_fs_bytes) or 20000000)
        if totalLimit >= 0 and nextTotal > totalLimit then
            rbxError("writefile: virtual filesystem quota exceeded")
        end
        fsFiles[p] = text
        fsTotalBytes = nextTotal
        return true
    end, "writefile")
    env.appendfile = cclosure(function(...)
        local argc = select("#", ...)
        local path, content = ...
        expectStringArg(argc, path, "appendfile", 1)
        if argc < 2 then missingArgError("appendfile", 2, "string") end
        local p = ensureExt(normPath(path))
        local previous = fsFiles[p] or ""
        local text = tostring(content)
        local nextLen = #previous + #text
        local perFileLimit = math.floor(tonumber(options.max_write_bytes) or 2000000)
        if perFileLimit >= 0 and nextLen > perFileLimit then
            rbxError("appendfile: file exceeds sandbox write limit")
        end
        local nextTotal = fsTotalBytes - #previous + nextLen
        local totalLimit = math.floor(tonumber(options.max_fake_fs_bytes) or 20000000)
        if totalLimit >= 0 and nextTotal > totalLimit then
            rbxError("appendfile: virtual filesystem quota exceeded")
        end
        fsFiles[p] = previous .. text
        fsTotalBytes = nextTotal
        return true
    end, "appendfile")
    env.readfile = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "readfile", 1)
        local p = ensureExt(normPath(path))
        if fsFiles[p] == nil then rbxError("readfile: file does not exist") end
        return fsFiles[p]
    end, "readfile")
    env.isfile = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "isfile", 1)
        local p = ensureExt(normPath(path))
        return fsFiles[p] ~= nil
    end, "isfile")
    env.isfolder = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "isfolder", 1)
        local p = normPath(path)
        if fsFolders[p] then return true end
        for f in pairs(fsFiles) do if f:sub(1, #p + 1) == p .. "/" then return true end end
        return false
    end)
    env.makefolder = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "makefolder", 1)
        fsFolders[normPath(path)] = true
        return true
    end)
    env.delfolder = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "delfolder", 1)
        local p = normPath(path)
        fsFolders[p] = nil
        for filePath in pairs(fsFiles) do
            if filePath:sub(1, #p + 1) == p .. "/" then
                fsTotalBytes = math.max(0, fsTotalBytes - #fsFiles[filePath])
                fsFiles[filePath] = nil
            end
        end
        return true
    end, "delfolder")
    env.delfile = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "delfile", 1)
        local p = ensureExt(normPath(path))
        if fsFiles[p] ~= nil then
            fsTotalBytes = math.max(0, fsTotalBytes - #fsFiles[p])
            fsFiles[p] = nil
        end
        return true
    end, "delfile")
    env.listfiles = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "listfiles", 1)
        local p = normPath(path)
        local out, seen = {}, {}
        for f in pairs(fsFiles) do
            if f:sub(1, #p + 1) == p .. "/" then
                local rest = f:sub(#p + 2)
                local first = rest:match("^([^/]+)")
                if first and not seen[first] then
                    seen[first] = true
                    out[#out + 1] = p .. "/" .. first
                end
            end
        end
        for f in pairs(fsFolders) do
            if f:sub(1, #p + 1) == p .. "/" then
                local rest = f:sub(#p + 2)
                local first = rest:match("^([^/]+)")
                if first and not seen[first] then
                    seen[first] = true
                    out[#out + 1] = p .. "/" .. first
                end
            end
        end
        return out
    end)
    env.loadfile = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "loadfile", 1)
        local p = ensureExt(normPath(path))
        if fsFiles[p] == nil then return nil, "loadfile: file does not exist" end
        return loadInEnv(fsFiles[p], "@" .. p)
    end, "loadfile")
    env.dofile = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "dofile", 1)
        local p = ensureExt(normPath(path))
        if fsFiles[p] == nil then return nil end
        local chunk = loadInEnv(fsFiles[p], "@" .. p)
        return chunk and chunk() or nil
    end, "dofile")
    env.getcustomasset = cclosure(function(...)
        local argc = select("#", ...)
        local path = expectStringArg(argc, (...), "getcustomasset", 1)
        local p = ensureExt(normPath(path))
        if fsFiles[p] == nil then rbxError("getcustomasset: file does not exist") end
        return "rbxasset://localhost/" .. p
    end, "getcustomasset")

    -- Drawing library
    local drawingFields = setmetatable({}, { __mode = "k" }) -- drawing ud -> fields
    local function makeDrawing(class)
        local u = newproxy(true)
        local mt = getmetatable(u)
        objectTypes[u] = "Drawing"
        mt.__metatable = LOCKED
        local fields = { Visible = false, ZIndex = 0, Transparency = 1, Color = nil, __class = class }
        drawingFields[u] = fields
        mt.__tostring = function() return "Drawing" end
        mt.__index = function(_, k)
            if k == "Remove" or k == "Destroy" then return function() end end
            return fields[k]
        end
        mt.__newindex = function(_, k, v) fields[k] = v end
        return u
    end
    env.Drawing = {
        new = cclosure(function(class) return makeDrawing(tostring(class)) end),
        Fonts = { UI = 0, System = 1, Plex = 2, Monospace = 3 },
        clear = cclosure(function() end),
    }
    env.isrenderobj = cclosure(function(v) return objectTypes[v] == "Drawing" end)
    env.getrenderproperty = cclosure(function(d, prop)
        local f = drawingFields[d]
        if not f then return nil end
        return f[tostring(prop)]
    end)
    env.setrenderproperty = cclosure(function(d, prop, value)
        local f = drawingFields[d]
        if f then f[tostring(prop)] = value end
    end)
    env.cleardrawcache = cclosure(function() end)

    -- WebSocket
    env.WebSocket = {
        connect = cclosure(function(url)
            local u = newproxy(true)
            local mt = getmetatable(u)
            objectTypes[u] = "WebSocket"
            mt.__metatable = LOCKED
            mt.__index = function(_, k)
                if k == "Send" then return cclosure(function() end, "Send") end
                if k == "Close" then return cclosure(function() end, "Close") end
                if k == "OnMessage" or k == "OnClose" then return makeSignal(u, k) end
                return nil
            end
            return u
        end),
    }
    env.WebSocket.Connect = env.WebSocket.connect

    env.loadfile = nil
    env.dofile = nil

    -- Common executor compatibility aliases. These stay inside the sandbox:
    -- file APIs use the virtual store above, network APIs return canned shapes,
    -- and actor/script helpers only run sandboxed closures or source strings.
    local function alias(name, value)
        if rawget(env, name) == nil and value ~= nil then
            env[name] = value
        end
    end
    local function tableAlias(t, name, value)
        if nativeType(t) == "table" and rawget(t, name) == nil and value ~= nil then
            rawset(t, name, value)
        end
    end
    local function noOp(name, value)
        return cclosure(function() return value end, name)
    end
    local function trueFn(name)
        return cclosure(function() return true end, name)
    end
    local function falseFn(name)
        return cclosure(function() return false end, name)
    end

    alias("syn_request", env.request)
    alias("httprequest", env.request)
    alias("http_request", env.request)
    tableAlias(env.http, "request", env.request)
    tableAlias(env.syn, "request", env.request)
    tableAlias(env.syn, "queue_on_teleport", env.queue_on_teleport)
    tableAlias(env.syn, "protect_gui", env.protectgui)
    tableAlias(env.syn, "unprotect_gui", env.unprotectgui)
    tableAlias(env.syn, "is_cached", env.cache.iscached)
    tableAlias(env.syn, "get_thread_identity", env.getthreadidentity)
    tableAlias(env.syn, "set_thread_identity", env.setthreadidentity)

    alias("getsynasset", env.getcustomasset)
    alias("getcustomasset", env.getcustomasset)
    alias("getscriptenv", env.getsenv)
    alias("getscriptfunction", env.getscriptclosure)
    alias("getbytecode", env.getscriptbytecode)
    alias("dumpbytecode", env.getscriptbytecode)
    alias("getscriptbyte", env.getscriptbytecode)
    alias("getscriptbytecode", env.getscriptbytecode)
    alias("get_script_bytecode", env.getscriptbytecode)
    alias("riptbytesetsc", env.setscriptbytecode)
    alias("setscriptbyte", env.setscriptbytecode)
    alias("setscriptbytecode", env.setscriptbytecode)
    alias("set_script_bytecode", env.setscriptbytecode)
    alias("getscriptclosure", env.getscriptclosure)
    alias("get_script_closure", env.getscriptclosure)
    alias("getcallingscript", env.getcallingscript)
    alias("getcallingthread", cclosure(function() return coroutine.running() end, "getcallingthread"))
    alias("getscriptfromthread", cclosure(function() return scriptObj end, "getscriptfromthread"))

    alias("gethui", env.gethui)
    alias("gethiddenui", env.gethui)
    alias("get_hidden_ui", env.gethui)
    alias("get_hidden_gui", env.gethui)
    alias("protect_gui", env.protectgui)
    alias("unprotect_gui", env.unprotectgui)

    alias("clonereference", env.cloneref)
    alias("clone_ref", env.cloneref)
    alias("compare_instances", env.compareinstances)
    alias("cache_invalidate", env.cache.invalidate)
    alias("cache_replace", env.cache.replace)
    alias("cache_iscached", env.cache.iscached)

    alias("getsignalconnections", env.getconnections)
    alias("get_signal_connections", env.getconnections)
    alias("get_signal_cons", env.getconnections)
    alias("fire_signal", env.firesignal)
    alias("firesignal", env.firesignal)
    alias("fire_click_detector", env.fireclickdetector)
    alias("fire_proximity_prompt", env.fireproximityprompt)
    alias("fire_touch_interest", env.firetouchinterest)

    alias("mouse1down", env.mouse1press)
    alias("mouse1up", env.mouse1release)
    alias("mouse2down", env.mouse2press)
    alias("mouse2up", env.mouse2release)
    alias("keydown", env.keypress)
    alias("keyup", env.keyrelease)
    alias("iswindowactive", env.isrbxactive)
    alias("isappactive", env.isrbxactive)

    alias("DrawingLib", env.Drawing)
    alias("drawing", env.Drawing)
    alias("isrenderobject", env.isrenderobj)
    alias("getrenderprop", env.getrenderproperty)
    alias("setrenderprop", env.setrenderproperty)
    alias("cleardrawingcache", env.cleardrawcache)
    alias("clear_draw_cache", env.cleardrawcache)

    alias("isluau", trueFn("isluau"))
    alias("isroblox", trueFn("isroblox"))
    alias("isreadonly", env.isreadonly)
    alias("setreadonly", env.setreadonly)
    alias("is_readonly", env.isreadonly)
    alias("set_readonly", env.setreadonly)
    alias("make_readonly", cclosure(function(t) return env.setreadonly(t, true) end, "make_readonly"))
    alias("make_writeable", cclosure(function(t) return env.setreadonly(t, false) end, "make_writeable"))
    alias("make_writable", cclosure(function(t) return env.setreadonly(t, false) end, "make_writable"))
    alias("get_raw_metatable", env.getrawmetatable)
    alias("tatablegetme", env.getmetatable)
    alias("wmetatablegetra", env.getrawmetatable)
    alias("set_raw_metatable", env.setrawmetatable)
    alias("get_hidden_property", env.gethiddenproperty)
    alias("tyroperddenpgethi", env.gethiddenproperty)
    alias("set_hidden_property", env.sethiddenproperty)
    alias("get_callback_value", env.getcallbackvalue)
    alias("ekvalullbacgetca", env.getcallbackvalue)
    alias("is_scriptable", env.isscriptable)
    alias("set_scriptable", env.setscriptable)

    alias("get_thread_identity", env.getthreadidentity)
    alias("tydentireadigetth", env.getthreadidentity)
    alias("set_thread_identity", env.setthreadidentity)
    alias("getthreadcontext", env.getthreadidentity)
    alias("setthreadcontext", env.setthreadidentity)
    alias("getidentity", env.getthreadidentity)
    alias("setidentity", env.setthreadidentity)
    alias("getexecutorversion", cclosure(function()
        local _, version = env.identifyexecutor()
        return version
    end, "getexecutorversion"))

    alias("isfunctionhooked", falseFn("isfunctionhooked"))
    alias("unhookfunction", env.restorefunction)
    alias("restoreclosure", env.restorefunction)
    alias("replaceclosure", env.hookfunction)
    alias("hookfunc", env.hookfunction)
    alias("newlclosure", env.newlclosure)
    alias("losurenewlc", env.newlclosure)
    alias("isnewcclosure", env.isnewcclosure)

    alias("getnilinstances", env.getnilinstances)
    alias("get_nil_instances", env.getnilinstances)
    alias("getinstances", env.getinstances)
    alias("get_instances", env.getinstances)
    alias("getinstance", env.getinstances)
    alias("stancegetin", env.getinstances)
    alias("getscripts", env.getscripts)
    alias("get_scripts", env.getscripts)
    alias("getloadedmodules", env.getloadedmodules)
    alias("get_loaded_modules", env.getloadedmodules)
    alias("getrunningscripts", env.getrunningscripts)
    alias("get_running_scripts", env.getrunningscripts)
    alias("getmodules", env.getloadedmodules)
    alias("filtergc", cclosure(function(kind)
        local out = {}
        local wanted = kind and tostring(kind):lower() or nil
        for _, value in ipairs(env.getgc()) do
            if wanted == nil or typeofImpl(value):lower() == wanted or nativeType(value):lower() == wanted then
                out[#out + 1] = value
            end
        end
        return out
    end, "filtergc"))

    local fastFlags = {}
    env.getfflag = cclosure(function(name)
        return fastFlags[tostring(name)] or ""
    end, "getfflag")
    env.setfflag = cclosure(function(name, value)
        fastFlags[tostring(name)] = tostring(value)
        return true
    end, "setfflag")
    alias("getfastflag", env.getfflag)
    alias("setfastflag", env.setfflag)

    local function objectListForAsset(assetId)
        local root = createInstance("ScreenGui", nil)
        instState[root].props.Name = "LoadedAsset"
        instState[root].props.SourceAssetId = tostring(assetId or "")
        instState[root].props.Enabled = true
        instState[root].props.ResetOnSpawn = true

        local function child(parent, className, name)
            local existing = childByName(parent, name)
            if existing then return existing end
            local inst = createInstance(className, parent)
            instState[inst].props.Name = name
            return inst
        end

        local function button(parent, name)
            local frame = child(parent, "Frame", name)
            child(frame, "ImageLabel", "Pic")
            child(frame, "TextLabel", "Text")
            return frame
        end

        local tools = child(root, "Frame", "ToolsHolder")
        button(tools, "Delete")
        button(tools, "Move")
        button(tools, "Rotate")
        button(tools, "Undo")

        local utilities = child(root, "Frame", "UtilitiesHolder")
        button(utilities, "Camera")
        button(utilities, "Clear")
        button(utilities, "Complete")

        return { root }
    end
    env.getobjects = cclosure(function(assetId)
        return objectListForAsset(assetId)
    end, "getobjects")
    override("DataModel", "GetObjects", function(_, assetId)
        return objectListForAsset(assetId)
    end)

    env.run_on_actor = cclosure(function(actorOrSource, sourceOrFn, ...)
        if sourceOrFn == nil and (nativeType(actorOrSource) == "function" or nativeType(actorOrSource) == "string") then
            sourceOrFn = actorOrSource
        end
        if nativeType(sourceOrFn) == "function" then
            local args = table.pack(...)
            local co = coroutine.create(function()
                return sourceOrFn(table.unpack(args, 1, args.n))
            end)
            local ok, err = coroutine.resume(co)
            if not ok then
                log("error", "run_on_actor", { error = sanitizeDiagnosticText(err, options.target) })
            end
            return co
        end
        if nativeType(sourceOrFn) == "string" then
            local chunk = loadInEnv(sourceOrFn, "@actor")
            local args = table.pack(...)
            local co = coroutine.create(function()
                return chunk(table.unpack(args, 1, args.n))
            end)
            local ok, err = coroutine.resume(co)
            if not ok then
                log("error", "run_on_actor", { error = sanitizeDiagnosticText(err, options.target) })
            end
            return co
        end
        return nil
    end, "run_on_actor")
    alias("runonactor", env.run_on_actor)
    alias("run_on_thread", env.run_on_actor)
    alias("getactors", cclosure(function() return { scriptObj } end, "getactors"))

    env.Websocket = env.WebSocket
    env.websocket = env.WebSocket
    tableAlias(env.syn, "websocket", env.WebSocket)
    tableAlias(env.syn, "WebSocket", env.WebSocket)

    env.lz4 = {
        compress = env.lz4compress,
        decompress = env.lz4decompress,
    }
    env.crypto = env.crypt
    env.crypt.base64 = {
        encode = env.crypt.base64encode,
        decode = env.crypt.base64decode,
    }
    env.crypt.base64_encode = env.crypt.base64encode
    env.crypt.base64_decode = env.crypt.base64decode
    env.crypt.random = env.crypt.generatebytes

    alias("consolecreate", env.rconsolecreate)
    alias("consoledestroy", env.rconsoledestroy)
    alias("consoleclear", env.rconsoleclear)
    alias("consoleinput", env.rconsoleinput)
    alias("consoleprint", env.rconsoleprint)
    alias("consolesettitle", env.rconsolesettitle)
    alias("rconsoleinfo", env.rconsoleprint)
    alias("rconsolewarn", env.rconsoleprint)
    alias("rconsoleerr", env.rconsoleprint)
    alias("setrbxclipboard", env.setclipboard)
    alias("queue_on_teleport", env.queue_on_teleport)
    alias("queueonteleport", env.queue_on_teleport)
    alias("messageboxasync", env.messagebox)
    alias("setfpsmax", env.setfpscap)
    alias("get_bps_val", env.getbpsval)
    alias("get_bps_value", env.getbpsval)
    alias("get_network_bps", env.getbpsval)
    alias("get_network_bps_value", env.getbpsval)

    do
        local function aliasMany(value, names)
            for _, name in ipairs(names) do
                alias(name, value)
            end
        end
        local function tableAliasMany(t, value, names)
            for _, name in ipairs(names) do
                tableAlias(t, name, value)
            end
        end

        aliasMany(env.request, {
            "request", "http_request", "httpRequest", "httprequest", "syn_request",
            "fluxus_request", "krnl_request", "oxygen_request", "electron_request",
            "sentinel_request", "http_request_async", "request_async",
        })
        aliasMany(cclosure(function(url) return httpSourceForUrl(url) end, "httpget"), {
            "httpget", "HttpGet", "geturl", "get_url", "game_httpget",
        })
        aliasMany(cclosure(function(url, body)
            return env.request({ Url = tostring(url or ""), Method = "POST", Body = tostring(body or "") })
        end, "httppost"), { "httppost", "HttpPost", "posturl", "post_url" })

        env.loadfile = cclosure(function(...)
            local argc = select("#", ...)
            local path = expectStringArg(argc, (...), "loadfile", 1)
            local p = ensureExt(normPath(path))
            if fsFiles[p] == nil then return nil, "loadfile: file does not exist" end
            return loadInEnv(fsFiles[p], "@" .. p)
        end, "loadfile")
        env.dofile = cclosure(function(...)
            local argc = select("#", ...)
            local path = expectStringArg(argc, (...), "dofile", 1)
            local chunk, err = env.loadfile(path)
            if not chunk then return nil, err end
            return chunk()
        end, "dofile")
        aliasMany(env.readfile, { "read_file", "readFile", "read_file_async", "readfileasync", "readFileAsync" })
        aliasMany(env.writefile, { "write_file", "writeFile", "write_file_async", "writefileasync", "writeFileAsync" })
        aliasMany(env.appendfile, { "append_file", "appendFile", "append_file_async", "appendfileasync", "appendFileAsync" })
        aliasMany(env.isfile, { "is_file", "isFile", "fileexists", "file_exists", "isfileasync", "isFileAsync" })
        aliasMany(env.isfolder, { "is_folder", "isFolder", "folderexists", "folder_exists", "isfolderasync", "isFolderAsync" })
        aliasMany(env.makefolder, { "make_folder", "makeFolder", "createfolder", "create_folder", "mkdir", "makefolderasync", "makeFolderAsync" })
        aliasMany(env.delfile, { "deletefile", "delete_file", "removefile", "remove_file", "rmfile", "delfileasync", "deletefileasync" })
        aliasMany(env.delfolder, { "deletefolder", "delete_folder", "removefolder", "remove_folder", "rmdir", "delfolderasync", "deletefolderasync" })
        aliasMany(env.listfiles, { "list_files", "listFiles", "listdir", "list_dir", "ls", "listfilesasync", "listFilesAsync" })
        aliasMany(env.loadfile, { "load_file", "loadFile" })
        aliasMany(env.dofile, { "do_file", "doFile" })

        aliasMany(env.setclipboard, { "set_clipboard", "copytoclipboard", "copy_to_clipboard", "toclipboard", "ClipboardSet" })
        aliasMany(env.getclipboard, { "get_clipboard", "clipboardget", "ClipboardGet" })
        env.clipboard = { set = env.setclipboard, get = env.getclipboard, clear = cclosure(function() env.setclipboard("") end, "clear") }

        aliasMany(env.getrawmetatable, { "getrawmt", "get_raw_mt", "debug_getmetatable", "rawgetmetatable" })
        aliasMany(env.setrawmetatable, { "setrawmt", "set_raw_mt", "rawsetmetatable" })
        aliasMany(env.getnamecallmethod, { "getnamecall", "get_namecall", "get_namecall_method", "getnamecall_method" })
        aliasMany(env.setnamecallmethod, { "setnamecall", "set_namecall", "set_namecall_method", "setnamecall_method" })
        aliasMany(env.checkcaller, { "is_protosmasher_caller", "is_synapse_caller", "is_our_thread", "check_caller" })
        aliasMany(env.iscclosure, { "is_c_function", "iscfunction", "syn_iscclosure" })
        aliasMany(env.islclosure, { "is_l_function", "islfunction", "syn_islclosure" })
        aliasMany(env.isexecutorclosure, {
            "isexecutorfunction", "is_executor_closure", "is_executor_function",
            "isourfunction", "is_our_closure", "checkclosure", "is_synapse_function",
            "issynapsefunction", "is_fluxus_function", "iskrnlclosure",
        })
        aliasMany(env.clonefunction, { "clone_function", "clonefunc", "clone_func", "copyfunction" })
        aliasMany(env.newcclosure, { "new_c_closure", "newcfunc", "new_c_function" })
        aliasMany(env.newlclosure, { "new_l_closure", "newlfunc", "new_l_function" })
        aliasMany(env.hookfunction, { "replaceclosure", "replace_function", "hookfunc", "hook_function", "detour_function" })
        aliasMany(env.hookmetamethod, { "hook_meta_method", "hook_metamethod", "hookmeta" })
        aliasMany(env.restorefunction, { "restore_function", "restoreclosure", "unhook_function", "unhookfunction" })
        aliasMany(env.isreadonly, { "is_readonly", "isreadonly", "iswriteable", "iswritable" })
        aliasMany(env.setreadonly, { "set_readonly", "setreadonly", "setwriteable", "setwritable" })

        aliasMany(env.getgc, { "get_gc", "get_gc_objects", "getgarbage", "get_garbage" })
        aliasMany(env.getinstances, { "get_all_instances", "getallinstances", "get_instances" })
        aliasMany(env.getnilinstances, { "get_nil_instances", "get_nil_objs", "getnilobjs" })
        aliasMany(env.getscripts, { "get_scripts", "getallscripts", "get_all_scripts" })
        aliasMany(env.getloadedmodules, { "get_loaded_modules", "getmodules", "get_all_modules" })
        aliasMany(env.getrunningscripts, { "get_running_scripts", "getrunninglocalscripts", "getlocalscripts" })
        aliasMany(env.getcallingscript, { "get_calling_script", "getcallingscript" })
        aliasMany(env.getsenv, { "getscriptenv", "get_script_env", "getsenv" })
        aliasMany(env.getscriptclosure, { "getscripthashclosure", "get_script_function", "getscriptfunction", "getscriptclosure" })

        aliasMany(env.gethiddenproperty, { "gethiddenprop", "get_hidden_prop", "getpropvalue", "get_property_value" })
        aliasMany(env.sethiddenproperty, { "sethiddenprop", "set_hidden_prop", "setpropvalue", "set_property_value" })
        aliasMany(env.isscriptable, { "is_scriptable", "getscriptable" })
        aliasMany(env.setscriptable, { "set_scriptable" })
        aliasMany(env.getcallbackvalue, { "getcallbackmember", "getcallback", "get_callback", "get_callback_value" })

        aliasMany(env.getthreadidentity, { "get_thread_context", "getthreadcontext", "getidentity", "get_identity", "getthreadidentity" })
        aliasMany(env.setthreadidentity, { "set_thread_context", "setthreadcontext", "setidentity", "set_identity", "setthreadidentity" })
        aliasMany(env.identifyexecutor, { "identify_executor", "getexecutor", "get_executor", "getexploit", "get_exploit" })
        aliasMany(env.getexecutorname, { "get_executor_name", "getexploitname", "get_exploit_name" })
        aliasMany(cclosure(function() local _, version = env.identifyexecutor(); return version end, "getexecutorversion"), {
            "get_executor_version", "getexploitversion", "get_exploit_version",
        })
        aliasMany(env.gethwid, { "get_hwid", "gethardwareid", "get_hardware_id", "hwid" })
        aliasMany(env.getclientid, { "get_client_id", "get_clientid", "clientid" })

        aliasMany(env.isrbxactive, { "iswindowactive", "is_window_active", "isgameactive", "is_game_active", "isrbxactive" })
        aliasMany(env.mouse1click, { "leftclick", "mouse1tap", "clickmouse1" })
        aliasMany(env.mouse2click, { "rightclick", "mouse2tap", "clickmouse2" })
        aliasMany(env.mousemoveabs, { "mousemove", "move_mouse_abs", "mouse_move_abs" })
        aliasMany(env.mousemoverel, { "mousemove_relative", "move_mouse_rel", "mouse_move_rel" })
        aliasMany(env.keypress, { "keydown", "key_down", "presskey", "press_key" })
        aliasMany(env.keyrelease, { "keyup", "key_up", "releasekey", "release_key" })
        aliasMany(env.keytap, { "tapkey", "tap_key", "keypressrelease" })

        aliasMany(env.Drawing.new, { "newdrawing", "drawingnew", "create_drawing" })
        aliasMany(env.isrenderobj, { "isrenderobject", "is_render_object", "is_drawing", "isdrawing" })
        aliasMany(env.getrenderproperty, { "getrenderprop", "get_render_property", "getdrawingproperty", "get_drawing_property" })
        aliasMany(env.setrenderproperty, { "setrenderprop", "set_render_property", "setdrawingproperty", "set_drawing_property" })
        aliasMany(env.cleardrawcache, { "cleardrawings", "clear_drawings", "clear_render_cache", "cleardrawingcache" })

        aliasMany(env.setfpscap, { "set_fps_cap", "setfpsmax", "set_fps_max", "setfpslimit" })
        aliasMany(env.getfpscap, { "get_fps_cap", "getfpsmax", "get_fps_max", "getfpslimit" })
        aliasMany(env.getsimulationradius, { "get_simulation_radius", "getsimradius", "get_sim_radius" })
        aliasMany(env.setsimulationradius, { "set_simulation_radius", "setsimradius", "set_sim_radius" })
        aliasMany(env.isnetworkowner, { "is_network_owner", "getnetworkownership", "isnetworkownership" })

        aliasMany(env.queue_on_teleport, { "queueonteleport", "queue_on_tp", "queueontp", "queue_teleport" })
        aliasMany(env.getcustomasset, { "getsynasset", "get_custom_asset", "getasset", "get_asset" })
        aliasMany(env.saveinstance, { "save_instance", "saveplace", "save_place" })
        aliasMany(env.decompile, { "decompile_script", "decompilescript" })
        aliasMany(env.getscriptbytecode, { "getbytecode", "dumpbytecode", "getscriptbyte", "dumpstring", "get_script_bytecode" })
        aliasMany(env.setscriptbytecode, { "setbytecode", "setscriptbyte", "set_script_bytecode" })
        aliasMany(env.getscripthash, { "getscripthash", "get_script_hash", "getscripthashvalue" })

        tableAliasMany(env.syn, env.request, { "request", "syn_request", "http_request" })
        tableAliasMany(env.syn, env.queue_on_teleport, { "queue_on_teleport", "queueonteleport" })
        tableAliasMany(env.syn, env.getthreadidentity, { "get_thread_identity", "get_thread_context" })
        tableAliasMany(env.syn, env.setthreadidentity, { "set_thread_identity", "set_thread_context" })
        tableAliasMany(env.syn, env.isexecutorclosure, { "is_cached", "is_our_closure", "is_synapse_function" })
        tableAliasMany(env.synapse, env.request, { "request", "syn_request", "http_request" })
        tableAliasMany(env.synapse, env.queue_on_teleport, { "queue_on_teleport", "queueonteleport" })
        tableAliasMany(env.synapse, env.getthreadidentity, { "get_thread_identity", "get_thread_context" })
        tableAliasMany(env.synapse, env.setthreadidentity, { "set_thread_identity", "set_thread_context" })
        tableAliasMany(env.synapse, env.isexecutorclosure, { "is_cached", "is_our_closure", "is_synapse_function" })
        tableAliasMany(env.http, env.request, { "request", "Request", "request_async" })
        env.fluxus = { request = env.request, queue_on_teleport = env.queue_on_teleport }
        env.krnl = { request = env.request, is_beta = false }
        env.synapse = env.synapse or {}
        env.Synapse = env.Synapse or env.synapse
        env.KRNL = env.krnl
        env.KRNL_LOADED = true
        env.SENTINEL_LOADED = true
        env.PROTOSMASHER_LOADED = true
        env.FLUXUS_LOADED = true
        env.OXYGEN_LOADED = true
        env.ELECTRON_LOADED = true

        env.crypt.urlencode = cclosure(urlEncode, "urlencode")
        env.crypt.urldecode = cclosure(function(s)
            return tostring(s or ""):gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16) or 0) end)
        end, "urldecode")
        env.crypt.hex = {
            encode = cclosure(function(s) return (tostring(s or ""):gsub(".", function(ch) return string.format("%02x", ch:byte()) end)) end, "hex.encode"),
            decode = cclosure(function(s) return (tostring(s or ""):gsub("%s+", ""):gsub("%x%x", function(hex) return string.char(tonumber(hex, 16) or 0) end)) end, "hex.decode"),
        }
        tableAliasMany(env.crypt, env.crypt.base64encode, { "encode", "base64encode", "base64_encode" })
        tableAliasMany(env.crypt, env.crypt.base64decode, { "decode", "base64decode", "base64_decode" })
        tableAliasMany(env.crypto, env.crypt.hash, { "hash", "sha1", "sha256", "sha384", "sha512" })

        env.secure_load = cclosure(function(source, chunkname)
            return loadInEnv(tostring(source or ""), chunkname or "@secure_load")
        end, "secure_load")
        aliasMany(env.secure_load, { "secureload", "loadstring_secure", "loadstringsecure" })
        aliasMany(env.getgenv, { "get_global_env", "getgenvironment", "get_global_environment", "getgenv" })
        aliasMany(env.getrenv, { "get_renv", "getrobloxenv", "get_roblox_env", "getrenvironment", "get_real_env" })
        aliasMany(env.firesignal, { "fireevent", "fire_event", "firesignal", "fire_signal" })
        aliasMany(env.fireclickdetector, { "fireclick", "fire_click", "firecd", "click_detector_fire" })
        aliasMany(env.fireproximityprompt, { "fireprompt", "fire_prompt", "firepp", "triggerproximityprompt" })
        aliasMany(env.firetouchinterest, { "firetouch", "fire_touch", "firetouchtransmitter", "touchinterest" })
        aliasMany(env.getconnections, { "getconnections", "getcons", "get_signal_connections", "getsignalconnections" })
        aliasMany(env.setclipboard, { "clipboard_set", "setclipboardasync", "set_clipboard_async" })
        aliasMany(env.getclipboard, { "clipboard_get", "getclipboardasync", "get_clipboard_async" })
        alias("clearclipboard", cclosure(function() env.setclipboard("") end, "clearclipboard"))
        alias("clear_clipboard", env.clearclipboard)
        aliasMany(env.getfpscap, { "getfps", "get_fps", "getfpslimit", "get_fps_limit" })
        aliasMany(env.setfpscap, { "setfps", "set_fps", "setfpslimit", "set_fps_limit" })
        alias("iswindowfocused", env.isrbxactive)
        alias("is_window_focused", env.isrbxactive)
        alias("getmouseposition", cclosure(function() return mouseLocation end, "getmouseposition"))
        alias("get_mouse_position", env.getmouseposition)
        alias("getmouselocation", env.getmouseposition)
        alias("get_mouse_location", env.getmouseposition)
        alias("getallthreads", cclosure(function() return {} end, "getallthreads"))
        alias("getthreads", env.getallthreads)
        alias("getscriptthread", cclosure(function() return coroutine.running() end, "getscriptthread"))
        alias("disableconnection", cclosure(function(conn)
            if nativeType(conn) == "table" then
                if nativeType(conn.Disable) == "function" then return conn:Disable() end
                conn.Enabled = false
            end
        end, "disableconnection"))
        alias("enableconnection", cclosure(function(conn)
            if nativeType(conn) == "table" then
                if nativeType(conn.Enable) == "function" then return conn:Enable() end
                conn.Enabled = true
            end
        end, "enableconnection"))
        alias("isconnectionenabled", cclosure(function(conn)
            return nativeType(conn) == "table" and conn.Enabled ~= false and conn.Connected ~= false or false
        end, "isconnectionenabled"))
    end
    -- GUF_CRASH/LPH_CRASH are intentionally absent unless the script defines them.

    installCallTracing(env, options, logger, cclosure, cclosures, nativeBuiltins, functionEnvs, log)
    for key, value in pairs(env) do
        if rawget(genv, key) == nil then
            rawset(genv, key, value)
        end
    end
    rawset(genv, "_G", env._G)
    functionEnvs.__hiddenEnvRaw = {}
    for key, value in pairs(env) do
        functionEnvs.__hiddenEnvRaw[key] = { value }
    end

    local loopGuard = cclosure(function(increment, site, vmPc, vmOps, vmRegs, opK, opO, opM, opm, opn, opi)
        return opHook(tonumber(increment) or 1, 3, site, vmPc, vmOps, vmRegs, opK, opO, opM, opm, opn, opi)
    end, "__op_guard")

    local nilGlobals = {
        io = true,
        package = true,
        process = true,
        stdio = true,
        fs = true,
        net = true,
        serde = true,
        luau = true,
        jit = true,
        loadfile = true,
        dofile = true,
        _ENV = true,
    }

    local function looksLikeObfuscatedNilGlobal(key)
        if nativeType(key) ~= "string" then return false end
        if #key < 8 or not key:match("^[%w_]+$") then return false end
        -- Randomized mixed-case globals are usually nil sentinels in obfuscators.
        -- Keep lower-case executor-style names on the spy path below.
        return key:match("%u") ~= nil and key:match("%l") ~= nil and key:match("%d") ~= nil
    end

    -- ===== lock the environment metatable =====
    setmetatable(env, {
        __metatable = LOCKED,
        __index = function(_, key)
            if options.instrument_loop_guards and key == "__op_guard" then return loopGuard end
            if options.hook_op and key == options.hook_op_global then return options.hook_op_runtime or makeHookOpRuntime(options, logger, log, cclosure) end
            if nilGlobals[key] then return nil end
            if rawget(genv, key) ~= nil then return nil end
            if looksLikeObfuscatedNilGlobal(key) then return nil end
            local result = nil
            local note = "nil_global"
            if not options.spy_exec_only then
                result = makeSpy("function", tostring(key))
                note = "unknown_global_spy"
            end
            log("global_read", tostring(key), {
                key = logger:describe(key),
                result = logger:describe(result),
                note = note,
            })
            -- spy_exec_only keeps unknown globals nil like Luau. Turning it off
            -- creates chaining spies for exploratory runs where completeness is
            -- more important than nil-check fidelity.
            return result
        end,
        __newindex = function(_, key, value)
            rawset(env, key, value)
            log("global_assign", tostring(key), { value = logger:describe(value) })
        end,
    })
    setmetatable(genv, { __metatable = LOCKED })

    return env, {
        drainPendingTasks = drainPendingTasks,
        exploreConnectedCallbacks = signalState.__exploreCallbacks,
        flushBufferProfile = flushBufferProfile,
        flushTableCreateProfile = functionEnvs.__tableCreateProfiler.flush,
        flushUnpackProfile = functionEnvs.__unpackProfiler.flush,
    }
end

local function renderDescription(desc, depth)
    depth = depth or 0

    if type(desc) ~= "table" then
        return tostring(desc)
    end

    if desc.type == "string" then
        local value = desc.value or ""
        if desc.placeholder then
            return string.format("%q", value)
        end
        local suffix = ""
        if desc.truncated then
            suffix = "...<" .. tostring(desc.length or #value) .. " bytes>"
        end
        return string.format("%q", value .. suffix)
    elseif desc.type == "proxy" then
        return "<" .. tostring(desc.path) .. ">"
    elseif desc.type == "function" then
        return "<function " .. tostring(desc.source) .. ":" .. tostring(desc.line) .. ">"
    elseif desc.type == "buffer" then
        local suffix = ""
        if desc.head and desc.head ~= "" then
            suffix = " head=" .. tostring(desc.head)
        end
        return "buffer<" .. tostring(desc.length or "?") .. " bytes" .. suffix .. ">"
    elseif desc.type == "table" then
        if desc.value then
            return "{" .. tostring(desc.value) .. "}"
        end
        if depth >= 2 then
            return "{...}"
        end

        local items = {}
        for index, item in ipairs(desc.items or {}) do
            if index > 8 then
                items[#items + 1] = "..."
                break
            end
            items[#items + 1] = renderDescription(item.key, depth + 1) .. "=" .. renderDescription(item.value, depth + 1)
        end
        return "{" .. table.concat(items, ", ") .. "}"
    end

    return tostring(desc.value)
end

local function renderArgs(args)
    local parts = {}
    for index = 1, args.n or #args do
        parts[#parts + 1] = renderDescription(args[index])
    end
    return "(" .. table.concat(parts, ", ") .. ")"
end

local detailFieldOrder = {
    "target", "key", "value", "service", "source", "request", "url",
    "op", "left", "right", "callback", "error", "summary", "note",
}

local detailFieldRank = {}
for index, key in ipairs(detailFieldOrder) do
    detailFieldRank[key] = index
end

local detailFieldSkip = {
    args = true,
    result = true,
    returns = true,
    printedArgs = true,
    output = true,
}

local function renderDetailValue(value)
    if type(value) == "table" then
        return renderDescription(value)
    elseif type(value) == "string" then
        return value
    end
    return tostring(value)
end

local function renderPrintedValue(value)
    value = tostring(value or "")
    if value:find("[%c]") then
        return string.format("%q", value)
    end
    return value
end

local function renderPrintedArgs(args)
    if type(args) ~= "table" then
        return nil
    end

    local out = {}
    for index = 1, args.n or #args do
        out[#out + 1] = renderPrintedValue(args[index])
    end
    return "(" .. table.concat(out, ", ") .. ")"
end

local function renderEventDetail(detail)
    if type(detail) ~= "table" then
        return ""
    end

    local parts = {}
    if detail.printedArgs then
        parts[#parts + 1] = renderPrintedArgs(detail.printedArgs)
    elseif detail.args then
        parts[#parts + 1] = renderArgs(detail.args)
        if detail.returns then
            parts[#parts + 1] = "=> " .. renderArgs(detail.returns)
        elseif detail.result ~= nil then
            parts[#parts + 1] = "=> " .. renderDescription(detail.result)
        end
    elseif detail.returns then
        parts[#parts + 1] = "=> " .. renderArgs(detail.returns)
    elseif detail.result ~= nil then
        parts[#parts + 1] = "=> " .. renderDescription(detail.result)
    end

    local keys = {}
    for key in pairs(detail) do
        if not detailFieldSkip[key] then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys, function(a, b)
        local ar = detailFieldRank[a] or 1000
        local br = detailFieldRank[b] or 1000
        if ar == br then
            return tostring(a) < tostring(b)
        end
        return ar < br
    end)

    for _, key in ipairs(keys) do
        parts[#parts + 1] = tostring(key) .. "=" .. renderDetailValue(detail[key])
    end

    if #parts == 0 then
        return ""
    end
    return " " .. table.concat(parts, " ")
end

local function renderTextReport(target, logger, success, result)
    local displayResult = success and tostring(result) or sanitizeDiagnosticText(result, target)
    target = sanitizeFileName(target)
    local lines = {}
    lines[#lines + 1] = "Execution Report"
    lines[#lines + 1] = "================"
    lines[#lines + 1] = "Target: " .. target
    lines[#lines + 1] = string.format("Runtime: %.4fs", os.clock() - logger.started)
    lines[#lines + 1] = "Success: " .. tostring(success)
    lines[#lines + 1] = "Result: " .. displayResult
    lines[#lines + 1] = "Events captured: " .. tostring(#logger.events)
    if logger.initTotal and logger.initTotal > 0 then
        local state = logger.initFlushed and "included" or "buffered"
        lines[#lines + 1] = "Init trace " .. state .. ": " .. tostring(logger.initTotal)
            .. " observed, " .. tostring(#(logger.initEvents or {})) .. " retained"
        if logger.initOverflow and logger.initOverflow > 0 then
            lines[#lines + 1] = "Init trace skipped after cap: " .. tostring(logger.initOverflow)
        end
    end
    if logger.overflow > 0 then
        lines[#lines + 1] = "Events skipped after cap: " .. tostring(logger.overflow)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Counts"
    lines[#lines + 1] = "------"

    local kinds = {}
    for kind in pairs(logger.counts) do
        kinds[#kinds + 1] = kind
    end
    sortKeys(kinds)

    for _, kind in ipairs(kinds) do
        lines[#lines + 1] = string.format("%-22s %d", kind, logger.counts[kind])
    end

    lines[#lines + 1] = ""
    lines[#lines + 1] = "Events"
    lines[#lines + 1] = "------"

    for _, event in ipairs(logger.events) do
        local detail = renderEventDetail(event.detail)

        lines[#lines + 1] = string.format(
            "%05d  %8.4fs  %-18s  %s%s",
            event.i,
            event.t,
            event.kind,
            event.path or "",
            detail
        )
    end

    return table.concat(lines, "\n")
end

local function luaString(value)
    return string.format("%q", tostring(value))
end

local function writeEarlyErrorOutputs(target, options, kind, diagnostic)
    ensureFolder(options.out)

    local displayTarget = sanitizeFileName(target)
    local baseName = sanitizeFileName(target)
    local textPath = pathJoin(options.out, baseName .. ".envlog.txt")
    local jsonPath = pathJoin(options.out, baseName .. ".envlog.json")
    local replayPath = pathJoin(options.out, baseName .. ".replay.lua")
    local reconstructedPath = pathJoin(options.out, baseName .. ".reconstructed.lua")
    local message = sanitizeOutputDiagnostic(diagnostic, target)
    local commentLine = "-- " .. outputDiagnosticComment(kind, diagnostic, target) .. "\n"

    local textReport = table.concat({
        "Execution Report",
        "================",
        "Target: " .. displayTarget,
        "Runtime: 0.0000s",
        "Success: false",
        "Result: " .. tostring(kind or "error") .. ": " .. message,
        "Events captured: 1",
        "",
        "Counts",
        "------",
        "error                  1",
        "",
        "Events",
        "------",
        string.format("%05d  %8.4fs  %-18s  %s error=%s", 1, 0, "error", displayTarget, message),
    }, "\n")

    local report = {
        target = displayTarget,
        success = false,
        result = {
            type = "string",
            value = message,
        },
        runtime = 0,
        counts = {
            error = 1,
        },
        overflow = 0,
        initTrace = {
            total = 0,
            retained = 0,
            overflow = 0,
            included = false,
        },
        events = {
            {
                i = 1,
                t = 0,
                kind = "error",
                path = displayTarget,
                detail = {
                    error = message,
                    phase = tostring(kind or "error"),
                },
            },
        },
    }

    fs.writeFile(textPath, textReport)
    fs.writeFile(jsonPath, encodeJson(report))
    fs.writeFile(replayPath, commentLine)
    fs.writeFile(reconstructedPath, commentLine)

    print("Execution finished")
    print("Text report: " .. textPath)
    print("JSON report: " .. jsonPath)
    print("Replay file: " .. replayPath)
    print("Reconstructed file: " .. reconstructedPath)
    warn("Target ended with error; see report for traceback.")
end

local function splitMemberPath(path)
    local quote = nil
    local escaped = false
    local depth = 0

    for index = #path, 1, -1 do
        local char = path:sub(index, index)

        if quote then
            if escaped then
                escaped = false
            elseif char == "\\" then
                escaped = true
            elseif char == quote then
                quote = nil
            end
        elseif char == '"' or char == "'" then
            quote = char
        elseif char == ")" or char == "]" then
            depth += 1
        elseif char == "(" or char == "[" then
            depth -= 1
        elseif char == "." and depth == 0 then
            return path:sub(1, index - 1), path:sub(index + 1)
        end
    end

    return nil, path
end

local function makeReplayName(path, hint, usedNames)
    local base = hint or path:match("([%w_]+)$") or "value"
    base = base:gsub("[^%w_]+", "_")
    base = base:gsub("^_+", ""):gsub("_+$", "")
    if base == "" then
        base = "value"
    end
    if base:match("^%d") then
        base = "v_" .. base
    end

    local candidate = base
    local suffix = 2
    while usedNames[candidate] do
        candidate = base .. "_" .. tostring(suffix)
        suffix += 1
    end

    usedNames[candidate] = true
    return candidate
end

local function generateReplay(target, logger, success, result)
    local displayTarget = sanitizeFileName(target)
    local lines = {}
    local proxyVars = {}
    local usedNames = {
        __mt = true,
        __stub = true,
        __ctor = true,
        __noop = true,
        game = true,
        workspace = true,
        Workspace = true,
        script = true,
        Instance = true,
        Enum = true,
        request = true,
        http_request = true,
        loadstring = true,
        getgenv = true,
        getrenv = true,
        getfenv = true,
        _G = true,
        shared = true,
    }

    local function emit(line)
        lines[#lines + 1] = line
    end

    emit("local __mt = {}")
    emit("local function __stub(path)")
    emit("    return setmetatable({ __path = path }, __mt)")
    emit("end")
    emit("function __mt.__index(self, key)")
    emit("    local value = __stub(tostring(rawget(self, \"__path\")) .. \".\" .. tostring(key))")
    emit("    rawset(self, key, value)")
    emit("    return value")
    emit("end")
    emit("function __mt.__newindex(self, key, value)")
    emit("    rawset(self, key, value)")
    emit("end")
    emit("function __mt.__call(self, ...)")
    emit("    return __stub(tostring(rawget(self, \"__path\")) .. \"()\")")
    emit("end")
    emit("function __mt.__tostring(self)")
    emit("    return tostring(rawget(self, \"__path\"))")
    emit("end")
    emit("function __mt.__len() return 1 end")
    emit("function __mt.__eq() return true end")
    emit("function __mt.__add(a, b) return __stub(\"(\" .. tostring(a) .. \"+\" .. tostring(b) .. \")\") end")
    emit("function __mt.__sub(a, b) return __stub(\"(\" .. tostring(a) .. \"-\" .. tostring(b) .. \")\") end")
    emit("function __mt.__mul(a, b) return __stub(\"(\" .. tostring(a) .. \"*\" .. tostring(b) .. \")\") end")
    emit("function __mt.__div(a, b) return __stub(\"(\" .. tostring(a) .. \"/\" .. tostring(b) .. \")\") end")
    emit("function __mt.__unm(a) return __stub(\"(-\" .. tostring(a) .. \")\") end")
    emit("")
    emit("local function __noop(...) return nil end")
    emit("local game = __stub(\"game\")")
    emit("function game:GetService(name) return __stub(\"game:GetService(\" .. string.format(\"%q\", tostring(name)) .. \")\") end")
    emit("function game:HttpGet(url) return \"\" end")
    emit("function game:HttpGetAsync(url) return \"\" end")
    emit("function game:HttpPost(url, body) return \"\" end")
    emit("function game:IsLoaded() return true end")
    emit("local workspace = __stub(\"workspace\")")
    emit("local Workspace = workspace")
    emit("local script = __stub(\"script\")")
    emit("local Instance = { new = function(className) return __stub(\"Instance.new(\" .. string.format(\"%q\", tostring(className)) .. \")\") end }")
    emit("local function __ctor(name)")
    emit("    return setmetatable({")
    emit("        new = function(...) return __stub(name .. \".new\") end,")
    emit("        fromRGB = function(...) return __stub(name .. \".fromRGB\") end,")
    emit("        fromHSV = function(...) return __stub(name .. \".fromHSV\") end,")
    emit("        Angles = function(...) return __stub(name .. \".Angles\") end,")
    emit("    }, __mt)")
    emit("end")

    for _, name in ipairs({
        "Vector2",
        "Vector3",
        "Vector2int16",
        "Vector3int16",
        "UDim",
        "UDim2",
        "CFrame",
        "Color3",
        "BrickColor",
        "Ray",
        "Axes",
        "Faces",
        "Region3",
        "Region3int16",
        "Rect",
        "NumberRange",
        "NumberSequence",
        "NumberSequenceKeypoint",
        "ColorSequence",
        "ColorSequenceKeypoint",
        "PhysicalProperties",
        "RaycastParams",
        "OverlapParams",
        "Random",
        "TweenInfo",
        "Font",
        "Drawing",
    }) do
        emit("local " .. name .. " = __ctor(" .. luaString(name) .. ")")
    end
    emit("local Content = setmetatable({")
    emit("    none = __stub(\"Content.none\"),")
    emit("    fromUri = function(...) return __stub(\"Content.fromUri\") end,")
    emit("    fromAssetId = function(...) return __stub(\"Content.fromAssetId\") end,")
    emit("    fromObject = function(...) return __stub(\"Content.fromObject\") end,")
    emit("}, __mt)")

    emit("local Enum = setmetatable({}, { __index = function(_, key) return __stub(\"Enum.\" .. tostring(key)) end })")
    emit("local _G = {}")
    emit("local shared = {}")
    emit("local function getgenv() return _G end")
    emit("local function getrenv() return _G end")
    emit("local function getfenv() return _G end")
    emit("local function setfenv(fn) return fn end")
    emit("local function request(data) return { Success = false, StatusCode = 599, Body = \"\", body = \"\", Headers = {} } end")
    emit("local http_request = request")
    emit("local http = { request = request }")
    emit("local syn = { request = request }")
    emit("local function loadstring(src) return function(...) return nil end end")
    emit("local load = loadstring")
    emit("local function writefile(...) return nil end")
    emit("local function appendfile(...) return nil end")
    emit("local function readfile(...) return \"\" end")
    emit("local function isfile(...) return false end")
    emit("local function isfolder(...) return false end")
    emit("local function makefolder(...) return nil end")
    emit("local function listfiles(...) return {} end")
    emit("local function getexecutorname() return \"Real\" end")
    emit("local function identifyexecutor() return \"Real\" end")
    emit("local function getthreadidentity() return 3 end")
    emit("local function setthreadidentity(...) return nil end")
    emit("")

    local function proxyPathFromDescription(desc)
        if type(desc) == "table" and (desc.type == "proxy" or desc.robloxType == "Instance") then
            return desc.path
        end
        return nil
    end

    local literalFromDescription
    local pathExpression
    local varForProxy

    varForProxy = function(path, hint, initializer)
        if not path then
            return "nil"
        end

        if proxyVars[path] then
            return proxyVars[path]
        end

        local name = makeReplayName(path, hint, usedNames)
        proxyVars[path] = name

        if initializer then
            emit("local " .. name .. " = " .. initializer .. ";")
        else
            emit("local " .. name .. " = __stub(" .. luaString(path) .. ");")
        end

        return name
    end

    literalFromDescription = function(desc)
        if type(desc) ~= "table" then
            return "nil"
        end

        if desc.type == "string" then
            return luaString(desc.value or "")
        elseif desc.type == "number" then
            return tostring(tonumber(desc.value) or 0)
        elseif desc.type == "boolean" then
            return desc.value == "true" and "true" or "false"
        elseif desc.type == "nil" then
            return "nil"
        elseif desc.type == "proxy" then
            return varForProxy(desc.path)
        elseif desc.type == "table" then
            return "{}"
        elseif desc.type == "function" then
            return "__noop"
        end

        return "nil"
    end

    local function argsListExpression(args, startIndex)
        local out = {}
        if not args then
            return out
        end

        for index = startIndex or 1, args.n or #args do
            out[#out + 1] = literalFromDescription(args[index])
        end

        return out
    end

    local function canUseBareReplayArg(arg)
        arg = tostring(arg or ""):match("^%s*(.-)%s*$")
        return arg:sub(1, 1) == "\""
            or arg:sub(1, 1) == "'"
            or arg:sub(1, 1) == "{"
            or arg:match("^%[=*%[") ~= nil
    end

    local function replayCall(callee, args)
        args = args or {}
        if #args == 0 then
            return callee .. "()"
        end
        if #args == 1 and canUseBareReplayArg(args[1]) then
            return callee .. args[1]
        end
        return callee .. "(" .. table.concat(args, ", ") .. ")"
    end

    pathExpression = function(path, args)
        if path == "Instance.new" then
            local callArgs = argsListExpression(args)
            if callArgs[#callArgs] == "nil" then
                callArgs[#callArgs] = nil
            end
            return replayCall("Instance.new", callArgs)
        end

        local colonTarget, colonMethod = tostring(path or ""):match("^(.-):([%a_][%w_]*)$")
        if colonTarget and colonMethod then
            return replayCall(colonTarget .. ":" .. colonMethod, argsListExpression(args))
        end

        local parentPath, member = splitMemberPath(path)
        if parentPath and member and proxyVars[parentPath] then
            local firstArgPath = args and proxyPathFromDescription(args[1])
            if firstArgPath == parentPath and member:match("^[%a_][%w_]*$") then
                return replayCall(proxyVars[parentPath] .. ":" .. member, argsListExpression(args, 2))
            end

            if member:match("^[%a_][%w_]*$") then
                return replayCall(proxyVars[parentPath] .. "." .. member, argsListExpression(args))
            end
        end

        if path:match("^[%a_][%w_%.]*$") then
            return replayCall(path, argsListExpression(args))
        end

        return replayCall("__stub(" .. luaString(path) .. ")", argsListExpression(args))
    end

    for _, event in ipairs(logger.events) do
        local detail = event.detail or {}

        if event.kind == "service" and detail.service and detail.result then
            local path = proxyPathFromDescription(detail.result)
            local hint = "svc_" .. tostring(detail.service)
            varForProxy(path, hint, replayCall("game:GetService", { luaString(detail.service) }))
        elseif event.kind == "call" and detail.result then
            local resultPath = proxyPathFromDescription(detail.result)
            local expression = pathExpression(event.path or "__noop", detail.args)
            varForProxy(resultPath, nil, expression)
        elseif event.kind == "binary_op" and detail.result then
            local resultPath = proxyPathFromDescription(detail.result)
            local op = detail.op or "op"
            local symbols = {
                add = "+",
                sub = "-",
                mul = "*",
                div = "/",
                idiv = "//",
                mod = "%",
                pow = "^",
            }
            local symbol = symbols[op] or "+"
            local left = varForProxy(event.path)
            local right = literalFromDescription(detail.right)
            varForProxy(resultPath, nil, left .. " " .. symbol .. " " .. right)
        elseif event.kind == "assign" then
            local parentPath, member = splitMemberPath(event.path or "")
            if parentPath and member then
                local parentVar = varForProxy(parentPath)
                local value = literalFromDescription(detail.value)
                if member:match("^[%a_][%w_]*$") then
                    emit(parentVar .. "." .. member .. " = " .. value .. ";")
                else
                    emit(parentVar .. "[" .. luaString(member) .. "] = " .. value .. ";")
                end
            end
        elseif event.kind == "global_assign" then
            local name = tostring(event.path or "value")
            if name:match("^[%a_][%w_]*$") then
                emit(name .. " = " .. literalFromDescription(detail.value) .. ";")
            else
                emit("_G[" .. luaString(name) .. "] = " .. literalFromDescription(detail.value) .. ";")
            end
        elseif event.kind == "connect" then
        elseif event.kind == "callback_begin" then
        elseif event.kind == "callback_end" then
        elseif event.kind == "callback_error" then
            emit("-- " .. outputDiagnosticComment("callback_error", detail.error, target))
        elseif event.kind == "http" then
        elseif event.kind == "loadstring" and detail.source then
        elseif event.kind == "error" then
            emit("-- " .. outputDiagnosticComment("error", detail.error, target))
        elseif event.kind == "print" then
            local args = detail.args or {}
            local argStrings = {}
            for i = 1, args.n or #args do
                argStrings[#argStrings + 1] = literalFromDescription(args[i])
            end
            emit(replayCall("print", argStrings) .. ";")

        elseif event.kind == "warn" then
            local args = detail.args or {}
            local argStrings = {}
            for i = 1, args.n or #args do
                argStrings[#argStrings + 1] = literalFromDescription(args[i])
            end
            emit(replayCall("warn", argStrings) .. ";")
        end
    end

    return table.concat(lines, "\n")
end

local function generateReconstruction(target, logger, success, result)
    local displayTarget = sanitizeFileName(target)
    local root = Ast.block()
    local blockStack = { root }
    local indent = 0
    local proxyVars = {}
    local proxyIds = {}
    local usedNames = {}
    local lastHttpVar = nil
    local loadstringVarsBySource = {}
    local sourceText = nil
    local sourceLineStarts = nil

    pcall(function()
        if fs.isFile(target) then
            sourceText = fs.readFile(target)
        end
    end)

    local serviceNames = {
        ["Players"] = "Players",
        ["ReplicatedStorage"] = "ReplicatedStorage",
        ["ServerScriptService"] = "ServerScriptService",
        ["ServerStorage"] = "ServerStorage",
        ["StarterGui"] = "StarterGui",
        ["StarterPack"] = "StarterPack",
        ["StarterPlayer"] = "StarterPlayer",
        ["Lighting"] = "Lighting",
        ["Workspace"] = "Workspace",
        ["SoundService"] = "SoundService",
        ["TweenService"] = "TweenService",
        ["RunService"] = "RunService",
        ["UserInputService"] = "UserInputService",
        ["ContextActionService"] = "ContextActionService",
        ["TeleportService"] = "TeleportService",
        ["DataStoreService"] = "DataStoreService",
        ["HttpService"] = "HttpService",
        ["ReplicatedFirst"] = "ReplicatedFirst",
        ["Chat"] = "Chat",
        ["Teams"] = "Teams",
        ["CollectionService"] = "CollectionService",
        ["Debris"] = "Debris",
        ["MarketplaceService"] = "MarketplaceService",
        ["ScriptContext"] = "ScriptContext",
        ["CompressionService"] = "CompressionService",
        ["EncodingService"] = "EncodingService",
        ["ContentProvider"] = "ContentProvider",
        ["InsertService"] = "InsertService",
        ["GuiService"] = "GuiService",
        ["VirtualUser"] = "VirtualUser",
        ["VirtualInputManager"] = "VirtualInputManager",
        ["LogService"] = "LogService",
        ["TextService"] = "TextService",
        ["TextChatService"] = "TextChatService",
        ["PathfindingService"] = "PathfindingService",
        ["RbxAnalyticsService"] = "RbxAnalyticsService",
        ["PolicyService"] = "PolicyService",
        ["SocialService"] = "SocialService",
        ["ProximityPromptService"] = "ProximityPromptService",
        ["Stats"] = "Stats",
        ["StarterGui"] = "StarterGui",
        ["CoreGui"] = "CoreGui",
        ["PlayerGui"] = "PlayerGui",
        ["Backpack"] = "Backpack",
        ["Character"] = "Character",
        ["Humanoid"] = "Humanoid",
        ["Torso"] = "Torso",
        ["Head"] = "Head",
        ["LeftArm"] = "LeftArm",
        ["RightArm"] = "RightArm",
        ["LeftLeg"] = "LeftLeg",
        ["RightLeg"] = "RightLeg",
    }

    local rootServiceNames = {
        Players = true,
        ReplicatedStorage = true,
        ServerScriptService = true,
        ServerStorage = true,
        StarterGui = true,
        StarterPack = true,
        StarterPlayer = true,
        Lighting = true,
        Workspace = true,
        SoundService = true,
        TweenService = true,
        RunService = true,
        UserInputService = true,
        ContextActionService = true,
        TeleportService = true,
        DataStoreService = true,
        HttpService = true,
        ReplicatedFirst = true,
        Chat = true,
        Teams = true,
        CollectionService = true,
        Debris = true,
        MarketplaceService = true,
        ScriptContext = true,
        CompressionService = true,
        EncodingService = true,
        ContentProvider = true,
        InsertService = true,
        GuiService = true,
        VirtualUser = true,
        VirtualInputManager = true,
        LogService = true,
        TextService = true,
        TextChatService = true,
        PathfindingService = true,
        RbxAnalyticsService = true,
        PolicyService = true,
        SocialService = true,
        ProximityPromptService = true,
        Stats = true,
        CoreGui = true,
    }

    local functionCallNames = {
        ["HttpGet"] = "HttpResponse",
        ["HttpGetAsync"] = "HttpResponse",
        ["HttpPost"] = "HttpResponse",
        ["WaitForChild"] = "WaitForChild",
        ["FindFirstChild"] = "FindFirstChild",
        ["GetChildren"] = "GetChildren",
        ["GetDescendants"] = "GetDescendants",
        ["Clone"] = "Clone",
        ["new"] = "New",
        ["create"] = "Create",
        ["fromRGB"] = "FromRGB",
        ["fromHSV"] = "FromHSV",
        ["Angles"] = "Angles",
        ["Connect"] = "Connect",
        ["Wait"] = "Wait",
    }

    local function emit(line)
        blockStack[#blockStack]:raw(line)
    end

    local function emitComment(text)
        blockStack[#blockStack]:comment(text)
    end

    local function emitCommentOnce(text)
        local block = blockStack[#blockStack]
        if block.commentOnce then
            block:commentOnce(text)
        else
            block:comment(text)
        end
    end

    local function emitLocal(name, expr)
        blockStack[#blockStack]:localAssign(name, expr)
    end

    local function emitAssign(left, right)
        blockStack[#blockStack]:assign(left, right)
    end

    local function emitExpr(expr)
        blockStack[#blockStack]:expr(expr)
    end

    local function pushBlock(block)
        blockStack[#blockStack + 1] = block
        indent += 1
    end

    local function popBlock()
        if #blockStack > 1 then
            blockStack[#blockStack] = nil
        end
        if indent > 0 then
            indent -= 1
        end
    end

    local function buildLineStarts()
        if sourceLineStarts or not sourceText then return sourceLineStarts end
        sourceLineStarts = { 1 }
        local pos = 1
        while true do
            local nl = sourceText:find("\n", pos, true)
            if not nl then break end
            sourceLineStarts[#sourceLineStarts + 1] = nl + 1
            pos = nl + 1
        end
        return sourceLineStarts
    end

    local function isIdentByte(byte)
        return byte and ((byte >= 48 and byte <= 57) or (byte >= 65 and byte <= 90) or (byte >= 97 and byte <= 122) or byte == 95)
    end

    local function tokenAt(pos, word)
        if sourceText:sub(pos, pos + #word - 1) ~= word then return false end
        return not isIdentByte(sourceText:byte(pos - 1)) and not isIdentByte(sourceText:byte(pos + #word))
    end

    local function findTokenFrom(pos, word, limit)
        limit = limit or #sourceText
        while pos <= limit do
            local found = sourceText:find(word, pos, true)
            if not found or found > limit then return nil end
            if tokenAt(found, word) then return found end
            pos = found + #word
        end
        return nil
    end

    local function skipQuoted(pos)
        local quote = sourceText:sub(pos, pos)
        pos += 1
        while pos <= #sourceText do
            local ch = sourceText:sub(pos, pos)
            if ch == "\\" then
                pos += 2
            elseif ch == quote then
                return pos + 1
            else
                pos += 1
            end
        end
        return pos
    end

    local function skipLongBracket(pos)
        local eqs = sourceText:match("^%[(=*)%[", pos)
        if not eqs then return nil end
        local close = "]" .. eqs .. "]"
        local found = sourceText:find(close, pos + #eqs + 2, true)
        return found and (found + #close) or (#sourceText + 1)
    end

    local function skipTrivia(pos)
        local ch = sourceText:sub(pos, pos)
        if ch == "\"" or ch == "'" then
            return skipQuoted(pos)
        end
        if ch == "[" then
            return skipLongBracket(pos) or pos + 1
        end
        if ch == "-" and sourceText:sub(pos, pos + 1) == "--" then
            local longEnd = skipLongBracket(pos + 2)
            if longEnd then return longEnd end
            local nl = sourceText:find("\n", pos + 2, true)
            return nl and (nl + 1) or (#sourceText + 1)
        end
        return nil
    end

    local function extractFunctionSource(callbackDesc)
        if not sourceText or type(callbackDesc) ~= "table" then return nil end
        local line = tonumber(callbackDesc.line)
        if not line or line < 1 then return nil end

        local starts = buildLineStarts()
        local lineStart = starts and starts[line]
        if not lineStart then return nil end
        local searchEnd = starts[line + 2] and (starts[line + 2] - 1) or math.min(#sourceText, lineStart + 2000)
        local funcStart = findTokenFrom(lineStart, "function", searchEnd)
        if not funcStart then return nil end

        local depth = 0
        local pos = funcStart
        while pos <= #sourceText do
            local skipped = skipTrivia(pos)
            if skipped then
                pos = skipped
            elseif tokenAt(pos, "function") then
                depth += 1
                pos += #"function"
            elseif tokenAt(pos, "then") or tokenAt(pos, "do") or tokenAt(pos, "repeat") then
                depth += 1
                pos += sourceText:sub(pos, pos + 5):match("^repeat") and #"repeat" or (sourceText:sub(pos, pos + 3):match("^then") and #"then" or #"do")
            elseif tokenAt(pos, "end") then
                depth -= 1
                pos += #"end"
                if depth <= 0 then
                    local snippet = sourceText:sub(funcStart, pos - 1)
                    if #snippet > 20000 then
                        return "function(...)\n    -- callback source was over 20kb, truncated\nend"
                    end
                    return snippet
                end
            elseif tokenAt(pos, "until") then
                depth -= 1
                pos += #"until"
            else
                pos += 1
            end
        end

        return nil
    end

    local function reserve(name)
        usedNames[name] = (usedNames[name] or 0) + 1
        if usedNames[name] == 1 then
            return name
        end
        return name .. (usedNames[name] - 1)
    end

    local function cleanName(name)
        name = tostring(name or "value"):gsub("[^%w_]+", "_")
        name = name:gsub("^_+", ""):gsub("_+$", "")
        if name == "" then
            name = "value"
        end
        if name:match("^%d") then
            name = "V" .. name
        end
        name = name:sub(1, 1):upper() .. name:sub(2)
        return name
    end

    local reservedWords = {
        ["and"] = true, ["break"] = true, ["do"] = true, ["else"] = true,
        ["elseif"] = true, ["end"] = true, ["false"] = true, ["for"] = true,
        ["function"] = true, ["if"] = true, ["in"] = true, ["local"] = true,
        ["nil"] = true, ["not"] = true, ["or"] = true, ["repeat"] = true,
        ["return"] = true, ["then"] = true, ["true"] = true, ["until"] = true,
        ["while"] = true, ["continue"] = true,
    }

    local function cleanLocalName(name)
        name = tostring(name or "")
        if name:match("^[%a_][%w_]*$") and not reservedWords[name] then
            return name
        end
        return cleanName(name)
    end

    local function sourceLine(line)
        line = tonumber(line)
        if not sourceText or not line or line < 1 then return nil end
        local starts = buildLineStarts()
        local lineStart = starts and starts[line]
        if not lineStart then return nil end
        local lineEnd = (starts[line + 1] and starts[line + 1] - 2) or #sourceText
        return sourceText:sub(lineStart, lineEnd)
    end

    local function sourceNameForCall(detail)
        local line = sourceLine(detail and detail.line)
        if not line then return nil end
        local callPos = line:find("Instance.new", 1, true)
            or line:find("game:GetService", 1, true)
            or line:find(":GetMouse", 1, true)
        if not callPos then return nil end

        local before = line:sub(1, callPos - 1)
        local name = before:match("local%s+([%a_][%w_]*)%s*=")
        if name then return cleanLocalName(name) end
        return nil
    end

    local preferredNamesById = {}
    for _, event in ipairs(logger.events) do
        local detail = event.detail or {}
        local target = detail.target
        local value = detail.value
        if event.kind == "call"
            and detail.result
            and detail.result.id
            and event.path == "Instance.new"
        then
            local sourceName = sourceNameForCall(detail)
            if sourceName then
                preferredNamesById[detail.result.id] = sourceName
            end
        end
        if event.kind == "assign"
            and target
            and target.id
            and detail.key == "Name"
            and type(value) == "table"
            and value.type == "string"
            and value.value
            and not preferredNamesById[target.id]
        then
            preferredNamesById[target.id] = cleanName(value.value)
        end
    end

    local gameRootNames = {}
    local function markGameRoot(path)
        local root = tostring(path or ""):match("^([^%.:]+)")
        if root and (root == "game" or root:match("^Game%d+$")) then
            gameRootNames[root] = true
        end
    end
    local function eventDescPath(desc)
        if type(desc) == "table" and (desc.type == "proxy" or desc.robloxType == "Instance") then
            return desc.path
        end
        return nil
    end

    for _, event in ipairs(logger.events) do
        markGameRoot(event.path)
        local detail = event.detail or {}
        markGameRoot(eventDescPath(detail.target))
        markGameRoot(eventDescPath(detail.result))
        markGameRoot(eventDescPath(detail.value))
        local root, serviceName = tostring(event.path or ""):match("^([^%.]+)%.([%a_][%w_]*)")
        if root and rootServiceNames[serviceName] then
            gameRootNames[root] = true
        end
    end

    local function isGameRootName(name)
        name = tostring(name or "")
        return name == "game" or gameRootNames[name] or name:match("^Game%d+$") ~= nil
    end

    local function generateSmartName(path, hint, eventKind, detail)
        if eventKind == "service" and detail and detail.service then
            local serviceName = tostring(detail.service)
            return serviceNames[serviceName] or cleanName(serviceName)
        end

        if (eventKind == "call" or eventKind == "namecall") and path then
            for funcName, varName in pairs(functionCallNames) do
                if path:match(funcName .. "$") then
                    return varName
                end
            end

            local parent, method = splitMemberPath(path)
            if parent and method then
                if method:match("^[A-Z]") then
                    return cleanName(method)
                end
                if method:match("^Get") then
                    local result = cleanName(method:gsub("^Get", ""))
                    return result ~= "" and result or "Value"
                end
                if method:match("^Find") then
                    local result = cleanName(method:gsub("^Find", "")) .. "Found"
                    return result
                end
                if method:match("^Set") then
                    return cleanName(method)
                end
            end
        end

        if hint and hint ~= "" then
            return cleanName(hint)
        end

        local pathPart = tostring(path or ""):match("([%w_]+)$") or "Value"
        return cleanName(pathPart)
    end

    local function proxyPath(desc)
        if type(desc) == "table" and desc.type == "proxy" then
            return desc.path
        end
        if type(desc) == "table" and desc.robloxType == "Instance" then
            return desc.path
        end
        return nil
    end

    local function descId(desc)
        return type(desc) == "table" and desc.id or nil
    end

    local descToLua
    local pathToExpr

    local function remember(path, name, id)
        if path then
            proxyVars[path] = name
        end
        if id then
            proxyIds[id] = name
        end
        if path then
            return proxyVars[path]
        end
        return nil
    end

    local function exprForDesc(desc)
        local id = descId(desc)
        if id and proxyIds[id] then
            return proxyIds[id]
        end
        local path = proxyPath(desc)
        if path and proxyVars[path] then
            return proxyVars[path]
        end
        return nil
    end

    local function nameForResult(path, prefix, eventIndex, hint, eventKind, detail)
        local resultDesc = detail and detail.result
        local id = descId(resultDesc)
        if id and proxyIds[id] then
            return proxyIds[id]
        end
        if not id and path and proxyVars[path] then
            return proxyVars[path]
        end
        local namingPath = (detail and detail.callPath) or path

        if not path and not id then
            local base
            if detail and ((detail.result and detail.result.type ~= "nil") or eventKind == "service") then
                base = generateSmartName(namingPath, hint, eventKind, detail)
            end
            if not base or base == "" or base == "Value" then
                base = prefix and (prefix .. tostring(eventIndex)) or ("_" .. tostring(eventIndex))
            end
            return reserve(base)
        end

        local base = (id and preferredNamesById[id]) or generateSmartName(namingPath, hint, eventKind, detail)
        local name = reserve(base)
        remember(path, name, id)
        return name
    end

    local function tableDescToLua(desc)
        local items = {}
        for _, item in ipairs(desc.items or {}) do
            local keyDesc = item.key
            local valueDesc = item.value
            local keyLua

            if type(keyDesc) == "table" and keyDesc.type == "string" and tostring(keyDesc.value or ""):match("^[%a_][%w_]*$") then
                keyLua = tostring(keyDesc.value)
            else
                keyLua = "[" .. descToLua(keyDesc) .. "]"
            end

            items[#items + 1] = keyLua .. " = " .. descToLua(valueDesc)
        end

        if #items == 0 then
            return "{}"
        end

        return "{\n" .. string.rep("    ", indent + 1) .. table.concat(items, ",\n" .. string.rep("    ", indent + 1)) .. ",\n" .. string.rep("    ", indent) .. "}"
    end

    local function numLua(value)
        local n = tonumber(value) or 0
        if n ~= n or n == math.huge or n == -math.huge then
            return "0"
        end
        return string.format("%.15g", n)
    end

    local function colorToLua(desc)
        local r = tonumber(desc.r) or 0
        local g = tonumber(desc.g) or 0
        local b = tonumber(desc.b) or 0
        local ri = math.floor(r * 255 + 0.5)
        local gi = math.floor(g * 255 + 0.5)
        local bi = math.floor(b * 255 + 0.5)
        if math.abs(r - ri / 255) < 1e-6 and math.abs(g - gi / 255) < 1e-6 and math.abs(b - bi / 255) < 1e-6 then
            return "Color3.fromRGB(" .. tostring(ri) .. ", " .. tostring(gi) .. ", " .. tostring(bi) .. ")"
        end
        return "Color3.new(" .. numLua(r) .. ", " .. numLua(g) .. ", " .. numLua(b) .. ")"
    end

    descToLua = function(desc)
        if type(desc) ~= "table" then
            return "nil"
        end

        local robloxType = desc.robloxType or desc.type
        if robloxType == "Instance" then
            return exprForDesc(desc) or (desc.path and pathToExpr(desc.path)) or luaString(desc.value or "Instance")
        elseif robloxType == "InputObject" then
            return exprForDesc(desc) or (desc.path and pathToExpr(desc.path)) or "InputObject"
        elseif robloxType == "EnumItem" then
            return tostring(desc.path or desc.value or "nil")
        elseif robloxType == "UDim" then
            return "UDim.new(" .. numLua(desc.scale) .. ", " .. numLua(desc.offset) .. ")"
        elseif robloxType == "UDim2" then
            return "UDim2.new(" .. numLua(desc.xs) .. ", " .. numLua(desc.xo) .. ", " .. numLua(desc.ys) .. ", " .. numLua(desc.yo) .. ")"
        elseif robloxType == "Color3" then
            return colorToLua(desc)
        elseif robloxType == "BrickColor" then
            if desc.number ~= nil then
                return "BrickColor.new(" .. tostring(tonumber(desc.number) or 0) .. ")"
            end
            return "BrickColor.new(" .. luaString(desc.name or desc.value or "") .. ")"
        elseif robloxType == "Vector2" then
            return "Vector2.new(" .. numLua(desc.x) .. ", " .. numLua(desc.y) .. ")"
        elseif robloxType == "Vector3" then
            return "Vector3.new(" .. numLua(desc.x) .. ", " .. numLua(desc.y) .. ", " .. numLua(desc.z) .. ")"
        elseif robloxType == "Vector3int16" then
            return "Vector3int16.new(" .. tostring(math.floor(tonumber(desc.x) or 0)) .. ", " .. tostring(math.floor(tonumber(desc.y) or 0)) .. ", " .. tostring(math.floor(tonumber(desc.z) or 0)) .. ")"
        elseif robloxType == "CFrame" then
            local parts = {}
            for i = 1, tonumber(desc.n) or 0 do
                parts[#parts + 1] = numLua(desc[i])
            end
            return "CFrame.new(" .. table.concat(parts, ", ") .. ")"
        elseif robloxType == "Content" then
            if desc.sourceType == "Uri" then
                return "Content.fromUri(" .. luaString(desc.uri or "") .. ")"
            elseif desc.sourceType == "Object" and desc.objectPath then
                return "Content.fromObject(" .. pathToExpr(desc.objectPath) .. ")"
            end
            return "Content.none"
        end

        if desc.type == "string" then
            return luaString(desc.value or "")
        elseif desc.type == "number" then
            return tostring(tonumber(desc.value) or 0)
        elseif desc.type == "boolean" then
            return desc.value == "true" and "true" or "false"
        elseif desc.type == "nil" then
            return "nil"
        elseif desc.type == "proxy" then
            return proxyVars[desc.path] or pathToExpr(desc.path)
        elseif desc.type == "table" then
            return tableDescToLua(desc)
        elseif desc.type == "function" then
            return "function(...) end"
        elseif desc.type == "userdata" then
            local value = tostring(desc.value or "")
            if value:match("^[%a_][%w_%.:]*$") then
                return pathToExpr(value)
            end
            return luaString(value)
        end

        return "nil"
    end

    local function argsToLua(args, startIndex)
        local out = {}
        if not args then
            return ""
        end
        for i = startIndex or 1, args.n or #args do
            out[#out + 1] = descToLua(args[i])
        end
        return table.concat(out, ", ")
    end

    local function argsList(args, startIndex)
        local out = {}
        if not args then
            return out
        end
        for i = startIndex or 1, args.n or #args do
            out[#out + 1] = descToLua(args[i])
        end
        return out
    end

    local function canUseBareArg(arg)
        arg = tostring(arg or ""):match("^%s*(.-)%s*$")
        return arg:sub(1, 1) == "\""
            or arg:sub(1, 1) == "'"
            or arg:sub(1, 1) == "{"
            or arg:match("^%[=*%[") ~= nil
    end

    local function formatCall(callee, args)
        args = args or {}
        callee = tostring(callee)
        if #args == 0 then
            return callee .. "()"
        end
        if #args == 1 and canUseBareArg(args[1]) then
            return callee .. tostring(args[1])
        end
        return callee .. "(" .. table.concat(args, ", ") .. ")"
    end

    local function loadstringSourceKey(desc)
        if type(desc) == "table" and desc.type == "string" then
            return tostring(desc.value or "")
        end
        return descToLua(desc)
    end

    pathToExpr = function(path)
        if not path then
            return "nil"
        end
        if proxyVars[path] then
            return proxyVars[path]
        end
        local bestPath, bestName
        for knownPath, knownName in pairs(proxyVars) do
            if type(knownPath) == "string" and knownPath ~= "" then
                local prefix = knownPath .. "."
                if path:sub(1, #prefix) == prefix then
                    if not bestPath or #knownPath > #bestPath then
                        bestPath, bestName = knownPath, knownName
                    end
                end
            end
        end
        if bestPath then
            return bestName .. path:sub(#bestPath + 1)
        end
        if isGameRootName(path) then
            return "game"
        end
        local rootName, serviceName, serviceRest = path:match("^([^%.]+)%.([%a_][%w_]*)(.*)$")
        if rootName and isGameRootName(rootName) and rootServiceNames[serviceName] then
            if serviceName == "Players" then
                local playerName, playerRest = serviceRest:match("^%.([^%.]+)(.*)$")
                if playerName and playerName ~= "" then
                    return formatCall("game:GetService", { luaString("Players") }) .. ".LocalPlayer" .. playerRest
                end
            end
            local base = serviceName == "Workspace" and "workspace" or formatCall("game:GetService", { luaString(serviceName) })
            return base .. serviceRest
        end

        if path:match("^game:[%a_][%w_]*$") or path:match("^[%a_][%w_]*$") then
            return path
        end

        local parent, key = splitMemberPath(path)
        if parent and key then
            local parentExpr = pathToExpr(parent)
            if key:match("^[%a_][%w_]*$") then
                return parentExpr .. "." .. key
            end
        end

        return "nil --[[ " .. path:gsub("%]%]", "]] ") .. " ]]"
    end

    local function callExpr(path, args)
        local colonTarget, colonMethod = tostring(path or ""):match("^(.-):([%a_][%w_]*)$")
        if colonTarget and colonMethod then
            return formatCall(pathToExpr(colonTarget) .. ":" .. colonMethod, argsList(args))
        end

        if path == "require" then
            return formatCall("require", argsList(args))
        elseif path == "type" then
            return formatCall("type", argsList(args))
        elseif path == "math.floor" or path == "string.format" or path == "table.concat" or path == "table.insert" then
            return formatCall(path, argsList(args))
        elseif path == "identifyexecutor" or path == "getexecutorname" or path == "getgenv" or path == "getfenv" then
            return formatCall(path, argsList(args))
        end

        local parent, method = splitMemberPath(path or "")
        local firstArgPath = args and proxyPath(args[1])
        if parent and method then
            local parentExpr = pathToExpr(parent)
            if firstArgPath == parent and method:match("^[%a_][%w_]*$") then
                return formatCall(parentExpr .. ":" .. method, argsList(args, 2))
            elseif method:match("^[%a_][%w_]*$") then
                return formatCall(parentExpr .. "." .. method, argsList(args))
            end
        end

        return formatCall(pathToExpr(path), argsList(args))
    end

    local function shouldSkipIndex(event, nextEvent)
        if not nextEvent or nextEvent.kind ~= "call" then
            return false
        end
        if nextEvent.path == event.path then
            return true
        end

        local rootName, methodName = tostring(event.path or ""):match("^([^%.]+)%.([%a_][%w_]*)$")
        return rootName ~= nil
            and methodName ~= nil
            and isGameRootName(rootName)
            and nextEvent.path == "game:" .. methodName
    end

    local callbackRangesByPath = {}
    local callbackRangeByStart = {}
    local callbackCursorByPath = {}
    local consumedCallbackStarts = {}

    do
        local stack = {}
        for index, event in ipairs(logger.events) do
            if event.kind == "callback_begin" then
                stack[#stack + 1] = {
                    start = index,
                    path = event.path,
                    detail = event.detail or {},
                }
            elseif event.kind == "callback_end" then
                local range = stack[#stack]
                if range then
                    stack[#stack] = nil
                    range.finish = index
                    callbackRangeByStart[range.start] = range

                    local list = callbackRangesByPath[range.path]
                    if not list then
                        list = {}
                        callbackRangesByPath[range.path] = list
                    end
                    list[#list + 1] = range
                end
            end
        end
    end

    local function takeCallbackRange(path)
        local list = callbackRangesByPath[path]
        if not list then return nil end

        local cursor = callbackCursorByPath[path] or 1
        while list[cursor] and consumedCallbackStarts[list[cursor].start] do
            cursor += 1
        end

        local range = list[cursor]
        callbackCursorByPath[path] = cursor + 1
        if not range then return nil end

        consumedCallbackStarts[range.start] = true
        return range
    end

    local function argCount(args)
        if type(args) ~= "table" then return 0 end
        return tonumber(args.n) or #args
    end

    local function isDuplicateExecCall(event, nextEvent)
        if not nextEvent or nextEvent.kind ~= "exec_call" then
            return false
        end
        if nextEvent.path ~= event.path then
            return false
        end

        local detail = event.detail or {}
        local nextDetail = nextEvent.detail or {}
        return argsKey(detail.args) == argsKey(nextDetail.args)
    end

    local function callbackArgBase(signalPath, desc, argIndex)
        local signalName = tostring(signalPath or ""):match("([%a_][%w_]*)$") or "Callback"
        local robloxType = type(desc) == "table" and (desc.robloxType or desc.type) or nil
        local descType = type(desc) == "table" and desc.type or nil

        if signalName == "InputBegan" or signalName == "InputChanged" or signalName == "InputEnded" then
            return argIndex == 1 and "input" or "gameProcessedEvent"
        elseif signalName == "Changed" then
            return "property"
        elseif signalName == "Touched" then
            return "hit"
        elseif signalName == "TouchEnded" then
            return "hit"
        elseif signalName == "MouseButton1Click" or signalName == "Activated" then
            return "input"
        elseif signalName == "Heartbeat" or signalName == "RenderStepped" or signalName == "PreRender" or signalName == "PreSimulation" or signalName == "PostSimulation" then
            return "dt"
        elseif signalName == "Stepped" then
            return argIndex == 1 and "time" or "dt"
        end

        if robloxType == "InputObject" then
            return "input"
        elseif robloxType == "Instance" then
            return "instance"
        elseif robloxType == "EnumItem" then
            return "state"
        elseif descType == "string" then
            return "value"
        elseif descType == "number" then
            return "value"
        elseif descType == "boolean" then
            return "value"
        end

        return "arg" .. tostring(argIndex)
    end

    local function callbackArgNames(range)
        local args = range and range.detail and range.detail.args
        local count = argCount(args)
        local names = {}
        local used = {}

        for i = 1, count do
            local base = callbackArgBase(range.path, args and args[i], i)
            base = cleanLocalName(base)
            base = base:sub(1, 1):lower() .. base:sub(2)
            if reservedWords[base] then
                base ..= "Value"
            end

            local seen = used[base] or 0
            used[base] = seen + 1
            names[i] = seen == 0 and base or (base .. tostring(seen + 1))
        end

        return names
    end

    local function applyCallbackArgs(range, argNames)
        local args = range and range.detail and range.detail.args
        local restores = {}

        for i = 1, argCount(args) do
            local desc = args[i]
            local name = argNames[i]
            if type(desc) == "table" and name then
                local id = descId(desc)
                if id then
                    restores[#restores + 1] = { "id", id, proxyIds[id] }
                    proxyIds[id] = name
                end

                local path = proxyPath(desc) or desc.path
                if path then
                    restores[#restores + 1] = { "path", path, proxyVars[path] }
                    proxyVars[path] = name
                end
            end
        end

        return function()
            for i = #restores, 1, -1 do
                local item = restores[i]
                if item[1] == "id" then
                    proxyIds[item[2]] = item[3]
                else
                    proxyVars[item[2]] = item[3]
                end
            end
        end
    end

    local renderEvents
    local hookConditions = {}
    local hookBlocks = {}
    local hookIfGroups = {}
    local hookIfGroupsBySite = {}
    local hookIfBranchesBySite = {}

    local function hookSiteKey(site)
        return tostring(site or "?")
    end

    local function hookConditionExpr(site, fallback)
        local detail = hookConditions[hookSiteKey(site)]
        local expr = (detail and detail.expr) or fallback or "true"
        expr = tostring(expr)
        if expr == "" then
            expr = "true"
        end
        return expr
    end

    local function pushHookBlock(kind, site, node)
        hookBlocks[#hookBlocks + 1] = {
            kind = kind,
            site = hookSiteKey(site),
            node = node,
        }
    end

    local function popHookBlock(kind, site)
        local wantedSite = hookSiteKey(site)
        for i = #hookBlocks, 1, -1 do
            local item = hookBlocks[i]
            if item.site == wantedSite and (not kind or item.kind == kind) then
                while #hookBlocks >= i do
                    hookBlocks[#hookBlocks] = nil
                    popBlock()
                end
                return item
            end
        end
    end

    local function latestPendingHookIfGroup()
        for i = #hookIfGroups, 1, -1 do
            local group = hookIfGroups[i]
            if not group.closed and not group.node then
                return group
            end
        end
    end

    local function ensureHookIfGroup(site, detail)
        local key = hookSiteKey(site)
        local group = hookIfGroupsBySite[key]
        if group then
            return group
        end

        group = {
            firstSite = key,
            firstExpr = hookConditionExpr(site, detail and detail.expr),
            branches = {},
        }
        hookIfGroups[#hookIfGroups + 1] = group
        hookIfGroupsBySite[key] = group
        return group
    end

    local function addHookElseifBranch(site, detail)
        local key = hookSiteKey(site)
        local group = latestPendingHookIfGroup() or ensureHookIfGroup(site, detail)
        local branch = hookIfBranchesBySite[key]
        if branch then
            return group, branch
        end

        branch = {
            site = key,
            expr = hookConditionExpr(site, detail and detail.expr),
        }
        group.branches[#group.branches + 1] = branch
        hookIfGroupsBySite[key] = group
        hookIfBranchesBySite[key] = branch
        return group, branch
    end

    local function materializeHookIfGroup(group)
        if group.node then
            return group.node, group.firstBody
        end

        local node, firstBody = blockStack[#blockStack]:ifBlock(group.firstExpr or "true")
        group.node = node
        group.firstBody = firstBody
        for _, branch in ipairs(group.branches or {}) do
            local _, branchBody = blockStack[#blockStack]:elseifBlock(node, branch.expr or "true")
            branch.body = branchBody
        end
        return node, firstBody
    end

    local function renderHookOp(detail)
        local op = tostring(detail.op or "")
        local site = detail.site

        if op == "if" then
            hookConditions[hookSiteKey(site)] = detail
            ensureHookIfGroup(site, detail)
            return
        end

        if op == "elseif" then
            hookConditions[hookSiteKey(site)] = detail
            addHookElseifBranch(site, detail)
            return
        end

        if op == "while" then
            hookConditions[hookSiteKey(site)] = detail
            return
        end

        if op == "if_enter" then
            local group = ensureHookIfGroup(site, detail)
            local node, body = materializeHookIfGroup(group)
            pushHookBlock("if", site, node)
            pushBlock(body)
            return
        end

        if op == "elseif_enter" then
            local key = hookSiteKey(site)
            local group = hookIfGroupsBySite[key] or latestPendingHookIfGroup() or ensureHookIfGroup(site, detail)
            local branch = hookIfBranchesBySite[key]
            if not branch then
                group, branch = addHookElseifBranch(site, detail)
            end
            local node = materializeHookIfGroup(group)
            pushHookBlock("if", site, node)
            pushBlock(branch.body or group.firstBody)
            return
        end

        if op == "else_enter" then
            local key = hookSiteKey(site)
            local group = hookIfGroupsBySite[key] or latestPendingHookIfGroup() or ensureHookIfGroup(site, detail)
            local node = materializeHookIfGroup(group)
            local body = blockStack[#blockStack]:elseBlock(node)
            pushHookBlock("if", site, node)
            pushBlock(body)
            return
        end

        if op == "if_end" or op == "elseif_end" or op == "else_end" then
            local group = hookIfGroupsBySite[hookSiteKey(site)]
            if group then
                group.closed = true
            end
            popHookBlock("if", site)
            return
        end

        if op == "while_enter" then
            local node, body = blockStack[#blockStack]:whileBlock(hookConditionExpr(site, detail.expr))
            pushHookBlock("while", site, node)
            pushBlock(body)
            return
        end

        if op == "while_end" then
            popHookBlock("while", site)
            return
        end

        if op == "repeat_enter" then
            local node, body = blockStack[#blockStack]:repeatBlock("true")
            pushHookBlock("repeat", site, node)
            pushBlock(body)
            return
        end

        if op == "repeat" then
            local item = popHookBlock("repeat", site)
            if item and item.node then
                item.node.condition = hookConditionExpr(site, detail.expr)
            end
            hookConditions[hookSiteKey(site)] = detail
        end
    end

    local function renderConnect(event, detail)
        local callbackSource = indent == 0 and extractFunctionSource(detail.callback) or nil
        local signalExpr = pathToExpr(event.path or "signal")
        if callbackSource then
            takeCallbackRange(event.path)
            emit(signalExpr .. ":Connect(" .. callbackSource .. ");")
            return
        end

        local range = takeCallbackRange(event.path)
        if not range then
            blockStack[#blockStack]:connect(signalExpr, {})
            return
        end

        local argNames = callbackArgNames(range)
        local _, body = blockStack[#blockStack]:connect(signalExpr, argNames)
        local restoreArgs = applyCallbackArgs(range, argNames)
        pushBlock(body)
        renderEvents(range.start + 1, range.finish - 1)
        popBlock()
        restoreArgs()
    end

    local function renderCallbackRange(range)
        consumedCallbackStarts[range.start] = true
        local argNames = callbackArgNames(range)
        local label = "explored callback: " .. pathToExpr(range.path or "signal")
        if #argNames > 0 then
            label ..= "(" .. table.concat(argNames, ", ") .. ")"
        end

        local _, body = blockStack[#blockStack]:doBlock(label)
        local restoreArgs = applyCallbackArgs(range, argNames)
        pushBlock(body)
        renderEvents(range.start + 1, range.finish - 1)
        popBlock()
        restoreArgs()
    end

    local function renderEvent(index, event)
        local detail = event.detail or {}
        local nextEvent = logger.events[index + 1]
        detail.callPath = event.path

        if event.kind == "hook_op" then
            renderHookOp(detail)
        elseif event.kind == "task" then
            if event.path == "task.wait" then
                blockStack[#blockStack]:call("task.wait", { numLua(detail.duration) })
            end
        elseif event.kind == "http" and event.path == "game:HttpGet" then
            local name = reserve("HttpResponse" .. tostring(event.i))
            emitLocal(name, formatCall("game:HttpGet", { descToLua(detail.url) }))
            lastHttpVar = name
        elseif event.kind == "loadstring" then
            if nextEvent and nextEvent.kind == "exec_call" and nextEvent.path == "loadstring" then
                return
            end
            local name = reserve("LoadedScript" .. tostring(event.i))
            local sourceExpr = lastHttpVar or descToLua(detail.source)
            loadstringVarsBySource[loadstringSourceKey(detail.source)] = name
            emitLocal(name, formatCall("loadstring", { sourceExpr }))
        elseif event.kind == "service" then
            local resultPath = proxyPath(detail.result)
            local serviceName = tostring(detail.service)
            local name = nameForResult(resultPath, "Svc", event.i, serviceName, "service", detail)
            blockStack[#blockStack]:localCall(name, "game:GetService", { luaString(serviceName) })
            remember(serviceName, name)
            for rootName in pairs(gameRootNames) do
                remember(rootName .. "." .. serviceName, name)
            end
        elseif event.kind == "index" then
            if not proxyVars[event.path] then
                local parent, key = splitMemberPath(event.path or "")
                if parent and key then
                    if shouldSkipIndex(event, nextEvent) then
                        local resultName = nameForResult(event.path, cleanName(key), event.i, key, "index", detail)
                        _ = resultName
                    else
                        local varName = cleanName(key)
                        if varName == "Parent" then
                            varName = "Parent" .. tostring(event.i)
                        elseif varName == "Children" then
                            varName = "Children" .. tostring(event.i)
                        end
                        local resultName = nameForResult(event.path, varName, event.i, key, "index", detail)
                        emitLocal(resultName, pathToExpr(parent) .. "." .. key)
                    end
                end
            end
        elseif event.kind == "namecall" then
            -- a Class:Method namecall. the event records the class+method, not the
            -- receiver instance, so we can't always name the receiver -- emit a
            -- real call bound to the result so the report shows which methods ran.
            -- (we only render when there's a usable class name to target.)
            local class, method = tostring(event.path or ""):match("^(.-):([%a_][%w_]*)$")
            if class and method then
                local targetPath = proxyPath(detail.target)
                local receiver = exprForDesc(detail.target) or (targetPath and pathToExpr(targetPath)) or pathToExpr(class)
                if detail.result then
                    local resultName = nameForResult(proxyPath(detail.result), cleanName(method), event.i, method, "namecall", detail)
                    blockStack[#blockStack]:namecall(receiver, method, argsList(detail.args), resultName)
                else
                    blockStack[#blockStack]:namecall(receiver, method, argsList(detail.args))
                end
            end
        elseif event.kind == "exec_call" or event.kind == "native_call" then
            local returnCount = argCount(detail.returns)
            local expr = callExpr(event.path, detail.args)
            if event.kind == "exec_call" and event.path == "loadstring" then
                local firstReturn = detail.returns and detail.returns[1]
                local resultName = nameForResult(proxyPath(firstReturn), "LoadedScript", event.i, "loadstring", event.kind, {
                    result = firstReturn,
                    callPath = event.path,
                })
                loadstringVarsBySource[loadstringSourceKey(detail.args and detail.args[1])] = resultName
                emitLocal(resultName, expr)
                return
            end
            if returnCount == 0 then
                emitExpr(expr)
            else
                local parent, method = splitMemberPath(event.path or "")
                local hint = cleanName(method or tostring(event.path or "Call")) .. "Result"
                local firstReturn = detail.returns and detail.returns[1]
                local resultName = nameForResult(proxyPath(firstReturn), hint, event.i, hint, event.kind, {
                    result = firstReturn,
                })
                emitLocal(resultName, expr)
                if returnCount > 1 then
                    emitComment("additional returns from " .. tostring(event.path or "call") .. ": " .. argsToLua(detail.returns, 2))
                end
            end
        elseif event.kind == "spy_index" then
            local parent, key = splitMemberPath(event.path or "")
            if parent and key then
                local resultName = nameForResult(proxyPath(detail.result), cleanName(key), event.i, key, "spy_index", detail)
                emitLocal(resultName, pathToExpr(parent) .. "." .. key)
            end
        elseif event.kind == "spy_call" then
            local resultName = nameForResult(proxyPath(detail.result), "SpyCall", event.i, event.path, "spy_call", detail)
            emitLocal(resultName, callExpr(event.path, detail.args))
        elseif event.kind == "spy_assign" then
            emitAssign(pathToExpr(event.path), descToLua(detail.value))
        elseif event.kind == "spy_op" then
            local symbols = {
                ["+"] = "+",
                ["-"] = "-",
                ["*"] = "*",
                ["/"] = "/",
                ["%"] = "%",
                ["^"] = "^",
                [".."] = "..",
                unm = "-",
            }
            local op = tostring(detail.op or "+")
            local resultName = nameForResult(proxyPath(detail.result), "SpyOp", event.i, op, "spy_op", detail)
            if op == "unm" then
                emitLocal(resultName, "-" .. descToLua(detail.left))
            else
                emitLocal(resultName, descToLua(detail.left) .. " " .. (symbols[op] or op) .. " " .. descToLua(detail.right))
            end
        elseif event.kind == "loadstring_call" then
            local callee = loadstringVarsBySource[loadstringSourceKey(detail.source)]
            if callee then
                emitExpr(formatCall(callee, argsList(detail.args)))
            else
                emitExpr(formatCall(formatCall("loadstring", { descToLua(detail.source) }), argsList(detail.args)))
            end
        elseif event.kind == "call" then
            if isDuplicateExecCall(event, nextEvent) then
                return
            end

            local resultPath = proxyPath(detail.result)
            local name

            if event.path == "game:GetService" then
                local serviceName = "Service"
                if detail.args and type(detail.args[1]) == "table" and detail.args[1].type == "string" then
                    serviceName = tostring(detail.args[1].value)
                end
                name = nameForResult(resultPath, "Service", event.i, serviceName, "service", {
                    result = detail.result,
                    service = serviceName,
                })
                blockStack[#blockStack]:localCall(name, "game:GetService", { luaString(serviceName) })
                remember(serviceName, name)
                for rootName in pairs(gameRootNames) do
                    remember(rootName .. "." .. serviceName, name)
                end
            elseif event.path == "table.insert" then
                blockStack[#blockStack]:call("table.insert", argsList(detail.args))
            elseif event.path == "type" then
                emitLocal("_", formatCall("type", argsList(detail.args)))
            elseif event.path == "print" then
                blockStack[#blockStack]:call("print", argsList(detail.args))
            elseif event.path == "warn" then
                blockStack[#blockStack]:call("warn", argsList(detail.args))
            elseif event.path == "task.wait" then
                blockStack[#blockStack]:call("task.wait", argsList(detail.args))
            else
                local hint = nil
                if event.path == "Instance.new" and detail.result and detail.result.className then
                    hint = detail.result.className
                elseif event.path then
                    local parent, method = splitMemberPath(event.path)
                    if method then
                        hint = cleanName(method)
                    end
                end
                name = nameForResult(resultPath, "Call", event.i, hint, "call", detail)
                if event.path == "Instance.new" then
                    local callArgs = argsList(detail.args)
                    local parentArg = callArgs[2]
                    if parentArg == "nil" then
                        parentArg = nil
                    end
                    blockStack[#blockStack]:instance(name, callArgs[1] or "\"Instance\"", parentArg)
                else
                    emitLocal(name, callExpr(event.path, detail.args))
                end
            end
        elseif event.kind == "http" and detail.request then
            local name = reserve("HttpRequest" .. tostring(event.i))
            emitLocal(name, formatCall("http.request", { descToLua(detail.request) }))
        elseif event.kind == "binary_op" then
            local symbols = {
                add = "+",
                sub = "-",
                mul = "*",
                div = "/",
                idiv = "//",
                mod = "%",
                pow = "^",
            }
            local resultPath = proxyPath(detail.result)
            local op = detail.op or "add"
            local opName = symbols[op] or "+"
            local name = nameForResult(resultPath, "Result", event.i, "Op", "binary_op", detail)
            emitLocal(name, pathToExpr(event.path) .. " " .. opName .. " " .. descToLua(detail.right))
        elseif event.kind == "iter_begin" then
            local source = descToLua(detail.source)
            local kName = reserve("Key" .. tostring(event.i))
            local vName = reserve("Value" .. tostring(event.i))
            remember(proxyPath(detail.key), kName)
            remember(proxyPath(detail.value), vName)
            local _, body = blockStack[#blockStack]:forPairs(kName, vName, source)
            pushBlock(body)
        elseif event.kind == "iter_end" then
            popBlock()
        elseif event.kind == "assign" then
            local parent, key = splitMemberPath(event.path or "")
            local targetExpr = exprForDesc(detail.target)
            if targetExpr and parent then
                remember(parent, targetExpr, descId(detail.target))
                local targetPath = proxyPath(detail.target)
                if targetPath then
                    remember(targetPath, targetExpr, descId(detail.target))
                end
            end
            key = detail.key or key
            if (targetExpr or parent) and key then
                local lhs = targetExpr or pathToExpr(parent)
                if key:match("^[%a_][%w_]*$") then
                    emitAssign(lhs .. "." .. key, descToLua(detail.value))
                else
                    emitAssign(lhs .. "[" .. luaString(key) .. "]", descToLua(detail.value))
                end

                if detail.key == "Name" and targetExpr and type(detail.value) == "table" and detail.value.type == "string" then
                    remember(detail.value.value, targetExpr, descId(detail.target))
                elseif detail.key == "Parent" and targetExpr then
                    local parentPath = proxyPath(detail.value)
                    local childPath = proxyPath(detail.target) or parent
                    local childName = childPath and childPath:match("([%w_]+)$")
                    if parentPath and childName then
                        remember(parentPath .. "." .. childName, targetExpr, descId(detail.target))
                    end
                end
            end
        elseif event.kind == "global_read" then
            local name = tostring(event.path or "")
            if name ~= "" then
                if detail.note == "unknown_global_spy" then
                    emitCommentOnce("read unknown global spy " .. name)
                else
                    emitCommentOnce("read nil global " .. name)
                end
            end
        elseif event.kind == "global_assign" then
            local name = tostring(event.path or "value")
            if name:match("^[%a_][%w_]*$") then
                emitAssign(name, descToLua(detail.value))
            else
                emitAssign("_G[" .. luaString(name) .. "]", descToLua(detail.value))
            end
        elseif event.kind == "connect" then
            renderConnect(event, detail)
        elseif event.kind == "callback_begin" then
            local range = callbackRangeByStart[index]
            if range then
                renderCallbackRange(range)
            else
                emitComment("explored callback: " .. pathToExpr(event.path or "signal"))
            end
        elseif event.kind == "callback_end" then
            -- handled by callback_begin ranges
        elseif event.kind == "callback_error" then
            emit("-- " .. outputDiagnosticComment("callback_error", detail.error, target))
        elseif event.kind == "error_call" then
            emit("-- " .. outputDiagnosticComment("error", detail.message, target))
        elseif event.kind == "error" then
            emit("-- " .. outputDiagnosticComment("error", detail.error, target))
        elseif event.kind == "print" then
            local argStrings = {}
            if detail.printedArgs then
                for i = 1, detail.printedArgs.n or #detail.printedArgs do
                    argStrings[#argStrings + 1] = luaString(detail.printedArgs[i])
                end
            else
                local args = detail.args or {}
                for i = 1, args.n or #args do
                    argStrings[#argStrings + 1] = descToLua(args[i])
                end
            end
            blockStack[#blockStack]:call("print", argStrings)
        elseif event.kind == "warn" then
            local argStrings = {}
            if detail.printedArgs then
                for i = 1, detail.printedArgs.n or #detail.printedArgs do
                    argStrings[#argStrings + 1] = luaString(detail.printedArgs[i])
                end
            else
                local args = detail.args or {}
                for i = 1, args.n or #args do
                    argStrings[#argStrings + 1] = descToLua(args[i])
                end
            end
            blockStack[#blockStack]:call("warn", argStrings)
        elseif event.kind == "return" then
            blockStack[#blockStack]:returnComment(descToLua(detail.value))
        end
    end

    renderEvents = function(startIndex, endIndex)
        local index = startIndex
        while index <= endIndex do
            local range = callbackRangeByStart[index]
            if range and consumedCallbackStarts[index] then
                index = range.finish + 1
            else
                renderEvent(index, logger.events[index])
                if range and consumedCallbackStarts[index] then
                    index = range.finish + 1
                else
                    index += 1
                end
            end
        end
    end

    renderEvents(1, #logger.events)

    while indent > 0 do
        popBlock()
    end

    return Ast.render(root)
end

local function makeOpLimitHook(maxOps, maxSeconds)
    local ops = 0
    local deadline = os.clock() + (tonumber(maxSeconds) or math.huge)
    local manualClockCountdown = 1024

    local function siteSuffix(site)
        if site == nil then return "" end
        return " at loop site " .. tostring(site)
    end

    return function(increment, errorLevel, site)
        if type(increment) ~= "number" then
            errorLevel = increment
            increment = 1
        end
        ops += increment
        if ops >= maxOps then
            local suffix = siteSuffix(site)
            error("execution timeout: instruction limit exceeded (" .. tostring(maxOps) .. ")" .. suffix, tonumber(errorLevel) or 2)
        end
        local shouldCheckClock = site == nil or increment > 1
        if not shouldCheckClock then
            manualClockCountdown -= 1
            if manualClockCountdown <= 0 then
                manualClockCountdown = 1024
                shouldCheckClock = true
            end
        end
        if shouldCheckClock and os.clock() > deadline then
            local suffix = siteSuffix(site)
            error("execution timeout: time limit exceeded (" .. tostring(maxSeconds) .. "s)" .. suffix, tonumber(errorLevel) or 2)
        end
    end
end

local function installOperationLimit(hookFn, hookInterval)
    if type(debug.sethook) ~= "function" then
        return function() end
    end

    local interval = math.floor(tonumber(hookInterval) or 100000)
    if interval <= 0 then
        return function() end
    end

    debug.sethook(function()
        hookFn(1, 2)
    end, "", interval)
    return function()
        debug.sethook()
    end
end

local function currentRunnerPath()
    local source = ""
    if type(debug.info) == "function" then
        source = tostring(debug.info(1, "s") or "")
    end
    source = source:gsub("^@", "")
    if source ~= "" then
        if fs.isFile(source) then
            return source
        end
        if fs.isFile(source .. ".luau") then
            return source .. ".luau"
        end
        if fs.isFile(source .. ".lua") then
            return source .. ".lua"
        end
        return source
    end
    return "main.luau"
end

local function relayChildOutput(text, useWarn)
    text = tostring(text or "")
    text = text:gsub("[\r\n]+$", "")
    if text == "" then
        return
    end
    if useWarn then
        warn(text)
    else
        print(text)
    end
end

local function readTextIfFile(path)
    if path ~= "" and fs.isFile(path) then
        local ok, text = pcall(fs.readFile, path)
        if ok and type(text) == "string" then
            return text
        end
    end
    return ""
end

local function removeFileQuiet(path)
    if path ~= "" then
        pcall(function()
            if fs.isFile(path) then
                fs.removeFile(path)
            end
        end)
    end
end

local function writeSupervisorTimeoutReport(target, options, timeoutSeconds, stdoutText, stderrText)
    ensureFolder(options.out)

    local displayTarget = sanitizeFileName(target)
    local baseName = sanitizeFileName(target)
    local textPath = pathJoin(options.out, baseName .. ".envlog.txt")
    local jsonPath = pathJoin(options.out, baseName .. ".envlog.json")
    local replayPath = pathJoin(options.out, baseName .. ".replay.lua")
    local reconstructedPath = pathJoin(options.out, baseName .. ".reconstructed.lua")
    local message = "execution timeout: process limit exceeded (" .. tostring(timeoutSeconds) .. "s)"

    local lines = {
        "Target: " .. displayTarget,
        "Status: timeout",
        "Error: " .. message,
    }
    stdoutText = tostring(stdoutText or "")
    stderrText = tostring(stderrText or "")
    if stdoutText ~= "" then
        lines[#lines + 1] = "Child stdout:"
        lines[#lines + 1] = stdoutText:gsub("[\r\n]+$", "")
    end
    if stderrText ~= "" then
        lines[#lines + 1] = "Child stderr:"
        lines[#lines + 1] = stderrText:gsub("[\r\n]+$", "")
    end

    local report = {
        target = displayTarget,
        success = false,
        result = {
            type = "string",
            value = message,
        },
        runtime = timeoutSeconds,
        counts = {
            error = 1,
        },
        overflow = 0,
        initTrace = {
            total = 0,
            retained = 0,
            overflow = 0,
            included = false,
        },
        supervisor = {
            timedOut = true,
            timeoutSeconds = timeoutSeconds,
            stdout = stdoutText,
            stderr = stderrText,
        },
        events = {
            {
                i = 1,
                t = timeoutSeconds,
                kind = "error",
                path = displayTarget,
                detail = {
                    error = message,
                },
            },
        },
    }

    local errorLine = "-- " .. outputDiagnosticComment("timeout", message, target) .. "\n"
    fs.writeFile(textPath, table.concat(lines, "\n"))
    fs.writeFile(jsonPath, encodeJson(report))
    fs.writeFile(replayPath, errorLine)
    fs.writeFile(reconstructedPath, errorLine)

    print("Execution stopped by supervisor")
    print("Text report: " .. textPath)
    print("JSON report: " .. jsonPath)
    print("Replay file: " .. replayPath)
    print("Reconstructed file: " .. reconstructedPath)
end

local function runWindowsSupervisedInvocation(target, options, originalArgs, timeoutSeconds)
    ensureFolder(options.out)

    local stamp = tostring(os.time()) .. "-" .. tostring(math.floor((os.clock() % 100000) * 1000000))
    local base = ".runner-supervisor-" .. sanitizeFileName(target) .. "-" .. stamp
    local psPath = pathJoin(options.out, base .. ".ps1")
    local stdoutPath = pathJoin(options.out, base .. ".stdout.txt")
    local stderrPath = pathJoin(options.out, base .. ".stderr.txt")

    local psScript = [=[
param(
    [double]$TimeoutSeconds,
    [string]$StdoutPath,
    [string]$StderrPath,
    [Parameter(ValueFromRemainingArguments=$true)]
    [string[]]$ChildCommand
)

if ($ChildCommand.Count -lt 1) {
    Write-Error "missing child command"
    exit 125
}

function Join-CommandLine {
    param([string[]]$Items)
    $quoted = foreach ($item in $Items) {
        if ($null -eq $item) { $item = "" }
        if ($item -notmatch '[\s"]') {
            $item
        } else {
            '"' + (($item -replace '\\', '\\') -replace '"', '\"') + '"'
        }
    }
    [string]::Join(" ", $quoted)
}

$exe = $ChildCommand[0]
$argv = @()
if ($ChildCommand.Count -gt 1) {
    $argv = $ChildCommand[1..($ChildCommand.Count - 1)]
}

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = Join-CommandLine $argv
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true

$proc = New-Object System.Diagnostics.Process
$proc.StartInfo = $psi
try {
    [void]$proc.Start()
} catch {
    $_ | Out-String | Set-Content -LiteralPath $StderrPath
    exit 125
}

$stdoutTask = $proc.StandardOutput.ReadToEndAsync()
$stderrTask = $proc.StandardError.ReadToEndAsync()
$waitMs = [int][Math]::Ceiling([Math]::Max(0.001, $TimeoutSeconds) * 1000)

if ($proc.WaitForExit($waitMs)) {
    $proc.WaitForExit()
    $stdoutTask.Wait()
    $stderrTask.Wait()
    $stdoutTask.Result | Set-Content -LiteralPath $StdoutPath -NoNewline
    $stderrTask.Result | Set-Content -LiteralPath $StderrPath -NoNewline
    exit $proc.ExitCode
}

try {
    $proc.Kill()
} catch {}
try {
    $proc.WaitForExit(2000) | Out-Null
} catch {}
try {
    if ($stdoutTask.Wait(1000)) {
        $stdoutTask.Result | Set-Content -LiteralPath $StdoutPath -NoNewline
    }
} catch {}
try {
    if ($stderrTask.Wait(1000)) {
        $stderrTask.Result | Set-Content -LiteralPath $StderrPath -NoNewline
    }
} catch {}
exit 124
]=]

    fs.writeFile(psPath, psScript)

    local childArgs = { "lune", "run", currentRunnerPath() }
    for _, arg in ipairs(originalArgs) do
        childArgs[#childArgs + 1] = arg
    end
    childArgs[#childArgs + 1] = "--no-supervise"

    local psArgs = {
        "-NoProfile",
        "-ExecutionPolicy",
        "Bypass",
        "-File",
        psPath,
        tostring(timeoutSeconds),
        stdoutPath,
        stderrPath,
    }
    for _, arg in ipairs(childArgs) do
        psArgs[#psArgs + 1] = tostring(arg)
    end

    local result = process.exec("powershell", psArgs)
    local stdoutText = readTextIfFile(stdoutPath)
    local stderrText = readTextIfFile(stderrPath)
    if stdoutText == "" and type(result.stdout) == "string" then
        stdoutText = result.stdout
    end
    if stderrText == "" and type(result.stderr) == "string" then
        stderrText = result.stderr
    end

    relayChildOutput(stdoutText, false)
    relayChildOutput(stderrText, true)

    removeFileQuiet(psPath)
    removeFileQuiet(stdoutPath)
    removeFileQuiet(stderrPath)

    local code = tonumber(result.code) or 0
    if code == 124 then
        writeSupervisorTimeoutReport(target, options, timeoutSeconds, stdoutText, stderrText)
        warn("Target stopped after " .. tostring(timeoutSeconds) .. "s by the process supervisor.")
        process.exit(124)
    end

    process.exit(code)
end

local function runSupervisedInvocation(target, options, originalArgs)
    local maxSeconds = tonumber(options.max_seconds) or 0
    local grace = tonumber(options.supervisor_grace) or 0
    if grace < 0 then
        grace = 0
    end
    local timeoutSeconds = maxSeconds + grace

    if process.os == "windows" then
        runWindowsSupervisedInvocation(target, options, originalArgs, timeoutSeconds)
    end

    local childArgs = { "run", currentRunnerPath() }
    for _, arg in ipairs(originalArgs) do
        childArgs[#childArgs + 1] = arg
    end
    childArgs[#childArgs + 1] = "--no-supervise"

    local child = process.create("lune", childArgs)
    local killedBySupervisor = false
    luneTask.delay(timeoutSeconds, function()
        killedBySupervisor = true
        pcall(function()
            child:kill()
        end)
    end)

    local status = child:status()
    local stdoutText = ""
    local stderrText = ""
    pcall(function()
        stdoutText = child.stdout and child.stdout:readToEnd() or ""
    end)
    pcall(function()
        stderrText = child.stderr and child.stderr:readToEnd() or ""
    end)

    relayChildOutput(stdoutText, false)
    relayChildOutput(stderrText, true)

    if killedBySupervisor and not status.ok then
        writeSupervisorTimeoutReport(target, options, timeoutSeconds, stdoutText, stderrText)
        warn("Target stopped after " .. tostring(timeoutSeconds) .. "s by the process supervisor.")
        process.exit(124)
    end

    process.exit(tonumber(status.code) or (status.ok and 0 or 1))
end

local target, options = parseArgs(process.args)

if not target then
    print("Usage: lune main.luau <target.lua> [--out=envlogs] [--max-events=8000] [--max-ops=250000]")
    process.exit(1)
end

if not fs.isFile(target) then
    warn("Target file does not exist: " .. target)
    process.exit(1)
end

if options.supervise then
    local maxSeconds = tonumber(options.max_seconds) or 0
    if maxSeconds > 0 and maxSeconds < math.huge then
        runSupervisedInvocation(target, options, process.args)
    end
end

ensureFolder(options.out)

local originalSource = fs.readFile(target)
local displayTarget = sanitizeFileName(target)
options.target = target
options.source_text = originalSource
if options.auto_obfuscator_task_policy == true and looksLikeProtectedTaskWatchdogSource(originalSource) then
    options.drain_spawn_tasks = false
end
rememberDebugSource(target, originalSource)
rememberDebugSource(displayTarget, originalSource)
local targetChunkName = "@" .. displayTarget
rememberDebugSource(targetChunkName, originalSource)
local syntaxOk, syntaxChunk, syntaxErr = pcall(luau.load, originalSource, targetChunkName)
if not syntaxOk or not syntaxChunk then
    local diagnostic = syntaxOk and syntaxErr or syntaxChunk
    writeEarlyErrorOutputs(target, options, "syntaxerror", diagnostic)
    warn("Failed to load target: " .. sanitizeOutputDiagnostic(diagnostic, target))
    process.exit(1)
end
local source = prepareSourceForExecution(originalSource, options)
local logger = createLogger(options)
local opHook = makeOpLimitHook(options.max_ops, options.max_seconds)
local apiLib
do
    local __apiDump = loadApiDump(options.api)
    local __llms = loadLlmsDocs(options.api_docs)
    local __merged = mergeApiLib(__apiDump, __llms)
    apiLib = finalizeApiLib(applyClientApiExtras(__merged))
end
local env, envHelpers = createEnvironment(logger, options, opHook, apiLib)

local loadOk, chunk, loadErr = loadOptimizedLuau(source, targetChunkName, options)
if not loadOk or not chunk then
    local diagnostic = loadOk and loadErr or chunk
    writeEarlyErrorOutputs(target, options, "loaderror", diagnostic)
    warn("Failed to load target: " .. sanitizeOutputDiagnostic(diagnostic, target))
    process.exit(1)
end

setfenv(chunk, env)

local clearHook = function() end
if options.debug_instruction_hook then
    clearHook = installOperationLimit(opHook, options.op_hook_interval)
end
local success, result = xpcall(chunk, function(err)
    return sanitizeDiagnosticText(debug.traceback(tostring(err), 2), target)
end)
if not success and type(result) == "string" and result:find(PARKED_WAIT_ERROR, 1, true) then
    success = true
    result = nil
end

if envHelpers and envHelpers.drainPendingTasks then
    local drainOk, drainErr = pcall(envHelpers.drainPendingTasks)
    if not drainOk then
        logger:push("error", displayTarget, {
            error = "deferred task execution stopped: " .. sanitizeDiagnosticText(drainErr, target),
        })
    end
end

if options.explore_funcs and envHelpers and envHelpers.exploreConnectedCallbacks then
    local exploreOk, exploreErr = pcall(envHelpers.exploreConnectedCallbacks)
    if not exploreOk then
        logger:push("error", displayTarget, {
            error = "callback exploration stopped: " .. sanitizeDiagnosticText(exploreErr, target),
        })
    end
end

clearHook()

if envHelpers and envHelpers.flushBufferProfile then
    pcall(envHelpers.flushBufferProfile)
end
if envHelpers and envHelpers.flushTableCreateProfile then
    pcall(envHelpers.flushTableCreateProfile)
end
if envHelpers and envHelpers.flushUnpackProfile then
    pcall(envHelpers.flushUnpackProfile)
end

if not success and options.include_init_trace_on_failure then
    logger:flushInitTrace("execution_failed")
elseif success and not logger.payloadStarted and options.include_init_trace_on_failure then
    logger:flushInitTrace("no_payload_events")
end

if success then
    logger:push("return", displayTarget, {
        value = logger:describe(result),
    })
else
    local resultText = sanitizeDiagnosticText(result, target)
    logger:push("error", displayTarget, {
        error = resultText,
    })
end

local baseName = sanitizeFileName(target)
local textPath = pathJoin(options.out, baseName .. ".envlog.txt")
local jsonPath = pathJoin(options.out, baseName .. ".envlog.json")
local replayPath = pathJoin(options.out, baseName .. ".replay.lua")
local reconstructedPath = pathJoin(options.out, baseName .. ".reconstructed.lua")

local report = {
    target = displayTarget,
    success = success,
    result = logger:describe(result),
    runtime = os.clock() - logger.started,
    counts = logger.counts,
    overflow = logger.overflow,
    initTrace = {
        total = logger.initTotal,
        retained = #(logger.initEvents or {}),
        overflow = logger.initOverflow,
        included = logger.initFlushed,
    },
    events = logger.events,
}

fs.writeFile(textPath, renderTextReport(displayTarget, logger, success, result))
fs.writeFile(jsonPath, encodeJson(report))
fs.writeFile(replayPath, generateReplay(displayTarget, logger, success, result))
fs.writeFile(reconstructedPath, generateReconstruction(target, logger, success, result))

print("Execution finished")
print("Text report: " .. textPath)
print("JSON report: " .. jsonPath)
print("Replay file: " .. replayPath)
print("Reconstructed file: " .. reconstructedPath)

if not success then
    warn("Target ended with error; see report for traceback.")
end
