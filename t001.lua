local a, b = pcall(function() return Ray.new(Vector3.new(0,0,0), Vector3.new(0.001,0,0)):Distance(Vector3.new(1,1,0)) end)
local c, d = pcall(function() return Ray.new(Vector3.new(0,0,0), Vector3.new(1,0,0)):Distance(Vector3.new(1,2,3)) end)
if not a or not c or b ~= 1.4142135623730951 or d ~= 3.605551275463989 then error("dtc") end
print("ud")
