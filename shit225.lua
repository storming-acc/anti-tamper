local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(coroutine.create(function() end)) ~= "thread" then b() end
if typeof(coroutine.wrap(function() end)) ~= "function" then b() end
if typeof(coroutine.running()) ~= "thread" then b() end
local ok, e = pcall(coroutine.create, 5)
if ok then b() end
if tostring(e):find("function expected", 1, true) == nil then b() end
local ok2, e2 = pcall(coroutine.status, 5)
if ok2 then b() end
if tostring(e2):find("thread expected", 1, true) == nil then b() end
print("ud")
