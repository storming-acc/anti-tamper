coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		local n=0
		local c=f:GetPropertyChangedSignal("Parent"):Connect(function() n+=1 end)
		f.Parent=workspace
		task.wait()
		f.Parent=nil
		task.wait()
		c:Disconnect()
		f:Destroy()
		if n==0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
