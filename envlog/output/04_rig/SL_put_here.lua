-- dump by LeakD

return "UD"
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local userId = player and player.UserId
local universeId = game.GameId -- Roblox universe/experience ID
local jobId = game.JobId
local username = player and player.Name
local results, errors = {}, {}
local requestFunc = (syn and syn.request) or (http and http.request) or request
local character = player and player.Character
local R6_LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }
local R15_LIMBS = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot", "HumanoidRootPart" }