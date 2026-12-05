local function runIntegrityChecks()
    if type(game) == "userdata" or type(game) == "table" then
        do
            local debugMode = false
            local environment = getfenv(1)
            local debugLibrary = debug
            local debugInfo = debugLibrary and debugLibrary.info
            local protectedCall = pcall
            local extendedProtectedCall = xpcall
            local valueType = type
            local robloxType = typeof or valueType
            local toString = tostring
            local rawGet = rawget
            local rawSet = rawset
            local rawEqual = rawequal
            local getEnvironment = getfenv
            local setEnvironment = setfenv
            local getMetatable = getmetatable
            local setMetatable = setmetatable
            local selectValues = select
            local nextEntry = next
            local findString = string and string.find
            local subString = string and string.sub
            local wrapCoroutine = coroutine and coroutine.wrap
            local spawnTask = task and task.spawn
            local waitTask = task and task.wait
            local randomNumber = math and math.random
            local robloxGame = game
            local isCClosure = rawGet(environment, "iscclosure") or environment.iscclosure
            local isLuaClosure = rawGet(environment, "islclosure") or environment.islclosure
            local cloneFunction = rawGet(environment, "clonefunction") or environment.clonefunction
            local getUpvalues = debugLibrary and (rawGet(debugLibrary, "getupvalues") or debugLibrary.getupvalues)

            local function fail(message)
                if debugMode then
                    warn("[Anti-Tamper Triggered]: " .. toString(message))
                    return
                end
                if setEnvironment then
                    protectedCall(setEnvironment, 1, {})
                    protectedCall(setEnvironment, 0, {})
                end
                return
            end

            if
                not (
                    debugInfo
                    and protectedCall
                    and extendedProtectedCall
                    and valueType
                    and toString
                    and rawGet
                    and rawEqual
                    and getEnvironment
                    and setEnvironment
                    and selectValues
                    and findString
                    and wrapCoroutine
                )
            then
                fail("Missing core Luau primitives")
            end

            local function luaProbe(first, second, third)
                return first, second, third
            end

            local function checkLuaProbe()
                local source, line, name, argumentCount, isVariadic = debugInfo(luaProbe, "slna")
                if source == "[C]" or argumentCount ~= 3 or isVariadic ~= false then
                    fail("debug.info spoofing detected on Luau probe")
                end
                local ok = protectedCall(setEnvironment, luaProbe, getEnvironment(luaProbe))
                if not ok then
                    fail("setfenv broken on Luau probe")
                end
            end

            checkLuaProbe()

            local function checkNativeFunction(callback, name, forceError)
                if valueType(callback) ~= "function" then
                    fail(name .. " is not a function")
                    return false
                end

                local source, line, reportedName, argumentCount, isVariadic = debugInfo(callback, "slna")
                if source ~= "[C]" or line ~= -1 or argumentCount ~= 0 or isVariadic ~= true then
                    fail(name .. " failed C-closure signature check")
                    return false
                end
                if reportedName ~= "" and reportedName ~= name then
                    fail(name .. " has mismatched debug name: " .. toString(reportedName))
                    return false
                end

                if valueType(isCClosure) == "function" then
                    if not isCClosure(callback) or isCClosure(luaProbe) then
                        fail(name .. " failed iscclosure check")
                        return false
                    end
                end
                if valueType(isLuaClosure) == "function" then
                    if isLuaClosure(callback) or not isLuaClosure(luaProbe) then
                        fail(name .. " failed islclosure check")
                        return false
                    end
                end
                if valueType(getUpvalues) == "function" then
                    local ok, upvalues = protectedCall(getUpvalues, callback)
                    if ok and valueType(upvalues) == "table" and nextEntry(upvalues) ~= nil then
                        fail(name .. " has non-empty Luau upvalues (newcclosure/hook detected)")
                        return false
                    end
                end
                if protectedCall(setEnvironment, callback, getEnvironment(0)) == true then
                    fail(name .. " accepted setfenv (Luau hook)")
                    return false
                end

                if forceError then
                    local firstOk, firstError = protectedCall(callback)
                    local secondOk, secondError = protectedCall(callback)
                    if
                        not (
                            firstOk == false
                            and secondOk == false
                            and valueType(firstError) == "string"
                            and valueType(secondError) == "string"
                        )
                    then
                        fail(name .. " did not error on empty call")
                        return false
                    end
                    if
                        findString(secondError, "dead coroutine")
                        or subString(firstError, -18) ~= subString(secondError, -18)
                    then
                        fail(name .. " failed double-fault test (coroutine.wrap hook detected)")
                        return false
                    end
                end

                return true
            end

            local function checkErrorStack(callback, name, hasArgument, argument)
                local originatingFunction
                local callerFunction
                local hasLuaFrame = false
                local invokeTarget

                invokeTarget = function()
                    local result
                    if hasArgument then
                        result = callback(argument)
                    else
                        result = callback()
                    end
                    return result
                end

                local ok = extendedProtectedCall(invokeTarget, function()
                    originatingFunction = debugInfo(2, "f")
                    callerFunction = debugInfo(3, "f")
                    for level = 2, 8 do
                        local source, frameFunction = debugInfo(level, "sf")
                        if not source then
                            break
                        end
                        if rawEqual(frameFunction, invokeTarget) then
                            break
                        end
                        if source ~= "[C]" then
                            hasLuaFrame = true
                            break
                        end
                    end
                end)

                if ok then
                    fail(name .. " swallowed intentional error during stack probe")
                    return false
                end
                if hasLuaFrame then
                    fail(name .. " exposed a Luau hook frame on the error stack")
                    return false
                end
                if not rawEqual(originatingFunction, callback) then
                    fail(name .. " error originated from trampoline/backup closure (hookfunction detected)")
                    return false
                end
                if not rawEqual(callerFunction, invokeTarget) then
                    fail(name .. " stack depth mismatch (newcclosure wrapper detected)")
                    return false
                end
                return true
            end

            if
                valueType(cloneFunction) == "function"
                and checkNativeFunction(cloneFunction, "clonefunction", true)
                and checkErrorStack(cloneFunction, "clonefunction", false, nil)
            then
                debugInfo = cloneFunction(debugInfo)
                rawGet = cloneFunction(rawGet)
                rawEqual = cloneFunction(rawEqual)
                valueType = cloneFunction(valueType)
                toString = cloneFunction(toString)
            end

            local nativeFunctions = {
                { fn = debugInfo, name = "info", forceErr = true, originCheck = true, hasArg = false },
                { fn = rawGet, name = "rawget", forceErr = true, originCheck = true, hasArg = false },
                { fn = rawEqual, name = "rawequal", forceErr = true, originCheck = true, hasArg = false },
                { fn = valueType, name = "type", forceErr = true, originCheck = true, hasArg = false },
                { fn = toString, name = "tostring", forceErr = true, originCheck = true, hasArg = false },
                { fn = selectValues, name = "select", forceErr = true, originCheck = true, hasArg = false },
                { fn = findString, name = "find", forceErr = true, originCheck = true, hasArg = false },
                { fn = wrapCoroutine, name = "wrap", forceErr = true, originCheck = true, hasArg = false },
                { fn = setEnvironment, name = "setfenv", forceErr = true, originCheck = false, hasArg = false },
                {
                    fn = getEnvironment,
                    name = "getfenv",
                    forceErr = false,
                    originCheck = false,
                    hasArg = true,
                    arg = -1,
                },
                { fn = protectedCall, name = "pcall", forceErr = false, originCheck = false, hasArg = false },
                { fn = extendedProtectedCall, name = "xpcall", forceErr = false, originCheck = false, hasArg = false },
            }

            local functionAddresses = {}
            for index = 1, #nativeFunctions do
                local entry = nativeFunctions[index]
                functionAddresses[index] = toString(entry.fn)
            end

            local function checkRuntimeIntegrity()
                checkLuaProbe()
                for index = 1, #nativeFunctions do
                    local entry = nativeFunctions[index]
                    checkNativeFunction(entry.fn, entry.name, entry.forceErr)
                    if entry.originCheck then
                        checkErrorStack(entry.fn, entry.name, entry.hasArg, entry.arg)
                    end
                    if toString(entry.fn) ~= functionAddresses[index] then
                        fail(entry.name .. " memory address changed at runtime")
                    end
                end
                local currentEnvironment = getEnvironment(1)
                if not rawEqual(currentEnvironment.tostring, toString) then
                    if rawGet(currentEnvironment, "tostring") ~= nil then
                        fail("Global tostring was shadowed in environment")
                    end
                end
            end

            checkRuntimeIntegrity()

            local originalIndex
            local originalNamecall

            local function checkGameMetamethods()
                if not robloxGame or robloxType(robloxGame) ~= "Instance" then
                    return
                end

                local currentIndex
                local currentNamecall
                local indexHasLuaFrame = false
                local namecallHasLuaFrame = false
                local indexProbe
                local namecallProbe

                indexProbe = function()
                    local result = robloxGame.___anti_tamper_idx_probe_991___
                    return result
                end

                namecallProbe = function()
                    local receiver = robloxGame
                    local callback = receiver.___anti_tamper_nc_probe_991___
                    return callback(receiver)
                end

                extendedProtectedCall(indexProbe, function()
                    currentIndex = debugInfo(2, "f")
                    for level = 2, 8 do
                        local source, frameFunction = debugInfo(level, "sf")
                        if not source or rawEqual(frameFunction, indexProbe) then
                            break
                        end
                        if source ~= "[C]" then
                            indexHasLuaFrame = true
                            break
                        end
                    end
                end)

                extendedProtectedCall(namecallProbe, function()
                    currentNamecall = debugInfo(2, "f")
                    for level = 2, 8 do
                        local source, frameFunction = debugInfo(level, "sf")
                        if not source or rawEqual(frameFunction, namecallProbe) then
                            break
                        end
                        if source ~= "[C]" then
                            namecallHasLuaFrame = true
                            break
                        end
                    end
                end)

                if indexHasLuaFrame or namecallHasLuaFrame then
                    fail("Luau spy frame detected inside game __index or __namecall")
                end
                if valueType(currentIndex) ~= "function" or valueType(currentNamecall) ~= "function" then
                    fail("Failed to resolve native game metamethods")
                    return
                end
                if not originalIndex then
                    originalIndex = currentIndex
                    originalNamecall = currentNamecall
                else
                    if not rawEqual(currentIndex, originalIndex) or not rawEqual(currentNamecall, originalNamecall) then
                        fail("game metamethod closure changed at runtime (hookmetamethod detected)")
                    end
                end
            end

            checkGameMetamethods()

            local function honeypotTouched()
                fail("Memory scanner / getgc / upvalue dumper touched honeypot table")
            end

            local honeypot = setMetatable({
                AuthToken = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9",
                WebhookUrl = "https://discord.com/api/webhooks/1092837465/secret",
            }, {
                __tostring = honeypotTouched,
                __index = honeypotTouched,
                __newindex = honeypotTouched,
                __len = honeypotTouched,
                __iter = honeypotTouched,
            })

            local function verifyWhitelistSignatureHttps(action)
                if action == "verify_whitelist_signature_https" then
                    return rawGet(honeypot, "AuthToken"), "https://api.scriptauth.io/v2/validate"
                end
                return nil
            end

            if spawnTask and waitTask then
                spawnTask(function()
                    while true do
                        waitTask(randomNumber(3, 6))
                        checkRuntimeIntegrity()
                        checkGameMetamethods()
                        if
                            valueType(verifyWhitelistSignatureHttps) ~= "function"
                            or valueType(rawGet(honeypot, "AuthToken")) ~= "string"
                        then
                            fail("Honeypot upvalue was stripped or modified")
                        end
                    end
                end)
            end
        end
        print("Catph Load Done")
    end
    return 0
end

local ok, result = pcall(runIntegrityChecks)
if not ok or result == 80 then
    if type(error) == "function" then
        error(80, 0)
    end
    return
end

print("Layer")
