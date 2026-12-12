local a = Instance.new("Animator")
local b = Instance.new("Animation")
b.AnimationId = "rbxassetid://1"
local c = a:LoadAnimation(b)
local s = pcall(function() c.TimePosition = 5 end)
local p = pcall(function() c:Play() end)
local q, v = pcall(function() return c.TimePosition end)
a:Destroy()
if not s or not p or not q or v ~= 0 then error("dtc") end
print("ud")
