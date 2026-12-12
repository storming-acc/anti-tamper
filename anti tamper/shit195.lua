local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
if tostring(p.Color) ~= "0.639216, 0.635294, 0.647059" then b() end
if tostring(p.BrickColor) ~= "Medium stone grey" then b() end
if p.Name ~= "Part" or p.ClassName ~= "Part" then b() end
print("ud")
