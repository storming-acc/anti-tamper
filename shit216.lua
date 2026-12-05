local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local hit = 0
p:GetPropertyChangedSignal("Name"):Connect(function() hit = hit + 1 end)
p.Transparency = 0.5
task.wait(0.06)
if hit ~= 0 then b() end
p.Name = "AB"
task.wait(0.06)
if hit ~= 1 then b() end
local hit2 = 0
local p2 = Instance.new("Part")
p2:GetPropertyChangedSignal("Name"):Connect(function() hit2 = hit2 + 1 end)
p2.Parent = workspace
task.wait(0.06)
if hit2 ~= 0 then b() end
print("ud")
