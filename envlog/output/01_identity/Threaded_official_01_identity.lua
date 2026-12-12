-- This file was generated with UnveilR V3.2 at discord.gg/threaded using the testing version.

local v13, v5, v9;
game:GetService("HttpService");
local v3 = game:GetService("Players").LocalPlayer;
local v5 = v3 and v3.UserId;
local v9 = v3 and v3.Name;
local syn = syn;
local v13 = syn and syn.request or (http and getfenv().http.request) or request;

pcall(function(a_2, b_2, c_2)
    if (type(v5) ~= "number") or (v5 <= 50000) then -- didnt run, if id: 1 (1:1)
    end;

    local _ = tostring(v5) or "";
end);
pcall(function(a_4, b_4, c_4)
    if (type(v9) ~= "string") or (#v9 <= 6) then -- didnt run, if id: 2 (1:1)
    end;

    local _ = v9 or "";
end);
pcall(function(a_7, b_7, c_7)
    if (type(v5) ~= "number") or (v5 <= 0) then -- didnt run, if id: 3 (1:1)
    end;

    if not v13 then -- didnt run, if id: 4 (1:1)
    end;

    local success_2, v35 = pcall(function(a_6, b_6, c_6)
        return v13{
            ["Url"] = "https://users.roblox.com/v1/users/" .. v5,
            ["Method"] = "GET",
            ["Headers"] = {
                ["Content-Type"] = "application/json"
            }
        };
    end);
end);

print(({
    ["v36"] = "[FAIL] UserAPI: request failed"
}).v36);

return "DTC";