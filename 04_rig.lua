local Players     = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player      = Players.LocalPlayer

-- ============ Local values ============
local userId    = player and player.UserId
local universeId = game.GameId -- Roblox universe/experience ID
local jobId     = game.JobId
local username  = player and player.Name
-- ============ Report + error collectors ============
local results, errors = {}, {}

local function record(name, status, msg)
    table.insert(results, { name = name, status = status, msg = msg or "" })
    if status == "FAIL" then
        table.insert(errors, name .. ": " .. (msg or ""))
    end
end

local function run(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        record(name, "FAIL", "check crashed: " .. tostring(err))
    end
end

-- ============ HTTP helper ============
local requestFunc = (syn and syn.request) or (http and http.request) or request
local function httpGetJSON(url)
    if not requestFunc then return nil, "no HTTP support", nil end
    local ok, resp = pcall(function()
        return requestFunc({
            Url = url, Method = "GET",
            Headers = { ["Content-Type"] = "application/json" }
        })
    end)
    if not ok or not resp then return nil, "request failed", nil end
    if resp.StatusCode ~= 200 then
        return nil, "HTTP " .. tostring(resp.StatusCode), resp.StatusCode
    end
    local ok2, data = pcall(function() return HttpService:JSONDecode(resp.Body) end)
    if not ok2 then return nil, "JSON decode failed", resp.StatusCode end
    return data, nil, resp.StatusCode
end
local character = player and player.Character

if not character and player then
    for _ = 1, 20 do
        character = player.Character
        if character then break end
        task.wait(0.1)
    end
end
-- ============ Enum normalization (FIX #1) ============
local function enumName(v)
    if typeof(v) == "EnumItem" then return v.Name end
    local s = tostring(v)
    -- strip "Enum.HumanoidRigType." prefix if it's a stringified enum
    return (s:gsub("^Enum%.HumanoidRigType%.", ""))
end

-- ============ Limb constants ============
local R6_LIMBS = {
    "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart"
}
local R15_LIMBS = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
    "HumanoidRootPart"
}

local function hasAllLimbs(model, list)
    for _, n in ipairs(list) do
        if not model:FindFirstChild(n) then return false end
    end
    return true
end
local function detectByLimbs(model)
    if hasAllLimbs(model, R15_LIMBS) then return "R15" end
    if hasAllLimbs(model, R6_LIMBS)  then return "R6" end
    if model:FindFirstChild("UpperTorso") or model:FindFirstChild("LowerTorso") then
        return "R15-partial"
    end
    if model:FindFirstChild("Torso") then return "R6-partial" end
    return "none"
end
-- ============ 5. Rig + limbs ============
run("Rig", function()
    if not character then
        record("Rig", "FAIL", "character not loaded"); return
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        record("Rig", "FAIL", "no Humanoid"); return
    end

    local rig = humanoid.RigType
    local rigName = enumName(rig)   -- FIX #1: handles strings and EnumItems
    local limbRig = detectByLimbs(character)

    if rigName == "R15" then
        if limbRig == "R15" then
            record("Rig", "PASS", "R15 + limbs OK")
        elseif limbRig == "R15-partial" then
            record("Rig", "FAIL", "R15 RigType but partial limbs")
        else
            record("Rig", "FAIL", "R15 RigType but limbs=" .. limbRig)
        end
    elseif rigName == "R6" then
        if limbRig == "R6" then
            record("Rig", "PASS", "R6 + limbs OK")
        elseif limbRig == "R6-partial" then
            record("Rig", "FAIL", "R6 RigType but partial limbs")
        else
            record("Rig", "FAIL", "R6 RigType but limbs=" .. limbRig)
        end
    else
        record("Rig", "FAIL", "unknown RigType: " .. tostring(rigName))
    end
end)


for _, e in ipairs(errors) do
    print("[FAIL] " .. e)
end

if #errors > 0 then
    return "DTC"
end
return "UD"
