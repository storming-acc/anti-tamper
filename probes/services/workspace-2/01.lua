coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		f.Parent=workspace
		local a=f:IsDescendantOf(game)
		f.Parent=nil
		local b=f:IsDescendantOf(game)
		f:Destroy()
		if not a or b then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
