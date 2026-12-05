local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local o = ""
task.defer(function() o = o .. "D" end)
task.spawn(function() o = o .. "S" end)
if o ~= "S" then b() end
task.wait(0.06)
if o ~= "SD" then b() end
print("ud")
