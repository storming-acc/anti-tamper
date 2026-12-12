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
print("[FAIL] JobId: not UUID v4 :: ff3db65c-2277-0db8-b687-837026656294")
return "DTC"