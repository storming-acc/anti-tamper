local bxor, band, lrotate, rshift = bit32.bxor, bit32.band, bit32.lrotate, bit32.rshift
local modulus = 4294967296

local function float_word(value)
    if type(value) ~= "number" then
        return 0
    end
    local data = buffer.create(4)
    buffer.writef32(data, 0, value)
    return buffer.readu32(data, 0)
end

local function strict_float_word(value)
    local data = buffer.create(4)
    buffer.writef32(data, 0, value)
    return buffer.readu32(data, 0)
end

local function double_words(value)
    local data = buffer.create(8)
    buffer.writef64(data, 0, value)
    return buffer.readu32(data, 0), buffer.readu32(data, 4)
end

local function native_function(value, info, exact_source)
    if type(value) ~= "function" then
        return false
    end
    if not info then
        return true
    end
    if (info(value, "l") or 0) ~= -1 then
        return false
    end
    local source = info(value, "s")
    if exact_source then
        return source == "[C]"
    end
    return #(source or "function") == 3
end

local function engine_string_seed(env)
    local noise_first = math.floor(math.noise(-8.01, 1.23, -8.09) * 65536) % modulus
    local noise_second = math.floor(math.noise(-7.50, 7.15, -6.11) * 65536) % modulus
    local random_word, dot_word = 0, 0
    if env.Random and env.Vector3 then
        local rng = env.Random.new(1062912740)
        random_word = rng:NextInteger(1, 2147483647) % modulus
        dot_word = math.floor(env.Vector3.new(40, -25, 14):Dot(env.Vector3.new(39, 21, -14))) % modulus
    end
    return bxor(1786596789, noise_first, lrotate(noise_second, 13), lrotate(random_word, 7), lrotate(dot_word, 19), 217523301)
end

local function roblox_identity(env, info, type_of)
    return type(type_of) == "function"
        and (not info or (info(type_of, "l") or 0) == -1)
        and env.game ~= nil and type_of(env.game) == "Instance"
end

local function distinct_engine_instances(env, info, type_of)
    return roblox_identity(env, info, type_of)
        and env.workspace ~= nil and type_of(env.workspace) == "Instance"
        and not rawequal(env.game, env.workspace)
end

local function late_identity_fingerprint(env, info, type_of, value, previous_identity)
    if previous_identity and distinct_engine_instances(env, info, type_of) then
        return bxor(value or 0, 2481044361)
    end
    return 0
end

local function resolve_executor_apis(env, info, type_of)
    if type(env) ~= "table" then
        return {}
    end
    local meta = getmetatable(env)
    local index = type(meta) == "table" and rawget(meta, "__index") or nil
    local trusted = (type(index) == "function" and info and (info(index, "l") or 0) == -1 and #(info(index, "s") or "[C]") == 3)
        or (type(meta) == "function" and type(type_of) == "function" and (not info or (info(type_of, "l") or 0) == -1) and type_of(env.game) == "Instance")
    local function resolve(name)
        local value = rawget(env, name)
        if value ~= nil then
            return value
        end
        if type(index) == "table" then
            return rawget(index, name)
        end
        if trusted then
            return env[name]
        end
        return nil
    end
    return {
        is_function_hooked = resolve("isfunctionhooked"),
        restore_function = resolve("restorefunction"),
        clone_function = resolve("clonefunction"),
        is_c_closure = resolve("iscclosure"),
        is_l_closure = resolve("islclosure"),
        is_new_c_closure = resolve("isnewcclosure"),
        get_raw_metatable = resolve("getrawmetatable"),
    }
end

local function select_native_reference(fn, apis, info)
    if type(fn) ~= "function" then return fn end
    if type(apis.clone_function) ~= "function" and type(apis.is_function_hooked) == "function" and type(apis.restore_function) == "function" then
        local ok, hooked = pcall(apis.is_function_hooked, fn)
        if ok and hooked then pcall(apis.restore_function, fn) end
    end
    if type(apis.clone_function) == "function" then
        local ok, clone = pcall(apis.clone_function, fn)
        if ok and type(clone) == "function" and (not info or ((info(clone, "l") or 0) == -1 and #(info(clone, "s") or "[C]") == 3))
            and (type(apis.is_c_closure) ~= "function" or select(2, pcall(apis.is_c_closure, clone)) == true)
            and (type(apis.is_l_closure) ~= "function" or select(2, pcall(apis.is_l_closure, clone)) == false)
            and (type(apis.is_new_c_closure) ~= "function" or select(2, pcall(apis.is_new_c_closure, clone)) ~= true) then
            return clone
        end
    end
    return fn
end

local function check_executor_closure_classification(apis, native_reference, lua_reference)
    local c_ok, l_ok = true, true
    if type(apis.is_c_closure) == "function" then
        local first_ok, first_value = pcall(apis.is_c_closure, native_reference)
        local second_ok, second_value = pcall(apis.is_c_closure, lua_reference)
        c_ok = first_ok and first_value == true and (not second_ok or second_value == false)
    end
    if type(apis.is_l_closure) == "function" then
        local first_ok, first_value = pcall(apis.is_l_closure, native_reference)
        local second_ok, second_value = pcall(apis.is_l_closure, lua_reference)
        l_ok = first_ok and first_value == false and (not second_ok or second_value == true)
    end
    return c_ok, l_ok
end

local function check_native_buffer(buffer_api, bit_api, info)
    if type(bit_api) ~= "table" or getmetatable(bit_api) ~= nil then
        return false
    end
    for _, name in ipairs({"bxor", "band", "lrotate", "rshift", "lshift"}) do
        if not native_function(rawget(bit_api, name), info, true) then
            return false
        end
    end
    if type(buffer_api) ~= "table" or getmetatable(buffer_api) ~= nil then
        return false
    end
    if info and not native_function(info, info, true) then
        return false
    end
    for _, name in ipairs({"create", "len", "readu8", "readu32", "writeu8", "writeu32", "fromstring", "readstring", "writef32", "writef64", "readf64"}) do
        if not native_function(rawget(buffer_api, name), info, true) then
            return false
        end
    end
    local ok, value = pcall(function()
        local empty = buffer_api.create(0)
        if buffer_api.len(empty) ~= 0 then return false end
        local data = buffer_api.create(16)
        if buffer_api.len(data) ~= 16 then return false end
        local large = buffer_api.create(3584)
        if buffer_api.len(large) ~= 3584 then return false end
        buffer_api.writeu8(data, 0, 198)
        if buffer_api.readu8(data, 0) ~= 198 then return false end
        buffer_api.writeu32(data, 12, 3952075019)
        if buffer_api.readu32(data, 12) ~= 3952075019 then return false end
        buffer_api.writeu32(data, 1, 1407690713)
        if buffer_api.readu32(data, 1) ~= 1407690713 then return false end
        buffer_api.writef64(data, 1, -36.25)
        if buffer_api.readf64(data, 1) ~= -36.25 then return false end
        buffer_api.writef32(data, 8, 10.25)
        buffer_api.writef64(data, 0, 34.25)
        if buffer_api.readf64(data, 0) ~= 34.25 or table.pack(buffer_api.readf64(data, 0)).n ~= 1 then return false end
        local text = buffer_api.fromstring(string.char(170, 157, 176, 175, 11))
        if buffer_api.len(text) ~= 5 or buffer_api.readu8(text, 4) ~= 11 then return false end
        if buffer_api.readstring(text, 1, 3) ~= string.char(157, 176, 175) then return false end
        local read_byte_ok = pcall(function() buffer_api.readu8(data, 16) end)
        local read_word_ok = pcall(function() buffer_api.readu32(data, 13) end)
        local read_double_ok = pcall(function() buffer_api.readf64(data, 9) end)
        local accesses = 0
        local impostor = setmetatable({}, {
            __index = function() accesses += 1 return 1 end,
            __len = function() accesses += 1 return 1 end,
        })
        local impostor_read = pcall(buffer_api.readu32, impostor, 0)
        local impostor_write = pcall(buffer_api.writeu32, impostor, 0, 1)
        local impostor_length = pcall(buffer_api.len, impostor)
        return not read_byte_ok and not read_word_ok and not read_double_ok and not impostor_read and not impostor_write and not impostor_length and accesses == 0
    end)
    return ok and value == true
end

local function first_curve_points(env)
    local udim = env.UDim2.new
    local point = env.Path2DControlPoint.new
    local zero = udim(0, 0, 0, 0)
    return {
        point(udim(0.0113, 3, 0.0217, -2), zero, udim(0.0311, 7, 0.0433, -5)),
        point(udim(0.1047, -6, 0.0553, 4), udim(-0.0293, -7, 0.0389, 5), udim(0.0293, 7, -0.0389, -5)),
        point(udim(0.1987, 2, 0.0031, -3), udim(-0.0311, -7, -0.0433, 5), zero),
    }
end

local function make_curve(env, root)
    local frame = env.Instance.new("Frame")
    frame.Size = env.UDim2.fromOffset(1024, 1024)
    frame.BackgroundTransparency = 1
    frame.Parent = root
    local _ = frame.AbsoluteSize
    local curve = env.Instance.new("Path2D")
    curve.Visible = false
    curve.Parent = frame
    curve:SetControlPoints(first_curve_points(env))
    return curve
end

local function collect_engine_words(env, info, protected_call, error_function)
    protected_call = protected_call or xpcall
    error_function = error_function or error
    local words = {}
    local function append(value)
        words[#words + 1] = band(value or 0, 4294967295)
    end
    local function pad(start, count)
        while #words < start + count do append(0) end
    end
    local function append_float(value)
        append(float_word(value))
    end
    local ok, rng = pcall(function() return env.Random.new(750373) end)
    if ok and rng ~= nil then
        local integer_ok, integer = pcall(rng.NextInteger, rng, 1, 771478)
        append(integer_ok and integer or 0)
        local number_ok, number = pcall(rng.NextNumber, rng)
        if number_ok and type(number) == "number" then
            local lo, hi = double_words(number)
            append(lo)
            append(hi)
        else
            append(0)
            append(0)
        end
    else
        append(0)
        append(0)
        append(0)
    end
    local root
    local start = #words
    pcall(function()
        root = env.Instance.new("ScreenGui")
        local curve = make_curve(env, root)
        append_float(curve:GetLength())
        for _, position in ipairs({0.25, 0.5, 0.75}) do
            local sample = curve:GetPositionOnCurve(position)
            append_float(sample.X.Scale)
            append_float(sample.Y.Scale)
        end
        local tangent = curve:GetTangentOnCurve(0.3)
        append_float(tangent.X)
        append_float(tangent.Y)
    end)
    if root then pcall(root.Destroy, root) end
    pad(start, 9)
    start = #words
    pcall(function()
        local vec = env.Vector3.new
        local lerped = vec(5, -2.5, 6):Lerp(vec(-4.375, -7.875, -7.875), 0.1875)
        append_float(lerped.X)
        append_float(lerped.Y)
        append_float(lerped.Z)
        local unit = vec(3.7, -5.1, 2.9).Unit
        append_float(unit.X)
        append_float(unit.Y)
        append_float(unit.Z)
        append_float(vec(-1.75, 5, -5.5):Dot(vec(1.25, 4, -1.5)))
        local frame = env.CFrame.lookAt(vec(1.5, 2.5, 3.5), vec(-4.5, 0.5, 9.25))
        local world_point = frame:PointToWorldSpace(vec(0.75, -1.5, 2.25))
        append_float(world_point.X)
        append_float(world_point.Y)
        append_float(world_point.Z)
    end)
    pad(start, 10)
    local function append_text(value, count)
        if type(value) ~= "string" then value = "" end
        for index = 0, count - 1 do
            local offset = index * 4
            local word = (string.byte(value, offset + 1) or 0) + (string.byte(value, offset + 2) or 0) * 256 + (string.byte(value, offset + 3) or 0) * 65536 + (string.byte(value, offset + 4) or 0) * 16777216
            if index == count - 1 then word = bxor(word, band(#value * 16777216, 4294967295)) end
            append(word)
        end
    end
    local text = string.char(236, 144, 141)
    local nfd_ok, nfd = pcall(function() return env.utf8.nfdnormalize(text) end)
    append_text(nfd_ok and nfd or nil, 3)
    local nfc_ok, nfc = pcall(function() return env.utf8.nfcnormalize(nfd_ok and nfd or text) end)
    append_text(nfc_ok and nfc or nil, 1)
    local mag_ok, magnitude = pcall(function() return env.vector.magnitude(env.vector.create(4, 8, -1)) end)
    append_float(mag_ok and magnitude or nil)
    local angle_ok, angle = pcall(function() return env.vector.angle(env.vector.create(1, 0.5, 0), env.vector.create(0.25, 1, 0.5)) end)
    append_float(angle_ok and angle or nil)
    local noise_ok, noise = pcall(function() return env.math.noise(1.5, 2.5) end)
    append_float(noise_ok and noise or nil)
    local noise_ok_second, noise_second = pcall(function() return env.math.noise(0.25, -3.5, 7.75) end)
    append_float(noise_ok_second and noise_second or nil)
    local stack_ok, stack_word = pcall(function()
        local frames = {}
        local handler, failing, call_wrapper
        failing = function() error_function("FP", 0) end
        handler = function()
            for level = 1, 5 do frames[level] = info(level, "f") end
            return 0
        end
        call_wrapper = function() return protected_call(failing, handler) end
        call_wrapper()
        local function find_frame(fn)
            for level = 1, 5 do if rawequal(frames[level], fn) then return level end end
            return 0
        end
        local replace_frames = {}
        local replacement = function()
            for level = 1, 4 do replace_frames[level] = info(level, "f") end
            return "b"
        end
        local gsub = env.string.gsub
        gsub("a", "a", replacement)
        local function find_replace_frame(fn)
            for level = 1, 4 do if rawequal(replace_frames[level], fn) then return level end end
            return 0
        end
        local _, line, _, arity, vararg = info(env.string.pack, "slna")
        return band(find_frame(handler) + find_frame(failing) * 16 + find_frame(protected_call) * 256 + find_frame(call_wrapper) * 4096 + find_replace_frame(replacement) * 65536 + find_replace_frame(gsub) * 1048576 + band(line or 0, 7) * 16777216 + band(arity or 0, 1) * 134217728 + (vararg and 268435456 or 0), 4294967295)
    end)
    append(stack_ok and stack_word or 0)
    local second_root
    start = #words
    pcall(function()
        second_root = env.Instance.new("ScreenGui")
        local curve = make_curve(env, second_root)
        local udim = env.UDim2.new
        local point = env.Path2DControlPoint.new
        local zero = udim(0, 0, 0, 0)
        local midpoint_x = curve:GetPositionOnCurve(0.5).X.Scale
        curve:SetControlPoints({
            point(udim(midpoint_x, -3, 0.0217, 2), zero, udim(0.0311, 7, -0.0433, 5)),
            point(udim(0.1047, 6, 0.0553, -4), udim(-0.0293, -7, -0.0389, -5), udim(0.0293, 7, 0.0389, 5)),
            point(udim(0.1987, -2, 0.0031, 3), udim(-0.0311, -7, 0.0433, -5), zero),
        })
        local length_word = float_word(curve:GetLength())
        append(length_word)
        local position_word = float_word(curve:GetPositionOnCurve(0.41).X.Scale)
        append(position_word)
        local tangent = curve:GetTangentOnCurve(0.41)
        append(bxor(float_word(tangent.X), lrotate(float_word(tangent.Y), 7)))
        local mixed_rng = env.Random.new(bxor(length_word, position_word, 3409159821))
        local integer = mixed_rng:NextInteger(-875812, 875812)
        local lo = double_words(mixed_rng:NextNumber())
        local random_word = bxor(band(integer, 4294967295), lo)
        append(random_word)
        local class_hash, flags = 1333225267, 0
        local function add_class(object)
            local name = object.ClassName
            for index = 1, #name do
                class_hash = bxor(class_hash, string.byte(name, index))
                class_hash = band(((class_hash * 4) % 256) * 16777216 + class_hash * 7067, 4294967295)
            end
        end
        local folder = env.Instance.new("Folder")
        local gui = env.Instance.new("ScreenGui")
        local frame = env.Instance.new("Frame")
        add_class(folder)
        add_class(gui)
        add_class(frame)
        add_class(curve)
        if folder:IsA("Instance") then flags += 1 end
        if frame:IsA(frame.ClassName) then flags += 2 end
        if gui:IsA("Instance") then flags += 4 end
        if curve:IsA("Instance") then flags += 8 end
        local child_one = env.Instance.new("Folder")
        local child_two = env.Instance.new("Folder")
        child_one.Parent = folder
        child_two.Parent = folder
        if #folder:GetChildren() == 2 then flags += 16 end
        child_one:Destroy()
        local can_reparent = pcall(function() child_one.Parent = folder end)
        if not can_reparent then flags += 32 end
        if rawequal(folder.Name, folder.ClassName) then flags += 64 end
        append(bxor(class_hash, flags * 16777216))
        local next_integer = mixed_rng:NextInteger(1, band(random_word, 65535) + 5)
        local _, hi = double_words(mixed_rng:NextNumber())
        append(bxor(band(next_integer, 4294967295), hi))
    end)
    if second_root then pcall(second_root.Destroy, second_root) end
    pad(start, 6)
    pad(0, 37)
    return words
end

local function curve_random_fingerprint(env, info, type_of)
    if not distinct_engine_instances(env, info, type_of) then
        return 4228887889, 3632580001, 0, 0, 0
    end
    local create_instance = env.Instance.new
    local udim = env.UDim2.new
    local create_random = env.Random.new
    if info and (not native_function(create_instance, info, true) or not native_function(udim, info, true) or not native_function(create_random, info, true)) then
        return 2728059843, 2256402511, 0, 0, 0
    end
    local root = create_instance("ScreenGui")
    local frame = create_instance("Frame")
    frame.Size = udim(0, 271, 0, 181)
    frame.Parent = root
    local _ = frame.AbsoluteSize
    local path_ok, curve = pcall(create_instance, "Path2D")
    if env.Path2DControlPoint == nil or not path_ok or curve == nil then
        root:Destroy()
        return 2728059843, 2256402511, 0, 0, 0
    end
    local point = env.Path2DControlPoint.new
    if info and not native_function(point, info, true) then
        root:Destroy()
        return 2728059843, 2256402511, 0, 0, 0
    end
    local length_ok, original_length = pcall(curve.GetLength, curve)
    if curve:GetMaxControlPoints() ~= 100 or (length_ok and (type(original_length) ~= "number" or original_length ~= 0)) then
        root:Destroy()
        return 4124352511, 2769753659, 0, 0, 0
    end
    curve.Parent = frame
    local zero = udim(0, 0, 0, 0)
    curve:SetControlPoints({
        point(udim(0.125, 6, 0.4375, 0), zero, zero),
        point(udim(0.4375, -5, 0.1875, 3), udim(0, -4, 0, -4), udim(0, 7, 0, 4)),
        point(udim(0.1875, 1, 0.625, -2), udim(0, -6, 0, 2), udim(0, 8, 0, -8)),
        point(udim(0.875, 2, 0.375, -4), zero, zero),
    })
    local length_word = strict_float_word(curve:GetLength())
    local position = curve:GetPositionOnCurve(0.875)
    local pos_x, pos_y = strict_float_word(position.X.Scale), strict_float_word(position.Y.Scale)
    local tangent = curve:GetTangentOnCurve(0.6875)
    local tangent_x, tangent_y = strict_float_word(tangent.X), strict_float_word(tangent.Y)
    local arc = curve:GetPositionOnCurveArcLength(0.3125)
    local arc_x, arc_y = strict_float_word(arc.X.Scale), strict_float_word(arc.Y.Scale)
    root:Destroy()
    local rng = create_random(750373)
    local integer = rng:NextInteger(1, 771478)
    local lo, hi = double_words(rng:NextNumber())
    local words = {length_word, pos_x, pos_y, tangent_x, tangent_y, arc_x, arc_y, integer, lo, hi}
    local first, second = 267648095, 1059037435
    for index = 1, 10 do
        first = band(lrotate(bxor(first, words[index]), (index - 1) % 13 + 3) + 2847686783, 4294967295)
        second = bxor(lrotate(band(second + words[index], 4294967295), (index - 1) % 11 + 5), 584412507)
    end
    return first, second, integer, lo, hi
end

local function seeded_engine_fingerprint(env, info, type_of, state_first, state_second, state_third, state_fourth)
    if type(info) ~= "function" or not distinct_engine_instances(env, info, type_of) then return 0 end
    for _, name in ipairs({"Vector3", "CFrame", "Random", "Path2DControlPoint"}) do
        if env[name] == nil or not native_function(env[name].new, info, false) then return 0 end
    end
    if env.task == nil or not native_function(env.task.wait, info, false) then return 0 end
    local base = 3216056199
    local ok, hash = pcall(function()
        local seed = bxor(state_first, lrotate(state_second, 7), lrotate(state_third, 13), lrotate(state_fourth, 19))
        local angle_seed = lrotate(seed, 5)
        local service = env.game:GetService("TweenService")
        local bounce = service:GetValue(band(bxor(seed, 2121928269), 127) / 100, env.Enum.EasingStyle.Bounce, env.Enum.EasingDirection.Out)
        local elastic = service:GetValue(band(rshift(bxor(seed, 2121929192), 7), 127) / 100, env.Enum.EasingStyle.Elastic, env.Enum.EasingDirection.InOut)
        local color = env.Color3.fromRGB(band(bxor(seed, 2121928389), 255), band(rshift(bxor(seed, 2121946472), 8), 255), band(rshift(bxor(seed, 2125205096), 16), 255))
        local hue, saturation, brightness = color:ToHSV()
        local keypoint = env.NumberSequenceKeypoint.new(band(bxor(seed, 2121928269), 127) / 100, band(rshift(bxor(seed, 2121191016), 14), 127) / 100, band(rshift(bxor(seed, 2082082408), 21), 127) / 100)
        local frame = env.CFrame.Angles((band(bxor(angle_seed, 3477196037), 15) - 8) * 0.25, (band(rshift(bxor(angle_seed, 3477196127), 4), 15) - 8) * 0.25, (band(rshift(bxor(angle_seed, 3477192719), 8), 15) - 8) * 0.25)
        local _, _, _, matrix_x, _, _, _, matrix_y, _, _, _, matrix_z = frame:GetComponents()
        local values = {bounce, elastic, hue, saturation, brightness, keypoint.Time, keypoint.Value, keypoint.Envelope, matrix_x, matrix_y, matrix_z}
        local result = 2166136261
        for index = 1, 11 do
            result = bxor(lrotate(result, 5), strict_float_word(values[index]), band(index * 2654435761, 4294967295))
        end
        return result
    end)
    return bxor(base, ok and type(hash) == "number" and hash or 0)
end

return {
    engine_string_seed = engine_string_seed,
    roblox_identity = roblox_identity,
    distinct_engine_instances = distinct_engine_instances,
    late_identity_fingerprint = late_identity_fingerprint,
    resolve_executor_apis = resolve_executor_apis,
    select_native_reference = select_native_reference,
    check_executor_closure_classification = check_executor_closure_classification,
    check_native_buffer = check_native_buffer,
    collect_engine_words = collect_engine_words,
    curve_random_fingerprint = curve_random_fingerprint,
    seeded_engine_fingerprint = seeded_engine_fingerprint,
}
