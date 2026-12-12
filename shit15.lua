local p1 = Instance.new("Part")
p1.Anchored = false
p1.Size = Vector3.new(2, 2, 2)
p1.CFrame = CFrame.new(0, 50, 0)
p1.CanCollide = true
p1.Parent = workspace

local startY = p1.Position.Y

local elapsed = 0
repeat
    game:GetService("RunService").Heartbeat:Wait()
    elapsed += 1
until p1.Position.Y < startY - 5 or elapsed > 600

if p1.Position.Y >= startY - 5 then error("dtc") end

local fallY = p1.Position.Y
task.wait(0.5)
if p1.Position.Y >= fallY then error("dtc") end

p1:Destroy()
print("ud")
