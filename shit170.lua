local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local v = Vector3.new("a", 2, 3)
if tostring(v) ~= "0, 2, 3" then b() end
if v.X ~= 0 then b() end
print("ud")
