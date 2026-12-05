coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local t=game:GetService("TweenService")
		local v=Instance.new("NumberValue")
		v.Value=0
		local tw=t:Create(v,TweenInfo.new(0.35,Enum.EasingStyle.Linear),{Value=100})
		tw:Play()
		task.wait(0.117)
		local a=v.Value
		task.wait(0.117)
		local b=v.Value
		task.wait(0.350)
		local c=v.Value
		v:Destroy()
		if not (a>0 and b>a and c>99) then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
