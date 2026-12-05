local p = Instance.new("Part")

local fi = Instance.new("Fire") fi.Parent = p
fi.Heat = 9.99
fi.Size = 5.55
local fic = fi:Clone()
fi.Heat = 1
if fic.Heat == fi.Heat then
    error("env logger detected", 0)
end
if math.abs(fic.Size - 5.55) > 0.0001 then
    error("env logger detected", 0)
end

local sm = Instance.new("Smoke") sm.Parent = p
sm.Opacity = 0.66
sm.RiseVelocity = 4.44
sm.Size = 3.33
local smc = sm:Clone()
sm.Opacity = 0
if smc.Opacity == sm.Opacity then
    error("env logger detected", 0)
end
if math.abs(smc.RiseVelocity - 4.44) > 0.0001 then
    error("env logger detected", 0)
end

local sp = Instance.new("Sparkles") sp.Parent = p
sp.TimeScale = 0.88
local spc = sp:Clone()
sp.TimeScale = 0
if spc.TimeScale == sp.TimeScale then
    error("env logger detected", 0)
end

local lasso = Instance.new("SelectionPointLasso")
lasso.Point = Vector3.new(1.11, 2.22, 3.33)
local lassoc = lasso:Clone()
if lassoc.Point ~= lasso.Point then
    error("env logger detected", 0)
end
lasso.Point = Vector3.new(0, 0, 0)
if lassoc.Point == lasso.Point then
    error("env logger detected", 0)
end

fi:Destroy() fic:Destroy()
sm:Destroy() smc:Destroy()
sp:Destroy() spc:Destroy()
lasso:Destroy() lassoc:Destroy()
p:Destroy()
print("pass")