if type(getfpscap) ~= "function" or type(setfpscap) ~= "function" then error("dtc") end
local o = getfpscap()
local b, c = pcall(function() setfpscap(0); local a = getfpscap(); setfpscap(o); return a end)
setfpscap(o)
if not b or c ~= 10000 then error("dtc") end
print("ud")
