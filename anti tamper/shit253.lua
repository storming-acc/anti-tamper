local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local u = Vector3.new(0, 0, 0).Unit
if u.X == u.X then b() end
if tostring(u) ~= "nan, nan, nan" then b() end
if typeof(Vector3.new()) ~= "Vector3" then b() end
print("ud")
