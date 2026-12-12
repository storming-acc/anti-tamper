local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
local be = Instance.new("BindableEvent")
if typeof(be.Event) ~= "RBXScriptSignal" then b() end
local r = be:Fire(1)
if r ~= nil then b() end
print("ud")
