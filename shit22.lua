
local m = Instance.new("Model")
local p = Instance.new("Part")
p.Name = "T"
p.Parent = m
local ov = Instance.new("ObjectValue")
ov.Value = p
ov.Parent = m
local c = m:Clone()
local cp = c:FindFirstChild("T")
local co = c:FindFirstChildOfClass("ObjectValue")
if co.Value == cp and co.Value ~= p then
    print("pass")
else
    error("env logger detected", 0)
end
m:Destroy()
c:Destroy()