local at = Instance.new("AudioTremolo")
at.Frequency = 7.77
at.Depth = 0.55
at.Duty = 0.33
local atc = at:Clone()
at.Frequency = 0
if atc.Frequency == at.Frequency then
    error("env logger detected", 0)
end
if math.abs(atc.Depth - 0.55) > 0.0001 then
    error("env logger detected", 0)
end
at:Destroy() atc:Destroy()
print("pass")