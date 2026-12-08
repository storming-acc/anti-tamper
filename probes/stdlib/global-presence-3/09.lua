local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local be = Instance.new("BindableEvent")
local th = task.spawn(function() task.wait(0.04) be:Fire(5) end)
local v = be.Event:Wait()
if v ~= 5 then b() end
print("ud")
