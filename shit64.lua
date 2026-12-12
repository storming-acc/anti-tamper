coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Folder")
		local n=0
		local c=p.ChildAdded:Connect(function() n+=1 end)
		local x=Instance.new("Folder")
		x.Parent=p
		task.wait()
		c:Disconnect()
		p:Destroy()
		if n==0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
