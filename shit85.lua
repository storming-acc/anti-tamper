coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local r=game:GetService("RunService")
		local n=0
		local last=nil
		local moved=false
		local c=r.Stepped:Connect(function(t)
			n+=1
			if last~=nil and t~=last then moved=true end
			last=t
		end)
		task.wait(0.25)
		c:Disconnect()
		if n==0 or not moved then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
