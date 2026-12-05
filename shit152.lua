coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local n=0
		for i=1,4 do
			task.spawn(function() n+=1 end)
		end
		for _=1,10 do if n==4 then break end task.wait() end
		if n~=4 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
