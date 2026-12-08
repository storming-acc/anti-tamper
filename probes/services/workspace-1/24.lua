local terrain = workspace.Terrain

local region = Region3.new(
    Vector3.new(0, 0, 0),
    Vector3.new(4, 4, 4)
)

local resolution = 4
local materials, occupancies = terrain:ReadVoxels(region, resolution)

if materials == nil then error("dtc") end
if occupancies == nil then error("dtc") end

if typeof(materials) ~= "table" then error("dtc") end
if typeof(occupancies) ~= "table" then error("dtc") end

local sizeX = materials.Size.X
local sizeY = materials.Size.Y
local sizeZ = materials.Size.Z

if sizeX <= 0 then error("dtc") end
if sizeY <= 0 then error("dtc") end
if sizeZ <= 0 then error("dtc") end

for x = 1, sizeX do
    for y = 1, sizeY do
        for z = 1, sizeZ do
            local mat = materials[x][y][z]
            local occ = occupancies[x][y][z]
            if typeof(mat) ~= "EnumItem" then error("dtc") end
            if type(occ) ~= "number" then error("dtc") end
            if occ < 0 or occ > 1 then error("dtc") end
        end
    end
end

print("ud")
