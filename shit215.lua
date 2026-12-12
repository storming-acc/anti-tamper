local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local be = Instance.new("BindableEvent")
local got = "?"
local c = be.Event:Connect(function(t) got = tostring(t) end)
be:Fire(3)
if got ~= "?" then b() end
task.wait(0.06)
c:Disconnect()
if got ~= "3" then b() end
print("ud")
