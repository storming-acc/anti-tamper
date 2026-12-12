local uis = game:GetService("UserInputService")
local camera = workspace.CurrentCamera

local viewportSize = camera.ViewportSize

if viewportSize.X <= 0 then error("dtc") end
if viewportSize.Y <= 0 then error("dtc") end
if viewportSize.X < 100 then error("dtc") end
if viewportSize.Y < 100 then error("dtc") end

local screenGui = Instance.new("ScreenGui")
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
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
if math.abs(absSize.X - viewportSize.X) > 20 then error("dtc") end
if math.abs(absSize.Y - viewportSize.Y) > 20 then error("dtc") end

if not uis.KeyboardEnabled and not uis.TouchEnabled and not uis.GamepadEnabled then error("dtc") end

screenGui:Destroy()
print("ud")
