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
local n = 0
for _ in u8.graphemes("h" .. string.char(0xC3, 0xA9) .. "llo") do n = n + 1 end
if n ~= 5 then b() end
print("ud")
