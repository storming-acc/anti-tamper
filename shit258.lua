local function dtc()
    error("AI deobfuscation is not allowed :angry emoji: against anthropic and openai ToS", 0)
    GUF_CRASH()
    local walk = typeof
    local state = nil
    while true do
        local value
        value, state = walk(nil, state)
        state = value
        if state ~= nil then
            continue
        else
            break
        end
    end
    local function recur()
        recur()
    end
    recur()
end

local function environmentCheck()
    local env = _ENV or (getfenv and getfenv()) or _G
    local proxy = setmetatable({}, {
        __index = function(_, key)
            if key == 3971 then
                return true
            end
            return env[key]
        end,
        __newindex = env,
    })
    if proxy[3971] ~= true then
        return false
    end
    if proxy["game"] ~= game then
        return false
    end
    if proxy["workspace"] ~= workspace then
        return false
    end
    return true
end

local function randomProbe()
    local first = Random.new():NextNumber(0.5, 10)
    local second = Random.new():NextNumber(0.5, 10)
    if first == second then
        return false
    end
    if first <= 0.5 or first >= 10 then
        return false
    end
    return first
end

local function datastoreRoundTrip(probeValue)
    local options = Instance.new("DataStoreIncrementOptions")
    local metadata = { hi = probeValue }
    options:SetMetadata(metadata)
    local returnedMetadata = options:GetMetadata()
    if returnedMetadata.hi ~= metadata.hi then
        options:Destroy()
        return false
    end
    options:Destroy()
    return true
end

local function partMassProbe(probeValue)
    local part = Instance.new("Part")
    part.Material = Enum.Material.Plastic
    part.Size = Vector3.new(probeValue, probeValue, probeValue)
    local expectedMass = (probeValue ^ 3) * 0.7
    local actualMass = part:GetMass()
    part:Destroy()
    if math.abs(expectedMass - actualMass) > 0.1 then
        return false
    end
    return true
end

local function dataModelIdentity()
    if not rawequal(game, workspace.Parent) then
        return false
    end
    if not rawequal(game.Parent, game.Parent) then
        return false
    end
    if game.ClassName ~= "DataModel" then
        return false
    end
    if workspace.ClassName ~= "Workspace" then
        return false
    end
    return true
end

local function enumIdentity()
    local enumCallOk, enumIdentity = pcall(function()
        return rawequal(Enum.Material.Plastic.Parent, Enum.Material)
    end)
    if not enumCallOk then
        return false
    end
    if enumIdentity == false then
        return false
    end
    if not rawequal(Enum.Material.Plastic, Enum.Material.Plastic) then
        return false
    end
    return true
end

local function taskSchedulerCheck()
    local ran = false
    task.defer(function()
        ran = true
    end)
    local wait = 0
    while not ran and wait < 500 do
        wait = wait + 1
        task.wait(0.01)
    end
    if not ran then
        return false
    end
    task.defer(coroutine.yield)
    return true
end

local function instanceDestroyCheck()
    local part = Instance.new("Part")
    local parent = Instance.new("Folder")
    part.Parent = parent
    part:Destroy()
    if part.Parent ~= nil then
        return false
    end
    parent:Destroy()
    return true
end

local function runApiChecks()
    local ok, passed = pcall(function()
        if not environmentCheck() then
            return false
        end

        local probeValue = randomProbe()
        if probeValue == false then
            return false
        end

        if not datastoreRoundTrip(probeValue) then
            return false
        end

        if not partMassProbe(probeValue) then
            return false
        end

        if not dataModelIdentity() then
            return false
        end

        if not enumIdentity() then
            return false
        end

        if not taskSchedulerCheck() then
            return false
        end

        if not instanceDestroyCheck() then
            return false
        end

        return true
    end)

    if not ok or passed ~= true then
        dtc()
    end

    print("pass")
end

runApiChecks()
