coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local a=workspace:GetServerTimeNow()
		task.wait(0.2)
		local b=workspace:GetServerTimeNow()
		if b-a<0.05 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
