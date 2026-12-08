local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local be = Instance.new("BindableEvent")
local src = {a = 1}
local got = "none"
local c = be.Event:Connect(function(t) if t == src then got = "same" else got = "diff" end end)
be:Fire(src)
task.wait(0.06)
c:Disconnect()
if got ~= "diff" then b() end
print("ud")
