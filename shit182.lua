local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(CFrame.new(1, 1, 1) * Vector3.new(1, 1, 1)) ~= "2, 2, 2" then b() end
if tostring(CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)).LookVector) ~= "0, 0, -1" then b() end
if tostring(CFrame.new(0, 0, 0):ToWorldSpace(CFrame.new(1, 2, 3)).Position) ~= "1, 2, 3" then b() end
print("ud")
