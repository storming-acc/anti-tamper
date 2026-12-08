local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if (CFrame.new(1, 2, 3) == CFrame.new(1, 2, 3)) ~= true then b() end
if (CFrame.new(1, 2, 3) == CFrame.new(1, 2, 4)) ~= false then b() end
if tostring(CFrame.new().LookVector) ~= "-0, -0, -1" then b() end
if tostring(1 / CFrame.new().LookVector.X) ~= "-inf" then b() end
print("ud")
