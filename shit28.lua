
local rv = Instance.new("ReverbSoundEffect")
rv.DecayTime = 3.75
local eq = Instance.new("EqualizerSoundEffect")
eq.HighGain = -6.5

local rc = rv:Clone()
local ec = eq:Clone()


if math.abs(rc.DecayTime - rv.DecayTime) > 0.0001 then
    error("env logger detected [ReverbSoundEffect.DecayTime]", 0)
end

eq.HighGain = 0
if ec.HighGain == eq.HighGain then
    error("env logger detected [EqualizerSoundEffect.HighGain]", 0)
end

rv:Destroy() rc:Destroy()
eq:Destroy() ec:Destroy()
print("pass")