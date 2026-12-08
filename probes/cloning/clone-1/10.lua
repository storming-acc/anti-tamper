local p0 = Instance.new("Part")
local p1 = Instance.new("Part")
local a0 = Instance.new("Attachment") a0.Parent = p0
local a1 = Instance.new("Attachment") a1.Parent = p1


local sp = Instance.new("SpringConstraint")
sp.Attachment0 = a0 sp.Attachment1 = a1
sp.Stiffness = 88.8 sp.Damping = 0.25
local sc = sp:Clone()
sp.Stiffness = 1
if sc.Stiffness == sp.Stiffness then
    error("env logger detected [SpringConstraint.Stiffness]", 0)
end


local rp = Instance.new("RopeConstraint")
rp.Attachment0 = a0 rp.Attachment1 = a1
rp.WinchSpeed = 13.37
local rc = rp:Clone()
if math.abs(rc.WinchSpeed - rp.WinchSpeed) > 0.0001 then
    error("env logger detected [RopeConstraint.WinchSpeed]", 0)
end


local hc = Instance.new("HingeConstraint")
hc.Attachment0 = a0 hc.Attachment1 = a1
hc.UpperAngle = 45.0 hc.LowerAngle = -45.0
local hcc = hc:Clone()
if hcc.Attachment0 ~= a0 or hcc.Attachment1 ~= a1 then
    error("env logger detected [HingeConstraint.Attachment refs]", 0)
end


local ap = Instance.new("AlignPosition")
ap.Attachment0 = a0 ap.Attachment1 = a1
ap.Responsiveness = 7.77 ap.MaxVelocity = 50.0
local apc = ap:Clone()
ap.Responsiveness = 200
if apc.Responsiveness == ap.Responsiveness then
    error("env logger detected [AlignPosition.Responsiveness]", 0)
end


local wc = Instance.new("WeldConstraint")
wc.Part0 = p0 wc.Part1 = p1
local wcc = wc:Clone()
if wcc.Part0 ~= p0 or wcc.Part1 ~= p1 then
    error("env logger detected [WeldConstraint.Part refs]", 0)
end
wc.Part0 = p1
if wcc.Part0 == wc.Part0 then
    error("env logger detected [WeldConstraint.Part0 clone leaked]", 0)
end

sp:Destroy() sc:Destroy()
rp:Destroy() rc:Destroy()
hc:Destroy() hcc:Destroy()
ap:Destroy() apc:Destroy()
wc:Destroy() wcc:Destroy()
p0:Destroy() p1:Destroy()
print("pass")