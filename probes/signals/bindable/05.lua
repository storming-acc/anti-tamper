coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local e=Instance.new("BindableEvent")
		local n=0
		local c=e.Event:Connect(function() n+=1 end)
		for _=1,4 do e:Fire() end
		for _=1,8 do if n==4 then break end task.wait() end
		c:Disconnect()
		e:Destroy()
		if n~=4 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
