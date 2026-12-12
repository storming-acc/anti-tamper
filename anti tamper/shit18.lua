local ts = game:GetService("TweenService")

local obj = Instance.new("NumberValue")
obj.Value = 0
obj.Parent = workspace

local goal = {Value = 1}
local info = TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
local tween = ts:Create(obj, info, goal)

tween:Play()
task.wait(0.5)

local mid = obj.Value
if mid <= 0 then error("dtc") end
if mid >= 1 then error("dtc") end
if mid < 0.3 then error("dtc") end
if mid > 0.7 then error("dtc") end

tween.Completed:Wait()
if obj.Value ~= 1 then error("dtc") end

obj:Destroy()
print("ud")
