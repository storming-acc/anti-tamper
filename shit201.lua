local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return game:GetService("NopeService") end)
if ok then b() end
if tostring(e):find("is not a valid Service name", 1, true) == nil then b() end
if game:FindService("Part") ~= nil then b() end
if game:FindService("Players") == nil then b() end
print("ud")
