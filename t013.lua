local a, b = pcall(function() return Vector3.new(1e-40,0,0)*2 end)
if not a or typeof(b) ~= "Vector3" or b.X ~= 0 or b.Y ~= 0 or b.Z ~= 0 then error("dtc") end
print("ud")
