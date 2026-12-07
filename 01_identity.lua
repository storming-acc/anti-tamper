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

-- ============ 1. UserId ============
run("UserId", function()
    if type(userId) ~= "number" or userId <= 50000 then
        record("UserId", "FAIL", "too small/invalid: " .. tostring(userId))
    else
        record("UserId", "PASS", tostring(userId))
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


for _, e in ipairs(errors) do
    print("[FAIL] " .. e)
end

if #errors > 0 then
    return "DTC"
end
return "UD"
