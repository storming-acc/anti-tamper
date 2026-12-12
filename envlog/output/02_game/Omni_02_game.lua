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
jobId = "2d7e1e08-84d4-9574-4609-63bed4aca5e9"
local _ = player.Name
username = "TEa49T"
requestFunc = wrapped
if type(universeId) ~= "number" or universeId <= 0 then --didnt ran
else --did ran
  if status == "FAIL" then --didnt ran
  end
end
if not ok then --didnt ran
end
userApiOk = false
if type(userId) ~= "number" or userId <= 0 then --didnt ran
end
if not requestFunc then --didnt ran
end
game:HttpGet("https://users.roblox.com/v1/users/1414141414")
if not ok or not resp then --didnt ran
end
if resp.StatusCode ~= 200 then --didnt ran
end
local _ = HttpService.JSONDecode
game:GetService("HttpService"):JSONDecode("return (function() local p; local m = {__index = function(t,k) return function(...) return p end end}; p = setmetatable({},m); return p end)()")
if not ok2 then --didnt ran
end
if not data then --didnt ran
end
if type(data) ~= "table" or data.name == nil then --did ran
  if status == "FAIL" then --did ran
  end
  if not ok then --didnt ran
  end
  gameApiStatus = nil
  gameApiOk = false
  if type(universeId) ~= "number" or universeId <= 0 then --didnt ran
  end
  if not requestFunc then --didnt ran
  end
  game:HttpGet("https://games.roblox.com/v1/games?universeIds=1919191919")
  if not ok or not resp then --didnt ran
  end
  if resp.StatusCode ~= 200 then --didnt ran
  end
  if not ok2 then --didnt ran
  end
  if not data then --didnt ran
  end
  if type(data) ~= "table" or type(data.data) ~= "table" or type( __FUHD_SAFE_INDEX__(data.data, 1)) ~= "table" then --did ran
    if status == "FAIL" then --did ran
    end
    if not ok then --didnt ran
    end
    if userApiOk and gameApiOk then --didnt ran
    else --did ran
      if status == "FAIL" then --didnt ran
      end
    end
    if not ok then --didnt ran
    end
    print("[FAIL] UserAPI: response has no 'name' field")
    print("[FAIL] GameAPI: Roblox returned an empty or malformed universe response")
    if #(errors or _GAnilT()) > 0 then --did ran

if type(data) ~= "table" or data.name == nil then
  if type(data) ~= "table" or type(data.data) ~= "table" or type( __FUHD_SAFE_INDEX__(data.data, 1)) ~= "table" then
    if userApiOk and gameApiOk then
    else
    end
    print("[FAIL] UniverseId: invalid: 1919191919")
    if #(errors or _GAnilT()) > 0 then