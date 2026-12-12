
local cl = Instance.new("Clouds")
cl.Density = 0.69
local ex = Instance.new("Explosion")
ex.BlastRadius = 13.37

local cc = cl:Clone()
local ec = ex:Clone()


if math.abs(cc.Density - cl.Density) > 0.0001 then
    error("env logger detected [Clouds.Density]", 0)
end

ex.BlastRadius = 99
if ec.BlastRadius == ex.BlastRadius then
    error("env logger detected [Explosion.BlastRadius]", 0)
end

cl:Destroy() cc:Destroy()
ex:Destroy() ec:Destroy()
print("pass")