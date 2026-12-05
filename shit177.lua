local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local t = TweenInfo.new()
if tostring(t.EasingStyle) ~= "Enum.EasingStyle.Quad" then b() end
if tostring(t.EasingDirection) ~= "Enum.EasingDirection.Out" then b() end
if t.Time ~= 1 or t.RepeatCount ~= 0 or t.Reverses ~= false or t.DelayTime ~= 0 then b() end
local p = PhysicalProperties.new(7.7, 3.5, 2)
if p.Friction ~= 2 or p.Elasticity ~= 1 then b() end
if p.Density < 7.6 or p.Density > 7.75 then b() end
print("ud")
