coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local x=0
		task.spawn(function()
			x=1
			task.spawn(function() x=2 end)
		end)
		for _=1,12 do if x==2 then break end task.wait() end
		if x~=2 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
