local a = Instance.new("Animator")
local i = Instance.new("Animation")
i.AnimationId = "rbxassetid://1"
local t = a:LoadAnimation(i)
t:Play()
local b, c = pcall(function() return tostring(a:GetPlayingAnimationTracks()[1]) end)
t:Stop()
a:Destroy()
i:Destroy()
if not b or c ~= "Animation" then error("dtc") end
print("ud")
