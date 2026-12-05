local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if workspace ~= game:GetService("Workspace") then b() end
if workspace.ClassName ~= "Workspace" then b() end
if game.Workspace ~= workspace then b() end
print("ud")
