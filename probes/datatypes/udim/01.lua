local screenGui = Instance.new("ScreenGui")
screenGui.ResetOnSpawn = false
screenGui.Parent = game:GetService("Players").LocalPlayer.PlayerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(1, 0, 1, 0)
frame.Parent = screenGui

task.wait(0.1)

local absSize = frame.AbsoluteSize
if absSize.X <= 0 then error("dtc") end
if absSize.Y <= 0 then error("dtc") end
if absSize.X < 100 then error("dtc") end
if absSize.Y < 100 then error("dtc") end

local inner = Instance.new("Frame")
inner.Size = UDim2.new(0.5, 0, 0.5, 0)
inner.Parent = frame

task.wait(0.1)

local innerSize = inner.AbsoluteSize
if innerSize.X <= 0 then error("dtc") end
if innerSize.Y <= 0 then error("dtc") end
if math.abs(innerSize.X - absSize.X * 0.5) > 2 then error("dtc") end
if math.abs(innerSize.Y - absSize.Y * 0.5) > 2 then error("dtc") end

screenGui:Destroy()
print("ud")
