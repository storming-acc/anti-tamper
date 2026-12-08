local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ran = false
task.delay(0.05, function(a) ran = a end, 7)
if ran ~= false then b() end
task.wait(0.12)
if ran ~= 7 then b() end
print("ud")
