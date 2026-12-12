local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local t = tick()
if typeof(t) ~= "number" then b() end
if t <= 1e9 then b() end
local f = t - math.floor(t)
if f < 0 or f >= 1 then b() end
print("ud")
