local s = Instance.new("Sound")
local a = pcall(function() s.TimePosition = 2.5 end)
local b = pcall(function() s.TimePosition = 0/0 end)
local c, v = pcall(function() return s.TimePosition end)
s:Destroy()
if not a or not b or not c or v ~= 2.5 then error("dtc") end
print("ud")
