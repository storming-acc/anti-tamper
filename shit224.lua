local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if typeof(nil) ~= "nil" or typeof(5) ~= "number" or typeof("s") ~= "string" then b() end
if typeof(true) ~= "boolean" or typeof({}) ~= "table" then b() end
if typeof(newproxy(true)) ~= "userdata" then b() end
if typeof(Instance.new("Part").Size) ~= "Vector3" then b() end
if typeof(Instance.new("Part").Position) ~= "Vector3" then b() end
if typeof(game.CreatorId) ~= "number" then b() end
print("ud")
