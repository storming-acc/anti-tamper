local a = Instance.new("Animation")
a.AnimationId = "rbxassetid://1"
local b = Instance.new("Animator")
local ok, v = pcall(function()
  local c = b:LoadAnimation(a)
  c:AdjustSpeed(1/3)
  local d = c.Speed
  c:Destroy()
  return d
end)
b:Destroy()
a:Destroy()
if not ok or v ~= 0.3333333432674408 then error("dtc") end
print("ud")
