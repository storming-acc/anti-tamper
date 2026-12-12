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
jobId = "6e2d0839-019f-8e04-4589-339bd612e43e"
local _ = player.Name
username = "TEa49T"
requestFunc = wrapped
if type(userId) ~= "number" or userId <= 50000 then --didnt ran
else --did ran
  if status == "FAIL" then --didnt ran
  end
end
if not ok then --didnt ran
end
if type(username) ~= "string" or #(username or _GAnilT()) <= 6 then --did ran
  if status == "FAIL" then --did ran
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
  print("[FAIL] Username: too short/invalid: TEa49T")
  print("[FAIL] UserAPI: response has no 'name' field")
  if #(errors or _GAnilT()) > 0 then --did ran

if type(data) ~= "table" or data.name == nil then
  print("[FAIL] UserId: too small/invalid: 1414141414")
  if #(errors or _GAnilT()) > 0 then

if type(userId) ~= "number" or userId <= 50000 then
else
end
if not ok2 then
  if not data then
    if status == 429 then
    elseif status == 401 then
    else
    end
    print("[FAIL] UserAPI: JSON decode failed")
    if #(errors or _GAnilT()) > 0 then

if type(userId) ~= "number" or userId <= 50000 then
else
end
if resp.StatusCode ~= 200 then
  if not data then
    if status == 429 then
    elseif status == 401 then
    else
    end
    print("[FAIL] UserAPI: HTTP 200")
    if #(errors or _GAnilT()) > 0 then