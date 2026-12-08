local p = Instance.new("Part")
local a0 = Instance.new("Attachment") a0.Parent = p
local a1 = Instance.new("Attachment") a1.Parent = p

local pe = Instance.new("ParticleEmitter") pe.Parent = p
pe.Rate = 44.4
pe.Drag = 0.88
pe.LightEmission = 0.55
pe.VelocityInheritance = 0.33
local pec = pe:Clone()
pe.Rate = 999
if pec.Rate == pe.Rate then
    error("env logger detected", 0)
end

local tr = Instance.new("Trail")
tr.Attachment0 = a0 tr.Attachment1 = a1
tr.Lifetime = 2.75
tr.MaxLength = 50.0
local trc = tr:Clone()
if math.abs(trc.Lifetime - tr.Lifetime) > 0.0001 then
    error("env logger detected", 0)
end
tr.Lifetime = 0
if trc.Lifetime == tr.Lifetime then
    error("env logger detected", 0)
end

local pl = Instance.new("PointLight") pl.Parent = p
pl.Range = 16.5
pl.Brightness = 3.3
local plc = pl:Clone()
pl.Range = 1
if plc.Range == pl.Range then
    error("env logger detected", 0)
end

local sl = Instance.new("SpotLight") sl.Parent = p
sl.Angle = 75.0
sl.Range = 22.2
local slc = sl:Clone()
if math.abs(slc.Angle - sl.Angle) > 0.0001 then
    error("env logger detected", 0)
end

local bb = Instance.new("BillboardGui") bb.Parent = p
bb.MaxDistance = 100.0
bb.Brightness = 1.5
local bbc = bb:Clone()
bb.MaxDistance = 0
if bbc.MaxDistance == bb.MaxDistance then
    error("env logger detected", 0)
end

pe:Destroy() pec:Destroy()
tr:Destroy() trc:Destroy()
pl:Destroy() plc:Destroy()
sl:Destroy() slc:Destroy()
bb:Destroy() bbc:Destroy()
p:Destroy()
print("pass")