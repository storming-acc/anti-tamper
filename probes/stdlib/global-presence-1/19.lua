local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(Vector3.new(1, 2, 3)) ~= "1, 2, 3" then b() end
if tostring(Vector3.zero) ~= "0, 0, 0" then b() end
if tostring(Vector3.xAxis) ~= "1, 0, 0" then b() end
if tostring(Vector3.new(1e20, 0, 0)) ~= "100000002004087730000, 0, 0" then b() end
print("ud")
