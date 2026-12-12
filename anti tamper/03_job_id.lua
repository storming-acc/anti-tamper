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


for _, e in ipairs(errors) do
    print("[FAIL] " .. e)
end

if #errors > 0 then
    return "DTC"
end
return "UD"
