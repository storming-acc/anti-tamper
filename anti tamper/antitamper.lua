-- deobfuscated by 2hbj
-- method: deobfuscation with AI
-- time: 7min 22s

local core = {
    type, error, pcall, xpcall, tostring, tonumber, select, next,
    setmetatable, getmetatable,
    string.byte, string.char, string.find, string.format, string.gmatch,
    string.gsub, string.len, string.lower, string.match, string.sub, string.upper,
    table.concat, table.insert,
    math.floor, math.abs,
}

for i = 1, #core do
    if type(core[i]) ~= "function" then
        error("Tamper: core function missing", 0)
    end
end

local function isFunction(v)
    if type(v) == "function" then
        return v
    end
end

local function isRealC(f)
    if type(f) ~= "function" then
        return f
    end
    local getinfo = debug and debug.getinfo
    if type(getinfo) ~= "function" then
        return f
    end
    local ok, info = pcall(getinfo, f, "S")
    return ok and info and info.what == "C" and f or nil
end

local function getLoader()
    local loader = isRealC(loadstring) or isRealC(load)

    if not loader and isFunction(getgenv) then
        local env = getgenv()
        loader = env and (isRealC(env.loadstring) or isRealC(env.load))
    end

    if not loader and isFunction(getrenv) then
        local env = getrenv()
        loader = env and (isRealC(env.loadstring) or isRealC(env.load))
    end

    if not loader then
        loader = isFunction(loadstring) or isFunction(load)
    end

    return assert(loader, "Archer: no loader in this environment")
end

local function kick(message)
    pcall(function()
        game:GetService("Players").LocalPlayer:Kick(message)
    end)
    error(message, 0)
end

local function verifyKey(key)
    local ok, body = pcall(function()
        return game:HttpGet("https://archer-production.xyz/verify/test?key=" .. key)
    end)
    if ok ~= true or tostring(body) ~= "OK" then
        kick("Invalid key")
    end
end

local function fetchGuard(key)
    local ok, body = pcall(function()
        return game:HttpGet("https://archer-production.xyz/guard/test?key=" .. key)
    end)
    if ok ~= true or type(body) ~= "string" or body == "" or body == "NO" then
        kick("Invalid key")
    end
    return body
end

local function runGuard(loader, guardSource)
    local guardFn, err = loader(guardSource, "f3af5c3a21d2aa99")
    assert(guardFn, "Archer: guard load failed: " .. tostring(err or ""))
    guardFn()
end

local function runProtectedScript(script)
    local loader = getLoader()
    local key = (type(SCRIPT_KEY) == "string" and SCRIPT_KEY ~= "") and SCRIPT_KEY or "TRIAL"

    verifyKey(key)
    local guardSource = fetchGuard(key)
    runGuard(loader, guardSource)

    local scriptFn, err = loader(script)
    assert(scriptFn, "Archer: source load failed: " .. tostring(err or ""))
    scriptFn()
end

return runProtectedScript
