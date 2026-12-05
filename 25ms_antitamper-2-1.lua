local function fingerprint_hash(value)
    local value_type = type(value)
    local first, second, text
    if value_type == "string" then
        first, second, text = 329599, 6918610, value
    elseif value_type == "number" then
        first, second = 65662990, 1168058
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

local function mark_failure(state)
    state.failure = (state.failure * 48271 + state.primary * 131 + state.group * 7919 + state.digest_first % 1000003 + 104729) % 2147483647
    state.primary = (state.primary + state.failure * 193 + 40503) % 1000003
    state.group = (state.group + state.failure * 313 + 65537) % 1000003
    state.digest_first = (state.digest_first + state.failure * 17 + 131071) % 2147483647
    state.digest_second = (state.digest_second + state.failure * 31 + 524287) % 2147483647
    state.digest_third = (state.digest_third + state.failure * 73 + 8191) % 2147483647
    state.secondary = (state.secondary + state.failure * 97 + 257) % 1000033
end

local function record(state, kind, value, tag)
    local first, second, third = state.digest_first, state.digest_second, state.digest_third
    state.digest_first = (first * 48271 + second * 131 + value * 17 + state.primary * 257 + state.group * 7919 + kind * 40503 + tag) % 2147483647
    state.digest_second = (second * 65599 + third * 193 + value * 31 + state.secondary * 313 + state.group * 17 + kind * 104729 + tag * 73) % 2147483647
    state.digest_third = (third * 31337 + first * 97 + value * 257 + state.primary * 19 + state.secondary * 23 + kind * 65537 + tag * 131) % 2147483647
end

local function make_state()
    return {
        primary = 742289,
        secondary = 685949,
        group = 957125,
        digest_first = 1359733666,
        digest_second = 1599327857,
        digest_third = 136411156,
        failure = 0,
        aggregate = 443703,
        total_count = 0,
        group_counts = {0, 0, 0, 0},
        group_digests = {828041181, 675492889, 522944597, 370396305},
    }
end

local function record_group(state, group_index, value, tag)
    state.group_counts[group_index] += 1
    state.total_count += 1
    state.group_digests[group_index] = (state.group_digests[group_index] * (48271 + group_index * 2) + value * (257 + group_index * 16) + tag * 7919 + state.group_counts[group_index] * 104729 + group_index * 65537 + state.total_count * 131071) % 2147483647
end

local function verify_value(state, group_index, value, expected, tag, hashed)
    if hashed == 1 then
        local actual = fingerprint_hash(value)
        record_group(state, group_index, (actual % 2147483647 + math.floor(actual / 2147483647) * 193) % 2147483647, tag)
        if actual ~= expected then
            mark_failure(state)
        end
    else
        record_group(state, group_index, value == expected and 1 or 0, tag)
        if value ~= expected then
            mark_failure(state)
        end
    end
    state.group = (state.group * 65599 + tag * 97 + state.primary * 17 + state.secondary * 31) % 1000003
    record(state, 1, state.group, tag)
    return value
end

local function udim_fingerprint(state, group_index, value, offset_a, scale_numerator, scale_divisor, offset_y, tag)
    local dimension = UDim2.new(0, (value + offset_a) % 997, scale_numerator / scale_divisor, offset_y)
    local fingerprint = dimension.X.Offset + dimension.Y.Scale * scale_divisor + dimension.Y.Offset
    record_group(state, group_index, fingerprint, tag)
    state.primary = (state.primary * 131 + fingerprint + tag) % 1000003
    state.secondary = (state.secondary * 257 + fingerprint * 73 + state.primary + tag) % 1000033
    record(state, 2, fingerprint, tag)
end

local function finish_probe(state, constant, tag)
    state.group = (state.group * 65599 + state.primary * 17 + state.secondary * 31 + constant) % 1000003
    record(state, 3, state.group, tag)
end

local function update_aggregate(state, constant, tag)
    state.aggregate = (state.aggregate * 131 + state.secondary * 73 + state.group * 17 + state.primary * 31 + (state.digest_second % 1000003) * 193 + (state.digest_first % 1000003) * 97 + constant) % 1000003
    record(state, 6, state.aggregate, tag)
end

local function enum_faces_buffer_probe(state)
    local group_index = 1
    local plastic = Enum.Material.Plastic
    local material_enum = plastic.EnumType
    verify_value(state, group_index, typeof(plastic), 2349533126619114, 1251, 1)
    verify_value(state, group_index, plastic.Name, 3561790734745154, 2035, 1)
    verify_value(state, group_index, plastic.Value, 3085485547011143, 3913, 1)
    verify_value(state, group_index, material_enum:FromName(plastic.Name), plastic, 4254, 0)
    verify_value(state, group_index, material_enum:FromValue(plastic.Value), plastic, 6326, 0)
    udim_fingerprint(state, group_index, plastic.Value + #plastic.Name, 3960, 16, 32, 67, 2122)
    finish_probe(state, 739140, 7620)
    local faces = Faces.new(Enum.NormalId.Right, Enum.NormalId.Back)
    verify_value(state, group_index, typeof(faces), 1988502713897095, 1133, 1)
    verify_value(state, group_index, faces.Right, true, 4546, 0)
    verify_value(state, group_index, faces.Back, true, 5306, 0)
    verify_value(state, group_index, faces.Bottom, false, 1686, 0)
    udim_fingerprint(state, group_index, (faces.Right and 13 or 0) + (faces.Back and 17 or 0) + (faces.Bottom and 0 or 19), 8047, 6, 16, 179, 2837)
    finish_probe(state, 712077, 7341)
    local data = buffer.fromstring("1AzEZ5x7")
    verify_value(state, group_index, typeof(data), 782601021346597, 315, 1)
    verify_value(state, group_index, buffer.len(data), 2955825133746279, 4840, 1)
    udim_fingerprint(state, group_index, buffer.len(data), 4956, 1, 8, 246, 4926)
    verify_value(state, group_index, buffer.readu8(data, 5), 1177960059529569, 2833, 1)
    udim_fingerprint(state, group_index, buffer.readu8(data, 5), 7764, 7, 16, 24, 8045)
    verify_value(state, group_index, buffer.readu8(data, 0), 1173558187551076, 6112, 1)
    udim_fingerprint(state, group_index, buffer.readu8(data, 0), 1114, 11, 16, 4, 7497)
    finish_probe(state, 310109, 3197)
end

local function vector_task_players_probe(state)
    local group_index = 2
    local vector = Vector2.new(361, 401)
    verify_value(state, group_index, typeof(vector), 1016173212617005, 4662, 1)
    verify_value(state, group_index, vector.X, 3644307703151694, 2034, 1)
    verify_value(state, group_index, vector.Y, 4172314272414789, 1555, 1)
    udim_fingerprint(state, group_index, vector.X + vector.Y, 553, 4, 8, 169, 1597)
    finish_probe(state, 429904, 4432)
    verify_value(state, group_index, type(spawn), 3785364564318266, 5950, 1)
    verify_value(state, group_index, type(task), 1997373459504915, 2011, 1)
    verify_value(state, group_index, type(task.defer), 3785364564318266, 621, 1)
    verify_value(state, group_index, type(task.delay), 3785364564318266, 4843, 1)
    verify_value(state, group_index, type(task.spawn), 3785364564318266, 1866, 1)
    verify_value(state, group_index, type(task.wait), 3785364564318266, 3545, 1)
    udim_fingerprint(state, group_index, #type(spawn) + #type(task.defer) + #type(task.wait), 7128, 11, 16, 193, 4000)
    finish_probe(state, 653101, 6733)
    local players = game:FindService("Players")
    verify_value(state, group_index, players, game:GetService("Players"), 3608, 0)
    verify_value(state, group_index, typeof(players), 3553805510022315, 5464, 1)
    verify_value(state, group_index, players.ClassName, 3346255405530760, 5767, 1)
    udim_fingerprint(state, group_index, #players.ClassName, 396, 3, 8, 67, 3072)
    finish_probe(state, 452699, 4667)
    update_aggregate(state, 771217, 4667)
end

local function query_descendants_fingerprint(parent)
    local model = Instance.new("Model", parent)
    model:AddTag("T567100")
    local part = Instance.new("Part", model)
    part:SetAttribute("A733685", 326)
    part.Anchored = true
    local fingerprint = 0
    local matches = parent:QueryDescendants("Model.T567100:has(> BasePart[$A733685 = 326])")
    if #matches == 1 and matches[1] == model and part:IsDescendantOf(parent) and parent:IsAncestorOf(part) then
        fingerprint += 35
    end
    part:SetAttribute("A733685", 327)
    if #parent:QueryDescendants("Model.T567100:has(> BasePart[$A733685 = 326])") == 0 then
        fingerprint += 51
    end
    part:SetAttribute("A733685", 326)
    local clone = model:Clone()
    clone.Parent = parent
    matches = parent:QueryDescendants("Model.T567100:has(> BasePart[$A733685 = 326])")
    if #matches == 2 and table.find(matches, clone) and table.find(matches, model) and clone:HasTag("T567100") then
        fingerprint += 14
    end
    clone:Destroy()
    matches = parent:QueryDescendants("Model > BasePart:not([Anchored = false])")
    if #matches == 1 and matches[1] == part then
        fingerprint += 54
    end
    local label = Instance.new("TextLabel", parent)
    local before = label:IsPropertyModified("Rotation")
    label.Rotation = 28
    local after = label:IsPropertyModified("Rotation")
    label:ResetPropertyToDefault("Rotation")
    if not before and after and not label:IsPropertyModified("Rotation") and label.Rotation == 0 then
        fingerprint += 63
    end
    return fingerprint
end

local function instance_defaults_unpack_probe(state)
    local group_index = 3
    local parent = Instance.new("Folder")
    local ok, fingerprint = pcall(function()
        return query_descendants_fingerprint(parent)
    end)
    parent:Destroy()
    verify_value(state, group_index, ok, true, 5105, 0)
    verify_value(state, group_index, fingerprint, 3067876515593276, 7198, 1)
    udim_fingerprint(state, group_index, ok and fingerprint or 0, 101, 4, 8, 242, 3256)
    finish_probe(state, 530202, 5466)
    local part = Instance.new("Part")
    local folder = Instance.new("Folder")
    verify_value(state, group_index, part.ClassName, 2499749501415759, 7131, 1)
    verify_value(state, group_index, folder.ClassName, 2787707426748219, 3162, 1)
    verify_value(state, group_index, part.Name, 2499749501415759, 3002, 1)
    verify_value(state, group_index, folder.Name, 2787707426748219, 6569, 1)
    verify_value(state, group_index, part.Parent, nil, 442, 0)
    local invalid_class_ok = pcall(function()
        return Instance.new("Ok2uehYpjBduLt2Sqv4e")
    end)
    local lower_class_ok = pcall(function()
        return Instance.new("part")
    end)
    verify_value(state, group_index, invalid_class_ok, false, 5557, 0)
    verify_value(state, group_index, lower_class_ok, false, 472, 0)
    udim_fingerprint(state, group_index, (invalid_class_ok and 0 or 13) + (lower_class_ok and 0 or 17) + #part.Name + #folder.Name, 3281, 12, 16, 148, 6514)
    part:Destroy()
    folder:Destroy()
    finish_probe(state, 595677, 6141)
    local first, second, third = (table.unpack or unpack)({61, 50, 57})
    verify_value(state, group_index, type(table.unpack or unpack), 3785364564318266, 2188, 1)
    verify_value(state, group_index, first, 1182362199943522, 5854, 1)
    verify_value(state, group_index, second, 1177959858202974, 4891, 1)
    verify_value(state, group_index, third, 1177960327965029, 3496, 1)
    udim_fingerprint(state, group_index, first + second + third, 5123, 3, 32, 29, 503)
    finish_probe(state, 679582, 7006)
end

local function protected_call_hierarchy_probe(state)
    local group_index = 4
    local marker = false
    local protected_ok = pcall(function()
        marker = true
    end)
    local error_ok, error_message = pcall(function()
        error("CIsgUnU2qeKoP", 0)
    end)
    verify_value(state, group_index, protected_ok, true, 4172, 0)
    verify_value(state, group_index, marker, true, 591, 0)
    verify_value(state, group_index, error_ok, false, 1226, 0)
    verify_value(state, group_index, error_message, 1982213941180205, 7059, 1)
    local proxy = newproxy(false)
    local proxy_ok, error_object = pcall(function()
        error({Inner = proxy}, 0)
    end)
    verify_value(state, group_index, proxy_ok, false, 6473, 0)
    verify_value(state, group_index, type(error_object), 1997373459504915, 3002, 1)
    verify_value(state, group_index, error_object.Inner, proxy, 7942, 0)
    udim_fingerprint(state, group_index, (protected_ok and 5 or 0) + (marker and 7 or 0) + (error_ok and 0 or 11) + #error_message + (proxy_ok and 0 or 19) + #type(error_object), 4826, 11, 32, 32, 4950)
    finish_probe(state, 150156, 1548)
    local model = Instance.new("Model")
    local folder = Instance.new("Folder")
    folder.Parent = model
    local children = model:GetChildren()
    local by_name = model:FindFirstChild("Folder")
    local by_class = model:FindFirstChildOfClass("Folder")
    local by_type = model:FindFirstChildWhichIsA("Instance")
    verify_value(state, group_index, rawequal(children[1], folder), true, 4145, 0)
    verify_value(state, group_index, rawequal(by_name, folder), true, 2883, 0)
    verify_value(state, group_index, rawequal(by_class, folder), true, 7929, 0)
    verify_value(state, group_index, rawequal(by_type, folder), true, 4440, 0)
    verify_value(state, group_index, folder.Parent, model, 3935, 0)
    udim_fingerprint(state, group_index, #children + (by_name == folder and 7 or 0) + (by_class == folder and 11 or 0), 6324, 14, 16, 129, 1710)
    model:Destroy()
    verify_value(state, group_index, folder.Parent, nil, 5914, 0)
    finish_probe(state, 190799, 1967)
    update_aggregate(state, 116912, 1967)
end

local function run_probes()
    local state = make_state()
    enum_faces_buffer_probe(state)
    vector_task_players_probe(state)
    instance_defaults_unpack_probe(state)
    protected_call_hierarchy_probe(state)
    return state
end

return {
    fingerprint_hash = fingerprint_hash,
    make_state = make_state,
    mark_failure = mark_failure,
    record = record,
    record_group = record_group,
    verify_value = verify_value,
    udim_fingerprint = udim_fingerprint,
    query_descendants_fingerprint = query_descendants_fingerprint,
    enum_faces_buffer_probe = enum_faces_buffer_probe,
    vector_task_players_probe = vector_task_players_probe,
    instance_defaults_unpack_probe = instance_defaults_unpack_probe,
    protected_call_hierarchy_probe = protected_call_hierarchy_probe,
    run_probes = run_probes,
}
