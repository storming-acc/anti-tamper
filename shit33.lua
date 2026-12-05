local p0 = Instance.new("Part")
local p1 = Instance.new("Part")
local a0 = Instance.new("Attachment") a0.Parent = p0
local a1 = Instance.new("Attachment") a1.Parent = p1

local lv = Instance.new("LinearVelocity")
lv.Attachment0 = a0
lv.LineVelocity = 5.55
lv.MaxForce = 100.0
local lvc = lv:Clone()
lv.LineVelocity = 999
if lvc.LineVelocity == lv.LineVelocity then
    error("env logger detected", 0)
end

local av = Instance.new("AngularVelocity")
av.Attachment0 = a0
av.MaxTorque = 33.3
local avc = av:Clone()
if math.abs(avc.MaxTorque - av.MaxTorque) > 0.0001 then
    error("env logger detected", 0)
end

local ao = Instance.new("AlignOrientation")
ao.Attachment0 = a0 ao.Attachment1 = a1
ao.Responsiveness = 9.99
local aoc = ao:Clone()
ao.Responsiveness = 1
if aoc.Responsiveness == ao.Responsiveness then
    error("env logger detected", 0)
end

local nc = Instance.new("NoCollisionConstraint")
nc.Part0 = p0 nc.Part1 = p1
local ncc = nc:Clone()
if ncc.Part0 ~= p0 or ncc.Part1 ~= p1 then
    error("env logger detected", 0)
end
nc.Part0 = p1
if ncc.Part0 == nc.Part0 then
    error("env logger detected", 0)
end

local rc = Instance.new("RigidConstraint")
rc.Attachment0 = a0 rc.Attachment1 = a1
local rcc = rc:Clone()
if rcc.Attachment0 ~= a0 or rcc.Attachment1 ~= a1 then
    error("env logger detected", 0)
end

lv:Destroy() lvc:Destroy()
av:Destroy() avc:Destroy()
ao:Destroy() aoc:Destroy()
nc:Destroy() ncc:Destroy()
rc:Destroy() rcc:Destroy()
p0:Destroy() p1:Destroy()
print("pass")