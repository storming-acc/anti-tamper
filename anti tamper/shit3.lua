local terrain = workspace.Terrain

local writePos = Vector3.new(0, 100, 0)
local region = Region3.new(
    writePos,
    writePos + Vector3.new(4, 4, 4)
)
local resolution = 4

local sizex = 1
local sizey = 1
local sizez = 1

local writeMaterials = {{{Enum.Material.Grass}}}
local writeOccupancies = {{{1}}}

terrain:WriteVoxels(region, resolution, writeMaterials, writeOccupancies)
task.wait(0.1)

local readMaterials, readOccupancies = terrain:ReadVoxels(region, resolution)

if readMaterials == nil then error("dtc") end
if readOccupancies == nil then error("dtc") end

local mat = readMaterials[1][1][1]
local occ = readOccupancies[1][1][1]

if mat ~= Enum.Material.Grass then error("dtc") end
if type(occ) ~= "number" then error("dtc") end
if occ <= 0 then error("dtc") end
if occ > 1 then error("dtc") end

terrain:FillBlock(
    CFrame.new(writePos + Vector3.new(2, 2, 2)),
    Vector3.new(4, 4, 4),
    Enum.Material.Air
)

print("ud")
