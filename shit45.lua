local ar = Instance.new("AudioReverb")
ar.DecayTime = 4.44
ar.Density = 0.88
ar.WetLevel = -3.5
ar.DryLevel = -6.6
local arc = ar:Clone()
ar.DecayTime = 0
if arc.DecayTime == ar.DecayTime then
    error("env logger detected", 0)
end
if math.abs(arc.Density - 0.88) > 0.0001 then
    error("env logger detected", 0)
end
ar:Destroy() arc:Destroy()
print("pass")