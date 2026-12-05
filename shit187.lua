local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(Color3.new()) ~= "Color3" then b() end
local c = Color3.fromRGB(255, 128, 0)
if c.R ~= 1 then b() end
if c.G < 0.5019 or c.G > 0.5020 then b() end
if tostring(c.G):find("0.50196078431", 1, true) ~= nil then b() end
if c.B ~= 0 then b() end
print("ud")
