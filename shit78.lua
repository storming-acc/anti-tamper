coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local f=Instance.new("Folder")
		f:SetAttribute("x",1)
		local a=f:GetAttribute("x")
		f:SetAttribute("x",2)
		local b=f:GetAttribute("x")
		f:Destroy()
		if a==b or b~=2 then d=true end
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
