local failure_token = {}
local modulus = 4294967296

local function bool_to_number(value)
    if value == true then
        return 1
    elseif value == false then
        return 0
    end
end

local function round_scaled(value, scale)
    return math.floor(value * scale + 0.5)
end

local function quantize(value, scale)
    return math.floor(value * (scale or 1024) + 0.5)
end

local function string_fingerprint(value)
    local hash = 2166136261
    for index = 1, #value do
        hash = bit32.bxor(hash, string.byte(value, index))
        local low = hash % 65536
        local high = (hash - low) / 65536
        hash = (low * 403 + (high * 403 + low * 256) * 65536) % modulus
    end
    return hash
end

local function fold_integer(accumulator, value)
    if type(value) ~= "number" or value % 1 ~= 0 then
        error(failure_token, 0)
    end
    return (accumulator * 65521 + value % modulus) % modulus
end

local function fold_range(values, start_index, count, accumulator)
    for index = start_index, start_index + count - 1 do
        accumulator = fold_integer(accumulator, values[index])
    end
    return accumulator
end

local function pack_fingerprint(...)
    local values = table.pack(...)
    return fold_range(values, 1, values.n, 0)
end

local function write_vector3(output, index, value, scale)
    output[index] = quantize(value.X, scale)
    output[index + 1] = quantize(value.Y, scale)
    output[index + 2] = quantize(value.Z, scale)
end

local function write_vector_components(output, index, value, type_name, scale)
    if type_name == "Vector3" then
        write_vector3(output, index, value, scale)
    else
        output[index] = quantize(value.X, scale)
        output[index + 1] = quantize(value.Y, scale)
    end
end

local function fold_vector(accumulator, value, type_name)
    local values = {}
    write_vector_components(values, 1, value, type_name, 8)
    return fold_range(values, 1, type_name == "Vector3" and 3 or 2, accumulator)
end

local function probe_vector_methods(first, second, type_name, epsilon, output, index)
    local accumulator = 0
    for _, method in ipairs({"Abs", "Ceil", "Floor", "Sign"}) do
        accumulator = fold_vector(accumulator, first[method](first), type_name)
    end
    output[index] = accumulator
    output[index + 1] = bool_to_number(first:FuzzyEq(second, epsilon))
    accumulator = fold_vector(0, first:Max(second), type_name)
    output[index + 2] = fold_vector(accumulator, first:Min(second), type_name)
end

local function probe_vector_products(first, second, type_name, alpha, output, dot_index, cross_index)
    output[dot_index] = quantize(first:Dot(second))
    local cross = first:Cross(second)
    if type_name == "Vector3" then
        write_vector_components(output, cross_index, cross, type_name, 256)
        cross_index += 3
    else
        output[cross_index] = quantize(cross, 256)
        cross_index += 1
    end
    output[cross_index] = quantize(first:Angle(second), 4096)
    write_vector_components(output, cross_index + 1, first:Lerp(second, alpha), type_name, 256)
end

local function write_cframe(output, index, value, scale)
    write_vector3(output, index, value.Position, scale)
    write_vector3(output, index + 3, value.LookVector, scale)
    write_vector3(output, index + 6, value.UpVector, scale)
end

local function fold_cframe_basis(combine, accumulator, value)
    local look = value.LookVector
    local up = value.UpVector
    local right = value.RightVector
    return combine(accumulator,
        quantize(look.X, 512), quantize(look.Y, 512), quantize(look.Z, 512),
        quantize(up.X, 512), quantize(up.Y, 512), quantize(up.Z, 512),
        quantize(right.X, 512), quantize(right.Y, 512), quantize(right.Z, 512))
end

local function expected_cframe_angle(first_angle, second_angle)
    return 2 * math.acos(math.cos(first_angle / 2) * math.cos(second_angle / 2))
end

local function probe_clock()
    local current = tick()
    return 0 < current and math.abs(current - os.time()) < 86400
end

local function with_instance(class_name, callback)
    local instance = Instance.new(class_name)
    local success, result = pcall(callback, instance)
    instance:Destroy()
    if not success then
        error(result, 0)
    end
    return result
end

local function probe_invalid_destroy(instance, rgb, argument, output)
    local destroy = instance.Destroy
    local color = Color3.new(rgb[1], rgb[2], rgb[3])
    local success = pcall(destroy, color, argument)
    output[1] = bool_to_number(success)
end

local function probe_folder(parent, name, attribute_value, output)
    local child = Instance.new("Folder", parent)
    child.Name = name
    output[2] = bool_to_number(parent:FindFirstChild(name) == child)
    output[3] = bool_to_number(parent:WaitForChild(name) == child)
    child:SetAttribute(name, attribute_value)
    output[4] = child:GetAttribute(name)
    child:SetAttribute(name, nil)
    output[5] = bool_to_number(child:GetAttribute(name) == nil)
    child:Destroy()
    local success = pcall(function()
        child.Parent = parent
    end)
    output[6] = bool_to_number(success)
end

local function probe_instance_lifecycle(string_hash, name, rgb, attribute_value, output)
    local service = game:GetService("HttpService")
    output[7] = string_hash(service.ClassName)
    output[8] = bool_to_number(service == game:GetService("HttpService"))
    with_instance("Folder", function(folder)
        probe_invalid_destroy(folder, rgb, attribute_value, output)
    end)
    with_instance("Folder", function(folder)
        probe_folder(folder, name, attribute_value, output)
    end)
end

local function probe_signals(string_hash, output)
    output[9] = string_hash(typeof(game.Destroying))
    local connection = game.AttributeChanged:Connect(function() end)
    output[1] = bool_to_number(connection.Connected)
    connection:Disconnect()
    output[2] = bool_to_number(connection.Connected)
    with_instance("BindableEvent", function(event)
        local thread = coroutine.create(function()
            return event.Event:Wait()
        end)
        local success, result = coroutine.resume(thread)
        output[3] = bool_to_number(success)
        output[4] = bool_to_number(result == nil)
        output[5] = bool_to_number(coroutine.status(thread) == "suspended")
        local close_success, close_result = pcall(coroutine.close, thread)
        output[6] = bool_to_number(close_success)
        output[7] = bool_to_number(close_result)
        output[8] = bool_to_number(coroutine.status(thread) == "dead")
    end)
end

local function probe_task_scheduling(attribute_name, defer_argument, delay_argument, attribute_value)
    if not coroutine.isyieldable() then
        return true
    end
    return with_instance("Folder", function(folder)
        local attribute_count = 0
        local deferred_value, delayed_value
        local cancelled_callback_ran = false
        local deferred_thread, delayed_thread, cancelled_thread
        local connection = folder.AttributeChanged:Connect(function(name)
            if name == attribute_name then
                attribute_count += 1
            end
        end)
        local _, result = pcall(function()
            folder:SetAttribute(attribute_name, attribute_value)
            deferred_thread = task.defer(function(value)
                deferred_value = value
            end, defer_argument)
            delayed_thread = task.delay(0, function(value)
                delayed_value = value
            end, delay_argument)
            cancelled_thread = task.delay(0, function()
                cancelled_callback_ran = true
            end)
            if deferred_value ~= nil or delayed_value ~= nil or cancelled_callback_ran then
                return false
            end
            if select("#", task.cancel(cancelled_thread)) ~= 0 or coroutine.status(cancelled_thread) ~= "dead" then
                return false
            end
            for _ = 1, 6 do
                local elapsed = task.wait(0)
                if not (0 <= elapsed and elapsed < math.huge) then
                    return false
                end
                if attribute_count > 0 and deferred_value ~= nil and delayed_value ~= nil then
                    break
                end
            end
            return attribute_count == 1 and deferred_value == defer_argument and delayed_value == delay_argument and not cancelled_callback_ran
        end)
        connection:Disconnect()
        for _, thread in pairs({deferred_thread, delayed_thread, cancelled_thread}) do
            pcall(task.cancel, thread)
        end
        return result
    end)
end

local function probe_geometry(string_hash, udim, udim2, lerp_args, int16_args, geometry_args, interpolation_name, user_id, output)
    local geometry = geometry_args
    local rect = Rect.new(Vector2.new(geometry[1], geometry[2]), Vector2.new(geometry[3], geometry[4]))
    local rect_min, rect_max = rect.Min, rect.Max
    local region = Region3.new(Vector3.new(geometry[5], geometry[6], geometry[7]), Vector3.new(geometry[8], geometry[9], geometry[10]))
    local region_size, region_position = region.Size, region.CFrame.Position
    local first = UDim2.new(lerp_args[1], lerp_args[2], lerp_args[3], lerp_args[4])
    local second = UDim2.new(lerp_args[5], lerp_args[6], lerp_args[7], lerp_args[8])
    local lerped = first:Lerp(second, lerp_args[9])
    output[1] = round_scaled(lerped.X.Scale, 16777216)
    output[2] = lerped.X.Offset
    output[3] = round_scaled(lerped.Y.Scale, 16777216)
    output[4] = lerped.Y.Offset
    local int_vector = Vector2int16.new(int16_args[1], int16_args[2]) + Vector2int16.new(int16_args[3], int16_args[4])
    local int_region = Region3int16.new(Vector3int16.new(geometry[11], geometry[12], geometry[13]), Vector3int16.new(geometry[14], geometry[15], geometry[16]))
    local int_min, int_max = int_region.Min, int_region.Max
    local key = ValueCurveKey.new(geometry[17], geometry[18], Enum.KeyInterpolationMode[interpolation_name])
    local user = User.fromId(user_id)
    local other = User.fromString(user:ToString())
    output[6] = string_hash(typeof(user))
    output[7] = bool_to_number(other.Id == user.Id and other.DomainType == user.DomainType and other.DomainId == user.DomainId)
    output[8] = bool_to_number(other == user)
    output[5] = pack_fingerprint(
        round_scaled(udim.Scale, 16777216), udim.Offset,
        round_scaled(udim2.X.Scale, 16777216), udim2.X.Offset,
        round_scaled(udim2.Y.Scale, 16777216), udim2.Y.Offset,
        round_scaled(rect_min.X, 1024), round_scaled(rect_min.Y, 1024),
        round_scaled(rect_max.X, 1024), round_scaled(rect_max.Y, 1024),
        round_scaled(rect.Width, 1024), round_scaled(rect.Height, 1024),
        round_scaled(region_size.X, 1024), round_scaled(region_size.Y, 1024), round_scaled(region_size.Z, 1024),
        round_scaled(region_position.X, 1024), round_scaled(region_position.Y, 1024), round_scaled(region_position.Z, 1024),
        int_vector.X, int_vector.Y,
        int_min.X, int_min.Y, int_min.Z, int_max.X, int_max.Y, int_max.Z,
        round_scaled(key.Time, 1024), round_scaled(key.Value, 1024), string_hash(key.Interpolation.Name),
        other.Id % modulus, math.floor(other.Id / modulus))
end

local function probe_buffer_operations(string_hash, byte_value, word_value, text_value, float_value, xor_first, xor_second, and_first, and_second, output)
    local data = buffer.create(8)
    buffer.writeu8(data, 1, byte_value)
    buffer.writeu32(data, 3, word_value)
    output[2] = buffer.readu8(data, 1)
    output[3] = buffer.readu32(data, 3)
    buffer.copy(data, 2, buffer.fromstring(text_value))
    output[4] = string_hash(buffer.readstring(data, 2, #text_value))
    output[5] = bit32.bxor(xor_first, xor_second)
    output[6] = bit32.band(and_first, and_second)
    buffer.writef32(data, 4, float_value)
    output[7] = buffer.readu32(data, 4)
    local packed = string.pack("<f", float_value)
    output[24] = string.unpack("<I4", packed)
    output[25] = string.unpack("<f", packed) * 8
end

local function verify_range(value, minimum, maximum)
    if type(value) ~= "number" or not (minimum <= value and value <= maximum) then
        error(failure_token, 0)
    end
end

local function little_endian_hex(value, count)
    local result = ""
    for _ = 1, count do
        result ..= string.format("%02x", value % 256)
        value = math.floor(value / 256)
    end
    return result
end

local function verify_packed_word(value, packed)
    if #packed ~= 4 then
        error(failure_token, 0)
    end
    if little_endian_hex(value, 4) ~= string.format("%02x%02x%02x%02x", string.byte(packed, 1, 4)) then
        error(failure_token, 0)
    end
end

local function next_integer(random, minimum, maximum, check_pack)
    local value = random:NextInteger(minimum, maximum)
    verify_range(value, minimum, maximum)
    if check_pack then
        verify_packed_word(value, string.pack("<I4", value))
    end
    return value
end

local function next_number(random, unused, data)
    local value = random:NextNumber()
    verify_range(value, 0, 1)
    if data then
        buffer.writef32(data, 0, value)
        verify_packed_word(buffer.readu32(data, 0), string.pack("<f", value))
    end
    return round_scaled(value, 16777216)
end

local function curve_bindings()
    local tween_service = game:GetService("TweenService")
    return {
        make = Instance.new,
        key = FloatCurveKey.new,
        cubic = Enum.KeyInterpolationMode.Cubic,
        linear = Enum.KeyInterpolationMode.Linear,
        vector = Vector3.new,
        tween = tween_service,
        damp = tween_service.SmoothDamp,
        rotation_key = RotationCurveKey.new,
        angles = CFrame.Angles,
        ease = tween_service.GetValue,
        sine = Enum.EasingStyle.Sine,
        quint = Enum.EasingStyle.Quint,
        ease_in = Enum.EasingDirection.In,
        ease_out = Enum.EasingDirection.Out,
    }
end

local function curve_round(value, bias)
    return math.floor(value * 32 + bias)
end

local curve_biases = {
    32, 16, 46, 32, 16, 17, 16, 16, 32, 16, 16, 24, 24, 16, 37, 16,
    32, 16, 48, 20, 16, 21, 16, 44, 32, 16, 16, 48, 16, 16, 22, 32,
}

local function probe_cubic_curve(api, curve, row, column, input_value, bias)
    local key_data = {
        {-3671, 3187177, -2052607, 3169321},
        {-1951, -2906873, 1393183, -2170081},
        {-179, 4214881, 2357309, 1516607},
        {2129, -3269077, -2780597, 1945103},
        {4783, 2173729, 1664701, -1347659},
    }
    local keys = {}
    for index = 1, #key_data do
        local data = key_data[index]
        local sign = index % 2 == 0 and 1 or -1
        local key = api.key(
            (data[1] + index * row * 19) / 256,
            (data[2] + sign * row * (199793 + index * 31039)) / 256,
            api.cubic)
        key.LeftTangent = (data[3] + row * (94183 - index * 21283)) / 256
        key.RightTangent = (data[4] - sign * row * (47111 + index * 13873)) / 256
        keys[index] = key
    end
    curve:SetKeys(keys)
    local initial = curve_round(curve:GetValueAtTime((-3449 + column * 1093 + row * 43) / 256), bias)
    local index = 2 + (initial + input_value) % 3
    local modified_keys = curve:GetKeys()
    local left, right = modified_keys[index], modified_keys[index + 1]
    left.RightTangent += (1533497 - column * 187613 + row * 99109) / 256
    right.LeftTangent -= (921317 + column * 52763 - row * 72269) / 256
    modified_keys[index], modified_keys[index + 1] = left, right
    curve:SetKeys(modified_keys)
    modified_keys = curve:GetKeys()
    left, right = modified_keys[index], modified_keys[index + 1]
    local sample_time = left.Time + (right.Time - left.Time) * ((initial % 139 + 53) / 256)
    local modified = curve_round(curve:GetValueAtTime(sample_time), bias)
    curve:SetKeys(keys)
    local restored = curve_round(curve:GetValueAtTime(sample_time), bias)
    return initial, pack_fingerprint(initial, index, #modified_keys,
        round_scaled(left.RightTangent, 256), round_scaled(right.LeftTangent, 256), modified, restored)
end

local function probe_linear_curve(api, curve, row, column, input_first, input_second, input_third)
    local _, cubic_hash = probe_cubic_curve(api, curve, row, column,
        input_second + math.floor(input_third / 32), curve_biases[row * 8 + column + 1] / 64)
    local first = input_first % 262144 - 131072
    local second = (input_second + math.floor(input_third / 7)) % 262144 - 131072
    local third = (math.floor(input_first / 13) + input_third) % 262144 - 131072
    local start_time = math.floor(input_second / 262144) - 7919
    curve:SetKeys({
        api.key(start_time, first / 64, api.linear),
        api.key(start_time + 1, second / 64, api.linear),
        api.key(start_time + 2, third / 64, api.linear),
    })
    local first_offset = ((cubic_hash + input_second % 523) % 29 + 2) / 32
    local first_sample = round_scaled(curve:GetValueAtTime(start_time + first_offset), 2048)
    local second_offset = ((first_sample + input_third + input_first % 149) % 29 + 2) / 32
    local second_sample = round_scaled(curve:GetValueAtTime(start_time + 1 + second_offset), 2048)
    return pack_fingerprint(cubic_hash, start_time, first_sample, second_sample)
end

local function probe_smooth_damp(api, row, column, bias)
    local current = api.vector(
        (778551119 - column * 58313089 + row * 21673691) / 256,
        (-1054319663 + column * 45289237 - row * 17367421) / 256,
        (472811947 + column * 23950801) / 256)
    local target = api.vector(
        (-635236393 + column * 7282729) / 256,
        (947110969 - column * 50237819) / 256,
        (-294977819 - row * 37081417 + column * 10562851) / 256)
    local velocity = api.vector(
        (191625881 + row * 20732599) / 256,
        (-298395563 + column * 26718581) / 256,
        (258761311 - column * 11947541 - row * 13378997) / 256)
    local position, new_velocity = api.damp(api.tween, current, target, velocity,
        (143 + (column * 61 + row * 47) % 89) / 256,
        (12353741 + column * 725037 - row * 215899) / 8,
        (27 + column * 13 + row * 7) / 1024)
    local first_y = curve_round(position.Y, bias)
    local first_velocity_z = curve_round(new_velocity.Z, bias)
    local branch = (first_y + first_velocity_z) % 3
    target = api.vector(
        (-725286299 + column * 17915359 + branch * 51222671) / 256,
        (898868573 - row * 33793753 - branch * 49296763) / 256,
        (-346324637 + branch * 59180689) / 256)
    local next_position, next_velocity = api.damp(api.tween, position, target, new_velocity,
        (367 - column * 17 + branch * 11) / 512,
        (8872931 + row * 505499 + branch * 634277) / 8,
        (31 + column * 11) / 1024)
    return pack_fingerprint(branch,
        curve_round(position.X, bias), first_y, curve_round(position.Z, bias),
        curve_round(new_velocity.X, bias), curve_round(new_velocity.Y, bias), first_velocity_z,
        curve_round(next_position.X, bias), curve_round(next_position.Y, bias), curve_round(next_position.Z, bias),
        curve_round(next_velocity.X, bias), curve_round(next_velocity.Y, bias), curve_round(next_velocity.Z, bias))
end

local function probe_rotation_curve(api, curve, row, column)
    local first_time = (-652831 + column * 15937 - row * 8563) / 256
    local second_time = (247153 - column * 21727 + row * 11447) / 256
    local third_time = (841953 + column * 11717 - row * 6581) / 256
    curve:InsertKey(api.rotation_key(first_time,
        api.angles(-2.672801 + column * 0.147219, 0.819037 - row * 0.174209, 1.714209), api.linear))
    curve:InsertKey(api.rotation_key(second_time,
        api.angles(1.328233 - row * 0.147727, -0.741873 - column * 0.137873, -2.137793), api.cubic))
    curve:InsertKey(api.rotation_key(third_time,
        api.angles(-1.783759 + row * 0.182305, 2.619883 - column * 0.149123, 0.794357 + row * 0.071987), api.cubic))
    local keys = curve:GetKeys()
    local alpha = (431 + (column * 479 + row * 317) % 2327) / 4096
    local odd = (column + row) % 2 == 1
    local easing = api.ease(api.tween, alpha, odd and api.sine or api.quint, odd and api.ease_in or api.ease_out)
    local sample_time = keys[1].Time + (keys[2].Time - keys[1].Time) * easing
    local first_hash = fold_cframe_basis(pack_fingerprint,
        pack_fingerprint(#keys, round_scaled(keys[1].Time, 256), round_scaled(keys[2].Time, 256),
            round_scaled(keys[3].Time, 256), round_scaled(easing, 65536)), curve:GetValueAtTime(sample_time))
    local offset = (first_hash % 149 + 41) / 256
    local old_key = keys[2]
    curve:RemoveKeyAtIndex(2)
    curve:InsertKey(api.rotation_key(old_key.Time,
        old_key.Value * api.angles(offset, -offset * 0.714187, 1.139823 - offset), old_key.Interpolation))
    keys = curve:GetKeys()
    sample_time = keys[2].Time + (keys[3].Time - keys[2].Time) * ((first_hash % 263 + 123) / 512)
    local second_hash = fold_cframe_basis(pack_fingerprint,
        pack_fingerprint(first_hash, #keys, round_scaled(keys[2].Time, 256)), keys[2].Value)
    return fold_cframe_basis(pack_fingerprint, second_hash, curve:GetValueAtTime(sample_time))
end

local cached_curve_api

local function probe_curve_sequence(first, second, third, fourth, fifth)
    if cached_curve_api == nil then
        cached_curve_api = curve_bindings()
    end
    local api = cached_curve_api
    local row = (first + fifth + math.floor(second / 32)) % 4
    local column = (third + second + math.floor(first / 19)) % 8
    local curve = api.make("FloatCurve")
    local success, linear_hash = pcall(probe_linear_curve, api, curve, row, column, third, fourth, fifth)
    curve:Destroy()
    if not success then
        error(linear_hash, 0)
    end
    column = (linear_hash + fourth + math.floor(second / 8192)) % 8
    local damp_hash = probe_smooth_damp(api, row, column, curve_biases[row * 8 + column + 1] / 64)
    column = (linear_hash + damp_hash + math.floor(fifth / 127) + third % 89) % 8
    curve = api.make("RotationCurve")
    local rotation_success, rotation_hash = pcall(probe_rotation_curve, api, curve, row, column)
    curve:Destroy()
    if not rotation_success then
        error(rotation_hash, 0)
    end
    return linear_hash, damp_hash, rotation_hash
end

local function probe_enum_vectors(vector3_value, vector2_value, offsets, product_args, axis_name, normal_name, output)
    local axis = Enum.Axis[axis_name]
    write_vector_components(output, 8, Vector3.FromAxis(axis), "Vector3")
    local fingerprint = bool_to_number(Enum.Axis:FromName(axis.Name) == axis)
    fingerprint += 2 * bool_to_number(Enum.Axis:FromValue(axis.Value) == axis)
    local normal = Enum.NormalId[normal_name]
    write_vector_components(output, 11, Vector3.FromNormalId(normal), "Vector3")
    fingerprint += 4 * bool_to_number(#Enum.NormalId:GetEnumItems() >= 6 and normal.EnumType == Enum.NormalId)
    fingerprint += 8 * bool_to_number(Enum.NormalId:FromName(normal.Name) == normal and Enum.NormalId:FromValue(normal.Value) == normal)
    output[31] = fingerprint
    local first_vector2 = Vector2.new(-vector2_value.X + offsets[1], vector2_value.Y - offsets[2])
    local first_vector3 = Vector3.new(-vector3_value.X + offsets[3], vector3_value.Y - offsets[4], -vector3_value.Z + offsets[5])
    probe_vector_methods(first_vector2, Vector2.new(offsets[6], offsets[7]), "Vector2", offsets[11], output, 14)
    probe_vector_methods(first_vector3, Vector3.new(offsets[8], offsets[9], offsets[10]), "Vector3", offsets[11], output, 17)
    probe_vector_products(Vector3.new(product_args[1], product_args[2], product_args[3]),
        Vector3.new(product_args[4], product_args[5], product_args[6]), "Vector3", product_args[7], output, 4, 20)
    probe_vector_products(Vector2.new(product_args[8], product_args[9]),
        Vector2.new(product_args[10], product_args[11]), "Vector2", product_args[12], output, 5, 27)
end

local function write_cframe_scaled(output, index, value, position_scale, rotation_scale)
    write_vector3(output, index, value.Position, position_scale)
    write_vector3(output, index + 3, value.LookVector, rotation_scale)
    write_vector3(output, index + 6, value.UpVector, rotation_scale)
end

local function fold_cframe_components(accumulator, value, position_scale)
    local components = {}
    write_cframe_scaled(components, 1, value, position_scale, 256)
    return fold_range(components, 1, 9, accumulator)
end

local function write_cframe_component_hashes(output, index, value)
    local components = {}
    write_cframe_scaled(components, 1, value, 64, nil)
    for component = 0, 2 do
        output[index + component] = fold_range(components, component * 3 + 1, 3, 0)
    end
end

local function probe_cframe_sequence(arguments, output, api)
    local cframe = api and api.cframe or CFrame
    local vector3 = api and api.vector3 or Vector3
    local rotation_order = api and api.rotation_order or Enum.RotationOrder
    local type_of = api and api.type_of or typeof
    local axis_x = vector3.new(1, 0, 0)
    local axis_y = vector3.new(0, 1, 0)
    local axis_z = vector3.new(0, 0, 1)
    local orders = {rotation_order.XZY, rotation_order.YZX, rotation_order.ZXY, rotation_order.ZYX}
    local px, py, pz, rx, ry, rz = table.unpack(arguments, 1, 6)
    local position_frame = cframe.new(px, py, pz)
    local first_vector = vector3.new(arguments[7], arguments[8], arguments[9])
    local second_vector = vector3.new(arguments[10], arguments[11], arguments[12])
    local first_frame = cframe.new(arguments[15], arguments[16], arguments[17]) * cframe.fromAxisAngle(axis_z, arguments[13])
    local second_frame = cframe.new(first_vector) * cframe.fromAxisAngle(axis_y, arguments[14])
    local rotation_frame = cframe.Angles(arguments[18], arguments[19], arguments[20])
    local target = first_vector + second_vector
    local accumulator = fold_cframe_components(0, cframe.new(), 1)
    accumulator = fold_cframe_components(accumulator, cframe.new(px, py, pz, 0, 0, 1, 0, 1, 0, -1, 0, 0), 1)
    accumulator = fold_cframe_components(accumulator, cframe.new(first_vector, target), 64)
    accumulator = fold_cframe_components(accumulator, cframe.lookAt(first_vector, target, axis_x), 64)
    output[29] = fold_cframe_components(accumulator, cframe.lookAlong(second_vector, axis_z), 64)
    accumulator = 0
    for _, method in ipairs({"fromEulerAnglesXYZ", "fromEulerAnglesYXZ", "fromOrientation"}) do
        accumulator = fold_cframe_components(accumulator, cframe[method](rx, ry, rz), 1)
    end
    accumulator = fold_cframe_components(accumulator, cframe.fromEulerAngles(rx, ry, rz, orders[arguments[26]]), 1)
    accumulator = fold_cframe_components(accumulator, cframe.fromAxisAngle(axis_z, rx), 1)
    output[30] = fold_cframe_components(accumulator, cframe.fromRotationBetweenVectors(axis_z, axis_x), 1)
    accumulator = fold_cframe_components(0, cframe.fromMatrix(vector3.new(arguments[21], arguments[22], arguments[23]), axis_z, axis_y, -axis_x), 1)
    accumulator = fold_cframe_components(accumulator, first_frame:Inverse():Orthonormalize(), 64)
    for _, method in ipairs({"Inverse", "Orthonormalize"}) do
        accumulator = fold_cframe_components(accumulator, first_frame[method](first_frame), 64)
    end
    output[31] = accumulator
    write_cframe_scaled(output, 1, first_frame:Lerp(second_frame, arguments[24]))
    local index = 11
    for _, method in ipairs({"ToWorldSpace", "ToObjectSpace"}) do
        write_cframe_component_hashes(output, index, first_frame[method](first_frame, rotation_frame))
        index += 3
    end
    for _, method in ipairs({"PointToWorldSpace", "PointToObjectSpace", "VectorToWorldSpace", "VectorToObjectSpace"}) do
        local transformed = first_frame[method](first_frame, second_vector)
        if type_of(transformed) == "Vector3" then
            write_vector3(output, index, transformed, 16)
        end
        index += 3
    end
    output[10] = quantize(first_frame:AngleBetween(second_frame))
    local properties = {bool_to_number(position_frame:FuzzyEq(rotation_frame, arguments[25]))}
    index = 2
    for _, property in ipairs({"Position", "LookVector", "RightVector", "UpVector"}) do
        local is_position = property == "Position"
        local value = (is_position and position_frame or rotation_frame)[property]
        write_vector3(properties, index, value, is_position and 1 or 256)
        index += 3
    end
    write_cframe_scaled(properties, 14, rotation_frame.Rotation, 1, 256)
    write_vector3(properties, 23, position_frame, 1)
    index = 26
    for _, method in ipairs({"ToEulerAnglesXYZ", "ToEulerAnglesYXZ", "ToEulerAngles", "ToOrientation"}) do
        local x, y, z = rotation_frame[method](rotation_frame)
        properties[index] = quantize(x, 256)
        properties[index + 1] = quantize(y, 256)
        properties[index + 2] = quantize(z, 256)
        index += 3
    end
    local components = table.pack(rotation_frame:GetComponents())
    properties[38] = components.n
    for component = 1, 12 do
        properties[38 + component] = quantize(components[component], component <= 3 and 1 or 256)
    end
    local axis, angle = rotation_frame:ToAxisAngle()
    write_vector3(properties, 51, axis, 256)
    properties[54] = quantize(angle, 256)
    output[32] = fold_range(properties, 1, 54, 0)
end

local function probe_random_sequence(hash_string, random, integer_first, minimum, maximum, seed, ranges, output, random_new, type_of)
    random_new = random_new or Random.new
    type_of = type_of or typeof
    local unseeded = random_new()
    next_integer(unseeded, minimum, maximum)
    local lower = minimum * 4093 + 0.625
    local upper = maximum * 5741 + 0.1875
    verify_range(unseeded:NextNumber(lower, upper), lower, upper)
    unseeded:NextUnitVector()
    next_number(unseeded)
    local empty = {}
    unseeded:Shuffle(empty)
    output[14] = #empty
    output[15] = hash_string(type_of(unseeded:Clone()))
    local clone = random:Clone()
    local first_match = bool_to_number(random:NextInteger(ranges[3], ranges[4]) == clone:NextInteger(ranges[3], ranges[4]))
    local integer_match, number_match
    if integer_first then
        integer_match = bool_to_number(random:NextInteger(minimum, maximum) == clone:NextInteger(minimum, maximum))
        number_match = bool_to_number(random:NextNumber() == clone:NextNumber())
    else
        number_match = bool_to_number(random:NextNumber() == clone:NextNumber())
        integer_match = bool_to_number(random:NextInteger(minimum, maximum) == clone:NextInteger(minimum, maximum))
    end
    output[16] = first_match + 2 * integer_match + 4 * number_match
    local seeded = random_new(seed)
    local data = buffer.create(4)
    for index = 1, 4 do
        output[index] = next_number(seeded, index, data)
    end
    output[5] = next_integer(seeded, ranges[1], ranges[2], 5)
    output[6] = next_number(seeded, 6)
    output[7] = next_integer(seeded, ranges[3], ranges[4], 7)
    local seeded_clone = seeded:Clone()
    output[8] = next_integer(seeded_clone, ranges[5], ranges[6], 8)
    output[9] = next_integer(seeded_clone, ranges[7], ranges[8], 9)
    output[10] = next_number(seeded_clone, 10, data)
    output[11] = next_number(seeded, 11)
    output[12] = next_integer(seeded_clone, ranges[9], ranges[10], 12)
    local second_clone = seeded_clone:Clone()
    output[13] = next_integer(second_clone, ranges[11], ranges[12], 13)
    return seeded, seeded_clone, second_clone
end

return {
    bool_to_number = bool_to_number,
    round_scaled = round_scaled,
    quantize = quantize,
    string_fingerprint = string_fingerprint,
    fold_integer = fold_integer,
    fold_range = fold_range,
    pack_fingerprint = pack_fingerprint,
    write_vector3 = write_vector3,
    write_vector_components = write_vector_components,
    fold_vector = fold_vector,
    probe_vector_methods = probe_vector_methods,
    probe_vector_products = probe_vector_products,
    write_cframe = write_cframe,
    fold_cframe_basis = fold_cframe_basis,
    expected_cframe_angle = expected_cframe_angle,
    probe_clock = probe_clock,
    with_instance = with_instance,
    probe_instance_lifecycle = probe_instance_lifecycle,
    probe_signals = probe_signals,
    probe_task_scheduling = probe_task_scheduling,
    probe_geometry = probe_geometry,
    probe_buffer_operations = probe_buffer_operations,
    verify_range = verify_range,
    little_endian_hex = little_endian_hex,
    verify_packed_word = verify_packed_word,
    next_integer = next_integer,
    next_number = next_number,
    curve_bindings = curve_bindings,
    curve_round = curve_round,
    probe_cubic_curve = probe_cubic_curve,
    probe_linear_curve = probe_linear_curve,
    probe_smooth_damp = probe_smooth_damp,
    probe_rotation_curve = probe_rotation_curve,
    probe_curve_sequence = probe_curve_sequence,
    probe_enum_vectors = probe_enum_vectors,
    write_cframe_scaled = write_cframe_scaled,
    fold_cframe_components = fold_cframe_components,
    write_cframe_component_hashes = write_cframe_component_hashes,
    probe_cframe_sequence = probe_cframe_sequence,
    probe_random_sequence = probe_random_sequence,
}
