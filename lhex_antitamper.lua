local function check_roblox_geometry()
    if NumberRange == nil or Vector3 == nil or Rect == nil or CFrame == nil or Ray == nil then
        return nil
    end

    local range_ok, number_range = pcall(NumberRange.new, -11, 39)
    local first_vector_ok, first_vector = pcall(Vector3.new, -5, 4, -3)
    local second_vector_ok, second_vector = pcall(Vector3.new, 2, -6, 7)
    local third_vector_ok, third_vector = pcall(Vector3.new, 7, -3, 9)
    local rect_ok, rectangle = pcall(Rect.new, -8, 12, 14, 19)
    local frame_ok, coordinate_frame = pcall(CFrame.new, 5, -7, 11)
    local point_ok, local_point = pcall(Vector3.new, 2, 3, -4)
    local origin_ok, ray_origin = pcall(Vector3.new, -2, 5, -9)
    local direction_ok, ray_direction = pcall(Vector3.new, 6, -1, 4)

    if not (range_ok and first_vector_ok and second_vector_ok and third_vector_ok and rect_ok and frame_ok and point_ok and origin_ok and direction_ok) then
        return false
    end

    local cross_ok, cross_product = pcall(first_vector.Cross, first_vector, second_vector)
    local dot_ok, dot_product = pcall(first_vector.Dot, first_vector, third_vector)
    local world_point_ok, world_point = pcall(coordinate_frame.PointToWorldSpace, coordinate_frame, local_point)
    local ray_ok, ray = pcall(Ray.new, ray_origin, ray_direction)

    if not (cross_ok and dot_ok and world_point_ok and ray_ok) then
        return false
    end

    return number_range.Min == -11
        and number_range.Max == 39
        and cross_product.X == 10
        and cross_product.Y == 29
        and cross_product.Z == 22
        and dot_product == -74
        and rectangle.Min.X == -8
        and rectangle.Max.Y == 19
        and world_point.X == 7
        and world_point.Y == -4
        and world_point.Z == 7
        and ray.Origin.X == -2
        and ray.Direction.Z == 4
end


local function mix_fingerprint(state, observation, coefficients)
    for index = 1, 5 do
        local row = coefficients[index]
        state[index] = (state[index] * row[1] + observation * row[2] + row[3]) % 2092620667
    end
end

local function check_roblox_environment()
    local first_number, second_number, increment = 42, 307, 35
    local probe_string = "NQ0GH4YP"
    local failed = false
    local state = {37444760, 1817881248, 1296445069, 1453805510, 251767070}

    local first_byte, second_byte, third_byte, fourth_byte = string.byte(probe_string, 1, 4)
    local string_identity_ok = type(probe_string) == "string" and #probe_string == 8 and rawequal(probe_string, probe_string)
    if not string_identity_ok then
        first_byte = (first_byte or 0) + 17
        failed = true
    end
    local string_mix = first_byte * 4093 + second_byte * 4091 + third_byte * 4073 + fourth_byte * 4051
    mix_fingerprint(state, string_mix, {
        {409, 3964, 340346},
        {1258, 1860, 581346},
        {1013, 2388, 646038},
        {1553, 1885, 624018},
        {3306, 2448, 912786},
    })

    local indexed_table = setmetatable({[first_number] = second_number}, {
        __index = {[first_number + 1] = second_number + increment},
    })
    local direct_value = indexed_table[first_number]
    local inherited_value = indexed_table[first_number + 1]
    local raw_value = rawget(indexed_table, first_number + 1)
    local metatable_ok = rawequal(direct_value, second_number) and rawequal(inherited_value, second_number + increment) and raw_value == nil
    if not metatable_ok then
        failed = true
        direct_value = 0
    end
    local metatable_mix = first_number * 4093 + direct_value * 4091 + inherited_value * 4073 + 17
    mix_fingerprint(state, metatable_mix, {
        {407, 569, 556013},
        {587, 510, 662246},
        {4072, 3142, 511536},
        {3949, 1259, 329225},
        {1428, 2030, 588458},
    })

    local char_first, char_second, char_third, char_fourth = string.byte(string.char(65, 97, 9, increment), 1, 4)
    local math_ok = math.floor(3.9) == 3 and math.abs(-17) == 17 and math.max(first_number, second_number) == second_number
    if not math_ok then
        failed = true
        char_first = 0
    end
    local math_mix = char_first * 257 + char_second * 263 + char_third * 269 + char_fourth * 271
    mix_fingerprint(state, math_mix, {
        {1276, 1812, 255265},
        {661, 1251, 227501},
        {1346, 984, 899838},
        {1547, 2243, 61906},
        {3234, 624, 301827},
    })

    local rolling_value = (first_number * 131 + second_number) % 65536
    local rolling_sum = 0
    local decimal_values = {}
    for index = 1, 4 do
        rolling_value = (rolling_value * 73 + 41 + index * increment) % 65536
        rolling_sum = rolling_sum + rolling_value * (250 + index * 7)
        decimal_values[index] = tostring(rolling_value)
    end
    local concat_ok = #decimal_values == 4 and type(table.concat(decimal_values, ",")) == "string"
    if not concat_ok then
        failed = true
        rolling_sum = 0
    end
    mix_fingerprint(state, rolling_sum, {
        {1745, 1597, 271593},
        {2489, 1749, 241110},
        {1029, 1388, 275889},
        {2371, 785, 504676},
        {1444, 3290, 721484},
    })

    local rawget_ok = pcall(rawget, {}, 1)
    local error_ok = pcall(error, probe_string)
    local protected_call_count = 0
    if rawget_ok == true then
        protected_call_count = protected_call_count + 1
    end
    if error_ok == false then
        protected_call_count = protected_call_count + 1
    end

    local verification_count = protected_call_count + 2
    local geometry_ok = check_roblox_geometry()
    if geometry_ok == false then
        failed = true
        verification_count = 0
    end
    local verification_mix = verification_count * 4093 + (first_number + second_number) * 4091 + string.byte(probe_string, 8) * 4073
    mix_fingerprint(state, verification_mix, {
        {3167, 2270, 401083},
        {2749, 2292, 1023024},
        {3415, 2014, 208839},
        {3240, 2544, 300914},
        {2053, 3437, 1017122},
    })

    local passed = not failed and state[1] == 218745508 and state[2] == 360524147 and state[4] == 813319531 and state[5] == 699922013
    return {
        passed = passed,
        geometry_checked = geometry_ok ~= nil,
        geometry_ok = geometry_ok,
        string_identity_ok = string_identity_ok,
        metatable_ok = metatable_ok,
        math_ok = math_ok,
        concat_ok = concat_ok,
        protected_call_count = protected_call_count,
        fingerprint = state,
    }
end

return {
    check_roblox_geometry = check_roblox_geometry,
    check_roblox_environment = check_roblox_environment,
}
