--[[
    File is create by AZT Service : https://discord.gg/BPwXUwAMbF
--]]

--[[
    AZT Env Logger v2 (.l2)
    Mode              : Clean Telemetry (Anti-Tamper & Noise Filtered)
    Execution Time    : 585ms
    Statements Logged : 22
--]]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
function record(args) ... end
function run(args) ... end
function httpGetJSON(args) ... end
run("UniverseId", function() end)
record("UniverseId", "PASS", "1464345576")
run("UserAPI", function() end)
httpGetJSON("https://users.roblox.com/v1/users/11923392983")
local a = request({ Url = "https://users.roblox.com/v1/users/11923392983", Method = "GET", Headers = {["Content-Type"] = "application/json", ["Accept-Encoding"] = "gzip, deflate", ["Roblox-Place-Id"] = "123974602339071", ["Roblox-Id"] = "123974602339071", Host = "users.roblox.com", ["Cache-Control"] = "no-cache", ["User-Agent"] = "Roblox/WinInet", ["Roblox-Game-Id"] = "8737602449-a1b2-4c3d-9e8f-7a6b5c4d3e2f", ["Roblox-Session-Id"] = '{"GameId":"8737602449-a1b2-4c3d-9e8f-7a6b5c4d3e2f","PlaceId":123974602339071}', Accept = "*/*"} })
local jSONDecode = HttpService:JSONDecode(a.Body)
record("UserAPI", "PASS", "name matches: zrar_513")
run("GameAPI", function() end)
httpGetJSON("https://games.roblox.com/v1/games?universeIds=1464345576")
local b = request({ Url = "https://games.roblox.com/v1/games?universeIds=1464345576", Method = "GET", Headers = {["Content-Type"] = "application/json", ["Accept-Encoding"] = "gzip, deflate", ["Roblox-Place-Id"] = "123974602339071", ["Roblox-Id"] = "123974602339071", Host = "games.roblox.com", ["Cache-Control"] = "no-cache", ["User-Agent"] = "Roblox/WinInet", ["Roblox-Game-Id"] = "8737602449-a1b2-4c3d-9e8f-7a6b5c4d3e2f", ["Roblox-Session-Id"] = '{"GameId":"8737602449-a1b2-4c3d-9e8f-7a6b5c4d3e2f","PlaceId":123974602339071}', Accept = "*/*"} })
local c = HttpService:JSONDecode("")
record("GameAPI", "FAIL", "Roblox returned an empty or malformed universe response")
run("AuthSymmetry", function() end)
record("AuthSymmetry", "SKIP", "independent Roblox API availability cannot establish auth symmetry")
ipairs({"GameAPI: Roblox returned an empty or malformed universe response"})
print("[FAIL] GameAPI: Roblox returned an empty or malformed universe response")
return "DTC"