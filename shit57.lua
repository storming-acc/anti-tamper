coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local a=workspace:GetServerTimeNow()
		task.wait(0.45)
		local b=workspace:GetServerTimeNow()
		if type(a)~="number" or type(b)~="number" or b<=a then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
