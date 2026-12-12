local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if (Enum.Material.Plastic == Enum.Material.Plastic) ~= true then b() end
if (Enum.Material.Plastic == Enum.Material.Wood) ~= false then b() end
local p = Instance.new("Part")
p.Material = Enum.Material.Wood
if p.Material ~= Enum.Material.Wood then b() end
if tostring(p.Material) ~= "Enum.Material.Wood" then b() end
local ok3, e3 = pcall(function() return Enum.Material.Plastic < Enum.Material.Wood end)
if ok3 then b() end
if tostring(e3):find("EnumItem", 1, true) == nil then b() end
print("ud")
