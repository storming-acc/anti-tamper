local p = Instance.new("Part")

local snd = Instance.new("Sound") snd.Parent = p
snd.Volume = 0.77
snd.PlaybackSpeed = 1.25
snd.RollOffMaxDistance = 88.8
local sndc = snd:Clone()
snd.Volume = 0
if sndc.Volume == snd.Volume then
    error("env logger detected", 0)
end

local dc = Instance.new("Decal") dc.Parent = p
dc.Transparency = 0.44
dc.Rotation = 33.3
local dcc = dc:Clone()
if math.abs(dcc.Transparency - dc.Transparency) > 0.0001 then
    error("env logger detected", 0)
end
dc.Rotation = 0
if dcc.Rotation == dc.Rotation then
    error("env logger detected", 0)
end

local tx = Instance.new("Texture") tx.Parent = p
tx.StudsPerTileU = 4.5
tx.StudsPerTileV = 6.6
tx.OffsetStudsU = 1.11
local txc = tx:Clone()
tx.StudsPerTileU = 1
if txc.StudsPerTileU == tx.StudsPerTileU then
    error("env logger detected", 0)
end

local atm = Instance.new("Atmosphere")
atm.Density = 0.35
atm.Haze = 2.75
atm.Glare = 0.12
local atmc = atm:Clone()
if math.abs(atmc.Haze - atm.Haze) > 0.0001 then
    error("env logger detected", 0)
end
atm.Density = 1
if atmc.Density == atm.Density then
    error("env logger detected", 0)
end

snd:Destroy() sndc:Destroy()
dc:Destroy() dcc:Destroy()
tx:Destroy() txc:Destroy()
atm:Destroy() atmc:Destroy()
p:Destroy()
print("pass")