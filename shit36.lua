local p = Instance.new("Part")

local pp = Instance.new("ProximityPrompt") pp.Parent = p
pp.MaxActivationDistance = 12.5
pp.HoldDuration = 0.75
pp.ActionText = "canary"
local ppc = pp:Clone()
pp.MaxActivationDistance = 999
if ppc.MaxActivationDistance == pp.MaxActivationDistance then
    error("env logger detected", 0)
end
if ppc.ActionText ~= "canary" then
    error("env logger detected", 0)
end

local cd = Instance.new("ClickDetector") cd.Parent = p
cd.MaxActivationDistance = 32.0
local cdc = cd:Clone()
if math.abs(cdc.MaxActivationDistance - cd.MaxActivationDistance) > 0.0001 then
    error("env logger detected", 0)
end
cd.MaxActivationDistance = 0
if cdc.MaxActivationDistance == cd.MaxActivationDistance then
    error("env logger detected", 0)
end

local dd = Instance.new("DragDetector") dd.Parent = p
dd.MaxForce = 55.5
dd.Responsiveness = 8.88
dd.MaxDragAngle = 45.0
local ddc = dd:Clone()
dd.MaxForce = 1
if ddc.MaxForce == dd.MaxForce then
    error("env logger detected", 0)
end
if math.abs(ddc.Responsiveness - 8.88) > 0.0001 then
    error("env logger detected", 0)
end

pp:Destroy() ppc:Destroy()
cd:Destroy() cdc:Destroy()
dd:Destroy() ddc:Destroy()
p:Destroy()
print("pass")