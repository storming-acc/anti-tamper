local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local a = workspace:GetServerTimeNow()
if type(a) ~= "number" or a <= 1e9 then b() end
local b2 = workspace:GetServerTimeNow()
if b2 < a then b() end
print("ud")
