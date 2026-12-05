local av = Instance.new("AvatarAbilityRules")
av.EnableClimbing = true
av.EnableCrouching = false
local avc = av:Clone()
av.EnableClimbing = false
if avc.EnableClimbing == av.EnableClimbing then
    error("env logger detected", 0)
end
if avc.EnableCrouching ~= false then
    error("env logger detected", 0)
end
av:Destroy() avc:Destroy()
print("pass")