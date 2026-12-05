local findings = {}
local function caught(msg) table.insert(findings, msg) end

local f1 = Instance.new("Folder")
f1:SetAttribute("__x", 3.14159)
f1:SetAttribute("__s", "poison")
local f1c = f1:Clone()
f1:SetAttribute("__x", 999)
f1:SetAttribute("__s", "mutated")
if f1c:GetAttribute("__x") == f1:GetAttribute("__x") then caught("[1a]") end
if f1c:GetAttribute("__s") == f1:GetAttribute("__s") then caught("[1b]") end
if f1c:GetAttribute("__x") == nil then caught("[1c]") end
f1:Destroy() f1c:Destroy()

local f2 = Instance.new("Folder")
f2:AddTag("__canary_lv3")
f2:AddTag("__canary_lv3_b")
local f2c = f2:Clone()
if not f2c:HasTag("__canary_lv3") then caught("[2a]") end
if not f2c:HasTag("__canary_lv3_b") then caught("[2b]") end
local tags = f2c:GetTags()
local count = 0
for _, t in ipairs(tags) do
    if t == "__canary_lv3" or t == "__canary_lv3_b" then count += 1 end
end
if count ~= 2 then caught("[2c]") end
f2:Destroy() f2c:Destroy()

local root = Instance.new("Folder") root.Name = "Root"
local child = Instance.new("Folder") child.Name = "Child" child.Parent = root
local grandchild = Instance.new("Folder") grandchild.Name = "GC" grandchild.Parent = child
local fullBefore = grandchild:GetFullName()
child.Name = "MUTATED"
local fullAfter = grandchild:GetFullName()
if fullBefore == fullAfter then caught("[3a]") end
if not fullAfter:find("MUTATED") then caught("[3b]") end
root:Destroy()

local a = Instance.new("Folder")
local b = Instance.new("Folder") b.Parent = a
local c4 = Instance.new("Folder") c4.Parent = b
if not a:IsAncestorOf(c4) then caught("[4a]") end
if not c4:IsDescendantOf(a) then caught("[4b]") end
c4.Parent = nil
if a:IsAncestorOf(c4) then caught("[4c]") end
if c4:IsDescendantOf(a) then caught("[4d]") end
a:Destroy() c4:Destroy()

local f5 = Instance.new("Folder")
local p5 = Instance.new("Folder")
local fireCount = 0
f5.AncestryChanged:Connect(function() fireCount += 1 end)
f5.Parent = p5
task.defer(function()
    if fireCount ~= 1 then caught("[5]") end
    f5:Destroy() p5:Destroy()
end)

local f6 = Instance.new("Folder")
f6:SetAttribute("__secret", 42)
f6.Archivable = false
local f6c = f6:Clone()
if f6c ~= nil then caught("[6]") end
f6:Destroy()

local root7 = Instance.new("Folder")
for i = 1, 5 do
    local ch = Instance.new("Folder") ch.Parent = root7
    for j = 1, 3 do
        local gch = Instance.new("Folder") gch.Parent = ch
    end
end
local desc = root7:GetDescendants()
if #desc ~= 20 then caught("[7a]") end
local cloned7 = root7:Clone()
if #cloned7:GetDescendants() ~= #desc then caught("[7b]") end
root7:Destroy() cloned7:Destroy()

local f8 = Instance.new("Folder")
f8:SetAttribute("__watch", 0)
local attrFired = false
f8:GetAttributeChangedSignal("__watch"):Connect(function() attrFired = true end)
local f8c = f8:Clone()
task.defer(function()
    if attrFired then caught("[8a]") end
    f8:SetAttribute("__watch", 1)
    task.defer(function()
        if not attrFired then caught("[8b]") end
        f8:Destroy() f8c:Destroy()
    end)
end)

local f9 = Instance.new("Folder")
local added, removed = 0, 0
f9.ChildAdded:Connect(function() added += 1 end)
f9.ChildRemoved:Connect(function() removed += 1 end)
local kids = {}
for i = 1, 4 do
    local k = Instance.new("Folder") k.Parent = f9
    table.insert(kids, k)
end
for _, k in ipairs(kids) do k.Parent = nil end
task.defer(function()
    if added ~= 4 then caught("[9a]") end
    if removed ~= 4 then caught("[9b]") end
    f9:Destroy()
    for _, k in ipairs(kids) do k:Destroy() end
end)

local f10 = Instance.new("Folder")
f10.Name = "original"
local f10c = f10:Clone()
local cloneFired = false
f10c:GetPropertyChangedSignal("Name"):Connect(function() cloneFired = true end)
f10.Name = "mutated_original"
task.defer(function()
    if cloneFired then caught("[10a]") end
    if f10c.Name ~= "original" then caught("[10b]") end
    f10:Destroy() f10c:Destroy()
    task.defer(function()
        if #findings == 0 then
            print("pass")
        else
            for _, msg in ipairs(findings) do warn(msg) end
            error("env logger detected", 0)
        end
    end)
end)