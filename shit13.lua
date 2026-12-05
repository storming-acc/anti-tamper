local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local rs = game:GetService("RunService")

local tool = Instance.new("Tool")
tool.Name = "TestTool"
tool.RequiresHandle = false
tool.Parent = lp.Backpack

local equipped = false
local unequipped = false

tool.Equipped:Connect(function()
    equipped = true
end)

tool.Unequipped:Connect(function()
    unequipped = true
end)

local hum = char:WaitForChild("Humanoid")
hum:EquipTool(tool)

local elapsed = 0
repeat
    rs.Heartbeat:Wait()
    elapsed += 1
until equipped or elapsed > 120

if not equipped then error("dtc") end
if char:FindFirstChildOfClass("Tool") == nil then error("dtc") end
if char:FindFirstChild("TestTool") == nil then error("dtc") end

hum:UnequipTools()

local elapsed2 = 0
repeat
    rs.Heartbeat:Wait()
    elapsed2 += 1
until unequipped or elapsed2 > 120

if not unequipped then error("dtc") end
if char:FindFirstChildOfClass("Tool") ~= nil then error("dtc") end

tool:Destroy()
print("ud")
