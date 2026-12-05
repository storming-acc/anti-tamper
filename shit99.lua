coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local t=game:GetService("TweenService")
		local p=Instance.new("Part")
		p.Anchored=true
		p.Position=Vector3.new(0,10000,0)
		p.Parent=workspace
		local tw=t:Create(p,TweenInfo.new(0.35,Enum.EasingStyle.Linear),{Transparency=1})
		tw:Play()
		task.wait(0.117)
		local a=p.Transparency
		task.wait(0.117)
		local b=p.Transparency
		task.wait(0.350)
		local c=p.Transparency
		p:Destroy()
		if not (a>0 and b>a and c>0.99) then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
