local a = Instance.new("Animator")
local b = Instance.new("Animation")
b.AnimationId = "rbxassetid://1"
local ok, t = pcall(function() return a:LoadAnimation(b) end)
local nm = ok and t and t.Name or nil
if ok and t then t:Destroy() end
a:Destroy()
b:Destroy()
if not ok or nm ~= "Animation" then error("dtc") end
print("ud")
