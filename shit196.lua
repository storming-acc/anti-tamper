local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
if tostring(p.Material) ~= "Enum.Material.Plastic" then b() end
if p.Transparency ~= 0 or p.Reflectance ~= 0 then b() end
if p.Anchored ~= false or p.CanCollide ~= true then b() end
print("ud")
