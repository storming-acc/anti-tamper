
local iv = Instance.new("IntValue")
iv.Value = 12345678
local c = iv:Clone()
if c.Value ~= iv.Value then
    error("env logger detected", 0)
end
iv.Value = 87654321
if c.Value == iv.Value then
    error("env logger detected", 0)
end
iv:Destroy()
c:Destroy()
print("pass")