local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local t = setmetatable({}, {__tostring = function() return "MT" end})
if tostring(t) ~= "MT" then b() end
print("ud")
