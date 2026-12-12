local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(Instance.new("Part").Changed.Once) ~= "function" then b() end
if type(Instance.new("Part").Changed.Once) ~= "function" then b() end
local p1 = Instance.new("Part")
local p2 = Instance.new("Part")
if p1.Changed == p2.Changed then b() end
print("ud")
