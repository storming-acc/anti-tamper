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
task.wait(0.06)
if got ~= "Name" then b() end
if got == "QQ" then b() end
local nv = Instance.new("NumberValue")
local got2 = "?"
nv.Changed:Connect(function(v) got2 = tostring(typeof(v)) .. ":" .. tostring(v) end)
nv.Value = 5
task.wait(0.06)
if got2 ~= "number:5" then b() end
print("ud")
