local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local hit = false
p:GetPropertyChangedSignal("Name"):Connect(function() hit = true end)
p.Name = "QQ"
if hit then b() end
task.wait(0.06)
if not hit then b() end
print("ud")
