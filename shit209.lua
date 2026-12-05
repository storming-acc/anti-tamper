local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local be = Instance.new("BindableEvent")
local src = setmetatable({a = 7}, {__index = function() return 9 end})
local got, mt = nil, "?"
local c = be.Event:Connect(function(t) got = t; mt = tostring(getmetatable(t) == nil) end)
be:Fire(src)
task.wait(0.06)
c:Disconnect()
if typeof(got) ~= "table" then b() end
if mt ~= "true" then b() end
if got.a ~= 7 then b() end
if got.x == 9 then b() end
print("ud")
