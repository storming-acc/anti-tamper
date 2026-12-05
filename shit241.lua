local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(wait) ~= "function" then b() end
local e = wait(0.04)
if typeof(e) ~= "number" then b() end
if e < 0.03 or e > 0.5 then b() end
print("ud")
