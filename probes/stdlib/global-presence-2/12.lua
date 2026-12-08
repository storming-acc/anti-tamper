local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return ColorSequence.new() end)
if ok then b() end
if tostring(e):find("table expected", 1, true) == nil then b() end
local cs = ColorSequence.new(Color3.new(1, 0, 0))
if #cs.Keypoints ~= 2 then b() end
if tostring(cs.Keypoints[1].Value) ~= "1, 0, 0" then b() end
print("ud")
