local AntiTamper = {}

local MOD31 = 2147483647
local EXPECTED_HOST_FINGERPRINT = 318756457 -- 0x12FFD669

local function protected_call(fn, ...)
    if type(fn) ~= "function" then
        return false, "not a function"
    end
    return pcall(fn, ...)
end

local function append(report, id, suspicious, detail, original_reaction)
    report.checks[#report.checks + 1] = {
        id = id,
        suspicious = suspicious == true,
        detail = detail,
        original_reaction = original_reaction,
    }

    if suspicious then
        report.tampered = true
        report.findings[#report.findings + 1] = id
    end
end

local function resolve_environment(explicit)
    if type(explicit) == "table" then
        return explicit
    end

    if type(getfenv) == "function" then
        local ok, env = pcall(getfenv, 0)
        if ok and type(env) == "table" then
            return env
        end

        ok, env = pcall(getfenv)
        if ok and type(env) == "table" then
            return env
        end
    end

    return _G or {}
end

local function lookup(env, name)
    if type(env) == "table" then
        local ok, value = pcall(rawget, env, name)
        if ok and value ~= nil then
            return value
        end

        value = env[name]
        if value ~= nil then
            return value
        end
    end

    if type(_G) == "table" then
        return rawget(_G, name)
    end

    return nil
end

local function source_kind(debug_table, fn)
    if type(debug_table) ~= "table" or type(fn) ~= "function" then
        return nil, nil
    end

    local getinfo = debug_table.getinfo
    if type(getinfo) == "function" then
        local ok, info = pcall(getinfo, fn, "S")
        if not ok or type(info) ~= "table" then
            ok, info = pcall(getinfo, fn)
        end
        if ok and type(info) == "table" then
            return info.what, info.source or info.short_src
        end
    end

    local info = debug_table.info
    if type(info) == "function" then
        local ok, source = pcall(info, fn, "s")
        if ok then
            return source == "[C]" and "C" or nil, source
        end
    end

    return nil, nil
end

local function is_native_c_function(debug_table, fn)
    local what, source = source_kind(debug_table, fn)
    return what == "C" or source == "[C]", what, source
end

local function compute_host_fingerprint(env)
    local game_object = lookup(env, "game")
    local Instance = lookup(env, "Instance")
    local Vector3int16 = lookup(env, "Vector3int16")

    local game_class_length = 0
    if game_object ~= nil and type(game_object.ClassName) == "string" then
        game_class_length = #game_object.ClassName
    end

    local folder_measure = 0
    if Instance ~= nil and type(Instance.new) == "function" then
        local ok, folder = pcall(Instance.new, "Folder")
        if ok and folder ~= nil then
            if type(folder.ClassName) == "string" then
                folder_measure = folder_measure + (#folder.ClassName * 19)
            end
            if type(folder.Name) == "string" then
                folder_measure = folder_measure + (#folder.Name * 7)
            end
            if type(folder.Destroy) == "function" then
                pcall(folder.Destroy, folder)
            end
        end
    end

    local players_class_length = 0
    if game_object ~= nil and type(game_object.GetService) == "function" then
        local ok, players = pcall(game_object.GetService, game_object, "Players")
        if ok and players ~= nil and type(players.ClassName) == "string" then
            players_class_length = #players.ClassName
        end
    end

    local vector_measure = 0
    if Vector3int16 ~= nil and type(Vector3int16.new) == "function" then
        local ok, vector = pcall(Vector3int16.new, 1, 2, 3)
        if ok and vector ~= nil then
            local x = tonumber(vector.X) or 0
            local y = tonumber(vector.Y) or 0
            local z = tonumber(vector.Z) or 0
            vector_measure = (x * 75 + y * 229 + z * 230) % MOD31
            vector_measure = ((vector_measure * 229) + 59244) % MOD31
            if vector_measure == 0 then
                vector_measure = 1
            end
        end
    end

    local hash = 0
    hash = (hash * 141 + game_class_length + 38) % MOD31
    hash = (hash * 174 + folder_measure + 45) % MOD31
    hash = (hash * 190 + players_class_length + 68) % MOD31
    hash = (hash * 200 + vector_measure + 61) % MOD31

    return hash, {
        game_class_length = game_class_length,
        folder_measure = folder_measure,
        players_class_length = players_class_length,
        vector_measure = vector_measure,
    }
end

local function test_debug_contract(report, env, debug_table, rawget_fn)
    local debug_info = type(debug_table) == "table" and debug_table.info or nil
    local traceback = type(debug_table) == "table" and debug_table.traceback or nil
    local string_match = string and string.match or nil

    append(
        report,
        "debug-table-shape",
        type(debug_table) ~= "table",
        "debug must be a table",
        "increment tamper counter and perturb decoder state"
    )
    append(
        report,
        "debug-info-type",
        debug_info ~= nil and type(debug_info) ~= "function",
        "debug.info must be a function when present",
        "increment tamper counter"
    )
    append(
        report,
        "debug-traceback-type",
        traceback ~= nil and type(traceback) ~= "function",
        "debug.traceback must be a function when present",
        "increment tamper counter"
    )

    if type(rawget_fn) == "function" then
        local ok, err = pcall(rawget_fn)
        local malformed = ok or type(err) ~= "string"
        append(
            report,
            "rawget-error-contract",
            malformed,
            ok and "rawget() unexpectedly succeeded" or "rawget() did not return a normal string error",
            "increment tamper counter"
        )

        if type(err) == "string" and type(string_match) == "function" then
            local has_line_prefix = string_match(err, "^[^:]+:%d+:") ~= nil
            local has_argument_text = string_match(err, "missing argument") ~= nil
                or string_match(err, "bad argument") ~= nil
            append(
                report,
                "rawget-error-shape",
                has_line_prefix or not has_argument_text,
                "expected an unprefixed native bad/missing-argument error",
                "raise hard debug-mismatch score"
            )
        end
    end

    if type(debug_info) ~= "function" or type(string_match) ~= "function" then
        return
    end

    local function expect_c_source(id, fn)
        if type(fn) ~= "function" then
            append(report, id, true, "function is missing", "raise debug-mismatch score")
            return
        end
        local ok, source = pcall(debug_info, fn, "s")
        append(
            report,
            id,
            not ok or source ~= "[C]",
            "debug.info(fn, 's') returned " .. tostring(source),
            "raise debug-mismatch score"
        )
    end

    expect_c_source("debug-info-native-source", debug_info)
    expect_c_source("traceback-native-source", traceback)
    expect_c_source("pcall-native-source", pcall)
    expect_c_source("string-match-native-source", string_match)

    local dummy = function()
        return 1
    end
    local ok, line = pcall(debug_info, dummy, "l")
    append(
        report,
        "debug-line-number-contract",
        not ok or type(line) ~= "number",
        "debug.info(Lua closure, 'l') must return a number",
        "raise soft debug-mismatch score"
    )

    local regex_cases = {
        { "regex-line-capture", "4lu3o:499:0nslvl", "^[^:]+:(%d+):", "499" },
        { "regex-negative-line", "6tj9w:-37:0nslvl", ".*:%s*(%-%d+):%s", "-37" },
        { "regex-tail-capture", "nh96x:0nslvl", "^[^:]+:([a-z0-9]+)$", "0nslvl" },
        { "regex-no-match", "nh96x:0nslvl", "^__no_match__$", nil },
    }

    for _, case in ipairs(regex_cases) do
        local regex_ok, result = pcall(string_match, case[2], case[3])
        append(
            report,
            case[1],
            not regex_ok or result ~= case[4],
            "match result=" .. tostring(result) .. ", expected=" .. tostring(case[4]),
            "raise hard debug-mismatch score"
        )
    end

    -- The original compares traceback line count with the number of stack levels
    -- that debug.info can inspect. A hook that fabricates extra frames or exposes
    -- too many levels changes this relationship.
    if type(traceback) == "function" then
        local trace_ok, trace = pcall(traceback)
        if trace_ok and type(trace) == "string" then
            local newline_count = 1
            for index = 1, #trace do
                if string.byte(trace, index) == 10 then
                    newline_count = newline_count + 1
                end
            end

            local expected_max_depth = newline_count + 5
            local visible_depth = 0
            for level = 1, 24 do
                local level_ok, source = pcall(debug_info, level, "s")
                if not level_ok or source == nil then
                    break
                end
                visible_depth = visible_depth + 1
            end

            append(
                report,
                "traceback-stack-depth",
                visible_depth > expected_max_depth,
                "visible_depth=" .. tostring(visible_depth)
                    .. ", traceback_bound=" .. tostring(expected_max_depth),
                "raise hard stack-spoof score"
            )
        end
    end

    -- Faithful lift of the wrapper's three-context stack-source probe. It runs
    -- the same callback directly, through three nested Lua calls, and through a
    -- coroutine. The original counts repeated '[C]' results at levels
    -- 3, 4, 13, 8, and 11.
    local level_hits = { [3] = 0, [4] = 0, [13] = 0, [8] = 0, [11] = 0 }
    local secondary_hits = 0

    local function inspect_levels()
        local values = {}
        for _, level in ipairs({ 3, 4, 13, 8, 11 }) do
            local level_ok, source = pcall(debug_info, level, "s")
            values[level] = level_ok and source or nil
            if level_ok and source == "[C]" then
                level_hits[level] = level_hits[level] + 1
            end
        end

        if values[11] ~= nil then
            for _, level in ipairs({ 4, 13, 8 }) do
                if values[level] == "[C]" then
                    secondary_hits = secondary_hits + 1
                end
            end
        end
    end

    local function direct(callback)
        callback()
    end

    local function nested(callback)
        local function level_one()
            local function level_two()
                local function level_three()
                    callback()
                end
                level_three()
            end
            level_two()
        end
        level_one()
    end

    local function coroutine_context(callback)
        local coroutine_table = lookup(env, "coroutine") or coroutine
        local create = coroutine_table and coroutine_table.create
        local resume = coroutine_table and coroutine_table.resume
        if type(create) == "function" and type(resume) == "function" then
            local thread = create(callback)
            resume(thread)
        else
            callback()
        end
    end

    direct(inspect_levels)
    nested(inspect_levels)
    coroutine_context(inspect_levels)

    local repeated_c_levels = 0
    for _, level in ipairs({ 3, 4, 13, 8, 11 }) do
        if level_hits[level] >= 2 then
            repeated_c_levels = repeated_c_levels + 1
        end
    end

    append(
        report,
        "stack-source-consistency",
        repeated_c_levels >= 1 or secondary_hits >= 2,
        "repeated_c_levels=" .. tostring(repeated_c_levels)
            .. ", secondary_hits=" .. tostring(secondary_hits),
        "raise hard/soft stack-spoof score and perturb decoder state"
    )
end

local function test_native_functions(report, env, debug_table, options)
    local string_dump = string and string.dump or nil
    local string_byte = string and string.byte or nil
    local rawget_fn = lookup(env, "rawget") or rawget
    local load_fn = lookup(env, "load") or load
    local loadstring_fn = lookup(env, "loadstring")
    local getfenv_fn = lookup(env, "getfenv")
    local setfenv_fn = lookup(env, "setfenv")

    append(
        report,
        "string-dump-present",
        type(string_dump) ~= "function",
        "string.dump must exist",
        "set tamper flag"
    )

    if type(string_dump) == "function" then
        local ok = pcall(string_dump, function()
            return 1
        end)
        append(
            report,
            "lua-closure-dumpable",
            not ok,
            "string.dump must accept a Lua closure",
            "set tamper flag"
        )

        local c_candidates = {
            { "string-dump-rejects-debug-getinfo", type(debug_table) == "table" and debug_table.getinfo or nil },
            { "string-dump-rejects-debug-info", type(debug_table) == "table" and debug_table.info or nil },
            { "string-dump-rejects-debug-getupvalue", type(debug_table) == "table" and debug_table.getupvalue or nil },
        }
        for _, item in ipairs(c_candidates) do
            if type(item[2]) == "function" then
                local dumped = pcall(string_dump, item[2])
                append(
                    report,
                    item[1],
                    dumped,
                    dumped and "native/debug function was unexpectedly dumpable" or "dump rejected as expected",
                    "set tamper flag"
                )
            end
        end
    end

    local native_candidates = {
        { "native-string-dump", string_dump },
        { "native-rawget", rawget_fn },
        { "native-pcall", pcall },
        { "native-string-byte", string_byte },
        { "native-setfenv", setfenv_fn },
        { "native-getfenv", getfenv_fn },
        { "native-loadstring", loadstring_fn },
        { "native-load", load_fn },
    }

    for _, item in ipairs(native_candidates) do
        local id, fn = item[1], item[2]
        if fn ~= nil then
            local native, what, source = is_native_c_function(debug_table, fn)
            append(
                report,
                id,
                not native,
                "what=" .. tostring(what) .. ", source=" .. tostring(source),
                "weighted key poison; core decoder disabled for severe failures"
            )
        end
    end

    -- The original actively called setfenv(C_function, {}). That should fail.
    -- It is potentially invasive if the runtime has a nonstandard implementation,
    -- so the extracted detector only performs it when explicitly requested.
    if options.exact_active_probes and type(setfenv_fn) == "function" then
        local weighted = {
            { "setfenv-setfenv", setfenv_fn, 92821 },
            { "setfenv-getfenv", getfenv_fn, 173347 },
            { "setfenv-loadstring", loadstring_fn, 286049 },
            { "setfenv-load", load_fn, 421861 },
        }

        for _, item in ipairs(weighted) do
            local id, fn, weight = item[1], item[2], item[3]
            if type(fn) == "function" or type(fn) == "table" then
                local ok = pcall(setfenv_fn, fn, {})
                append(
                    report,
                    id,
                    ok,
                    "setfenv unexpectedly accepted protected object; weight=" .. tostring(weight),
                    "add weighted poison and set string decoder to false"
                )
            end
        end
    end
end

function AntiTamper.scan(options)
    options = options or {}
    local env = resolve_environment(options.environment)
    local report = {
        tampered = false,
        findings = {},
        checks = {},
        constants = {
            expected_host_fingerprint = EXPECTED_HOST_FINGERPRINT,
            expected_game_class = "DataModel",
            expected_folder_class = "Folder",
            expected_players_class = "Players",
        },
    }

    local fingerprint, components = compute_host_fingerprint(env)
    report.host_fingerprint = fingerprint
    report.host_components = components
    append(
        report,
        "roblox-host-fingerprint",
        fingerprint ~= EXPECTED_HOST_FINGERPRINT,
        string.format("actual=%d expected=%d", fingerprint, EXPECTED_HOST_FINGERPRINT),
        "perturb string/decryption state before any protected constants are decoded"
    )

    local Instance = lookup(env, "Instance")
    local game_object = lookup(env, "game")
    local getfenv_fn = lookup(env, "getfenv")
    local rawget_fn = lookup(env, "rawget") or rawget
    local debug_table = lookup(env, "debug") or debug

    local instance_new_ok = Instance ~= nil and type(Instance.new) == "function"
    append(
        report,
        "instance-new-shape",
        not instance_new_ok,
        "Instance.new must be a function",
        "increment environment mismatch count"
    )

    append(
        report,
        "game-object-shape",
        game_object == nil or type(game_object) == "table",
        "game must exist and must not be an ordinary table",
        "increment environment mismatch count"
    )

    local env0 = nil
    if type(getfenv_fn) == "function" then
        local ok, value = pcall(getfenv_fn, 0)
        if ok then
            env0 = value
        end
    end
    append(
        report,
        "environment-identity",
        type(getfenv_fn) ~= "function" or type(env0) ~= "table" or (_G ~= nil and env0 == _G),
        "expected getfenv(0) to be a table distinct from _G",
        "increment environment mismatch count"
    )

    if game_object ~= nil and type(game_object.GetService) == "function" then
        local ok, players = pcall(game_object.GetService, game_object, "Players")
        append(
            report,
            "getservice-result-type",
            not ok or players == nil or type(players) ~= type(game_object),
            "game:GetService('Players') must return the same host object type as game",
            "perturb decoder state"
        )
    end

    test_debug_contract(report, env, debug_table, rawget_fn)
    test_native_functions(report, env, debug_table, options)

    report.original_tamper_bit = report.tampered and 1 or 0
    return report
end

AntiTamper.EXPECTED_HOST_FINGERPRINT = EXPECTED_HOST_FINGERPRINT

return AntiTamper