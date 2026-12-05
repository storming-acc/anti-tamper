local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local d = DateTime.now()
if typeof(d) ~= "DateTime" then b() end
if typeof(d.UnixTimestampMillis) ~= "number" then b() end
local z = DateTime.fromUnixTimestamp(0)
if z.UnixTimestamp ~= 0 then b() end
print("ud")
