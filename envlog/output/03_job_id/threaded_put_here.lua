-- dump by LeakD

local Array;
local fenv = getfenv();
game:GetService("HttpService");
local LocalPlayer = game:GetService("Players").LocalPlayer;
local JobId = game.JobId;
local _ = fenv.syn.request;
pcall(function(a, b, c)
    type(JobId);
    Array = {};
    table.insert(
        Array,
        "JobId" .. (
            ": " .. (
                "missing/too short: " .. tostring(JobId)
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