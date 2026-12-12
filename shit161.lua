local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(Enum.Material.GetEnumItems) ~= "function" then b() end
if type(Enum.GetEnums) ~= "function" then b() end
local items = Enum.Material:GetEnumItems()
local n = 0
local has = false
for _, it in items do
	n = n + 1
	if it == Enum.Material.Plastic then has = true end
end
if n < 40 then b() end
if not has then b() end
local ge = Enum:GetEnums()
local gn = 0
for _ in ge do gn = gn + 1 end
if gn < 50 then b() end
print("ud")
