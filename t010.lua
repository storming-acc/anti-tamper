local a = Instance.new("Folder")
local f = Instance.new("Folder")
a:Destroy()
local b, c = pcall(function() a.Parent = f end)
f:Destroy()
a:Destroy()
if b or string.find(tostring(c), "destroyed", 1, true) then error("dtc") end
print("ud")
