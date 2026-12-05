local a, b = pcall(function() return Enum.AudioPage end)
if a or not string.find(tostring(b), '"Enum"', 1, true) then error("dtc") end
print("ud")
