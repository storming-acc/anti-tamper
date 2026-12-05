local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local root = char:WaitForChild("HumanoidRootPart")
local hum = char:WaitForChild("Humanoid")
local rs = game:GetService("RunService")

local lastPos = root.Position
local elapsed = 0
local mismatch = 0

repeat
    rs.Heartbeat:Wait()
    local currentPos = root.Position
    local delta = currentPos - lastPos
    local moveDir = hum.MoveDirection

    if moveDir.Magnitude > 0.1 and delta.Magnitude > 0.01 then
        local moveDirFlat = Vector3.new(moveDir.X, 0, moveDir.Z).Unit
        local deltaFlat = Vector3.new(delta.X, 0, delta.Z).Unit
        local dot = moveDirFlat:Dot(deltaFlat)
        if dot < 0.5 then
            mismatch += 1
        end
    end

    lastPos = currentPos
    elapsed += 1
until elapsed > 300

if mismatch > 10 then error("dtc") end
print("ud")
