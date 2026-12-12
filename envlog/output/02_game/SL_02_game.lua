-- dump by LeakD

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local userId = player and player.UserId
local universeId = game.GameId -- Roblox universe/experience ID
local jobId = game.JobId
local username = player and player.Name
local results, errors = {}, {}
local requestFunc = (syn and syn.request) or (http and http.request) or request
local userApiOk = false
local gameApiStatus = nil
local gameApiOk = false
print("[FAIL] UserAPI: JSON decode failed")
return "DTC"