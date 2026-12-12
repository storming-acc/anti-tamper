local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local buf = buffer.create(8)
buffer.writeu16(buf, 0, 513)
if buffer.readu16(buf, 0) ~= 513 then b() end
buffer.writestring(buf, 2, "AB")
if buffer.readstring(buf, 2, 2) ~= "AB" then b() end
if #buffer.tostring(buf) ~= 8 then b() end
print("ud")
