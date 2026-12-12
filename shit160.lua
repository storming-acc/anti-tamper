local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local m = Enum.Material.Plastic
if m.Value ~= 256 then b() end
if m.Name ~= "Plastic" then b() end
if m.EnumType ~= Enum.Material then b() end
local w = Enum.Material.Wood
if w.Value ~= 512 or w.Name ~= "Wood" then b() end
if type(Enum.Material.GetEnumItems) ~= "function" then b() end
local it = Enum.Material:GetEnumItems()[1]
if tostring(it) ~= "Enum.Material.Plastic" then b() end
print("ud")
