local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local g = workspace.Gravity
if typeof(g) ~= "number" then b() end
if tostring(g) ~= "196.1999969482422" then b() end
workspace.Gravity = 32.5
local g2 = workspace.Gravity
workspace.Gravity = g
if g2 < 32 or g2 > 33 then b() end
print("ud")
