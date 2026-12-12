local s = Instance.new("Sound")
local a, b = pcall(function() return type(s:GetPlaybackState()) end)
s:Destroy()
if not a or b ~= "string" then error("dtc") end
print("ud")
