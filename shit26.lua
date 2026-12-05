
local h = Instance.new("Highlight")
local p = Instance.new("Part")
h.Adornee = p
h.FillTransparency = 0.5
local c = h:Clone()
if c.Adornee ~= p then
    error("env logger detected", 0)
end
if math.abs(c.FillTransparency - 0.5) > 0.0001 then
    error("env logger detected", 0)
end
h:Destroy()
c:Destroy()
p:Destroy()
print("pass")