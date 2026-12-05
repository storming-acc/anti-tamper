local MODULUS = 4294967296
local protectionState = CQqMpk7

protectionState = (protectionState * 1455) % MODULUS
protectionState = (protectionState + 4041068360) % MODULUS
protectionState = (protectionState + 4007924927) % MODULUS
protectionState = (protectionState * 2341) % MODULUS
protectionState = (protectionState * 799) % MODULUS
protectionState = (protectionState + 3583974035) % MODULUS
protectionState = (protectionState * 3818) % MODULUS
protectionState = (protectionState * 2456) % MODULUS
protectionState = (protectionState * 889) % MODULUS
protectionState = (protectionState * 3112) % MODULUS
protectionState = ((protectionState + MhtnvR8) % MODULUS % 4294967295) + 1

local function checkReferenceIntegrity(value, key)
    if type(rawequal) == "function"
        and type(zqbgsyj) == "table"
        and zqbgsyj[key] ~= nil
        and not rawequal(value, zqbgsyj[key]) then
        protectionState = (protectionState + 3895996410) % MODULUS
    end
end

local startTime = 0
local endTime = 0

pcall(function()
    local clock = os and os.clock
    if type(clock) == "function" then
        startTime = clock()
    end
end)

local loopSum = 0
for index = 1, 30000 do
    loopSum = loopSum + index
end

pcall(function()
    local clock = os and os.clock
    if type(clock) == "function" then
        endTime = clock()
    end
end)

if startTime > 0 and endTime - startTime > 3 then
    protectionState = (protectionState + 1185170254) % MODULUS
end

local function verifyDataIntegrity()
    local hashA = 4150641069
    local hashB = 4150641069
    local unusedDataReference = ZcGbJVs

    for index = 1, #ZcGbJVs do
        local byteValue = string.byte(ZcGbJVs, index) or 0
        local mixedValue = bit32.bxor(hashA, byteValue)
        hashA = (mixedValue * 22525) % MODULUS
        hashB = (mixedValue * 256 + hashB * 22525) % MODULUS
    end

    if hashA ~= 3075350868 or hashB ~= 2356841921 then
        protectionState = (protectionState * 2707589213) % MODULUS
        local randomIndex = math.random(1, #smkY5eY)
        smkY5eY[smkY5eY] = bit32.bxor(smkY5eY[randomIndex], 180) % 256
    end
end

local function inspectDebugInfo(target, expectedLine)
    if type(debug) == "table" and type(debug.getinfo) == "function" then
        local info = debug.getinfo(target, "Su")

        if type(info) == "table" then
            local versionOk, version = pcall(function()
                return _VERSION
            end)

            if versionOk and type(version) == "string" and version:find("Luau") then
                if info.source ~= "=[Compiled]" then
                    protectionState = (protectionState + 1) % MODULUS
                end
                if info.linedefined ~= expectedLine then
                    protectionState = (protectionState + 1) % MODULUS
                end
                if type(info.namewhat) == "string"
                    and info.namewhat ~= ""
                    and info.namewhat ~= "main" then
                    protectionState = (protectionState + 1) % MODULUS
                end
                if type(info.nparams) == "number" and info.nparams ~= 0 then
                    protectionState = (protectionState + 1) % MODULUS
                end
                if type(info.isvararg) == "boolean" and info.isvararg == true then
                    protectionState = (protectionState + 1) % MODULUS
                end
            end
        end
    end
end

local function checkFirstDebugTarget()
    inspectDebugInfo(Avatcs2, 5)
end

local function checkSecondDebugTarget()
    inspectDebugInfo(_RYLEpM, 4)
end

if kUHYNme >= 2048 then
    kUHYNme = 0
    verifyDataIntegrity()
    checkFirstDebugTarget()
    checkSecondDebugTarget()
end
