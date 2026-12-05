-- Clone identity and hierarchy
local success, valid = pcall(function()
    local root = Instance.new("Model")
    local part = Instance.new("Part")
    part.Name = "Probe"
    part.Parent = root
    local copy = root:Clone()
    local child = copy and copy:FindFirstChild("Probe")
    local result = copy ~= nil and copy ~= root and copy.Parent == nil
        and child ~= nil and child ~= part and child.Parent == copy
    root:Destroy()
    if copy then copy:Destroy() end
    return result
end)
print(success and valid and "ud" or "dtc")
