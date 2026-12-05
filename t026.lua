if type(restorefunction) ~= "function" then error("dtc") end
local f = function() return 1 end
local h = function() return 2 end
hookfunction(f, h)
restorefunction(f)
local a, b = pcall(restorefunction, f)
if a or tostring(b) ~= "function is not hooked" then error("dtc") end
print("ud")
