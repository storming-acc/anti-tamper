local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local ok, e = pcall(function() p.Size = 5 end)
if ok then b() end
if tostring(e):find("Unable to assign property Size", 1, true) == nil then b() end
print("ud")
