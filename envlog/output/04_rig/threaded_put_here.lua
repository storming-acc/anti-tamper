-- dump by LeakD

local RigType, Tostring_Result, Array;
local fenv = getfenv();
game:GetService("HttpService");
local LocalPlayer = game:GetService("Players").LocalPlayer;
local _ = fenv.syn.request;
local Character = LocalPlayer.Character;
pcall(function(a, b, c)
    RigType = Character:FindFirstChildOfClass("Humanoid").RigType;
    typeof(RigType);
    Character:FindFirstChild("Head");
    Character:FindFirstChild("UpperTorso");
    Character:FindFirstChild("LowerTorso");
    Character:FindFirstChild("LeftUpperArm");
    Character:FindFirstChild("LeftLowerArm");
    Character:FindFirstChild("LeftHand");
    Character:FindFirstChild("RightUpperArm");
    Character:FindFirstChild("RightLowerArm");
    Character:FindFirstChild("RightHand");
    Character:FindFirstChild("LeftUpperLeg");
    Character:FindFirstChild("LeftLowerLeg");
    Character:FindFirstChild("LeftFoot");
    Character:FindFirstChild("RightUpperLeg");
    Character:FindFirstChild("RightLowerLeg");
    Character:FindFirstChild("RightFoot");
    Character:FindFirstChild("HumanoidRootPart");
    Array = {};
    table.insert(
        Array,
        "Rig" .. (
            ": " .. (
                "unknown RigType: " .. tostring(
                    tostring(RigType):gsub("^Enum%.HumanoidRigType%.", "")
                )
            )
        )
    );
end);
for for_key_0, for_val_0 in ipairs(Array) do
    print(
        "[FAIL] " .. for_val_0
    );
end;
return "DTC";