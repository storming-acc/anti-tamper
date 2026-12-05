local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if tostring(UDim.new(1, 2)) ~= "1, 2" then b() end
if tostring(UDim2.new(1, 2, 3, 4)) ~= "{1, 2}, {3, 4}" then b() end
if tostring(UDim2.fromScale(0.5, 0.5)) ~= "{0.5, 0}, {0.5, 0}" then b() end
if tostring(UDim2.fromOffset(10, 20)) ~= "{0, 10}, {0, 20}" then b() end
if typeof(UDim2.new()) ~= "UDim2" then b() end
print("ud")
