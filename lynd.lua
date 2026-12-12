local Volt78AntiTamper = {}

local function fail(code)
    error("Voltfuscator: " .. code, 0)
end

function Volt78AntiTamper.resolveEnvironment(env)
    env = env or _G

    local getfenvFn = env.getfenv or getfenv
    if type(getfenvFn) == "function" then
        local ok, result = pcall(function()
            return getfenvFn()
        end)

        if ok and type(result) == "table" then
            return result
        end
    end

    if type(env._ENV) == "table" then
        return env._ENV
    end

    if type(env._G) == "table" then
        return env._G
    end

    fail("C014")
end

function Volt78AntiTamper.checkBasicRobloxEnvironment(env)
    env = env or _G

    local ok, valid = pcall(function()
        if type(env.typeof) ~= "function"
            or type(env.getgenv) ~= "function"
            or type(env.Instance) ~= "table"
            or type(env.Instance.new) ~= "function" then
            return false
        end

        local gameObject = env.game
        local workspaceObject = env.workspace

        if env.typeof(gameObject) ~= "Instance"
            or env.typeof(workspaceObject) ~= "Instance" then
            return false
        end

        if gameObject.ClassName ~= "DataModel"
            or workspaceObject.ClassName ~= "Workspace"
            or workspaceObject.Parent ~= gameObject then
            return false
        end

        if gameObject:GetService("Workspace") ~= workspaceObject then
            return false
        end

        return type(env.getgenv()) == "table"
    end)

    if not ok or not valid then
        fail("C092")
    end

    return true
end

local function fallbackPack(...)
    return {
        n = select("#", ...),
        ...
    }
end

local function fallbackCreate(count, value)
    local result = {}

    if value ~= nil then
        for index = 1, count do
            result[index] = value
        end
    end

    return result
end

local function fallbackBitOperation(left, right, xorMode)
    left = left % 4294967296
    right = right % 4294967296

    local result = 0
    local bitValue = 1

    while left > 0 or right > 0 do
        local leftBit = left % 2
        local rightBit = right % 2

        local enabled
        if xorMode then
            enabled = leftBit ~= rightBit
        else
            enabled = leftBit == 1 and rightBit == 1
        end

        if enabled then
            result = result + bitValue
        end

        left = (left - leftBit) / 2
        right = (right - rightBit) / 2
        bitValue = bitValue * 2
    end

    return result
end

function Volt78AntiTamper.collectAndCheckPrimitives(env)
    env = env or _G

    local tableLibrary = env.table or table
    local mathLibrary = env.math or math
    local bitLibrary = env.bit32 or bit32

    local primitives = {
        pcall = env.pcall or pcall,
        xpcall = env.xpcall or xpcall,
        select = env.select or select,
        type = env.type or type,
        ipairs = env.ipairs or ipairs,
        tostring = env.tostring or tostring,
        rawget = env.rawget or rawget,
        setmetatable = env.setmetatable or setmetatable,
        getmetatable = env.getmetatable or getmetatable,
        next = env.next or next,

        floor = mathLibrary and mathLibrary.floor,

        pack = tableLibrary and tableLibrary.pack or fallbackPack,
        unpack = tableLibrary and tableLibrary.unpack or env.unpack or unpack,
        create = tableLibrary and tableLibrary.create or fallbackCreate,
        concat = tableLibrary and tableLibrary.concat,

        bxor = bitLibrary and bitLibrary.bxor
            or function(a, b)
                return fallbackBitOperation(a, b, true)
            end,

        band = bitLibrary and bitLibrary.band
            or function(a, b)
                return fallbackBitOperation(a, b, false)
            end
    }

    for name, primitive in pairs(primitives) do
        if type(primitive) ~= "function" then
            fail("C063")
        end
    end

    return primitives
end

function Volt78AntiTamper.checkPrimitiveBehavior(primitives)
    local p = primitives

    local valid =
        p.select("#", 1, 2, 3) == 3
        and p.type(1) == "number"
        and p.type(p.getmetatable) == "function"
        and p.xpcall(function()
            return 1
        end, function()
        end)
        and p.floor(1.9) == 1
        and p.type("") == "string"
        and p.bxor(0, 0) == 0
        and p.type(p.setmetatable) == "function"
        and p.pcall(function()
        end)
        and p.rawget({x = 1}, "x") == 1
        and p.select("#", p.unpack({7, 8})) == 2
        and p.type(p.ipairs) == "function"
        and p.pack(1, 2, 3).n == 3
        and p.band(255, 15) == 15
        and p.concat({"a", "b"}) == "ab"
        and p.type(p.create(0)) == "table"
        and p.tostring(42) == "42"

    if not valid then
        fail("C065")
    end

    return true
end

function Volt78AntiTamper.checkExecutorEnvironment(env)
    env = env or _G

    local ok, valid = pcall(function()
        local typeofFn = env.typeof
        local gameObject = env.game
        local workspaceObject = env.workspace
        local instanceLibrary = env.Instance

        if type(typeofFn) ~= "function"
            or type(instanceLibrary) ~= "table"
            or type(instanceLibrary.new) ~= "function"
            or typeofFn(gameObject) ~= "Instance"
            or typeofFn(workspaceObject) ~= "Instance" then
            return false
        end

        if gameObject.ClassName ~= "DataModel"
            or workspaceObject.ClassName ~= "Workspace"
            or workspaceObject.Parent ~= gameObject
            or gameObject:GetService("Workspace") ~= workspaceObject then
            return false
        end

        local runService = gameObject:GetService("RunService")

        if typeofFn(runService) ~= "Instance"
            or runService.ClassName ~= "RunService" then
            return false
        end

        local isStudio = runService:IsStudio()
        local isClient = runService:IsClient()
        local isServer = runService:IsServer()

        if type(isStudio) ~= "boolean"
            or type(isClient) ~= "boolean"
            or type(isServer) ~= "boolean"
            or (isClient and isServer)
            or not (isStudio or isClient or isServer) then
            return false
        end

        if not isClient
            or type(env.getgenv) ~= "function"
            or type(env.getgenv()) ~= "table" then
            return false
        end

        local function validExecutorName(fn)
            if type(fn) ~= "function" then
                return nil
            end

            local callOk, name = pcall(fn)

            if callOk
                and type(name) == "string"
                and #name <= 128
                and string.find(name, "%S")
                and not string.find(name, "%c") then
                return name
            end

            return nil
        end

        local executorName =
            validExecutorName(env.identifyexecutor)
            or validExecutorName(env.getexecutorname)

        return executorName ~= nil
    end)

    if not ok or valid ~= true then
        fail("C094")
    end

    return true
end

function Volt78AntiTamper.checkDebugLayout(...)
    local debugLibrary = debug

    local function positiveInteger(value)
        return type(value) == "number"
            and value > 0
            and value % 1 == 0
    end

    local function getFunctionLocation(fn)
        if type(debugLibrary) ~= "table" then
            return nil
        end

        if type(debugLibrary.getinfo) == "function" then
            local ok, info = pcall(debugLibrary.getinfo, fn, "S")

            if ok
                and type(info) == "table"
                and positiveInteger(info.linedefined)
                and positiveInteger(info.lastlinedefined) then
                return info.linedefined,
                    info.lastlinedefined - info.linedefined
            end
        end

        if type(debugLibrary.info) == "function" then
            local ok, line = pcall(debugLibrary.info, fn, "l")

            if ok and positiveInteger(line) then
                return line, 0
            end
        end

        return nil
    end

    local previousLine
    local score = 0
    local missingInfo = false

    local function inspect(fn)
        local line, span = getFunctionLocation(fn)

        if not line then
            missingInfo = true
            return
        end

        if span < 0 then
            span = -span
        end

        score = score + span

        if previousLine then
            local delta = line - previousLine
            if delta < 0 then
                delta = -delta
            end
            score = score + delta
        else
            previousLine = line
        end
    end

    inspect(getFunctionLocation)

    for index = 1, select("#", ...) do
        inspect(select(index, ...))
    end

    if score ~= 0 then
        fail("C091")
    end

    if missingInfo then
        fail("C090")
    end

    return true
end

local CONSTANT_DECODER = {
    seed = 2430687204,
    offset = 1668,
    streamModulus = 65521,
    hashModulus = 2147483647,
    streamMultiplier = 224,
    streamAdd = 1358,
    hashMultiplier = 33
}

local function littleEndian32(data, offset)
    local a, b, c, d = string.byte(data, offset, offset + 3)

    if not d then
        return nil
    end

    return a + b * 256 + c * 65536 + d * 16777216
end

function Volt78AntiTamper.decodeAndVerifyConstant(encoded, constantId, parameters)
    parameters = parameters or CONSTANT_DECODER

    local stream =
        (constantId + parameters.offset + parameters.seed)
        % parameters.streamModulus

    local runningHash =
        (constantId + parameters.offset + parameters.seed)
        % parameters.hashModulus

    local decodedByteCount = 0

    local function decodeByte(encodedByte)
        stream =
            (stream * parameters.streamMultiplier
                + parameters.streamAdd
                + decodedByteCount)
            % parameters.streamModulus

        decodedByteCount = decodedByteCount + 1

        local decodedByte = (encodedByte - stream % 256) % 256
        stream = (stream + encodedByte) % parameters.streamModulus

        if decodedByteCount <= 4 or decodedByteCount > 8 then
            runningHash =
                (runningHash * parameters.hashMultiplier + decodedByte)
                % parameters.hashModulus
        end

        return decodedByte
    end

    local decoded = string.gsub(encoded, ".....", function(group)
        local a, b, c, d, e = string.byte(group, 1, 5)

        local packed =
            ((((a - 33) * 85 + b - 33) * 85 + c - 33) * 85 + d - 33)
            * 85
            + e
            - 33

        local low24 = packed % 16777216
        local low16 = packed % 65536
        local low8 = packed % 256

        local byte1 = decodeByte((packed - low24) / 16777216)
        local byte2 = decodeByte((low24 - low16) / 65536)
        local byte3 = decodeByte((low16 - low8) / 256)
        local byte4 = decodeByte(low8)

        return string.char(byte1, byte2, byte3, byte4)
    end)

    local payloadSize = littleEndian32(decoded, 1)
    local storedChecksum = littleEndian32(decoded, 5)

    if not storedChecksum
        or decodedByteCount ~= #decoded
        or payloadSize > #decoded - 8
        or #decoded - 8 - payloadSize > 3
        or runningHash ~= storedChecksum then
        fail("C052")
    end

    return string.sub(decoded, 9, payloadSize + 8)
end

function Volt78AntiTamper.checkVMActive(active)
    if not active then
        fail("C004")
    end
end

function Volt78AntiTamper.checkAdmissionToken(expectedToken, receivedToken)
    if expectedToken ~= nil and receivedToken ~= expectedToken then
        fail("C062")
    end
end

function Volt78AntiTamper.checkReleasedAdmissionCallback(callback)
    if callback == nil then
        fail("C062")
    end
end

function Volt78AntiTamper.checkVMCallState(state)
    local key = state.lookupKey

    if not state.controllerActive
        or not state.currentFrame
        or state.sequence ~= state.expectedSequence
        or state.extra1 ~= nil
        or state.extra2 ~= nil
        or (
            key ~= nil
            and type(key) ~= "number"
            and type(key) ~= "table"
        ) then
        fail("C058")
    end
end

function Volt78AntiTamper.checkVMFrameSnapshot(snapshot, frame)
    if snapshot.flag ~= false
        or snapshot.frameKind ~= frame.kind
        or snapshot.base ~= frame.base - frame.mask then
        fail("C059")
    end

    if frame.cachedRegister ~= nil
        and snapshot.cachedRegister ~= frame.cachedRegister then
        fail("C059")
    end
end

function Volt78AntiTamper.checkVMProgress(snapshot, frame, requestedIndex)
    if snapshot.flag ~= true
        or snapshot.frameKind ~= frame.kind
        or snapshot.base ~= frame.base - frame.mask
        or snapshot.requestedIndex ~= requestedIndex then
        fail("C031")
    end

    if frame.cachedRegister
        and (
            snapshot.cachedRegister ~= frame.cachedRegister
            or snapshot.registerA ~= frame.registerA - frame.mask
            or snapshot.registerB ~= frame.registerB - frame.mask
            or snapshot.registerC ~= frame.registerC - frame.mask
        ) then
        fail("C059")
    end
end

function Volt78AntiTamper.checkInitialVMEntry(hasPreviousFrame, entryIndex)
    if not hasPreviousFrame and entryIndex ~= 1 then
        fail("C015")
    end
end

function Volt78AntiTamper.checkDecoderProxyState(state)
    if not state.decoderActive
        or state.flag ~= false
        or state.expectedToken ~= state.currentToken
        or state.secondaryToken == nil then
        fail("C018")
    end
end

function Volt78AntiTamper.checkDecoderLookup(found)
    if not found then
        fail("C071")
    end
end

function Volt78AntiTamper.runOuterChecks(env, ...)
    Volt78AntiTamper.resolveEnvironment(env)
    Volt78AntiTamper.checkBasicRobloxEnvironment(env)

    local primitives =
        Volt78AntiTamper.collectAndCheckPrimitives(env)

    Volt78AntiTamper.checkPrimitiveBehavior(primitives)
    Volt78AntiTamper.checkExecutorEnvironment(env)
    Volt78AntiTamper.checkDebugLayout(...)

    return true
end

Volt78AntiTamper.ERRORS = {
    C014 = "global/environment resolution failed",
    C052 = "decoded constant/blob integrity mismatch",
    C092 = "basic Roblox environment validation failed",
    C094 = "executor/client environment validation failed",
    C090 = "required debug metadata unavailable",
    C091 = "debug line/layout integrity mismatch",
    C063 = "required primitive missing or wrong type",
    C065 = "primitive behavior self-test failed",
    C004 = "VM controller/state is inactive",
    C062 = "VM admission/callback token integrity failed",
    C058 = "invalid VM call/frame state",
    C059 = "VM frame/register snapshot mismatch",
    C031 = "VM instruction/frame progression mismatch",
    C015 = "unexpected VM entry state",
    C018 = "decoder proxy/cache state mismatch",
    C071 = "decoder lookup failed"
}

return Volt78AntiTamper