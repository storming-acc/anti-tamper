--!nonstrict

local _G = getfenv and getfenv() or _ENV
local _ENV = _G

local originalGlobals = {}
for k, v in pairs(_G) do
    originalGlobals[k] = type(v)
end

local originalScript = script
local originalName = script.Name
local originalFullName = script:GetFullName()
local originalClassName = script.ClassName
local originalParent = script.Parent
local originalFunctions = {}
local checkCounter = 0
local lastCheckTime = os.clock()
local sentinelKey = "LPH_SENTINEL_" .. tostring(math.random(1, 9999999))

for _, name in ipairs({
    "pcall", "xpcall", "error", "assert", "type",
    "string", "table", "math", "coroutine",
    "debug", "getfenv", "setfenv", "getmetatable", "setmetatable",
    "rawget", "rawset", "rawlen", "select", "unpack", "require"
}) do
    if _G[name] then
        originalFunctions[name] = _G[name]
    end
end

local originalDebugGetInfo = debug and debug.getinfo
local originalDebugGetRegistry = debug and debug.getregistry
local originalDebugGetUpvalue = debug and debug.getupvalue
local originalDebugSetupvalue = debug and debug.setupvalue
local originalGetfenv = getfenv

local function _lph_punish()
    warn("[Blocked By The Custom Anti Tamper]")
    error("[Blocked By The Custom Anti Tamper]", 0)
end

local function checkScriptIdentity()
    if script ~= originalScript then _lph_punish() end
    if script.Name ~= originalName then _lph_punish() end
    if script:GetFullName() ~= originalFullName then _lph_punish() end
    if script.ClassName ~= originalClassName then _lph_punish() end
    if script.Parent ~= originalParent then _lph_punish() end
end

local function checkGlobals()
    for k, v in pairs(originalGlobals) do
        if _G[k] == nil then _lph_punish() end
        if type(_G[k]) ~= v then _lph_punish() end
    end

    local env = getfenv and getfenv() or _ENV
    if env ~= _G then
        for k, v in pairs(originalGlobals) do
            if env[k] == nil then _lph_punish() end
        end
    end

    local allowedNew = {
        ["LPH_OBFUSCATED"] = true,
        ["LPH_ENCSTR"] = true,
        ["LPH_ENCNUM"] = true,
        ["WYNF_OBFUSCATED"] = true,
    }
    for k in pairs(_G) do
        if originalGlobals[k] == nil and not allowedNew[k] then
            local name = tostring(k):lower()
            if name:find("hook") or name:find("getraw") or
               name:find("getsenv") or name:find("getgc") or
               name:find("getreg") or name:find("getupvalue") or
               name:find("setupvalue") or name:find("getloaded") or
               name:find("checkcaller") or name:find("islclosure") or
               name:find("iscclosure") or name:find("newcclosure") or
               name:find("hookmetamethod") or name:find("hookfunction") or
               name:find("getnamecall") or name:find("setnamecall") or
               name:find("getthreadidentity") or name:find("setthreadidentity") then
                _lph_punish()
            end
        end
    end
end

local function checkFunctions()
    for name, fn in pairs(originalFunctions) do
        if _G[name] ~= fn then _lph_punish() end
    end

    if debug and originalDebugGetInfo then
        if debug.getinfo ~= originalDebugGetInfo then _lph_punish() end
    end
    if debug and originalDebugGetRegistry then
        if debug.getregistry ~= originalDebugGetRegistry then _lph_punish() end
    end
    if debug and originalDebugGetUpvalue then
        if debug.getupvalue ~= originalDebugGetUpvalue then _lph_punish() end
    end
    if debug and originalDebugSetupvalue then
        if debug.setupvalue ~= originalDebugSetupvalue then _lph_punish() end
    end

    local mt = getmetatable("")
    if mt and mt.__tostring then
        local ok, res = pcall(function()
            return tostring("integrity_check")
        end)
        if not ok or res ~= "integrity_check" then _lph_punish() end
    end

    local strMt = getmetatable("")
    if strMt then
        local protectedMt = getmetatable(strMt)
        if protectedMt and protectedMt.__metatable then
            if type(protectedMt.__metatable) == "string" then
                _lph_punish()
            end
        end
    end

    local gameMt = getmetatable(game)
    if gameMt then
        if gameMt.__index then
            local info = debug and debug.getinfo and debug.getinfo(gameMt.__index, "S")
            if info and info.what == "C" then _lph_punish() end
        end
        if gameMt.__namecall then
            local info = debug and debug.getinfo and debug.getinfo(gameMt.__namecall, "S")
            if info and info.what == "C" then _lph_punish() end
        end
    end

    if type(originalGetfenv) == "function" then
        local info = debug and debug.getinfo and debug.getinfo(originalGetfenv, "S")
        if info and info.what ~= "C" then _lph_punish() end
    end

    local ok, fenvTest = pcall(function()
        return getfenv(9999)
    end)
    if ok and type(fenvTest) == "table" then _lph_punish() end

    if table.networkclient then
        local ok, res = pcall(function()
            return table.networkclient
        end)
        if ok and res ~= nil then _lph_punish() end
    end

    local ok, proxy = pcall(newproxy, true)
    if ok and proxy then
        local proxyMt = getmetatable(proxy)
        if proxyMt and proxyMt.__metatable == nil then
            _lph_punish()
        end
    end
end

local function checkVMIntegrity()
    local ok1 = pcall(unpack, {}, 0, 2147483647)
    if ok1 then _lph_punish() end

    local ok2 = pcall(function()
        return select("#", unpack({}, 0, 2147483647))
    end)
    if ok2 then _lph_punish() end

    local ok3 = pcall(function()
        local t = {}
        return table.concat(t, "", 1, 2147483647)
    end)
    if ok3 then _lph_punish() end

    local ok4 = pcall(function()
        return string.rep("a", 2147483647)
    end)
    if ok4 then _lph_punish() end
end

local function checkTiming()
    local now = os.clock()
    local elapsed = now - lastCheckTime
    if elapsed < 0.0001 and checkCounter > 0 then _lph_punish() end
    lastCheckTime = now
    checkCounter = checkCounter + 1
end

local function checkDebugHooks()
    if debug then
        local hookNames = {
            "getinfo", "getupvalue", "setupvalue", "getlocal",
            "setlocal", "getregistry", "getmetatable", "setmetatable",
            "sethook", "gethook", "getconstants", "getupvalues", "getlocals"
        }
        for _, name in ipairs(hookNames) do
            if debug[name] then
                if type(debug[name]) ~= "function" then _lph_punish() end
            end
        end

        if debug.getregistry then
            local reg = debug.getregistry()
            if reg then
                for k, v in pairs(reg) do
                    if type(k) == "string" then
                        local kl = k:lower()
                        if kl:find("hook") or kl:find("anti") or kl:find("tamper") then
                            _lph_punish()
                        end
                    end
                end
            end
        end
    end

    local executorGlobals = {
        "hookfunction", "hookfunc", "replaceclosure",
        "getrawmetatable", "setrawmetatable", "hookmetamethod",
        "getsenv", "getgc", "getreg", "getupvalues", "getupvalue",
        "setupvalue", "getloadedmodules", "getloaded",
        "checkcaller", "islclosure", "iscclosure",
        "newcclosure", "newlclosure", "clonefunction",
        "getcallingscript", "getscriptclosure",
        "setreadonly", "isreadonly",
        "getrenv", "getgenv", "getreg", "getgc",
        "getnamecallmethod", "setnamecallmethod",
        "firetouchinterest", "fireclickdetector",
        "getconnections", "getsignal", "firesignal",
        "getcustomasset", "writefile", "readfile",
        "appendfile", "listfiles", "isfile", "isfolder",
        "makefolder", "delfile", "delfolder",
        "loadfile", "dofile", "getthreadidentity",
        "setthreadidentity", "getidentity",
    }
    for _, name in ipairs(executorGlobals) do
        if _G[name] then _lph_punish() end
    end
end

local function checkCaller()
    local info = debug and debug.getinfo and debug.getinfo(2, "S")
    if info then
        local src = info.source or ""
        if src:find("loadstring") or src:find("require") or
           src:find("loadfile") or src:find("dofile") then
            _lph_punish()
        end
        if info.what == "C" and checkCounter > 0 then _lph_punish() end
    end

    local env2 = getfenv and getfenv(2)
    if env2 and env2 ~= _G then
        for k, v in pairs(originalGlobals) do
            if env2[k] == nil then _lph_punish() end
        end
    end
end

local function checkRegistryIntegrity()
    if debug and debug.getregistry then
        local reg = debug.getregistry()
        if reg then
            reg[sentinelKey] = true
            if reg[sentinelKey] ~= true then _lph_punish() end
            reg[sentinelKey] = nil

            local weakSentinel = setmetatable({}, { __mode = "v" })
            weakSentinel[sentinelKey] = true
            collectgarbage()
            if weakSentinel[sentinelKey] ~= true then _lph_punish() end

            if rawget(reg, "LPH_ANTITAMPER") then _lph_punish() end
            if rawget(reg, "WYNF_ANTITAMPER") then _lph_punish() end
        end
    end
end

local function runAntiTamper()
    checkScriptIdentity()
    checkGlobals()
    checkFunctions()
    checkVMIntegrity()
    checkTiming()
    checkDebugHooks()
    checkCaller()
    checkRegistryIntegrity()
end

runAntiTamper()

task.spawn(function()
    local delay = 1
    while true do
        task.wait(delay)
        delay = math.random(0.5, 2.5)
        checkScriptIdentity()
        checkGlobals()
        checkFunctions()
        checkVMIntegrity()
        checkTiming()
        checkDebugHooks()
        checkRegistryIntegrity()
    end
end)

task.spawn(function()
    while true do
        task.wait(math.random(3, 8))
        checkCaller()
        if debug and debug.getinfo then
            local info = debug.getinfo(1, "S")
            if info and info.source and not info.source:find("Luraph") and
               not info.source:find("lph") and not info.source:find("LPH") then
                _lph_punish()
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(math.random(1, 4))
        local ok, fenvTest = pcall(function()
            return getfenv(9999)
        end)
        if ok and type(fenvTest) == "table" then _lph_punish() end

        if _G.newcclosure then _lph_punish() end
        if _G.getgc then _lph_punish() end
        if _G.hookmetamethod then _lph_punish() end
    end
end)

print("Protected script loaded successfully.")