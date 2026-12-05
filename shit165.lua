local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local r = task.spawn(function() return 7 end)
if typeof(r) ~= "thread" then b() end
if coroutine.status(r) == nil then b() end
local ok, e = pcall(task.spawn, 5)
if ok then b() end
if tostring(e):find("function or thread expected", 1, true) == nil then b() end
local ins
local th2 = task.spawn(function() ins = coroutine.running() end)
if ins ~= th2 then b() end
local co = task.spawn(function() coroutine.yield() end)
local ok3, e3 = pcall(task.cancel, co)
if not ok3 then b() end
if coroutine.status(co) ~= "dead" then b() end
print("ud")
