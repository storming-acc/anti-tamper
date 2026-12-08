local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local a, c = Vector3.new(1, 2, 3), Vector3.new(1, 2, 3)
if (a == c) ~= true then b() end
local ok, e = pcall(function() return a < c end)
if ok then b() end
if tostring(e):find("attempt to compare", 1, true) == nil then b() end
if tostring(e):find("Vector3", 1, true) == nil then b() end
print("ud")
