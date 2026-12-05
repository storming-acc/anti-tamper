coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local p=Instance.new("Folder")
		local c=Instance.new("Folder")
		c.Parent=p
		local a=#p:GetChildren()
		c.Parent=nil
		local b=#p:GetChildren()
		c:Destroy() p:Destroy()
		if a~=1 or b~=0 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
