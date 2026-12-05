local p = Instance.new("Part")
local q = Instance.new("WedgePart")
local a, b = pcall(function() return p.GetTouchingParts == q.GetTouchingParts end)
p:Destroy()
q:Destroy()
if not a or b ~= true then error("dtc") end
print("ud")
