local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = newproxy(false)
if getmetatable(p) ~= nil then b() end
local q = newproxy(true)
if type(getmetatable(q)) ~= "table" then b() end
print("ud")
