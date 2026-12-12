local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return Vector3.new(1, 2, 3) * "x" end)
if ok then b() end
if tostring(e):find("attempt to perform arithmetic", 1, true) == nil then b() end
if tostring(e):find("Vector3", 1, true) == nil then b() end
print("ud")
