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
local fam = string.char(0xF0, 0x9F, 0x91, 0xA8, 0xE2, 0x80, 0x8D, 0xF0, 0x9F, 0x91, 0xA9)
local n = 0
for _ in u8.graphemes(fam) do n = n + 1 end
if n ~= 1 then b() end
local a, c = u8.len(string.char(0xFF))
if a ~= nil or c ~= 1 then b() end
print("ud")
