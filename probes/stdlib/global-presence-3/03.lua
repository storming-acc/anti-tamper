local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
local c = p.Changed:Connect(function() end)
if c.Connected ~= true then b() end
c:Disconnect()
if c.Connected ~= false then b() end
print("ud")
