local function collect_environment(vm_register_integrity, vm_constant_pool_integrity)
    local mod = 4294967296
    local hash_one, hash_two = 112365269, 4196069975
    local observations = {}
    local transformed_bytes = {}
    local full_context = type(vm_register_integrity) == "boolean" and type(vm_constant_pool_integrity) == "boolean"

    local function append_byte(value)
        value = value % 256
        hash_one = (hash_one * 65599 + value + 1) % mod
        hash_two = (hash_two * 65521 + bit32.bxor(hash_one, value)) % mod
        transformed_bytes[#transformed_bytes + 1] = string.char(bit32.bxor(value, bit32.band(bit32.rshift(hash_two, 16), 255)))
    end

    local function append_word(value, mask)
        for shift = 24, 0, -8 do
            append_byte(bit32.bxor(bit32.band(bit32.rshift(value, shift), 255), bit32.band(bit32.rshift(mask, shift), 255)))
        end
    end

    local function record(kind, name, value, mask)
        observations[#observations + 1] = {kind = kind, name = name, value = value, mask = if full_context then mask else nil}
    end

    local function record_number(name, value, mask)
        mask = mask or 0
        record("number", name, value, mask)
        if not full_context then return end
        local negative = value < 0
        if negative then value = -value end
        if value < 4503599627370496 then value = math.floor(value + 0.5) end
        append_byte(2)
        append_byte(bit32.bxor(negative and 1 or 0, bit32.band(mask, 255)))
        append_word(math.floor(value / mod), mask)
        append_word(value % mod, mask)
    end

    local function record_string(name, value, mask)
        mask = mask or 0
        record("string", name, value, mask)
        if not full_context then return end
        local length = #value
        append_byte(3)
        append_word(length, mask)
        for index = 1, length do
            local key = bit32.band(bit32.rshift(mask, ((index - 1) % 4) * 8), 255)
            append_byte(bit32.bxor(string.byte(value, index), key))
        end
    end

    local function record_boolean(name, value, mask)
        mask = mask or 0
        record("boolean", name, value, mask)
        if not full_context then return end
        append_byte(4)
        append_byte(bit32.bxor(value and 1 or 0, bit32.band(mask, 255)))
    end

    local function mask7(first, second)
        return bit32.bxor((first * 29149 + second) % mod, bit32.lrotate(second, 13))
    end

    local function mask8(first, second, third)
        return (bit32.bxor(first, second) + bit32.rrotate(third, 23)) % mod
    end

    local function mask9(first, second)
        return (bit32.bor(first, second) - bit32.band(first, second) + bit32.bxor(second, 3491577397)) % mod
    end

    local function float_bits(value)
        return (string.unpack("<I4", string.pack("<f", value)))
    end

    local function checked_vm_call(fn)
        local ok, value = pcall(fn)
        if not ok and type(value) == "string" and not string.match(value, "^CTN:%w+:") and string.match(value, ":%d+:") then
            value = "CTN:unknown: " .. string.gsub(value, "^.-:%d+:%s*", "")
        end
        return ok, value
    end

    local function native_chained_nil_index(target, key)
        return target[key][key][key][key][key]
    end

    local function virtual_nil_index()
        local target, key = nil, nil
        return target[key]
    end

    local thread = coroutine.running()
    task.defer(thread)
    coroutine.yield()

    if full_context then
        record_boolean("vm_register_integrity", vm_register_integrity, mask8(3353123321, 846357644, 1817056445))
    end

    local pitch_shift_effect = Instance.new("PitchShiftSoundEffect")
    local fire = Instance.new("Fire")
    local hinge_constraint = Instance.new("HingeConstraint")
    local tween_service_for_errors = game.GetService(game, "TweenService")
    local float_curve = Instance.new("FloatCurve")
    local rotation_curve = Instance.new("RotationCurve")
    local spare_part = Instance.new("Part")

    record_number("hinge_motor_max_acceleration", float_bits(hinge_constraint.MotorMaxAcceleration), mask7(2933799707, hash_two))

    local debris = game.GetService(game, "Debris")
    local lighting = game.GetService(game, "Lighting")
    local pathfinding_service = game.GetService(game, "PathfindingService")
    local sound_service = game.GetService(game, "SoundService")
    local part = Instance.new("Part")
    local tween_service = game.GetService(game, "TweenService")

    local easing_quad_first = tween_service.GetValue(tween_service, 0.41182, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
    record_number("hinge_angular_responsiveness", float_bits(hinge_constraint.AngularResponsiveness), 0)
    local easing_quad_second = tween_service.GetValue(tween_service, 0.80157, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
    record_number("fire_secondary_color_blue", float_bits(fire.SecondaryColor.B), mask8(1028506517, 216676358, hash_two))
    record_number("fire_heat", float_bits(fire.Heat), 629003486)
    local palette_13 = BrickColor.palette(13)
    local set_listener_ok, set_listener_error = pcall(sound_service.SetListener, sound_service, {})
    record_number("fire_size", float_bits(fire.Size), 0)
    local palette_28 = BrickColor.palette(28)
    local pivot_ok, pivot_error = pcall(part.PivotTo, part, 0)
    local easing_circular_first = tween_service.GetValue(tween_service, 0.43803, Enum.EasingStyle.Circular, Enum.EasingDirection.Out)
    local brick_color_first = BrickColor.new(162 / 255, 42 / 255, 206 / 255)
    local bad_style_ok, bad_style_error = pcall(tween_service_for_errors.GetValue, tween_service_for_errors, 0.5, {}, Enum.EasingDirection.In)
    local mass_ok, mass_error = pcall(part.GetMass, 0)
    record_number("pitch_shift_octave", float_bits(pitch_shift_effect.Octave), mask7(1809067139, hash_one))
    pitch_shift_effect.Destroy(pitch_shift_effect)
    fire.Destroy(fire)
    hinge_constraint.Destroy(hinge_constraint)

    local can_collide_ok, can_collide_error = pcall(part.CanCollideWith, part, 0)
    local bad_alpha_ok, bad_alpha_error = pcall(tween_service_for_errors.GetValue, tween_service_for_errors, {}, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
    local easing_back = tween_service.GetValue(tween_service, 0.13286, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
    local brick_color_second = BrickColor.new(154 / 255, 248 / 255, 188 / 255)
    local easing_circular_second = tween_service.GetValue(tween_service, 0.14101, Enum.EasingStyle.Circular, Enum.EasingDirection.Out)
    local listener_ok, listener_error = pcall(sound_service.GetListener, 0)
    local resize_ok, resize_error = pcall(part.Resize, part, {}, 1)
    record_string("palette_13_name", palette_13.Name, 4125035942)

    local udim2_write_ok, udim2_write_result = checked_vm_call(function() UDim2.new = UDim2.new end)
    record_boolean("udim2_constructor_write_success", udim2_write_ok)
    record_string("udim2_constructor_write_result_type", type(udim2_write_result))
    record_number("quad_in_out_first", float_bits(easing_quad_first), 1082492571)
    record_number("palette_28_red", float_bits(palette_28.r), 3445156878)
    local bad_direction_ok, bad_direction_error = pcall(tween_service_for_errors.GetValue, tween_service_for_errors, 0.5, Enum.EasingStyle.Linear, {})
    record_string("set_listener_error", set_listener_error, 0)
    record_string("pivot_to_error", pivot_error, bit32.bxor(hash_one, 1802971419))
    record_number("quad_in_out_second", float_bits(easing_quad_second), 4280904785)
    record_string("tween_invalid_style_error", bad_style_error, 263342005)
    record_number("circular_out_first", float_bits(easing_circular_first), 0)
    record_string("get_mass_error", mass_error, 1252458677)
    record_string("can_collide_with_error", can_collide_error, mask8(1605396090, 3078246235, hash_two))
    record_string("brick_color_first_name", brick_color_first.Name, ((hash_one + 1801864430) % mod))
    record_string("get_listener_error", listener_error, 2406358409)
    record_string("resize_error", resize_error, 0)
    record_string("tween_invalid_alpha_error", bad_alpha_error, 4291410598)
    part.Destroy(part)
    record_number("palette_13_number", palette_13.Number, ((hash_two + 1533593722) % mod))
    record_number("palette_28_number", palette_28.Number, 3293887134)
    record_string("tween_invalid_direction_error", bad_direction_error, mask8(780176787, 3699723279, hash_two))
    record_number("brick_color_first_number", brick_color_first.Number, 3722953482)
    record_string("palette_28_name", palette_28.Name, 2113199520)
    record_number("brick_color_second_number", brick_color_second.Number, bit32.bxor(hash_one, 1255129175))
    record_number("palette_13_blue", float_bits(palette_13.b), 0)
    record_string("brick_color_second_name", brick_color_second.Name, 2685384844)
    record_number("back_in_out", float_bits(easing_back), bit32.bxor(hash_one, 798482763))
    record_number("circular_out_second", float_bits(easing_circular_second), ((hash_two + 1417348133) % mod))

    float_curve.Destroy(float_curve)
    rotation_curve.Destroy(rotation_curve)
    spare_part.Destroy(spare_part)

    if full_context then
        record_boolean("vm_constant_pool_integrity", vm_constant_pool_integrity, 0)
    end

    local axis_ok, axis_error = pcall(Vector3.FromAxis, {})
    local random_generator = Random.new(-749862258703033)
    local angles_ok, angles_error = pcall(CFrame.Angles, {}, 0, 0)
    local normal_id_ok, normal_id_error = pcall(Vector3.FromNormalId, {})

    record_number("spawn_effect_asset_type", Enum.AssetType.SpawnEffect.Value, 1714363544)
    record_number("leather_material", Enum.Material.Leather.Value, bit32.bxor(hash_one, 1808557946))
    record_number("idle_animation_asset_type", Enum.AssetType.IdleAnimation.Value, mask8(3695440241, 1265291458, hash_two))
    record_number("lip_makeup_asset_type", Enum.AssetType.LipMakeup.Value, 0)
    record_number("animation_asset_type", Enum.AssetType.Animation.Value, ((hash_two + 1859812114) % mod))
    record_number("ice_material", Enum.Material.Ice.Value, mask7(2917626859, hash_one))
    record_number("salt_material", Enum.Material.Salt.Value, mask9(2099290752, hash_one))
    record_number("torso_asset_type", Enum.AssetType.Torso.Value, 1793336880)

    record_string("vector_from_axis_error", axis_error, 0)
    local script_index_ok, script_index_result = checked_vm_call(function() return script[""] end)
    record_boolean("script_empty_index_success", script_index_ok)
    record_string("script_empty_index_result_type", type(script_index_result))
    local enum_index_ok, enum_index_result = checked_vm_call(function() return Enum[""] end)
    record_boolean("enum_empty_index_success", enum_index_ok)
    record_string("enum_empty_index_result_type", type(enum_index_result))

    random_generator.NextNumber(random_generator, -60273, 893530)
    random_generator.NextNumber(random_generator, -77498, 378910)
    record_boolean("workspace_identity_mismatch", (game.Workspace ~= workspace))
    record_string("cframe_angles_error", angles_error, bit32.bxor(hash_one, 1115548339))
    local unit_vector = random_generator.NextUnitVector(random_generator)

    record_number("random_unit_vector_x", float_bits(unit_vector.X), 2857972526)
    record_number("random_unit_vector_z", float_bits(unit_vector.Z), ((hash_one + 3013883920) % mod))
    local hex_ok, hex_error = pcall(Color3.fromHex, {})
    record_string("vector_from_normal_id_error", normal_id_error, 3991300676)
    record_number("random_unit_vector_y", float_bits(unit_vector.Y), 2037332431)
    local date_time_ok, date_time_error = pcall(DateTime.fromUniversalTime, 2026, {}, 1, 0, 0, 0)

    local native_index_ok, native_index_error = pcall(native_chained_nil_index, {})
    local virtual_index_ok, virtual_index_error = pcall(virtual_nil_index)
    record_boolean("native_virtual_error_difference", virtual_index_ok or native_index_ok or virtual_index_error ~= native_index_error)

    local millis_ok, millis_error = pcall(DateTime.fromUnixTimestampMillis, {})
    local timestamp_ok, timestamp_error = pcall(DateTime.fromUnixTimestamp, {})
    record_string("color_from_hex_error", hex_error, ((hash_one + 2653042936) % mod))
    record_string("universal_time_error", date_time_error, 0)
    record_string("unix_timestamp_millis_error", millis_error, 1679723859)
    record_boolean("workspace_parent_mismatch", (workspace.Parent ~= game))
    record_string("unix_timestamp_error", timestamp_error, 0)

    local compile_ok, compiled = pcall(loadstring, string.format("return '%s'", "Destroy"))
    local loadstring_works = compile_ok and type(compiled) == "function" and compiled() == "Destroy"

    return {
        observations = observations,
        loadstring_works = loadstring_works,
        vm_context_included = full_context,
        transformed_bytes = if full_context then table.concat(transformed_bytes) else nil,
        hash_one = if full_context then hash_one else nil,
        hash_two = if full_context then hash_two else nil,
    }
end

return collect_environment
