local AntiTamper = {}

-- ----------------------------------------------------------------------------
-- 1. Physics, Instance, QueryDescendants & newproxy Metamethods (e.A)
-- ----------------------------------------------------------------------------
function AntiTamper.checkPhysicsAndRuntime(): boolean
	local RunService = game:GetService("RunService")
	local okStudio, isStudio = pcall(RunService.IsStudio, RunService)
	local okRunning, isRunning = pcall(RunService.IsRunning, RunService)
	if okStudio and isStudio and okRunning and not isRunning then
		return true -- Studio Edit mode skips live physics simulation
	end

	local part: Part? = nil
	local ok, result = pcall(function()
		local p = Instance.new("Part")
		part = p
		local origName = p.Name
		if origName ~= "Part" then
			return false
		end

		p.Name = ""
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Anchored = false
		p.Position = Vector3.new(0, 3527, 0)
		p.Parent = workspace

		if p.Name ~= "" then
			return false
		end

		local descendants = workspace:QueryDescendants("> Part")
		if type(descendants) ~= "table" or #descendants == 0 then
			return false
		end

		table.insert(descendants, { ClassName = origName } :: any)
		local list = {}
		for i = 1, #descendants do
			local item = descendants[i]
			if not item or (item :: any).ClassName == nil then
				return false
			end
			list[i] = item
		end

		local fake = list[#list]
		if #fake ~= 0 or (fake :: any).ClassName ~= origName then
			return false
		end

		local found: any = nil
		for i = 1, #list do
			if (list[i] :: any).ClassName == origName then
				found = list[i]
				break
			end
		end
		if not found or found == fake or typeof(found) ~= "Instance" then
			return false
		end

		local startPos = p.Position
		local yAxis = Vector3.yAxis
		local negY = -yAxis
		p.Position = startPos * negY:Abs()
		if (p.Position - startPos).Magnitude ~= 0 then
			return false
		end

		if workspace.Gravity == 0 then
			p.AssemblyLinearVelocity = Vector3.new(0, -14, 0)
		end

		local postSim = RunService.PostSimulation
		local dt1 = postSim:Wait()
		local dt2 = postSim:Wait()
		if type(dt1) ~= "number" or dt1 <= 0 or type(dt2) ~= "number" or dt2 <= 0 then
			return false
		end

		local target = p
		part = nil
		target.Parent = nil
		task.defer(function()
			pcall(target.Destroy, target)
		end)

		local endPos = target.Position
		local delta = (startPos - endPos).Magnitude
		if delta == 0 or endPos.Y >= startPos.Y then
			return false
		end

		local tag = `{-delta}`
		local proxy = newproxy(true)
		local mt = getmetatable(proxy)
		mt.__type = tag
		mt.__tostring = function()
			return tag
		end
		mt.__eq = function(_, other)
			return typeof(proxy) ~= other or `{proxy}` ~= other
		end

		return typeof(proxy) == "userdata" and `{proxy}` == tag and not (proxy == tag)
	end)

	if part then
		local leftover = part
		part = nil
		pcall(function()
			leftover.Parent = nil
			leftover:Destroy()
		end)
	end

	return ok and result == true
end

-- ----------------------------------------------------------------------------
-- 2. Core C-Function Integrity, Error Format & Stack Depth (e.d)
-- ----------------------------------------------------------------------------
function AntiTamper.checkCoreBuiltins(): boolean
	-- 2a. Verify core builtins are genuine C functions (0 params, vararg, [C], line -1)
	local coreFuncs: { any } = {
		table.concat, buffer.readu32, tostring, bit32.rshift, table.create, buffer.fill,
		bit32.bor, buffer.readstring, rawget, bit32.band, string.find, bit32.lshift,
		xpcall, buffer.readf64, buffer.writeu32, buffer.readu8, table.freeze, os.clock,
		buffer.fromstring, table.move, string.byte, string.gsub, getmetatable, gcinfo,
		string.sub, bit32.lrotate, buffer.readu16, bit32.bxor, buffer.create, buffer.writeu8,
		bit32.bnot, buffer.copy, table.isfrozen, error, pcall, table.pack, rawequal,
	}

	for _, fn in ipairs(coreFuncs) do
		local nparams, isVararg, source, funcRef, line = debug.info(fn, "asfl")
		if not rawequal(nparams, 0) or not isVararg or not rawequal(source, "[C]") or not rawequal(fn, funcRef) or line ~= -1 then
			return false
		end
	end

	-- 2b. Verify error() includes source:line: prefix consistently
	local thrower = function()
		error("asfl")
	end
	local _, err1 = pcall(thrower)
	local _, err2 = pcall(thrower)
	if err1 ~= err2 or string.find(tostring(err1), ":(%d+)") == nil then
		return false
	end

	-- 2c. Verify C-function type-error messages have no Lua line prefix and match expected format
	local errorTests: { { fn: any, arg: any, name: string } } = {
		{ fn = table.concat, arg = true, name = "concat" },
		{ fn = table.freeze, arg = 0x46, name = "freeze" },
		{ fn = bit32.bxor, arg = false, name = "bxor" },
		{ fn = buffer.readu8, arg = true, name = "readu8" },
		{ fn = buffer.readstring, arg = false, name = "readstring" },
	}
	for _, test in ipairs(errorTests) do
		local ok, err = pcall(test.fn, test.arg)
		local msg = not ok and tostring(err) or "asfl"
		if ok
			or string.find(msg, ":(%d+)") ~= nil
			or string.find(msg, test.name, 1, true) == nil
			or string.find(msg, "invalid argument #1", 1, true) == nil
		then
			return false
		end
	end

	-- 2d. Verify Lua call-stack overflow limit (~20000 in Luau)
	local maxDepth = 0
	local recurse: (number) -> number
	recurse = function(q: number): number
		maxDepth = q
		return recurse(q + 1) + 0
	end
	local coOk, co = pcall(coroutine.create, function()
		pcall(recurse, 1)
	end)
	if coOk and co ~= nil then
		pcall(coroutine.resume, co)
	end
	if maxDepth < 19904 or maxDepth > 20019 then
		return false
	end

	-- 2e. Verify table tostring uniqueness
	local t1, t2 = {}, {}
	local ok1, s1 = pcall(tostring, t1)
	local ok2, s2 = pcall(tostring, t2)
	local ok3, s3 = pcall(tostring, t1)
	if not (ok1 and ok2 and ok3 and s1 ~= s2 and s1 == s3) then
		return false
	end

	-- 2f. Verify pcall(tostring) fails cleanly
	local okTostr = pcall(tostring)
	if okTostr then
		return false
	end

	return true
end

-- ----------------------------------------------------------------------------
-- 3. Environment, Metatable & Library Freeze Checks (e.u)
-- ----------------------------------------------------------------------------
function AntiTamper.checkEnvironmentMetatables(): boolean
	local env = _ENV
	local mt = getmetatable(env)
	local isLocked = (mt == "The metatable is locked")
	local validChain = false

	if mt ~= nil and not isLocked then
		local cur: any = mt
		local root: any = env
		for _ = 1, 2 do
			if type(cur) ~= "table" then
				break
			end
			if rawget(cur, "__newindex") ~= nil then
				root = nil
				break
			end
			local idx = rawget(cur, "__index")
			if type(idx) ~= "table" then
				root = nil
				break
			end
			root = idx
			cur = getmetatable(root)
		end
		if type(root) == "table" and (cur == nil or cur == "The metatable is locked") then
			validChain = true
		end
	elseif isLocked then
		validChain = true
	end

	if mt ~= nil and not validChain then
		return false
	end

	-- Ensure globals & standard libraries are not rawget-hooked on _ENV
	if rawequal(_G, env) and mt ~= nil and rawget(env, "print") ~= nil then
		return false
	end
	for _, libName in ipairs({ "string", "debug", "os", "table", "buffer", "bit32" }) do
		if rawget(env, libName) ~= nil then
			return false
		end
	end

	-- Standard library tables must be frozen
	if not (table.isfrozen(string) and table.isfrozen(table) and table.isfrozen(vector)) then
		return false
	end

	-- Verify library functions match raw references and tables have no unexpected metatables
	local function checkFrozenNoMt(tbl: any): boolean
		return tbl ~= nil and getmetatable(tbl) == nil and type(tbl) == "table" and table.isfrozen(tbl)
	end

	if not (
		rawequal(string.byte, string.byte)
		and rawequal(bit32.bxor, bit32.bxor)
		and rawequal(table.concat, table.concat)
		and rawequal(buffer.readu8, buffer.readu8)
		and checkFrozenNoMt(string)
		and checkFrozenNoMt(bit32)
		and checkFrozenNoMt(table)
		and checkFrozenNoMt(buffer)
		and checkFrozenNoMt(os)
		and checkFrozenNoMt(debug)
	) then
		return false
	end

	return true
end

-- ----------------------------------------------------------------------------
-- 4. Roblox Engine Services: EncodingService, ReflectionService, TweenService (e.z)
-- ----------------------------------------------------------------------------
function AntiTamper.checkRobloxServices(): boolean
	local ok, result = pcall(function()
		local EncodingService = game:GetService("EncodingService")
		local ReflectionService = game:GetService("ReflectionService")
		local TweenService = game:GetService("TweenService")

		local payload = buffer.fromstring("dINmzBaSUodmLoTlPqW")
		local compressed = EncodingService:CompressBuffer(payload, Enum.CompressionAlgorithm.Zstd)
		local decompSize = EncodingService:GetDecompressedBufferSize(compressed, Enum.CompressionAlgorithm.Zstd)
		if decompSize ~= buffer.len(payload) then
			return false
		end

		local decompressed = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
		if type(decompressed) ~= "buffer" or buffer.len(decompressed) ~= buffer.len(payload) then
			return false
		end

		local b64 = EncodingService:Base64Encode(payload)
		local decoded = EncodingService:Base64Decode(b64)
		if type(b64) ~= "string" or type(decoded) ~= "buffer" or buffer.len(decoded) ~= buffer.len(payload) then
			return false
		end

		local h1 = EncodingService:ComputeStringHash("dINmzBaSUodmLoTlPqW", Enum.HashAlgorithm.Sha256)
		local h2 = EncodingService:ComputeBufferHash(payload, Enum.HashAlgorithm.Sha256)
		local h3 = EncodingService:ComputeBufferHash(payload, Enum.HashAlgorithm.Blake2b)
		local h4 = EncodingService:ComputeBufferHash(payload, Enum.HashAlgorithm.Blake3)
		if type(h1) ~= "string" or h1 ~= h2 or #h3 == 0 or #h4 == 0 then
			return false
		end

		-- TweenService deterministic easing checks
		local v1 = TweenService:GetValue(0.35 / 1.25, Enum.EasingStyle.Elastic, Enum.EasingDirection.InOut)
		local v2 = TweenService:GetValue(0.52734375, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		local v3 = TweenService:GetValue(0.8203125, Enum.EasingStyle.Circular, Enum.EasingDirection.InOut)
		if type(v1) ~= "number" or type(v2) ~= "number" or type(v3) ~= "number" then
			return false
		end

		-- ReflectionService & SecurityCapabilities check
		local caps = SecurityCapabilities.fromCurrent()
		local classInfo = ReflectionService:GetClass("EncodingService")
		if caps == nil or classInfo == nil or classInfo.Name ~= "EncodingService" then
			return false
		end

		return true
	end)

	return ok and result == true
end

-- ----------------------------------------------------------------------------
-- 5. Path2D, Content, Font, Instance Attributes & Types (e.Q)
-- ----------------------------------------------------------------------------
function AntiTamper.checkPath2DAndTypes(): boolean
	local ok, result = pcall(function()
		local path = Instance.new("Path2D")
		local cp1 = Path2DControlPoint.new(UDim2.fromScale(0, 0), UDim2.fromScale(0.25, 0), UDim2.fromScale(0.25, 0))
		local cp2 = Path2DControlPoint.new(UDim2.fromScale(1, 1), UDim2.fromScale(-0.25, 0), UDim2.fromScale(-0.25, 0))
		path:SetControlPoints({ cp1, cp2 })

		local length = path:GetLength()
		local pos = path:GetPositionOnCurveArcLength(0.5)
		local tan = path:GetTangentOnCurve(0.5)
		path:Destroy()

		if type(length) ~= "number" or length <= 0 or typeof(pos) ~= "UDim2" or typeof(tan) ~= "Vector2" then
			return false
		end

		local content = Content.fromUri("rbxassetid://0")
		local font = Font.fromEnum(Enum.Font.BuilderSans)
		if typeof(content) ~= "Content" or typeof(font) ~= "Font" then
			return false
		end

		local folder = Instance.new("Folder")
		local intVal = Instance.new("IntValue")
		intVal.Name = "k_zqgfjx"
		intVal.Value = 42
		intVal.Parent = folder

		local changedFired = false
		local conn = intVal.Changed:Connect(function()
			changedFired = true
		end)
		intVal.Value = 43
		conn:Disconnect()

		folder:SetAttribute("lsn", 123)
		local attr = folder:GetAttribute("lsn")
		folder:Destroy()
		if not changedFired or attr ~= 123 then
			return false
		end

		local st = SharedTable.new({ a = 1 })
		local rng = Random.new(12345):NextInteger(1, 100)
		local norm = utf8.nfdnormalize("a")
		if SharedTable.size(st) ~= 1 or type(rng) ~= "number" or norm ~= "a" then
			return false
		end

		return true
	end)

	return ok and result == true
end

-- ----------------------------------------------------------------------------
-- Run All Anti-Tamper Checks
-- ----------------------------------------------------------------------------
function AntiTamper.runAll(): (boolean, { [string]: boolean })
	local report = {
		physicsAndRuntime = AntiTamper.checkPhysicsAndRuntime(),
		coreBuiltins = AntiTamper.checkCoreBuiltins(),
		environmentMetatables = AntiTamper.checkEnvironmentMetatables(),
		robloxServices = AntiTamper.checkRobloxServices(),
		path2DAndTypes = AntiTamper.checkPath2DAndTypes(),
	}

	for _, passed in pairs(report) do
		if not passed then
			return false, report
		end
	end
	return true, report
end

return AntiTamper
