local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local p = Instance.new("Part")
p:Destroy()
local ok, e = pcall(function() p.Parent = workspace end)
if ok then b() end
if tostring(e):find("locked", 1, true) == nil then b() end
if tostring(e):find("Parent", 1, true) == nil then b() end
print("ud")
