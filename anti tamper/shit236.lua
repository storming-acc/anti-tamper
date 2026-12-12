local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(vector) ~= "table" then b() end
local v = vector.create(3, 4, 0)
if v.Magnitude ~= 5 then b() end
if (vector.create(1, 2, 3) == vector.create(1, 2, 3)) ~= true then b() end
if tostring(vector.one) ~= "1, 1, 1" then b() end
print("ud")
