local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
if tostring(p.Size) ~= "4, 1.2000000476837158, 2" then b() end
p.Size = Vector3.new(7, 8, 9)
if tostring(p.Size) ~= "7, 8, 9" then b() end
print("ud")
