-- dump by LeakD

_G._VMC = function(...)
end
local Players_1 = game:GetService("Players")
local HttpService_2 = game:GetService("HttpService")
local ok_5, err_6 = pcall(function()
local ok_1, err_2 = pcall(function()
request({
Url = "https://users.roblox.com/v1/users/1",
Method = "GET",
Headers = {
["Content-Type"] = "application/json"
}
})
end)
local ok_3, err_4 = pcall(function()
HttpService_2:JSONDecode("{}")
end)
end)
print("[FAIL] UserId: too small/invalid: 1")
print("[FAIL] UserAPI: response has no 'name' field")
_G._VMC = function(...)
end