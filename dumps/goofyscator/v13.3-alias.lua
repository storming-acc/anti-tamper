local typeOf = type
local typeofValue = typeof
local pcallValue = pcall
local selectValue = select
local debugInfo = debug.info
local concatValue = table.concat
local nextValue = next
local taskDefer = task.defer
local statusOf = coroutine.status
local running = coroutine.running
local yieldThread = coroutine.yield
local getEnv = getgenv
local getfenvValue = getfenv
local getmetatableValue = getmetatable
local setmetatableValue = setmetatable
local rawequalValue = rawequal
local rawgetValue = rawget
local errorValue = error
local freezeTable = table.freeze
local isFrozen = table.isfrozen
local newInstance = Instance.new
local newBrickColor = BrickColor.new
local brickPalette = BrickColor.palette
local newInt16 = Vector2int16.new

local wipeTargets = {}
local compromised = false
local tracked = setmetatableValue({}, { __mode = "k" })

local function wipe(value)
    if typeOf(value) ~= "table" then
        return
    end
    for key in nextValue, value do
        value[key] = nil
    end
end

local function tamper()
    if compromised then
        return
    end
    compromised = true
    for index = 1, #wipeTargets do
        wipe(wipeTargets[index])
    end
    errorValue("runtime error-1010", 0)
end

local function ensure(condition)
    if not condition then
        tamper()
    end
    return condition
end

local stageNames = {}
local stageRuns = {}

local function stage(name, run)
    stageNames[#stageNames + 1] = name
    stageRuns[#stageRuns + 1] = run
end

local environment = {}
local canary = {}
local frozen = {}
local scheduler = {}
local services = {}
local vectors = {}
local palette = {}
local identity = {}
local stackShape = {}
local hooks = {}
local integrity = {}

wipeTargets[#wipeTargets + 1] = environment
wipeTargets[#wipeTargets + 1] = canary
wipeTargets[#wipeTargets + 1] = frozen
wipeTargets[#wipeTargets + 1] = scheduler
wipeTargets[#wipeTargets + 1] = services
wipeTargets[#wipeTargets + 1] = vectors
wipeTargets[#wipeTargets + 1] = palette
wipeTargets[#wipeTargets + 1] = identity
wipeTargets[#wipeTargets + 1] = stackShape
wipeTargets[#wipeTargets + 1] = hooks
wipeTargets[#wipeTargets + 1] = integrity

local globals = getEnv()

stage("environment", function()
    ensure(typeOf(globals) == "table")
    ensure(typeOf(getEnv) == "function")
    ensure(typeOf(getfenvValue) == "function")
    ensure(not rawequalValue(getEnv(), getfenvValue()))
    ensure(rawequalValue(getfenvValue(), getfenvValue(0)))
    ensure(rawequalValue(getEnv(), globals))
    ensure(typeOf(getmetatableValue(globals)) == "table")
    ensure(typeOf(getmetatableValue(getfenvValue())) == "table")
    ensure(rawequalValue(getmetatableValue(getfenvValue()), getmetatableValue(getfenvValue(0))))
    local envMeta = getmetatableValue(getfenvValue())
    ensure(envMeta.__index == nil)
    ensure(envMeta.__newindex == nil)
    ensure(envMeta.__metatable == nil)
    local genvMeta = getmetatableValue(getEnv())
    ensure(typeOf(genvMeta.__index) == "table")
    ensure(not rawequalValue(globals._G, getEnv()))
    ensure(not rawequalValue(globals._G, getfenvValue()))
    ensure(typeOf(globals._G) == "table")
    ensure(rawgetValue(getfenvValue(), "print") == nil)
    ensure(rawgetValue(getfenvValue(), "game") == nil)
    ensure(nextValue(getfenvValue()) == nil)
    ensure(typeOf(getfenvValue().print) == "function")
    ensure(table.isfrozen(task) == true)
    ensure(getmetatableValue(task) == nil)
    ensure(table.isfrozen(Vector3int16) == true)
    ensure(getmetatableValue(Vector3int16) == nil)
    ensure(string.sub(tostring(Vector3int16), 1, 6) == "table:")
    ensure(string.sub(tostring(BrickColor), 1, 6) == "table:")
    environment.globals = globals
    environment.env = getfenvValue()
    environment.mirror = getfenvValue(0)
end)

stage("errorCanary", function()
    local payload = {}
    ensure(nextValue(payload) == nil)
    local ok, caught = pcallValue(function()
        errorValue(payload, 0)
    end)
    ensure(ok == false)
    ensure(typeOf(caught) == "table")
    ensure(rawequalValue(caught, payload))
    ensure(getmetatableValue(caught) == nil)
    canary.payload = payload
    canary.caught = caught
    local okText, text = pcallValue(function()
        errorValue("v13.1", 0)
    end)
    ensure(okText == false)
    ensure(text == "v13.1")
end)

stage("frozenTables", function()
    local list = { 1, 2, 3 }
    frozen.list = list
    frozen.before = list[1]
    ensure(isFrozen(list) == false)
    freezeTable(list)
    ensure(isFrozen(list) == true)
    local ok, problem = pcallValue(function()
        list[1] = 99
    end)
    ensure(ok == false)
    ensure(typeOf(problem) == "string")
    ensure(list[1] == frozen.before)
    ensure(#list == 3)
    local filled = {}
    freezeTable(filled)
    ensure(nextValue(filled) == nil)
    ensure(isFrozen(filled) == true)
end)

stage("scheduler", function()
    scheduler.thread = taskDefer(yieldThread)
    ensure(typeOf(scheduler.thread) == "thread")
    ensure(statusOf(scheduler.thread) == "suspended")
    task.wait()
    ensure(statusOf(scheduler.thread) == "suspended")
    task.wait()
    ensure(statusOf(scheduler.thread) == "suspended")
    scheduler.current = running()
    ensure(typeOf(scheduler.current) == "thread")
    ensure(statusOf(scheduler.current) == "running")
    ensure(rawequalValue(scheduler.thread, scheduler.current) == false)
end)

stage("services", function()
    services.text = game:GetService("TextChatService")
    ensure(typeOf(services.text) == "userdata")
    ensure(typeofValue(services.text) == "Instance")
    ensure(services.text.ClassName == "TextChatService")
    ensure(rawequalValue(game:GetService("TextChatService"), services.text))
end)

stage("vectors", function()
    vectors.int16 = newInt16(6767676, 6767676)
    ensure(typeofValue(vectors.int16) == "Vector2int16")
    ensure(typeOf(vectors.int16.X) == "number")
    ensure(typeOf(vectors.int16.Y) == "number")
    ensure(vectors.int16.X == 17468)
    ensure(vectors.int16.Y == 17468)
    vectors.small = newInt16(-3, 7)
    ensure(vectors.small.X == -3)
    ensure(vectors.small.Y == 7)
    ensure(vectors.small.X ~= vectors.int16.X)
end)

stage("palette", function()
    palette.mulberry = brickPalette(23)
    palette.storm = brickPalette(12)
    palette.camo = brickPalette(15)
    palette.earth = brickPalette(0)
    palette.black = brickPalette(127)
    ensure(typeOf(palette.mulberry) == "userdata")
    ensure(palette.mulberry.Number == 312)
    ensure(palette.mulberry.Name == "Mulberry")
    ensure(palette.storm.Number == 306)
    ensure(palette.storm.Name == "Storm blue")
    ensure(palette.camo.Number == 1021)
    ensure(palette.camo.Name == "Camo")
    ensure(palette.earth.Number == 141)
    ensure(palette.earth.Name == "Earth green")
    ensure(palette.black.Number == 1003)
    ensure(palette.black.Name == "Really black")
    ensure(tostring(palette.mulberry) == "Mulberry")
    ensure(tostring(palette.camo) == "Camo")
    ensure(rawequalValue(newBrickColor(312), palette.mulberry) or newBrickColor(312) == palette.mulberry)
    ensure(newBrickColor("Camo") == palette.camo)
    ensure(palette.mulberry ~= palette.camo)
    ensure(newBrickColor(999999).Number == 194)
    ensure(tostring(newBrickColor(194)) == "Medium stone grey")
    local okOut, errOut = pcallValue(brickPalette, 765777)
    ensure(okOut == false)
    ensure(errOut == "palette index out of bounds (765777)")
    ensure(selectValue(2, pcallValue(brickPalette, -1)) == "palette index out of bounds (-1)")
end)

stage("debugIdentity", function()
    ensure(debugInfo(typeOf, "s") == "[C]")
    ensure(debugInfo(pcallValue, "s") == "[C]")
    ensure(debugInfo(debugInfo, "s") == "[C]")
    ensure(debugInfo(typeOf, "l") == -1)
    ensure(debugInfo(pcallValue, "l") == -1)
    identity.natives = {
        typeOf,
        pcallValue,
        debugInfo,
        getEnv,
        getfenvValue,
        getmetatableValue,
        rawequalValue,
        rawgetValue,
    }
    for index = 1, #identity.natives do
        ensure(debugInfo(identity.natives[index], "s") == "[C]")
    end
end)

stage("stackShape", function()
    stackShape.depth = 0
    stackShape.sources = {}
    local walker
    walker = function()
        ensure(rawequalValue(debugInfo(1, "f"), walker))
        for level = 2, 200 do
            local frame = debugInfo(level, "f")
            if frame == nil then
                break
            end
            stackShape.depth = stackShape.depth + 1
            local source = debugInfo(level, "s")
            ensure(typeOf(source) == "string")
            stackShape.sources[stackShape.depth] = source
        end
        return true
    end
    ensure(walker() == true)
    ensure(stackShape.depth >= 2)
    ensure(debugInfo(stackShape.depth + 1, "f") == nil)
    stackShape.walker = walker
end)

stage("noHooks", function()
    hooks.getfenv = getfenvValue
    hooks.getmetatable = getmetatableValue
    hooks.pcall = pcallValue
    hooks.error = errorValue
    hooks.type = typeOf
    ensure(rawequalValue(globals.getfenv, getfenvValue))
    ensure(rawequalValue(globals.getmetatable, getmetatableValue))
    ensure(rawequalValue(globals.pcall, pcallValue))
    ensure(rawequalValue(globals.error, errorValue))
    ensure(rawequalValue(globals.type, typeOf))
    ensure(getmetatableValue(globals.pcall) == nil)
    ensure(getmetatableValue(typeOf) == nil)
    ensure(getmetatableValue(debugInfo) == nil)
    ensure(typeOf(getmetatableValue(globals)) == "table")
end)

stage("selfIntegrity", function()
    local function closure(a, b, ...)
        return a + b, selectValue("#", ...)
    end
    integrity.closure = closure
    local source = debugInfo(closure, "s")
    ensure(typeOf(source) == "string")
    ensure(source ~= "[C]")
    ensure(debugInfo(closure, "s") == source)
    ensure(rawequalValue(debugInfo(closure, "f"), closure))
    local first, count = closure(20, 22, "v13.1")
    ensure(first == 42)
    ensure(count == 1)
end)

local passed = {}

for index = 1, #stageRuns do
    local name = stageNames[index]
    local ok, problem = pcallValue(stageRuns[index])
    if not ok then
        if compromised then
            errorValue(problem, 0)
        end
        tamper()
    end
    passed[#passed + 1] = name
end

local summary = {
    passed = #passed,
    total = #stageNames,
    stages = concatValue(passed, ","),
    compromised = compromised,
}

wipe(integrity)
wipe(hooks)
wipe(stackShape)
wipe(identity)
wipe(palette)
wipe(vectors)
wipe(services)
wipe(scheduler)
wipe(frozen)
wipe(canary)
wipe(environment)

print("goofyscator v13.1 antitamper: " .. tostring(summary.passed) .. "/" .. tostring(summary.total) .. " checks passed")
print("goofyscator v13.1 antitamper stages: " .. summary.stages)

return summary
