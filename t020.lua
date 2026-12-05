local a = Instance.new("SoundGroup")
local b, c = pcall(function() a.Volume = 0.7; a.Volume = 0/0; return a.Volume end)
a:Destroy()
if not b or c ~= 0.69999998807907104 then error("dtc") end
print("ud")
