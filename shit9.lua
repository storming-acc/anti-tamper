local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local rs = game:GetService("RunService")

local bp = Instance.new("BodyPosition")
bp.Position = root.Position + Vector3.new(0, 50, 0)
bp.MaxForce = Vector3.new(0, math.huge, 0)
bp.P = 10000
bp.Parent = root

task.wait(2)

local currentY = root.Position.Y
local startY = root.Position.Y

bp:Destroy()
task.wait(0.1)

local flyDetected = currentY > startY + 20

if flyDetected then
    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(0, 0, 0)
    bg.Parent = root

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.new(0, 0, 0)
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.Parent = root

    task.wait(0.1)

    bg:Destroy()
    bv:Destroy()

    hum:ChangeState(Enum.HumanoidStateType.Freefall)
    task.wait(0.5)

    local afterY = root.Position.Y
    if afterY > currentY - 5 then
        error("dtc")
    end
end

print("ud")
