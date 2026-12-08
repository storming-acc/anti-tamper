local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(select) ~= "function" then b() end
if select("#", 1, nil, nil) ~= 3 then b() end
if select(-1, 1, 2, 3) ~= 3 then b() end
if select("#") ~= 0 then b() end
local okr, rr = pcall(rawlen, "abcd")
if not okr or rr ~= 4 then b() end
print("ud")
