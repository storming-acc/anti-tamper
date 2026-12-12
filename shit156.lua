local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local ok, e = pcall(function() return p.Zorp end)
if ok then b() end
if tostring(e):find("not a valid member of Part", 1, true) == nil then b() end
if tostring(e):find("Zorp", 1, true) == nil then b() end
print("ud")
