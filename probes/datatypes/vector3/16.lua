coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Part")
		p.Anchored=true
		p.Position=Vector3.new(0,9000,0)
		p.Parent=workspace
		local a=p.Position
		p.Position=a+Vector3.new(5,0,0)
		task.wait()
		local b=p.Position
		p:Destroy()
		if b==a then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
