local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local hit = 0
p:GetPropertyChangedSignal("Position"):Connect(function() hit = hit + 1 end)
p.CFrame = CFrame.new(5, 5, 5)
if hit ~= 0 then b() end
task.wait(0.06)
if hit ~= 1 then b() end
print("ud")
