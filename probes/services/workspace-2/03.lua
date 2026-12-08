local p = Instance.new("Part")
p.Parent = workspace
local _, e = pcall(function() return p:GetNetworkOwner() end)
p:Destroy()
if type(e) ~= "string" or e ~= "Network Ownership API can only be called from the Server." then error("dtc") end
print("ud")
