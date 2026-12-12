--[[
    Merged Rig + Identity Verification — Resilient Mode v4
    Fixes applied:
      1. Rig comparison normalizes strings / EnumItems (fixes "unknown RigType: R6")
      2. GameAPI empty-response case is distinguished from nil-err
      3. UserAPI missing-name field is distinguished from mismatch
      4. JobId validated as UUID v4 (catches 6a6a93a2-f932-ec9d-e4ff-...)
      5. AuthSymmetry returns SKIP when no API data is available
--]]

local Players     = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player      = Players.LocalPlayer

-- ============ Local values ============
local userId    = player and player.UserId
local universeId = game.GameId -- Roblox universe/experience ID
local jobId     = game.JobId
local username  = player and player.Name
local character = player and player.Character

if not character and player then
    for _ = 1, 20 do
        character = player.Character
        if character then break end
        task.wait(0.1)
    end
end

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

-- ============ 1. UserId ============
run("UserId", function()
    if type(userId) ~= "number" or userId <= 50000 then
        record("UserId", "FAIL", "too small/invalid: " .. tostring(userId))
    else
        record("UserId", "PASS", tostring(userId))
    end
end)

-- ============ 2. UniverseId ============
run("UniverseId", function()
    if type(universeId) ~= "number" or universeId <= 0 then
        record("UniverseId", "FAIL", "invalid: " .. tostring(universeId))
    else
        record("UniverseId", "PASS", tostring(universeId))
    end
end)

-- ============ 3. JobId ============
run("JobId", function()
    if type(jobId) ~= "string" or #jobId < 8 then
        record("JobId", "FAIL", "missing/too short: " .. tostring(jobId))
        return
    end

    local stripped = jobId:gsub("-", "")
    local subFails = {}

    -- 3a. generic UUID shape
    local UUID_ANY = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
    if not jobId:match(UUID_ANY) then
        table.insert(subFails, "not valid UUID")
    end

    -- 3b. strict UUID v4 (FIX #4) — 3rd segment starts with 4, 4th with [89ab]
    local UUID_V4 = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-4%x%x%x%-[89abAB]%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
    if jobId:match(UUID_ANY) and not jobId:match(UUID_V4) then
        table.insert(subFails, "not UUID v4")
    end

    -- 3c. must contain hex letters
    if not stripped:match("[a-fA-F]") then
        table.insert(subFails, "no hex letters")
    end

    -- 3d. no 4+ identical consecutive chars
    local maxRun, runLen = 1, 1
    for i = 2, #stripped do
        if stripped:sub(i,i) == stripped:sub(i-1,i-1) then
            runLen = runLen + 1
            if runLen > maxRun then maxRun = runLen end
        else
            runLen = 1
        end
    end
    if maxRun >= 4 then
        table.insert(subFails, "repeating run len=" .. maxRun)
    end

    -- 3e. repeating letter pattern (abcdefabcdef...)
    local letters = stripped:gsub("%d", "")
    if #letters >= 8 then
        for p = 1, math.floor(#letters / 2) do
            local rep = true
            for i = 1, #letters - p do
                if letters:sub(i,i) ~= letters:sub(i+p,i+p) then
                    rep = false; break
                end
            end
            if rep then
                table.insert(subFails, "repeating letter pattern")
                break
            end
        end
    end

    -- 3f. common test patterns
    local TEST_PATTERNS = {
        "a1b2","c3d4","e5f6","abcdef","123456","654321",
        "deadbeef","cafebabe","12345678","87654321","11111111"
    }
    local low = stripped:lower()
    for _, pat in ipairs(TEST_PATTERNS) do
        if low:find(pat) then
            table.insert(subFails, "test pattern '" .. pat .. "'")
            break
        end
    end

    if #subFails > 0 then
        record("JobId", "FAIL", table.concat(subFails, ", ") .. " :: " .. jobId)
    else
        record("JobId", "PASS", jobId)
    end
end)

-- ============ 4. Username length ============
run("Username", function()
    if type(username) ~= "string" or #username <= 6 then
        record("Username", "FAIL", "too short/invalid: " .. tostring(username))
    else
        record("Username", "PASS", username)
    end
end)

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

-- ============ 6. Username ↔ UserId API ============
local userApiOk = false
run("UserAPI", function()
    if type(userId) ~= "number" or userId <= 0 then
        record("UserAPI", "SKIP", "invalid UserId"); return
    end
    local data, err, status = httpGetJSON("https://users.roblox.com/v1/users/" .. userId)
    if not data then
        if status == 429 then
            record("UserAPI", "SKIP", "rate-limited (429)")
        elseif status == 401 then
            record("UserAPI", "FAIL", "401 unauthenticated")
        else
            record("UserAPI", "FAIL", tostring(err))
        end
        return
    end

    -- FIX #3: distinguish missing name field from mismatch
    if type(data) ~= "table" or data.name == nil then
        record("UserAPI", "FAIL", "response has no 'name' field")
        return
    end

    userApiOk = true
    if data.name ~= username then
        record("UserAPI", "FAIL",
            string.format("name mismatch local='%s' api='%s'",
                tostring(username), tostring(data.name)))
    else
        record("UserAPI", "PASS", "name matches: " .. tostring(data.name))
    end
end)

-- ============ 7. UniverseId + Experience Name ↔ Roblox Games API ============
local gameApiStatus = nil
local gameApiOk = false
run("GameAPI", function()
    if type(universeId) ~= "number" or universeId <= 0 then
        record("GameAPI", "FAIL", "invalid UniverseId: " .. tostring(universeId))
        return
    end

    -- Roblox's public universe endpoint returns the official experience name.
    -- This avoids PlaceId and place-name endpoints entirely.
    local data, err, status = httpGetJSON(
        "https://games.roblox.com/v1/games?universeIds=" .. tostring(universeId)
    )
    gameApiStatus = status

    if not data then
        if status == 429 then
            record("GameAPI", "SKIP", "Roblox rate-limited the universe lookup (429)")
        elseif status == 401 or status == 403 then
            record("GameAPI", "SKIP", "Roblox denied this public API request (HTTP " .. tostring(status) .. "); this does not prove the game/session is simulated")
        else
            record("GameAPI", "SKIP", "universe lookup unavailable: " .. tostring(err))
        end
        return
    end

    if type(data) ~= "table" or type(data.data) ~= "table" or type(data.data[1]) ~= "table" then
        record("GameAPI", "FAIL", "Roblox returned an empty or malformed universe response")
        return
    end

    local universe = data.data[1]
    local apiUniverseId = tonumber(universe.id)
    local apiUniverseName = type(universe.name) == "string" and universe.name or ""

    if apiUniverseId ~= universeId then
        record("GameAPI", "FAIL", "UniverseId mismatch: API=" .. tostring(universe.id) .. ", local=" .. tostring(universeId))
        return
    end
    if apiUniverseName == "" then
        record("GameAPI", "FAIL", "Roblox returned an empty experience name")
        return
    end

    gameApiOk = true
    record("GameAPI", "PASS", "Roblox confirmed UniverseId " .. tostring(apiUniverseId))
    record("UniverseName", "PASS", apiUniverseName .. " (UniverseId " .. tostring(apiUniverseId) .. ")")
end)

-- ============ 8. Auth symmetry ============
run("AuthSymmetry", function()
    -- These are independent public Roblox APIs. Different HTTP outcomes do not
    -- establish that the client is simulated, so never fail solely on 401/403.
    if userApiOk and gameApiOk then
        record("AuthSymmetry", "PASS", "User and game identity APIs both returned valid data; no shared-auth claim made")
    else
        record("AuthSymmetry", "SKIP", "independent Roblox API availability cannot establish auth symmetry")
    end
end)


-- ============ 9. Executor file system integrity ============
local function randomBlob(size)
    local rng, parts = Random.new(), {}
    for i = 1, size do
        parts[i] = string.char(rng:NextInteger(0, 255))
    end
    return table.concat(parts)
end

run("FileSystem", function()
    for _, fn in ipairs({ readfile, writefile, delfile, listfiles, isfile, isfolder, makefolder }) do
        if type(fn) ~= "function" then
            record("FileSystem", "SKIP", "executor file functions not available")
            return
        end
    end

    local folder = "dtc_check"
    local fileName = "dtc_" .. HttpService:GenerateGUID(false) .. ".bin"
    local path = folder .. "/" .. fileName

    local function listed(dir, name)
        for _, entry in ipairs(listfiles(dir)) do
            if tostring(entry):find(name, 1, true) then return true end
        end
        return false
    end

    if not isfolder(folder) then makefolder(folder) end
    if not isfolder(folder) then
        record("FileFolder", "FAIL", "folder missing after makefolder: " .. folder)
        return
    end
    record("FileFolder", "PASS", folder)

    local payload = randomBlob(262144)
    writefile(path, payload)
    if not listed(folder, fileName) then
        record("FileWrite", "FAIL", "file not listed in folder after write: " .. fileName)
        return
    end
    record("FileWrite", "PASS", fileName)

    if readfile(path) ~= payload then
        record("FileRead", "FAIL", "content read back differs from content written")
        return
    end
    record("FileRead", "PASS", "content matches (" .. #payload .. " bytes)")

    delfile(path)
    if isfile(path) or listed(folder, fileName) then
        record("FileDelete", "FAIL", "file still present after delete: " .. fileName)
        return
    end
    record("FileDelete", "PASS", fileName)
end)

-- ============ 9b. Rename integrity ============
run("FileRename", function()
    for _, fn in ipairs({ readfile, writefile, delfile, listfiles, isfile }) do
        if type(fn) ~= "function" then
            record("FileRename", "SKIP", "executor file functions not available")
            return
        end
    end

    local folder = "dtc_check"
    local guid = HttpService:GenerateGUID(false)
    local fromPath = folder .. "/dtc_" .. guid .. ".bin"
    local toName = "dtc_" .. guid .. "_renamed.bin"
    local toPath = folder .. "/" .. toName
    local payload = randomBlob(65536)

    local function listed(dir, name)
        for _, entry in ipairs(listfiles(dir)) do
            if tostring(entry):find(name, 1, true) then return true end
        end
        return false
    end

    if not isfolder(folder) then makefolder(folder) end
    writefile(fromPath, payload)

    -- Use a native rename when the executor provides one, otherwise copy then delete.
    local nativeRename = rename or movefile
    if type(nativeRename) == "function" then
        nativeRename(fromPath, toPath)
    else
        writefile(toPath, readfile(fromPath))
        delfile(fromPath)
    end

    if isfile(fromPath) or listed(folder, "dtc_" .. guid .. ".bin") then
        record("FileRename", "FAIL", "old name still present after rename")
        return
    end
    if not listed(folder, toName) then
        record("FileRename", "FAIL", "new name not listed after rename: " .. toName)
        return
    end
    if readfile(toPath) ~= payload then
        record("FileRename", "FAIL", "content changed during rename")
        return
    end

    delfile(toPath)
    record("FileRename", "PASS", "renamed and content matches")
end)

-- ============ 10. Workspace population ============
local wsOk, wsEntries = pcall(function() return listfiles("") end)
if wsOk and type(wsEntries) == "table" and #wsEntries < 3 then
    print("highly fake")
end

for _, e in ipairs(errors) do
    print("[FAIL] " .. e)
end

if #errors > 0 then
    return "DTC"
end
return "UD"
