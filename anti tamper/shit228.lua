local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() error("X", 0) end)
if ok then b() end
if e ~= "X" then b() end
print("ud")
