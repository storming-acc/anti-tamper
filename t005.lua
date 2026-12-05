local p = Instance.new("Part")
p.AssemblyLinearVelocity = Vector3.new(1.5, -2.25, 3.125)
p.AssemblyAngularVelocity = Vector3.new(0.5, 0.25, -0.125)
local a, v = pcall(function() return p:GetVelocityAtPosition(Vector3.new(2, 3, 4)) end)
if not a or typeof(v) ~= "Vector3" or v.X ~= 0 or v.Y ~= 0 or v.Z ~= 0 then error("dtc") end
p:Destroy()
print("ud")
