local ac = Instance.new("AudioCompressor")
ac.Threshold = -24.5
ac.Ratio = 4.44
ac.Attack = 0.88
local acc = ac:Clone()
ac.Threshold = 0
if acc.Threshold == ac.Threshold then
    error("env logger detected", 0)
end
if math.abs(acc.Ratio - 4.44) > 0.0001 then
    error("env logger detected", 0)
end
ac:Destroy() acc:Destroy()
print("pass")