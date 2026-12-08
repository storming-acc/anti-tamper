local _ENV = (getfenv and getfenv()) or _ENV
local unpackFn = (table and table.unpack) or unpack
local gmatch = string.gmatch
local rand = math.random

-- 1. Control-flow / state-machine integrity loop
do
    local valid = "ho"
    for i = 0, 6 do
        if i == 0 then
            if valid ~= "ho" then
                while true do end
            end
            valid = false
        elseif i == 1 then
            if valid == false then
                -- pass
            end
        elseif i == 2 then
            valid = true
        elseif i == 3 then
            if valid ~= true then
                while true do end
            end
        elseif i == 4 then
            valid = false
        elseif i == 5 then
            if valid ~= false then
                while true do end
            end
        elseif i == 6 then
            valid = false
        end
    end
end

-- 2. pcall execution sanity probe
local valid = true
local function onTamper()
    error("Tamper Detected!")
end

do
    local pcallRan = false
    local ok = pcall(function()
        pcallRan = true
    end)
    if ok then
        ok = pcallRan
    end
    -- Note: in the original obfuscated script, `ok` is computed here and then discarded.
end

-- 3 & 4. Anti-beautifier (line number) + pcall / error / unpack integrity loop
-- Both error triggers are kept on the same line to mirror the minified 1-line script;
-- splitting them across lines (e.g. via beautification) will cause `line1 ~= line2`.
local function errFunc1() return "1SlFUT9lC" / (13491848 - ("nou0" ^ 3661744)) end; local function errFunc2() return "rwErg9" / (8837315 - ("n4kcN5t7UysH" ^ 14935625)) end

local _, errMsg = pcall(errFunc1)
local line1 = tonumber(gmatch(tostring(errMsg), ":(%d*):")())

local iterations = rand(3, 65)
local sumActual = 0
local sumExpected = 0

for iter = 1, iterations do
    local arrLen = rand(1, 100)
    local expectedVal = rand(0, 255)
    local targetIdx = rand(1, arrLen)
    local shouldError = (rand(1, 2) == 1)
    local fakeErrMsg = tostring(errMsg):gsub(":(%d*):", ":" .. tostring(rand(0, 10000)) .. ":")

    local function testFn()
        if rand(1, 2) == 1 or iter == iterations then
            local _, err2 = pcall(errFunc2)
            local line2 = tonumber(gmatch(tostring(err2), ":(%d*):")())
            valid = valid and (line1 == line2)
        end

        if shouldError then
            error(fakeErrMsg, 0)
        end

        local arr = {}
        for k = 1, arrLen do
            arr[k] = rand(0, 255)
        end
        arr[targetIdx] = expectedVal
        return unpackFn(arr)
    end

    local results = { pcall(testFn) }
    if shouldError then
        valid = valid and (results[1] == false) and (results[2] == fakeErrMsg)
    else
        valid = valid and results[1]
        sumActual = (sumActual + results[targetIdx + 1]) % 256
        sumExpected = (sumExpected + expectedVal) % 256
    end
end

valid = valid and (sumActual == sumExpected)

-- 5. Tamper response (hangs even if `error` is hooked to a no-op)
if not valid then
    return (function()
        while true do
            _ENV.l1, _ENV.l2 = _ENV.l2, _ENV.l1
            onTamper()
        end
    end)()
end

