local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local ok, e = pcall(5)
if ok then b() end
if tostring(e):find("attempt to call a number value", 1, true) == nil then b() end
local w = coroutine.wrap(function() error("inner") end)
local ok2, e2 = pcall(w)
if ok2 then b() end
if tostring(e2):find("inner", 1, true) == nil then b() end
if tostring(e2):match(":%d+:") == nil then b() end
print("ud")
