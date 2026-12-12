local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

if not Players or not RunService then
    error("environment mismatch")
end

local count = #Players:GetPlayers()

if count <= 0 then
    error("env logger")
end

print("pass")