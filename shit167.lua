local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ran = false
task.defer(function(a) ran = a end, 42)
if ran ~= false then b() end
task.wait(0.06)
if ran ~= 42 then b() end
print("ud")
