coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Folder")
		local n=0
		local x=Instance.new("Folder")
		x.Parent=p
		local c=p.ChildRemoved:Connect(function() n+=1 end)
		x.Parent=nil
		task.wait()
		c:Disconnect()
		x:Destroy()
		p:Destroy()
		if n==0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
