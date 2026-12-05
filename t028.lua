if type(getconstant) ~= "function" then error("dtc") end
local f = function() return "abc", 42 end
local a, b = pcall(getconstant, f, 1)
if not a or b ~= "abc" then error("dtc") end
print("ud")
