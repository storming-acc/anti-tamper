local snowveil_antitamper = {}

local bit_bxor = bit32.bxor
local bit_band = bit32.band
local bit_bor = bit32.bor
local bit_lshift = bit32.lshift
local bit_rshift = bit32.rshift
local bit_lrotate = bit32.lrotate
local bit_extract = bit32.extract

local uint32_mod = 4294967296
local feedback_mod = 16777216
local adler_mod = 65521
local poly1305_limb_base = 8192

local function xorshift32_next(state: number): number
	state = bit_bxor(state, bit_lshift(state, 13))
	state = bit_bxor(state, bit_rshift(state, 17))
	return bit_bxor(state, bit_lshift(state, 5))
end

local function rolling_mix_hash(length: number, read_byte: (number) -> number, seed: number, shift_left: number, shift_right: number, addend: number, zero_fallback: number?): number
	local state = seed
	for index = 1, length do
		state = bit_bxor(state, read_byte(index))
		state = bit_bxor(state, bit_lshift(state, shift_left))
		state = bit_bxor(state, bit_rshift(state, shift_right))
		state = bit_band(state + addend, 0xffffffff)
	end
	if zero_fallback and state == 0 then
		return zero_fallback
	end
	return state
end

local function hash_string(data: string, seed: number, shift_left: number, shift_right: number, addend: number, zero_fallback: number?): number
	return rolling_mix_hash(#data, function(i) return string.byte(data, i) end, seed, shift_left, shift_right, addend, zero_fallback)
end

local function hash_buffer(buf: buffer, offset: number, length: number, seed: number): number
	return rolling_mix_hash(length, function(i) return buffer.readu8(buf, offset + i - 1) end, seed, 5, 7, 2654435769)
end

function snowveil_antitamper.adler32(data: string): number
	local low, high = 1, 0
	for index = 1, #data do
		low = (low + string.byte(data, index)) % adler_mod
		high = (high + low) % adler_mod
	end
	return high * 65536 + low
end

function snowveil_antitamper.djb2_step(current_hash: number, value: number): number
	return (current_hash * 33 + value) % uint32_mod
end

local function decode_base_n_word(chunk: string, offset: number, decode_map: { [string]: number }, base: number): number
	local value = 0
	for index = 0, 4 do
		local digit = decode_map[string.sub(chunk, offset + index, offset + index)]
		if digit == nil then
			error(nil :: any, 0)
		end
		value = value * base + digit
	end
	if value > 4294967295 then
		error(nil :: any, 0)
	end
	return value
end

local function decrypt_128byte_stream(cipher_bytes: string, byte_length: number, compute_block_seed: (number) -> number, zero_error_args: boolean): string
	local out_chars: { string } = table.create(byte_length)
	local feedback, block_index, cursor = 0, 0, 1

	while cursor <= byte_length do
		local prng = compute_block_seed(block_index)
		if type(prng) ~= "number" or prng <= 0 or prng % 1 ~= 0 then
			if zero_error_args then error() else error(nil :: any, 0) end
		end
		prng = bit_bxor(prng, ((block_index % uint32_mod) * 65599) % uint32_mod)

		local remaining = 128
		while remaining > 0 and cursor <= byte_length do
			prng = xorshift32_next(prng)
			local cipher_byte = string.byte(cipher_bytes, cursor)
			out_chars[cursor] = string.char(bit_bxor(cipher_byte, bit_band(bit_bxor(prng, feedback), 255)))
			feedback = (feedback * 31 + cipher_byte) % feedback_mod
			cursor += 1
			remaining -= 1
		end
		block_index += 1
	end

	return table.concat(out_chars)
end

function snowveil_antitamper.decode_layer1(encoded_payload: string, alphabet_64: string, loader_override: ((string) -> (...any))?): string?
	local compile_chunk = loader_override or loadstring or (load :: any)
	if type(compile_chunk) ~= "function" then
		return nil
	end
	if #alphabet_64 ~= 64 then
		error("invalid layer 1 alphabet length", 0)
	end

	local decode_map: { [number]: number } = {}
	for index = 1, 64 do
		decode_map[string.byte(alphabet_64, index)] = index - 1
	end

	local fold_a = hash_string(alphabet_64, 2654435769, 5, 7, 2654435769, 2654435769)
	local fold_b = hash_string(alphabet_64, 2246822507, 5, 7, 2654435769, 2654435769)
	local prng_state = bit_bxor(fold_a, fold_b)

	local accumulator, bit_count, feedback = 0, 0, 0
	local output_bytes: { string } = {}

	for index = 1, #encoded_payload do
		local digit = decode_map[string.byte(encoded_payload, index)]
		if digit == nil then
			error("invalid character in layer 1 payload", 0)
		end
		accumulator = accumulator * 64 + digit
		bit_count += 6
		if bit_count >= 8 then
			bit_count -= 8
			local cipher_byte = bit_band(bit_rshift(accumulator, bit_count), 255)
			accumulator = bit_band(accumulator, bit_lshift(1, bit_count) - 1)
			prng_state = xorshift32_next(prng_state)
			output_bytes[#output_bytes + 1] = string.char(bit_bxor(cipher_byte, bit_band(bit_bxor(prng_state, feedback), 255)))
			feedback = (feedback * 31 + cipher_byte) % feedback_mod
		end
	end

	return table.concat(output_bytes)
end

local function build_shuffled_alphabet(alphabet_base: number, shuffle_seed: number): { [string]: number }
	local pool: { string } = {}
	for code = 33, 126 do
		if code ~= 34 and code ~= 92 then
			pool[#pool + 1] = string.char(code)
		end
	end

	local prng = shuffle_seed
	for index = #pool, 2, -1 do
		prng = xorshift32_next(prng)
		local swap_index = (prng % index) + 1
		pool[index], pool[swap_index] = pool[swap_index], pool[index]
	end

	local decode_map: { [string]: number } = {}
	for index = 1, alphabet_base do
		decode_map[pool[index]] = index - 1
	end
	return decode_map
end

function snowveil_antitamper.decode_layer2_chunks(chunks: { string }, expected_chunk_count: number, total_chars: number, expected_word_count: number, alphabet_base: number, shuffle_seed: number): buffer
	if type(chunks) ~= "table" or #chunks ~= expected_chunk_count then
		error(nil :: any, 0)
	end
	local seen_keys = 0
	for key in pairs(chunks) do
		if type(key) ~= "number" or key < 1 or key > expected_chunk_count or key % 1 ~= 0 then
			error(nil :: any, 0)
		end
		seen_keys += 1
	end
	if seen_keys ~= expected_chunk_count then
		error(nil :: any, 0)
	end

	local decode_map = build_shuffled_alphabet(alphabet_base, shuffle_seed)
	local word_count = 0
	for chunk_index = 1, #chunks do
		local chunk = chunks[chunk_index]
		local expected_len = math.min(2040, total_chars - (chunk_index - 1) * 2040)
		if type(chunk) ~= "string" or #chunk ~= expected_len or (#chunk % 5) ~= 0 then
			error(nil :: any, 0)
		end
		word_count += #chunk / 5
	end
	if word_count ~= expected_word_count then
		error(nil :: any, 0)
	end

	local out_buf = buffer.create(word_count * 4)
	local write_offset = 0
	for chunk_index = 1, #chunks do
		local chunk = chunks[chunk_index]
		for cursor = 1, #chunk, 5 do
			buffer.writeu32(out_buf, write_offset, decode_base_n_word(chunk, cursor, decode_map, alphabet_base))
			write_offset += 4
		end
	end
	return out_buf
end

local function chacha20_quarter_round(state: { number }, a: number, b: number, c: number, d: number)
	state[a] = (state[a] + state[b]) % uint32_mod
	state[d] = bit_lrotate(bit_bxor(state[d], state[a]), 16)
	state[c] = (state[c] + state[d]) % uint32_mod
	state[b] = bit_lrotate(bit_bxor(state[b], state[c]), 12)
	state[a] = (state[a] + state[b]) % uint32_mod
	state[d] = bit_lrotate(bit_bxor(state[d], state[a]), 8)
	state[c] = (state[c] + state[d]) % uint32_mod
	state[b] = bit_lrotate(bit_bxor(state[b], state[c]), 7)
end

local default_l2b_round_schedule: { { number } } = {
	{ 1, 13, 9, 5 }, { 11, 7, 3, 15 }, { 6, 2, 14, 10 }, { 16, 12, 8, 4 },
	{ 6, 13, 8, 15 }, { 1, 12, 3, 10 }, { 16, 7, 14, 5 }, { 11, 2, 9, 4 },
}

function snowveil_antitamper.decrypt_layer2b_buffer(cipher_buf: buffer, key_state: { number }, initial_feedback: number, payload_size: number, round_schedule: { { number } }?): buffer
	local schedule = round_schedule or default_l2b_round_schedule
	local total_size = buffer.len(cipher_buf)
	local feedback = initial_feedback
	local working_state = table.create(16, 0)

	for block_offset = 0, total_size - 1, 64 do
		local block_index = block_offset / 64 + 1
		key_state[4] = block_index

		local mix_state = bit_bxor(bit_lrotate(feedback, 13), block_index, 3143863005)
		local vec_key = Vector3.new(bit_extract(feedback, 0, 6) - 31, bit_extract(feedback, 6, 6) - 31, bit_extract(feedback, 12, 6) - 31)
		local vec_ctrl = Vector3.new(bit_extract(mix_state, 0, 6) - 31, bit_extract(mix_state, 6, 6) - 31, bit_extract(mix_state, 12, 6) - 31)

		local dot_val = vec_key:Dot(vec_ctrl)
		local cross_val = vec_key:Cross(vec_ctrl)
		local lerp_val = vec_key:Lerp(vec_ctrl, 0.5)

		local mask_a = (dot_val + 17 * cross_val.X + 2 * lerp_val.X) % uint32_mod
		local mask_b = (dot_val + 29 * cross_val.Y + 2 * lerp_val.Y) % uint32_mod
		local mask_c = (dot_val + 43 * cross_val.Z + 2 * lerp_val.Z) % uint32_mod

		for idx = 1, 16 do
			working_state[idx] = key_state[idx]
		end
		for _ = 1, 10 do
			for step = 1, #schedule do
				local qr = schedule[step]
				chacha20_quarter_round(working_state, qr[1], qr[2], qr[3], qr[4])
			end
		end
		for idx = 1, 16 do
			working_state[idx] = (working_state[idx] + key_state[idx]) % uint32_mod
		end

		local word_limit = math.min(16, (total_size - block_offset) / 4)
		for word_idx = 0, word_limit - 1 do
			local word_offset = block_offset + word_idx * 4
			local cipher_word = buffer.readu32(cipher_buf, word_offset)
			local chacha_word = working_state[(word_idx * 11 + 15) % 16 + 1]
			local vec_mask = bit_bxor(bit_lrotate(mask_a, word_idx), bit_lrotate(mask_b, (word_idx * 7) % 32), bit_lrotate(mask_c, (word_idx * 13) % 32))
			feedback = bit_bxor(bit_lrotate(feedback, 5), cipher_word)
			buffer.writeu32(cipher_buf, word_offset, bit_bxor(cipher_word, chacha_word, vec_mask))
		end
	end

	for pad_offset = payload_size, total_size - 1 do
		if buffer.readu8(cipher_buf, pad_offset) ~= 0 then
			error(nil :: any, 0)
		end
	end
	return cipher_buf
end

function snowveil_antitamper.decompress_badvm_buffer(container: buffer, expected_total_size: number, expected_packed_end: number, expected_unpacked_len: number, expected_packed_len: number): string
	if type(container) ~= "buffer" or buffer.len(container) ~= expected_total_size or buffer.readstring(container, 0, 6) ~= "BADVM!" then
		error(nil :: any, 0)
	end

	local version, flags = buffer.readu8(container, 6), buffer.readu8(container, 7)
	local reserved, header_size = buffer.readu16(container, 8), buffer.readu16(container, 10)
	local unpacked_len, packed_len = buffer.readu32(container, 12), buffer.readu32(container, 16)
	local expected_unpacked_hash, expected_packed_hash = buffer.readu32(container, 20), buffer.readu32(container, 24)

	if version ~= 1 or flags ~= 1 or reserved ~= 7 or header_size ~= 28 or unpacked_len ~= expected_unpacked_len or packed_len ~= expected_packed_len then
		error(nil :: any, 0)
	end
	for pad_cursor = expected_packed_end, expected_total_size - 1 do
		if buffer.readu8(container, pad_cursor) ~= 0 then
			error(nil :: any, 0)
		end
	end
	if hash_buffer(container, header_size, expected_packed_end - header_size, 0xc0dec0de) ~= expected_packed_hash then
		error(nil :: any, 0)
	end

	local output = buffer.create(unpacked_len)
	local src, dst = header_size, 0

	while src < expected_packed_end do
		local tag = buffer.readu8(container, src)
		src += 1
		if src >= expected_packed_end then
			error(nil :: any, 0)
		end

		local bit_slots = 8
		while bit_slots > 0 and src < expected_packed_end do
			local value_byte = buffer.readu8(container, src)
			src += 1

			if bit_band(tag, 1) == 0 then
				if src >= expected_packed_end then
					error(nil :: any, 0)
				end
				local meta_byte = buffer.readu8(container, src)
				src += 1

				local distance = value_byte + bit_band(meta_byte, 15) * 256 + 1
				local match_len = bit_rshift(meta_byte, 4) + 3
				if distance > dst or match_len > unpacked_len - dst then
					error(nil :: any, 0)
				end

				if match_len <= distance then
					buffer.copy(output, dst, output, dst - distance, match_len)
				else
					local copied = distance
					buffer.copy(output, dst, output, dst - distance, copied)
					while copied < match_len do
						local step = math.min(match_len - copied, copied)
						buffer.copy(output, dst + copied, output, dst, step)
						copied += step
					end
				end
				dst += match_len
			else
				if dst >= unpacked_len then
					error(nil :: any, 0)
				end
				buffer.writeu8(output, dst, value_byte)
				dst += 1
			end

			tag = bit_rshift(tag, 1)
			bit_slots -= 1
		end
		if tag ~= 0 then
			error(nil :: any, 0)
		end
	end

	if src ~= expected_packed_end or dst ~= unpacked_len or hash_buffer(output, 0, unpacked_len, 0xbadc0de1) ~= expected_unpacked_hash then
		error(nil :: any, 0)
	end
	return buffer.tostring(output)
end

function snowveil_antitamper.verify_dual_payload_hash(payload: string, xor_expected_h1: number, xor_expected_h2: number)
	local h1 = hash_string(payload, 2193099132, 5, 7, 0x9e3779b9)
	local h2 = hash_string(payload, 4054129053, 13, 11, 0x85ebca6b)
	if bit_bor(bit_bxor(h1, xor_expected_h1), bit_bxor(h2, xor_expected_h2)) ~= 0 then
		error(nil :: any, 0)
	end
end

local function near_equal(actual: any, expected: number): boolean
	return type(actual) == "number" and actual == actual and math.abs(actual - expected) <= 0.00001
end

local function is_vector3(value: any): boolean
	local raw_type = type(value)
	return (raw_type == "userdata" or raw_type == "vector") and typeof(value) == "Vector3"
end

function snowveil_antitamper.compute_environment_checksum(pinned_refs: { [string]: any }, dot_cross_tuples: { { number } }, initial_checksum: number): number
	if
		type ~= pinned_refs.fn_type
		or typeof ~= pinned_refs.fn_typeof
		or pcall ~= pinned_refs.fn_pcall
		or error ~= pinned_refs.fn_error
		or bit32 ~= pinned_refs.lib_bit32
		or math ~= pinned_refs.lib_math
		or math.abs ~= pinned_refs.fn_abs
		or bit32.bxor ~= pinned_refs.fn_bxor
		or bit32.lrotate ~= pinned_refs.fn_lrotate
	then
		pinned_refs.fn_error("", 0)
	end

	if type(game) ~= "userdata" or typeof(game) ~= "Instance" or not game:IsA("DataModel") then
		pinned_refs.fn_error("", 0)
	end
	if type(workspace) ~= "userdata" or typeof(workspace) ~= "Instance" or not workspace:IsA("Workspace") then
		pinned_refs.fn_error("", 0)
	end

	local probe_vec = Vector3.new(3, 4, 12)
	if not is_vector3(probe_vec) or not near_equal(probe_vec.Magnitude, 13) then
		pinned_refs.fn_error("", 0)
	end

	local unit_vec = probe_vec.Unit
	if not is_vector3(unit_vec) or not near_equal(unit_vec.X, 3 / 13) or not near_equal(unit_vec.Y, 4 / 13) or not near_equal(unit_vec.Z, 12 / 13) or not near_equal(unit_vec:Dot(unit_vec), 1) then
		pinned_refs.fn_error("", 0)
	end

	local checksum = initial_checksum
	for _, tuple in ipairs(dot_cross_tuples) do
		local vec_a = Vector3.new(tuple[1], tuple[2], tuple[3])
		local vec_b = Vector3.new(tuple[4], tuple[5], tuple[6])
		if not is_vector3(vec_a) or not is_vector3(vec_b) or vec_a.X ~= tuple[1] or vec_a.Y ~= tuple[2] or vec_a.Z ~= tuple[3] or vec_b.X ~= tuple[4] or vec_b.Y ~= tuple[5] or vec_b.Z ~= tuple[6] then
			pinned_refs.fn_error("", 0)
		end

		local dot_val = vec_a:Dot(vec_b)
		local cross_vec = vec_a:Cross(vec_b)
		if dot_val ~= tuple[7] or not is_vector3(cross_vec) or cross_vec.X ~= tuple[8] or cross_vec.Y ~= tuple[9] or cross_vec.Z ~= tuple[10] then
			pinned_refs.fn_error("", 0)
		end
		checksum = bit_bxor(bit_lrotate(checksum, 5), dot_val % uint32_mod, (cross_vec.X + 3 * cross_vec.Y + 5 * cross_vec.Z) % uint32_mod)
	end

	return checksum
end

function snowveil_antitamper.wrap_compiler_with_integrity_guard(compiler_fn: ((string) -> (...any))?, verify_checksum_fn: () -> number, expected_checksum: number): (...any) -> (...any)
	local function assert_valid_checksum()
		local ok, result = pcall(verify_checksum_fn)
		if not ok or type(result) ~= "number" or result ~= expected_checksum then
			error("", 0)
		end
	end

	assert_valid_checksum()
	if type(compiler_fn) ~= "function" then
		return compiler_fn :: any
	end
	return function(...)
		assert_valid_checksum()
		local first, second = (compiler_fn :: any)(...)
		assert_valid_checksum()
		return first, second
	end
end

function snowveil_antitamper.create_instance_tracker()
	local tracked_instances: { Instance } = {}

	local function track<T>(instance: T): T
		if tracked_instances ~= nil then
			table.insert(tracked_instances, instance :: any)
		end
		return instance
	end

	local function destroy_all_or_fail()
		local all_ok = true
		for index = #tracked_instances, 1, -1 do
			if not pcall(function() tracked_instances[index]:Destroy() end) then
				all_ok = false
			end
		end
		table.clear(tracked_instances)
		if not all_ok then
			error(nil :: any, 0)
		end
	end

	return { track = track, destroy_all_or_fail = destroy_all_or_fail }
end

function snowveil_antitamper.resolve_library_member(lib_or_table: any, member_key: any): any
	if type(lib_or_table) == "string" then
		local lib_table = (getfenv() :: any)[lib_or_table]
		if type(lib_table) ~= "table" or type(lib_table[member_key]) ~= "function" then
			error()
		end
		return lib_table[member_key]
	end

	local sorted_names: { string } = {}
	for _, value in pairs(lib_or_table) do
		if type(value) == "string" then
			sorted_names[#sorted_names + 1] = value
		end
	end
	table.sort(sorted_names)
	local chosen = sorted_names[member_key]
	if chosen == nil then
		error()
	end
	return chosen
end

function snowveil_antitamper.decrypt_bootstrap_payload(chunks: { string }, byte_length: number, alphabet_85: string, compute_block_seed: (number) -> number): string
	if type(byte_length) ~= "number" or byte_length < 0 or byte_length % 1 ~= 0 or byte_length > 9007199254740991 or type(chunks) ~= "table" then
		error(nil :: any, 0)
	end

	local decode_map: { [string]: number } = {}
	for index = 1, #alphabet_85 do
		decode_map[string.sub(alphabet_85, index, index)] = index - 1
	end

	local word_count = byte_length == 0 and 0 or math.floor((byte_length - 1) / 4) + 1
	local expected_chunks = math.floor((word_count + 407) / 408)
	if #chunks ~= expected_chunks then
		error(nil :: any, 0)
	end

	local seen_chunks = 0
	for key in pairs(chunks) do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > expected_chunks then
			error(nil :: any, 0)
		end
		seen_chunks += 1
	end
	if seen_chunks ~= expected_chunks then
		error(nil :: any, 0)
	end

	local cipher_parts: { string } = {}
	local remaining_words = word_count
	for chunk_index = 1, expected_chunks do
		local chunk = chunks[chunk_index]
		local chunk_words = math.min(408, remaining_words)
		if type(chunk) ~= "string" or #chunk ~= chunk_words * 5 then
			error(nil :: any, 0)
		end
		remaining_words -= chunk_words

		local packed_words: { string } = {}
		for word_offset = 1, chunk_words do
			packed_words[word_offset] = string.pack(">I4", decode_base_n_word(chunk, (word_offset - 1) * 5 + 1, decode_map, 85))
		end
		cipher_parts[chunk_index] = table.concat(packed_words)
	end

	local cipher_stream = string.sub(table.concat(cipher_parts), 1, byte_length)
	return decrypt_128byte_stream(cipher_stream, byte_length, compute_block_seed, false)
end

function snowveil_antitamper.verify_path2d_and_rect_geometry(tracker: any, width: number, height: number): (number, number)
	local function is_finite_bounded(value: any): boolean
		return type(value) == "number" and value == value and math.abs(value) < feedback_mod
	end

	local function near_curve(actual: any, expected: number): boolean
		return is_finite_bounded(actual) and math.abs(actual - expected) <= 0.001
	end

	local function read_udim2_pixels(udim2_val: UDim2): (number, number)
		if typeof(udim2_val) ~= "UDim2" then
			error()
		end
		return udim2_val.X.Scale * 256 + udim2_val.X.Offset, udim2_val.Y.Scale * 256 + udim2_val.Y.Offset
	end

	local gui = tracker.track(Instance.new("ScreenGui"))
	gui.Enabled = false
	gui.ResetOnSpawn = false
	if typeof(gui) ~= "Instance" or not gui:IsA("ScreenGui") then
		error()
	end

	local container = tracker.track(Instance.new("Frame"))
	container.Size = UDim2.fromOffset(256, 256)
	container.Parent = gui

	local path = tracker.track(Instance.new("Path2D"))
	path.Visible = false
	path.Thickness = 1
	path.Parent = container
	if typeof(path) ~= "Instance" or path.ClassName ~= "Path2D" or not path:IsA("Path2D") then
		error()
	end

	local max_points = path:GetMaxControlPoints()
	if not is_finite_bounded(max_points) or max_points < 2 then
		error()
	end

	local zero_udim = UDim2.fromOffset(0, 0)
	path:SetControlPoints({
		Path2DControlPoint.new(zero_udim, zero_udim, UDim2.fromOffset(width / 3, height)),
		Path2DControlPoint.new(UDim2.fromOffset(width, 0), UDim2.fromOffset(-width / 3, height), zero_udim),
	})

	local control_points = path:GetControlPoints()
	if type(control_points) ~= "table" or #control_points ~= 2 or typeof(control_points[1]) ~= "Path2DControlPoint" or typeof(control_points[2]) ~= "Path2DControlPoint" then
		error()
	end

	local function assert_point_coords(udim2_val: UDim2, expected_x: number, expected_y: number)
		local actual_x, actual_y = read_udim2_pixels(udim2_val)
		if actual_x ~= expected_x or actual_y ~= expected_y then
			error()
		end
	end

	assert_point_coords(control_points[1].Position, 0, 0)
	assert_point_coords(control_points[2].Position, width, 0)
	assert_point_coords(control_points[1].LeftTangent, 0, 0)
	assert_point_coords(control_points[1].RightTangent, width / 3, height)
	assert_point_coords(control_points[2].LeftTangent, -width / 3, height)
	assert_point_coords(control_points[2].RightTangent, 0, 0)

	local mid_x, mid_y = 0, 0
	for _, t_param in ipairs({ 0.25, 0.5, 0.75 }) do
		local pos_x, pos_y = read_udim2_pixels(path:GetPositionOnCurve(t_param))
		if not near_curve(pos_x, width * t_param) or not near_curve(pos_y, 3 * height * t_param * (1 - t_param)) then
			error()
		end
		local tangent = path:GetTangentOnCurve(t_param)
		if typeof(tangent) ~= "Vector2" or not near_curve(tangent.X, width) or not near_curve(tangent.Y, 3 * height * (1 - 2 * t_param)) then
			error()
		end
		if t_param == 0.5 then
			mid_x = math.floor(pos_x + 0.5)
			mid_y = math.floor(pos_y + 0.5)
		end
	end

	local curve_length = path:GetLength()
	if not is_finite_bounded(curve_length) or curve_length < width - 0.001 or curve_length > width + 2 * math.abs(height) + 0.001 then
		error()
	end

	local bounds = path:GetBoundingRect()
	if typeof(bounds) ~= "Rect" or not is_finite_bounded(bounds.Min.X) or not is_finite_bounded(bounds.Min.Y) or not is_finite_bounded(bounds.Max.X) or not is_finite_bounded(bounds.Max.Y) then
		error()
	end
	if bounds.Min.X > 0 or bounds.Min.Y > math.min(0, mid_y) or bounds.Max.X < width or bounds.Max.Y < math.max(0, mid_y) then
		error()
	end

	local up_y_check = CFrame.fromEulerAnglesXYZ(math.acos(0), 0, 0).UpVector.Y
	if type(up_y_check) ~= "number" or math.abs(up_y_check) >= 0.001 then
		error()
	end

	return mid_x, mid_y
end

function snowveil_antitamper.decrypt_v3b_proto_record(cipher_bytes: string, mid_x: number, mid_y: number, params: { [string]: number }, rotation_cframes: { CFrame }?): string
	local target_vec = Vector3.new(params.target_x, params.target_y, params.target_z)
	if typeof(target_vec) ~= "Vector3" then
		error()
	end

	local half_pi = math.acos(0)
	local rotations = rotation_cframes or {
		CFrame.fromEulerAnglesXYZ(0, 0, 0),
		CFrame.fromEulerAnglesXYZ(0, 0, half_pi),
		CFrame.fromEulerAnglesXYZ(0, 0, 2 * half_pi),
		CFrame.fromEulerAnglesXYZ(0, 0, 3 * half_pi),
	}

	return decrypt_128byte_stream(cipher_bytes, #cipher_bytes, function(block_index)
		local source_vec = Vector3.new(mid_x + params.base_x + (block_index % 4096), mid_y + params.base_y, params.base_z)
		local cross_vec = source_vec:Cross(target_vec)
		local rotated_vec = rotations[(block_index % 4) + 1] * source_vec
		local rotated_mix = math.floor(rotated_vec.X + 0.5) * params.target_x + math.floor(rotated_vec.Y + 0.5) * params.target_y + math.floor(rotated_vec.Z + 0.5) * params.target_z
		return source_vec:Dot(target_vec) + ((cross_vec.X * params.weight_x + cross_vec.Y * params.weight_y + cross_vec.Z * params.weight_z + rotated_mix) % 1048576)
	end, true)
end

local function chacha20_rfc_block(key_state: { number }, counter: number): buffer
	key_state[13] = counter
	local x = table.clone(key_state)

	for _ = 1, 10 do
		chacha20_quarter_round(x, 1, 5, 9, 13)
		chacha20_quarter_round(x, 2, 6, 10, 14)
		chacha20_quarter_round(x, 3, 7, 11, 15)
		chacha20_quarter_round(x, 4, 8, 12, 16)
		chacha20_quarter_round(x, 1, 6, 11, 16)
		chacha20_quarter_round(x, 2, 7, 12, 13)
		chacha20_quarter_round(x, 3, 8, 9, 14)
		chacha20_quarter_round(x, 4, 5, 10, 15)
	end

	local out_block = buffer.create(64)
	for index = 1, 16 do
		buffer.writeu32(out_block, (index - 1) * 4, (x[index] + key_state[index]) % uint32_mod)
	end
	return out_block
end

local function pack_130bit_limbs(w0: number, w1: number, w2: number, w3: number): { number }
	return {
		bit_band(w0, 8191),
		bit_band(bit_rshift(w0, 13), 8191),
		bit_band(bit_bor(bit_rshift(w0, 26), bit_lshift(w1, 6)), 8191),
		bit_band(bit_rshift(w1, 7), 8191),
		bit_band(bit_bor(bit_rshift(w1, 20), bit_lshift(w2, 12)), 8191),
		bit_band(bit_rshift(w2, 1), 8191),
		bit_band(bit_rshift(w2, 14), 8191),
		bit_band(bit_bor(bit_rshift(w2, 27), bit_lshift(w3, 5)), 8191),
		bit_band(bit_rshift(w3, 8), 8191),
		bit_rshift(w3, 21),
	}
end

local function poly1305_mac(segments: { { any } }, otk_block: buffer): buffer
	local clamped_r = pack_130bit_limbs(
		bit_band(buffer.readu32(otk_block, 0), 0x0fffffff),
		bit_band(buffer.readu32(otk_block, 4), 0x0ffffffc),
		bit_band(buffer.readu32(otk_block, 8), 0x0ffffffc),
		bit_band(buffer.readu32(otk_block, 12), 0x0ffffffc)
	)

	local accumulator = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	local scratch = buffer.create(16)

	for _, segment in ipairs(segments) do
		local seg_buf: buffer = segment[1]
		local is_padded_block: boolean = segment[2]
		local seg_len = buffer.len(seg_buf)

		for offset = 0, seg_len - 1, 16 do
			local block_len = math.min(16, seg_len - offset)
			local block_buf, block_offset = seg_buf, offset

			if block_len < 16 then
				for idx = 0, 15 do
					buffer.writeu8(scratch, idx, 0)
				end
				buffer.copy(scratch, 0, seg_buf, offset, block_len)
				block_buf, block_offset = scratch, 0
			end

			local block_limbs = pack_130bit_limbs(
				buffer.readu32(block_buf, block_offset),
				buffer.readu32(block_buf, block_offset + 4),
				buffer.readu32(block_buf, block_offset + 8),
				buffer.readu32(block_buf, block_offset + 12)
			)

			if is_padded_block or block_len == 16 then
				block_limbs[10] += 2048
			else
				local bit_pos = block_len * 8
				local limb_idx = math.floor(bit_pos / 13) + 1
				block_limbs[limb_idx] += 2 ^ (bit_pos % 13)
			end

			for idx = 1, 10 do
				accumulator[idx] += block_limbs[idx]
			end

			local product = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
			for i = 1, 10 do
				local a_limb = accumulator[i]
				for j = 1, 10 do
					local target = i + j - 1
					if target > 10 then
						product[target - 10] += a_limb * clamped_r[j] * 5
					else
						product[target] += a_limb * clamped_r[j]
					end
				end
			end

			for _ = 1, 3 do
				for idx = 1, 9 do
					local carry = math.floor(product[idx] / poly1305_limb_base)
					product[idx] %= poly1305_limb_base
					product[idx + 1] += carry
				end
				local top_carry = math.floor(product[10] / poly1305_limb_base)
				product[10] %= poly1305_limb_base
				product[1] += top_carry * 5
			end
			accumulator = product
		end
	end

	local reduced = table.create(10, 0)
	local borrow_carry = 5
	for idx = 1, 10 do
		local sum = accumulator[idx] + borrow_carry
		reduced[idx] = sum % poly1305_limb_base
		borrow_carry = math.floor(sum / poly1305_limb_base)
	end
	for idx = 1, 10 do
		accumulator[idx] = accumulator[idx] * (1 - borrow_carry) + reduced[idx] * borrow_carry
	end

	local packed_words = {
		accumulator[1] + accumulator[2] * 8192 + (accumulator[3] % 64) * 67108864,
		math.floor(accumulator[3] / 64) + accumulator[4] * 128 + (accumulator[5] % 4096) * 1048576,
		math.floor(accumulator[5] / 4096) + accumulator[6] * 2 + accumulator[7] * 16384 + (accumulator[8] % 32) * 134217728,
		math.floor(accumulator[8] / 32) + accumulator[9] * 256 + (accumulator[10] % 2048) * 2097152,
	}

	local mac_out = buffer.create(16)
	local s_carry = 0
	for idx = 1, 4 do
		local word_sum = packed_words[idx] + buffer.readu32(otk_block, 12 + idx * 4) + s_carry
		buffer.writeu32(mac_out, (idx - 1) * 4, word_sum % uint32_mod)
		s_carry = math.floor(word_sum / uint32_mod)
	end
	return mac_out
end

function snowveil_antitamper.chacha20_poly1305_decrypt(ciphertext: string, tag: string, key: string, nonce: string, aad: string): string
	assert(type(ciphertext) == "string" and type(aad) == "string", "string cipher input and associated data must be byte strings")
	assert(type(tag) == "string" and #tag == 16, "string cipher tag must contain 16 bytes")
	assert(type(key) == "string" and #key == 32, "ChaCha20 key must contain 32 bytes")
	assert(type(nonce) == "string" and #nonce == 12, "ChaCha20 nonce must contain 12 bytes")
	assert(math.ceil(#ciphertext / 64) <= 4294967295, "ChaCha20 counter would overflow")

	local key_buf, nonce_buf = buffer.fromstring(key), buffer.fromstring(nonce)
	local key_state = {
		0x61707865, 0x3320646e, 0x79622d32, 0x6b206574,
		buffer.readu32(key_buf, 0), buffer.readu32(key_buf, 4), buffer.readu32(key_buf, 8), buffer.readu32(key_buf, 12),
		buffer.readu32(key_buf, 16), buffer.readu32(key_buf, 20), buffer.readu32(key_buf, 24), buffer.readu32(key_buf, 28),
		0, buffer.readu32(nonce_buf, 0), buffer.readu32(nonce_buf, 4), buffer.readu32(nonce_buf, 8),
	}

	local cipher_buf = buffer.fromstring(ciphertext)
	local len_block = buffer.create(16)
	buffer.writeu32(len_block, 0, #aad % uint32_mod)
	buffer.writeu32(len_block, 4, math.floor(#aad / uint32_mod))
	buffer.writeu32(len_block, 8, #ciphertext % uint32_mod)
	buffer.writeu32(len_block, 12, math.floor(#ciphertext / uint32_mod))

	local computed_tag = poly1305_mac({ { buffer.fromstring(aad), true }, { cipher_buf, true }, { len_block, true } }, chacha20_rfc_block(key_state, 0))
	local diff = 0
	for idx = 0, 15 do
		diff = bit_bor(diff, bit_bxor(buffer.readu8(computed_tag, idx), string.byte(tag, idx + 1)))
	end
	if diff ~= 0 then
		error("string page authentication failed", 0)
	end

	local plain_buf = buffer.create(#ciphertext)
	local block_counter = 1
	for offset = 0, #ciphertext - 1, 64 do
		local keystream = chacha20_rfc_block(key_state, block_counter)
		local chunk_len = math.min(64, #ciphertext - offset)
		local aligned_len = math.floor(chunk_len / 4) * 4
		for word_off = 0, aligned_len - 1, 4 do
			buffer.writeu32(plain_buf, offset + word_off, bit_bxor(buffer.readu32(cipher_buf, offset + word_off), buffer.readu32(keystream, word_off)))
		end
		for byte_off = aligned_len, chunk_len - 1 do
			buffer.writeu8(plain_buf, offset + byte_off, bit_bxor(buffer.readu8(cipher_buf, offset + byte_off), buffer.readu8(keystream, byte_off)))
		end
		block_counter += 1
	end
	return buffer.tostring(plain_buf)
end

local function is_valid_uint32(value: any): boolean
	return type(value) == "number" and value >= 0 and value <= 4294967295 and value % 1 == 0
end

local function read_u32_le(data: string, offset_1based: number): number
	local b0, b1, b2, b3 = string.byte(data, offset_1based, offset_1based + 3)
	return b0 + b1 * 256 + b2 * 65536 + b3 * 16777216
end

local function write_u32_le(value: number): string
	return string.char(value % 256, math.floor(value / 256) % 256, math.floor(value / 65536) % 256, math.floor(value / 16777216) % 256)
end

function snowveil_antitamper.open_encrypted_string_store(store_blob: string, expected_slot: number?, enable_record_cache: boolean, context_label: string?): ((number) -> string, number)
	assert(type(store_blob) == "string" and #store_blob >= 72, "truncated string store")
	local ctx = context_label or ""
	assert(type(ctx) == "string" and #ctx <= 4096, "string store context is invalid")

	local context_prefix = #ctx > 0 and ("SnowVeil/string-context/v1\0" .. write_u32_le(#ctx) .. ctx) or ""
	assert(expected_slot == nil or is_valid_uint32(expected_slot), "expected string store slot is invalid")

	local slot_id = read_u32_le(store_blob, 1)
	local record_count = read_u32_le(store_blob, 5)
	local payload_size = read_u32_le(store_blob, 9)
	local page_size = read_u32_le(store_blob, 13)

	assert(expected_slot == nil or slot_id == expected_slot, "string store slot does not match its context")
	assert(record_count <= 1000000 and payload_size <= 67108864 and page_size == 1024, "string store bounds or page size are invalid")

	local page_count = math.floor((payload_size + 1023) / 1024)
	local dir_end = 56 + record_count * 8
	local data_offset = dir_end + 16 + page_count * 16
	assert(#store_blob == data_offset + payload_size, "string store length does not match its framing")

	local key, base_nonce = string.sub(store_blob, 17, 48), string.sub(store_blob, 49, 56)
	local header_tag = string.sub(store_blob, dir_end + 1, dir_end + 16)
	local header_aad = context_prefix .. "SnowVeil/string-header/v1\0" .. string.sub(store_blob, 1, 16) .. string.sub(store_blob, 57, dir_end)
	snowveil_antitamper.chacha20_poly1305_decrypt("", header_tag, key, base_nonce .. "\0\0\0\0", header_aad)

	local offsets, lengths, expected_cursor = {}, {}, 0
	for record_idx = 1, record_count do
		local entry_pos = 57 + (record_idx - 1) * 8
		local rec_off, rec_len = read_u32_le(store_blob, entry_pos), read_u32_le(store_blob, entry_pos + 4)
		assert(rec_off == expected_cursor and rec_len <= payload_size - expected_cursor, "string store directory must be a contiguous partition")
		offsets[record_idx], lengths[record_idx] = rec_off, rec_len
		expected_cursor += rec_len
	end
	assert(expected_cursor == payload_size, "string store directory does not cover its ciphertext")

	local page_cache, page_cache_head = {}, 1
	local record_cache, record_cache_bytes = {}, 0

	local function decrypt_page(page_idx: number): string
		for _, entry in ipairs(page_cache) do
			if entry.page_idx == page_idx then
				return entry.data
			end
		end
		local byte_start = page_idx * 1024
		local chunk_len = math.min(1024, payload_size - byte_start)
		local cipher_page = string.sub(store_blob, data_offset + byte_start + 1, data_offset + byte_start + chunk_len)
		local tag_pos = dir_end + 17 + page_idx * 16
		local page_tag = string.sub(store_blob, tag_pos, tag_pos + 15)
		local page_aad = context_prefix .. "SnowVeil/string-page/v1\0" .. header_tag .. write_u32_le(page_idx) .. write_u32_le(chunk_len)
		local plain_page = snowveil_antitamper.chacha20_poly1305_decrypt(cipher_page, page_tag, key, base_nonce .. write_u32_le(page_idx + 1), page_aad)
		page_cache[page_cache_head] = { page_idx = page_idx, data = plain_page }
		page_cache_head = (page_cache_head % 4) + 1
		return plain_page
	end

	local function read_record(record_idx: number): string
		assert(is_valid_uint32(record_idx) and record_idx < record_count, "string record index is outside the directory")
		if enable_record_cache then
			for _, entry in ipairs(record_cache) do
				if entry.record_idx == record_idx then
					return entry.value
				end
			end
		end

		local rec_off, rec_len = offsets[record_idx + 1], lengths[record_idx + 1]
		local result = ""
		if rec_len > 0 then
			local parts: { string } = {}
			local first_page, last_page = math.floor(rec_off / 1024), math.floor((rec_off + rec_len - 1) / 1024)
			for page_idx = first_page, last_page do
				local page_bytes = decrypt_page(page_idx)
				local page_base = page_idx * 1024
				parts[#parts + 1] = string.sub(page_bytes, math.max(0, rec_off - page_base) + 1, math.min(rec_off + rec_len - page_base, #page_bytes))
			end
			result = table.concat(parts)
		end

		if enable_record_cache and #result <= 65536 then
			while #record_cache > 0 and (#record_cache >= 32 or record_cache_bytes + #result > 65536) do
				local evicted = table.remove(record_cache, 1) :: any
				record_cache_bytes -= #evicted.value
			end
			record_cache[#record_cache + 1] = { record_idx = record_idx, value = result }
			record_cache_bytes += #result
		end
		return result
	end

	return read_record, record_count
end

local function assert_frozen_array_and_hash(arr: { number }, mix_fn: (number) -> ())
	if not table.isfrozen(arr) then
		error("invalid block program", 0)
	end
	mix_fn(#arr)
	for index = 1, #arr do
		mix_fn(arr[index])
	end
end

function snowveil_antitamper.hash_block_djb2(proto: any, block_id: number, block: any, dispatch_table: { [number]: any }): number
	local hash_val = 1
	local function mix(num: number)
		hash_val = (hash_val * 33 + num) % uint32_mod
	end

	mix(proto.execution)
	mix(block_id)
	mix(block.scratch_bound)
	mix(block.recipe_count)
	mix(block.count)
	mix(block.instruction_count)
	mix(block.next_token)
	mix(block.target_token)

	assert_frozen_array_and_hash(block.selectors, mix)
	assert_frozen_array_and_hash(block.starts, mix)
	assert_frozen_array_and_hash(block.fields, mix)
	assert_frozen_array_and_hash(block.operand_kinds, mix)
	assert_frozen_array_and_hash(block.operands, mix)
	assert_frozen_array_and_hash(block.immediates, mix)

	if block.dependencies then
		assert_frozen_array_and_hash(block.dependencies, mix)
		assert_frozen_array_and_hash(block.dependency_reads, mix)
		if not table.isfrozen(block.producer_sites) or not table.isfrozen(block.locked_inputs) then
			error("invalid block program", 0)
		end

		local producer_count, locked_count = 0, 0
		for _ in pairs(block.producer_sites) do producer_count += 1 end
		for _ in pairs(block.locked_inputs) do locked_count += 1 end
		if producer_count ~= #block.dependency_reads or locked_count ~= #block.dependency_reads then
			error("invalid block program", 0)
		end

		for dep_idx = 1, #block.dependency_reads do
			local base = (dep_idx - 1) * 6 + 1
			if block.producer_sites[block.dependency_reads[dep_idx]] ~= base or block.locked_inputs[block.dependencies[base + 2]] ~= base then
				error("invalid block program", 0)
			end
		end
	else
		mix(0)
	end

	if proto.execution == 1 then
		if #block.handlers ~= block.instruction_count or not table.isfrozen(block.handlers) then
			error("invalid block program", 0)
		end
		for insn_idx = 1, block.instruction_count do
			if block.handlers[insn_idx] ~= dispatch_table[block.selectors[insn_idx]] then
				error("invalid block program", 0)
			end
		end
	end

	return hash_val
end

function snowveil_antitamper.hash_proto_djb2(proto: any, dispatch_table: { [number]: any }): number
	local hash_val = 1
	local function mix(num: number)
		hash_val = (hash_val * 33 + num) % uint32_mod
	end

	mix(proto.execution)
	mix(proto.residency)
	mix(proto.constant_count)
	if proto.constant_count > 0 then
		mix(snowveil_antitamper.adler32(proto.constant_data))
	end
	for _, block_id in ipairs(proto.order) do
		mix(block_id)
		mix(snowveil_antitamper.hash_block_djb2(proto, block_id, proto.blocks[block_id], dispatch_table))
	end
	return hash_val
end

function snowveil_antitamper.verify_proto_guard(proto: any, expected_hashes: { [any]: number }, prechecked_protos: { [any]: boolean }, dispatch_table: { [number]: any })
	if proto.guard or (proto.precheck and not prechecked_protos[proto]) then
		if not table.isfrozen(proto) or snowveil_antitamper.hash_proto_djb2(proto, dispatch_table) ~= expected_hashes[proto] then
			error("invalid block program", 0)
		end
		if proto.precheck then
			prechecked_protos[proto] = true
		end
	end
end

function snowveil_antitamper.verify_proto_snapshot_fields(proto: any, snapshot_table: { [any]: any }, prechecked_protos: { [any]: boolean })
	local snap = snapshot_table[proto]
	if snap == nil or not table.isfrozen(proto) then
		error("invalid block program", 0)
	end
	if proto.guard or (proto.precheck and not prechecked_protos[proto]) then
		if
			proto.arena ~= snap.arena
			or proto.offsets ~= snap.offsets
			or proto.signatures ~= snap.signatures
			or proto.constant_data ~= snap.constant_data
			or proto.constant_count ~= snap.constant_count
			or proto.constant_read ~= snap.constant_read
			or proto.constant_values ~= snap.constant_values
			or proto.precheck ~= snap.precheck
			or proto.performance ~= snap.performance
			or not table.isfrozen(proto.captures)
			or not table.isfrozen(proto.cells)
		then
			error("invalid block program", 0)
		end
		for cap_idx = 1, #proto.captures do
			if not table.isfrozen(proto.captures[cap_idx]) then
				error("invalid block program", 0)
			end
		end
		if proto.precheck then
			prechecked_protos[proto] = true
		end
	end
end

function snowveil_antitamper.virtualize_env_call(vm_frames: { { fn: any } }, called_fn: any, args: { n: number, [number]: any }, native_getfenv: any, native_setfenv: any, caller_offset: number?): { n: number, [number]: any }?
	local resolved_fn, probe_idx = called_fn, 1
	while resolved_fn == pcall or resolved_fn == xpcall do
		local step = resolved_fn == pcall and 1 or 2
		resolved_fn = args[probe_idx]
		probe_idx += step
	end
	if resolved_fn ~= native_getfenv and resolved_fn ~= native_setfenv then
		return nil
	end

	local stack_offset = caller_offset or 0
	if called_fn == pcall or called_fn == xpcall then
		local step = called_fn == pcall and 1 or 2
		local inner_args = { n = math.max(args.n - step, 0) }
		for idx = 1, inner_args.n do
			inner_args[idx] = args[idx + step]
		end
		local function invoke_trampoline()
			local inner_res = snowveil_antitamper.virtualize_env_call(vm_frames, args[1], inner_args, native_getfenv, native_setfenv, stack_offset + 1)
			if inner_res == nil then
				local packed = table.pack(args[1](table.unpack(inner_args, 1, inner_args.n)))
				return table.unpack(packed, 1, packed.n)
			end
			return table.unpack(inner_res, 1, inner_res.n)
		end
		return step == 1 and table.pack(pcall(invoke_trampoline)) or table.pack(xpcall(invoke_trampoline, args[2]))
	end

	local target_arg = args[1]
	if (called_fn == native_setfenv and type(args[2]) ~= "table") or type(target_arg) == "function" then
		return table.pack(called_fn(table.unpack(args, 1, args.n)))
	end
	if target_arg == nil and called_fn == native_getfenv then
		target_arg = 1
	end

	local numeric_level = tonumber(target_arg)
	if numeric_level == nil then
		return table.pack(called_fn(table.unpack(args, 1, args.n)))
	end
	if numeric_level ~= numeric_level or numeric_level >= 2147483648 or numeric_level < -2147483648 then
		local fn_name = called_fn == native_getfenv and "getfenv" or "setfenv"
		error("invalid argument #1 to '" .. fn_name .. "' (level must be non-negative)", 0)
	end

	local floored_level = numeric_level < 0 and -math.floor(-numeric_level) or math.floor(numeric_level)
	if floored_level <= 0 then
		return table.pack(called_fn(table.unpack(args, 1, args.n)))
	end
	if floored_level <= stack_offset then
		return table.pack(called_fn(pcall, args[2]))
	end

	local frame = vm_frames[#vm_frames - (floored_level - stack_offset) + 1]
	if frame == nil then
		error("environment stack level crosses a native call boundary", 0)
	end
	return table.pack(called_fn(frame.fn, args[2]))
end

function snowveil_antitamper.virtualize_debug_info_f(vm_frames: { { fn: any } }, level: number, native_debug_info: any): { n: number, [number]: any }
	if level == 0 then
		return { n = 1, [1] = native_debug_info }
	end
	local frame = vm_frames[#vm_frames - level + 1]
	return frame == nil and { n = 0 } or { n = 1, [1] = frame.fn }
end

function snowveil_antitamper.resolve_protected_iter(iterable: any): (any, any)
	local metatable = getmetatable(iterable)
	local is_plain_metatable = type(metatable) == "table"
	if metatable ~= nil and not is_plain_metatable then
		error("direct iteration with a protected metatable is unsupported", 0)
	end
	if is_plain_metatable then
		return rawget(metatable, "__iter"), rawget(metatable, "__call")
	end
	return nil, nil
end

function snowveil_antitamper.validate_vm_push_frame(vm_frames: { any }, max_frames: number?)
	if #vm_frames >= (max_frames or 20000) then
		error("VM frame limit", 0)
	end
end

function snowveil_antitamper.validate_empty_captures(closure_spec: { captures: { any } })
	if #closure_spec.captures ~= 0 then
		error("captured duplicate closure", 0)
	end
end

return snowveil_antitamper
