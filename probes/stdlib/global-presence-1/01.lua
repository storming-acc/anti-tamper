local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local ok, e = pcall(function() p.ClassName = "X" end)
if ok then b() end
if tostring(e):find("read only", 1, true) == nil then b() end
if tostring(e):find("Unable to assign property ClassName", 1, true) == nil then b() end
local ok2, e2 = pcall(function() Enum.Material.Plastic.Name = "X" end)
if ok2 then b() end
if tostring(e2):find("is not a valid member of EnumItem", 1, true) == nil then b() end
print("ud")
