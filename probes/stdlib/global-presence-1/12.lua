local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local a = os.clock()
if type(a) ~= "number" then b() end
local e = task.wait(0.05)
if typeof(e) ~= "number" then b() end
if e < 0.049 then b() end
if os.clock() - a < 0.049 then b() end
print("ud")
