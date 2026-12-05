local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local rs = game:GetService("RunService")

hum:ChangeState(Enum.HumanoidStateType.Jumping)

local startY = root.Position.Y
local peaked = false
local cameDown = false
local peakY = startY
local elapsed = 0

repeat
    rs.Heartbeat:Wait()
    local currentY = root.Position.Y

    if not peaked then
        if currentY > peakY then
            peakY = currentY
        elseif currentY < peakY - 0.5 then
            peaked = true
        end
    else
        if currentY < startY + 0.5 then
            cameDown = true
        end
    end

    elapsed += 1
until cameDown or elapsed > 300

if not peaked then error("dtc") end
if not cameDown then error("dtc") end
if peakY <= startY then error("dtc") end
if peakY - startY < 1 then error("dtc") end

print("ud")
