local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local rs = game:GetService("RunService")
if rs:IsClient() ~= true then b() end
if rs:IsServer() ~= false then b() end
if type(rs:IsClient()) ~= "boolean" then b() end
print("ud")
