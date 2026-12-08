local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local got = "?"
p.Changed:Connect(function(a) got = tostring(a) end)
p.Name = "QQ"
if got ~= "?" then b() end
task.wait(0.06)
if got ~= "Name" then b() end
print("ud")
