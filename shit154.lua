coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local a=tonumber(os.date("%S"))
		task.wait(1.1)
		local b=tonumber(os.date("%S"))
		if type(a)~="number" or type(b)~="number" or b<=a then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
