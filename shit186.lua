local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return Color3.fromRGB(1, 2, 3) * 2 end)
if ok then b() end
if tostring(e):find("attempt to perform arithmetic", 1, true) == nil then b() end
if tostring(e):find("Color3", 1, true) == nil then b() end
if tostring(Color3.new(2, 0, 0)) ~= "2, 0, 0" then b() end
print("ud")
