local function capture_runtime_references(environment)
    local data_model = environment.Game
    return {
        environment = environment,
        data_model = data_model,
        get_jobs_info = data_model.GetJobsInfo,
        protected_call = environment.pcall,
        set_environment = environment.setfenv,
        restore_function = environment.restorefunction,
        is_function_hooked = environment.isfunctionhooked,
        debug_info = environment.debug.info,
        load_string = environment.loadstring,
        require_function = environment.require,
        table_concat = environment.table.concat,
        table_pack = environment.table.pack,
        string_find = environment.string.find,
        executor_query = environment.getexecutor or environment.identifyexecutor,
        executor_flag = false,
    }
end

local function read_runtime_offsets(udim_from_offset)
    local first_offset = udim_from_offset(225, 1).Y.Offset
    local second_offset = udim_from_offset(7, 16777215).Y.Offset
    return first_offset, second_offset
end

local function environment_index_is_invalid(environment, executor_flag)
    return type(getmetatable(environment).__index) ~= "table" and not executor_flag
end

local function scan_environment_reassignment(references)
    local environment = references.environment
    local assignment_succeeded, assignment_result
    for _, value in environment do
        if type(value) == "table" or type(value) == "function" then
            assignment_succeeded, assignment_result = references.protected_call(references.set_environment, value, environment)
            if assignment_succeeded then
                break
            end
        end
    end
    return assignment_succeeded, assignment_result
end

local function compiled_line_is_invalid(load_string)
    return load_string("\n\nreturn debug.info(1, `l`)")() ~= 3
end

local function source_line_is_invalid(source_line)
    return source_line >= 8
end

local function executor_name_matches(string_find, executor_name)
    return string_find(executor_name, "Volt") or string_find(executor_name, "Potassium")
end

local function query_executor(references)
    return references.protected_call(references.executor_query)
end

local function executor_query_failed(query_succeeded, executor_name)
    if not query_succeeded or not executor_name then
        return true
    end
end

local function data_model_name_is_invalid(data_model)
    return tostring(data_model) ~= "Ugc"
end

local function require_source_is_invalid(references)
    return references.debug_info(references.require_function, "s") ~= "[C]" and not references.executor_flag
end

local function loadstring_source_is_invalid(references)
    return references.debug_info(references.load_string, "s") ~= "[C]" and not references.executor_flag
end

local function read_marshalled_job_is_missing(references)
    if references.executor_flag then
        return false
    end
    for _, job_entry in references.get_jobs_info(references.data_model) do
        if job_entry[1] == "Read Marshalled" then
            return false
        end
    end
    return true
end

local function try_restore_concat(references)
    if references.restore_function then
        local restoration_succeeded = references.protected_call(references.restore_function, references.table_concat)
        return restoration_succeeded
    end
end

local function concat_restoration_is_invalid(restoration_succeeded, executor_flag)
    return restoration_succeeded and not executor_flag
end

local function concat_is_hooked(references)
    return references.is_function_hooked and references.is_function_hooked(references.table_concat)
end

local function try_restore_pack(references)
    if references.restore_function then
        local restoration_succeeded = references.protected_call(references.restore_function, references.table_pack)
        return restoration_succeeded
    end
end

local function pack_restoration_or_hook_is_invalid(references, restoration_succeeded)
    return (restoration_succeeded and not references.executor_flag) or (if references.is_function_hooked then references.is_function_hooked(references.table_pack) else references.is_function_hooked)
end

local function try_restore_loadstring(references)
    if references.restore_function then
        references.protected_call(references.restore_function, references.load_string)
    end
end

local function hex_literal_is_invalid(references)
    local compilation_succeeded, compiled_function = references.protected_call(references.load_string, "return 0xffffffffffffffffffffffffffffffffffffffffffffff == 2 ^ 64")
    if not (compilation_succeeded and compiled_function()) then
        return true
    end
end

return {
    capture_runtime_references = capture_runtime_references,
    read_runtime_offsets = read_runtime_offsets,
    environment_index_is_invalid = environment_index_is_invalid,
    scan_environment_reassignment = scan_environment_reassignment,
    compiled_line_is_invalid = compiled_line_is_invalid,
    source_line_is_invalid = source_line_is_invalid,
    executor_name_matches = executor_name_matches,
    query_executor = query_executor,
    executor_query_failed = executor_query_failed,
    data_model_name_is_invalid = data_model_name_is_invalid,
    require_source_is_invalid = require_source_is_invalid,
    loadstring_source_is_invalid = loadstring_source_is_invalid,
    read_marshalled_job_is_missing = read_marshalled_job_is_missing,
    try_restore_concat = try_restore_concat,
    concat_restoration_is_invalid = concat_restoration_is_invalid,
    concat_is_hooked = concat_is_hooked,
    try_restore_pack = try_restore_pack,
    pack_restoration_or_hook_is_invalid = pack_restoration_or_hook_is_invalid,
    try_restore_loadstring = try_restore_loadstring,
    hex_literal_is_invalid = hex_literal_is_invalid,
}
