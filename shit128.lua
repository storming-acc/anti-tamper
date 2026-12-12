coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local r=game:GetService("RunService")
		local p=Instance.new("Part")
		p.Anchored=true
		p.CanQuery=true
		p.Size=Vector3.new(6,6,6)
		p.Position=Vector3.new(100,6200,100)
		p.Parent=workspace
		r.Heartbeat:Wait()
		local op=OverlapParams.new()
		op.FilterType=Enum.RaycastFilterType.Include
		op.FilterDescendantsInstances={p}
		local hits=workspace:GetPartBoundsInBox(p.CFrame,p.Size+Vector3.new(.2,.2,.2),op)
		local found=false
		for _,v in ipairs(hits) do if v==p then found=true break end end
		p:Destroy()
		if not found then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
