local c = Color3.new(0.1, 0.2, 0.3)
local ok, v = pcall(function() return c:GetLuminance() end)
if not ok or type(v) ~= "number" or math.abs(v - 0.0310952328145504) > 0.0005 then error("dtc") end
print("ud")
