local bxor = bit32.bxor
local lrotate = bit32.lrotate
local locked_metatable = "The metatable is locked"

local function initial_state()
    return {
        primary = 0x8BCF3208 + 0xB,
        secondary = 0x39BD601 * 0x3D + 0x38,
        tertiary = 0x9E0BDF92 + 0x30,
        quaternary = 0x7BAD5A17 + 0x44
    }
end

local function update_state(state, contribution)
    state.primary = lrotate(bxor(state.primary, contribution), 12)
    state.secondary = bxor(state.secondary, lrotate(state.primary + state.tertiary, 21))
    state.tertiary = bxor(state.tertiary + contribution, lrotate(state.secondary, 4))
    state.quaternary = lrotate(bxor(state.quaternary, state.secondary) + state.tertiary, 30)
    return state
end

local function data_model_probe(environment, type_of, roblox_typeof, get_metatable, protected_call)
    environment = environment or getfenv(0)
    type_of = type_of or type
    roblox_typeof = roblox_typeof or typeof
    get_metatable = get_metatable or getmetatable
    protected_call = protected_call or pcall
    local data_model = environment.game
    local world = environment.workspace
    local vector_class = environment.Vector3
    local status, result = protected_call(function()
        local zero = vector_class.zero
        local valid = type_of(data_model) == "userdata"
            and roblox_typeof ~= nil and roblox_typeof(data_model) == "Instance"
            and get_metatable(data_model) == locked_metatable
            and get_metatable(world) == locked_metatable
        return valid
            and rawequal(data_model:GetService("Workspace"), world)
            and type_of(vector_class) == type_of({})
            and type_of(zero) == "vector"
            and not protected_call(data_model.GetService, data_model)
            and not protected_call(world.IsA, world)
    end)
    local identity = type_of(data_model) == "userdata" and get_metatable(data_model) == locked_metatable
    local verified = status and result == true
    local score = if identity then (0x3F11 * 0x35 - 0x23) else (0x561C9 + 0x2D)
    score += if verified then (0xAF70C + 0xE) else (0xBD0F4 - 0x51)
    return score, identity, verified
end

local function data_model_fingerprint(state, score, integrity_seed)
    local contribution = bxor(bxor(score, 0x1514E90 * 0x43 + 8) * (0x1913 * 0x4F + 0x42)
        + bxor(integrity_seed or 0, state.tertiary), 0x2848028 * 0x53 - 0x52)
    return update_state(state, contribution)
end

local function coroutine_probe()
    local thread = coroutine.create(function()
        string.gsub("a", "a", coroutine.yield)
    end)
    local resume_failed = not coroutine.resume(thread) and coroutine.status(thread) == "dead"
    pcall(coroutine.close, thread)
    local status, message = xpcall(function() error("a", 0) end, function() error("a", 0) end)
    local error_valid = message == "error in error handling" and not pcall(error)
    local storage = buffer.create(29)
    buffer.writeu32(storage, 21, 0xDA3BCD * 0x3B + 0x1D)
    local value = buffer.readu32(storage, 21)
    local buffer_valid = value == 0xB0616E * 0x49 - 2
    buffer.fill(storage, 0, 0, 29)
    local frozen = table.freeze({})
    local freeze_valid = table.isfrozen(frozen) and not pcall(function() frozen[1] = 1 end)
    local function recursion_depth()
        local count = 0
        local function recurse()
            count += 1
            string.gsub("a", "a", recurse)
        end
        pcall(string.gsub, "a", "a", recurse)
        return count
    end
    local outer_depth, inner_depth = 0, 0
    string.gsub("a", "a", function()
        outer_depth = recursion_depth()
        string.gsub("a", "a", function()
            inner_depth = recursion_depth()
            return "a"
        end)
        return "a"
    end)
    local score = if error_valid then (0x1EDD * 0x4F + 0x12) else (0x32F0 * 0x1D + 0x14)
    score += value
    score += if freeze_valid then (0x11D6 * 0x4F - 0x4A) else (0x2A31 * 0x43 - 0x3C)
    score += (outer_depth - inner_depth) * (0x337 * 0x17 - 6)
    score += if outer_depth >= 145 and outer_depth <= 205 then (0x224D * 0x35 - 0x2E) else (0x55D7 * 0x1D + 0x14)
    score += if resume_failed and not status and buffer_valid then (0x2EAB * 0x4F + 0x1B) else (0x5676 * 0x25 - 6)
    return score, {
        resume_failed = resume_failed,
        error_valid = error_valid,
        buffer_valid = buffer_valid,
        freeze_valid = freeze_valid,
        outer_depth = outer_depth,
        inner_depth = inner_depth
    }
end

local function coroutine_fingerprint(state, score, integrity_seed)
    local contribution = bxor(bxor(score, 0xCB28E4 * 0x43 - 0x20) * (0x27A6 * 0x1D - 1)
        + bxor(integrity_seed or 0, state.primary), 0x245C67F8 + 0x21)
    return update_state(state, contribution)
end

local function environment_structure_probe(environment)
    environment = environment or getfenv(0)
    local string_library = environment.string
    local debug_library = environment.debug
    local os_library = environment.os
    local table_library = environment.table
    local buffer_library = environment.buffer
    local bit_library = environment.bit32
    local metatable = getmetatable(environment)
    local is_locked = metatable == locked_metatable
    local current, first_parent, structure_valid = environment, nil, is_locked
    if not is_locked then
        local next_metatable = metatable
        for index = 1, 2 do
            if type(next_metatable) ~= "table" then break end
            if rawget(next_metatable, "__newindex") ~= nil then
                current = nil
                break
            end
            local parent = rawget(next_metatable, "__index")
            if type(parent) ~= "table" then
                current = nil
                break
            end
            if index == 1 then first_parent = parent end
            current = parent
            next_metatable = getmetatable(current)
        end
        if type(current) == "table" and (next_metatable == nil or next_metatable == locked_metatable) then
            structure_valid = true
            if next_metatable == locked_metatable then is_locked = true end
        end
    end
    local function validate_library(library, name, optional, allow_parent)
        if optional and library == nil then return true end
        if getmetatable(library) ~= nil then return false end
        if is_locked then
            return (allow_parent and first_parent ~= nil) or (type(library) == "table" and table.isfrozen(library))
        end
        if rawequal(rawget(current, name), library) then return true end
        return allow_parent and first_parent ~= nil and rawequal(rawget(first_parent, name), library)
    end
    local valid = structure_valid
        and rawequal(string.byte, string_library.byte)
        and rawequal(bit32.bxor, bit_library.bxor)
        and validate_library(bit_library, "bit32", false, false)
        and validate_library(debug_library, "debug", true, true)
    if valid then
        valid = validate_library(table_library, "table", false, false)
            and validate_library(string_library, "string", false, false)
            and rawequal(table.concat, table_library.concat)
            and validate_library(os_library, "os", true, false)
    end
    if valid then
        valid = validate_library(buffer_library, "buffer", false, false)
            and rawequal(buffer.readu8, buffer_library.readu8)
    end
    if valid and metatable ~= nil then
        for _, name in {"table", "bit32", "buffer", "debug", "string", "os"} do
            if rawget(environment, name) ~= nil then
                valid = false
                break
            end
        end
    end
    local score = if is_locked or type(current) == "table" then (0x1B5D * 0x43 - 0x24) else (0x7E61 * 31 - 0x12)
    score += if valid then (0x346B2 - 0x17) else (0xB0FD0 + 0x3A)
    score += if structure_valid then (0x56357 + 0x5E) else (0x7A797 + 0x55)
    return score, valid, structure_valid, is_locked
end

local function environment_structure_fingerprint(state, score, loader_seed)
    local contribution = bxor(bxor(score, 0x1DFEDB1 * 0x43 + 0x17) * (0x2F1 * 0x61 + 0x14)
        + bxor(loader_seed or 0, state.secondary), 0xEA2BCDC2 + 0x35)
    return update_state(state, contribution)
end

local function native_library_probe(environment)
    environment = environment or getfenv(0)
    local string_library = environment.string
    local debug_library = environment.debug
    local os_library = environment.os
    local sample = "lfas"
    local sub, gsub, find = string_library.sub, string_library.gsub, string_library.find
    local info = type(debug_library) == "table" and debug_library.info or nil
    local clock = type(os_library) == "table" and os_library.clock or nil
    local valid = true
    if debug_library ~= nil then valid = type(info) == "function" end
    if debug_library ~= nil and valid then
        local functions = {
            [1] = table.concat, [2] = bit32.rshift, [3] = rawequal,
            [4] = table.move, [5] = table.isfrozen, [6] = pcall,
            [7] = buffer.readu16, [8] = buffer.writeu32, [9] = buffer.create,
            [10] = sub, [11] = buffer.readstring, [12] = table.freeze,
            [13] = bit32.bor, [14] = tostring, [15] = gsub,
            [16] = buffer.readf64, [17] = bit32.lshift, [18] = clock,
            [19] = find, [20] = table.pack, [21] = buffer.writeu8,
            [22] = buffer.fromstring, [23] = string.byte, [24] = buffer.readu8,
            [25] = error, [26] = getmetatable, [27] = bit32.lrotate,
            [28] = rawget, [29] = bit32.bnot, [30] = buffer.copy,
            [31] = buffer.readu32, [32] = bit32.band, [33] = bit32.bxor,
            [34] = table.create, [35] = gcinfo, [36] = xpcall, [37] = buffer.fill
        }
        for index = 1, 37 do
            local fn = functions[index]
            if fn then
                local line, identity, arity, vararg, source = info(fn, "lfas")
                if not rawequal(identity, fn) or source ~= "[C]" or line ~= -1 or arity ~= 0 or not vararg then
                    valid = false
                    break
                end
            end
        end
    end
    if debug_library ~= nil and valid then
        local function fail() error(sample) end
        local _, first = pcall(fail)
        local _, second = pcall(fail)
        valid = first == second and find(tostring(first), ":(%d+)%D") ~= nil
    end
    local errors_valid = true
    local functions = {table.freeze, buffer.readstring, table.concat, buffer.readu8, bit32.bxor}
    local inputs = {false, 83, 96, 27, {}}
    local expected_names = {"freeze", "readstring", "concat", "readu8", "bxor"}
    for index = 1, 5 do
        if not functions[index] then
            errors_valid = false
            break
        end
        local status, message = pcall(functions[index], inputs[index])
        local message = if not status then tostring(message) else sample
        if status or find(message, ":(%d+)%D") ~= nil
            or find(message, expected_names[index], 1, true) == nil
            or find(message, "invalid argument #1", 1, true) == nil then
            errors_valid = false
            break
        end
    end
    local status, message = pcall(tostring)
    if valid then
        local first, second = {}, {}
        local a, first_string = pcall(tostring, first)
        local b, second_string = pcall(tostring, second)
        local c, repeated_string = pcall(tostring, first)
        if not (a and b and c and first_string ~= second_string and first_string == repeated_string) then valid = false end
    end
    local text = if not status and type(message) == type(sample) then message else sample
    local hash = 0xD035 * 0x2F + 0x12
    for index = 1, #text do
        hash = (hash * (0x585 * 31 - 0x10) + string.byte(text, index)) % 268435456
    end
    local score = if valid then (0x9CAB3 + 0x18) else (0x48FD * 0x17 + 0xB)
    score += if status then (0x247E * 0x47 + 0x2B) else (0x3301 * 0x49 + 8)
    score += if errors_valid then (0x3B08 * 0x11 + 9) else (0x6266 * 0x1D - 0xA)
    score += hash
    score += if rawequal(sample.sub, sub) then (0x2F98 * 0x29 - 0x20) else (0x7D515 - 0x29)
    score += if not rawequal(sample.gsub, gsub) then (0x3029 * 0x13 - 0xB) else (0x1A9D * 0x3B + 0x36)
    return score, valid, errors_valid, hash
end

local function native_library_fingerprint(state, score, loader_seed)
    local contribution = bxor(bxor(score, 0x37980318 - 0x52) * (0x2AAE * 0x25 - 0x1B)
        + (loader_seed or 0), 0xE3590B7F - 0x25)
    return update_state(state, contribution)
end

local function native_error_fingerprint(environment)
    environment = environment or getfenv(0)
    local success, result = pcall(tostring)
    local text = if not success and type(result) == "string" then result else "debug"
    local fingerprint = 0x403801 * 0x2B + 0x17
    for index = 1, #text do
        fingerprint = (fingerprint * (0xBB * 0x25 - 0x1A) + string.byte(text, index)) % 268435456
    end
    local debug_library = environment.debug
    local info = type(debug_library) == "table" and debug_library.info or nil
    local valid = not success and (debug_library == nil or (info ~= nil and rawequal(info(pcall, "s"), "[C]")))
    return bxor(fingerprint, if valid then (0x9C49C758 - 0x47) else (0x377FA0D * 31 + 0xC)), valid
end

local function hash_string(value, initial, multiplier)
    for index = 1, #value do
        initial = (initial * multiplier + string.byte(value, index)) % 268435456
    end
    return initial
end

local function metadata_fingerprint(environment, first, second, third, parameters)
    local debug_library = environment.debug
    local info = debug_library and debug_library.info
    local type_hash, source_hash, arity_hash = parameters[1], parameters[2], parameters[3]
    local values = {[1] = first, [2] = second, [3] = third}
    for index = 1, 3 do
        local value = values[index]
        local value_type = type(value)
        type_hash = hash_string(value_type, type_hash, parameters[4])
        local source, arity, vararg
        if info and value_type == "function" then
            if parameters[7] then
                arity, vararg, source = info(value, "as")
            else
                source, arity, vararg = info(value, "sa")
            end
        end
        if source then
            source_hash = hash_string(source, source_hash, parameters[5])
            arity_hash = (arity_hash * parameters[6] + (arity or 99) + parameters[8]) % 268435456
            arity_hash = (arity_hash * parameters[6] + (if vararg then parameters[9] else parameters[10])) % 268435456
        end
    end
    return bxor(type_hash, source_hash, if info then parameters[11] else parameters[2],
        arity_hash, if info then parameters[12] else parameters[3], parameters[13])
end

local function native_metadata_probe(environment)
    environment = environment or getfenv(0)
    local buffer_metadata = metadata_fingerprint(environment, buffer.create, buffer.readu32, setmetatable, {
        0x31D1D2, 0xB00CA, 0x82357E, 0x3CF1ED, 0x4EF983, 0x2264C7, false,
        0x2C, 0x73, 0x1A4, 0x1B3B24B, 0x12BC0C3, 0x359DD4D
    })
    local execution_metadata = metadata_fingerprint(environment, bit32.bxor, pcall, os.clock, {
        0x7C3D04, 0x1E2C76, 0x6FDB1B, 0xCCD509, 0x1773F05, 0x474EFB, true,
        0x18, 0x8E, 0x1A7, 0xBE188F7, 0x9D0D0E5, 0x527CAF7
    })
    local library_metadata = metadata_fingerprint(environment, type, buffer.fromstring, rawset, {
        0xE06CE5, 0x4A166F, 0x5A6E15, 0x1759CB7, 0x1BCA219, 0x1D83543, true,
        0x3F, 0x50, 0x195, 0x82367D8, 0x19528AC, 0xA6DBF62
    })
    return bxor(buffer_metadata, execution_metadata, library_metadata), buffer_metadata, execution_metadata, library_metadata
end

local function run_roblox_checks(loader_seed, integrity_seed, environment)
    assert(type(loader_seed) == "number" and type(integrity_seed) == "number", "Original loader and integrity seeds are required for an exact mixed fingerprint")
    environment = environment or getfenv(0)
    local state = initial_state()
    local native_score, native_valid, native_errors_valid = native_library_probe(environment)
    native_library_fingerprint(state, native_score, loader_seed)
    local coroutine_score, coroutine_observations = coroutine_probe()
    coroutine_fingerprint(state, coroutine_score, integrity_seed)
    local environment_score, environment_valid, structure_valid = environment_structure_probe(environment)
    environment_structure_fingerprint(state, environment_score, loader_seed)
    local model_score, model_identity, model_valid = data_model_probe(environment)
    data_model_fingerprint(state, model_score, integrity_seed)
    return state, {
        native_score = native_score,
        native_valid = native_valid,
        native_errors_valid = native_errors_valid,
        coroutine_score = coroutine_score,
        coroutine_observations = coroutine_observations,
        environment_score = environment_score,
        environment_valid = environment_valid,
        structure_valid = structure_valid,
        data_model_score = model_score,
        data_model_identity = model_identity,
        data_model_valid = model_valid
    }
end

local reference_paths = table.freeze({
    table.freeze({"math", "cosh"}),
    table.freeze({"buffer", "fill"}),
    table.freeze({"bit32", "bxor"}),
    table.freeze({"buffer", "writei8"}),
    table.freeze({"math", "sqrt"}),
    table.freeze({"buffer", "readi32"}),
    table.freeze({"math", "min"}),
    table.freeze({"coroutine", "resume"}),
    table.freeze({"os", "clock"}),
    table.freeze({"table", "create"})
})

local captured_byte = string.byte

local native_references = table.freeze({
    math.cosh, buffer.fill, bit32.bxor, buffer.writei8, math.sqrt,
    buffer.readi32, math.min, coroutine.resume, os.clock, table.create
})

local function resolve_environment_reference(environment, index)
    local path = reference_paths[index]
    local library = environment[path[1]]
    return if type(library) == "table" then rawget(library, path[2]) else nil
end

local function capture_environment_references(environment)
    environment = environment or getfenv(0)
    local references, mismatches = {}, {}
    for index = 1, 10 do
        local value = resolve_environment_reference(environment, index)
        references[index] = value
        local expected = native_references[index]
        if expected ~= nil and not rawequal(value, expected) then
            mismatches[#mismatches + 1] = index
        end
    end
    local snapshot = table.freeze({
        environment = environment,
        metatable = getmetatable(environment),
        references = references,
        initial_matches = #mismatches == 0
    })
    return snapshot, mismatches
end

local function check_environment_reference(snapshot, index, current_byte, captured_byte)
    local value = resolve_environment_reference(snapshot.environment, index)
    return getmetatable(snapshot) == nil
        and rawequal(value, snapshot.references[index])
        and rawequal(current_byte, captured_byte)
        and rawequal(getmetatable(snapshot.environment), snapshot.metatable)
        and snapshot.initial_matches
end

local function environment_reference_report(snapshot)
    local observations = {}
    for index = 1, 10 do
        observations[index] = {
            name = reference_paths[index][1] .. "." .. reference_paths[index][2],
            unchanged = check_environment_reference(snapshot, index, snapshot.environment.string.byte, captured_byte)
        }
    end
    return observations
end

return {
    capture_environment_references = capture_environment_references,
    check_environment_reference = check_environment_reference,
    environment_reference_report = environment_reference_report,
    native_error_fingerprint = native_error_fingerprint,
    native_metadata_probe = native_metadata_probe,
    run_roblox_checks = run_roblox_checks,
    initial_state = initial_state,
    update_state = update_state,
    data_model_probe = data_model_probe,
    data_model_fingerprint = data_model_fingerprint,
    coroutine_probe = coroutine_probe,
    coroutine_fingerprint = coroutine_fingerprint,
    environment_structure_probe = environment_structure_probe,
    environment_structure_fingerprint = environment_structure_fingerprint,
    native_library_probe = native_library_probe,
    native_library_fingerprint = native_library_fingerprint
}
