local function verify_roblox_environment(env)
    local ok, accepted = env.pcall(function()
        local typeof_fn = env.typeof
        local data_model, world = env.game, env.workspace
        local instance = env.Instance
        if env.type(typeof_fn) ~= "function"
            or env.type(instance) ~= "table"
            or env.type(instance.new) ~= "function"
            or typeof_fn(data_model) ~= "Instance"
            or typeof_fn(world) ~= "Instance" then
            return false
        end
        if typeof_fn({}) ~= "table"
            or typeof_fn(false) ~= "boolean"
            or typeof_fn(17) ~= "number"
            or typeof_fn("") ~= "string"
            or typeof_fn(function() end) ~= "function"
            or typeof_fn(nil) ~= "nil" then
            return false
        end
        local get_service = data_model.GetService
        if data_model.ClassName ~= "DataModel"
            or world.ClassName ~= "Workspace"
            or world.Parent ~= data_model
            or get_service(data_model, "Workspace") ~= world then
            return false
        end
        local run_service = get_service(data_model, "RunService")
        if typeof_fn(run_service) ~= "Instance" or run_service.ClassName ~= "RunService" then
            return false
        end
        local is_studio, is_client, is_server = run_service:IsStudio(), run_service:IsClient(), run_service:IsServer()
        if env.type(is_studio) ~= "boolean"
            or env.type(is_client) ~= "boolean"
            or env.type(is_server) ~= "boolean"
            or is_client and is_server
            or not (is_studio or is_client or is_server) then
            return false
        end
        if not is_client or env.type(env.getgenv) ~= "function" or env.type(env.getgenv()) ~= "table" then
            return false
        end
        local function executor_name(fn)
            if env.type(fn) == "function" then
                local name_ok, name = env.pcall(fn)
                if name_ok and env.type(name) == "string" and #name <= 128
                    and env.string.find(name, "%S") and not env.string.find(name, "%c") then
                    return name
                end
            end
        end
        if not (executor_name(env.identifyexecutor) or executor_name(env.getexecutorname)) then
            return false
        end
        return true
    end)
    if not (ok and accepted == true) then
        env.error("Voltfuscator: C094", 0)
    end
    return 9228
end

local function verify_line_metadata(env, ...)
    local debug_library = env.debug
    local function positive_integer(value)
        return env.type(value) == "number" and value > 0 and value % 1 == 0
    end
    local function read_line_metadata(fn)
        if env.type(debug_library) ~= "table" then
            return
        end
        if env.type(debug_library.getinfo) == "function" then
            local ok, info = env.pcall(debug_library.getinfo, fn, "S")
            if ok and env.type(info) == "table" and positive_integer(info.linedefined)
                and positive_integer(info.lastlinedefined) then
                return info.linedefined, info.lastlinedefined - info.linedefined
            end
        end
        if env.type(debug_library.info) == "function" then
            local ok, line = env.pcall(debug_library.info, fn, "l")
            if ok and positive_integer(line) then
                return line, 0
            end
        end
    end
    local first_line, total_difference, missing = nil, 0, false
    local function record(fn)
        local line, span = read_line_metadata(fn)
        if not line then
            missing = true
            return
        end
        if span < 0 then span = -span end
        total_difference = total_difference + span
        if first_line then
            local difference = line - first_line
            if difference < 0 then difference = -difference end
            total_difference = total_difference + difference
        else
            first_line = line
        end
    end
    record(read_line_metadata)
    for index = 1, env.select("#", ...) do
        record((env.select(index, ...)))
    end
    if total_difference ~= 0 then
        return false
    end
    if missing then
        env.error("Voltfuscator: C090", 0)
    end
    return 9228 + total_difference
end

local function verify_environment_identity(env)
    local ok, accepted = env.pcall(function()
        if env.type(env.typeof) ~= "function"
            or env.type(env.getgenv) ~= "function"
            or env.type(env.Instance) ~= "table"
            or env.type(env.Instance.new) ~= "function" then
            return false
        end
        if env.typeof(env.game) ~= "Instance" or env.typeof(env.workspace) ~= "Instance" then
            return false
        end
        if env.game.ClassName ~= "DataModel" or env.workspace.ClassName ~= "Workspace"
            or env.workspace.Parent ~= env.game then
            return false
        end
        if env.typeof({}) ~= "table" or env.typeof(false) ~= "boolean" or env.typeof(nil) ~= "nil" then
            return false
        end
        if env.game:GetService("Workspace") ~= env.workspace then
            return false
        end
        return env.type(env.getgenv()) == "table"
    end)
    if not ok or not accepted then
        env.error("Voltfuscator: C092", 0)
    end
end

local function verify_native_primitives(env)
    local type_fn = env.type
    local pack = env.table.pack or function(...) return {n = env.select("#", ...), ...} end
    local unpack_fn = env.table.unpack or env.unpack
    local create = env.table.create or function(n, value)
        local result = {}
        if value ~= nil then
            for i = 1, n do result[i] = value end
        end
        return result
    end
    local bit_library = env.bit32 or {}
    local function bit_operation(a, b, xor)
        a, b = a % 4294967296, b % 4294967296
        local result, weight = 0, 1
        while a > 0 or b > 0 do
            local low_a, low_b = a % 2, b % 2
            if xor and low_a ~= low_b or not xor and low_a == 1 and low_b == 1 then
                result = result + weight
            end
            a, b, weight = (a - low_a) / 2, (b - low_b) / 2, weight * 2
        end
        return result
    end
    local bxor = bit_library.bxor or function(a, b, ...) local r = bit_operation(a, b, true); for i = 1, env.select("#", ...) do r = bit_operation(r, (env.select(i, ...)), true) end; return r end
    local band = bit_library.band or function(a, b, ...) local r = bit_operation(a, b, false); for i = 1, env.select("#", ...) do r = bit_operation(r, (env.select(i, ...)), false) end; return r end
    if type_fn(env.pcall) ~= "function" or type_fn(env.xpcall) ~= "function"
        or type_fn(env.select) ~= "function" or type_fn(type_fn) ~= "function"
        or type_fn(env.ipairs) ~= "function" or type_fn(env.tostring) ~= "function"
        or type_fn(env.rawget) ~= "function" or type_fn(env.setmetatable) ~= "function"
        or type_fn(env.getmetatable) ~= "function" or type_fn(env.next) ~= "function"
        or type_fn(pack) ~= "function" or type_fn(unpack_fn) ~= "function"
        or type_fn(create) ~= "function" or type_fn(env.table.concat) ~= "function"
        or type_fn(env.math.floor) ~= "function" or type_fn(bxor) ~= "function" or type_fn(band) ~= "function" then
        env.error("Voltfuscator: C063", 0)
    end
    if not (env.select("#", unpack_fn({7, 8})) == 2
        and env.pcall(function() end)
        and type_fn(1) == "number" and env.tostring(42) == "42"
        and band(255, 15) == 15 and bxor(0, 0) == 0
        and env.xpcall(function() return 1 end, function() end)
        and type_fn("") == "string" and pack(1, 2, 3).n == 3
        and type_fn(env.getmetatable) == "function" and env.math.floor(1.9) == 1
        and env.table.concat({"a", "b"}) == "ab" and type_fn(create(0)) == "table"
        and type_fn(env.setmetatable) == "function" and env.rawget({x = 1}, "x") == 1
        and type_fn(env.ipairs) == "function" and env.select("#", 1, 2, 3) == 3) then
        env.error("Voltfuscator: C065", 0)
    end
end

local function verify_native_behavior(env)
    local pcall_fn, select_fn, error_fn, type_fn = env.pcall, env.select, env.error, env.type
    if type_fn(env.string) ~= "table" or type_fn(env.table) ~= "table" then
        error_fn("Voltfuscator: C064", 0)
    end
    local byte, sub, concat, char = env.string.byte, env.string.sub, env.table.concat, env.string.char
    local set_mt, get_mt, raw_get, raw_set, raw_equal, xpcall_fn = env.setmetatable, env.getmetatable, env.rawget, env.rawset, env.rawequal, env.xpcall
    local functions = {pcall_fn, select_fn, byte, sub, concat, char, set_mt, get_mt, raw_get, raw_set, raw_equal, xpcall_fn}
    for i = 1, 12 do
        if type_fn(functions[i]) ~= "function" then
            error_fn("Voltfuscator: C064", 0)
        end
    end
    local ok, accepted, checksum = pcall_fn(function()
        local passed, hash = true, 104133
        do
            local target, key, value = {}, {}, {}
            local hits = 0
            local function trap()
                hits = hits + 1
                return key
            end
            set_mt(target, {__index = trap, __newindex = trap, __metatable = key})
            raw_set(target, key, value)
            local valid = raw_equal(raw_get(target, key), value) and raw_get(target, value) == nil
                and hits == 0 and not raw_equal(target, key) and get_mt(target) == key
                and target[value] == key and hits == 1
            local call_ok, result = xpcall_fn(function() error_fn(target, 0) end, function(err)
                hits = hits + 1
                if err == target then return value end
            end)
            valid = valid and not call_ok and result == value and hits == 2
            passed = passed and valid
            if valid then hash = (hash * 125 + 1983) % 108467 end
        end
        do
            local result = concat({sub("SGWXRO", 3, 4), sub("SGWXRO", 1, 1)}, "")
            local first, second = byte("SGWXRO", 3, 4)
            local a, b = {}, {}
            local left, right = select_fn(-2, a, nil, b)
            local valid = result == "WXS" and first == 87 and second == 88
                and left == nil and right == b and concat({"skip", "a", "b", "skip"}, ":", 2, 3) == "a:b"
            passed = passed and valid
            if valid then hash = (hash * 45 + 2627) % 108467 end
        end
        do
            local value = {}
            local call_ok, a, b, c = pcall_fn(function(input) return input, nil, input end, value)
            local err_ok, err = pcall_fn(function() error_fn(value, 0) end)
            local valid = call_ok and a == value and b == nil and c == value
                and select_fn("#", a, b, c) == 3 and not err_ok and err == value
            passed = passed and valid
            if valid then hash = (hash * 123 + 2634) % 108467 end
        end
        do
            local co = env.coroutine
            local valid = true
            if type_fn(co) == "table" and type_fn(co.create) == "function" and type_fn(co.resume) == "function"
                and type_fn(co.yield) == "function" and type_fn(co.status) == "function" then
                local a, b = {}, {}
                local thread = co.create(function(value)
                    local x, y = co.yield(value, a)
                    return x, y
                end)
                local first_ok, x, y = co.resume(thread, b)
                local second_ok, z, w = co.resume(thread, a, b)
                valid = first_ok and x == b and y == a and second_ok and z == a and w == b and co.status(thread) == "dead"
            end
            passed = passed and valid
            if valid then hash = (hash * 197 + 5571) % 108467 end
        end
        do
            local target, a, b = {}, {}, {}
            local hits = 0
            local function pack(...)
                return {n = select_fn("#", ...), ...}
            end
            set_mt(target, {__call = function(self, first, second, third)
                hits = hits + 1
                if self ~= target or first ~= a or second ~= nil or third ~= b then error_fn(target, 0) end
                return a, nil, b, nil
            end})
            local first = pack(pcall_fn(target, a, nil, b))
            local second = pack(pcall_fn(function() return target(a, nil, b) end))
            local third = pack(pcall_fn(function() error_fn(b, 0) end))
            local valid = hits == 2 and first.n == 5 and first[1] == true and first[2] == a and first[3] == nil and first[4] == b and first[5] == nil
                and second.n == 5 and second[1] == true and second[2] == a and second[3] == nil and second[4] == b and second[5] == nil
                and third.n == 2 and third[1] == false and third[2] == b
            passed = passed and valid
            if valid then hash = (hash * 96 + 848) % 108467 end
        end
        return passed, hash
    end)
    if not ok or not accepted or checksum ~= 71886 then
        error_fn("Voltfuscator: C064", 0)
    end
    return checksum
end

local function verify_loader_marker(env)
    if env.__voltfuscator_pHjdKmFTwArhAp ~= "File protected by Voltfuscator v8.1" then
        env.error("Voltfuscator: C076", 0)
    end
    env.__voltfuscator_pHjdKmFTwArhAp = nil
end

return {
    verify_roblox_environment = verify_roblox_environment,
    verify_line_metadata = verify_line_metadata,
    verify_environment_identity = verify_environment_identity,
    verify_native_primitives = verify_native_primitives,
    verify_native_behavior = verify_native_behavior,
    verify_loader_marker = verify_loader_marker,
}
