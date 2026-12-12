local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local rs = game:GetService("RunService")

local samples = 0
local matched = 0

repeat
    rs.Heartbeat:Wait()
    local centerOfMass = root.AssemblyCenterOfMass
    local rootPos = root.Position
    local diff = (centerOfMass - rootPos).Magnitude

    if typeof(centerOfMass) ~= "Vector3" then error("dtc") end
    if diff < 20 then matched += 1 end

    samples += 1
until samples > 60

if matched == 0 then error("dtc") end

local ratio = matched / samples
if ratio < 0.8 then error("dtc") end

local com1 = root.AssemblyCenterOfMass
rs.Heartbeat:Wait()
rs.Heartbeat:Wait()
local com2 = root.AssemblyCenterOfMass

if typeof(com1) ~= "Vector3" then error("dtc") end
if typeof(com2) ~= "Vector3" then error("dtc") end
if com1 == Vector3.new(0, 0, 0) then error("dtc") end
if com2 == Vector3.new(0, 0, 0) then error("dtc") end

print("ud")
