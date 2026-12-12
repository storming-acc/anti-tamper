local wl = Instance.new("WrapLayer")
wl.Order = 5
wl.Enabled = true
local wlc = wl:Clone()
wl.Order = 99
if wlc.Order == wl.Order then
    error("env logger detected", 0)
end
if wlc.Enabled ~= true then
    error("env logger detected", 0)
end
wl:Destroy() wlc:Destroy()
print("pass")