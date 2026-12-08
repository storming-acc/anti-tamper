local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local c = table.pack(CFrame.new(2, 3, 4):GetComponents())
if c.n ~= 12 then b() end
if tostring(CFrame.new(1, 2, 3):PointToObjectSpace(Vector3.new(1, 2, 3))) ~= "0, 0, 0" then b() end
local a = CFrame.new():ToOrientation()
if typeof(a) ~= "number" then b() end
local rp = tostring(CFrame.Angles(0, math.pi, 0):PointToObjectSpace(Vector3.new(1, 0, 0)))
if rp:find("-8.742277657347586e-08", 1, true) == nil then b() end
print("ud")
