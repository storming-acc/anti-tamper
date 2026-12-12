--[[
    File is create by AZT Service : https://discord.gg/BPwXUwAMbF
--]]

--[[
    AZT Env Logger v2 (.l2)
    Mode              : Clean Telemetry (Anti-Tamper & Noise Filtered)
    Execution Time    : 572ms
    Statements Logged : 16
--]]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
function record(args) ... end
function run(args) ... end
function httpGetJSON(args) ... end
run("UserId", function() end)
record("UserId", "PASS", "11923392983")
run("Username", function() end)
record("Username", "PASS", "zrar_513")
run("UserAPI", function() end)
httpGetJSON("https://users.roblox.com/v1/users/11923392983")
local a = request({ Url = "https://users.roblox.com/v1/users/11923392983", Method = "GET", Headers = {["Content-Type"] = "application/json", ["Accept-Encoding"] = "gzip, deflate", ["Roblox-Place-Id"] = "123974602339071", ["Roblox-Id"] = "123974602339071", Host = "users.roblox.com", ["Cache-Control"] = "no-cache", ["User-Agent"] = "Roblox/WinInet", ["Roblox-Game-Id"] = "8737602449-a1b2-4c3d-9e8f-7a6b5c4d3e2f", ["Roblox-Session-Id"] = '{"GameId":"8737602449-a1b2-4c3d-9e8f-7a6b5c4d3e2f","PlaceId":123974602339071}', Accept = "*/*"} })
local jSONDecode = HttpService:JSONDecode(a.Body)
record("UserAPI", "PASS", "name matches: zrar_513")
ipairs({})
return "UD"