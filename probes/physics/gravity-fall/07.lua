coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Part")
		p.Anchored=false
		p.CanCollide=false
		p.Position=Vector3.new(0,12000,0)
		p.Parent=workspace
		local a=p.Position
		task.wait(0.25)
		local b=p.Position
		p:Destroy()
		if b==a or b.Y>=a.Y then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
