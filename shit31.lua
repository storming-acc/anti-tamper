local ch = Instance.new("ChorusSoundEffect")
ch.Depth = 0.55
ch.Mix = 0.33
local cc = ch:Clone()

if math.abs(cc.Depth - ch.Depth) > 0.0001 then
    error("env logger detected [ChorusSoundEffect.Depth]", 0)
end
ch.Mix = 1
if cc.Mix == ch.Mix then
    error("env logger detected [ChorusSoundEffect.Mix]", 0)
end

ch:Destroy() cc:Destroy()
print("pass")