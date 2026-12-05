coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		f.Name="a"
		local a=f.Name
		f.Name="b"
		local b=f.Name
		f:Destroy()
		if a==b or b~="b" then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
