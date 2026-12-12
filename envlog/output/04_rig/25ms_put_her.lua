-- dump by LeakD

local fenv = getfenv()
local _call5 = game:GetService("HttpService")
local _LocalPlayer6 = game:GetService("Players").LocalPlayer
local _UserId7 = _LocalPlayer6.UserId
local _gameGameId8 = game.GameId
local _gameJobId9 = game.JobId
local _Name10 = _LocalPlayer6.Name
local _syn11 = fenv.syn
local _httprequest12 = http.request
local _Character13 = _LocalPlayer6.Character
local _RigType16 = _Character13:FindFirstChildOfClass("Humanoid").RigType
local _ = type(_RigType16)
local _tostring17 = tostring(_RigType16)
local _call21 = _Character13:FindFirstChild("Head")
local _call23 = _Character13:FindFirstChild("UpperTorso")
local _call25 = _Character13:FindFirstChild("LowerTorso")
local _call27 = _Character13:FindFirstChild("LeftUpperArm")
local _call29 = _Character13:FindFirstChild("LeftLowerArm")
local _call31 = _Character13:FindFirstChild("LeftHand")
local _call33 = _Character13:FindFirstChild("RightUpperArm")
local _call35 = _Character13:FindFirstChild("RightLowerArm")
local _call37 = _Character13:FindFirstChild("RightHand")
local _call39 = _Character13:FindFirstChild("LeftUpperLeg")
local _call41 = _Character13:FindFirstChild("LeftLowerLeg")
local _call43 = _Character13:FindFirstChild("LeftFoot")
local _call45 = _Character13:FindFirstChild("RightUpperLeg")
local _call47 = _Character13:FindFirstChild("RightLowerLeg")
local _call49 = _Character13:FindFirstChild("RightFoot")
local _call51 = _Character13:FindFirstChild("HumanoidRootPart")
local _callprint57 = print("[FAIL] " .. "Rig" .. ": " .. "unknown RigType: " .. tostring(_tostring17:gsub("^Enum%.HumanoidRigType%.", "")))
return "DTC"
