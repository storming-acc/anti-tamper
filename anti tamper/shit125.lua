coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local a=os.time()
		task.wait(1.1)
		local b=os.time()
		if type(a)~="number" or type(b)~="number" or b<=a then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
