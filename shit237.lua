local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(vector) ~= "table" then b() end
local ok, e = pcall(function() return vector.create(1, 2, 3) * "x" end)
if ok then b() end
if tostring(e):find("attempt to perform arithmetic", 1, true) == nil then b() end
if tostring(e):find("Vector3", 1, true) == nil then b() end
print("ud")
