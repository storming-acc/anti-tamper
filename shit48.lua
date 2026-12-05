local anim = Instance.new("AnimationConstraint")
anim.AngularDamping = 3.33
anim.LinearDamping = 7.77
anim.AngularStrength = 0.55
local animc = anim:Clone()
anim.AngularDamping = 0
if animc.AngularDamping == anim.AngularDamping then
    error("env logger detected", 0)
end
if math.abs(animc.LinearDamping - 7.77) > 0.0001 then
    error("env logger detected", 0)
end
anim:Destroy() animc:Destroy()
print("pass")