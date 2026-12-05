local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
if typeof(p.Changed) ~= "RBXScriptSignal" then b() end
local c = p.Changed:Connect(function() end)
if typeof(c) ~= "RBXScriptConnection" then b() end
c:Disconnect()
print("ud")
