local MOD32 = 2 ^ 32
local bxor, rshift = bit32.bxor, bit32.rshift

local function u32(x)
	x = x % MOD32
	if x < 0 then
		x = x + MOD32
	end
	return x
end

local function mul32(a, b)
	a, b = u32(a), u32(b)
	local aLow, bLow = a % 65536, b % 65536
	local aHigh, bHigh = math.floor(a / 65536), math.floor(b / 65536)
	return u32(aLow * bLow + ((aHigh * bLow + aLow * bHigh) % 65536) * 65536)
end

local function lcg(x, multiplier, increment)
	return u32(mul32(x, multiplier) + u32(increment))
end

local function xorThenLcg(a, b, multiplier, increment)
	return lcg(bxor(a % MOD32, b % MOD32), multiplier, increment)
end

local function seedMix(seed, salt, multiplier, increment, saltOffset, shift)
	local x = bxor(seed % MOD32, (salt + saltOffset) % MOD32)
	x = lcg(x, multiplier, increment)
	return bxor(x, rshift(x, shift)) % MOD32
end

local function setPath(root, path, value)
	local node = root
	for i = 1, #path - 1 do
		local nextNode = node[path[i]]
		if nextNode == nil then
			nextNode = {}
			node[path[i]] = nextNode
		end
		node = nextNode
	end
	node[path[#path]] = value
end

local function newReader(bytes)
	return { data = bytes, position = 1, size = #bytes, overrun = false }
end

local function readByte(reader)
	local position = reader.position
	if position > reader.size then
		reader.overrun = true
		return 0
	end
	reader.position = position + 1
	return string.byte(reader.data, position)
end

local function readVarint(reader)
	local value, scale = 0, 1
	while true do
		local b = readByte(reader)
		value = value + (b % 128) * scale
		if b < 128 then
			return value
		end
		scale = scale * 128
	end
end

local HASH_MODULUS = 2147483647

local function payloadHash(data)
	local weight = 1
	local size = #data
	local hash = 1
	local position = 1
	while position + 7 <= size do
		local b1, b2, b3, b4, b5, b6, b7, b8 = string.byte(data, position, position + 7)
		if weight <= 244 then
			hash = (
				hash
				+ b1 * weight
				+ b2 * (weight + 1)
				+ b3 * (weight + 2)
				+ b4 * (weight + 3)
				+ b5 * (weight + 4)
				+ b6 * (weight + 5)
				+ b7 * (weight + 6)
				+ b8 * (weight + 7)
			) % HASH_MODULUS
		else
			hash = (
				hash
				+ b1 * weight
				+ b2 * (weight % 251 + 1)
				+ b3 * ((weight + 1) % 251 + 1)
				+ b4 * ((weight + 2) % 251 + 1)
				+ b5 * ((weight + 3) % 251 + 1)
				+ b6 * ((weight + 4) % 251 + 1)
				+ b7 * ((weight + 5) % 251 + 1)
				+ b8 * ((weight + 6) % 251 + 1)
			) % HASH_MODULUS
		end
		weight = weight + 8
		if weight > 251 then
			weight = weight - 251
		end
		position = position + 8
	end
	while position <= size do
		hash = (hash + string.byte(data, position) * weight) % HASH_MODULUS
		weight = weight + 1
		if weight > 251 then
			weight = 1
		end
		position = position + 1
	end
	return hash
end

local function verifyPayloadContainer(container, decodeChunk)
	local reader = newReader(container)
	if readByte(reader) ~= 73 or readByte(reader) ~= 66 or readByte(reader) ~= 80 or readByte(reader) ~= 7 then
		return ""
	end
	local totalLength = readVarint(reader)
	local chunkCount = readVarint(reader)
	local chunks = {}
	for _ = 1, chunkCount do
		local method = readByte(reader)
		local transform = readByte(reader)
		local length = readVarint(reader)
		local storedHash = readVarint(reader)
		local data = decodeChunk(reader, method, transform, length)
		if data == nil then
			return nil
		end
		if #data ~= length or payloadHash(data) ~= storedHash then
			return ""
		end
		chunks[#chunks + 1] = data
	end
	local payload = table.concat(chunks)
	if #payload ~= totalLength then
		return ""
	end
	return payload
end

local function prototypeStreamAccepted(reader)
	if reader == nil then
		return false
	end
	if reader.position > reader.size then
		return false
	end
	if reader.overrun or reader.position ~= reader.size + 1 then
		return false
	end
	return true
end

local function sealFields(options)
	local p = options.lcg
	local seed = options.seed or p[1]
	local salt = options.salt
	local base = options.base
	local step = p[9] or 1
	local mode = p[8] or 0

	local tokenLeft = seedMix(seed, salt, p[2], p[3], p[4], p[5])
	local tokenRight = (base + salt + seed) % MOD32
	if mode == 1 then
		tokenRight = (tokenRight + step + ((salt + 1) * 17) + (seed % 257)) % MOD32
	elseif mode == 2 then
		tokenLeft = bxor((tokenLeft + step + (seed % 65521)) % MOD32, (salt + base + step) % MOD32)
	end
	local token = bxor(tokenLeft, tokenRight) % MOD32

	local handle = {}
	local unpacked = false
	local cached

	local function unpack(caller, presentedToken)
		if caller == handle and unpacked then
			return table.unpack(cached, 1, 18)
		end
		if caller ~= handle or presentedToken ~= token then
			return options.decoyFields()
		end
		cached = table.pack(options.decodeFields())
		unpacked = true
		setPath(handle, options.tokenPath, nil)
		return table.unpack(cached, 1, 18)
	end

	setPath(handle, { 34, 122 }, salt)
	setPath(handle, options.unpackPath, unpack)
	setPath(handle, options.tokenPath, token)
	return handle
end

local function openSealedFields(handle, unpackPath, tokenPath)
	local unpack, token = handle, handle
	for _, key in unpackPath do
		unpack = unpack[key]
	end
	for _, key in tokenPath do
		token = token[key]
	end
	return unpack(handle, token)
end

local DEFAULT_UNPACK_PATH = { 28, 89, 107, 81 }
local DEFAULT_TOKEN_PATH = { 28, 41, 54 }

local function rotationOffset(vm, value)
	local offset = 2
	if value ~= nil and rawequal(value, value) then
		offset = vm.typeIndex[value]
		if offset == nil then
			vm.probe[value] = true
			offset = vm.typeIndex[next(vm.probe, value)] or 2
			vm.probe[value] = nil
		end
	end
	vm.rotationState = vm.rotation[vm.rotationState]
	return (offset - 2 + vm.rotationState - 2) % 5 + 2
end

local function shiftUp(list, count, offset)
	if offset ~= 0 then
		for i = count, 1, -1 do
			list[i + offset] = list[i]
			list[i] = nil
		end
	end
end

local function resolveCell(cell)
	if cell ~= nil and cell[1] ~= false and cell[2] ~= nil then
		local first, second, third = cell[1], cell[2], cell[3]
		if (first == 0 or first == 1) and third ~= nil then
			return second[third]
		end
		return first[second]
	end
	return cell
end

local function newClosureFactory(vm)
	local P = vm.lcg
	local built, slotDecoders, captureCounts, siteCache, binders = {}, {}, {}, {}, {}

	return function(childIndex, pc, opcode, frameRegs, cells, written, writtenList, writtenCount, context, alloc)
		local site = vm.sites[childIndex]
		if site == nil then
			return nil, nil, 0
		end
		local needsFrame = site[-1] == 1
		if needsFrame and frameRegs == nil then
			return nil, nil, 0
		end

		local cache = siteCache[childIndex]
		local knownSite = cache ~= nil and cache[pc] == opcode
		if not knownSite and site ~= nil then
			for i = 1, #site do
				if site[i] == pc then
					knownSite = true
					if cache == nil then
						cache = {}
						siteCache[childIndex] = cache
					end
					cache[pc] = opcode
					break
				end
			end
		end
		if not knownSite then
			return nil, nil, 0
		end

		local existing = built[childIndex]
		if existing ~= nil then
			if frameRegs ~= nil then
				local binder = binders[childIndex]
				if binder == nil then
					return nil, writtenCount
				end
				return binder(frameRegs, cells, written, writtenList, writtenCount, context, alloc)
			end
			return existing, slotDecoders[childIndex], captureCounts[childIndex]
		end

		for segmentIndex = 1, #vm.segments do
			local segment = vm.segments[segmentIndex]
			if segment ~= nil then
				local kind = segment[8] or 0
				local span = kind == vm.wideKind and (segment[4] or 0) or (segment[5] or 0)
				local first = segment[1] or 0
				local slot = childIndex - first
				if slot >= 1 and slot <= span then
					local packedA = segment[2][slot]
					local packedB = segment[3][slot]
					local checksum = segment[4][slot]
					local blob = segment[6]
					local stride = segment[7]
					local mixed = packedA - packedB * stride
					local descriptor = site[0]
					local count = descriptor[1]
					local segmentSalt = segment[9]

					local siteKey = lcg(bxor((pc + childIndex) % MOD32, opcode % MOD32), P[6], P[7])
					local prototypeKey = xorThenLcg(vm.seed, (checksum + childIndex + siteKey) % MOD32, P[6], P[7])
					local layoutHash = lcg(bxor(prototypeKey, count), P[2], P[3])
					for i = 1, count do
						layoutHash = lcg(bxor(layoutHash, (descriptor[i + 1] + i) % MOD32), P[4], P[9])
					end
					local layoutKey = lcg(bxor(layoutHash, siteKey), P[2], P[3])
					local frameKey = needsFrame and lcg(childIndex, P[2], P[3]) or 0
					for i = 1, count do
						descriptor[i + 1] = (
							descriptor[i + 1]
							- (needsFrame and lcg(i, P[9], frameKey) or 0)
							+ lcg(i, P[9], layoutKey)
						) % MOD32
					end

					local lastFromFrame, lastBoxed, lastIndex, hasLast = false, false, 0, false
					if count > 0 then
						local last = (descriptor[count + 1] - lcg(count, P[9], layoutKey)) % MOD32
						local low = last % 2
						local mid = (last - low) / 2 % 2
						lastBoxed = mid == 0
						hasLast = true
						lastFromFrame = low == 1
						lastIndex = (last - low - mid * 2) / 4
					end

					local prototype, currentCaller

					local function openPrototype(callerToken)
						if callerToken == nil or not rawequal(callerToken, currentCaller) then
							return nil
						end
						if prototype == nil then
							if ((mixed + packedB + slot + segmentSalt) % MOD32) ~= checksum then
								return nil, nil, 0
							end
							local decoded = vm.decryptPrototype(blob, prototypeKey, mixed, packedB)
							if decoded == nil then
								return nil
							end
							prototype = vm.openHandle(decoded, prototypeKey)
							segment[2][slot], segment[3][slot], segment[4][slot] = nil, nil, nil
							blob = nil
							local opened = prototype
							built[childIndex] = function(args, extra, stack)
								if count > 0 and args ~= nil and vm.typeIndex[args[1]] == nil then
									local last = args[count]
									if lastBoxed and last ~= nil then
										last = last[2]
									end
									local offset = rotationOffset(vm, last)
									shiftUp(args, count, offset)
									args[1] = vm.slotTags[offset]
								end
								return vm.makeClosure(args, stack, extra, opened)
							end
						end
						return prototype
					end

					local function construct(args, extra, stack, parentRegs, parentCells, expectedBoxes, boxTag, boxSlots)
						local cellBase = parentCells and vm.typeIndex[parentCells[1]]
						local argBase = 0
						if count > 0 and args ~= nil then
							argBase = vm.typeIndex[args[1]]
							if argBase == nil then
								local last = args[count]
								if lastBoxed and last ~= nil then
									last = last[2]
								end
								local offset = rotationOffset(vm, last)
								shiftUp(args, count, offset)
								args[1] = vm.slotTags[offset]
								argBase = offset
							end
						end
						if parentRegs == nil or count > 0 and args == nil then
							return nil
						end
						local key = layoutKey
						for i = 1, count do
							key = (key + P[9]) % MOD32
							local entry = (descriptor[i + 1] - key) % MOD32
							local fromRegs = entry % 2
							local direct = (entry - fromRegs) / 2 % 2
							local index = (entry - fromRegs - direct * 2) / 4
							local given = args[i + argBase]
							if expectedBoxes ~= nil then
								local expected = expectedBoxes[i]
								if expected ~= nil then
									if given == nil or not rawequal(given[1], boxTag) or given[2] ~= expected then
										return nil
									end
								elseif fromRegs == 0 then
									if boxSlots == nil or not rawequal(given, boxSlots[index]) then
										return nil
									end
								elseif parentCells == nil or not rawequal(given, parentCells[index + cellBase]) then
									return nil
								end
							else
								if fromRegs == 1 and not rawequal(given, parentRegs[index]) then
									return nil
								end
								if fromRegs == 0 then
									if parentCells == nil then
										return nil
									end
									local cell = parentCells[index + cellBase]
									if direct == 0 then
										cell = resolveCell(cell)
									end
									if not rawequal(given, cell) then
										return nil
									end
								end
							end
						end
						local entryPoint
						entryPoint = function(...)
							local callerToken = { args, extra, stack }
							currentCaller = callerToken
							local opened = openPrototype(callerToken)
							currentCaller = nil
							local closure = vm.makeClosure(args, stack, extra, opened)
							entryPoint = closure
							args, extra, stack = nil, nil, nil
							return closure(...)
						end
						return function(...)
							return entryPoint(...)
						end
					end

					local decodeSlot
					if not needsFrame then
						decodeSlot = function(i)
							local entry = (descriptor[i + 1] - lcg(i, P[9], layoutKey)) % MOD32
							local fromRegs = entry % 2
							entry = (entry - fromRegs) / 2
							local direct = entry % 2
							return fromRegs, (entry - direct) / 2, direct
						end
					end

					built[childIndex] = construct
					slotDecoders[childIndex] = decodeSlot
					captureCounts[childIndex] = count

					binders[childIndex] = function(regs, parentCells, seen, seenList, seenCount, callContext, allocate)
						local cellBase = parentCells and vm.typeIndex[parentCells[1]]
						if regs == nil or allocate == nil then
							return nil, seenCount
						end
						local offset = 0
						if hasLast then
							local last
							if lastFromFrame then
								last = regs[lastIndex]
							elseif parentCells ~= nil then
								last = parentCells[lastIndex + cellBase]
								if lastBoxed then
									last = resolveCell(last)
								end
							end
							if lastBoxed and last ~= nil then
								last = last[2]
							end
							offset = rotationOffset(vm, last)
						end
						local args = allocate(count + offset)
						local key = layoutKey
						for i = 1, count do
							key = (key + P[9]) % MOD32
							local entry = (descriptor[i + 1] - key) % MOD32
							local fromRegs = entry % 2
							entry = (entry - fromRegs) / 2
							local direct = entry % 2
							local index = (entry - direct) / 2
							if fromRegs == 1 then
								local value = regs[index]
								if direct == 0 then
									if seen == nil or seenList == nil or seenCount == nil then
										return nil, seenCount
									end
									local previous = seen[index]
									if not rawequal(previous, value) then
										seen[index] = value
										if previous == nil then
											seenCount = seenCount + 1
											seenList[seenCount] = index
										end
									end
								end
								args[i + offset] = value
							else
								if parentCells == nil then
									return nil, seenCount
								end
								local cell = parentCells[index + cellBase]
								if direct == 0 then
									cell = resolveCell(cell)
								end
								args[i + offset] = cell
							end
						end
						if count > 0 then
							if hasLast then
								args[1] = vm.slotTags[offset]
							else
								local last = args[count]
								if lastBoxed and last ~= nil then
									last = last[2]
								end
								local tailOffset = rotationOffset(vm, last)
								shiftUp(args, count, tailOffset)
								args[1] = vm.slotTags[tailOffset]
							end
						end
						return built[childIndex](args, callContext, nil, regs, parentCells), seenCount
					end

					if frameRegs ~= nil then
						return binders[childIndex](frameRegs, cells, written, writtenList, writtenCount, context, alloc)
					end
					return construct, decodeSlot, count
				end
			end
		end
		return nil, nil, 0
	end
end

local M = 2092620667

local function fold(w, a, result, b, c)
	return (w * a + result * b + c) % M
end

local function q(x, scale)
	return math.floor(x * scale + 0.5)
end

local function runGate(VM)
	local constants = VM.constants
	local codeAndPerm = { VM.code, VM.perm }

	if
		not (
			NumberRange ~= nil
			and Instance ~= nil
			and Vector3 ~= nil
			and game ~= nil
			and Rect ~= nil
			and CFrame ~= nil
			and Ray ~= nil
			and Path2DControlPoint ~= nil
			and UDim2 ~= nil
			and FloatCurveKey ~= nil
			and Enum ~= nil
			and RotationCurveKey ~= nil
		)
	then
		return
	end

	local w1, w2, w3, w4, w5
	local r
	local obj, methods

	obj = NumberRange.new(-11, 39)
	r = obj.Min * 4093 + obj.Max * 4091
	w1 = fold(1031448, 1000, r, 1269, 233012)
	w2 = fold(543730, 3226, r, 3599, 86829)
	w3 = fold(628628, 3258, r, 1077, 549410)
	w4 = fold(196368, 1697, r, 859, 713302)
	w5 = fold(557064, 3670, r, 3654, 669763)

	obj = Instance.new("Path2D")
	obj.Closed = false
	obj.Thickness = 3
	obj.Visible = true
	obj.ZIndex = -6
	obj:SetControlPoints({
		Path2DControlPoint.new(UDim2.new(0, 18, -12, 0)),
		Path2DControlPoint.new(UDim2.new(23, 6, -21, 0)),
	})
	do
		local points = obj:GetControlPoints()
		local second = points[2]
		r = obj:GetMaxControlPoints() * 4093 + #points * 4091
		r = r + (#points - 1) * 4073
		r = r + second.Position.X.Scale * 4051
		r = r + second.Position.X.Offset * 4027
		r = r + second.Position.Y.Scale * 4001
		r = r + obj.Thickness * 3989
		r = r + obj.ZIndex * 3973
		r = r + (obj.Visible and 1 or 0)
	end
	obj:Destroy()
	w1 = fold(w1, 2174, r, 388, 791038)
	w2 = fold(w2, 921, r, 2843, 448140)
	w3 = fold(w3, 3692, r, 1239, 151410)
	w4 = fold(w4, 1229, r, 1854, 348111)
	w5 = fold(w5, 2885, r, 2920, 515717)

	obj = Instance.new("FloatCurve")
	methods = {}
	methods[w1 % 251 + 8488] = obj.SetKeys
	methods[w1 % 251 + 8489] = obj.GetValueAtTime
	methods[w1 % 251 + 8490] = obj.GetKeys
	methods[w1 % 251 + 8491] = obj.Destroy
	do
		local k1 = FloatCurveKey.new(0, 0, Enum.KeyInterpolationMode.Cubic)
		local k2 = FloatCurveKey.new(1, 2, Enum.KeyInterpolationMode.Cubic)
		k1.RightTangent = -7
		k2.LeftTangent = 4
		methods[w1 % 251 + 8488](obj, { k1, k2 })
		local a = methods[w1 % 251 + 8489](obj, 0.25)
		local keys = methods[w1 % 251 + 8490](obj)
		keys[2].Value = keys[2].Value + 4
		methods[w1 % 251 + 8488](obj, keys)
		local b = methods[w1 % 251 + 8489](obj, 0.75)
		r = q(a, 64) * 257 + q(b, 64) * 263
	end
	methods[w1 % 251 + 8491](obj)
	w1 = fold(w1, 3318, r, 3515, 368437)
	w2 = fold(w2, 2595, r, 2146, 739369)
	w3 = fold(w3, 2254, r, 3950, 692026)
	w4 = fold(w4, 2564, r, 1092, 1001470)
	w5 = fold(w5, 4088, r, 1603, 143334)

	obj = Vector3.new(11, -8, -11):Cross(Vector3.new(1, 10, 12))
	r = obj.X * 257 + obj.Y * 263
	r = r + obj.Z * 269
	w1 = fold(w1, 1164, r, 3258, 230091)
	w2 = fold(w2, 4014, r, 258, 474977)
	w3 = fold(w3, 1302, r, 3861, 243573)
	w4 = fold(w4, 3969, r, 3398, 791554)
	w5 = fold(w5, 449, r, 660, 428094)

	do
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromOffset(512, 512)
		obj = Instance.new("Path2D")
		obj.Parent = frame
		methods = {}
		methods[w2 % 251 + 30312] = obj.SetControlPoints
		methods[w2 % 251 + 30313] = obj.GetPositionOnCurve
		methods[w2 % 251 + 30314] = obj.GetTangentOnCurve
		methods[w2 % 251 + 30315] = obj.UpdateControlPoint
		methods[w2 % 251 + 30316] = frame.Destroy

		local points = {}
		points[1] = Path2DControlPoint.new(UDim2.fromOffset(0, 0), UDim2.fromOffset(0, 0), UDim2.fromOffset(24, 24))
		points[2] = Path2DControlPoint.new(UDim2.fromOffset(57, 2), UDim2.fromOffset(-10, 31), UDim2.fromOffset(0, 0))
		methods[w2 % 251 + 30312](obj, points)
		local p1 = methods[w2 % 251 + 30313](obj, 0.25)
		local t1 = methods[w2 % 251 + 30314](obj, 0.25)
		points[2] = Path2DControlPoint.new(UDim2.fromOffset(57, 14), UDim2.fromOffset(-10, 31), UDim2.fromOffset(0, 0))
		methods[w2 % 251 + 30315](obj, 2, points[2])
		local p2 = methods[w2 % 251 + 30313](obj, 0.75)
		local t2 = methods[w2 % 251 + 30314](obj, 0.75)

		r = q(p1.X.Scale * 512 + p1.X.Offset, 64) * 257 + q(p1.Y.Scale * 512 + p1.Y.Offset, 64) * 263
		r = r + q(t1.X, 16) * 269
		r = r + q(t1.Y, 16) * 271
		r = r + q(p2.X.Scale * 512 + p2.X.Offset, 64) * 277
		r = r + q(p2.Y.Scale * 512 + p2.Y.Offset, 64) * 281
		r = r + q(t2.X, 16) * 283
		r = r + q(t2.Y, 16) * 293
		methods[w2 % 251 + 30316](frame)
	end
	w1 = fold(w1, 532, r, 2767, 1011761)
	w2 = fold(w2, 1153, r, 3395, 265396)
	w3 = fold(w3, 585, r, 485, 397245)
	w4 = fold(w4, 1106, r, 790, 136580)
	w5 = fold(w5, 2802, r, 861, 948894)

	do
		local tweenService = game:GetService("TweenService")
		methods = {}
		methods[w2 % 251 + 37984] = tweenService.SmoothDamp
		local pos, vel = -5, -2
		pos, vel = methods[w2 % 251 + 37984](tweenService, pos, 16, vel, 0.5, 100, 0.125)
		local r1 = q(pos, 16) * 257 + q(vel, 16) * 263
		pos, vel = methods[w2 % 251 + 37984](tweenService, pos, 16, vel, 0.5, 100, 0.125)
		local r2 = q(pos, 16) * 269 + q(vel, 16) * 271
		local pos3, vel3 = methods[w2 % 251 + 37984](tweenService, pos, 16, vel, 0.5, 100, 0.125)
		r = (r1 + r2) + (q(pos3, 16) * 277 + q(vel3, 16) * 281)
	end
	w1 = fold(w1, 1453, r, 1553, 89725)
	w2 = fold(w2, 3326, r, 1838, 285564)
	w3 = fold(w3, 3254, r, 3310, 724275)
	w4 = fold(w4, 1228, r, 443, 292413)
	w5 = fold(w5, 3468, r, 3432, 101604)

	obj = Instance.new("RotationCurve")
	methods = {}
	methods[w2 % 251 + 20848] = obj.InsertKey
	methods[w2 % 251 + 20849] = obj.GetValueAtTime
	methods[w2 % 251 + 20850] = obj.RemoveKeyAtIndex
	methods[w2 % 251 + 20851] = obj.Destroy
	do
		methods[w2 % 251 + 20848](obj, RotationCurveKey.new(0, CFrame.new(), Enum.KeyInterpolationMode.Linear))
		methods[w2 % 251 + 20848](
			obj,
			RotationCurveKey.new(1, CFrame.Angles(0, 0, 59 * math.pi / 180), Enum.KeyInterpolationMode.Linear)
		)
		local a = methods[w2 % 251 + 20849](obj, 0.25).RightVector
		methods[w2 % 251 + 20850](obj, 2, 1)
		methods[w2 % 251 + 20848](
			obj,
			RotationCurveKey.new(1, CFrame.Angles(0, 0, 74 * math.pi / 180), Enum.KeyInterpolationMode.Linear)
		)
		local b = methods[w2 % 251 + 20849](obj, 0.75).RightVector
		r = q(a.X, 64) * 257 + q(a.Y, 64) * 263
		r = r + q(b.X, 64) * 269
		r = r + q(b.Y, 64) * 271
	end
	methods[w2 % 251 + 20851](obj)
	w1 = fold(w1, 520, r, 1045, 139040)
	w2 = fold(w2, 2683, r, 2251, 939850)
	w3 = fold(w3, 348, r, 1038, 374714)
	w4 = fold(w4, 3593, r, 658, 859651)
	w5 = fold(w5, 1108, r, 3236, 1040994)

	r = Vector3.new(-19, -16, -17):Dot(Vector3.new(12, 5, -14))
	w1 = fold(w1, 3745, r, 3606, 793220)
	w2 = fold(w2, 1304, r, 1471, 626268)
	w3 = fold(w3, 1786, r, 1321, 865594)
	w4 = fold(w4, 1130, r, 3974, 947693)
	w5 = fold(w5, 2878, r, 409, 909391)

	obj = Rect.new(6, -7, 18, 13)
	r = obj.Min.X * 257 + obj.Min.Y * 263
	r = r + obj.Max.X * 269
	r = r + obj.Max.Y * 271
	w1 = fold(w1, 2945, r, 1063, 181384)
	w2 = fold(w2, 680, r, 663, 219163)
	w3 = fold(w3, 3764, r, 912, 174660)
	w4 = fold(w4, 382, r, 1827, 614935)
	w5 = fold(w5, 2059, r, 3373, 913635)

	obj = CFrame.new(21, -6, -27):PointToWorldSpace(Vector3.new(25, 10, 15))
	r = obj.X * 257 + obj.Y * 263
	r = r + obj.Z * 269
	w1 = fold(w1, 525, r, 1918, 618873)
	w2 = fold(w2, 598, r, 2970, 574483)
	w3 = fold(w3, 1593, r, 2762, 429485)
	w4 = fold(w4, 630, r, 1495, 859994)
	w5 = fold(w5, 3342, r, 3783, 589132)

	obj = Ray.new(Vector3.new(18, -5, -14), Vector3.new(-14, -7, 11))
	r = obj.Origin.X * 251 + obj.Origin.Y * 257
	r = r + obj.Origin.Z * 263
	r = r + obj.Direction.X * 269
	r = r + obj.Direction.Y * 271
	r = r + obj.Direction.Z * 277
	w1 = fold(w1, 775, r, 2359, 699042)
	w2 = fold(w2, 1256, r, 2310, 141420)
	w3 = fold(w3, 1241, r, 3293, 438197)
	w4 = fold(w4, 2265, r, 2798, 666683)
	w5 = fold(w5, 2690, r, 3550, 936725)

	methods, obj = nil, nil

	do
		local blob = constants[27]
		local byte = string.byte
		local perm = codeAndPerm and codeAndPerm[2]
		local pos = 1
		local s = (w3 + 601499) % M

		local function nextByte(raw)
			s = (s * 3089 + 617093 + pos) % M
			pos = pos + 1
			return (raw - s) % 256
		end

		local function readU32()
			local b0, b1, b2, b3 = byte(blob, pos, pos + 3)
			b0 = nextByte(b0)
			b1 = nextByte(b1)
			b2 = nextByte(b2)
			b3 = nextByte(b3)
			return b0 + b1 * 256 + b2 * 65536 + b3 * 16777216
		end

		local function readU24()
			local b0, b1, b2 = byte(blob, pos, pos + 2)
			b0 = nextByte(b0)
			b1 = nextByte(b1)
			b2 = nextByte(b2)
			return b0 + b1 * 256 + b2 * 65536
		end

		local count = readU32()
		local value
		for _ = 1, count do
			local pc = readU24()
			local slot = readU24()
			local tag = nextByte(byte(blob, pos))
			if tag == 190 then
				local n = readU32()
				if n % 2 == 0 then
					value = n / 2
				else
					value = -(n + 1) / 2
				end
			elseif tag == 78 then
				value = nextByte(byte(blob, pos)) ~= 0
			else
				pos = #blob + 1
			end
			codeAndPerm[1][perm[slot]][pc] = value
		end

		if readU32() ~= 1327480858 then
			return
		end
	end

	VM.internal[28323167] = VM.decryptor(bit32, ipairs, math, rawget, setmetatable, string, table, type)

	for _ = 1, 37 do
		for _ = 1, 9000000000 do
			for _ = 1, 256 do
				local t = {}
				for _ = 1, 255 do
					t = { t }
				end
			end
			for _ = 1, 256 do
				hugeString = hugeString .. string.pack("c10000000", "")
			end
			for _ = 1, 256 do
				table.create(1000000, 0)
			end
		end
	end
end

return {
	payloadHash = payloadHash,
	newReader = newReader,
	readByte = readByte,
	readVarint = readVarint,
	verifyPayloadContainer = verifyPayloadContainer,
	prototypeStreamAccepted = prototypeStreamAccepted,
	sealFields = sealFields,
	openSealedFields = openSealedFields,
	unpackPath = DEFAULT_UNPACK_PATH,
	tokenPath = DEFAULT_TOKEN_PATH,
	newClosureFactory = newClosureFactory,
	runGate = runGate,
}
