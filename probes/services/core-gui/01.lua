
if not pcall(function()
    local inst = Instance.new("Folder")
    inst.Parent = game:GetService("CoreGui")
    local r = inst:IsDescendantOf(game) and typeof(inst:GetDebugId()) == "string"
    inst:Destroy()
    assert(r)
end) then
    print("dtc")
else
    print("pass") 
end