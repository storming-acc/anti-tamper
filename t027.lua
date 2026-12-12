if type(getproto) ~= "function" then error("dtc") end
local f = function(a) local function g() return a end return g end
local a, b = pcall(getproto, f, 1, true)
if not a or type(b) ~= "table" then error("dtc") end
local c, d = pcall(getproto, f, 1, false)
if not c or type(d) ~= "userdata" then error("dtc") end
print("ud")
