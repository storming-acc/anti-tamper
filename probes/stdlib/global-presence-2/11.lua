local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local kp0 = NumberSequenceKeypoint.new(0, 1)
local kp1 = NumberSequenceKeypoint.new(1, 2)
local ok, e = pcall(function() return NumberSequence.new(kp0, kp1) end)
if ok then b() end
if tostring(e):find("table of NumberSequenceKeypoints expected", 1, true) == nil then b() end
local s = NumberSequence.new(1, 2)
local kp = s.Keypoints
if #kp ~= 2 or kp[1].Value ~= 1 or kp[2].Value ~= 2 then b() end
print("ud")
