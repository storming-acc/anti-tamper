return (function(...)
    local luaType = type
    local protectedCall = pcall
    local protectedCallWithHandler = xpcall
    local toString = tostring
    local raiseError = error
    local emitWarning = warn
    local stringLibrary = string
    local tableLibrary = table
    local mathLibrary = math
    local rawEqual = rawequal
    if
        not (luaType(stringLibrary) == "table")
        or not (luaType(tableLibrary) == "table")
        or not (luaType(mathLibrary) == "table")
    then
        if emitWarning then
            emitWarning("[DEX] Internal Error: stdlib unavailable")
        end
        raiseError("[DEX] Internal Error")
    end
    local robloxGame = game
    local instanceLibrary = Instance
    if not robloxGame or not (luaType(robloxGame) == "userdata") then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        do
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    if not instanceLibrary or not (luaType(instanceLibrary) == "table") then
        if emitWarning then
            emitWarning("[DEX] Internal Error")
        end
        do
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    if _G and luaType(_G) == "table" then
        if not (_G.pcall == nil) and not rawEqual(_G.pcall, protectedCall) then
            if emitWarning then
                emitWarning("[DEX] Internal Error")
            end
            raiseError("[DEX] Internal Error")
        end
        if not (_G.type == nil) and not rawEqual(_G.type, luaType) then
            if emitWarning then
                emitWarning("[DEX] Internal Error")
            end
            raiseError("[DEX] Internal Error")
        end
        if not (_G.error == nil) and not rawEqual(_G.error, raiseError) then
            if emitWarning then
                emitWarning("[DEX] Internal Error")
            end
            raiseError("[DEX] Internal Error")
        end
        if not (_G.tostring == nil) and not rawEqual(_G.tostring, toString) then
            if emitWarning then
                emitWarning("[DEX] Internal Error")
            end
            raiseError("[DEX] Internal Error")
        end
    end
    local executorGlobals = nil
    local runtimeGlobals = nil
    if luaType(getgenv) == "function" then
        local executorGlobalsSucceeded, executorGlobalsResult = protectedCall(getgenv)
        if executorGlobalsSucceeded then
            executorGlobals = executorGlobalsResult
        end
    end
    if luaType(getrenv) == "function" then
        local runtimeGlobalsSucceeded, runtimeGlobalsResult = protectedCall(getrenv)
        if runtimeGlobalsSucceeded then
            runtimeGlobals = runtimeGlobalsResult
        end
    end
    if executorGlobals ~= nil and luaType(executorGlobals) == "table" then
        if executorGlobals.type ~= nil and luaType(executorGlobals.type) ~= "function" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        if executorGlobals.pcall ~= nil and luaType(executorGlobals.pcall) ~= "function" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        if executorGlobals.error ~= nil and luaType(executorGlobals.error) ~= "function" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
    end
    do
        local userdataProbePassed = true
        if luaType(robloxGame) == "userdata" then
            local userdataProbeSucceeded, userdataProbeResult = protectedCall(VdjmTKrow, robloxGame, "_dex_probe_")
            if userdataProbeSucceeded and userdataProbeResult ~= nil then
                userdataProbePassed = false
            end
        end
        if not userdataProbePassed then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    local httpService = nil
    do
        local httpServiceLookupSucceeded, httpServiceResult = protectedCall(function()
            return robloxGame:GetService("HttpService")
        end)
        if httpServiceLookupSucceeded and httpServiceResult ~= nil then
            httpService = httpServiceResult
            if luaType(httpService) ~= "userdata" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                do
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
        end
    end
    local runService = nil
    local playersService = nil
    do
        local runServiceLookupSucceeded, runServiceResult = protectedCall(function()
            return robloxGame:GetService("RunService")
        end)
        if not runServiceLookupSucceeded or runServiceResult == nil or luaType(runServiceResult) ~= "userdata" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        runService = runServiceResult
    end
    do
        local playersLookupSucceeded, playersServiceResult = protectedCall(function()
            return robloxGame:GetService("Players")
        end)
        if not playersLookupSucceeded or playersServiceResult == nil or luaType(playersServiceResult) ~= "userdata" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        playersService = playersServiceResult
    end
    local placeId = nil
    local gameId = nil
    do
        local placeIdLookupSucceeded, placeIdResult = protectedCall(function()
            return robloxGame.PlaceId
        end)
        if not placeIdLookupSucceeded or luaType(placeIdResult) ~= "number" or placeIdResult < 1 then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        placeId = placeIdResult
    end
    do
        local gameIdLookupSucceeded, gameIdResult = protectedCall(function()
            return robloxGame.GameId
        end)
        if not gameIdLookupSucceeded or luaType(gameIdResult) ~= "number" or gameIdResult < 1 then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        gameId = gameIdResult
    end
    local chatServiceAvailable = false
    local chatService = nil
    do
        local textChatLookupSucceeded, textChatServiceResult = protectedCall(function()
            return robloxGame:GetService("TextChatService")
        end)
        if
            textChatLookupSucceeded
            and textChatServiceResult ~= nil
            and luaType(textChatServiceResult) == "userdata"
        then
            chatServiceAvailable = true
            chatService = textChatServiceResult
        end
    end
    if not chatServiceAvailable then
        do
            local legacyChatLookupSucceeded, legacyChatServiceResult = protectedCall(function()
                return robloxGame:GetService("Chat")
            end)
            if
                legacyChatLookupSucceeded
                and legacyChatServiceResult ~= nil
                and luaType(legacyChatServiceResult) == "userdata"
            then
                chatServiceAvailable = true
                chatService = legacyChatServiceResult
            end
        end
    end
    if not chatServiceAvailable then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        do
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    local robloxWorkspace = workspace
    if robloxWorkspace ~= nil and luaType(robloxWorkspace) == "userdata" then
        do
            local gravityLookupSucceeded, gravityValue = protectedCall(function()
                return robloxWorkspace.Gravity
            end)
            if gravityLookupSucceeded and gravityValue ~= nil and luaType(gravityValue) == "number" then
                if gravityValue < 50 or gravityValue > 500 then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    do
                        if emitWarning then
                            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                        end
                        return
                    end
                end
            end
        end
    end
    local taskLibrary = task
    if taskLibrary ~= nil and luaType(taskLibrary) == "table" then
        if
            luaType(taskLibrary.wait) ~= "function"
            or luaType(taskLibrary.spawn) ~= "function"
            or luaType(taskLibrary.defer) ~= "function"
        then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            do
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        if executorGlobals ~= nil and luaType(executorGlobals) == "table" then
            if executorGlobals.task ~= nil and luaType(executorGlobals.task) == "table" then
                if not rawEqual(executorGlobals.task.wait, taskLibrary.wait) then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    do
                        if emitWarning then
                            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                        end
                        return
                    end
                end
            end
        end
    end
    local nativeEnvironment = nil
    do
        local nativeEnvironmentSucceeded, nativeEnvironmentResult = protectedCall(getrenv)
        if nativeEnvironmentSucceeded and luaType(nativeEnvironmentResult) == "table" then
            nativeEnvironment = nativeEnvironmentResult
        end
    end
    if nativeEnvironment == nil then
        nativeEnvironment = _G
    end
    local getMetatable = rawget(nativeEnvironment, "getmetable")
    local setMetatable = rawget(nativeEnvironment, "setmetable")
    local rawGet = rawget(nativeEnvironment, "rawget")
    local rawSet = rawget(nativeEnvironment, "rawset")
    local selectValue = rawget(nativeEnvironment, "select")
    local getEnvironment = rawget(nativeEnvironment, "getfenv")
    local setEnvironment = rawget(nativeEnvironment, "setfenv")
    if setMetatable ~= nil and getMetatable ~= nil then
        local metatableProbeSucceeded, metatableProbeError = protectedCall(function()
            local protectedTable = {}
            local guardMetatable = {
                __metatable = "dex_guard",
                __index = function()
                    raiseError("dex_guard")
                end,
            }
            setMetatable(protectedTable, guardMetatable)
            if getMetatable(protectedTable) ~= "dex_guard" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            if protectedCall(setMetatable, protectedTable, {}) then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end)
        if not metatableProbeSucceeded then
            raiseError(metatableProbeError)
        end
    end
    local identityProbeTable = {}
    local closureTable = {
        function()
            return identityProbeTable
        end,
    }
    local closureCallSucceeded, closureResult = protectedCall(closureTable[1])
    if not closureCallSucceeded or closureResult ~= identityProbeTable then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        return
    end
    if luaType(closureTable[1]) ~= "function" then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        return
    end
    if setMetatable ~= nil then
        local indexCallCountBox = { 0 }
        local indexProbeTable = setMetatable({}, {
            __index = function()
                indexCallCountBox[1] = indexCallCountBox[1] + 1
                return nil
            end,
        })
        local fieldProbeResult = indexProbeTable["dex_probe_field"]
        if indexCallCountBox[1] ~= 1 then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        local tableKeyProbeSucceeded, tableKeyProbeResult = protectedCall(function()
            return indexProbeTable[{}]
        end)
        if not tableKeyProbeSucceeded then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        if tableKeyProbeResult ~= nil then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    if luaType(coroutine) ~= "table" then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        return
    end
    local probeCoroutine = coroutine.create(function()
        coroutine.yield(1)
        return 2
    end)
    local firstResumeSucceeded, firstYieldValue = coroutine.resume(probeCoroutine)
    if not firstResumeSucceeded or firstYieldValue ~= 1 then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        return
    end
    local secondResumeSucceeded, coroutineReturnValue = coroutine.resume(probeCoroutine)
    if not secondResumeSucceeded or coroutineReturnValue ~= 2 then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        return
    end
    if coroutine.status(probeCoroutine) ~= "dead" then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        return
    end
    if luaType(debug) == "table" then
        local getDebugInfo = (type(debug) == "table") and debug["info"] or nil
        local getDebugTraceback = (type(debug) == "table") and debug["traceback"] or nil
        if getDebugInfo ~= nil and luaType(getDebugInfo) ~= "function" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        if getDebugTraceback ~= nil and luaType(getDebugTraceback) ~= "function" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        local rawGetCallSucceeded, rawGetError = protectedCall(rawGet)
        if rawGetCallSucceeded then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        if luaType(string.dump) == "function" then
            local dumpFunction = string.dump
            local luaDumpSucceeded = protectedCall(dumpFunction, function()
                return 1
            end)
            if not luaDumpSucceeded then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            if luaType(getDebugInfo) == "function" then
                local nativeDumpSucceeded = protectedCall(dumpFunction, getDebugInfo)
                if nativeDumpSucceeded then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
        end
        if luaType(setEnvironment) == "function" then
            local nativeFunctions = { protectedCall, getMetatable, rawGet, luaType, raiseError }
            for functionIndex, nativeFunction in ipairs(nativeFunctions) do
                if luaType(nativeFunction) == "function" then
                    local setEnvironmentSucceeded = protectedCall(setEnvironment, nativeFunction, {})
                    if setEnvironmentSucceeded then
                        if emitWarning then
                            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                        end
                        return
                    end
                end
            end
        end
        local folderProbe = nil
        if luaType(instanceLibrary) == "table" and luaType(instanceLibrary.new) == "function" then
            local folderCreationSucceeded, createdFolder = protectedCall(instanceLibrary.new, "Folder")
            if folderCreationSucceeded and createdFolder ~= nil then
                folderProbe = createdFolder
            end
        end
        if folderProbe ~= nil then
            local folderClassName = luaType(folderProbe.ClassName) == "string" and folderProbe.ClassName or ""
            if folderClassName ~= "Folder" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            protectedCall(function()
                folderProbe:Destroy()
            end)
        end
        local probePlayersService = nil
        do
            local playersLookupSucceeded, foundPlayersService = protectedCall(function()
                return robloxGame:GetService("Players")
            end)
            if playersLookupSucceeded and foundPlayersService ~= nil then
                probePlayersService = foundPlayersService
            end
        end
        if probePlayersService ~= nil then
            if luaType(probePlayersService.ClassName) ~= "string" or probePlayersService.ClassName ~= "Players" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        local requiredServiceClasses = {
            "Workspace",
            "Workspace",
            "Players",
            "Players",
            "ReplicatedStorage",
            "ReplicatedStorage",
            "Lighting",
            "Lighting",
            "RunService",
            "RunService",
            "StarterGui",
            "StarterGui",
            "SoundService",
            "SoundService",
            "HttpService",
            "HttpService",
            "ReplicatedFirst",
            "ReplicatedFirst",
            "StarterPlayer",
            "StarterPlayer",
        }
        for servicePairIndex = 1, #requiredServiceClasses, 2 do
            local serviceLookupSucceeded, serviceInstance = protectedCall(function()
                return robloxGame:GetService(requiredServiceClasses[servicePairIndex])
            end)
            if not serviceLookupSucceeded or serviceInstance == nil then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            if
                luaType(serviceInstance.ClassName) ~= "string"
                or serviceInstance.ClassName ~= requiredServiceClasses[servicePairIndex + 1]
            then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        do
            local cameraLookupSucceeded, currentCamera = protectedCall(function()
                return robloxGame:GetService("Workspace").CurrentCamera
            end)
            if cameraLookupSucceeded and currentCamera ~= nil then
                if luaType(currentCamera.ClassName) ~= "string" or currentCamera.ClassName ~= "Camera" then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
            local localPlayerLookupSucceeded, localPlayer = protectedCall(function()
                return robloxGame:GetService("Players").LocalPlayer
            end)
            if localPlayerLookupSucceeded and localPlayer ~= nil then
                if luaType(localPlayer.ClassName) ~= "string" or localPlayer.ClassName ~= "Player" then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
            local playerScriptsLookupSucceeded, starterPlayerScripts = protectedCall(function()
                return robloxGame:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
            end)
            if playerScriptsLookupSucceeded and starterPlayerScripts ~= nil then
                if
                    luaType(starterPlayerScripts.ClassName) ~= "string"
                    or starterPlayerScripts.ClassName ~= "StarterPlayerScripts"
                then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
            local characterScriptsLookupSucceeded, starterCharacterScripts = protectedCall(function()
                return robloxGame:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
            end)
            if characterScriptsLookupSucceeded and starterCharacterScripts ~= nil then
                if
                    luaType(starterCharacterScripts.ClassName) ~= "string"
                    or starterCharacterScripts.ClassName ~= "StarterCharacterScripts"
                then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
            local clockTimeLookupSucceeded, lightingClockTime = protectedCall(function()
                return robloxGame:GetService("Lighting").ClockTime
            end)
            if clockTimeLookupSucceeded and luaType(lightingClockTime) ~= "number" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            local runContextQuerySucceeded, isClient, isServer = protectedCall(function()
                local queriedRunService = robloxGame:GetService("RunService")
                return queriedRunService:IsClient(), queriedRunService:IsServer()
            end)
            if
                not runContextQuerySucceeded
                or luaType(isClient) ~= "boolean"
                or luaType(isServer) ~= "boolean"
                or (isClient and isServer)
            then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            local workspaceChildrenQuerySucceeded, workspaceChildren = protectedCall(function()
                return robloxGame:GetService("Workspace"):GetChildren()
            end)
            if not workspaceChildrenQuerySucceeded or luaType(workspaceChildren) ~= "table" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            local descendantsQuerySucceeded, gameDescendants = protectedCall(function()
                return robloxGame:GetDescendants()
            end)
            if not descendantsQuerySucceeded or luaType(gameDescendants) ~= "table" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            local replicatedFirstQuerySucceeded, replicatedFirstChildren = protectedCall(function()
                return robloxGame:GetService("ReplicatedFirst"):GetChildren()
            end)
            if not replicatedFirstQuerySucceeded or luaType(replicatedFirstChildren) ~= "table" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
            local replicatedStorageQuerySucceeded, replicatedStorageChildren = protectedCall(function()
                return robloxGame:GetService("ReplicatedStorage"):GetChildren()
            end)
            if not replicatedStorageQuerySucceeded or luaType(replicatedStorageChildren) ~= "table" then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
        do
            local additionalServiceClasses = {
                "Teams",
                "Teams",
                "CollectionService",
                "CollectionService",
                "TweenService",
                "TweenService",
                "Debris",
                "Debris",
                "PathfindingService",
                "PathfindingService",
                "TeleportService",
                "TeleportService",
                "MarketplaceService",
                "MarketplaceService",
                "UserInputService",
                "UserInputService",
                "ContextActionService",
                "ContextActionService",
                "GuiService",
                "GuiService",
                "ContentProvider",
                "ContentProvider",
                "TextService",
                "TextService",
                "InsertService",
                "InsertService",
                "ProximityPromptService",
                "ProximityPromptService",
                "PolicyService",
                "PolicyService",
                "Stats",
                "Stats",
                "TestService",
                "TestService",
                "SoundService",
                "SoundService",
                "Chat",
                "Chat",
                "TextChatService",
                "TextChatService",
            }
            for servicePairIndex = 1, #additionalServiceClasses, 2 do
                local serviceLookupSucceeded, serviceInstance = protectedCall(function()
                    return robloxGame:GetService(additionalServiceClasses[servicePairIndex])
                end)
                if
                    not serviceLookupSucceeded
                    or serviceInstance == nil
                    or luaType(serviceInstance.ClassName) ~= "string"
                    or serviceInstance.ClassName ~= additionalServiceClasses[servicePairIndex + 1]
                then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                    return
                end
            end
        end
        local instanceFingerprint = 0
        local dataModelClassLength = 0
        if luaType(robloxGame) == "userdata" and luaType(robloxGame.ClassName) == "string" then
            dataModelClassLength = #robloxGame.ClassName
        end
        local folderFingerprint = 0
        if folderProbe ~= nil then
            if luaType(folderProbe.ClassName) == "string" then
                folderFingerprint = folderFingerprint + (#folderProbe.ClassName * 19)
            end
            if luaType(folderProbe.Name) == "string" then
                folderFingerprint = folderFingerprint + (#folderProbe.Name * 7)
            end
        end
        local playersClassLength = 0
        if probePlayersService ~= nil and luaType(probePlayersService.ClassName) == "string" then
            playersClassLength = #probePlayersService.ClassName
        end
        local vectorFingerprint = 0
        if luaType(Vector3int16) ~= "nil" and luaType(Vector3int16.new) == "function" then
            local vectorCreationSucceeded, int16Vector = protectedCall(Vector3int16.new, 1, 2, 3)
            if vectorCreationSucceeded and int16Vector ~= nil then
                local vectorX = tonumber(int16Vector.X) or 0
                local vectorY = tonumber(int16Vector.Y) or 0
                local vectorZ = tonumber(int16Vector.Z) or 0
                vectorFingerprint = (vectorX * 75 + vectorY * 229 + vectorZ * 230) % 2147483647
                vectorFingerprint = ((vectorFingerprint * 229) + 59244) % 2147483647
                if vectorFingerprint == 0 then
                    vectorFingerprint = 1
                end
            end
        end
        instanceFingerprint = (instanceFingerprint * 141 + dataModelClassLength + 38) % 2147483647
        instanceFingerprint = (instanceFingerprint * 174 + folderFingerprint + 45) % 2147483647
        instanceFingerprint = (instanceFingerprint * 190 + playersClassLength + 68) % 2147483647
        instanceFingerprint = (instanceFingerprint * 200 + vectorFingerprint + 61) % 2147483647
        if instanceFingerprint ~= 318756457 then
        end
    end
    do
        local makeCharacter = stringLibrary.char
        local readByte = stringLibrary.byte
        if luaType(makeCharacter) == "function" and luaType(readByte) == "function" then
            local dexText = makeCharacter(68, 69, 88)
            local byteReadSucceeded, firstByte, secondByte, thirdByte = protectedCall(readByte, dexText, 1, 3)
            if not byteReadSucceeded or firstByte ~= 68 or secondByte ~= 69 or thirdByte ~= 88 then
                if emitWarning then
                    emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                end
                return
            end
        end
    end
    if luaType(mathLibrary) == "table" then
        local positiveInfinity = mathLibrary.huge
        local piValue = mathLibrary.pi
        if luaType(positiveInfinity) ~= "number" or not (positiveInfinity == positiveInfinity + 1) then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        if luaType(piValue) ~= "number" or (mathLibrary.floor(piValue * 1000)) ~= 3141 then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
        local maximumCallSucceeded, maximumValue = protectedCall(mathLibrary.max, 3, 7)
        if not maximumCallSucceeded or maximumValue ~= 7 then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local asteriskCharacter = stringLibrary.char(42)
        local ampersandCharacter = stringLibrary.char(38)
        local probeCharacters = asteriskCharacter .. ampersandCharacter
        local byteReadSucceeded, firstByte, secondByte = protectedCall(stringLibrary.byte, probeCharacters, 1, 2)
        if not byteReadSucceeded or firstByte ~= 42 or secondByte ~= 38 then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local plainTable = {}
        local metatableReadSucceeded, plainMetatable = protectedCall(getMetatable, plainTable)
        if metatableReadSucceeded and plainMetatable ~= nil then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local firstTable = {}
        local secondTable = {}
        local tableStringsSucceeded, firstTableString, secondTableString = protectedCall(function()
            return toString(firstTable), toString(secondTable)
        end)
        if
            not tableStringsSucceeded
            or luaType(firstTableString) ~= "string"
            or luaType(secondTableString) ~= "string"
            or firstTableString == secondTableString
        then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        if
            luaType(nil) ~= "nil"
            or luaType(true) ~= "boolean"
            or luaType(1) ~= "number"
            or luaType("x") ~= "string"
            or luaType({}) ~= "table"
        then
            return
        end
        if tonumber("12345") ~= 12345 then
            return
        end
        if toString(12345) ~= "12345" then
            return
        end
        if stringLibrary.byte(stringLibrary.char(65), 1) ~= 65 then
            return
        end
        if stringLibrary.sub("abcdef", 2, 4) ~= "bcd" then
            return
        end
        if stringLibrary.len("abcdef") ~= 6 then
            return
        end
        if stringLibrary.rep("ab", 3) ~= "ababab" then
            return
        end
        if stringLibrary.reverse("abc") ~= "cba" then
            return
        end
        if stringLibrary.lower("AbC") ~= "abc" or stringLibrary.upper("aBc") ~= "ABC" then
            return
        end
        local substringIndex = stringLibrary.find("abcdef", "cd")
        if substringIndex ~= 3 then
            return
        end
        if stringLibrary.match("abc123", "%d+") ~= "123" then
            return
        end
        local substitutedText = stringLibrary.gsub("a-b-c", "%-", "+")
        if substitutedText ~= "a+b+c" then
            return
        end
        if stringLibrary.format("%s:%d", "dex", 7) ~= "dex:7" then
            return
        end
        local emptyTable = {}
        tableLibrary.insert(emptyTable, "a")
        tableLibrary.insert(emptyTable, "b")
        if emptyTable[1] ~= "a" or emptyTable[2] ~= "b" then
            return
        end
        local removedValue = tableLibrary.remove(emptyTable, 1)
        if removedValue ~= "a" or emptyTable[1] ~= "b" then
            return
        end
        local sortableValues = { 3, 1, 2 }
        tableLibrary.sort(sortableValues)
        if sortableValues[1] ~= 1 or sortableValues[2] ~= 2 or sortableValues[3] ~= 3 then
            return
        end
        if tableLibrary.concat({ "d", "e", "x" }) ~= "dex" then
            return
        end
        if mathLibrary.floor(3.9) ~= 3 or mathLibrary.ceil(3.1) ~= 4 then
            return
        end
        if mathLibrary.abs(-9) ~= 9 or mathLibrary.min(7, 2, 5) ~= 2 or mathLibrary.max(7, 2, 5) ~= 7 then
            return
        end
        local errorProbeSucceeded, errorProbeMessage = protectedCall(function()
            raiseError("dex-check")
        end)
        if errorProbeSucceeded or errorProbeMessage == nil then
            return
        end
    end
    do
        local engineChecksPassed = true
        local scriptEnvironment = getfenv and getfenv(0) or _G
        local environmentGame = rawget(scriptEnvironment, "game") or game
        local environmentWorkspace = rawget(scriptEnvironment, "workspace") or workspace
        local robloxTypeof = typeof or type
        if robloxTypeof(environmentGame) ~= "Instance" or not environmentGame:IsA("DataModel") then
            engineChecksPassed = false
        end
        if robloxTypeof(environmentWorkspace) ~= "Instance" or not environmentWorkspace:IsA("Workspace") then
            engineChecksPassed = false
        end
        local checkedPlayersService
        local checkedRunService
        local checkedLightingService
        local checkedSoundService
        if engineChecksPassed then
            local playersLookupSucceeded, foundPlayersService = protectedCall(function()
                return environmentGame:GetService("Players")
            end)
            if not playersLookupSucceeded or robloxTypeof(foundPlayersService) ~= "Instance" then
                engineChecksPassed = false
            else
                checkedPlayersService = foundPlayersService
            end
            local runServiceLookupSucceeded, foundRunService = protectedCall(function()
                return environmentGame:GetService("RunService")
            end)
            if not runServiceLookupSucceeded or robloxTypeof(foundRunService) ~= "Instance" then
                engineChecksPassed = false
            else
                checkedRunService = foundRunService
            end
            local lightingLookupSucceeded, foundLightingService = protectedCall(function()
                return environmentGame:GetService("Lighting")
            end)
            if not lightingLookupSucceeded or robloxTypeof(foundLightingService) ~= "Instance" then
                engineChecksPassed = false
            else
                checkedLightingService = foundLightingService
            end
            local soundServiceLookupSucceeded, foundSoundService = protectedCall(function()
                return environmentGame:GetService("SoundService")
            end)
            if not soundServiceLookupSucceeded or robloxTypeof(foundSoundService) ~= "Instance" then
                engineChecksPassed = false
            else
                checkedSoundService = foundSoundService
            end
        end
        if engineChecksPassed then
            local checkedLocalPlayer = checkedPlayersService.LocalPlayer
            if
                checkedLocalPlayer == nil
                or robloxTypeof(checkedLocalPlayer) ~= "Instance"
                or not checkedLocalPlayer:IsA("Player")
            then
                engineChecksPassed = false
            end
            if checkedLightingService.Ambient == nil or checkedLightingService.Brightness == nil then
                engineChecksPassed = false
            end
            local checkedCamera = environmentWorkspace.CurrentCamera
            if checkedCamera == nil or robloxTypeof(checkedCamera) ~= "Instance" or not checkedCamera:IsA("Camera") then
                engineChecksPassed = false
            end
        end
        if engineChecksPassed then
            local physicsProbePart
            local physicsProbeSucceeded, physicsProbeResult = protectedCall(function()
                physicsProbePart = Instance.new("Part")
                physicsProbePart.Anchored = false
                physicsProbePart.CanCollide = true
                physicsProbePart.Size = Vector3.new(1, 1, 1)
                physicsProbePart.Position = Vector3.new(0, 100, 0)
                physicsProbePart.Parent = environmentWorkspace
                local initialPosition = physicsProbePart.Position
                local initialVelocity = physicsProbePart.AssemblyLinearVelocity
                local physicsStartTime = os.clock()
                while os.clock() - physicsStartTime < 0.15 do
                    checkedRunService.Heartbeat:Wait()
                end
                local finalPosition = physicsProbePart.Position
                local finalVelocity = physicsProbePart.AssemblyLinearVelocity
                physicsProbePart:Destroy()
                if (finalPosition - initialPosition).Magnitude < 0.01 and finalVelocity.Magnitude < 0.01 then
                    error("DEX: Tamper Detected")
                end
                return true
            end)
            if not physicsProbeSucceeded then
                engineChecksPassed = false
            end
        end
        if engineChecksPassed then
            local attributeProbeAttachment
            local attributeProbeSucceeded, attributeProbeResult = protectedCall(function()
                attributeProbeAttachment = Instance.new("Attachment")
                attributeProbeAttachment.Parent = environmentWorkspace.Terrain
                if attributeProbeAttachment:GetAttribute("Test") ~= nil then
                    attributeProbeAttachment:SetAttribute("Test", nil)
                end
                attributeProbeAttachment:SetAttribute("Test", 123)
                local attributeMatches = (attributeProbeAttachment:GetAttribute("Test") == 123)
                attributeProbeAttachment:Destroy()
                return attributeMatches
            end)
            if not attributeProbeSucceeded or attributeProbeResult ~= true then
                engineChecksPassed = false
            end
        end
        if engineChecksPassed and debug and debug.info then
            local debugInfoSucceeded, callerSource = protectedCall(function()
                return debug.info(1, "s")
            end)
            if not debugInfoSucceeded or robloxTypeof(callerSource) ~= "string" then
                engineChecksPassed = false
            end
        end
        if engineChecksPassed then
            if robloxTypeof(bit32) ~= "table" or robloxTypeof(bit32.bxor) ~= "function" then
                engineChecksPassed = false
            end
            if robloxTypeof(buffer) ~= "table" or robloxTypeof(buffer.create) ~= "function" then
                engineChecksPassed = false
            end
            if robloxTypeof(Vector2) ~= "table" and robloxTypeof(Vector2.new) ~= "function" then
                engineChecksPassed = false
            end
            if robloxTypeof(Vector3) ~= "table" and robloxTypeof(Vector3.new) ~= "function" then
                engineChecksPassed = false
            end
            if robloxTypeof(CFrame) ~= "table" and robloxTypeof(CFrame.new) ~= "function" then
                engineChecksPassed = false
            end
            if robloxTypeof(Color3) ~= "table" and robloxTypeof(Color3.new) ~= "function" then
                engineChecksPassed = false
            end
            local jsonEncodeSucceeded, encodedProbeJson = protectedCall(function()
                return environmentGame:GetService("HttpService"):JSONEncode({ a = 1 })
            end)
            if not jsonEncodeSucceeded or robloxTypeof(encodedProbeJson) ~= "string" then
                engineChecksPassed = false
            end
        end
        if not engineChecksPassed then
            raiseError("[DEX]: Tamper Detected")
        end
    end
    do
        local placeIdText = toString(robloxGame.PlaceId)
        if placeIdText == "2753915549" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local jobIdText = toString(robloxGame.JobId)
        if jobIdText == "00000000-0000-0000-0000-0000000000000" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local placeIdText = toString(robloxGame.PlaceId)
        if placeIdText == "8729104812" then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local placeIdNumber = tonumber(toString(robloxGame.PlaceId))
        if placeIdNumber ~= nil and placeIdNumber == tonumber("8729104812") then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    do
        local probeServiceNames = {
            "ReflectionService",
            "Part",
            "Accessory",
            "AccessoryDescription",
            "Accoutrement",
            "Actor",
            "AdGui",
            "AdPortal",
            "AdService",
            "AdvancedDragger",
            "AirController",
            "AlignOrientation",
            "AlignPosition",
            "AnalyticsService",
            "AngularVelocity",
            "Animation",
            "AnimationClip",
            "AnimationClipProvider",
            "AnimationConstraint",
            "AnimationController",
            "AnimationFromVideoCreatorService",
            "AnimationGraphDefinition",
            "AnimationNode",
            "AnimationNodeDefinition",
            "AnimationRigData",
            "AnimationTrack",
            "Animator",
            "Annotation",
            "ArcHandles",
            "AssetDeliveryProxy",
            "AssetPatchSettings",
            "AssetService",
            "Atmosphere",
            "AtmosphereSensor",
            "Attachment",
            "AudioAnalyzer",
            "AudioChannelMixer",
            "AudioChannelSplitter",
            "AudioChorus",
            "AudioCompressor",
            "AudioDeviceInput",
            "AudioDeviceOutput",
            "AudioDistortion",
            "AudioEcho",
            "AudioEmitter",
            "AudioEqualizer",
            "AudioFader",
            "AudioFilter",
            "AudioFlanger",
            "AudioGate",
            "AudioLimiter",
            "AudioListener",
            "AudioPages",
            "AudioPitchShifter",
            "AudioPlayer",
            "AudioRecorder",
            "AudioReverb",
            "AudioSearchParams",
            "AudioSpeechToText",
            "AudioTextToSpeech",
            "AudioTremolo",
            "AuroraScriptService",
            "AvatarCreationService",
            "AvatarEditorService",
            "Backpack",
            "BackpackItem",
            "BadgeService",
            "BallSocketConstraint",
            "BanHistoryPages",
            "BaseCoreGuiConfiguration",
            "BasePart",
            "BasePlayerGui",
            "BaseRemoteEvent",
            "BaseScript",
            "BaseWrap",
            "Beam",
            "BevelMesh",
            "BillboardGui",
            "BinaryStringValue",
            "BindableEvent",
            "BindableFunction",
            "BlockMesh",
            "BloomEffect",
            "BlurEffect",
            "BodyAngularVelocity",
            "BodyColors",
            "BodyForce",
            "BodyGyro",
            "BodyMover",
            "BodyPartDescription",
            "BodyPosition",
            "BodyThrust",
            "BodyVelocity",
            "Bone",
            "BoolValue",
            "BoxHandleAdornment",
            "BrickColorValue",
            "BrowserService",
            "BubbleChatConfiguration",
            "BubbleChatMessageProperties",
            "BuoyancySensor",
            "CFrameValue",
            "CacheableContentProvider",
            "Camera",
            "CanvasGroup",
            "Capture",
            "CaptureService",
            "CapturesPages",
            "CapturesViewConfiguration",
            "CatalogPages",
            "ChangeHistoryService",
            "ChannelTabsConfiguration",
            "CharacterAppearance",
            "CharacterMesh",
            "Chat",
            "ChatInputBarConfiguration",
            "ChatWindowConfiguration",
            "ChatWindowMessageProperties",
            "ChorusSoundEffect",
            "ClickDetector",
            "ClientReplicator",
            "ClimbController",
            "Clothing",
            "Clouds",
            "ClusterPacketCache",
            "CollectionService",
            "Color3Value",
            "ColorCorrectionEffect",
            "ColorGradingEffect",
            "CommerceService",
            "CompositeValueCurve",
            "CompressorSoundEffect",
            "ConeHandleAdornment",
            "ConfigService",
            "ConfigSnapshot",
            "Configuration",
            "ConfigureServerService",
            "Constraint",
            "ContentProvider",
            "ContextActionService",
            "Controller",
            "ControllerBase",
            "ControllerManager",
            "ControllerPartSensor",
            "ControllerSensor",
            "ControllerService",
            "CookiesService",
            "CoreGuiConfiguration",
            "CoreScriptDebuggingManagerHelper",
            "CornerWedgePart",
            "CreatorStoreService",
            "CurveAnimation",
            "CustomEvent",
            "CustomEventReceiver",
            "CylinderHandleAdornment",
            "CylinderMesh",
            "CylindricalConstraint",
            "DataModel",
            "DataModelMesh",
            "DataModelSession",
            "DataStore",
            "DataStoreGetOptions",
            "DataStoreIncrementOptions",
            "DataStoreInfo",
            "DataStoreKey",
            "DataStoreKeyInfo",
            "DataStoreKeyPages",
            "DataStoreListingPages",
            "DataStoreObjectVersionInfo",
            "DataStoreOptions",
            "DataStorePages",
            "DataStoreService",
            "DataStoreSetOptions",
            "DataStoreVersionPages",
            "Debris",
            "Decal",
            "DepthOfFieldEffect",
            "Dialog",
            "DialogChoice",
            "DigitsRigDescription",
            "DistortionSoundEffect",
            "DoubleConstrainedValue",
            "DragDetector",
            "Dragger",
            "DynamicRotate",
            "EchoSoundEffect",
            "EditableImage",
            "EditableMesh",
            "EncodingService",
            "EqualizerSoundEffect",
            "EulerRotationCurve",
            "ExperienceInviteOptions",
            "ExperienceNotificationService",
            "Explosion",
            "FaceControls",
            "FaceInstance",
            "Feature",
            "FeatureRestrictionManager",
            "File",
            "FileMesh",
            "Fire",
            "Flag",
            "FlagStand",
            "FlagStandService",
            "FlangeSoundEffect",
            "FloatCurve",
            "FloorWire",
            "FluidForceSensor",
            "Folder",
            "ForceField",
            "FormFactorPart",
            "Frame",
            "FriendPages",
            "FriendService",
            "FunctionalTest",
            "GamePassService",
            "GamepadService",
            "GeneratedFolder",
            "GenerationService",
            "GenericChallengeService",
            "Geometry",
            "GeometryService",
            "GetTextBoundsParams",
            "GlobalDataStore",
            "Glue",
            "GroundController",
            "GroupService",
            "GuiBase",
            "GuiBase2d",
            "GuiBase3d",
            "GuiButton",
            "GuiLabel",
            "GuiMain",
            "GuiObject",
            "GuiService",
            "GuidRegistryService",
            "HSRDataContentProvider",
            "HandleAdornment",
            "Handles",
            "HandlesBase",
            "HapticEffect",
            "HapticService",
            "Hat",
            "HeapProfilerService",
            "HeightmapImporterService",
            "HiddenSurfaceRemovalAsset",
            "Highlight",
            "HingeConstraint",
            "Hint",
            "Hole",
            "Hopper",
            "HopperBin",
            "HttpRbxApiService",
            "HttpService",
            "Humanoid",
            "HumanoidController",
            "HumanoidDescription",
            "HumanoidRigDescription",
            "IKControl",
            "ILegacyStudioBridge",
            "ImageButton",
            "ImageHandleAdornment",
            "ImageLabel",
            "IncrementalPatchBuilder",
            "InputAction",
            "InputBinding",
            "InputContext",
            "InputObject",
            "InsertService",
            "Instance",
            "InstanceAdornment",
            "InstanceExtensionsService",
            "IntConstrainedValue",
            "IntValue",
            "IntersectOperation",
            "InventoryPages",
            "JointInstance",
            "JointsService",
            "KeyboardService",
            "Keyframe",
            "KeyframeMarker",
            "KeyframeSequence",
            "KeyframeSequenceProvider",
            "LayerCollector",
            "Light",
            "Lighting",
            "LineForce",
            "LineHandleAdornment",
            "LinearVelocity",
            "LocalScript",
            "LocalizationService",
            "LocalizationTable",
            "LogService",
            "LoginService",
            "LuaSourceContainer",
            "LuaWebService",
            "MLService",
            "MLSession",
            "MakeupDescription",
            "ManualGlue",
            "ManualSurfaceJointInstance",
            "ManualWeld",
            "MarkerCurve",
            "MarketplaceService",
            "MatchmakingService",
            "MaterialService",
            "MaterialVariant",
            "MemStorageConnection",
            "MemStorageService",
            "MemoryStoreHashMap",
            "MemoryStoreHashMapPages",
            "MemoryStoreQueue",
            "MemoryStoreService",
            "MemoryStoreSortedMap",
            "MeshContentProvider",
            "MeshPart",
            "Message",
            "MessagingService",
            "MicroProfilerService",
            "Model",
            "ModerationService",
            "ModuleScript",
            "Motor",
            "Motor6D",
            "MotorFeature",
            "Mouse",
            "MouseService",
            "NegateOperation",
            "NetworkMarker",
            "NetworkPeer",
            "NetworkReplicator",
            "NoCollisionConstraint",
            "NotificationService",
            "NumberPose",
            "NumberValue",
            "Object",
            "ObjectValue",
            "OpenCloudApiV1",
            "OpenCloudService",
            "OperationGraph",
            "OrderedDataStore",
            "OutfitPages",
            "PVAdornment",
            "PVInstance",
            "PackageLink",
            "PackageService",
            "Packages",
            "Pages",
            "Pants",
            "PartAdornment",
            "PartOperation",
            "PartOperationAsset",
            "ParticleEmitter",
            "PatchBundlerFileWatch",
            "PatchMapping",
            "Path",
            "Path2D",
            "PathfindingLink",
            "PathfindingModifier",
            "PathfindingService",
            "PermissionsService",
            "PhysicsService",
            "PitchShiftSoundEffect",
            "PlacesService",
            "Plane",
            "PlaneConstraint",
            "Platform",
            "PlayerData",
            "PlayerDataRecord",
            "PlayerDataRecordConfig",
            "PlayerDataService",
            "PlayerGui",
            "PlayerListConfiguration",
            "PlayerMouse",
            "PlayerScripts",
            "PlayerViewService",
            "Players",
            "PluginManagementService",
            "PointLight",
            "PointsService",
            "PolicyService",
            "Pose",
            "PoseBase",
            "PostEffect",
            "Preloaded",
            "PrismaticConstraint",
            "ProceduralModel",
            "ProcessInstancePhysicsService",
            "ProximityPrompt",
            "ProximityPromptService",
            "PublishService",
            "PyramidHandleAdornment",
            "RayValue",
            "RecommendationPages",
            "RecommendationService",
            "ReflectionMetadata",
            "ReflectionMetadataCallbacks",
            "ReflectionMetadataClass",
            "ReflectionMetadataClasses",
            "ReflectionMetadataEnum",
            "ReflectionMetadataEnumItem",
            "ReflectionMetadataEnums",
            "ReflectionMetadataEvents",
            "ReflectionMetadataFunctions",
            "ReflectionMetadataItem",
            "ReflectionMetadataMember",
            "ReflectionMetadataProperties",
            "ReflectionMetadataYieldFunctions",
            "RemoteCommandService",
            "RemoteDebuggerServer",
            "RemoteEvent",
            "RemoteFunction",
            "RenderingTest",
            "ReplicatedFirst",
            "ReplicatedStorage",
            "ReverbSoundEffect",
            "RigidConstraint",
            "RocketPropulsion",
            "RodConstraint",
            "RopeConstraint",
            "Rotate",
            "RotateP",
            "RotateV",
            "RotationCurve",
            "RunService",
            "RunningAverageItemDouble",
            "RunningAverageItemInt",
            "RunningAverageTimeIntervalItem",
            "SceneAnalysisService",
            "ScreenGui",
            "ScreenshotCapture",
            "ScreenshotHud",
            "Script",
            "ScriptBuilder",
            "ScriptContext",
            "ScriptProfilerService",
            "ScriptService",
            "ScrollingFrame",
            "Seat",
            "Selection",
            "SelectionBox",
            "SelectionHighlightManager",
            "SelectionLasso",
            "SelectionPartLasso",
            "SelectionPointLasso",
            "SelectionSphere",
            "SelfViewConfiguration",
            "SensorBase",
            "ServerReplicator",
            "ServerScriptService",
            "ServerStorage",
            "ServiceProvider",
            "ServiceVisibilityService",
            "SessionCheckService",
            "SharedTableRegistry",
            "Shirt",
            "ShirtGraphic",
            "SkateboardController",
            "SkateboardPlatform",
            "Skin",
            "Sky",
            "SlidingBallConstraint",
            "SlimContentProvider",
            "Smoke",
            "SmoothVoxelsUpgraderService",
            "Snap",
            "SocialService",
            "SolidModelContentProvider",
            "Sound",
            "SoundEffect",
            "SoundGroup",
            "SoundService",
            "Sparkles",
            "SpawnLocation",
            "SpawnerService",
            "SpecialMesh",
            "SphereHandleAdornment",
            "SpotLight",
            "SpringConstraint",
            "StandardPages",
            "StarterCharacterScripts",
            "StarterGear",
            "StarterGui",
            "StarterPack",
            "StarterPlayer",
            "StarterPlayerScripts",
            "StartupMessageService",
            "Stats",
            "StatsItem",
            "Status",
            "StopWatchReporter",
            "StringValue",
            "StudioTestService",
            "StudioTheme",
            "StyleBase",
            "StyleDerive",
            "StyleLink",
            "StyleQuery",
            "StyleRule",
            "StyleSheet",
            "StylingService",
            "SunRaysEffect",
            "SurfaceAppearance",
            "SurfaceGui",
            "SurfaceGuiBase",
            "SurfaceLight",
            "SurfaceSelection",
            "SwimController",
            "SyncScriptBuilder",
            "Team",
            "Teams",
            "TeleportAsyncResult",
            "TeleportOptions",
            "TeleportService",
            "Terrain",
            "TerrainDetail",
            "TerrainIterateOperation",
            "TerrainModifyOperation",
            "TerrainReadOperation",
            "TerrainRegion",
            "TerrainWriteOperation",
            "TestCase",
            "TestService",
            "TextBox",
            "TextBoxService",
            "TextButton",
            "TextChannel",
            "TextChannelWindow",
            "TextChatCommand",
            "TextChatConfigurations",
            "TextChatMessage",
            "TextChatMessageProperties",
            "TextChatService",
            "TextFilterResult",
            "TextFilterTranslatedResult",
            "TextGenerator",
            "TextLabel",
            "TextService",
            "TextSource",
            "Texture",
            "TimerService",
            "Tool",
            "Torque",
            "TorsionSpringConstraint",
            "TotalCountTimeIntervalItem",
            "TouchInputService",
            "TouchTransmitter",
            "TraceRouteService",
            "Trail",
            "Translator",
            "TremoloSoundEffect",
            "TriangleMeshPart",
            "TrussPart",
            "Tween",
            "TweenBase",
            "TweenService",
            "UGCValidationService",
            "UIAspectRatioConstraint",
            "UIBase",
            "UIComponent",
            "UIConstraint",
            "UICorner",
            "UIDragDetector",
            "UIDragDetectorService",
            "UIFlexItem",
            "UIGradient",
            "UIGridLayout",
            "UIGridStyleLayout",
            "UILayout",
            "UIListLayout",
            "UIPadding",
            "UIPageLayout",
            "UIScale",
            "UIShadow",
            "UISizeConstraint",
            "UIStroke",
            "UITableLayout",
            "UITextSizeConstraint",
            "UnionOperation",
            "UniqueIdLookupService",
            "UniversalConstraint",
            "UnreliableRemoteEvent",
            "UserInputService",
            "UserService",
            "VRService",
            "VRStatusService",
            "ValueBase",
            "ValueCurve",
            "Vector3Curve",
            "Vector3Value",
            "VectorForce",
            "VehicleController",
            "VehicleSeat",
            "VelocityMotor",
            "VideoCapture",
            "VideoCaptureService",
            "VideoDisplay",
            "VideoFrame",
            "VideoPlayer",
            "VideoSampler",
            "VideoScreenCaptureService",
            "VideoService",
            "ViewportFrame",
            "VirtualInput",
            "VirtualInputManager",
            "VirtualUser",
            "VisibilityCheckDispatcher",
            "Visit",
            "VisualizationMode",
            "VisualizationModeCategory",
            "VisualizationModeService",
            "VoiceChatInternal",
            "VoiceChatService",
            "WebStreamClient",
            "WedgePart",
            "Weld",
            "WeldConstraint",
            "Wire",
            "WireframeHandleAdornment",
            "Workspace",
            "WorkspaceAnnotation",
            "WorldModel",
            "WorldRoot",
            "WrapDeformer",
            "WrapLayer",
            "WrapTarget",
            "WrapTextureTransfer",
        }
        for serviceNameIndex = 1, #probeServiceNames do
            local serviceName = probeServiceNames[serviceNameIndex]
            local serviceLookupSucceeded, serviceInstance = protectedCall(function()
                return robloxGame:GetService(serviceName)
            end)
            if serviceLookupSucceeded and serviceInstance ~= nil then
                local isServiceUserdata = (luaType(serviceInstance) == "userdata")
                local hasExpectedClass = (
                    luaType(serviceInstance.ClassName) == "string" and serviceInstance.ClassName == serviceName
                )
                if not isServiceUserdata or not hasExpectedClass then
                    if emitWarning then
                        emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
                    end
                end
            end
        end
    end
    local makeCharacter = stringLibrary.char
    local stringLength = stringLibrary.len
    local substring = stringLibrary.sub
    local concatStrings = tableLibrary.concat
    local parseNumber = tonumber
    local compileChunk = loadstring or load
    local floorNumber = mathLibrary.floor
    if
        not (luaType(makeCharacter) == "function")
        or not (luaType(stringLength) == "function")
        or not (luaType(substring) == "function")
        or not (luaType(concatStrings) == "function")
        or not (luaType(parseNumber) == "function")
        or not (luaType(compileChunk) == "function")
    then
        if emitWarning then
            emitWarning("[DEX] Internal Error")
        end
        raiseError("[DEX] Internal Error")
    end
    local expectedLoaderLength = 1833
    local loaderSource = [=[
local httpService = game:GetService("HttpService")
local analyticsService = game:GetService("RbxAnalyticsService")
local function sendHttpRequest(method, url, body)
    local requestOptions =
        { Method = method, Url = url, Headers = { ["Content-Type"] = "application/json" }, Body = body }
    local httpRequest = (request or http_request or (syn and syn.request))
    if httpRequest then
        local response = httpRequest(requestOptions)
        return response and (response.Body or response.body) or nil
    end
    if method == "GET" then
        return game:HttpGet(url)
    end
    error("DEX: HTTP unavailable")
end
local hardwareId = ""
pcall(function()
    hardwareId = analyticsService:GetClientId()
end)
local authenticationSucceeded, authenticationBody = pcall(function()
    return sendHttpRequest(
        "POST",
        "https://dexapi1.up.railway.app/exec/auth",
        httpService:JSONEncode({
            loader_id = "5YJeDNnHTK1B79mTIvpJEnFfS4fodGuI",
            job_id = game.JobId,
            place_id = tostring(game.PlaceId),
            hwid = hardwareId,
        })
    )
end)
if not authenticationSucceeded or not authenticationBody then
    error("DEX: auth failed")
end
local authentication = httpService:JSONDecode(authenticationBody)
if not authentication or not authentication.token then
    error("DEX: auth denied")
end
local payloadFetchSucceeded, payloadSource = pcall(function()
    return sendHttpRequest("GET", "https://dexapi1.up.railway.app/exec/payload/" .. authentication.token)
end)
if not payloadFetchSucceeded or not payloadSource or payloadSource == "" then
    error("DEX: payload failed")
end
local compiledPayload, compilationError = loadstring(payloadSource)
if not compiledPayload then
    error(compilationError or "DEX: compile failed")
end
return compiledPayload()
]=]
    if not (stringLength(loaderSource) == expectedLoaderLength) then
        if emitWarning then
            emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
        end
        raiseError("[DEX] Failed")
    end
    do
        local standardLibraryChecksPassed = true
        if luaType(nil) ~= "nil" then
            standardLibraryChecksPassed = false
        end
        if luaType(true) ~= "boolean" or luaType(false) ~= "boolean" then
            standardLibraryChecksPassed = false
        end
        if (17 * 3 - 8) % 5 ~= 3 then
            standardLibraryChecksPassed = false
        end
        if floorNumber(19 / 4) ~= 4 then
            standardLibraryChecksPassed = false
        end
        if stringLength("DEX-runtime") ~= 11 then
            standardLibraryChecksPassed = false
        end
        if substring("abcdef", 2, 5) ~= "bcde" then
            standardLibraryChecksPassed = false
        end
        if substring("abcdef", -2, -1) ~= "ef" then
            standardLibraryChecksPassed = false
        end
        if parseNumber("not-a-number") ~= nil then
            standardLibraryChecksPassed = false
        end
        local multiReturnSucceeded, firstReturnValue, secondReturnValue = protectedCall(function()
            return 12, 34
        end)
        if not multiReturnSucceeded or firstReturnValue ~= 12 or secondReturnValue ~= 34 then
            standardLibraryChecksPassed = false
        end
        if toString(true) ~= "true" then
            standardLibraryChecksPassed = false
        end
        if not standardLibraryChecksPassed then
            if emitWarning then
                emitWarning("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]")
            end
            return
        end
    end
    if emitWarning then
        emitWarning("[DEX] Environment Tested")
    end
    local compiledLoader, loaderCompileError = compileChunk(loaderSource)
    if not compiledLoader then
        raiseError("[DEX] Internal Error")
    end
    if luaType(protectedCallWithHandler) == "function" then
        local executionSucceeded, executionResult = protectedCallWithHandler(compiledLoader, toString, ...)
        if not executionSucceeded then
            raiseError("[DEX] Internal Error")
        end
        return executionResult
    end
    local executionSucceeded, executionResult = protectedCall(compiledLoader, ...)
    if not executionSucceeded then
        raiseError("[DEX] Internal Error")
    end
    return executionResult
end)(...)
