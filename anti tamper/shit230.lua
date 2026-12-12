local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() error("PZ") end)
if ok then b() end
if tostring(e):match(":%d+: PZ") == nil then b() end
local t = {code = 5}
local ok2, e2 = pcall(function() error(t) end)
if ok2 then b() end
if e2 ~= t or e2.code ~= 5 then b() end
print("ud")
