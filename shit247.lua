local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(rawget) ~= "function" or type(rawset) ~= "function" then b() end
if type(rawequal) ~= "function" or type(table.freeze) ~= "function" then b() end
local t = setmetatable({}, {__index = function() return 9 end})
if rawget(t, "x") ~= nil then b() end
rawset(t, "x", 5)
if t.x ~= 5 or rawget(t, "x") ~= 5 then b() end
if rawequal(1, 1) ~= true or rawequal(1, 2) ~= false then b() end
local f = table.freeze({1, 2})
if table.isfrozen(f) ~= true then b() end
print("ud")
