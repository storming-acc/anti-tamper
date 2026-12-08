local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(Rect.new(0, 0, 10, 20).Min) ~= "0, 0" then b() end
if tostring(Rect.new(0, 0, 10, 20).Max) ~= "10, 20" then b() end
local r = Ray.new(Vector3.new(), Vector3.new(1, 0, 0))
if tostring(r.Unit.Direction) ~= "1, 0, 0" then b() end
if tostring(r.Origin) ~= "0, 0, 0" then b() end
local ok, r3 = pcall(function() return Region3.new(Vector3.new(1, 1, 1), Vector3.new(2, 2, 2)) end)
if not ok then b() end
if tostring(r3.CFrame.Position) ~= "1.5, 1.5, 1.5" then b() end
print("ud")
