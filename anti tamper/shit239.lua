local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(os.time) ~= "function" then b() end
local ok, r = pcall(function() return tick() > os.time() end)
if not ok then b() end
if not r then b() end
local ok2, t2 = pcall(os.time)
if not ok2 or type(t2) ~= "number" or t2 <= 1e9 then b() end
print("ud")
