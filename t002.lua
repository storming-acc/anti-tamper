local a, b = pcall(function() return Ray.new(Vector3.new(0,0,0), Vector3.new(1e-8,0,0)):ClosestPoint(Vector3.new(5,2,0)) end)
if not a or typeof(b) ~= "Vector3" or b.X ~= 0 or b.Y ~= 0 or b.Z ~= 0 then error("dtc") end
print("ud")
