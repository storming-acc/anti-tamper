coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local e=Instance.new("BindableEvent")
		local a,b=nil,nil
		local c=e.Event:Connect(function(x,y) a=x b=y end)
		e:Fire(123,"ok")
		for _=1,8 do if a~=nil then break end task.wait() end
		c:Disconnect()
		e:Destroy()
		if a~=123 or b~="ok" then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
