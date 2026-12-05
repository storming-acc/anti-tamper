local findings = {}
local function caught(msg) table.insert(findings, msg) end

local f1 = Instance.new("Folder")
f1.Name = "test"
if not f1:IsPropertyModified("Name") then caught("[1a]") end
f1:ResetPropertyToDefault("Name")
if f1:IsPropertyModified("Name") then caught("[1b]") end
if f1.Name ~= "Folder" then caught("[1c]") end
f1:Destroy()

local be = Instance.new("BindableEvent")
local fired = false
local firedVal = nil
be.Event:Connect(function(v) fired = true firedVal = v end)
be:Fire("__sentinel_777")
task.defer(function()
    if not fired then caught("[2a]") end
    if firedVal ~= "__sentinel_777" then caught("[2b]") end
    be:Destroy()
end)

local id1 = Instance.new("Folder"):GetDebugId(10)
local id2 = Instance.new("Folder"):GetDebugId(10)
local id3 = Instance.new("Folder"):GetDebugId(10)
if id1 == id2 or id2 == id3 or id1 == id3 then caught("[3]") end

local ik = Instance.new("IKControl")
local p0 = Instance.new("Part")
local p1 = Instance.new("Part")
ik.ChainRoot = p0
ik.EndEffector = p1
ik.SmoothTime = 3.33
ik.Weight = 0.77
local ikc = ik:Clone()
if ikc.ChainRoot ~= p0 then caught("[4a]") end
if ikc.EndEffector ~= p1 then caught("[4b]") end
ik.ChainRoot = p1
if ikc.ChainRoot == ik.ChainRoot then caught("[4c]") end
if math.abs(ikc.SmoothTime - 3.33) > 0.0001 then caught("[4d]") end
ik:Destroy() ikc:Destroy() p0:Destroy() p1:Destroy()

local pose = Instance.new("Pose")
pose.CFrame = CFrame.new(1.11, 2.22, 3.33)
local sub1 = Instance.new("Pose") sub1.CFrame = CFrame.new(4, 5, 6)
local sub2 = Instance.new("Pose") sub2.CFrame = CFrame.new(7, 8, 9)
if pose.AddSubPose then
    pose:AddSubPose(sub1)
    pose:AddSubPose(sub2)
    local subs = pose:GetSubPoses()
    if #subs ~= 2 then caught("[5a]") end
    local posec = pose:Clone()
    local subsc = posec:GetSubPoses()
    if #subsc ~= 2 then caught("[5b]") end
    posec.CFrame = CFrame.new(0,0,0)
    if posec.CFrame == pose.CFrame then caught("[5c]") end
    posec:Destroy()
else
    caught("[5] Pose:AddSubPose does not exist")
end
pose:Destroy() sub1:Destroy() sub2:Destroy()

local f6 = Instance.new("Folder")
f6:SetAttribute("__a", 11)
f6:SetAttribute("__b", 22)
f6:SetAttribute("__c", 33)
local attrs = f6:GetAttributes()
if attrs["__a"] ~= 11 then caught("[6a]") end
if attrs["__b"] ~= 22 then caught("[6b]") end
if attrs["__c"] ~= 33 then caught("[6c]") end
local count = 0
for _ in pairs(attrs) do count += 1 end
if count ~= 3 then caught("[6d]") end
f6:Destroy()

local plink = Instance.new("PathfindingLink")
local pa = Instance.new("Attachment")
local pb = Instance.new("Attachment")
plink.Attachment0 = pa
plink.Attachment1 = pb
plink.Label = "__pf_canary"
plink.IsBidirectional = true
local plinkc = plink:Clone()
if plinkc.Label ~= "__pf_canary" then caught("[7a]") end
if plinkc.IsBidirectional ~= true then caught("[7b]") end
plink.Label = ""
if plinkc.Label == plink.Label then caught("[7c]") end
if plinkc.Attachment0 ~= pa then caught("[7d]") end
plink:Destroy() plinkc:Destroy() pa:Destroy() pb:Destroy()

local bf = Instance.new("BindableFunction")
bf.OnInvoke = function(v) return v * 2 end
local result = bf:Invoke(21)
if result ~= 42 then caught("[8a]") end
bf.OnInvoke = function(v) return v + 1 end
local result2 = bf:Invoke(21)
if result2 ~= 22 then caught("[8b]") end
if result == result2 then caught("[8c]") end
bf:Destroy()

local pfm = Instance.new("PathfindingModifier")
pfm.Label = "__pfm_canary"
pfm.PassThrough = true
local pfmc = pfm:Clone()
pfm.Label = "changed"
pfm.PassThrough = false
if pfmc.Label == pfm.Label then caught("[9a]") end
if pfmc.PassThrough == pfm.PassThrough then caught("[9b]") end
if pfmc.Label ~= "__pfm_canary" then caught("[9c]") end
pfm:Destroy() pfmc:Destroy()

local destroying = false
local f10 = Instance.new("Folder")
f10.Destroying:Connect(function() destroying = true end)
local f10c = f10:Clone()
local destroyingClone = false
f10c.Destroying:Connect(function() destroyingClone = true end)
f10:Destroy()
task.defer(function()
    if not destroying then caught("[10a]") end
    if destroyingClone then caught("[10b]") end
    f10c:Destroy()
    task.defer(function()
        if not destroyingClone then caught("[10c]") end
        if #findings == 0 then
            print("pass")
        else
            for _, msg in ipairs(findings) do warn(msg) end
            error("env logger detected", 0)
        end
    end)
end)