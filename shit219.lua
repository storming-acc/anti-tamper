local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local u8 = utf8
if u8 == nil then b() end
if type(u8.graphemes) ~= "function" then b() end
if type(u8.nfdnormalize) ~= "function" then b() end
print("ud")
