local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return CFrame.new(0, 0, 0):ToWorldSpace(Vector3.new(1, 2, 3)) end)
if ok then b() end
if tostring(e):find("CFrame expected", 1, true) == nil then b() end
local ok2, e2 = pcall(function() return CFrame.new("x") end)
if ok2 then b() end
if tostring(e2):find("Vector3 expected, got string", 1, true) == nil then b() end
print("ud")
