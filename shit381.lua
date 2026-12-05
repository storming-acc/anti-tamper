local function check_locked_metatable()
    local object = {}
    local mt = {
        __metatable = "gcmmljiebr",
        __index = function()
            error("bsjjaquneo")
        end,
    }

    setmetatable(object, mt)

    if getmetatable(object) ~= "gcmmljiebr" then
        return "qjbeexpdfn"
    end

    if pcall(setmetatable, object, {}) then
        return "nbxhoewzqc"
    end
end

local function check_pcall_return_identity()
    local sentinel = {}
    local boxed = {
        function()
            return sentinel
        end,
    }

    local ok, value = pcall(boxed[1])
    if not ok or value ~= sentinel then
        return 14
    end
end

local function check_index_metamethod()
    local counter = {0}
    local object = setmetatable({}, {
        __index = function()
            counter[1] = counter[1] + 1
            return nil
        end,
    })

    local _ = object.ttjokeuale
    if counter[1] ~= 1 then
        return "isneaeqzva"
    end

    local ok, value = pcall(function()
        return object[{}]
    end)

    if not ok then
        return 36
    end

    if value ~= nil then
        return "shmdypghbr"
    end
end

local function check_function_identity_and_type()
    local sentinel = {}
    local boxed = {
        function()
            return sentinel
        end,
    }

    local ok, value = pcall(boxed[1])
    if not ok or value ~= sentinel then
        return "ppwvzcgwbm"
    end

    if type(boxed[1]) ~= "function" then
        return "wkzqlvulwo"
    end
end

local function check_coroutine_contract()
    if not coroutine then
        return 55
    end

    local thread = coroutine.create(function()
        coroutine.yield(1)
        return 2
    end)

    local ok, value = coroutine.resume(thread)
    if not ok or value ~= 1 then
        return "vykmnajzpk"
    end

    ok, value = coroutine.resume(thread)
    if not ok or value ~= 2 then
        return "hwlrjlhyjd"
    end

    if coroutine.status(thread) ~= "dead" then
        return "dfoonieesl"
    end
end

local function native_source(fn)
    -- Luau branch used by the protected script.
    if debug and type(debug.info) == "function" then
        return debug.info(fn, "s")
    end

    -- Lua 5.1 compatibility branch present in the decoded script.
    if debug and type(debug.getinfo) == "function" then
        local info = debug.getinfo(fn, "S")
        return info and info.what
    end
end

local function native_integrity_failed()
    -- These are the exact native/global names referenced by prototype 0.11.
    local required = {
        pcall,
        getmetatable,
        setmetatable,
        type,
        select,
        rawset,
        rawget,
        print,
    }

    for i = 1, #required do
        local fn = required[i]
        if type(fn) ~= "function" then
            return true
        end

        local source = native_source(fn)
        if source ~= "[C]" and source ~= "C" then
            return true
        end
    end

    -- The original also exercises rawset/rawget on a table with the literal key " ".
    local probe = {}
    rawset(probe, " ", " ")
    if rawget(probe, " ") ~= " " then
        return true
    end

    return false
end

local function run_anti_tamper()
    local findings = {}
    local checks = {
        check_locked_metatable,
        check_pcall_return_identity,
        check_index_metamethod,
        check_function_identity_and_type,
        check_coroutine_contract,
    }

    for _, check in ipairs(checks) do
        local ok, marker = pcall(check)
        if not ok then
            table.insert(findings, "dcckpysllg")
        elseif marker ~= nil then
            table.insert(findings, "kgokjsfdoo")
        end
    end

    if native_integrity_failed() then
        table.insert(findings, "tjbjjsqcqf")
    end

    return findings
end

return run_anti_tamper