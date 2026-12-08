local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local s = tostring(CFrame.Angles(math.pi, 0, 0).LookVector)
if s:find("-8.742277657347586e-08", 1, true) == nil then b() end
if s:find("1.2246", 1, true) ~= nil then b() end
print("ud")
