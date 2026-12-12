
local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoidRootPart = character:WaitForChild("HumanoidRootPart")

if humanoidRootPart.CFrame == Instance.new("Part").CFrame then
    print("DETECTED")
else
    print("pass")
end
