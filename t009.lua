local a = Instance.new("Folder")
local p = Instance.new("Part")
p.Name = "x\0y"
p.Parent = a
local s = p:GetFullName()
p:Destroy()
a:Destroy()
if s:find("\0", 1, true) then error("dtc") end
print("ud")
