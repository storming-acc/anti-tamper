local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
if p:GetPropertyChangedSignal("Name") ~= p:GetPropertyChangedSignal("Name") then b() end
if p:GetPropertyChangedSignal("Name") == p:GetPropertyChangedSignal("Size") then b() end
print("ud")
