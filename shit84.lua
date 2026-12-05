coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local a=Instance.new("Folder")
		local b=Instance.new("Folder")
		local same=(a==b)
		a:Destroy() b:Destroy()
		if same then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
