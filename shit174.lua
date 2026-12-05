local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(CFrame.new(1, 2, 3)) ~= "1, 2, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1" then b() end
if tostring(CFrame.identity) ~= "0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1" then b() end
if typeof(CFrame.new()) ~= "CFrame" then b() end
print("ud")
