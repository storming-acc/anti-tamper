coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		local ok=pcall(function() return f.__not_real_712381 end)
		f:Destroy()
		if ok then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
