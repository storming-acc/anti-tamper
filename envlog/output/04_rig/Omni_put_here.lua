-- dump by LeakD

_GAnil = wrapped
_GAnilT = wrapped
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local _ = Players.LocalPlayer
local player = game:GetService("Players").LocalPlayer
local _ = player.UserId
userId = 1414141414
local _ = game.GameId
universeId = 1919191919
local _ = game.JobId
jobId = "c10de8fb-05ed-8615-4e59-98b3e9d381c8"
local _ = player.Name
username = "TEa49T"
requestFunc = wrapped
local _ = player.Character
local character = game:GetService("Players").LocalPlayer.Character
if not character and player then --didnt ran
end
R6_LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }
R15_LIMBS = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot", "HumanoidRootPart" }
if not character then --didnt ran
end
character:FindFirstChildOfClass("Humanoid")
local humanoid = game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if not humanoid then --didnt ran
end
local _ = humanoid.RigType
rig = "R6"
if typeof(v) == "EnumItem" then --didnt ran
end
s = "R6"
rigName = "R6"
character:FindFirstChild("Head")
if not __FUHD_SAFE__(model):FindFirstChild(n) then --didnt ran
end
character:FindFirstChild("UpperTorso")
if not __FUHD_SAFE__(model):FindFirstChild(n) then --did ran
  if hasAllLimbs(model, R15_LIMBS) then --didnt ran
  end
  if not __FUHD_SAFE__(model):FindFirstChild(n) then --didnt ran
  end
  character:FindFirstChild("Torso")
  if not __FUHD_SAFE__(model):FindFirstChild(n) then --didnt ran
  end
  character:FindFirstChild("Left Arm")
  if not __FUHD_SAFE__(model):FindFirstChild(n) then --did ran
    if hasAllLimbs(model, R6_LIMBS) then --didnt ran
    end
    character:FindFirstChild("LowerTorso")
    if __FUHD_SAFE__(model):FindFirstChild("UpperTorso") or __FUHD_SAFE__(model):FindFirstChild("LowerTorso") then --didnt ran
    end
    if __FUHD_SAFE__(model):FindFirstChild("Torso") then --did ran
      limbRig = "R6-partial"
      if rigName == "R15" then --didnt ran
      elseif rigName == "R6" then --did ran
        if limbRig == "R6" then --didnt ran
        elseif limbRig == "R6-partial" then --did ran
          if status == "FAIL" then --did ran
          end
        end
      end
      if not ok then --didnt ran
      end
      print("[FAIL] Rig: R6 RigType but partial limbs")
      if #(errors or _GAnilT()) > 0 then --did ran

if not __FUHD_SAFE__(model):FindFirstChild(n) then
  if not __FUHD_SAFE__(model):FindFirstChild(n) then
    limbRig = "none"
    if rigName == "R15" then
    elseif rigName == "R6" then
      if limbRig == "R6" then
      elseif limbRig == "R6-partial" then
      else
      end
    end
    print("[FAIL] Rig: R6 RigType but limbs=none")
    if #(errors or _GAnilT()) > 0 then

if not __FUHD_SAFE__(model):FindFirstChild(n) then
  if not __FUHD_SAFE__(model):FindFirstChild(n) then
    if __FUHD_SAFE__(model):FindFirstChild("Torso") then
      if rigName == "R15" then
        if limbRig == "R15" then
        elseif limbRig == "R15-partial" then
        else
        end
      end
      print("[FAIL] Rig: R15 RigType but limbs=R6-partial")
      if #(errors or _GAnilT()) > 0 then