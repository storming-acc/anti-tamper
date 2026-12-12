local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local be = Instance.new("BindableEvent")
local got = "?"
local c = be.Event:Connect(function(t) got = tostring(#t) end)
be:Fire({1, nil, 3})
c:Disconnect()
task.wait(0.06)
if got ~= "?" then b() end
local got2 = "?"
local c2 = be.Event:Connect(function(t) got2 = tostring(t) end)
be:Fire(9)
task.wait(0.06)
c2:Disconnect()
if got2 ~= "9" then b() end
print("ud")
