local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(time) ~= "function" then b() end
local t1 = time()
if typeof(t1) ~= "number" then b() end
if t1 < 0 or t1 > 1e7 then b() end
task.wait(0.04)
local t2 = time()
if t2 < t1 then b() end
print("ud")
