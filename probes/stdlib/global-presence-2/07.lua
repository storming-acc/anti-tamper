local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(Color3.new(0, 0, 0):Lerp(Color3.new(1, 1, 1), 0.5)) ~= "0.5, 0.5, 0.5" then b() end
if tostring(Color3.fromRGB(0, 0, 0):Lerp(Color3.fromRGB(255, 255, 255), 0.25).R) ~= "0.25" then b() end
print("ud")
