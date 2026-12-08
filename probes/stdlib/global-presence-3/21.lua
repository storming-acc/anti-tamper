local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(Vector3.new()) ~= "Vector3" then b() end
if typeof(Vector2.new()) ~= "Vector2" then b() end
if typeof(Color3.new()) ~= "Color3" then b() end
if typeof(CFrame.new()) ~= "CFrame" then b() end
if typeof(UDim.new(1, 2)) ~= "UDim" then b() end
if typeof(UDim2.new()) ~= "UDim2" then b() end
if typeof(Rect.new(0, 0, 1, 1)) ~= "Rect" then b() end
if typeof(TweenInfo.new()) ~= "TweenInfo" then b() end
if typeof(NumberSequence.new(1)) ~= "NumberSequence" then b() end
if typeof(NumberRange.new(1)) ~= "NumberRange" then b() end
if typeof(PhysicalProperties.new(1, 2, 3)) ~= "PhysicalProperties" then b() end
print("ud")
