-- Internal reference remapping
local success, valid = pcall(function()
    local root = Instance.new("Model")
    local part = Instance.new("Part")
    part.Name = "Carrier"
    part.Parent = root
    local attachment = Instance.new("Attachment")
    attachment.Name = "Target"
    attachment.Parent = part
    local link = Instance.new("ObjectValue")
    link.Name = "Link"
    link.Value = attachment
    link.Parent = root
    local copy = root:Clone()
    local targetCopy = copy:FindFirstChild("Target", true)
    local linkCopy = copy:FindFirstChild("Link")
    local result = targetCopy ~= nil and linkCopy ~= nil
        and linkCopy.Value == targetCopy and targetCopy ~= attachment
    root:Destroy()
    copy:Destroy()
    return result
end)
print(success and valid and "ud" or "dtc")
