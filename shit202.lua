local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if game.ClassName ~= "DataModel" then b() end
if game.Parent ~= nil then b() end
if typeof(game) ~= "Instance" then b() end
if typeof(workspace) ~= "Instance" then b() end
if typeof(game.PlaceId) ~= "number" then b() end
if typeof(game.JobId) ~= "string" then b() end
if game:IsA("DataModel") ~= true then b() end
print("ud")
