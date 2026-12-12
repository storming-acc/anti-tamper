-- dump by LeakD

local Array;
local fenv = getfenv();
game:GetService("HttpService");
local LocalPlayer = game:GetService("Players").LocalPlayer;
local GameId = game.GameId;
local _ = fenv.syn.request;
pcall(function(a, b, c)
    type(GameId);
    Array = {};
    table.insert(
        Array,
        "UniverseId" .. (
            ": " .. (
                "invalid: " .. tostring(GameId)
            )
        )
    );
end);
pcall(function(a_2, b_2, c_2)
    type(LocalPlayer.UserId);
end);
pcall(function(a_3, b_3, c_3)
    type(GameId);
    table.insert(
        Array,
        "GameAPI" .. (
            ": " .. (
                "invalid UniverseId: " .. tostring(GameId)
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