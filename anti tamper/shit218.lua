local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local u8 = utf8
if u8 == nil then b() end
if type(u8) ~= "table" then b() end
if type(u8.nfcnormalize) ~= "function" then b() end
if #u8.nfcnormalize("e" .. string.char(0xCC, 0x81)) ~= 2 then b() end
print("ud")
