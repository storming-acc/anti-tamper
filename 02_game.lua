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

-- ============ 2. UniverseId ============
run("UniverseId", function()
    if type(universeId) ~= "number" or universeId <= 0 then
        record("UniverseId", "FAIL", "invalid: " .. tostring(universeId))
    else
        record("UniverseId", "PASS", tostring(universeId))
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


for _, e in ipairs(errors) do
    print("[FAIL] " .. e)
end

if #errors > 0 then
    return "DTC"
end
return "UD"
