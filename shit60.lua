coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		local n=0
		local c=f:GetPropertyChangedSignal("Name"):Connect(function() n+=1 end)
		f.Name="a"..math.random()
		f.Name="b"..math.random()
		for _=1,6 do if n>0 then break end task.wait() end
		c:Disconnect()
		f:Destroy()
		if n==0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
