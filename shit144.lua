coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local x=0
		task.defer(function() x=1 end)
		for _=1,8 do if x==1 then break end task.wait() end
		if x~=1 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
