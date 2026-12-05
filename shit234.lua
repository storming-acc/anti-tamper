local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(vector) ~= "table" then b() end
local v = vector.create(1, 2, 3)
if typeof(v) ~= "Vector3" then b() end
print("ud")
