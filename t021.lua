local h = Instance.new("Humanoid")
local a = Instance.new("Animation")
a.AnimationId = "rbxassetid://1"
local ok, t = pcall(function() return h:LoadAnimation(a) end)
local s = ok and tostring(h:FindFirstChildOfClass("Animator")) or nil
if ok and t then t:Destroy() end
h:Destroy()
a:Destroy()
if not ok or s ~= "Animator" then error("dtc") end
print("ud")
