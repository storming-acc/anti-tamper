coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		local v=Instance.new("ObjectValue")
		v.Value=f
		local ok=(v.Value==f)
		v:Destroy() f:Destroy()
		if not ok then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
