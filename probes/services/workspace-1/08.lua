coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Part")
		p.Anchored=true p.Transparency=1 p.Parent=workspace
		local a=Instance.new("Attachment") a.Parent=p
		local e=Instance.new("ParticleEmitter") e.Parent=a
		local n=0
		local c=e:GetPropertyChangedSignal("Enabled"):Connect(function() n+=1 end)
		e.Enabled=false task.wait() e.Enabled=true task.wait() e.Enabled=false task.wait()
		c:Disconnect()
		p:Destroy()
		if n==0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
