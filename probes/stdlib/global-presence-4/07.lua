local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(vector) ~= "table" then b() end
if type(vector.create) ~= "function" then b() end
print("ud")
