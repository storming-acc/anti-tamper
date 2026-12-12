local ad = Instance.new("AccessoryDescription")
ad.AssetId = 123456789
ad.Order = 3
ad.IsLayered = true
local adc = ad:Clone()
ad.AssetId = 0
if adc.AssetId == ad.AssetId then
    error("env logger detected", 0)
end
if adc.IsLayered ~= true then
    error("env logger detected", 0)
end
ad:Destroy() adc:Destroy()
print("pass")