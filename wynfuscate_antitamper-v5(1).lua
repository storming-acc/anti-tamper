local audit = {}
local mod31 = 2147483647
local initial_env = getfenv(0)
local captured = {
    pcall = pcall, xpcall = xpcall, rawget = rawget, rawset = rawset,
    getfenv = getfenv, setfenv = setfenv, type = type,
    string_byte = string.byte, string_match = string.match,
    string_format = string.format, string_dump = string.dump,
    debug_info = debug and debug.info,
    debug_traceback = debug and debug.traceback,
    debug_get_info = debug and debug.getinfo,
    debug_get_upvalue = debug and debug.getupvalue,
}

local function lookup(env, key)
    if type(env) ~= "table" then return nil end
    local value = rawget(env, key)
    if value ~= nil then return value end
    return env[key]
end

local function global(key)
    local value = lookup(getfenv(0), key)
    if value ~= nil then return value end
    return lookup(initial_env, key)
end

local function flag(report, name, detail)
    report.findings[#report.findings + 1] = {check = name, detail = detail}
end

local function count_lines(text)
    if type(text) ~= "string" then return nil end
    local count = 1
    for i = 1, #text do
        if string.byte(text, i) == 10 then count += 1 end
    end
    return count
end

local function colon_field(text)
    for i = 1, #text do
        if string.byte(text, i) == 58 then
            for j = i + 1, #text do
                if string.byte(text, j) == 58 then
                    return string.sub(text, i + 1, j - 1)
                end
            end
        end
    end
    return nil
end

function audit.roblox_fingerprint(report)
    local fingerprint = 0
    local game_object = global("game")
    local instance = global("Instance")
    local vector = global("Vector3int16")
    local game_class = game_object and game_object.ClassName
    fingerprint = (fingerprint * 159 + (type(game_class) == "string" and #game_class or 0) + 23) % mod31
    local folder_signature = 0
    if instance and type(instance.new) == "function" then
        local ok, folder = pcall(instance.new, "Folder")
        if ok and folder then
            if type(folder.ClassName) == "string" then folder_signature += #folder.ClassName * 19 end
            if type(folder.Name) == "string" then folder_signature += #folder.Name * 7 end
            pcall(function() folder:Destroy() end)
        end
    end
    fingerprint = (fingerprint * 174 + folder_signature + 54) % mod31
    local players_length = 0
    if game_object and type(game_object.GetService) == "function" then
        local ok, players = pcall(function() return game_object:GetService("Players") end)
        if ok and players and type(players.ClassName) == "string" then players_length = #players.ClassName end
    end
    fingerprint = (fingerprint * 202 + players_length + 68) % mod31
    local vector_signature = 0
    local ok, v = pcall(function() return vector and vector.new and vector.new(1, 2, 3) end)
    if ok and v then vector_signature = v.X * 31 + v.Y * 17 + v.Z * 13 end
    fingerprint = (fingerprint * 227 + vector_signature + 59) % mod31
    report.outer_fingerprint = fingerprint
    if fingerprint ~= 264961600 then flag(report, "Roblox fingerprint", fingerprint) end
end

function audit.environment(report)
    local env = getfenv(0)
    local valid_game = game ~= nil and type(game) ~= "table"
    local valid_instance = Instance ~= nil and type(Instance.new) == "function"
    local valid_env = type(env) == "table" and (_G == nil or env ~= _G)
    local signature = 0
    signature = (signature * 131 + (valid_game and 43 or 61)) % mod31
    signature = (signature * 131 + (valid_instance and 97 or 101)) % mod31
    signature = (signature * 131 + (valid_env and 17 or 29)) % mod31
    if not valid_game then flag(report, "game type", type(game)) end
    if not valid_instance then flag(report, "Instance.new type") end
    if not valid_env then flag(report, "getfenv(0) shape") end
    if valid_game and valid_instance and valid_env then
        local valid_players = false
        if type(game.GetService) == "function" then
            local ok, players = pcall(game.GetService, game, "Players")
            valid_players = ok and players ~= nil and type(players) == type(game)
        end
        signature = (signature * 131 + (valid_players and 11 or 19)) % mod31
        if not valid_players then flag(report, "Players service type") end
    end
    report.environment_signature = signature
    if debug and debug.info and type(debug.info) ~= "function" then flag(report, "debug.info type") end
    if debug and debug.traceback and type(debug.traceback) ~= "function" then flag(report, "debug.traceback type") end
    if getfenv and type(getfenv) ~= "function" then flag(report, "getfenv type") end
    local ok, err = pcall(rawget)
    if ok or type(err) ~= "string" or string.match(err, "^[^:]+:%d+:") then
        flag(report, "rawget error shape", err)
    end
    local mt = _G and getmetatable(_G)
    if mt and (lookup(mt, "__index") or lookup(mt, "__newindex")) then
        flag(report, "_G metatable index/newindex")
    end
    if getfenv and setfenv then
        local fn = function() end
        local new_env = {}
        setfenv(fn, new_env)
        if getfenv(fn) ~= new_env then flag(report, "setfenv/getfenv round trip") end
    end
end

local function native_what(getinfo, fn)
    local info = getinfo(fn, "S")
    local what = type(info) == "table" and info.what or nil
    if not what or what == "" then
        info = getinfo(fn)
        what = type(info) == "table" and info.what or nil
    end
    return what
end

function audit.native_functions(report)
    local lib = global("debug") or {}
    local dump = string.dump
    local info = lib.info
    local getinfo = lib.getinfo
    local getupvalue = lib.getupvalue
    local dump_supports_lua = false
    if dump then
        dump_supports_lua = pcall(dump, function() return 1 end)
        if not dump_supports_lua then flag(report, "string.dump Lua closure") end
    end
    local info_validated, getinfo_validated = false, false
    if dump_supports_lua then
        if getinfo then
            getinfo_validated = not pcall(dump, getinfo)
            if not getinfo_validated then flag(report, "debug.getinfo dumpable") end
        end
        if info then
            info_validated = not pcall(dump, info)
            if not info_validated then flag(report, "debug.info dumpable") end
        end
        if getupvalue and pcall(dump, getupvalue) then flag(report, "debug.getupvalue dumpable") end
        if getinfo then
            local what = native_what(getinfo, dump)
            if what and what ~= "C" then flag(report, "string.dump native metadata", what) end
        end
    end
    for name, fn in pairs({rawget = rawget, pcall = pcall, string_byte = string.byte}) do
        local validated = false
        if getinfo_validated then
            local what = native_what(getinfo, fn)
            if what and what ~= "C" then flag(report, name .. " native metadata", what)
            elseif what then validated = true end
        end
        if info_validated and (name ~= "string_byte" or not validated) then
            local source = info(fn, "s")
            if source and source ~= "[C]" then flag(report, name .. " native source", source)
            elseif source then validated = true end
        end
        if name ~= "rawget" and not validated and dump_supports_lua and pcall(dump, fn) then
            flag(report, name .. " dumpable")
        end
    end
    if getupvalue and getfenv then
        local ok, name = pcall(function() return getupvalue(getfenv, 1) end)
        if ok and name ~= nil and #name > 0 then flag(report, "getfenv named upvalue", name) end
    end
    if setfenv then
        local source
        if getinfo then
            local ok, value = pcall(native_what, getinfo, setfenv)
            if ok then source = value end
        end
        if (not source or source == "") and info then source = info(setfenv, "s") end
        if source and source ~= "C" and source ~= "[C]" then flag(report, "setfenv native source", source) end
    end

    for name, fn in pairs({pcall = pcall, xpcall = xpcall, rawget = rawget,
        rawset = rawset, string_match = string.match, string_format = string.format,
        string_dump = dump}) do
        if dump and pcall(dump, fn) then
            flag(report, name .. " inner dumpability")
        else
            if getupvalue then
                local ok, value = pcall(function() return getupvalue(fn, 1) end)
                if ok and value ~= nil and #value > 0 then flag(report, name .. " named upvalue", value) end
            end
            if getinfo then
                local ok, value = pcall(native_what, getinfo, fn)
                if ok and value and value ~= "C" and value ~= "[C]" and value ~= "" then
                    flag(report, name .. " inner native metadata", value)
                end
            end
            if info then
                local source = info(fn, "s")
                if source and source ~= "[C]" then flag(report, name .. " inner native source", source) end
            end
        end
    end
end

function audit.debug_and_patterns(report)
    local hard, soft, passed = 0, 0, 0
    local forced = false
    local info = debug and debug.info
    local traceback = debug and debug.traceback
    local match = string.match
    local allowed_depth = 11
    if info and traceback and match then
        for _, fn in ipairs({info, traceback, pcall, match}) do
            local ok, result = pcall(function() return info(fn, "s") end)
            if ok and result == "[C]" then passed += 1 else hard += 1 end
        end
        local ok, line = pcall(function() return info(function() return 1 end, "l") end)
        if ok and type(line) == "number" then passed += 1 else soft += 1 end
        local success, err = pcall(rawget)
        if success or type(err) ~= "string" then
            hard += 1
        else
            if match(err, "^[^:]+:%d+:") then hard += 1 end
            if match(err, "missing argument") or match(err, "bad argument") then passed += 1 else hard += 1 end
        end
        local tests = {
            {"3jgmn:810:wbb49c", "^[^:]+:(%d+):", "810"},
            {"jfv38:-37:wbb49c", ".*:%s*(%-%d+):%s", "-37"},
            {"5yriq:wbb49c", "^[^:]+:([a-z0-9]+)$", "wbb49c"},
            {"5yriq:wbb49c", "^__no_match__$", nil},
        }
        for _, test in ipairs(tests) do
            local match_ok, result = pcall(function() return match(test[1], test[2]) end)
            if match_ok and result == test[3] then passed += 1 else hard += 1 end
        end
        if colon_field("3jgmn:810:wbb49c") == "810" then passed += 1 else hard += 1; forced = true end
        if passed >= 5 then
            local stack_ok, source = pcall(function() return info(4, "s") end)
            if stack_ok and source == "[C]" then hard += 1; forced = true
            elseif stack_ok and source ~= nil then soft += 1 end
        end
        local trace_ok, trace = pcall(traceback)
        if trace_ok and type(trace) == "string" then allowed_depth = count_lines(trace) + 5 end
        local depth_ok, depth = pcall(function()
            local count = 0
            for level = 1, 24 do
                local frame_ok, source = pcall(function() return info(level, "s") end)
                if not frame_ok or source == nil then break end
                count += 1
            end
            return count
        end)
        if depth_ok and type(depth) == "number" and depth > allowed_depth then hard += 1; forced = true end
    else
        hard += 1
    end
    if info and traceback then
        local hits = {0, 0, 0, 0, 0}
        local deep_hits = 0
        local function probe(invoke)
            invoke(function()
                local ok3, s3 = pcall(function() return info(3, "s") end)
                local ok4, s4 = pcall(function() return info(4, "s") end)
                local ok6, s6 = pcall(function() return info(6, "s") end)
                local ok8, s8 = pcall(function() return info(8, "s") end)
                local ok11, s11 = pcall(function() return info(11, "s") end)
                if ok3 and s3 == "[C]" then hits[1] += 1 end
                if ok4 and s4 == "[C]" then hits[2] += 1 end
                if ok6 and s6 == "[C]" then hits[3] += 1 end
                if ok8 and s8 == "[C]" then hits[4] += 1 end
                if ok11 and s11 == "[C]" then hits[5] += 1 end
                if ok11 and s11 ~= nil then
                    if ok4 and s4 == "[C]" then deep_hits += 1 end
                    if ok6 and s6 == "[C]" then deep_hits += 1 end
                    if ok8 and s8 == "[C]" then deep_hits += 1 end
                end
            end)
        end
        probe(function(fn) fn() end)
        probe(function(fn)
            local function a()
                local function b()
                    local function c() fn() end
                    c()
                end
                b()
            end
            a()
        end)
        probe(function(fn)

            local co = _ENV and _ENV.coroutine
            if co and co.create and co.resume then co.resume(co.create(function() fn() end))
            else fn() end
        end)
        local repeated = 0
        for _, n in ipairs(hits) do if n >= 2 then repeated += 1 end end
        if repeated >= 1 then hard += 1; forced = true
        elseif deep_hits >= 2 then soft += 1 end
        report.topology = {repeated_native_levels = repeated, deep_native_hits = deep_hits}
    end
    report.debug_counts = {hard = hard, soft = soft, passed = passed, forced = forced}
    if forced or (hard >= 2 and passed >= 4) or (soft >= 2 and passed >= 5) then
        flag(report, "outer debug/pattern threshold", report.debug_counts)
    end
end

function audit.format_semantics(report)
    local format = string.format
    local failures = 0
    if format then
        local ok, result = pcall(format, "%*", 42)
        if not ok or result ~= "42" then failures += 1 end
        ok, result = pcall(format, "%*:%*", "a", 7)
        if not ok or result ~= "a:7" then failures += 1 end
        local calls = 0
        local object = setmetatable({}, {__tostring = function()
            calls += 1
            return "53c2rq2a"
        end})
        ok, result = pcall(format, "phvl8:%*:h8vi", object)
        if not ok or result ~= "phvl8:53c2rq2a:h8vi" then failures += 1 end
        if calls ~= 1 then failures += 1 end
        local a, x = pcall(format, "%*", function() return 1 end)
        local b, y = pcall(format, "%*", function() return 2 end)
        if not a or not b or x == y then failures += 1 end
    else
        failures += 2
    end
    local native_frames = 0
    if failures < 2 and format and debug and debug.info then
        local function probe(invoke)
            local called, source = false, nil
            local object = setmetatable({}, {__tostring = function()
                called = true
                local ok, value = pcall(function() return debug.info(8, "s") end)
                if ok then source = value end
                return "zt7il6koh4"
            end})
            invoke(function() pcall(format, "phvl8:%*:h8vi", object) end)
            if called and source == "[C]" then native_frames += 1 end
        end
        probe(function(fn) fn() end)
        probe(function(fn)
            local function a()
                local function b()
                    local function c() fn() end
                    c()
                end
                b()
            end
            a()
        end)
        probe(function(fn) coroutine.resume(coroutine.create(function() fn() end)) end)
    end
    report.format_counts = {failures = failures, native_frames = native_frames}
    if failures >= 2 or native_frames >= 3 then flag(report, "format/metamethod threshold", report.format_counts) end
    local match_failures = 0
    for _, test in ipairs({
        {"v2k9r:555:blkxd7", "^[^:]+:(%d+):", "555"},
        {"sdxuz:-14:blkxd7", ".*:%s*(%-%d+):%s", "-14"},
        {"jqwom:blkxd7", "^[^:]+:([a-z0-9]+)$", "blkxd7"},
        {"jqwom:blkxd7", "^__no_match__$", nil},
    }) do
        local ok, value = pcall(string.match, test[1], test[2])
        if not ok or value ~= test[3] then match_failures += 1 end
    end
    report.inner_match_failures = match_failures
    if match_failures > 1 then flag(report, "inner string.match threshold", match_failures) end
end

function audit.protected_stack(report)
    local info = debug and debug.info
    local traceback = debug and debug.traceback
    local failures = 0
    local observed = {}
    if info then
        local ok, source = pcall(function() return info(4, "s") end)
        observed.level4_source = ok and source or nil
        if ok and source == "[C]" then failures += 1 end
    end
    if traceback then
        local ok, trace = pcall(traceback)
        local other_ok, other_trace = pcall(captured.debug_traceback or traceback)
        local first = ok and count_lines(trace) or nil
        local second = other_ok and count_lines(other_trace) or nil
        observed.traceback_lines, observed.saved_traceback_lines = first, second
        if first and second then
            if first ~= second then failures += 1 end
        elseif first and first > 6 then failures += 1 end
    end
    if info then
        local ok, depth = pcall(function()
            local count = 0
            for level = 1, 24 do
                local frame_ok, source = pcall(function() return info(level, "s") end)
                if not frame_ok or source == nil then break end
                count += 1
            end
            return count
        end)
        if ok then observed.pcall_depth = depth; observed.pcall_depth_over6 = depth > 6 end
        local function handler() return nil end
        local xok, xdepth = xpcall(function()
            local count = 0
            for level = 1, 24 do
                local frame_ok, source = xpcall(function() return info(level, "s") end, handler)
                if not frame_ok or source == nil then break end
                count += 1
            end
            return count
        end, handler)
        if xok then observed.xpcall_depth = xdepth; observed.xpcall_depth_over7 = xdepth > 7 end
    end
    if info and traceback and coroutine then
        local thread = coroutine.create(function()
            local source, trace_lines, depth
            local ok, value = pcall(function() return info(4, "s") end)
            if ok then source = value end
            ok, value = pcall(traceback)
            if ok then trace_lines = count_lines(value) end
            ok, value = pcall(function()
                local count = 0
                for level = 1, 24 do
                    local frame_ok, frame = pcall(function() return info(level, "s") end)
                    if not frame_ok or frame == nil then break end
                    count += 1
                end
                return count
            end)
            if ok then depth = value end
            return source, trace_lines, depth
        end)
        local ok, source, lines, depth = coroutine.resume(thread)
        if ok then
            observed.coroutine_source, observed.coroutine_lines, observed.coroutine_depth = source, lines, depth
            if source then failures += 1 end
            if lines and lines > 6 then failures += 1 end
            if depth and depth > 7 then failures += 1 end
        end
    end
    if colon_field("LocalScript:810: wbb49c") ~= "810" then failures += 1 end
    report.protected_stack = observed
    if failures > 0 then flag(report, "inner protected stack observations", failures) end
end

function audit.executor_environment(report)
    local getgenv = global("getgenv")
    if type(getgenv) ~= "function" then return end
    local ok, env = pcall(getgenv)
    if not ok or type(env) ~= "table" then return end
    local restore = rawget(env, "restorefunction")
    if type(restore) ~= "function" then return end
    report.restore_function_present = true
    local getgc = rawget(env, "getgc")
    local info, getinfo = debug and debug.info, debug and debug.getinfo
    if type(getgc) ~= "function" or not (info or getinfo) then return end
    local gc_ok, objects = pcall(getgc)
    if not gc_ok or type(objects) ~= "table" then return end
    local visited, matches = 0, 0
    for _, object in pairs(objects) do
        visited += 1
        if visited > 10000 then break end
        if type(object) == "function" then
            local name_ok, name
            if info then name_ok, name = pcall(info, object, "n")
            else
                local metadata
                name_ok, metadata = pcall(getinfo, object, "n")
                name = metadata and metadata.name
            end
            if name_ok and name == "restorefunction" then
                matches += 1
                if matches >= 2 then break end
            end
        end
    end
    report.restore_function_matches = matches
    if matches > 1 then flag(report, "duplicate restorefunction names", matches) end
end

local function hash_text(text)
    if type(text) ~= "string" then return 0 end
    local hash = 0
    for i = 1, #text do hash = (hash * 131 + string.byte(text, i) + 17) % mod31 end
    if #text > 0 then
        hash = (hash + #text * 257 + string.byte(text, 1) * 13 + string.byte(text, #text) * 29) % mod31
    end
    return hash
end

function audit.geometry_fingerprint(report)
    local fingerprint = 0
    fingerprint = (fingerprint * 158 + hash_text(game and game.ClassName) + 42) % mod31
    local ok, folder = pcall(function() return Instance.new("Folder") end)
    fingerprint = (fingerprint * 180 + hash_text(ok and folder and folder.ClassName) + 56) % mod31
    fingerprint = (fingerprint * 191 + hash_text(ok and folder and folder.Name) + 56) % mod31
    if ok and folder then folder:Destroy() end
    local service_ok, players = pcall(function() return game:GetService("Players") end)
    fingerprint = (fingerprint * 238 + hash_text(service_ok and players and players.ClassName) + 72) % mod31
    local vec_ok, vec = pcall(function() return Vector3int16.new(1, 2, 3) end)
    local vector_signature = vec_ok and vec and (vec.X * 31 + vec.Y * 17 + vec.Z * 13) or 0
    fingerprint = (fingerprint * 258 + vector_signature + 81) % mod31
    local part
    local ray_ok, distance = pcall(function()
        part = Instance.new("Part")
        part.Anchored = true
        part.CanCollide = false
        part.Transparency = 1
        part.Size = Vector3.new(4, 2, 6)
        part.CFrame = CFrame.new(4096, 1337, -2048)
        pcall(function() part.CanQuery = true end)
        part.Parent = workspace
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances = {part}
        local hit = workspace:Raycast(Vector3.new(4096, 1337, -2058), Vector3.new(0, 0, 20), params)
        return hit and math.floor(hit.Distance * 100 + 0.5) or 0
    end)
    if part then pcall(function() part:Destroy() end) end
    local rounded_distance = ray_ok and distance or 0
    fingerprint = (fingerprint * 299 + rounded_distance + 117) % mod31
    report.geometry_fingerprint = fingerprint
    report.raycast_distance_times100 = rounded_distance

    if fingerprint ~= 1619193194 then flag(report, "geometry fingerprint", fingerprint) end
end

function audit.reference_identity(report)
    local current = {
        pcall = pcall, xpcall = xpcall, rawget = rawget, rawset = rawset,
        getfenv = getfenv, setfenv = setfenv, type = type,
        string_byte = string.byte, string_match = string.match,
        string_format = string.format, string_dump = string.dump,
        debug_info = debug and debug.info,
        debug_traceback = debug and debug.traceback,
        debug_get_info = debug and debug.getinfo,
        debug_get_upvalue = debug and debug.getupvalue,
    }
    for name, original in pairs(captured) do
        if current[name] ~= original then flag(report, "changed reference", name) end
    end
end

function audit.run(include_geometry)
    local report = {findings = {}, probe_errors = {}}
    local probes = {
        {"roblox_fingerprint", audit.roblox_fingerprint},
        {"environment", audit.environment},
        {"native_functions", audit.native_functions},
        {"debug_and_patterns", audit.debug_and_patterns},
        {"format_semantics", audit.format_semantics},
        {"protected_stack", audit.protected_stack},
        {"executor_environment", audit.executor_environment},
        {"reference_identity", audit.reference_identity},
    }
    if include_geometry then probes[#probes + 1] = {"geometry_fingerprint", audit.geometry_fingerprint} end
    for _, probe in ipairs(probes) do
        local ok, err = pcall(probe[2], report)
        if not ok then report.probe_errors[#report.probe_errors + 1] = {check = probe[1], error = err} end
    end
    return report
end

return audit
