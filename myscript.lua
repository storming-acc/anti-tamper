-- VM Test Suite for Luau Obfuscators
-- Run this on your original script, then on the obfuscated output.

local testsPassed = 0
local testsFailed = 0

local function assertEqual(actual, expected, testName)
    if actual == expected then
        testsPassed = testsPassed + 1
        print(("[PASS] %s"):format(testName))
    else
        testsFailed = testsFailed + 1
        warn(("[FAIL] %s | Expected: %s, Got: %s"):format(testName, tostring(expected), tostring(actual)))
    end
end

-- 1. Basic arithmetic and string operations
assertEqual(5 + 10, 15, "Integer Addition")
assertEqual("Hello" .. " " .. "World", "Hello World", "String Concatenation")

-- 2. Control flow (if/else, loops)
local function controlFlowTest(n)
    if n > 5 then return "large" elseif n == 5 then return "equal" else return "small" end
end
assertEqual(controlFlowTest(10), "large", "Control Flow (if)")
assertEqual(controlFlowTest(5), "equal", "Control Flow (elseif)")

local sum = 0
for i = 1, 10 do sum = sum + i end
assertEqual(sum, 55, "For Loop Summation")

-- 3. Function and closure behavior
local function makeCounter()
    local count = 0
    return function() count = count + 1; return count end
end
local counter = makeCounter()
counter(); counter()
assertEqual(counter(), 3, "Closure State Preservation")

-- 4. Table operations (array and dictionary)
local t = {10, 20, 30}
table.insert(t, 40)
assertEqual(#t, 4, "Table Length")
assertEqual(t[#t], 40, "Table Indexing")

local dict = {name = "Luau", version = 1}
assertEqual(dict.name, "Luau", "Dictionary Access")

-- 5. Metatables and metamethods
local mt = {__add = function(a, b) return a.value + b.value end}
local obj1 = setmetatable({value = 10}, mt)
local obj2 = setmetatable({value = 20}, mt)
assertEqual(obj1 + obj2, 30, "Metamethod (__add)")

-- 6. Multiple return values and varargs
local function multiReturn() return 1, 2, 3 end
local a, b, c = multiReturn()
assertEqual(a + b + c, 6, "Multiple Returns")

-- 7. Error handling (pcall)
local success, err = pcall(function() error("test error") end)
assertEqual(success, false, "pcall Catches Errors")
assertEqual(type(err), "string", "Error Object Type")

-- 8. Coroutines
local co = coroutine.create(function(x)
    local y = coroutine.yield(x + 1)
    return y * 2
end)
local _, firstYield = coroutine.resume(co, 10)
assertEqual(firstYield, 11, "Coroutine Yield Value")
local _, finalResult = coroutine.resume(co, 5)
assertEqual(finalResult, 10, "Coroutine Resume Value")

-- Summary
print(("\n=== Results: %d Passed, %d Failed ==="):format(testsPassed, testsFailed))
if testsFailed > 0 then
    warn("VM may be misbehaving. Check failed tests above.")
else
    print("All core tests passed. VM appears functional for these constructs.")
end