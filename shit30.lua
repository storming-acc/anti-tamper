
local tr = Instance.new("TremoloSoundEffect")
tr.Frequency = 4.44
local cp = Instance.new("CompressorSoundEffect")
cp.Threshold = -24.0

local tc = tr:Clone()
local cc = cp:Clone()


if math.abs(tc.Frequency - tr.Frequency) > 0.0001 then
    error("env logger detected [TremoloSoundEffect.Frequency]", 0)
end

cp.Threshold = 0
if cc.Threshold == cp.Threshold then
    error("env logger detected [CompressorSoundEffect.Threshold]", 0)
end

tr:Destroy() tc:Destroy()
cp:Destroy() cc:Destroy()
print("pass")