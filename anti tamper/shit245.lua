local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(collectgarbage) ~= "function" then b() end
local c = collectgarbage("count")
if type(c) ~= "number" or c <= 0 then b() end
if type(gcinfo) ~= "function" then b() end
local g = gcinfo()
if type(g) ~= "number" or g <= 0 then b() end
print("ud")
