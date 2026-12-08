local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local t1 = type(getmetatable(Vector3.new(1, 2, 3)))
if t1 ~= "string" then b() end
if getmetatable(Vector3) ~= nil then b() end
if type(getmetatable(Color3.new(1, 1, 1))) ~= "string" then b() end
print("ud")
