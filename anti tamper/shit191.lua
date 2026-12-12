local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(Vector2.new()) ~= "Vector2" then b() end
if Vector2.new(3, 4).Magnitude ~= 5 then b() end
local ok, e = pcall(function() return Vector2.new(1, 2) * "x" end)
if ok then b() end
if tostring(e):find("attempt to multiply a Vector2 with an incompatible value", 1, true) == nil then b() end
print("ud")
