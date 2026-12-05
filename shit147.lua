coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local x=0
		coroutine.wrap(function() x=1 task.wait() x=2 end)()
		for _=1,10 do if x==2 then break end task.wait() end
		if x~=2 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
