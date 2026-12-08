local failures = {}
local passed = 0

local function fail(message)
    error(tostring(message), 0)
end

local function expect(condition, message)
    if not condition then
        fail(message)
    end
end

local function exact(label, actual, expected)
    if actual ~= expected then
        fail(string.format("%s: expected %.17g, got %.17g", label, expected, actual))
    end
end

local function exactUDim2(label, actual, xScale, xOffset, yScale, yOffset)
    exact(label .. ".X.Scale", actual.X.Scale, xScale)
    exact(label .. ".X.Offset", actual.X.Offset, xOffset)
    exact(label .. ".Y.Scale", actual.Y.Scale, yScale)
    exact(label .. ".Y.Offset", actual.Y.Offset, yOffset)
end

local function exactVector2(label, actual, x, y)
    exact(label .. ".X", actual.X, x)
    exact(label .. ".Y", actual.Y, y)
end

local function near(label, actual, expected, tolerance)
    if actual ~= actual or math.abs(actual - expected) > tolerance then
        fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
    end
end

local function nearUDim2(label, actual, xScale, xOffset, yScale, yOffset, tolerance)
    near(label .. ".X.Scale", actual.X.Scale, xScale, tolerance)
    near(label .. ".X.Offset", actual.X.Offset, xOffset, tolerance)
    near(label .. ".Y.Scale", actual.Y.Scale, yScale, tolerance)
    near(label .. ".Y.Offset", actual.Y.Offset, yOffset, tolerance)
end

local function nearVector2(label, actual, x, y, tolerance)
    near(label .. ".X", actual.X, x, tolerance)
    near(label .. ".Y", actual.Y, y, tolerance)
end

local function check(name, callback)
    local ok, result = xpcall(callback, function(message)
        return tostring(message)
    end)

    if ok then
        passed += 1
    else
        table.insert(failures, name .. ": " .. result)
    end
end

local function checkCMetadata(label, callback, expectedName)
    local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
    expect(source == "[C]", label .. " source was " .. tostring(source))
    expect(line == -1, label .. " line was " .. tostring(line))
    expect(name == expectedName, label .. " name was " .. tostring(name))
    expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
    expect(isVariadic == true, label .. " was not variadic")
    expect(rawequal(identity, callback), label .. " function identity changed")
end

local function checkNativeIntegrity(label, callback, expectedName)
    checkCMetadata(label, callback, expectedName)

    local baseEnvironment = getfenv(0)
    local before = getfenv(callback)
    expect(rawequal(before, baseEnvironment), label .. " environment identity split")
    expect(not pcall(setfenv, callback, {}), label .. " accepted setfenv")
    expect(rawequal(getfenv(callback), before), label .. " environment changed after failed setfenv")

    local environment = if type(getgenv) == "function" then getgenv() else baseEnvironment
    local isCClosure = rawget(environment, "iscclosure")
    local isLClosure = rawget(environment, "islclosure")
    if type(isCClosure) == "function" then
        expect(isCClosure(callback), label .. " iscclosure mismatch")
    end
    if type(isLClosure) == "function" then
        expect(not isLClosure(callback), label .. " islclosure mismatch")
    end
end

local function expectError(label, callback)
    local ok = pcall(callback)
    expect(not ok, label .. " did not raise")
end

local canonicalXpcall = xpcall
local expectXError
expectXError = function(label, nativeTarget, callback)
    local handlerCalls = 0
    local frames
    local ok, message = canonicalXpcall(callback, function(value)
        handlerCalls += 1
        frames = {
            debug.info(2, "f"),
            debug.info(3, "f"),
            debug.info(4, "f"),
            debug.info(5, "f"),
        }
        return tostring(value)
    end)
    expect(not ok, label .. " did not raise")
    expect(handlerCalls == 1, label .. " error handler count mismatch")
    expect(type(message) == "string" and #message > 0, label .. " did not return an error string")
    expect(type(frames) == "table", label .. " did not capture error frames")
    expect(rawequal(frames[1], nativeTarget), label .. " native error frame changed")
    expect(rawequal(frames[2], callback), label .. " callback frame changed")
    expect(rawequal(frames[3], canonicalXpcall), label .. " xpcall frame changed")
    expect(rawequal(frames[4], expectXError), label .. " helper frame changed")
end

check("core globals", function()
    expect(type(game) == "userdata", "game is not userdata")
    expect(type(workspace) == "userdata", "workspace is not userdata")
    expect(rawequal(game:GetService("Workspace"), workspace), "Workspace identity split")
    expect(type(Instance) == "table" and type(Instance.new) == "function", "Instance.new missing")
    expect(type(task) == "table", "task missing")
    expect(type(buffer) == "table", "buffer missing")
    expect(type(debug) == "table" and type(debug.info) == "function", "debug.info missing")
end)

check("loader language semantics", function()
    for _, callback in {
        assert, error, getmetatable, ipairs, next, pairs, pcall, rawequal, rawget, rawset, select, setmetatable,
        tonumber, tostring, type, typeof, xpcall,
    } do
        expect(type(callback) == "function", "core callback missing")
    end
    for _, name in { "create", "pack", "unpack", "move", "freeze", "isfrozen", "clear", "clone" } do
        expect(type(table[name]) == "function", "table." .. name .. " missing")
    end
    for _, name in { "byte", "char", "find", "format", "gmatch", "gsub", "len", "lower", "match", "rep", "reverse", "sub", "upper" } do
        expect(type(string[name]) == "function", "string." .. name .. " missing")
    end
    for _, name in { "band", "bnot", "bor", "bxor", "lshift", "rshift", "arshift", "extract", "replace" } do
        expect(type(bit32[name]) == "function", "bit32." .. name .. " missing")
    end

    local protected, first, second, third = pcall(function()
        return 17, nil, 29
    end)
    expect(protected and first == 17 and second == nil and third == 29, "pcall return pack mismatch")
    local xprotected, transformed = xpcall(function()
        error("anti-env-sentinel", 0)
    end, function(message)
        return "caught:" .. tostring(message)
    end)
    expect(not xprotected and transformed == "caught:anti-env-sentinel", "xpcall handler mismatch")

    local packed = table.pack("a", nil, "c")
    expect(packed.n == 3 and packed[1] == "a" and packed[2] == nil and packed[3] == "c", "table.pack mismatch")
    local created = table.create(3, 7)
    expect(#created == 3 and created[1] == 7 and created[3] == 7, "table.create mismatch")
    expect(not pcall(table.create, -1), "negative table.create did not fail")
    local frozen = table.freeze({ marker = true })
    expect(table.isfrozen(frozen), "table.freeze did not freeze")
    expect(not pcall(function()
        frozen.marker = false
    end), "frozen table accepted a write")

    local substituted, replacements = string.gsub("u-v-w", "[uvw]", { u = "1", v = "2", w = "3" })
    expect(substituted == "1-2-3" and replacements == 3, "string.gsub table replacement mismatch")
    expect(bit32.bxor(0x12345678, 0xFFFFFFFF) == 0xEDCBA987, "bit32 operation mismatch")
    expect(rawequal(string.byte, ("A").byte), "primitive string method identity split")
    expect(tostring({}) ~= tostring({}), "distinct tables share a tostring identity")
end)

check("numeric and binary semantics", function()
    local notANumber = 0 / 0
    expect(notANumber ~= notANumber, "NaN comparison mismatch")
    expect(1 / 0 == math.huge and -1 / 0 == -math.huge, "infinity semantics mismatch")
    expect(tonumber("ff", 16) == 255, "base conversion mismatch")
    expect(math.clamp(17, -4, 9) == 9, "math.clamp mismatch")
    expect(math.round(2.5) == 3 and math.round(-2.5) == -3, "math.round mismatch")
    expect(math.sign(-17) == -1 and math.sign(0) == 0 and math.sign(17) == 1, "math.sign mismatch")
    expect(bit32.extract(0xF0, 4, 4) == 15, "bit32.extract mismatch")
    expect(bit32.replace(0, 15, 4, 4) == 0xF0, "bit32.replace mismatch")

    local packed = string.pack("<i2I2", -1234, 0xBEEF)
    local signed, unsigned, nextOffset = string.unpack("<i2I2", packed)
    expect(signed == -1234 and unsigned == 0xBEEF and nextOffset == 5, "string pack/unpack mismatch")
end)

check("binary string semantics", function()
    local binary = string.char(65, 0, 66, 255)
    expect(#binary == 4, "binary string length mismatch")
    expect(string.byte(binary, 1) == 65 and string.byte(binary, 2) == 0, "binary string prefix mismatch")
    expect(string.byte(binary, 4) == 255, "binary string high byte mismatch")
    expect(string.sub(binary, 2, 3) == string.char(0, 66), "binary string slice mismatch")

    local calls = 0
    local transformed, replacements = string.gsub("a1b2c3", "%d", function(digit)
        calls += 1
        return tostring(10 - tonumber(digit))
    end)
    expect(transformed == "a9b8c7", "string.gsub callback result mismatch")
    expect(replacements == 3 and calls == 3, "string.gsub callback count mismatch")
end)

check("UTF-8 semantics", function()
    expect(type(utf8) == "table", "utf8 library missing")
    local value = utf8.char(65, 0xE9, 0x1F642)
    expect(utf8.len(value) == 3, "utf8.len mismatch")
    expect(utf8.codepoint(value, 1) == 65, "first UTF-8 codepoint mismatch")
    expect(utf8.codepoint(value, 2) == 0xE9, "second UTF-8 codepoint mismatch")
    expect(utf8.offset(value, 3) == 4, "UTF-8 offset mismatch")
    local length, invalidByte = utf8.len(string.char(255))
    expect(length == nil and invalidByte == 1, "invalid UTF-8 boundary mismatch")
    local composed = utf8.char(0xE9)
    local decomposed = "e" .. utf8.char(0x301)
    expect(type(utf8.nfcnormalize) == "function", "utf8.nfcnormalize missing")
    expect(type(utf8.nfdnormalize) == "function", "utf8.nfdnormalize missing")
    expect(utf8.nfcnormalize(decomposed) == composed, "NFC normalization mismatch")
    expect(utf8.nfdnormalize(composed) == decomposed, "NFD normalization mismatch")
    expect(
        utf8.nfcnormalize("봅잤īẲ턓쫌녓") == "봅잤īẲ턓쫌녓",
        "extended NFC normalization mismatch"
    )
    expect(
        utf8.nfdnormalize("뱞뽈뢄휠쩋") == "뱞뽈뢄휠쩋",
        "extended NFD normalization mismatch"
    )
end)

check("table transformation semantics", function()
    local fallback = { inherited = 91 }
    local metatable = { __index = fallback }
    local marker = {}
    local source = setmetatable({ 3, 1, 2, marker = marker }, metatable)
    local clone = table.clone(source)
    expect(clone ~= source, "table.clone reused table identity")
    expect(clone.marker == marker, "table.clone was not shallow")
    expect(getmetatable(clone) == metatable and clone.inherited == 91, "table.clone lost metatable")
    table.sort(clone)
    expect(clone[1] == 1 and clone[2] == 2 and clone[3] == 3, "table.sort mismatch")

    local moved = { 1, 2, 3, 4 }
    table.move(moved, 1, 3, 2, moved)
    expect(moved[1] == 1 and moved[2] == 1 and moved[3] == 2 and moved[4] == 3, "overlapping table.move mismatch")
    table.clear(clone)
    expect(next(clone) == nil and getmetatable(clone) == metatable, "table.clear changed table identity")
end)

check("raw table boundaries", function()
    local reads = 0
    local writes = 0
    local backing = { inherited = 31 }
    local proxy = setmetatable({}, {
        __index = function(_, key)
            reads += 1
            return backing[key]
        end,
        __newindex = function(_, key, value)
            writes += 1
            backing[key] = value
        end,
    })

    expect(rawget(proxy, "inherited") == nil and reads == 0, "rawget invoked __index")
    expect(proxy.inherited == 31 and reads == 1, "normal read skipped __index")
    rawset(proxy, "direct", 17)
    expect(rawget(proxy, "direct") == 17 and writes == 0, "rawset invoked __newindex")
    proxy.forwarded = 23
    expect(backing.forwarded == 23 and writes == 1, "normal write skipped __newindex")
end)

check("metamethod and evaluation semantics", function()
    local order = {}
    local storage = {}
    local proxy = setmetatable({}, {
        __index = function(_, key)
            table.insert(order, "read:" .. tostring(key))
            return storage[key]
        end,
        __newindex = function(_, key, value)
            table.insert(order, "write:" .. tostring(key))
            storage[key] = value
        end,
        __len = function()
            table.insert(order, "length")
            return 19
        end,
        __call = function(_, left, right)
            table.insert(order, "call")
            return left, nil, right
        end,
    })

    proxy.marker = 23
    expect(proxy.marker == 23, "metatable read/write mismatch")
    expect(#proxy == 19, "__len result mismatch")
    local first, middle, last = proxy("left", "right")
    expect(first == "left" and middle == nil and last == "right", "__call return pack mismatch")
    expect(
        table.concat(order, ",") == "write:marker,read:marker,length,call",
        "metamethod evaluation order mismatch"
    )

    local equalCalls = 0
    local equalityMetatable = {
        __eq = function(left, right)
            equalCalls += 1
            return rawget(left, "value") == rawget(right, "value")
        end,
    }
    expect(
        setmetatable({ value = 7 }, equalityMetatable) == setmetatable({ value = 7 }, equalityMetatable),
        "__eq result mismatch"
    )
    expect(equalCalls == 1, "__eq call count mismatch")
end)

check("coroutine and vararg semantics", function()
    local thread = coroutine.create(function(initial)
        local resumed = coroutine.yield("yielded", nil, initial + 1)
        return "finished", resumed
    end)
    expect(coroutine.status(thread) == "suspended", "new coroutine status mismatch")
    local ok, first, middle, last = coroutine.resume(thread, 40)
    expect(ok and first == "yielded" and middle == nil and last == 41, "coroutine yield pack mismatch")
    expect(coroutine.status(thread) == "suspended", "yielded coroutine status mismatch")
    local finished, label, value = coroutine.resume(thread, 99)
    expect(finished and label == "finished" and value == 99, "coroutine resume result mismatch")
    expect(coroutine.status(thread) == "dead", "finished coroutine status mismatch")
    expect(not coroutine.resume(thread), "dead coroutine resumed")

    local function count(...)
        return select("#", ...), table.pack(...)
    end
    local amount, values = count(1, nil, 3, nil)
    expect(amount == 4 and values.n == 4 and values[1] == 1 and values[3] == 3, "vararg nil preservation mismatch")

    local wrapped = coroutine.wrap(function(left, right)
        local resumedValue = coroutine.yield(left + right, nil)
        return resumedValue * 2
    end)
    local wrappedValue, wrappedNil = wrapped(7, 8)
    expect(wrappedValue == 15 and wrappedNil == nil, "coroutine.wrap yield pack mismatch")
    expect(wrapped(21) == 42, "coroutine.wrap completion mismatch")

    local closing = coroutine.create(function()
        coroutine.yield("paused")
    end)
    local closeSetup, paused = coroutine.resume(closing)
    expect(closeSetup and paused == "paused", "coroutine.close setup mismatch")
    expect(coroutine.status(closing) == "suspended", "coroutine.close setup status mismatch")
    local closeResults = table.pack(coroutine.close(closing))
    expect(closeResults[1] == true, "coroutine.close rejected a suspended thread")
    expect(coroutine.status(closing) == "dead", "closed coroutine did not become dead")
    expect(not coroutine.resume(closing), "closed coroutine resumed")
end)

check("library error boundaries", function()
    expectError("negative table.create", function()
        table.create(-1)
    end)
    expectError("buffer read past end", function()
        buffer.readu8(buffer.create(0), 0)
    end)
    expectError("buffer write past end", function()
        buffer.writeu32(buffer.create(3), 0, 1)
    end)
    expectError("string.sub invalid receiver", function()
        string.sub({}, 1)
    end)
    expectError("rawget invalid table", function()
        rawget(1, "x")
    end)
end)

check("readonly library boundaries", function()
    for name, value in {
        coroutine = coroutine,
        buffer = buffer,
        bit32 = bit32,
        string = string,
        table = table,
    } do
        local ok, message = pcall(setmetatable, value, {})
        expect(not ok, name .. " library accepted a new metatable")
        expect(
            string.find(tostring(message), "readonly table", 1, true) ~= nil,
            name .. " library returned the wrong readonly error"
        )
    end
end)

check("protected Luau stack overflow", function()
    local hardCap = 25000
    local minimumDepth = 1024
    local calls = 0
    local expectedEnvironment

    local function descend(depth)
        calls = depth
        if not rawequal(getfenv(descend), expectedEnvironment) then
            error("__harbor_recursive_environment_split__", 0)
        end
        if depth >= hardCap then
            error("__harbor_depth_cap__", 0)
        end
        return descend(depth + 1) + 1
    end
    expectedEnvironment = getfenv(descend)

    local thread = coroutine.create(function()
        local handlerCalls = 0
        local class = "other-error"
        local protected, transformed = xpcall(function()
            return descend(1)
        end, function(message)
            handlerCalls += 1
            local text = tostring(message)
            if string.find(text, "C stack overflow", 1, true) then
                class = "c-stack-overflow"
            elseif string.find(text, "stack overflow", 1, true) then
                class = "stack-overflow"
            elseif string.find(text, "__harbor_depth_cap__", 1, true) then
                class = "bounded-cap"
            end
            return string.reverse("deldnah")
        end)
        return protected, transformed, class, handlerCalls
    end)

    local resumed, protected, transformed, class, handlerCalls = coroutine.resume(thread)
    expect(resumed, "stack probe coroutine did not resume")
    expect(not protected, "recursive call unexpectedly completed")
    expect(transformed == "handled", "stack overflow handler result mismatch")
    expect(class == "stack-overflow", "wrong stack overflow class: " .. tostring(class))
    expect(handlerCalls == 1, "stack overflow handler count mismatch")
    expect(calls >= minimumDepth and calls < hardCap, "stack overflow depth was outside the bounded range")
    expect(coroutine.status(thread) == "dead", "stack probe coroutine did not terminate")

    local function smallRecursion(depth)
        return if depth == 0 then 0 else smallRecursion(depth - 1) + 1
    end
    local recovered, value = pcall(smallRecursion, 64)
    expect(recovered and value == 64, "VM did not recover after stack overflow")
end)

check("xpcall host error surface", function()
    local cases = {
        { "getfenv", getfenv, function() return getfenv(-1) end },
        { "setfenv", setfenv, function() return setfenv() end },
        { "getmetatable", getmetatable, function() return getmetatable() end },
        { "setmetatable", setmetatable, function() return setmetatable() end },
        { "tonumber", tonumber, function() return tonumber() end },
        { "tostring", tostring, function() return tostring() end },
        { "rawset", rawset, function() return rawset() end },
        { "rawget", rawget, function() return rawget() end },
        { "assert", assert, function() return assert() end },
        { "type", type, function() return type() end },
        { "next", next, function() return next() end },
        { "typeof", typeof, function() return typeof() end },
        { "string.gmatch", string.gmatch, function() return string.gmatch() end },
        { "string.format", string.format, function() return string.format() end },
        { "string.match", string.match, function() return string.match() end },
        { "string.find", string.find, function() return string.find() end },
        { "string.byte", string.byte, function() return string.byte() end },
        { "string.gsub", string.gsub, function() return string.gsub() end },
        { "string.rep", string.rep, function() return string.rep() end },
        { "string.char", string.char, function() return string.char(nil) end },
        { "string.unpack", string.unpack, function() return string.unpack() end },
        { "string.pack", string.pack, function() return string.pack() end },
        { "table.concat", table.concat, function() return table.concat() end },
        { "table.insert", table.insert, function() return table.insert() end },
        { "coroutine.create", coroutine.create, function() return coroutine.create() end },
        { "coroutine.status", coroutine.status, function() return coroutine.status() end },
        { "coroutine.close", coroutine.close, function() return coroutine.close() end },
        { "coroutine.resume", coroutine.resume, function() return coroutine.resume() end },
        { "coroutine.wrap", coroutine.wrap, function() return coroutine.wrap() end },
        { "task.cancel", task.cancel, function() return task.cancel() end },
        { "task.spawn", task.spawn, function() return task.spawn() end },
        { "task.defer", task.defer, function() return task.defer() end },
        { "task.delay", task.delay, function() return task.delay() end },
        { "task.wait", task.wait, function() return task.wait({}) end },
        { "table.unpack", table.unpack, function() return table.unpack() end },
        { "debug.info", debug.info, function() return debug.info() end },
        { "Instance.new", Instance.new, function() return Instance.new() end },
    }

    for _, item in cases do
        expectXError(item[1], item[2], item[3])
    end

    if type(loadstring) == "function" then
        expectXError("loadstring", loadstring, function()
            return loadstring()
        end)
    end
end)

check("constructor metadata", function()
    checkNativeIntegrity("Path2DControlPoint.new", Path2DControlPoint.new, "new")
    checkNativeIntegrity("UDim.new", UDim.new, "new")
    checkNativeIntegrity("UDim2.new", UDim2.new, "new")
    checkNativeIntegrity("Vector2.new", Vector2.new, "new")
    checkNativeIntegrity("Vector3.new", Vector3.new, "new")
    checkNativeIntegrity("Instance.new", Instance.new, "new")
end)

check("native function integrity catalog", function()
    local catalog = {
        { "getmetatable", getmetatable }, { "setmetatable", setmetatable }, { "tonumber", tonumber },
        { "tostring", tostring }, { "rawset", rawset }, { "rawget", rawget }, { "select", select },
        { "xpcall", xpcall }, { "assert", assert }, { "error", error }, { "pcall", pcall },
        { "type", type }, { "next", next }, { "getfenv", getfenv }, { "setfenv", setfenv },
        { "typeof", typeof }, { "gmatch", string.gmatch }, { "format", string.format },
        { "match", string.match }, { "find", string.find }, { "char", string.char },
        { "byte", string.byte }, { "gsub", string.gsub }, { "sub", string.sub }, { "rep", string.rep },
        { "unpack", string.unpack }, { "pack", string.pack }, { "concat", table.concat },
        { "insert", table.insert }, { "isyieldable", coroutine.isyieldable }, { "running", coroutine.running },
        { "create", coroutine.create }, { "status", coroutine.status }, { "yield", coroutine.yield },
        { "close", coroutine.close }, { "resume", coroutine.resume }, { "wrap", coroutine.wrap },
        { "cancel", task.cancel }, { "spawn", task.spawn }, { "defer", task.defer },
        { "delay", task.delay }, { "wait", task.wait }, { "unpack", table.unpack },
        { "info", debug.info }, { "traceback", debug.traceback },
    }
    if type(loadstring) == "function" then
        table.insert(catalog, { "loadstring", loadstring })
    end

    local baseEnvironment = getfenv(0)
    local executorEnvironment = if type(getgenv) == "function" then getgenv() else baseEnvironment
    local isCClosure = rawget(executorEnvironment, "iscclosure")
    local isLClosure = rawget(executorEnvironment, "islclosure")
    local identities = {}

    for _, item in catalog do
        local expectedName, callback = item[1], item[2]
        checkCMetadata(expectedName, callback, expectedName)
        expect(rawequal(getfenv(callback), baseEnvironment), expectedName .. " environment identity split")

        local before = getfenv(callback)
        local changed = pcall(setfenv, callback, {})
        expect(not changed, expectedName .. " accepted setfenv")
        expect(rawequal(getfenv(callback), before), expectedName .. " environment changed after failed setfenv")

        local identityText = tostring(callback)
        expect(type(identityText) == "string" and #identityText > 0, expectedName .. " tostring missing")
        expect(identityText == tostring(callback), expectedName .. " tostring was unstable")
        expect(identities[identityText] == nil, expectedName .. " reused another native identity")
        identities[identityText] = expectedName

        if type(isCClosure) == "function" then
            expect(isCClosure(callback), expectedName .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), expectedName .. " islclosure mismatch")
        end
    end
end)

check("executor closure classification", function()
    local environment = if type(getgenv) == "function" then getgenv() else getfenv(0)
    local isCClosure = rawget(environment, "iscclosure")
    local isLClosure = rawget(environment, "islclosure")

    local function localClosure()
        return 17
    end
    if isCClosure ~= nil then
        expect(type(isCClosure) == "function", "iscclosure is not callable")
        expect(isCClosure(UDim2.new) and not isCClosure(localClosure), "iscclosure classification mismatch")
    end
    if isLClosure ~= nil then
        expect(type(isLClosure) == "function", "islclosure is not callable")
        expect(not isLClosure(UDim2.new) and isLClosure(localClosure), "islclosure classification mismatch")
    end
end)

check("local closure metadata", function()
    local function localProbe(left, right, ...)
        return left, right, ...
    end
    local argumentCount, isVariadic, identity = debug.info(localProbe, "af")
    expect(argumentCount == 2, "local closure argument count mismatch")
    expect(isVariadic == true, "local closure vararg metadata mismatch")
    expect(rawequal(identity, localProbe), "local closure identity mismatch")
end)

check("function environments", function()
    expect(type(getfenv) == "function", "getfenv missing")
    expect(type(setfenv) == "function", "setfenv missing")
    local globalEnvironment = getfenv(UDim2.new)
    expect(type(globalEnvironment) == "table", "C function environment missing")

    local changedC = pcall(setfenv, UDim2.new, {})
    expect(not changedC, "setfenv changed a C closure")

    local function localClosure()
        return true
    end
    local privateEnvironment = { marker = "private" }
    setfenv(localClosure, privateEnvironment)
    expect(rawequal(getfenv(localClosure), privateEnvironment), "Luau closure environment identity split")
end)

check("legacy scheduler compatibility", function()
    local environment = if type(getgenv) == "function" then getgenv() else getfenv(0)
    local legacyWait = rawget(environment, "wait")
    local legacySpawn = rawget(environment, "spawn")
    local legacyDelay = rawget(environment, "delay")
    local legacyDefer = rawget(environment, "defer")

    for name, value in {
        wait = legacyWait,
        spawn = legacySpawn,
        delay = legacyDelay,
        defer = legacyDefer,
    } do
        if value ~= nil then
            expect(type(value) == "function", "legacy " .. name .. " is not callable")
        end
    end
end)

check("task closure metadata", function()
    checkCMetadata("task.spawn", task.spawn, "spawn")
    checkCMetadata("task.defer", task.defer, "defer")
    checkCMetadata("task.delay", task.delay, "delay")
    checkCMetadata("task.wait", task.wait, "wait")
    checkCMetadata("task.cancel", task.cancel, "cancel")
end)

check("task thread lifecycle", function()
    local ran = false
    local completedThread = task.spawn(function(left, middle, right)
        ran = left == 17 and middle == nil and right == 29
    end, 17, nil, 29)
    expect(ran, "task.spawn did not run immediately")
    expect(coroutine.status(completedThread) == "dead", "completed task.spawn thread was not dead")

    local suspendedThread = task.spawn(function()
        coroutine.yield()
    end)
    expect(coroutine.status(suspendedThread) == "suspended", "yielding task.spawn thread was not suspended")
    task.cancel(suspendedThread)
    expect(coroutine.status(suspendedThread) == "dead", "task.cancel did not close a spawned thread")

    local delayedThread = task.delay(517, function()
        error("delayed integrity callback ran before cancellation", 0)
    end)
    expect(coroutine.status(delayedThread) == "suspended", "task.delay thread was not suspended")
    task.cancel(delayedThread)
    expect(coroutine.status(delayedThread) == "dead", "task.cancel did not close a delayed thread")
end)

check("buffer and coroutine surface", function()
    -- made by Script Harbor | https://discord.gg/dTEr4ThWUS
    for _, name in {
        "create", "fromstring", "tostring", "len", "readu8", "readu16", "readi16", "readi32", "readu32",
        "readf32", "readf64", "readstring", "writeu8", "writeu16", "writei16", "writei32", "writeu32",
        "writef32", "writef64", "writestring", "fill", "copy",
    } do
        expect(type(buffer[name]) == "function", "buffer." .. name .. " missing")
    end

    for _, name in { "close", "isyieldable", "running", "status", "create", "resume", "yield" } do
        expect(type(coroutine[name]) == "function", "coroutine." .. name .. " missing")
    end

    local bytes = buffer.create(40)
    buffer.writeu8(bytes, 0, 0xFE)
    buffer.writeu16(bytes, 1, 0xBEEF)
    buffer.writei16(bytes, 3, -1234)
    buffer.writei32(bytes, 5, -123456789)
    buffer.writeu32(bytes, 9, 0x89ABCDEF)
    buffer.writef32(bytes, 13, 1.5)
    buffer.writef64(bytes, 17, math.pi)
    buffer.writestring(bytes, 25, "LPH}")
    expect(buffer.len(bytes) == 40, "buffer.len mismatch")
    expect(buffer.readu8(bytes, 0) == 0xFE, "buffer u8 mismatch")
    expect(buffer.readu16(bytes, 1) == 0xBEEF, "buffer u16 mismatch")
    expect(buffer.readi16(bytes, 3) == -1234, "buffer i16 mismatch")
    expect(buffer.readi32(bytes, 5) == -123456789, "buffer i32 mismatch")
    expect(buffer.readu32(bytes, 9) == 0x89ABCDEF, "buffer u32 mismatch")
    exact("buffer f32", buffer.readf32(bytes, 13), 1.5)
    exact("buffer f64", buffer.readf64(bytes, 17), math.pi)
    expect(buffer.readstring(bytes, 25, 4) == "LPH}", "buffer string mismatch")

    local source = buffer.fromstring("LPH}")
    local destination = buffer.create(4)
    buffer.copy(destination, 0, source, 0, 4)
    expect(buffer.tostring(destination) == "LPH}", "buffer.copy mismatch")
    buffer.fill(destination, 0, string.byte("A"), 4)
    expect(buffer.tostring(destination) == "AAAA", "buffer.fill mismatch")

    local endian = buffer.create(4)
    buffer.writeu32(endian, 0, 0x78563412)
    expect(
        buffer.readu8(endian, 0) == 0x12
            and buffer.readu8(endian, 1) == 0x34
            and buffer.readu8(endian, 2) == 0x56
            and buffer.readu8(endian, 3) == 0x78,
        "buffer little-endian representation mismatch"
    )
    local overlap = buffer.fromstring("abcdef")
    buffer.copy(overlap, 1, overlap, 0, 5)
    expect(buffer.tostring(overlap) == "aabcde", "overlapping buffer.copy mismatch")
end)

check("vector and Roblox datatype surface", function()
    expect(type(vector) == "table" and type(vector.create) == "function", "vector.create missing")
    local nativeVector = vector.create(1.25, -2.5, 3.75)
    expect(typeof(nativeVector) == "Vector3", "vector.create result type mismatch")
    exact("vector.x", nativeVector.x, 1.25)
    exact("vector.y", nativeVector.y, -2.5)
    exact("vector.z", nativeVector.z, 3.75)

    local vector2Value = Vector2.new(3, 4)
    local vector3Value = Vector3.new(1, 2, 3)
    exact("Vector2 magnitude", vector2Value.Magnitude, 5)
    exactVector2("Vector2 addition", vector2Value + Vector2.new(2, -1), 5, 3)
    expect(vector3Value.X == 1 and vector3Value.Y == 2 and vector3Value.Z == 3, "Vector3 components mismatch")
end)

check("extended Roblox datatype semantics", function()
    local transform = CFrame.new(1, 2, 3) * CFrame.Angles(0, math.pi / 2, 0)
    near("CFrame.Position.X", transform.Position.X, 1, 0.000001)
    near("CFrame.Position.Y", transform.Position.Y, 2, 0.000001)
    near("CFrame.Position.Z", transform.Position.Z, 3, 0.000001)
    local transformedPoint = transform:PointToWorldSpace(Vector3.new(1, 0, 0))
    near("CFrame point X", transformedPoint.X, 1, 0.000001)
    near("CFrame point Y", transformedPoint.Y, 2, 0.000001)
    near("CFrame point Z", transformedPoint.Z, 2, 0.000001)

    local color = Color3.fromRGB(255, 128, 0)
    near("Color3.R", color.R, 1, 0.000001)
    near("Color3.G", color.G, 128 / 255, 0.000001)
    near("Color3.B", color.B, 0, 0.000001)
    local cyan = Color3.fromHSV(0.5, 1, 1)
    near("Color3 HSV R", cyan.R, 0, 0.000001)
    near("Color3 HSV G", cyan.G, 1, 0.000001)
    near("Color3 HSV B", cyan.B, 1, 0.000001)

    local rectangle = Rect.new(Vector2.new(1, 2), Vector2.new(4, 6))
    expect(rectangle.Min == Vector2.new(1, 2) and rectangle.Max == Vector2.new(4, 6), "Rect endpoints mismatch")
    expect(rectangle.Width == 3 and rectangle.Height == 4, "Rect dimensions mismatch")
    local range = NumberRange.new(-2, 7)
    expect(range.Min == -2 and range.Max == 7, "NumberRange bounds mismatch")
end)

check("JSON serialization semantics", function()
    local httpService = game:GetService("HttpService")
    local encoded = httpService:JSONEncode({
        number = 17,
        boolean = true,
        string = "integrity",
        array = { "a", "b", "c" },
    })
    local decoded = httpService:JSONDecode(encoded)
    expect(decoded.number == 17 and decoded.boolean == true, "JSON scalar round-trip mismatch")
    expect(decoded.string == "integrity", "JSON string round-trip mismatch")
    expect(#decoded.array == 3 and decoded.array[1] == "a" and decoded.array[3] == "c", "JSON array round-trip mismatch")
end)

check("DateTime UTC semantics", function()
    local timestamp = 1704164645123
    local dateTime = DateTime.fromUnixTimestampMillis(timestamp)
    expect(dateTime.UnixTimestampMillis == timestamp, "DateTime millisecond round-trip mismatch")
    local universal = dateTime:ToUniversalTime()
    expect(
        universal.Year == 2024
            and universal.Month == 1
            and universal.Day == 2
            and universal.Hour == 3
            and universal.Minute == 4
            and universal.Second == 5
            and universal.Millisecond == 123,
        "DateTime UTC component mismatch"
    )
end)

check("Random deterministic stream", function()
    local methodOwner = Random.new(1322166622)
    checkNativeIntegrity("Random.new", Random.new, "new")
    for _, item in {
        { "NextUnitVector", methodOwner.NextUnitVector },
        { "NextInteger", methodOwner.NextInteger },
        { "NextNumber", methodOwner.NextNumber },
        { "Shuffle", methodOwner.Shuffle },
        { "Clone", methodOwner.Clone },
    } do
        checkNativeIntegrity("Random." .. item[1], item[2], item[1])
    end

    local random = Random.new(1515359100)
    local expected = {
        763,
        0.52705833430898807,
        0.44671507908619318,
        397,
        847,
        0.61786750792918488,
        788,
        81,
        0.37417195152223198,
        1008,
    }
    local actual = {
        random:NextInteger(532, 1117),
        random:NextNumber(),
        random:NextNumber(),
        random:NextInteger(299, 786),
        random:NextInteger(784, 1062),
        random:NextNumber(),
        random:NextInteger(695, 1094),
        random:NextInteger(30, 107),
        random:NextNumber(),
        random:NextInteger(999, 1013),
    }
    for index, expectedValue in expected do
        exact("Random[" .. index .. "]", actual[index], expectedValue)
    end

    local clone = random:Clone()
    exact("Random clone integer", clone:NextInteger(-1000000, 1000000), random:NextInteger(-1000000, 1000000))
    exact("Random clone number", clone:NextNumber(), random:NextNumber())

    local unit = methodOwner:NextUnitVector()
    near("Random unit vector magnitude", unit.Magnitude, 1, 0.000001)
    local shuffled = { 1, 2, 3, 4, 5, 6 }
    local shuffleResults = table.pack(methodOwner:Shuffle(shuffled))
    expect(shuffleResults.n == 0, "Random.Shuffle returned a value")
    local counts = {}
    for _, value in shuffled do
        counts[value] = (counts[value] or 0) + 1
    end
    for value = 1, 6 do
        expect(counts[value] == 1, "Random.Shuffle did not preserve a permutation")
    end
end)

check("signal and connection identity", function()
    local event = Instance.new("BindableEvent")
    local first = event.Event
    local second = event.Event
    expect(first == second, "repeated signal lookup lost semantic identity")
    expect(not rawequal(first, second), "repeated signal lookup reused raw userdata identity")
    expect(typeof(first) == "RBXScriptSignal", "signal typeof mismatch")
    local firstConnect = first.Connect
    local secondConnect = second.Connect
    expect(not rawequal(firstConnect, secondConnect), "Connect lookup reused native closure identity")
    checkNativeIntegrity("RBXScriptSignal.Connect A", firstConnect, "Connect")
    checkNativeIntegrity("RBXScriptSignal.Connect B", secondConnect, "Connect")

    local connection = first:Connect(function() end)
    local disconnect = connection.Disconnect
    checkNativeIntegrity("RBXScriptConnection.Disconnect", disconnect, "Disconnect")
    expect(connection.Connected == true, "new connection is disconnected")
    local missingSelf = pcall(connection.Disconnect)
    expect(not missingSelf, "Disconnect accepted a missing receiver")
    expect(connection.Connected == true, "missing-receiver call changed connection state")
    connection:Disconnect()
    expect(connection.Connected == false, "Disconnect did not clear Connected")
    connection:Disconnect()
    event:Destroy()
end)

check("BindableFunction invocation", function()
    local bindable = Instance.new("BindableFunction")
    bindable.OnInvoke = function(left, right)
        return left + right, nil, left * right
    end
    local sum, middle, product = bindable:Invoke(6, 7)
    expect(sum == 13 and middle == nil and product == 42, "BindableFunction return pack mismatch")
    bindable:Destroy()
end)

check("RunService context", function()
    local runService = game:GetService("RunService")
    checkNativeIntegrity("RunService.IsStudio", runService.IsStudio, "IsStudio")
    checkNativeIntegrity("RunService.IsClient", runService.IsClient, "IsClient")
    checkNativeIntegrity("RunService.IsServer", runService.IsServer, "IsServer")
    local isStudio = runService:IsStudio()
    local isClient = runService:IsClient()
    local isServer = runService:IsServer()
    expect(type(isStudio) == "boolean", "IsStudio did not return boolean")
    expect(type(isClient) == "boolean", "IsClient did not return boolean")
    expect(type(isServer) == "boolean", "IsServer did not return boolean")
    expect(not (isClient and isServer) or isStudio, "non-Studio runtime reports both client and server")
    expect(not pcall(runService.IsStudio), "IsStudio accepted dot-call without receiver")
    expect(not pcall(runService.IsClient), "IsClient accepted dot-call without receiver")
    expect(not pcall(runService.IsServer), "IsServer accepted dot-call without receiver")
end)

check("service and instance identity", function()
    expect(typeof(game) == "Instance" and game.ClassName == "DataModel", "game is not a DataModel Instance")
    expect(game.Parent == nil and workspace.Parent == game, "DataModel hierarchy mismatch")
    expect(type(game.Name) == "string" and #game.Name > 0, "DataModel Name missing")
    expect(tostring(game) == game.Name, "DataModel tostring identity mismatch")
    local dataModelChildren = game:GetChildren()
    expect(type(dataModelChildren) == "table", "DataModel:GetChildren did not return a table")
    expect(table.find(dataModelChildren, workspace) ~= nil, "Workspace missing from DataModel children")
    expect(not pcall(game.GetChildren), "GetChildren accepted a missing receiver")

    local serviceNames = { "Workspace", "RunService", "HttpService", "StarterGui" }
    for _, serviceName in serviceNames do
        local first = game:GetService(serviceName)
        local second = game:GetService(serviceName)
        expect(typeof(first) == "Instance", serviceName .. " is not an Instance")
        expect(rawequal(first, second), serviceName .. " identity changed between lookups")
        expect(first:IsA("Instance"), serviceName .. " failed IsA('Instance')")
    end

    local source = Instance.new("Folder")
    source.Name = "HarborIntegrityProbe"
    source:SetAttribute("number", 123)
    local child = Instance.new("StringValue")
    child.Name = "Child"
    child.Value = "ok"
    child.Parent = source
    local clone = source:Clone()
    expect(clone ~= source and clone.Name == source.Name, "Instance clone identity mismatch")
    expect(clone:GetAttribute("number") == 123, "Instance clone lost attribute")
    local cloneChild = clone:FindFirstChild("Child")
    expect(cloneChild ~= nil and cloneChild.Value == "ok", "Instance clone lost child state")
    clone:Destroy()
    source:Destroy()
end)

check("six-object signal integrity", function()
    local firstFolder = Instance.new("Folder")
    local secondFolder = Instance.new("Folder")
    local runServiceThroughWorkspace = workspace.Parent:GetService("RunService")
    local runServiceThroughGame = game:GetService("RunService")
    local objects = {
        game,
        workspace,
        firstFolder,
        secondFolder,
        runServiceThroughWorkspace,
        runServiceThroughGame,
    }

    for index, object in objects do
        local firstChanged = object.Changed
        local secondChanged = object.Changed
        expect(firstChanged == secondChanged, "signal group " .. index .. " lost semantic identity")
        expect(not rawequal(firstChanged, secondChanged), "signal group " .. index .. " reused raw wrapper identity")
        expect(typeof(firstChanged) == "RBXScriptSignal", "signal group " .. index .. " typeof mismatch")

        local firstConnect = firstChanged.Connect
        local secondConnect = secondChanged.Connect
        expect(not rawequal(firstConnect, secondConnect), "signal group " .. index .. " reused Connect identity")
        checkNativeIntegrity("signal group " .. index .. " Connect A", firstConnect, "Connect")
        checkNativeIntegrity("signal group " .. index .. " Connect B", secondConnect, "Connect")

        local descendantRemoving = object.DescendantRemoving
        local connection = firstConnect(descendantRemoving, function() end)
        expect(connection.Connected, "signal group " .. index .. " connection began disconnected")
        local disconnect = connection.Disconnect
        checkNativeIntegrity("signal group " .. index .. " Disconnect", disconnect, "Disconnect")
        local missingSelf = pcall(disconnect)
        expect(not missingSelf and connection.Connected, "signal group " .. index .. " missing-self Disconnect mismatch")
        disconnect(connection)
        expect(not connection.Connected, "signal group " .. index .. " Disconnect did not update state")

        if index == 4 then
            checkNativeIntegrity("Instance.WaitForChild", object.WaitForChild, "WaitForChild")
        end
    end

    firstFolder:Destroy()
    secondFolder:Destroy()
end)

check("attribute snapshot and reparenting", function()
    local firstParent = Instance.new("Folder")
    local secondParent = Instance.new("Folder")
    local child = Instance.new("Folder")
    child.Name = "IntegrityChild"
    child:SetAttribute("label", "verified")
    child:SetAttribute("revision", 100)

    local snapshot = child:GetAttributes()
    expect(snapshot.label == "verified" and snapshot.revision == 100, "attribute snapshot mismatch")
    snapshot.label = "changed"
    expect(child:GetAttribute("label") == "verified", "attribute snapshot aliased live state")

    child.Parent = firstParent
    expect(firstParent:FindFirstChild("IntegrityChild") == child, "first parent lookup mismatch")
    child.Parent = secondParent
    expect(firstParent:FindFirstChild("IntegrityChild") == nil, "old parent retained reparented child")
    expect(secondParent:FindFirstChild("IntegrityChild") == child and child.Parent == secondParent, "new parent lookup mismatch")
    firstParent:Destroy()
    secondParent:Destroy()
end)

check("Enum behavior", function()
    local enumType = Enum.HumanoidStateType
    checkNativeIntegrity("EnumType.FromName", enumType.FromName, "FromName")
    checkNativeIntegrity("EnumType.FromValue", enumType.FromValue, "FromValue")
    expect(not rawequal(enumType.FromName, enumType.FromName), "FromName lookup should produce a fresh closure")
    expect(not rawequal(enumType.FromValue, enumType.FromValue), "FromValue lookup should produce a fresh closure")
    expect(enumType:FromName("X") == nil, "unknown Enum name did not return nil")
    expect(enumType:FromValue(0) == Enum.HumanoidStateType.FallingDown, "Enum value 0 mismatch")
    expect(typeof(Enum.HumanoidStateType.FallingDown) == "EnumItem", "Enum item typeof mismatch")
    expect(not pcall(enumType.FromName), "FromName accepted a missing receiver")
    expect(not pcall(enumType.FromValue), "FromValue accepted a missing receiver")
end)

check("Instance lifecycle", function()
    local folder = Instance.new("Folder")
    checkNativeIntegrity("Instance.IsA", folder.IsA, "IsA")
    checkCMetadata("Instance.Destroy", folder.Destroy, "Destroy")
    checkCMetadata("Instance.GetChildren", folder.GetChildren, "GetChildren")
    checkCMetadata("DataModel.GetService", game.GetService, "GetService")
    folder.Name = "AntiEnvFolder"
    expect(folder:IsA("Folder"), "Folder:IsA('Folder') failed")
    expect(folder:IsA("Instance"), "Folder:IsA('Instance') failed")
    expect(not folder:IsA("Part"), "Folder:IsA('Part') succeeded")
    folder:SetAttribute("marker", 17)
    folder:Destroy()
    expect(folder.Parent == nil, "destroyed reference retained Parent")
    expect(folder.Name == "AntiEnvFolder", "destroyed reference lost Name")
    expect(folder:GetAttribute("marker") == 17, "destroyed reference lost attributes")
    expect(#folder:GetChildren() == 0, "destroyed reference returned children")
end)

check("destroyed parent behavior", function()
    local parent = Instance.new("Folder")
    parent.Name = "DestroyedParent"
    parent:Destroy()

    local assignedChild = Instance.new("Folder")
    assignedChild.Name = "AssignedChild"
    local assigned = pcall(function()
        assignedChild.Parent = parent
    end)
    local constructed, constructedChild = pcall(Instance.new, "Folder", parent)

    expect(assigned and assignedChild.Parent == parent, "assignment rejected a destroyed parent reference")
    expect(constructed and constructedChild.Parent == parent, "Instance.new rejected a destroyed parent reference")
    expect(parent:FindFirstChild("AssignedChild") == assignedChild, "destroyed parent lost assigned child")
    expect(#parent:GetChildren() == 2, "destroyed parent child registry mismatch")

    assignedChild:Destroy()
    constructedChild:Destroy()
end)

check("Enum Axis behavior", function()
    local axis = Enum.Axis.X
    expect(axis.Name == "X" and axis.Value == 0, "Enum.Axis.X fields mismatch")
    expect(axis.EnumType == Enum.Axis, "Enum.Axis.X EnumType mismatch")
    expect(typeof(axis) == "EnumItem" and tostring(axis) == "Enum.Axis.X", "Enum.Axis.X identity mismatch")
    expect(axis:IsA("Axis"), "Enum.Axis.X failed IsA('Axis')")
    expect(not axis:IsA("EnumItem") and not axis:IsA("X"), "Enum.Axis.X accepted an invalid IsA class")
    expect(Enum.Axis:FromName("X") == axis, "Enum.Axis FromName mismatch")
    expect(Enum.Axis:FromValue(0) == axis, "Enum.Axis FromValue mismatch")
    expect(Enum.Axis:FromName("__missing") == nil, "Enum.Axis accepted an unknown name")
    expect(Enum.Axis:FromValue(-999) == nil, "Enum.Axis accepted an unknown value")
end)

check("Path2D release-729 precision", function()
    local holder = Instance.new("ScreenGui")
    holder.Name = "LuraphAntiEnvReplica"
    holder.Parent = game:GetService("StarterGui")
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(100, 100)
    frame.Parent = holder
    local path = Instance.new("Path2D")
    path.Parent = frame
    local zero = UDim2.new()

    local ok, result = pcall(function()
        path:SetControlPoints({
            Path2DControlPoint.new(UDim2.new(0.125, -5, 0, -2), UDim2.new(0, 4, 0, 7), zero),
            Path2DControlPoint.new(UDim2.new(0, -9, 0.1875, 1), zero, UDim2.new(0, 7, 0, 6)),
            Path2DControlPoint.new(UDim2.new(0, 3, 0.25, -8), UDim2.new(0, 4, 0, -2), zero),
            Path2DControlPoint.new(UDim2.new(0, 0, 0, -1), UDim2.new(0, 5, 0, -7), zero),
            Path2DControlPoint.new(UDim2.new(0, -3, 0.25, -6), zero, zero),
        })
        return {
            length = path:GetLength(),
            tangent = path:GetTangentOnCurve(0.699999988079071),
            arcPositionA = path:GetPositionOnCurveArcLength(0.7142857313156128),
            arcPositionB = path:GetPositionOnCurveArcLength(0.8888888955116272),
            arcTangentA = path:GetTangentOnCurveArcLength(0.8666666746139526),
            arcTangentB = path:GetTangentOnCurveArcLength(0.6153846383094788),
            endpoint = path:GetPositionOnCurveArcLength(1),
        }
    end)

    holder:Destroy()
    expect(ok, result)
    near("Path2D length", result.length, 86.37268829345703, 0.00001)
    nearVector2("Path2D tangent", result.tangent, -7.19999885559082, 1.1999969482421875, 0.0000001)
    nearUDim2("Path2D arc A", result.arcPositionA, 0.030102645978331566, 0, -0.01087619736790657, 0, 0.00000005)
    nearUDim2("Path2D arc B", result.arcPositionB, -0.015763826668262482, 0, 0.09509218484163284, 0, 0.00000005)
    nearVector2("Path2D arc tangent A", result.arcTangentA, -3, 20, 0.0000001)
    nearVector2("Path2D arc tangent B", result.arcTangentB, 0.8667373657226563, -35.676513671875, 0.0000001)
    nearUDim2("Path2D endpoint wrap", result.endpoint, 0.07500000298023224, 0, -0.019999999552965164, 0, 0.00000005)
end)
