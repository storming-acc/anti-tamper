coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local r=game:GetService("RunService")
		local p=Instance.new("Part")
		p.Anchored=true
		p.CanQuery=true
		p.Size=Vector3.new(8,8,8)
		p.Position=Vector3.new(0,5200,0)
		p.Parent=workspace
		r.Heartbeat:Wait()
		local rp=RaycastParams.new()
		rp.FilterType=Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances={p}
		local hit=workspace:Raycast(p.Position+Vector3.new(0,30,0),Vector3.new(0,-60,0),rp)
		local good=hit and hit.Instance==p
		p:Destroy()
		if not good then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
