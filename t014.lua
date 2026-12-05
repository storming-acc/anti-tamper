local a, x, y = pcall(function() local v=Vector2.new(1/3,1/7)/3 return v.X, v.Y end)
if not a or x ~= 0.111111119389534 or y ~= 0.047619052231311798 then error("dtc") end
print("ud")
