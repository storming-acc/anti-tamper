coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Part")
		p.Anchored=true p.Transparency=1 p.Parent=workspace
		local a=Instance.new("Attachment") a.Parent=p
		local e=Instance.new("ParticleEmitter") e.Parent=a
		e.Rate=15
		local x=e.Rate
		e.Rate=25
		task.wait()
		local y=e.Rate
		p:Destroy()
		if x==y or y~=25 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
