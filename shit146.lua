coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local x=false
		task.delay(0.05,function() x=true end)
		for _=1,12 do if x then break end task.wait(0.02) end
		if not x then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
