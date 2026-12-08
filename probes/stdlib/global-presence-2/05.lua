local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(Color3.fromRGB(255, 128, 0)) ~= "1, 0.501961, 0" then b() end
if tostring(Color3.new(0.5, 0.25, 1)) ~= "0.5, 0.25, 1" then b() end
print("ud")
