local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(buffer.create(4)) ~= "buffer" then b() end
local ok, r3 = pcall(function() return Region3.new(Vector3.new(), Vector3.new(1, 1, 1)) end)
if not ok or typeof(r3) ~= "Region3" then b() end
if typeof(Ray.new(Vector3.new(), Vector3.new(1, 0, 0))) ~= "Ray" then b() end
if typeof(Rect.new(0, 0, 1, 1)) ~= "Rect" then b() end
if typeof(TweenInfo.new()) ~= "TweenInfo" then b() end
if typeof(PhysicalProperties.new(1, 2, 3)) ~= "PhysicalProperties" then b() end
print("ud")
