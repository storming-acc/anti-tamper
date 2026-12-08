local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return Enum.Material.NOPE end)
if ok then b() end
local m = tostring(e)
if m:find("is not a valid member of", 1, true) == nil then b() end
if m:find("Enum.Material", 1, true) == nil then b() end
print("ud")
