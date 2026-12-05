coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local r=game:GetService("RunService")
		local n=0
		local sum=0
		local c=r.RenderStepped:Connect(function(dt)
			n+=1
			if type(dt)=="number" then sum+=dt end
		end)
		task.wait(0.25)
		c:Disconnect()
		if n==0 or sum<=0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
