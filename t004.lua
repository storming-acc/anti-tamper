local p = Instance.new("Part")
p.Parent = workspace
local a, b, c = pcall(function() return p:CanSetNetworkOwnership() end)
p:Destroy()
if not a or b ~= false or c ~= "Network Ownership API can only be called from the Server." then error("dtc") end
print("ud")
