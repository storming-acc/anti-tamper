local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if game:GetService("Players").Parent ~= game then b() end
if game:GetService("Lighting").Parent ~= game then b() end
if game:GetService("Workspace") == nil then b() end
local n = 0
for _ in game:GetChildren() do n = n + 1 end
if n < 20 then b() end
print("ud")
