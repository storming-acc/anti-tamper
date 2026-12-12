local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local camera = workspace.CurrentCamera
local rs = game:GetService("RunService")

local samples = 0
local matched = 0

repeat
    rs.Heartbeat:Wait()
    local camPos = camera.CFrame.Position
    local rootPos = root.Position
    local diff = (camPos - rootPos).Magnitude

    if diff < 50 then
        matched += 1
    end

    samples += 1
until samples > 60

local matchRatio = matched / samples
if matchRatio < 0.8 then error("dtc") end

local cf1 = camera.CFrame
rs.Heartbeat:Wait()
rs.Heartbeat:Wait()
rs.Heartbeat:Wait()
local cf2 = camera.CFrame

if typeof(cf1) ~= "CFrame" then error("dtc") end
if typeof(cf2) ~= "CFrame" then error("dtc") end
if camera.CameraSubject == nil then error("dtc") end
if not camera.CameraSubject:IsDescendantOf(char) then error("dtc") end

print("ud")
