local a = Instance.new("Camera")
local b = pcall(function() a.FieldOfView = true end)
local v = a.FieldOfView
a:Destroy()
if not b or v ~= 1 then error("dtc") end
print("ud")
