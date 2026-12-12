local function fingerprint_hash(value)
    local value_type = type(value)
    local first, second, text
    if value_type == "string" then
        first, second, text = 36503756, 43092767, value
    elseif value_type == "number" then
        first, second = 34728283, 37342215
        if value == 0 then
            value = 0
        end
        text = string.format("%.17g", value):gsub("e([+-])0+(%d+)", "e%1%2")
    else
        return -1
    end
    for index = 1, #text do
        local byte = string.byte(text, index)
        first = (first * 65599 + byte) % 67108864
        second = (second * 262147 + byte + index) % 67108864
    end
    return first * 67108864 + second
end

local function fingerprint_matches(value, expected, hashed)
    if hashed == 1 then
        return fingerprint_hash(value) == expected
    end
    return value == expected
end

local function udim_fingerprint(value, offset_a, scale_numerator, scale_divisor, offset_y, tag, callback, state)
    local dimension = UDim2.new(0, (value + offset_a) % 997, scale_numerator / scale_divisor, offset_y)
    local fingerprint = dimension.X.Offset + dimension.Y.Scale * scale_divisor + dimension.Y.Offset
    callback(fingerprint, tag)
    state.primary = (state.primary * 131 + fingerprint + tag) % 1000003
    state.secondary = (state.secondary * 257 + fingerprint * 73 + tag) % 1000033
    state.record(2, fingerprint, tag)
end

local function folder_probe(verify_value, verify_numeric, context)
    local parent = Instance.new("Folder")
    local child = Instance.new("Folder")
    parent.Name = "Qux2fHGPIc7Q"
    child.Name = "QQ8Jpsen5RRT"
    child.Parent = parent
    verify_value(parent:GetFullName(), 4058353859844322, 4777, 1, context)
    verify_value(child:GetFullName(), 2192316816260136, 4850, 1, context)
    verify_numeric(#parent:GetFullName() + #child:GetFullName(), 7409, 2, 8, 247, 5248, context)
    parent:Destroy()
end

local function buffer_probe(verify_value, verify_numeric, context)
    local data = buffer.fromstring("kMO5XdeBHrT")
    verify_value(typeof(data), 1399251789528938, 8061, 1, context)
    verify_value(buffer.len(data), 3016924304256264, 3640, 1, context)
    verify_numeric(buffer.len(data), 4750, 0, 8, 18, 2380, context)
    verify_value(buffer.readu8(data, 7), 3038936012959004, 6452, 1, context)
    verify_numeric(buffer.readu8(data, 7), 214, 27, 32, 246, 1809, context)
    verify_value(buffer.readu8(data, 10), 3047740428004640, 4445, 1, context)
    verify_numeric(buffer.readu8(data, 10), 1418, 8, 16, 223, 3598, context)
end

local function random_probe(verify_value, verify_numeric, context)
    local generator = Random.new(971068)
    local clone = generator:Clone()
    local first = generator:NextInteger(30, 73)
    local second = clone:NextInteger(30, 73)
    verify_value(typeof(generator), 3681449441340101, 3673, 1, context)
    verify_value(type(generator.NextInteger), 73951058323111, 2912, 1, context)
    verify_value(first, second, 7924, 0, context)
    verify_numeric(first - second + 44, 6122, 10, 32, 90, 610, context)
end

local function normal_id_probe(verify_value, verify_numeric, context)
    local items = Enum.NormalId:GetEnumItems()
    verify_value(type(items), 2597826181677866, 6864, 1, context)
    verify_value(#items >= 1, true, 7213, 0, context)
    verify_value(typeof(items[1]), 3141719247994455, 7573, 1, context)
    verify_numeric(#typeof(items[1]), 2811, 2, 8, 59, 4131, context)
end


local function terrain_fingerprint()
    local terrain = workspace.Terrain
    local region = Region3.new(Vector3.new(8276, 8276, 8276), Vector3.new(8284, 8284, 8284)):ExpandToGrid(4)
    local materials, occupancies = terrain:ReadVoxels(region, 4)
    local valid_voxels = 0
    for index = 0, 7 do
        local x = math.floor(index / 4) + 1
        local y = math.floor(index / 2) % 2 + 1
        local z = index % 2 + 1
        local material = materials[x][y][z]
        local occupancy = occupancies[x][y][z]
        if typeof(material) == "EnumItem" and material.EnumType == Enum.Material and type(occupancy) == "number" and occupancy >= 0 and occupancy <= 1 then
            valid_voxels += 1
        end
    end
    local fingerprint = 0
    if valid_voxels ~= 8 then
        error("terrain voxel fingerprint mismatch", 0)
    end
    fingerprint += 78
    if materials.Size == Vector3.new(2, 2, 2) and occupancies.Size == materials.Size then
        if #materials ~= 2 then
            error("terrain material array fingerprint mismatch", 0)
        end
        if #occupancies == 2 then
            fingerprint += 65
        end
    end
    local cell = terrain:WorldToCell(Vector3.new(8277, 8277, 8277))
    local center = terrain:CellCenterToWorld(cell.X, cell.Y, cell.Z)
    if cell.X ~= 2069 then
        error("terrain cell fingerprint mismatch", 0)
    end
    if cell.Y == 2069 and cell.Z == 2069 and (center - Vector3.new(8278, 8278, 8278)).Magnitude < 0.001 then
        fingerprint += 25
    end
    return fingerprint
end

local function terrain_probe(verify_value, verify_numeric, context)
    local success, result = pcall(terrain_fingerprint)
    verify_value(success, true, 7589, 0, context)
    verify_value(result, 1055807661442914, 5657, 1, context)
    verify_numeric(success and result or 0, 5426, 7, 8, 17, 5179, context)
    return success, result
end

local function protected_call_probe(verify_value, context)
    local executed = false
    local success = pcall(function()
        executed = true
    end)
    verify_value(success, true, 6560, 0, context)
    verify_value(executed, true, 6955, 0, context)
    local string_success, string_error = pcall(function()
        error("2AqXcszaZG359", 0)
    end)
    verify_value(string_success, false, 3960, 0, context)
    verify_value(string_error, 1160041796729501, 6177, 1, context)
    local proxy = newproxy(false)
    local proxy_success, proxy_error = pcall(function()
        error({ Inner = proxy }, 0)
    end)
    verify_value(proxy_success, false, 1759, 0, context)
    verify_value(type(proxy_error), 2597826181677866, 3577, 1, context)
    verify_value(proxy_error.Inner, proxy, 6291, 0, context)
    return success, executed, string_success, proxy_success, proxy_error
end

local function data_model_probe(verify_value, verify_numeric, context)
    verify_value(typeof(game), 4345991631397656, 7537, 1, context)
    verify_value(type(game), 800388730346328, 2159, 1, context)
    verify_value(game.ClassName, 3614179754485033, 6255, 1, context)
    verify_value(getmetatable(game), 741198486612931, 4918, 1, context)
    verify_value(typeof(game.Changed), 3320985707234056, 5427, 1, context)
    verify_numeric(#game.ClassName + #typeof(game) + #typeof(game.Changed), 7230, 7, 16, 192, 1543, context)
end

local function second_udim_probe(verify_value, verify_numeric, context)
    local dimension = UDim2.new(0.375, 120, 0, 162)
    verify_value(typeof(dimension), 3223548225074779, 5404, 1, context)
    verify_value(dimension.X.Scale, 3761967795061255, 1431, 1, context)
    verify_value(dimension.X.Offset, 1038198026045262, 5122, 1, context)
    verify_value(dimension.Y.Scale, 4237201441907782, 851, 1, context)
    verify_value(dimension.Y.Offset, 1055807258789724, 7608, 1, context)
    verify_numeric(dimension.X.Scale * 16 + dimension.X.Offset + dimension.Y.Scale * 8 + dimension.Y.Offset, 3673, 10, 16, 115, 938, context)
end

local function color_sequence_probe(verify_value, verify_numeric, context)
    local sequence = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(0.03125, 1, 0.25)),
        ColorSequenceKeypoint.new(1, Color3.new(0.375, 0.625, 0.09375)),
    })
    local keypoints = sequence.Keypoints
    local first = keypoints[1].Value
    local second = keypoints[2].Value
    verify_value(typeof(sequence), 3764832508372160, 3692, 1, context)
    verify_value(#keypoints, 4237201576125512, 4011, 1, context)
    verify_value(typeof(first), 2219252335878386, 3495, 1, context)
    verify_value(typeof(second), 2219252335878386, 4023, 1, context)
    verify_value(first.R, 3688343449817504, 6876, 1, context)
    verify_value(first.G, 4237201509016647, 3139, 1, context)
    verify_value(first.B, 768143930267114, 6443, 1, context)
    verify_value(second.R, 3761967795061255, 7076, 1, context)
    verify_value(second.G, 899617445691923, 1108, 1, context)
    verify_value(second.B, 3873142450606691, 1465, 1, context)
    local fingerprint = #keypoints + first.R * 32 + first.G * 16 + first.B * 16 + second.R * 16 + second.G * 8 + second.B * 32
    verify_numeric(fingerprint, 7014, 28, 32, 104, 5877, context)
end

local function cframe_probe(verify_value, verify_numeric, context)
    local frame = CFrame.new(83, 85, 32)
    local position = frame.Position
    verify_value(typeof(frame), 1532387877557312, 4837, 1, context)
    verify_value(typeof(position), 1360276581060093, 4658, 1, context)
    verify_value(position.X, 3047740360895775, 5232, 1, context)
    verify_value(position.Y, 3047740495113505, 6453, 1, context)
    verify_value(position.Z, 3025728920628495, 401, 1, context)
    verify_numeric(position.X + position.Y + position.Z, 2832, 19, 32, 251, 6244, context)
end

local function material_enum_probe(verify_value, verify_numeric, context)
    local item = Enum.Material.Plastic
    local enum_type = item.EnumType
    verify_value(typeof(item), 3141719247994455, 426, 1, context)
    verify_value(item.Name, 3905894036079377, 5148, 1, context)
    verify_value(item.Value, 1605825469646694, 8160, 1, context)
    verify_value(enum_type:FromName(item.Name) == item, true, 1244, 0, context)
    verify_value(enum_type:FromValue(item.Value) == item, true, 2839, 0, context)
    verify_numeric(item.Value + #item.Name, 1117, 0, 16, 52, 4439, context)
end

return {
    fingerprint_hash = fingerprint_hash,
    fingerprint_matches = fingerprint_matches,
    udim_fingerprint = udim_fingerprint,
    folder_probe = folder_probe,
    buffer_probe = buffer_probe,
    random_probe = random_probe,
    normal_id_probe = normal_id_probe,
    terrain_fingerprint = terrain_fingerprint,
    terrain_probe = terrain_probe,
    protected_call_probe = protected_call_probe,
    data_model_probe = data_model_probe,
    second_udim_probe = second_udim_probe,
    color_sequence_probe = color_sequence_probe,
    cframe_probe = cframe_probe,
    material_enum_probe = material_enum_probe,
}
