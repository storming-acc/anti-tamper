local findings = {}
local function caught(msg) table.insert(findings, msg) end

local ac = Instance.new("AudioChorus")
ac.Depth = 0.66
ac.Mix = 0.44
ac.Rate = 3.33
local acc = ac:Clone()
if math.abs(acc.Depth - ac.Depth) > 0.0001 then caught("[1a]") end
ac.Depth = 0
if acc.Depth == ac.Depth then caught("[1b]") end
if math.abs(acc.Rate - 3.33) > 0.0001 then caught("[1c]") end
ac:Destroy() acc:Destroy()

local mc = Instance.new("MarkerCurve")
mc:InsertMarkerAtTime(0.5, "marker_a")
mc:InsertMarkerAtTime(1.5, "marker_b")
if mc.Length ~= 2 then caught("[2a]") end
local mcc = mc:Clone()
if mcc.Length ~= 2 then caught("[2b]") end
local markers = mcc:GetMarkers()
if #markers ~= 2 then caught("[2c]") end
mc:RemoveMarkerAtIndex(1)
if mcc.Length == mc.Length then caught("[2d]") end
mc:Destroy() mcc:Destroy()

local kf = Instance.new("Keyframe")
kf.Time = 2.5
local km = Instance.new("KeyframeMarker")
km.Name = "__km_canary"
km.Value = "__marker_val"
kf:AddMarker(km)
local kfc = kf:Clone()
if math.abs(kfc.Time - 2.5) > 0.0001 then caught("[3a]") end
local kfmarkers = kfc:GetMarkers()
if #kfmarkers ~= 1 then caught("[3b]") end
if kfmarkers[1].Value ~= "__marker_val" then caught("[3c]") end
kf.Time = 99
if kfc.Time == kf.Time then caught("[3d]") end
kf:Destroy() kfc:Destroy()

local np = Instance.new("NumberPose")
np.Value = 7.77
np.Weight = 0.55
local npc = np:Clone()
if math.abs(npc.Value - 7.77) > 0.0001 then caught("[4a]") end
np.Value = 0
if npc.Value == np.Value then caught("[4b]") end
if math.abs(npc.Weight - 0.55) > 0.0001 then caught("[4c]") end
np:Destroy() npc:Destroy()

local ks = Instance.new("KeyframeSequence")
local kf1 = Instance.new("Keyframe") kf1.Time = 0
local kf2 = Instance.new("Keyframe") kf2.Time = 1
local kf3 = Instance.new("Keyframe") kf3.Time = 2
ks:AddKeyframe(kf1) ks:AddKeyframe(kf2) ks:AddKeyframe(kf3)
local kfs = ks:GetKeyframes()
if #kfs ~= 3 then caught("[5a]") end
local ksc = ks:Clone()
local kfsc = ksc:GetKeyframes()
if #kfsc ~= 3 then caught("[5b]") end
ks:RemoveKeyframe(kf1)
if #ks:GetKeyframes() == #ksc:GetKeyframes() then caught("[5c]") end
ks:Destroy() ksc:Destroy()

local rc = Instance.new("RotationCurve")
if rc.Length ~= 0 then caught("[6a]") end
local rcc = rc:Clone()
if rcc.Length ~= 0 then caught("[6b]") end
rc:Destroy() rcc:Destroy()

local f7a = Instance.new("Folder")
local f7b = Instance.new("Folder")
f7a:SetAttribute("__shared", 55)
f7b:SetAttribute("__shared", 55)
local a7 = f7a:GetAttributes()
local b7 = f7b:GetAttributes()
if a7["__shared"] ~= b7["__shared"] then caught("[7a]") end
f7a:SetAttribute("__shared", 99)
local a7new = f7a:GetAttributes()
if a7new["__shared"] == b7["__shared"] then caught("[7b]") end
f7a:Destroy() f7b:Destroy()

local be = Instance.new("BindableEvent")
local log = {}
be.Event:Connect(function(v) table.insert(log, v) end)
be:Fire("x") be:Fire("y") be:Fire("z")
task.defer(function()
    if #log ~= 3 then caught("[8a]") end
    if log[1] ~= "x" or log[2] ~= "y" or log[3] ~= "z" then caught("[8b]") end
    be:Destroy()
end)

local f9 = Instance.new("Folder")
f9.Name = "orig"
local id = f9:GetDebugId(4)
f9.Name = "changed"
local id2 = f9:GetDebugId(4)
if id ~= id2 then caught("[9a]") end
local f9b = Instance.new("Folder")
local idb = f9b:GetDebugId(4)
if id == idb then caught("[9b]") end
f9:Destroy() f9b:Destroy()

local f10 = Instance.new("Folder")
f10.Name = "sentinel"
f10:SetAttribute("__tag", 1337)
f10.Archivable = false
local f10c = f10:Clone()
if f10c ~= nil then caught("[10a]") end
f10.Archivable = true
local f10c2 = f10:Clone()
if f10c2 == nil then caught("[10b]") end
if f10c2:GetAttribute("__tag") ~= 1337 then caught("[10c]") end
if f10c2.Name ~= "sentinel" then caught("[10d]") end
f10:Destroy() f10c2:Destroy()

task.defer(function() task.defer(function()
    if #findings == 0 then
        print("pass")
    else
        for _, msg in ipairs(findings) do warn(msg) end
        error("env logger detected", 0)
    end
end) end)