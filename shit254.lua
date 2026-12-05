local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local cf = CFrame.new(10, 20, 30) * CFrame.Angles(0, math.pi / 2, 0)
if tostring(cf.LookVector) ~= "-1, -0, 4.371138828673793e-08" then b() end
if tostring(cf.XVector) ~= "-4.371138828673793e-08, 0, -1" then b() end
if tostring(cf:PointToWorldSpace(Vector3.new(1, 0, 0))) ~= "10, 20, 29" then b() end
local p = Instance.new("Part")
p.CFrame = cf
if tostring(p.Position) ~= "10, 20, 30" then b() end
if tostring(p.Orientation) ~= "0, 90, 0" then b() end
if tostring(p.CFrame:PointToObjectSpace(Vector3.new(11, 20, 30))) ~= "-4.371138828673793e-08, 0, 1" then b() end
print("ud")
