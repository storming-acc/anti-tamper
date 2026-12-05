local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(Enum) ~= "userdata" then b() end
if typeof(Enum.Material) ~= "Enum" then b() end
if typeof(Enum.Material.Plastic) ~= "EnumItem" then b() end
if tostring(Enum.Material.Plastic) ~= "Enum.Material.Plastic" then b() end
if tostring(Enum.Material) ~= "Material" then b() end
print("ud")
