local ae = Instance.new("AudioEcho")
ae.DelayTime = 0.33
ae.Feedback = 0.77
ae.WetLevel = -6.5
local aec = ae:Clone()
ae.DelayTime = 0
if aec.DelayTime == ae.DelayTime then
    error("env logger detected", 0)
end
if math.abs(aec.Feedback - 0.77) > 0.0001 then
    error("env logger detected", 0)
end
ae:Destroy() aec:Destroy()
print("pass")