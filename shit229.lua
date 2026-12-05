local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(function() return math.floor("x") end)
if ok then b() end
local m = tostring(e)
if m:find("invalid argument #1 to 'floor' (number expected, got string)", 1, true) == nil then b() end
if m == "invalid argument #1 to 'floor' (number expected, got string)" then b() end
local ok2, e2 = pcall(function() return table.concat({{}, 1}, ",") end)
if ok2 then b() end
local m2 = tostring(e2)
if m2:find("invalid value (table) at index 1 in table for 'concat'", 1, true) == nil then b() end
if m2 == "invalid value (table) at index 1 in table for 'concat'" then b() end
print("ud")
