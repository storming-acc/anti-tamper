local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local fake = setmetatable({}, {__type = "Vector3"})
if typeof(fake) ~= "table" then b() end
if type(fake) ~= "table" then b() end
local np = newproxy(true)
local mt = getmetatable(np)
mt.__type = "Vector3"
if typeof(np) ~= "userdata" then b() end
print("ud")
