local fingerprint_modulus = 268435456
local word_modulus = 4294967296
local xor = bit32.bxor

local function check_vector_and_instances()
    if type(game) ~= "userdata" or typeof(game) ~= "Instance" or getmetatable(game) ~= "The metatable is locked" or getmetatable(workspace) ~= "The metatable is locked" then
        return false
    end
    if not rawequal(game:GetService("Workspace"), workspace) or type(Vector3) ~= "table" or type(Vector3.zero) ~= "vector" or pcall(game.GetService, game) or pcall(workspace.IsA, workspace) then
        return false
    end
    local int_value = Instance.new("IntValue")
    int_value.Value = -(148 + 0.3)
    local rounded = int_value.Value == -148
    int_value.Value = 148 + 0.7
    rounded = rounded and int_value.Value == 149
    int_value:Destroy()
    if not rounded then return false end
    if typeof(Vector3.zero) ~= "Vector3" or type(vector) ~= "table" then return false end
    local native_vector = vector.create(13 / 4, 4 / 4, 18 / 4)
    if not rawequal(native_vector, Vector3.new(13 / 4, 4 / 4, 18 / 4)) then return false end
    if math.abs(vector.magnitude(native_vector) - (5 + 0x280 * 1e-3 + 0x101 * 1e-6)) >= 1e-4 then return false end
    local empty_content = Content.fromUri("")
    if empty_content ~= Content.none or typeof(empty_content) ~= "Content" or empty_content.SourceType ~= Enum.ContentSourceType.None then return false end
    local folder = Instance.new("Folder")
    folder.Archivable = false
    local changed = false
    local connection = folder.Changed:Connect(function() changed = true end)
    folder:SetAttribute("k_crrfsk", 135)
    connection:Disconnect()
    if changed or folder:Clone() ~= nil then
        pcall(folder.Destroy, folder)
        return false
    end
    local cloned_folder = Instance.fromExisting(folder)
    if cloned_folder == nil or cloned_folder:GetAttribute("k_crrfsk") ~= 135 or cloned_folder.ClassName ~= "Folder" then
        pcall(folder.Destroy, folder)
        if cloned_folder then pcall(cloned_folder.Destroy, cloned_folder) end
        return false
    end
    pcall(cloned_folder.Destroy, cloned_folder)
    pcall(folder.Destroy, folder)
    local shared_table = SharedTable.new({k_crrfsk = 135})
    if typeof(shared_table) ~= "SharedTable" or type(shared_table) ~= "userdata" or SharedTable.size(shared_table) ~= 1 then return false end
    local font = Font.fromEnum(Enum.Font.BuilderSans)
    if typeof(font) ~= "Font" or getmetatable(font) ~= "The metatable is locked" then return false end
    return true
end

local function random_and_unicode_fingerprint()
    local random = Random.new(0x1ccb4b82)
    local first = random:NextInteger(0x39b, 0x6b38969) % word_modulus
    local second = random:NextInteger(0x31a, 0x768e7) % word_modulus
    local text_buffer = buffer.create(9)
    local key = 0x173bf545
    buffer.writeu32(text_buffer, 0, xor(0xfcb765ae, key))
    buffer.writeu32(text_buffer, 4, xor(0x89d049e8, key))
    buffer.writeu8(text_buffer, 8, xor(255, key % 256))
    local text = buffer.readstring(text_buffer, 0, 9)
    buffer.fill(text_buffer, 0, 0, 9)
    local normalized = utf8.nfdnormalize(text)
    local hash = 0x1f76305
    for index = 1, #normalized do
        hash = (hash * 0x574d + string.byte(normalized, index)) % fingerprint_modulus
    end
    return xor(first, second), hash
end

local function path_fingerprint()
    local frame = Instance.new("Frame")
    local path = Instance.new("Path2D")
    frame.Size = UDim2.new(0, 0x320, 0, 0x4b0)
    path.Parent = frame
    path:SetControlPoints({
        Path2DControlPoint.new(UDim2.new(0, 128, 0, 104), UDim2.new(0, 0, 0, 0), UDim2.new(0, 100, 0, 0x138)),
        Path2DControlPoint.new(UDim2.new(0, 0x200, 0, 0x168), UDim2.new(0, -108, 0, 132), UDim2.new(0, 232, 0, -100)),
        Path2DControlPoint.new(UDim2.new(0, 0x37c, 0, 0x2e0), UDim2.new(0, -240, 0, -112), UDim2.new(0, 0, 0, 0)),
    })
    local position = path:GetPositionOnCurveArcLength(67 / 100)
    local first_tangent = path:GetTangentOnCurve(0.125)
    local second_tangent = path:GetTangentOnCurve(0.75)
    local hash = (math.floor(path:GetLength()) * 0x173b + math.floor(position.X.Scale * 0x200) * 0x1c25 + math.floor(position.Y.Scale * 0x200) * 0xf03 + (math.floor(first_tangent.X * 4 + 0.5) + 0x8000) * 0x1655 + (math.floor(second_tangent.Y * 4 + 0.5) + 0x8000) * 0x1dd9) % fingerprint_modulus
    pcall(frame.Destroy, frame)
    return hash
end

local function check_vector_zero()
    local ok, result = pcall(function()
        local native_zero, roblox_zero = vector.zero, Vector3.zero
        return type(roblox_zero) == "vector" and typeof(native_zero) == "Vector3" and native_zero == roblox_zero and native_zero.Magnitude == 0
    end)
    return ok and result == true
end

local function check_tween_samples()
    local elastic_ok, elastic = pcall(function()
        local tween_service = game:GetService("TweenService")
        return ((tween_service:GetValue(30 / 200, Enum.EasingStyle.Elastic, Enum.EasingDirection.In) + 2) * 0x800) // 1
    end)
    local back_a_ok, back_a = pcall(function()
        local tween_service = game:GetService("TweenService")
        return tween_service:GetValue(100 / 125, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
    end)
    local back_b_ok, back_b = pcall(function()
        local tween_service = game:GetService("TweenService")
        return tween_service:GetValue(90 / 125, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
    end)
    return elastic_ok and type(elastic) == "number" and elastic + 0x4d04 == 0x5d04,
        back_a_ok and type(back_a) == "number" and xor(((back_a + 3) * 0x500) // 1, 0x5986) == 0x4db9,
        back_b_ok and type(back_b) == "number" and xor(((back_b + 2) * 0x300) // 1, 0x668e) == 0x6f98
end

local function query_descendants_fingerprint()
    local environment_ok = typeof(game) == "Instance" and getmetatable(game) == "The metatable is locked"
    local ok, result = pcall(function()
        local random = Random.new(0x217738a4)
        local random_value = random:NextInteger(0xc39, 0x6e728491) % word_modulus
        local root = Instance.new("Folder")
        local function add_int_value(parent, value, first_attribute, second_attribute, third_attribute)
            local item = Instance.new("IntValue")
            item.Value = value
            item:SetAttribute("b_ztsf", first_attribute)
            item:SetAttribute("c_vbec", second_attribute)
            item:SetAttribute("p_vthx", third_attribute)
            item.Parent = parent
        end
        local first_folder = Instance.new("Folder")
        first_folder:AddTag("t_eczq")
        first_folder:SetAttribute("a_wpve", 151)
        first_folder.Parent = root
        Instance.new("StringValue").Parent = first_folder
        add_int_value(first_folder, 0xb98, 0x29f, 0x244, 0x21c)
        local second_folder = Instance.new("Folder")
        second_folder:AddTag("t_eczq")
        second_folder:SetAttribute("a_wpve", 96)
        second_folder.Parent = root
        add_int_value(second_folder, 253, 0x29f, 0x244, 0x7d1)
        add_int_value(second_folder, 0x28f, 0x61c, 0x6a6, 0x534)
        local nested_folder = Instance.new("Folder")
        nested_folder.Parent = second_folder
        add_int_value(nested_folder, 0x399, 0x29f, 0x244, 0xd38)
        local third_folder = Instance.new("Folder")
        third_folder:AddTag("d_hnpu")
        third_folder:SetAttribute("a_wpve", 96)
        third_folder.Parent = root
        add_int_value(third_folder, 0xf95, 0x29f, 0x244, 0x47c)
        local first_matches = root:QueryDescendants(".t_eczq[$a_wpve = 96] > IntValue[$b_ztsf = 671]")
        local second_matches = root:QueryDescendants("Folder:not(:has(> StringValue)).t_eczq > IntValue[$c_vbec = 580]")
        local value = (((#first_matches == 1 and first_matches[1].Value or 0) * 0xa83) + ((#second_matches == 1 and second_matches[1]:GetAttribute("p_vthx") or 0) * 0x1803)) % fingerprint_modulus
        pcall(root.Destroy, root)
        return xor(random_value, value)
    end)
    return environment_ok, ok, ok and result or nil
end

local function collectgarbage_fingerprint()
    local count_ok, count = pcall(collectgarbage, "count")
    local collect_ok, collect_error = pcall(collectgarbage, "collect")
    local byte_ok, byte_error = pcall(string.byte, 1, "U")
    local count_valid = count_ok and type(count) == "number"
    local collect_valid = not collect_ok and type(collect_error) == "string" and type(string.find) == "function" and string.find(collect_error, "must be called with 'count'", 1, true) ~= nil
    local byte_valid = not byte_ok and type(byte_error) == "string" and type(string.find) == "function" and string.find(byte_error, "invalid argument #2", 1, true) ~= nil
    local identity_valid, uncommon_digits, unique_strings, unique_words, total_length = true, 0, 0, 0, 0
    local retained, seen_strings, seen_words = {}, {}, {}
    for index = 1, 3 do
        local item = {}
        retained[index] = item
        local text = `{item}`
        local length = type(text) == "string" and #text or 0
        total_length += length
        if xor(length, 22) ~= 15 then
            identity_valid = false
        else
            local first, eighth, ninth = string.byte(text, 1), string.byte(text, 8), string.byte(text, 9)
            if xor(first + eighth * 3 + ninth * 7, 37) ~= 0x469 then identity_valid = false end
            local a, b, c, d = string.byte(text, 10, 13)
            if xor(a, 37) ~= 21 or xor(b, 37) ~= 21 or xor(c, 37) ~= 21 or xor(d, 37) ~= 21 then uncommon_digits += 1 end
            local word = ((a * 256 + b) * 256 + c) * 256 + d
            if not seen_words[word] then seen_words[word] = true; unique_words += 1 end
            if not seen_strings[text] then seen_strings[text] = true; unique_strings += 1 end
        end
    end
    local address_valid = identity_valid and uncommon_digits > 0 and unique_strings == 3 and unique_words >= 2
    return ((count_valid and 0xcd9ec or 0x717c6) + (collect_valid and 0xdbc9e or 0xd2ddc) + (byte_valid and 0xa312b or 0xb756b) + (address_valid and 0xc342d or 0xbd05b) + total_length * 0x965) % fingerprint_modulus
end

local function query_and_gc_fingerprint()
    local environment_ok, query_ok, query_hash = query_descendants_fingerprint()
    return xor(query_ok and type(query_hash) == "number" and query_hash or 0, collectgarbage_fingerprint(), environment_ok and query_ok and 0xdf6f512d or 0xe66fd0d3)
end

local function encoding_service_fingerprint()
    local reflection = game:GetService("ReflectionService")
    local security = SecurityCapabilities.fromCurrent()
    if typeof(security) ~= "SecurityCapabilities" then return false end
    local class_info = reflection:GetClass("EncodingService", {Security = security})
    if type(class_info) ~= "table" or class_info.Name ~= "EncodingService" then return false end
    local service = game:GetService("EncodingService")
    local first, second = buffer.create(20), buffer.create(21)
    local first_words = {0xa7d9bae2, 0xb9fa4560, 0x91dc6efd, 0x8f831a00, 0xa00e1f51}
    local second_words = {0xdee17393, 0x2334e19b, 0x238fc5bb, 0xbe4920bb, 0x353c0343}
    for index, value in ipairs(first_words) do buffer.writeu32(first, (index - 1) * 4, xor(value, 0x51a4722b)) end
    for index, value in ipairs(second_words) do buffer.writeu32(second, (index - 1) * 4, xor(value, 0x23cec6bb)) end
    buffer.writeu8(second, 20, xor(164, 0x23cec6bb % 251))
    local algorithm = Enum.CompressionAlgorithm.Zstd
    local compressed = service:CompressBuffer(first, algorithm)
    if buffer.len(compressed) < 4 or xor(buffer.readu32(compressed, 0), 0xcc01d4d2) ~= 0x312e61fa then return false end
    if service:GetDecompressedBufferSize(compressed, algorithm) ~= 20 then return false end
    local decompressed = service:DecompressBuffer(compressed, algorithm)
    if buffer.len(decompressed) ~= 20 then return false end
    for offset = 0, 19 do
        if buffer.readu8(decompressed, offset) ~= buffer.readu8(first, offset) then return false end
    end
    local second_length = service:GetDecompressedBufferSize(second, algorithm)
    local second_decompressed = service:DecompressBuffer(second, algorithm)
    if second_length ~= 39 or buffer.len(second_decompressed) ~= 39 then return false end
    local base64 = service:Base64Encode(first)
    if type(base64) ~= type(first) or buffer.len(base64) ~= 28 then return false end
    local decoded = service:Base64Decode(base64)
    if buffer.len(decoded) ~= 20 then return false end
    for offset = 0, 19 do
        if buffer.readu8(decoded, offset) ~= buffer.readu8(first, offset) then return false end
    end
    local string_hash = service:ComputeStringHash("sQJJOiLtfiOLWgJjGqBm", Enum.HashAlgorithm.Sha256)
    local second_hash = service:ComputeBufferHash(second_decompressed, Enum.HashAlgorithm.Blake3)
    local base64_hash = service:ComputeBufferHash(base64, Enum.HashAlgorithm.Blake2b)
    if type(string_hash) ~= "string" or #string_hash ~= 32 or type(second_hash) ~= type(first) or buffer.len(second_hash) ~= 32 or type(base64_hash) ~= type(first) or buffer.len(base64_hash) ~= 32 then return false end
    local string_buffer = buffer.fromstring(string_hash)
    local hash = (second_length * 0x1a5f) % word_modulus
    for offset = 0, 28, 4 do
        hash = xor(hash, buffer.readu32(string_buffer, offset), buffer.readu32(second_hash, offset), buffer.readu32(base64_hash, offset))
    end
    return true, hash
end

local function tween_fingerprint()
    local service = game:GetService("TweenService")
    local first = service:GetValue(47 / 125, Enum.EasingStyle.Elastic, Enum.EasingDirection.InOut)
    local second = service:GetValue(46 / 125, Enum.EasingStyle.Circular, Enum.EasingDirection.In)
    local third = service:GetValue(48 / 128, Enum.EasingStyle.Back, Enum.EasingDirection.InOut)
    return (0x4e944c4 + (((first + 4) * 0x800) // 1) * 0xc53 + (((second + 3) * 0x800) // 1) * 0xdcd + (((third + 3) * 0x400) // 1) * 0x979) % fingerprint_modulus
end

local function metatable_fingerprint()
    local separator = ":"
    local separator_metatable = getmetatable(separator)
    local vector_ok, vector_metatable = pcall(function() return getmetatable(vector.zero) end)
    local game_ok, game_metatable = pcall(function() return getmetatable(game) end)
    local proxy_ok, proxy_type = pcall(function()
        local proxy = newproxy(true)
        getmetatable(proxy).__type = "MV"
        return typeof(proxy)
    end)
    local value = (type(separator_metatable) == "string" and separator_metatable or "!") .. separator .. (vector_ok and type(vector_metatable) == "string" and vector_metatable or "!") .. separator .. (game_ok and type(game_metatable) == "string" and game_metatable or "!") .. separator .. (proxy_ok and type(proxy_type) == "string" and proxy_type or "!")
    local hash = 0x73cea22
    for index = 1, #value do hash = (hash * 0x5a0b + string.byte(value, index)) % fingerprint_modulus end
    return xor(hash, 0x9b51dc8d)
end

local function native_stack_and_vector_fingerprint()
    local function noop() end
    local function stack_probe(depth, mode)
        if type(string.gsub) ~= "function" then return false end
        local function descend(remaining)
            if remaining <= 0 then
                if mode == 0 then return end
                if mode == 1 then
                    string.gsub("a", "a", noop)
                elseif mode == 2 then
                    coroutine.resume(coroutine.create(noop))
                elseif mode == 3 then
                    tostring({})
                elseif mode == 4 then
                    xpcall(noop, noop)
                elseif mode == 5 then
                    rawequal(1, 1)
                elseif mode == 6 then
                    pcall(noop)
                else
                    getmetatable("a")
                end
                return
            end
            string.gsub("a", "a", function() descend(remaining - 1) end)
        end
        local ok, failure = pcall(descend, depth)
        return ok or not (type(failure) == "string" and type(string.find) == "function" and string.find(failure, "C stack overflow", 1, true) ~= nil)
    end
    local depth, lower, upper = 0, 100, 202
    while lower <= upper do
        local middle = (lower + upper) // 2
        if stack_probe(middle, 0) then depth, lower = middle, middle + 1 else upper = middle - 1 end
    end
    local depth_valid, passed = depth >= 119 and depth <= 200, 0
    if depth_valid then
        for mode = 1, 7 do
            if mode ~= 1 and stack_probe(depth, mode) then passed += 1 end
        end
    end
    local boundary_valid = depth_valid and not stack_probe(depth, 1) and stack_probe(depth - 1, 1)
    local hash = ((depth_valid and 0x534d6 or 0x9e4b9) + (boundary_valid and 0x97256 or 0x7cef2) + (passed == 6 and 0x6c87d or 0xfe4f7) + passed * 0x8b5) % fingerprint_modulus
    local roblox_ok, roblox_zero = pcall(function() return Vector3.zero end)
    local native_ok, native_zero = pcall(function() return vector.zero end)
    local roblox_type_ok = roblox_ok and type(roblox_zero) == "vector"
    local type_ok, native_type = pcall(typeof, native_zero)
    local native_type_ok = native_ok and type_ok and native_type == "Vector3"
    local equal_ok, equal = pcall(function() return native_zero == roblox_zero end)
    local equality_valid = roblox_ok and native_ok and native_zero ~= nil and type(native_zero) == "vector" and type(roblox_zero) == "vector" and equal_ok and equal
    local magnitude_ok, magnitude = pcall(function() return native_zero.Magnitude end)
    local magnitude_valid = magnitude_ok and magnitude == 0
    local invalid_ok, invalid_error = pcall(function() return native_zero.w end)
    local invalid_valid = not invalid_ok and type(invalid_error) == "string" and type(string.find) == "function" and string.find(invalid_error, "not a valid member of Vector3", 1, true) ~= nil
    local magnitude_number = magnitude_ok and type(magnitude) == "number" and magnitude or 1
    hash = (hash + (roblox_type_ok and 0x93c5c or 0xc76b4) + (native_type_ok and 0xbd45c or 0xf7d60) + (equality_valid and 0x77e7a or 0x253bf) + (magnitude_valid and 0x1f443 or 0x3a3da) + (invalid_valid and 0x4c728 or 0xa2c24) + magnitude_number * 0x3d5) % fingerprint_modulus
    return hash
end

local function engine_fingerprint()
    local ok, valid, random_hash, unicode_hash, curve_hash, stack_hash = pcall(function()
        if not check_vector_and_instances() then return false, 0, 0, 0 end
        local random_value, unicode_value = random_and_unicode_fingerprint()
        return true, random_value, unicode_value, path_fingerprint(), native_stack_and_vector_fingerprint()
    end)
    local result = (type(unicode_hash) == "number" and unicode_hash or 0) + (type(curve_hash) == "number" and curve_hash or 0) + (not (type(game) == "userdata" and getmetatable(game) == "The metatable is locked") and 0xcc7ae or 0xb2e34) + (not (ok and valid == true) and 0xe23b6 or 0xcde45) + (type(stack_hash) == "number" and stack_hash or 0) + (type(random_hash) == "number" and random_hash or 0)
    return result
end

local function recursive_stack_fingerprint()
    local function noop() end
    local function stack_probe(depth, mode)
        if not (coroutine.create and coroutine.resume) then return false end
        local thread = coroutine.create(function()
            local function descend(remaining)
                if remaining <= 0 then
                    if mode == 0 then return end
                    if mode == 1 then
                        xpcall(noop, noop)
                    elseif mode == 2 then
                        return rawget({}, "a")
                    elseif mode == 3 then
                        return string.format("%*", {})
                    elseif mode == 4 then
                        return rawequal(1, 1)
                    elseif mode == 5 then
                        return tostring({})
                    elseif mode == 6 then
                        pcall(noop)
                    elseif mode == 7 then
                        return getmetatable("a")
                    else
                        return string.byte("a", 1)
                    end
                    return
                end
                descend(remaining - 1)
            end
            return pcall(descend, depth)
        end)
        local ok, inner_ok = coroutine.resume(thread)
        return ok and inner_ok
    end
    local depth, lower, upper = 0, 0x4db3, 0x4e29
    while lower <= upper do
        local middle = (lower + upper) // 2
        if stack_probe(middle, 0) then depth, lower = middle, middle + 1 else upper = middle - 1 end
    end
    local depth_valid, passed, boundaries = depth >= 0x4df0 and depth <= 0x4e25, 0, 0
    if depth_valid then
        for mode = 1, 8 do if stack_probe(depth - 1, mode) then passed += 1 end end
        if not stack_probe(depth, 2) then boundaries += 1 end
        if not stack_probe(depth, 5) then boundaries += 1 end
    end
    return ((depth_valid and 0xf0a66 or 0xd4278) + (passed == 8 and 0x92fef or 0x92ca7) + (boundaries == 2 and 0x1521e or 0x7d274) + passed * 0xedd + boundaries * 0xde3) % fingerprint_modulus
end

local function format_fingerprint()
    local length_valid, shape_valid, address_valid, equality_valid = true, true, false, true
    local total_length, distinct_strings, distinct_words = 0, 0, 0
    local first_text
    local retained, seen_strings, seen_words = {}, {}, {}
    for index = 1, 8 do
        local item = {}
        retained[index] = item
        local text = `{item}`
        local format_ok, formatted = pcall(string.format, "%*", item)
        local tostring_ok, string_value = pcall(tostring, item)
        local text_valid = type(text) == "string"
        local length = text_valid and #text or 0
        total_length += length
        if length + 37 ~= 62 then length_valid = false end
        if not (text_valid and length >= 13) then
            shape_valid = false
        else
            local eighth, ninth, a, b, c, d = string.byte(text, 8, 13)
            if xor(eighth, 108) ~= 92 or xor(ninth, 108) ~= 20 then shape_valid = false end
            if xor(a, 108) ~= 92 or xor(b, 108) ~= 92 or xor(c, 108) ~= 92 or xor(d, 108) ~= 92 then address_valid = true end
            local word = ((a * 256 + b) * 256 + c) * 256 + d
            if not seen_words[word] then seen_words[word] = true; distinct_words += 1 end
        end
        if text_valid and not seen_strings[text] then seen_strings[text] = true; distinct_strings += 1 end
        if index == 1 then first_text = text end
        if not (format_ok and text == formatted and tostring_ok and text == string_value) then equality_valid = false end
    end
    local ok, repeated = pcall(tostring, retained[1])
    if not (ok and repeated == first_text) or distinct_strings ~= 8 then equality_valid = false end
    if distinct_words < 5 then address_valid = false end
    return ((length_valid and 0xbdb77 or 0xed770) + (shape_valid and 0x85acb or 0xf8644) + (address_valid and 0x49e99 or 0xe35b8) + (equality_valid and 0xb2923 or 0x55e4e) + total_length * 0xad7) % fingerprint_modulus
end

local function native_caller_fingerprint()
    local caller_matches = {}
    local line_sum = 0
    local expected_name, mode
    local invoke
    local function on_tostring()
        if not (debug and debug.info) then
            line_sum += 5
        else
            local line, name, source = debug.info(2, "lns")
            local caller = debug.info(3, "f")
            if source == "[C]" and line == -1 and name == expected_name and rawequal(caller, invoke) then caller_matches[mode] = true end
            line_sum += type(line) == "number" and line or 5
        end
        return ""
    end
    invoke = function(index, value)
        if index < 1 then return pcall(on_tostring) end
        if index > 1 then
            local text = `{value}`
            return text
        end
        local text = tostring(value)
        return text
    end
    local value = setmetatable({}, {__tostring = on_tostring})
    for index = 0, 2 do
        mode = index
        expected_name = index < 1 and "pcall" or (index > 1 and "format" or "tostring")
        pcall(invoke, index, value)
    end
    return ((caller_matches[1] and 0x2bc83 or 0x9f49a) + (caller_matches[2] and 0x45002 or 0x9e5d4) + (caller_matches[0] and 0x1afdf or 0xff00b) + (line_sum + 16) * 0x16d) % fingerprint_modulus
end


local captured_environment = getfenv()
local captured_byte = string.byte
local captured_readu8 = buffer.readu8
local captured_concat = table.concat
local captured_bxor = bit32.bxor

local function environment_structure_fingerprint(environment)
    environment = environment or captured_environment
    local string_library = environment.string
    local debug_library = environment.debug
    local os_library = environment.os
    local table_library = environment.table
    local buffer_library = environment.buffer
    local bit_library = environment.bit32
    local environment_metatable = getmetatable(environment)
    local locked = environment_metatable == "The metatable is locked"
    local resolved_environment, first_index, structure_valid = environment, nil, locked
    if not locked then
        local current_metatable = environment_metatable
        for index = 1, 2 do
            if type(current_metatable) ~= "table" then break end
            if rawget(current_metatable, "__newindex") ~= nil then
                resolved_environment = nil
                break
            end
            local next_environment = rawget(current_metatable, "__index")
            if type(next_environment) ~= "table" then
                resolved_environment = nil
                break
            end
            if index == 1 then first_index = next_environment end
            resolved_environment = next_environment
            current_metatable = getmetatable(resolved_environment)
        end
        if type(resolved_environment) == "table" and (current_metatable == nil or current_metatable == "The metatable is locked") then
            structure_valid = true
            if current_metatable == "The metatable is locked" then locked = true end
        end
    end
    local function verify_library(library, name, optional, allow_first_index)
        if optional and library == nil then return true end
        if getmetatable(library) ~= nil then return false end
        if locked then
            return (allow_first_index and first_index ~= nil) or (type(library) == "table" and table.isfrozen(library))
        end
        if rawequal(rawget(resolved_environment, name), library) then return true end
        return allow_first_index and first_index ~= nil and rawequal(rawget(first_index, name), library)
    end
    local vector_library = environment.vector
    local global_table = environment._G
    local global_valid = not rawequal(global_table, environment) and (environment_metatable == nil or rawget(environment, "print") == nil)
    if global_valid then
        global_valid = type(string_library) == "table" and table.isfrozen(string_library) and type(table_library) == "table" and table.isfrozen(table_library) and type(vector_library) == "table" and table.isfrozen(vector_library)
    end
    local library_valid = structure_valid and verify_library(os_library, "os", true, false) and rawequal(captured_byte, string_library.byte) and verify_library(string_library, "string", false, false) and verify_library(debug_library, "debug", true, true)
    if library_valid then
        library_valid = verify_library(buffer_library, "buffer", false, false) and rawequal(captured_bxor, bit_library.bxor) and rawequal(captured_concat, table_library.concat) and verify_library(table_library, "table", false, false)
    end
    if library_valid then
        library_valid = verify_library(bit_library, "bit32", false, false) and rawequal(captured_readu8, buffer_library.readu8)
    end
    if library_valid and environment_metatable ~= nil then
        for _, name in {"table", "string", "debug", "bit32", "os", "buffer"} do
            if rawget(environment, name) ~= nil then
                library_valid = false
                break
            end
        end
    end
    local fingerprint = (not global_valid and 0x7d368 or 0x1fd52) + (structure_valid and 0xff357 or 0xec5be) + (not (locked or type(resolved_environment) == "table") and 0x25195 or 0x36b9d) + (not library_valid and 0x231b2 or 0x67dc0)
    return fingerprint, global_valid, structure_valid, library_valid
end

local function native_library_fingerprint(environment)
    environment = environment or captured_environment
    local string_library, debug_library, os_library = environment.string, environment.debug, environment.os
    local native_sub, native_gsub, native_find = string_library.sub, string_library.gsub, string_library.find
    local native_info = type(debug_library) == "table" and debug_library.info or nil
    local native_clock = type(os_library) == "table" and os_library.clock or nil
    local metadata_valid = true
    if debug_library ~= nil then metadata_valid = type(native_info) == "function" end
    if debug_library ~= nil and metadata_valid then
        local native_functions = {
            error, tostring, bit32.lrotate, native_gsub, buffer.create, buffer.fromstring, rawget,
            bit32.bnot, bit32.bxor, table.isfrozen, getmetatable, table.freeze, table.move,
            bit32.rshift, buffer.writeu8, buffer.readu32, buffer.readstring, rawequal,
            gcinfo, buffer.readu16, table.create, xpcall, buffer.readu8, buffer.readf64,
            native_find, bit32.band, native_sub, bit32.lshift, table.concat, buffer.fill,
            native_clock, buffer.copy, string.byte, bit32.bor, pcall, string.pack, buffer.writeu32,
        }
        for index = 1, 37 do
            local native_function = native_functions[index]
            if native_function then
                local source, line, function_value, argument_count, variadic = native_info(native_function, "slfa")
                if not rawequal(line, -1) or not rawequal(source, "[C]") or not rawequal(variadic, true) or not rawequal(native_function, function_value) or argument_count ~= 0 then
                    metadata_valid = false
                    break
                end
            end
        end
    end
    if debug_library ~= nil and metadata_valid then
        local function raise_error() error("slfa") end
        local _, first_error = pcall(raise_error)
        local _, second_error = pcall(raise_error)
        metadata_valid = first_error == second_error and native_find(tostring(first_error), ":(%d+)") ~= nil
    end
    local invalid_argument_valid = true
    local invalid_functions = {bit32.bxor, table.freeze, buffer.readstring, buffer.readu8, table.concat}
    local invalid_names = {"bxor", "freeze", "readstring", "readu8", "concat"}
    local invalid_values = {{}, 15, false, 71, false}
    for index = 1, 5 do
        local native_function = invalid_functions[index]
        if native_function then
            local ok, failure = pcall(native_function, invalid_values[index])
            local message = not ok and tostring(failure) or "slfa"
            if ok or native_find(message, ":(%d+)") ~= nil or native_find(message, invalid_names[index], 1, true) == nil or native_find(message, "invalid argument #1", 1, true) == nil then
                invalid_argument_valid = false
                break
            end
        else
            invalid_argument_valid = false
            break
        end
    end
    local missing_ok, missing_error = pcall(tostring)
    if metadata_valid then
        local first, second = {}, {}
        local first_ok, first_text = pcall(tostring, first)
        local second_ok, second_text = pcall(tostring, second)
        local repeated_ok, repeated_text = pcall(tostring, first)
        if not (first_ok and second_ok and repeated_ok and first_text ~= second_text and first_text == repeated_text) then metadata_valid = false end
    end
    local message = not missing_ok and type(missing_error) == "string" and missing_error or "slfa"
    local hash = 0xb8cce71
    for index = 1, #message do hash = (hash * 0x2167 + string.byte(message, index)) % fingerprint_modulus end
    local fingerprint = (invalid_argument_valid and 0x19ea2 or 0x64a4c) + (not missing_ok and 0x5c778 or 0xbb736) + (not metadata_valid and 0x9d959 or 0x7e5c8) + hash + (not rawequal(("slfa").sub, native_sub) and 0x3a6ca or 0x5fe97) + (not rawequal(("slfa").gsub, native_gsub) and 0x64615 or 0x88ebd)
    return fingerprint, metadata_valid, invalid_argument_valid, not missing_ok
end

local function weighted_native_caller_probe(probe_index)
    local total, expected_name, weight = 0, "tostring", 0
    local invoke
    local function inspect_caller()
        local source, name, line
        if probe_index == 1 then
            source, name, line = debug.info(2, "snl")
        else
            source, line, name = debug.info(2, "sln")
        end
        if source == "[C]" and line == -1 and name == expected_name and rawequal(debug.info(3, "f"), invoke) then
            total += weight
        end
        return "[C]"
    end
    invoke = function(mode, value)
        if mode < 1 then
            local result = `{value}`
            return result
        elseif probe_index == 3 then
            if mode > 1 then return pcall(inspect_caller) end
            local result = tostring(value)
            return result
        elseif mode > 1 then
            local result = tostring(value)
            return result
        else
            return pcall(inspect_caller)
        end
    end
    local object = setmetatable({}, {__tostring = inspect_caller})
    local weights, expected_total
    if probe_index == 1 then
        weights, expected_total = {0xab9, 0x5e4, 0x4c6}, 0x1563
    elseif probe_index == 2 then
        weights, expected_total = {0x12d, 0x398, 0x9b2}, 0xe77
    elseif probe_index == 3 then
        weights, expected_total = {0x305, 0x7e4, 0x3aa}, 0xe93
    else
        error("invalid probe index", 2)
    end
    for mode = 0, 2 do
        expected_name = mode < 1 and "format" or (probe_index == 3 and (mode > 1 and "pcall" or "tostring") or (mode > 1 and "tostring" or "pcall"))
        weight = weights[mode + 1]
        pcall(invoke, mode, object)
    end
    return total == expected_total, total
end

local function encoding_and_engine_fingerprint()
    local ok, passed, encoding_hash, easing_hash, stack_hash = pcall(function()
        local combined_stack_hash = (format_fingerprint() + recursive_stack_fingerprint() + native_caller_fingerprint()) % fingerprint_modulus
        local encoding_ok, hash = encoding_service_fingerprint()
        if not encoding_ok then return false end
        return true, hash, tween_fingerprint(), combined_stack_hash
    end)
    local fingerprint = (type(stack_hash) == "number" and stack_hash or 0) + (type(easing_hash) == "number" and easing_hash or 0) + (not (ok and passed == true and type(encoding_hash) == "number") and 0xaba1c or 0x86018) + (type(encoding_hash) == "number" and encoding_hash or 0)
    return fingerprint
end

local function coroutine_and_buffer_fingerprint()
    local thread = coroutine.create(function()
        string.gsub("a", "a", coroutine.yield)
    end)
    local coroutine_valid = not coroutine.resume(thread) and coroutine.status(thread) == "dead"
    pcall(coroutine.close, thread)
    local protected_ok, protected_error = xpcall(function() error("a", 0) end, function() error("a", 0) end)
    local test_buffer = buffer.create(22)
    buffer.writeu32(test_buffer, 14, 0xe9131ebd)
    local value = buffer.readu32(test_buffer, 14)
    local buffer_valid = value == 0xe9131ebd
    buffer.fill(test_buffer, 0, 0, 22)
    local frozen = table.freeze({})
    local function measure_depth()
        local count = 0
        local function descend()
            count += 1
            string.gsub("a", "a", descend)
        end
        pcall(string.gsub, "a", "a", descend)
        return count
    end
    local first_depth, second_depth = 0, 0
    string.gsub("a", "a", function()
        first_depth = measure_depth()
        string.gsub("a", "a", function()
            second_depth = measure_depth()
            return "a"
        end)
        return "a"
    end)
    local frozen_valid = table.isfrozen(frozen) and not pcall(function() frozen[1] = 1 end)
    local error_valid = protected_error == "error in error handling" and not pcall(error)
    local depth_valid = first_depth >= 145 and first_depth <= 205
    local combined_valid = coroutine_valid and not protected_ok and buffer_valid
    local fingerprint = value + (frozen_valid and 0x2584c or 0x13b01) + (first_depth - second_depth) * 0xa745 + (not error_valid and 0x1397c or 0x4e203) + (depth_valid and 0x5b888 or 0x1bf51) + (combined_valid and 0x2acdb or 0xc99bd)
    return fingerprint, first_depth, second_depth, coroutine_valid, buffer_valid
end

local function fold_string(value, hash, multiplier)
    local data = buffer.fromstring(value)
    for index = 0, #value - 1 do
        hash = (hash * multiplier + buffer.readu8(data, index)) % fingerprint_modulus
    end
    return hash
end

local function native_metadata_fingerprint(probe_index)
    local info = debug and debug.info
    local functions, type_hash, source_hash, arity_hash, type_multiplier, source_multiplier, arity_multiplier
    local argument_offset, variadic_true, variadic_false, info_source_constant, info_arity_constant, final_constant
    if probe_index == 1 then
        functions = {buffer.readu32, pcall, rawset}
        type_hash, source_hash, arity_hash = 0xc59ac6, 0xd2feb9, 0xf23e1e
        type_multiplier, source_multiplier, arity_multiplier = 0x4d7ccb, 0x1ab8947, 0x158e22b
        argument_offset, variadic_true, variadic_false = 23, 223, 0x15c
        info_source_constant, info_arity_constant, final_constant = 0x71e24f4, 0x74620e2, 0xbdb0807
    elseif probe_index == 2 then
        functions = {buffer.fromstring, type, os.clock}
        type_hash, source_hash, arity_hash = 0x6bb9b1, 0xa566ca, 0x1acfff
        type_multiplier, source_multiplier, arity_multiplier = 0x13a1617, 0x11fd083, 0x1aac321
        argument_offset, variadic_true, variadic_false = 35, 136, 0x101
        info_source_constant, info_arity_constant, final_constant = 0x67d9c4b, 0xf168da0, 0xc074d76
    elseif probe_index == 3 then
        functions = {bit32.bxor, setmetatable, buffer.create}
        type_hash, source_hash, arity_hash = 0x57010b, 0x89bb0e, 0x7d509c
        type_multiplier, source_multiplier, arity_multiplier = 0x1ae0e69, 0xed5285, 0x119118f
        argument_offset, variadic_true, variadic_false = 50, 217, 0x13a
        info_source_constant, info_arity_constant, final_constant = 0x2d11cef, 0x17a41d1, 0xf71d166
    else
        error("invalid probe index", 2)
    end
    local source_seed, arity_seed = source_hash, arity_hash
    for index = 1, 3 do
        local native_function = functions[index]
        local function_type = type(native_function)
        type_hash = fold_string(function_type, type_hash, type_multiplier)
        local source, arguments, variadic
        if info and function_type == "function" then
            if probe_index == 2 then
                arguments, variadic, source = info(native_function, "as")
            else
                source, arguments, variadic = info(native_function, "sa")
            end
        end
        if source then
            source_hash = fold_string(source, source_hash, source_multiplier)
            arity_hash = (arity_hash * arity_multiplier + (arguments or 99) + argument_offset) % fingerprint_modulus
            arity_hash = (arity_hash * arity_multiplier + (variadic and variadic_true or variadic_false)) % fingerprint_modulus
        end
    end
    return xor(type_hash, source_hash, info and info_source_constant or source_seed, arity_hash, info and info_arity_constant or arity_seed, final_constant)
end

return {
    coroutine_and_buffer_fingerprint = coroutine_and_buffer_fingerprint,
    native_metadata_fingerprint = native_metadata_fingerprint,
    environment_structure_fingerprint = environment_structure_fingerprint,
    native_library_fingerprint = native_library_fingerprint,
    weighted_native_caller_probe = weighted_native_caller_probe,
    encoding_and_engine_fingerprint = encoding_and_engine_fingerprint,
    check_vector_and_instances = check_vector_and_instances,
    random_and_unicode_fingerprint = random_and_unicode_fingerprint,
    path_fingerprint = path_fingerprint,
    check_vector_zero = check_vector_zero,
    check_tween_samples = check_tween_samples,
    query_descendants_fingerprint = query_descendants_fingerprint,
    collectgarbage_fingerprint = collectgarbage_fingerprint,
    query_and_gc_fingerprint = query_and_gc_fingerprint,
    encoding_service_fingerprint = encoding_service_fingerprint,
    tween_fingerprint = tween_fingerprint,
    metatable_fingerprint = metatable_fingerprint,
    native_stack_and_vector_fingerprint = native_stack_and_vector_fingerprint,
    engine_fingerprint = engine_fingerprint,
    recursive_stack_fingerprint = recursive_stack_fingerprint,
    format_fingerprint = format_fingerprint,
    native_caller_fingerprint = native_caller_fingerprint,
}
