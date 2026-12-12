if type(getinfo) ~= "function" then error("dtc") end
local f = function(a, b) return a + b end
local a, b = pcall(getinfo, f)
if not a or type(b.func) ~= "function" then error("dtc") end
print("ud")
