local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local a = game:GetService("Players")
local c = game:GetService("Players")
if a ~= c then b() end
local d = game:GetService("Lighting")
local e2 = game:GetService("Lighting")
if d ~= e2 then b() end
if a == d then b() end
local okp, rp = pcall(function() return game:GetService("Part") end)
if not okp then b() end
if rp ~= nil then b() end
if typeof(game:GetService("RunService")) ~= "Instance" then b() end
print("ud")
