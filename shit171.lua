local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return Vector3.new(1, 2, 3).W end)
if ok then b() end
if tostring(e):find("W is not a valid member of Vector3", 1, true) == nil then b() end
local ok2, e2 = pcall(function() return Vector3.new(1, 2, 3):Nope() end)
if ok2 then b() end
if tostring(e2):find("Nope is not a valid member of Vector3", 1, true) == nil then b() end
print("ud")
