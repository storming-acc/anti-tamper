local a, b = pcall(function() return UDim2.new(0, 1, 0, 1) + 1 end)
if a or not string.find(tostring(b), "UDim2 expected, got number", 1, true) then error("dtc") end
print("ud")
