coroutine.wrap(function()
	local d=false
	local ok=pcall(function()
		local s=Instance.new("Sound")
		s.SoundId="rbxassetid://1046365390"
		s.Volume=0
		s.Looped=true
		s.Parent=game:GetService("SoundService")
		s:Play()
		local started=false
		for _=1,35 do
			if s.IsPlaying and s.TimeLength>0 then started=true break end
			task.wait(.1)
		end
		if started then
			task.wait(.2)
			local a=s.TimePosition
			task.wait(0.45)
			local b=s.TimePosition
			if type(a)~="number" or type(b)~="number" or b<=a then d=true end
		end
		s:Stop()
		s:Destroy()
	end)
	if not ok then d=true end
	warn(d and "dtc" or "ud")
end)()
