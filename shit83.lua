coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		local c=f:Clone()
		local same=(c==f)
		c:Destroy() f:Destroy()
		if same then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
