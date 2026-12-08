local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(Instance.new("Part").Shape) ~= "Enum.PartType.Block" then b() end
local h = Instance.new("Humanoid")
if h.MaxHealth ~= 100 or h.Health ~= 100 then b() end
print("ud")
