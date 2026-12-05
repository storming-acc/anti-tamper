coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Part")
		p.Anchored=false
		p.CanCollide=false
		p.Position=Vector3.new(0,14000,0)
		p.Parent=workspace
		p.AssemblyLinearVelocity=Vector3.new(60,0,0)
		local a=p.Position
		task.wait(0.25)
		local b=p.Position
		p:Destroy()
		if b.X<=a.X+0.5 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
