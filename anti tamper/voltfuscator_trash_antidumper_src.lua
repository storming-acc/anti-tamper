local function getEnvironment()
    local f = getfenv
    if type(f) == 'function' then
        local ok, e = pcall(function() return f() end)
        if ok and type(e) == 'table' then return e end
    end
    if type(_ENV) == 'table' then return _ENV end
    if type(_G) == 'table' then return _G end
    error('Voltfuscator: C014', 0)
end

local _ENV_HOST = getEnvironment()

local function checkPlatform()
    if type(typeof) ~= "function"
        or type(getgenv) ~= "function"
        or type(Instance) ~= "table"
        or type(Instance.new) ~= "function"
    then return false end

    if typeof(game) ~= "Instance" or typeof(workspace) ~= "Instance" then
        return false
    end
    if game.ClassName ~= "DataModel"
        or workspace.ClassName ~= "Workspace"
        or workspace.Parent ~= game
    then return false end
    if game:GetService("Workspace") ~= workspace then return false end

    return type(getgenv()) == "table"
end

if not checkPlatform() then
    error("Voltfuscator: C092", 0)
end

local function checkExecutor()
    local ok, result = pcall(function()
        local typeOf = _ENV_HOST.typeof
        local gameRef = _ENV_HOST.game
        local workspaceRef = _ENV_HOST.workspace
        local InstanceRef = _ENV_HOST.Instance

        if type(typeOf) ~= "function"
            or type(InstanceRef) ~= "table"
            or type(InstanceRef.new) ~= "function"
            or typeOf(gameRef) ~= "Instance"
            or typeOf(workspaceRef) ~= "Instance"
        then return false end

        if gameRef.ClassName ~= "DataModel"
            or workspaceRef.ClassName ~= "Workspace"
            or workspaceRef.Parent ~= gameRef
            or gameRef:GetService("Workspace") ~= workspaceRef
        then return false end

        local runService = gameRef:GetService("RunService")
        if typeOf(runService) ~= "Instance"
            or runService.ClassName ~= "RunService"
        then return false end

        local isStudio = runService:IsStudio()
        local isClient = runService:IsClient()
        local isServer = runService:IsServer()

        if type(isStudio) ~= "boolean"
            or type(isClient) ~= "boolean"
            or type(isServer) ~= "boolean"
            or (isClient and isServer)
            or not (isStudio or isClient or isServer)
        then return false end

        if not isClient
            or type(_ENV_HOST.getgenv) ~= "function"
            or type(_ENV_HOST.getgenv()) ~= "table"
        then return false end

        local function readName(fn)
            if type(fn) ~= "function" then return nil end
            local ok2, name = pcall(fn)
            if ok2 and type(name) == "string"
                and #name <= 128
                and string.find(name, "%S")
                and not string.find(name, "%c")
            then return name end
        end

        local executorName = readName(_ENV_HOST.identifyexecutor)
            or readName(_ENV_HOST.getexecutorname)
        if not executorName then return false end

        return true
    end)

    if not ok or result ~= true then
        error("Voltfuscator: C094", 0)
    end
    return true
end

checkExecutor()

local function checkDebugIntegrity(...)
    local debugLib = debug

    local function isPositiveInt(n)
        return type(n) == "number" and n > 0 and n % 1 == 0
    end

    local function getLineRange(fn)
        if type(debugLib) ~= "table" then return nil end

        if type(debugLib.getinfo) == "function" then
            local ok, info = pcall(debugLib.getinfo, fn, "S")
            if ok and type(info) == "table"
                and isPositiveInt(info.linedefined)
                and isPositiveInt(info.lastlinedefined)
            then
                return info.linedefined, info.lastlinedefined - info.linedefined
            end
        end

        if type(debugLib.info) == "function" then
            local ok, line = pcall(debugLib.info, fn, "l")
            if ok and isPositiveInt(line) then
                return line, 0
            end
        end
    end

    local lastLine = nil
    local total = 0
    local failed = false

    local function accumulate(fn)
        local line, span = getLineRange(fn)
        if not line then
            failed = true
            return
        end
        if span < 0 then span = -span end
        total = total + span
        if lastLine then
            local delta = line - lastLine
            if delta < 0 then delta = -delta end
            total = total + delta
        else
            lastLine = line
        end
    end

    accumulate(getLineRange)
    for i = 1, select("#", ...) do
        accumulate((select(i, ...)))
    end

    if total ~= 0 then error("Voltfuscator: C091", 0) end
    if failed then error("Voltfuscator: C090", 0) end
end

checkDebugIntegrity(getLineRange, checkExecutor, checkPlatform, getEnvironment)

-- rn what the trash bro🥺🫰🏻