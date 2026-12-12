local a = Instance.new("Part")
local b = Instance.new("Part")
b.Parent = a
local c, d = pcall(function() return b:FindFirstAncestorOfClass({}) end)
local e = a:FindFirstChildOfClass("BasePart")
a:Destroy()
b:Destroy()
if not c or d ~= nil or e ~= nil then error("dtc") end
print("ud")
