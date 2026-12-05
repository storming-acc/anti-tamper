local camera = workspace.CurrentCamera

if typeof(camera.CFrame) ~= "CFrame" then error("dtc") end
if typeof(camera.Focus) ~= "CFrame" then error("dtc") end

local cf1 = camera.CFrame
game:GetService("RunService").Heartbeat:Wait()
local cf2 = camera.CFrame

if typeof(cf1) ~= "CFrame" then error("dtc") end
if typeof(cf2) ~= "CFrame" then error("dtc") end

local pos = camera.CFrame.Position
if typeof(pos) ~= "Vector3" then error("dtc") end

if camera.CFrame.Position == Vector3.new(0, 0, 0) then error("dtc") end
if camera.Focus.Position == Vector3.new(0, 0, 0) then error("dtc") end

local vp = camera.ViewportSize
if vp.X <= 0 then error("dtc") end
if vp.Y <= 0 then error("dtc") end

if camera.CameraType ~= Enum.CameraType.Custom and
   camera.CameraType ~= Enum.CameraType.Scriptable and
   camera.CameraType ~= Enum.CameraType.Follow then error("dtc") end

if camera.FieldOfView <= 0 then error("dtc") end
if camera.FieldOfView > 120 then error("dtc") end

print("ud")
