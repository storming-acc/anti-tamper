local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local c = Color3.fromHSV(0.5, 1, 1)
local h, s2, v = Color3.toHSV(c)
if math.floor(h * 255 + 0.5) ~= 128 then b() end
if math.floor(v * 255 + 0.5) ~= 255 then b() end
print("ud")
