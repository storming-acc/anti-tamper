coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local r=game:GetService("RunService")
		local a=false
		local c=r.Heartbeat:Connect(function() a=true end)
		for _=1,10 do
			if a then break end
			task.wait()
		end
		c:Disconnect()
		if not a then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
