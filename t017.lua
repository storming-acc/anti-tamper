local a, b = pcall(function() game:GetService("SoundService").AmbientReverb = "ZzzNoSuch" end)
if a or not string.find(tostring(b), 'Invalid value "ZzzNoSuch" for enum ReverbType', 1, true) then error("dtc") end
print("ud")
