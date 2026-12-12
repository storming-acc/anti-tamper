local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(UserSettings) ~= "function" then b() end
local ok, ugs = pcall(function() return UserSettings():GetService("UserGameSettings") end)
if not ok or typeof(ugs) ~= "Instance" then b() end
local ok2, e2 = pcall(function() return UserSettings():GetService("Nope") end)
if ok2 then b() end
if tostring(e2):find("is not a valid Service name", 1, true) == nil then b() end
print("ud")
