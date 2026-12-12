local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(vector) ~= "table" then b() end
if tostring(vector.zero) ~= "0, 0, 0" then b() end
local v = vector.create(1, 2, 3)
if v.X ~= 1 or v.Y ~= 2 or v.Z ~= 3 then b() end
print("ud")
