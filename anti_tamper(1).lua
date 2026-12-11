local function env()
    if type(getgenv) == "function" then
        local ok, value = pcall(getgenv)
        if ok and type(value) == "table" then return value end
    end
end

local function global(name)
    local e = env()
    local value = e and rawget(e, name)
    if value ~= nil then return value end
    value = type(_G) == "table" and rawget(_G, name)
    if value ~= nil then return value end
    return type(shared) == "table" and rawget(shared, name) or nil
end

local function executor()
    local fn = global("identifyexecutor") or global("getexecutorname") or global("getexecutor")
    if type(fn) ~= "function" then
        for _, name in ipairs({"syn", "delta", "fluxus"}) do
            local e = global(name)
            if type(e) == "table" and type(e.identifyexecutor) == "function" then
                fn = e.identifyexecutor
                break
            end
        end
    end
    if type(fn) == "function" then
        local ok, name = pcall(fn)
        if ok and type(name) == "string" then return name:lower() end
    end
    return "unknown"
end

local function exempt(name)
    for _, marker in ipairs({"xeno", "solara", "delta", "potassium", "arceus"}) do
        if name:find(marker, 1, true) then return true end
    end
    return name:match("^real%f[%A]") ~= nil
end

local function hooked(fn)
    if type(fn) ~= "function" then return false end
    local isLua, isC = global("islclosure"), global("iscclosure")
    if type(isLua) == "function" then
        local ok, result = pcall(isLua, fn)
        if ok and result == true then return true end
    end
    if type(isC) == "function" then
        local ok, result = pcall(isC, fn)
        if ok and result == false then return true end
    end
    return false
end

local function coreCheck()
    return type(math) == "table" and type(math.floor) == "function"
        and type(string) == "table" and type(string.byte) == "function"
        and type(string.char) == "function" and type(table) == "table"
        and type(table.concat) == "function" and type(table.insert) == "function"
        and type(bit32) == "table" and type(bit32.bxor) == "function"
end

local function compileCheck(name)
    if exempt(name) then return true end
    local e = env()
    local fn = loadstring or (e and e.loadstring) or load or (e and e.load)
    if type(fn) ~= "function" then return false end
    return not hooked(fn)
end

local function spyCheck()
    local names = {"HttpSpy", "httpspy", "HTTPSpy", "HTTPSPY", "http_spy", "HttpSpyLoaded", "HttpSpy_Loaded"}
    local environments = {}
    local a, b, c = env(), _G, shared
    if type(a) == "table" then environments[#environments + 1] = a end
    if type(b) == "table" then environments[#environments + 1] = b end
    if type(c) == "table" then environments[#environments + 1] = c end
    for _, e in ipairs(environments) do
        for _, name in ipairs(names) do
            if rawget(e, name) ~= nil then return false end
        end
    end

    local syn, http = global("syn"), global("http")
    local requests = {global("request"), global("http_request"), type(syn) == "table" and syn.request, type(http) == "table" and http.request}
    for _, fn in pairs(requests) do
        if type(fn) == "function" and type(debug) == "table" then
            if type(debug.info) == "function" then
                local ok, source = pcall(debug.info, fn, "s")
                if ok and type(source) == "string" then
                    local s = source:lower()
                    if s:find("httpspy", 1, true) or s:find("http spy", 1, true) or s:find("http_spy", 1, true) then return false end
                end
            end
            if type(debug.getconstants) == "function" then
                local ok, constants = pcall(debug.getconstants, fn)
                if ok and type(constants) == "table" then
                    for _, value in pairs(constants) do
                        if type(value) == "string" then
                            local s = value:lower()
                            if s:find("httpspy", 1, true) or s:find("http spy", 1, true) or s:find("http_spy", 1, true) then return false end
                        end
                    end
                end
            end
        end
    end
    return true
end

local function runtimeCheck(name)
    local lowSync = exempt(name)
    local isLua, getMeta = global("islclosure"), global("getrawmetatable")
    local hookMeta = global("hookmetamethod")

    if not lowSync then
        if type(isLua) == "function" and type(getMeta) == "function" and hooked(getMeta) then return false end
        if type(isLua) == "function" and type(hookMeta) == "function" and hooked(hookMeta) then return false end
    end

    if type(loadstring) ~= "function" or type(pcall) ~= "function" then return false end

    if not lowSync and type(getMeta) == "function" and game ~= nil then
        local ok, meta = pcall(getMeta, game)
        if ok and type(meta) == "table" then
            local namecall = rawget(meta, "__namecall")
            if namecall and type(isLua) == "function" then
                local checked, result = pcall(isLua, namecall)
                if checked and result == true then return false end
            end
        end
    end

    local e = env()
    if e and (e.dump or e.Hydroxide or e.SimpleSpy) then return false end
    return true
end

local ok, result = pcall(function()
    local name = executor()
    return coreCheck() and compileCheck(name) and spyCheck() and runtimeCheck(name)
end)

print(ok and result and "pass" or "dtc")
