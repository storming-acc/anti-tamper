local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local rs = game:GetService("RunService")

local lastPos = root.Position
local elapsed = 0
local detected = false

repeat
    local dt = rs.Heartbeat:Wait()
    local currentPos = root.Position
    local delta = (currentPos - lastPos).Magnitude
    local maxPossible = (hum.WalkSpeed + 10) * dt

    if delta > maxPossible then
        detected = true
    end

    lastPos = currentPos
    elapsed += 1
until elapsed > 300

if detected then error("dtc") end
print("ud")
