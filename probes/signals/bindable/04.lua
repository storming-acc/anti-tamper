coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local e=Instance.new("BindableEvent")
		local got=nil
		local c=e.Event:Connect(function(v) got=v end)
		local x=math.random(100000,999999)
		e:Fire(x)
		for _=1,8 do if got~=nil then break end task.wait() end
		c:Disconnect()
		e:Destroy()
		if got~=x then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
