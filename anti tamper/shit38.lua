local p = Instance.new("Part")

local bv = Instance.new("BodyVelocity") bv.Parent = p
bv.P = 12500.5
bv.Velocity = Vector3.new(1.1, 2.2, 3.3)
local bvc = bv:Clone()
bv.P = 1
if bvc.P == bv.P then
    error("env logger detected", 0)
end
if bvc.Velocity ~= Vector3.new(1.1, 2.2, 3.3) then
    error("env logger detected", 0)
end

local bp = Instance.new("BodyPosition") bp.Parent = p
bp.P = 9999.9
bp.D = 1500.5
bp.Position = Vector3.new(5.5, 6.6, 7.7)
local bpc = bp:Clone()
bp.D = 0
if bpc.D == bp.D then
    error("env logger detected", 0)
end
if math.abs(bpc.P - 9999.9) > 0.001 then
    error("env logger detected", 0)
end

local bg = Instance.new("BodyGyro") bg.Parent = p
bg.P = 3000.3
bg.D = 500.5
local bgc = bg:Clone()
bg.P = 0
if bgc.P == bg.P then
    error("env logger detected", 0)
end
if math.abs(bgc.D - 500.5) > 0.001 then
    error("env logger detected", 0)
end

local bf = Instance.new("BodyForce") bf.Parent = p
bf.Force = Vector3.new(10.1, 20.2, 30.3)
local bfc = bf:Clone()
bf.Force = Vector3.new(0, 0, 0)
if bfc.Force == bf.Force then
    error("env logger detected", 0)
end

bv:Destroy() bvc:Destroy()
bp:Destroy() bpc:Destroy()
bg:Destroy() bgc:Destroy()
bf:Destroy() bfc:Destroy()
p:Destroy()
print("pass")