local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local f = Instance.new("Folder")
local p = Instance.new("Part", f)
if typeof(p) ~= "Instance" then b() end
if p.Parent ~= f then b() end
if f:FindFirstChild("Part") ~= p then b() end
print("ud")
