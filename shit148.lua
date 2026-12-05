coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local a=os.clock()
		task.wait()
		local b=os.clock()
		if b<=a then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
