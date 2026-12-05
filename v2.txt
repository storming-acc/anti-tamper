local UINT32 = 4294967296
local seed = 3375747494
local salts = {
    1460630505,
    269175358 + 0x1AA,
    0x1145BF11 * 3 + 1,
    3491827719,
    2493491785,
    2230422329,
    3821951266,
    3711059290,
    0x866289A * 6 + 4,
    3603827524,
    3565978519,
    2637756157,
    1755931543,
    1705901922,
    3156433607,
    4159936771,
    1700141506,
    3117689351,
    2108719043,
    903306154 + 0x4,
    0x22A4D10 * 6 + 1,
    3950849122,
    1142084855,
    3270833362,
    3481101690,
    3720832930,
    2034782757,
    3572048482,
    1919462813,
    2769636949,
    1044378695,
    0x17E5E4E * 5 + 2,
    2116291201,
    1101586690,
    3759935214,
    2393076761,
    2590817013,
    1497615342,
    0x203230A3 - 365,
    2914937134,
    1217167145,
    258863739 + 0x123,
    806208757 + 0xCD,
    3238252963,
    0x31BE211 - 262,
    2297449556,
    2087537173,
    0x2CE33C11 - 505,
    3740931650,
    0x2AE37D46 - 440,
    1011895555,
    4221699559,
    1930112393,
    722297718 + 0x19E,
    2025702522,
    3082352193
}

local A = 101
local B = 16
local C = 108
local D = 0x26F8B9CE - 160
local E = 316595048 + 0xA0

local function withInstances(callback)
    local created = {}

    local function create(className)
        local object = Instance.new(className)
        created[#created + 1] = object
        return object
    end

    local ok, result = pcall(callback, create, created)

    for index = #created, 1, -1 do
        local destroyed = pcall(function()
            created[index]:Destroy()
        end)

        if not destroyed then
            ok = false
        end
    end

    assert(ok == true)
    return result
end

local function runCheck(id, callback)
    local ok, result = pcall(function()
        local packed = table.pack(callback())
        local value = packed[1]

        assert(
            packed.n == 1
            and type(value) == "number"
            and value == value
            and value >= -2147483648
            and value <= 4294967295
            and value == math.floor(value)
        )

        value = value % UINT32
        return bit32.bxor((seed * 1664525 + value + salts[id]) % UINT32, value)
    end)

    if not ok
        or type(result) ~= "number"
        or result ~= result
        or result < 0
        or result > 4294967295
        or result ~= math.floor(result)
    then
        error("AT V2 check #" .. tostring(id), 0)
    end

    seed = result
end

local function runBehaviorChecks()
    runCheck(1, function()
        local result = table.pack(pcall(function(first, second)
            return first, nil, second
        end, A, B))

        assert(
            result.n == 4
            and result[1] == true
            and result[2] == A
            and result[3] == nil
            and result[4] == B
        )

        return result[2] * 3 + result[4] * 5 + result.n
    end)

    runCheck(2, function()
        local result = table.pack(xpcall(function()
            return A, nil, B
        end, function(value)
            return value
        end))

        local handlerCalls = 0
        local success, message = xpcall(function()
            error(A, 0)
        end, function(value)
            handlerCalls = handlerCalls + 1
            return value * 2 + B
        end)

        assert(
            result.n == 4
            and result[1] == true
            and result[2] == A
            and result[3] == nil
            and result[4] == B
            and success == false
            and handlerCalls == 1
            and message == A * 2 + B
        )

        return result[2] + result[4] + message
    end)

    runCheck(3, function()
        local original = {A, B}
        local success, errorValue = pcall(function()
            error(original, 0)
        end)

        local xsuccess, transformed = xpcall(function()
            error(original, 0)
        end, function(value)
            assert(rawequal(value, original))
            return value[1] + value[2]
        end)

        assert(
            success == false
            and rawequal(errorValue, original)
            and xsuccess == false
            and transformed == A + B
        )

        return rawget(errorValue, 1) * 7 + transformed
    end)

    runCheck(4, function()
        local success, message = xpcall(function()
            local innerSuccess, innerMessage = xpcall(function()
                error({A, B}, 0)
            end, function(...)
                assert(select("#", ...) == 1)
                local value = ...
                return value[1] * 2 + value[2]
            end)

            assert(innerSuccess == false and innerMessage == A * 2 + B)
            error(innerMessage, 0)
        end, function(value)
            return value * 3
        end)

        assert(success == false and message == A * 6 + B * 3)
        return message
    end)

    runCheck(5, function()
        local thread = coroutine.create(function(value)
            local resumed = coroutine.yield(value + 1, nil, value * 2)
            return resumed + B, nil, resumed * 3
        end)

        assert(coroutine.status(thread) == "suspended")

        local firstResume = table.pack(coroutine.resume(thread, A))
        assert(
            firstResume.n == 4
            and firstResume[1] == true
            and firstResume[2] == A + 1
            and firstResume[3] == nil
            and firstResume[4] == A * 2
            and coroutine.status(thread) == "suspended"
        )

        local secondResume = table.pack(coroutine.resume(thread, B))
        assert(
            secondResume.n == 4
            and secondResume[1] == true
            and secondResume[2] == B * 2
            and secondResume[3] == nil
            and secondResume[4] == B * 3
            and coroutine.status(thread) == "dead"
        )

        local thirdSuccess, thirdError = coroutine.resume(thread)
        assert(thirdSuccess == false and type(thirdError) == "string")

        return firstResume[2] + firstResume[4] + secondResume[2] + secondResume[4]
    end)

    runCheck(6, function()
        local wrapped = coroutine.wrap(function()
            local success, value = pcall(coroutine.yield, A + 2)
            assert(success == true and value == B)
            return value * 2
        end)

        local first = wrapped()
        local second = wrapped(B)

        assert(first == A + 2 and second == B * 2)

        local thread = coroutine.create(function()
            coroutine.yield(A)
        end)

        local resumed = table.pack(coroutine.resume(thread))
        assert(
            resumed.n == 2
            and resumed[1] == true
            and resumed[2] == A
            and coroutine.status(thread) == "suspended"
        )

        local closed = table.pack(coroutine.close(thread))
        assert(closed[1] == true and coroutine.status(thread) == "dead")

        return first + second + resumed[2]
    end)

    runCheck(7, function()
        local bufferOk, bufferError = pcall(buffer.readu32, buffer.create(3), 0)
        local bitOk, bitError = pcall(bit32.extract, 0, 31, 2)
        local createOk, createError = pcall(table.create, -1)
        local stringOk, stringError = pcall(string.sub, {}, 1)

        assert(
            bufferOk == false and type(bufferError) == "string"
            and bitOk == false and type(bitError) == "string"
            and createOk == false and type(createError) == "string"
            and stringOk == false and type(stringError) == "string"
        )

        local absOk, absolute = pcall(math.abs, -A)
        local extractOk, extracted = pcall(bit32.extract, 240, 4, 4)

        assert(absOk == true and absolute == A)
        assert(extractOk == true and extracted == 15)

        return absolute + extracted
    end)

    runCheck(9, function()
        local value = string.char(C, 0, B, 255)
        local first, second, third, fourth = string.byte(value, 1, 4)

        assert(
            string.len(value) == 4
            and first == C
            and second == 0
            and third == B
            and fourth == 255
            and string.sub(value, 2, 3) == string.char(0, B)
        )

        return first * 65536 + third * 256 + fourth + string.len(value)
    end)

    runCheck(10, function()
        local replacements = 0
        local output, count = string.gsub("a1b2c3", "%d", function(digit)
            replacements = replacements + 1
            return string.char(C + tonumber(digit))
        end)

        assert(
            replacements == 3
            and count == 3
            and output == "a" .. string.char(C + 1)
                .. "b" .. string.char(C + 2)
                .. "c" .. string.char(C + 3)
        )

        return string.byte(output, 2)
            + string.byte(output, 4) * 2
            + string.byte(output, 6) * 3
            + count
    end)

    runCheck(11, function()
        local packed = string.pack("<i2I2", -A, B * 257)
        local signed, unsigned, nextPosition = string.unpack("<i2I2", packed)

        assert(
            #packed == 4
            and signed == -A
            and unsigned == B * 257
            and nextPosition == 5
            and string.byte(packed, 1) == (65536 - A) % 256
        )

        return signed * 3 + unsigned + nextPosition
    end)

    runCheck(12, function()
        local marker = {}
        local metatable = {__index = {[4] = B}}
        local original = setmetatable({A, B, A + B, [5] = marker}, metatable)
        local clone = table.clone(original)

        assert(
            not rawequal(original, clone)
            and rawequal(clone[5], marker)
            and rawequal(getmetatable(clone), metatable)
            and clone[1] == A
            and clone[2] == B
            and clone[3] == A + B
            and clone[4] == B
        )

        return clone[1] * 2 + clone[2] * 3 + clone[3] + clone[4]
    end)

    runCheck(13, function()
        local values = {A, B, A + B, 0}
        local moved = table.move(values, 1, 3, 2, values)

        assert(
            rawequal(values, moved)
            and moved[1] == A
            and moved[2] == A
            and moved[3] == B
            and moved[4] == A + B
        )

        return moved[1] + moved[2] * 2 + moved[3] * 3 + moved[4] * 4
    end)

    runCheck(14, function()
        local frozen = table.freeze({A, B})
        local success, message = pcall(function()
            frozen[1] = A + 1
        end)
        local clone = table.clone(frozen)

        assert(
            table.isfrozen(frozen)
            and success == false
            and type(message) == "string"
            and not table.isfrozen(clone)
            and frozen[1] == A
            and clone[2] == B
        )

        return frozen[1] * 11 + clone[2] * 13
    end)

    runCheck(15, function()
        local equalityCalls = 0
        local metatable = {
            __eq = function(left, right)
                equalityCalls = equalityCalls + 1
                return rawget(left, 1) == rawget(right, 1)
            end,
            __len = function(value)
                return rawget(value, 2) + B
            end
        }

        local first = setmetatable({A, A + 1}, metatable)
        local second = setmetatable({A, A + 2}, metatable)

        assert(first == second and equalityCalls == 1)

        local firstLength = #first
        local secondLength = #second

        assert(
            firstLength == A + B + 1
            and secondLength == A + B + 2
        )

        return firstLength * 2 + secondLength * 3
    end)

    runCheck(16, function()
        local backing = {A}
        local reads = 0
        local writes = 0

        local proxy = setmetatable({}, {
            __index = function(_, key)
                reads = reads + 1
                return backing[key] + B
            end,
            __newindex = function(_, key, value)
                writes = writes + 1
                backing[key] = value * 2
            end
        })

        assert(rawget(proxy, 1) == nil and reads == 0)

        local firstRead = proxy[1]
        rawset(proxy, 2, A)
        assert(writes == 0)

        proxy[3] = B

        assert(
            reads == 1
            and writes == 1
            and firstRead == A + B
            and rawget(proxy, 2) == A
            and backing[3] == B * 2
        )

        return rawget(proxy, 2) * 3 + backing[3] + firstRead
    end)

    runCheck(27, function()
        local extracted = bit32.extract(D, 5, 11)
        assert(extracted == math.floor(D / 32) % 2048)
        return extracted
    end)

    runCheck(28, function()
        local replaced = bit32.replace(E, B, 8, 8)
        assert(
            replaced == E
                - (math.floor(E / 256) % 256) * 256
                + B * 256
        )
        return replaced
    end)

    runCheck(29, function()
        local value = utf8.char(C, 233, 128642)
        local codepoints = table.pack(utf8.codepoint(value, 1, #value))
        local length = utf8.len(value)
        local invalidLength, invalidPosition = utf8.len(string.char(255))

        assert(
            codepoints.n == 3
            and codepoints[1] == C
            and codepoints[2] == 233
            and codepoints[3] == 128642
            and length == 3
            and utf8.offset(value, 3) == 4
            and invalidLength == nil
            and invalidPosition == 1
        )

        return codepoints[1] + codepoints[2] * 2 + codepoints[3] + length
    end)

    runCheck(30, function()
        local value = buffer.create(8)
        buffer.writeu32(value, 1, D)
        local readBack = buffer.readu32(value, 1)

        assert(
            buffer.len(value) == 8
            and readBack == D
            and buffer.readu8(value, 1) == D % 256
            and buffer.readu8(value, 2) == math.floor(D / 256) % 256
            and buffer.readu8(value, 3) == math.floor(D / 65536) % 256
            and buffer.readu8(value, 4) == math.floor(D / 16777216) % 256
        )

        return readBack
    end)

    runCheck(31, function()
        local source = buffer.fromstring(string.char(C, B, A, 255))
        local target = buffer.create(8)

        buffer.fill(target, 0, C, 4)
        buffer.copy(target, 4, source, 0, 4)

        local first = buffer.readu32(target, 0)
        local second = buffer.readu32(target, 4)

        assert(
            buffer.len(target) == 8
            and first == C * 16843009
            and second == C + B * 256 + A * 65536 + 4278190080
            and buffer.readstring(target, 4, 4) == buffer.tostring(source)
        )

        return bit32.bxor(first, second)
    end)

    runCheck(32, function()
        local value = buffer.fromstring(string.char(C, B, 1, 2, 3, 4))

        buffer.copy(value, 1, value, 0, 5)
        assert(buffer.tostring(value) == string.char(C, C, B, 1, 2, 3))

        buffer.fill(value, 4, A, 2)
        assert(buffer.tostring(value) == string.char(C, C, B, 1, A, A))

        local first = buffer.readu32(value, 0)
        local second = buffer.readu16(value, 4)

        assert(
            first == C * 257 + B * 65536 + 16777216
            and second == A * 257
        )

        return first + second
    end)

    runCheck(35, function()
        local first = vector.create(A, B, 3)
        local second = vector.create(2, 4, 6)
        local result = (first + second) * 2 - second

        assert(
            result.x == A * 2 + 2
            and result.y == B * 2 + 4
            and result.z == 12
        )

        return result.x * 3 + result.y * 5 + result.z * 7
    end)

    runCheck(37, function()
        local frame = CFrame.new(1, 2, 3) * CFrame.Angles(0, math.pi / 2, 0)
        local point = frame:PointToWorldSpace(Vector3.new(1, 0, 0))
        local z = math.round(point.Z * 1000)

        assert(
            math.round(point.X * 1000) == 1000
            and math.round(point.Y * 1000) == 2000
            and z == 2000
        )

        return z
    end)

    runCheck(39, function()
        local first = Vector3.new(A, 2, 3)
        local second = Vector3.new(4, B, 6)
        local dot = first:Dot(second)
        local cross = first:Cross(second)

        assert(
            dot == A * 4 + B * 2 + 18
            and cross.X == 12 - B * 3
            and cross.Y == 12 - A * 6
            and cross.Z == A * B - 8
        )

        return dot + cross.X * 2 + cross.Y * 3 + cross.Z * 4
    end)

    runCheck(42, function()
        local http = game:GetService("HttpService")
        local decoded = http:JSONDecode(http:JSONEncode({
            number = A,
            boolean = true,
            string = "abc",
            array = {B, A + B, C}
        }))

        assert(
            type(decoded) == "table"
            and decoded.number == A
            and decoded.boolean == true
            and decoded.string == "abc"
            and type(decoded.array) == "table"
            and #decoded.array == 3
            and decoded.array[1] == B
            and decoded.array[2] == A + B
            and decoded.array[3] == C
        )

        return decoded.number * #decoded.array
    end)

    runCheck(43, function()
        return withInstances(function(create)
            local folder = create("Folder")

            folder:SetAttribute("number", A)
            folder:SetAttribute("other", B)

            local attributes = folder:GetAttributes()
            assert(attributes.number == A and attributes.other == B)

            attributes.number = A + 1

            local number = folder:GetAttribute("number")
            local other = folder:GetAttributes().other

            assert(number == A and other == B)
            return number * 2 + other * 3
        end)
    end)

    runCheck(45, function()
        return withInstances(function(create)
            local bindable = create("BindableFunction")

            bindable.OnInvoke = function(first, second)
                return first + second, nil, first * second
            end

            local result = table.pack(bindable:Invoke(A, B))

            assert(
                result.n == 3
                and result[1] == A + B
                and result[2] == nil
                and result[3] == A * B
            )

            return result[1] * 2 + result[3]
        end)
    end)

    runCheck(50, function()
        return withInstances(function(create, created)
            local original = create("Folder")
            original:SetAttribute("number", A)

            local clone = original:Clone()
            created[#created + 1] = clone

            assert(clone ~= nil and not rawequal(original, clone))

            original:SetAttribute("number", B)

            local success, message = pcall(function()
                clone.ClassName = "Part"
            end)

            local cloneValue = clone:GetAttribute("number")
            local originalValue = original:GetAttribute("number")
            local childCount = #clone:GetChildren()

            assert(
                success == false
                and type(message) == "string"
                and clone.ClassName == "Folder"
                and cloneValue == A
                and originalValue == B
                and childCount == 0
            )

            return cloneValue * 5 + originalValue * 7 + childCount
        end)
    end)
end

local function getEnvironmentReferences()
    return {
        os and os.clock,
        table and table.insert,
        table and table.concat,
        string and string.byte,
        string and string.char,
        math and math.floor,
        debug and debug.info,
        getfenv,
        pcall,
        xpcall,
        typeof,
        Instance and Instance.new,
        game and game.GetService,
        task and task.wait,
        task and task.spawn,
        coroutine and coroutine.yield
    }
end

local function inspectEnvironment(originalReferences)
    local currentReferences = getEnvironmentReferences()

    for index = 1, 16 do
        if originalReferences[index] ~= nil
            and not rawequal(currentReferences[index], originalReferences[index])
        then
            return false
        end
    end

    local debugInfo = originalReferences[7]

    if debugInfo then
        local ok, source = pcall(debugInfo, pcall, "s")
        if ok and source ~= "[C]" then
            return false
        end
    end

    local constructors = {
        Instance and Instance.new,
        game and game.GetService,
        CFrame and CFrame.new,
        Vector3 and Vector3.new
    }

    if debugInfo then
        for _, constructor in ipairs(constructors) do
            if constructor ~= nil then
                local ok, source = pcall(debugInfo, constructor, "s")
                if ok and source ~= "[C]" then
                    return false
                end
            end
        end
    end

    local instance = Instance.new("Folder")
    local instanceType = type(instance)
    instance:Destroy()

    if instanceType ~= "userdata" then
        return false
    end

    if type(CFrame.new()) ~= "userdata" then
        return false
    end

    local vectorType = type(Vector3.new())
    if vectorType ~= "userdata" and vectorType ~= "vector" then
        return false
    end

    return true
end

local function runAntiTamper()
    runBehaviorChecks()

    local originalReferences = getEnvironmentReferences()

    assert(inspectEnvironment(originalReferences))

    local runService = game:GetService("RunService")
    local elapsed = 0
    local connection

    connection = runService.Heartbeat:Connect(function(deltaTime)
        elapsed = elapsed + deltaTime

        if elapsed < 1 then
            return
        end

        elapsed = 0

        local ok, valid = pcall(function()
            return inspectEnvironment(originalReferences)
        end)

        if not ok or valid ~= true then
            connection:Disconnect()
            print("dtc")
        end
    end)
end

local success = pcall(runAntiTamper)
print(success and "pass" or "dtc")
