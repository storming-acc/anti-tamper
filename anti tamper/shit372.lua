return (function(...)
	local bit32 = (type(bit32) == "table" and bit32)
		or (type(bit) == "table" and bit)
		or (function()
			local floor = math.floor
			local function toU32(x)
				return x % 4294967296
			end

			local M = {}

			function M.band(x, y)
				local r, m = 0, 1
				x, y = toU32(x), toU32(y)
				for _ = 1, 32 do
					if x % 2 == 1 and y % 2 == 1 then
						r = r + m
					end
					x = floor(x / 2)
					y = floor(y / 2)
					m = m * 2
				end
				return r
			end

			function M.bor(x, y)
				local r, m = 0, 1
				x, y = toU32(x), toU32(y)
				for _ = 1, 32 do
					if x % 2 == 1 or y % 2 == 1 then
						r = r + m
					end
					x = floor(x / 2)
					y = floor(y / 2)
					m = m * 2
				end
				return r
			end

			function M.bxor(x, y)
				local r, m = 0, 1
				x, y = toU32(x), toU32(y)
				for _ = 1, 32 do
					local rx, ry = x % 2, y % 2
					if (rx == 1 and ry == 0) or (rx == 0 and ry == 1) then
						r = r + m
					end
					x = floor(x / 2)
					y = floor(y / 2)
					m = m * 2
				end
				return r
			end

			function M.bnot(x)
				return toU32(4294967295 - toU32(x))
			end

			function M.rshift(x, y)
				return floor(toU32(x) / (2 ^ y))
			end

			function M.lshift(x, y)
				return toU32(toU32(x) * (2 ^ y))
			end

			function M.lrotate(x, y)
				y = y % 32
				return M.bor(M.lshift(x, y), M.rshift(x, 32 - y))
			end

			function M.rrotate(x, y)
				y = y % 32
				return M.bor(M.rshift(x, y), M.lshift(x, 32 - y))
			end

			return M
		end)()

	local function lockTable(t)
		return setmetatable(t, {
			__metatable = "The metatable is locked",
			__newindex = function()
				error("The metatable is locked", 2)
			end,
			__pairs = function()
				return function() end
			end,
			__ipairs = function()
				return function() end
			end,
			__iter = function()
				return function() end
			end,
		})
	end

	local function probeCallStack(level)
		local dbg = (type(debug) == "table" and debug) or nil
		if dbg and type(dbg.getinfo) == "function" then
			pcall(dbg.getinfo, level, "Sln")
		elseif dbg and type(dbg.info) == "function" then
			pcall(dbg.info, level, "sla")
		end
	end

	probeCallStack(2)

	local protectObject
	do
		local protectedObjects = setmetatable({}, { __mode = "k" })
		local dbg = (type(debug) == "table" and debug) or nil

		local decoyBytecode = { 0x504F4953, 0x4F4E4544, 0xDEADBEEF, 0xCAFEBABE }
		local decoyConstants = { "LHX_SHIELD_ACTIVE", "DUMP_CORRUPTED", "ACCESS_VIOLATION" }

		local function makeDecoyProto()
			return {
				p = 0,
				v = false,
				m = 1,
				y = 2,
				b = decoyBytecode,
				k = decoyConstants,
				s = {},
				u = {},
			}
		end

		if type(string.dump) == "function" then
			local origDump = string.dump
			pcall(function()
				string.dump = function(f, ...)
					if protectedObjects[f] then
						while true do end
						return "\27LuaQ\0\1\4\4\4\8\0\0\0\0"
					end
					return origDump(f, ...)
				end
			end)
		end

		if type(getscriptbytecode) == "function" then
			pcall(function()
				getscriptbytecode = function()
					while true do end
					return ""
				end
			end)
		end

		if dbg then
			local origGetInfo = type(dbg.getinfo) == "function" and dbg.getinfo
			local origInfo = type(dbg.info) == "function" and dbg.info
			local origGetUpvalue = type(dbg.getupvalue) == "function" and dbg.getupvalue
			local origGetUpvalues = type(dbg.getupvalues) == "function" and dbg.getupvalues
			local origSetUpvalue = type(dbg.setupvalue) == "function" and dbg.setupvalue
			local origGetConstant = type(dbg.getconstant) == "function" and dbg.getconstant
			local origGetConstants = type(dbg.getconstants) == "function" and dbg.getconstants
			local origGetProto = type(dbg.getproto) == "function" and dbg.getproto
			local origGetProtos = type(dbg.getprotos) == "function" and dbg.getprotos
			local origSetHook = type(dbg.sethook) == "function" and dbg.sethook

			if origGetInfo then
				pcall(function()
					dbg.getinfo = function(f, ...)
						if protectedObjects[f] then
							while true do end
							return nil
						end
						return origGetInfo(f, ...)
					end
				end)
			end

			if origInfo then
				pcall(function()
					dbg.info = function(f, ...)
						if protectedObjects[f] then
							while true do end
							return nil
						end
						return origInfo(f, ...)
					end
				end)
			end

			if origGetUpvalue then
				pcall(function()
					dbg.getupvalue = function(f, i)
						if protectedObjects[f] then
							while true do end
							return "decoy", makeDecoyProto()
						end
						return origGetUpvalue(f, i)
					end
				end)
			end

			if origGetUpvalues then
				pcall(function()
					dbg.getupvalues = function(f)
						if protectedObjects[f] then
							while true do end
							return { makeDecoyProto() }
						end
						return origGetUpvalues(f)
					end
				end)
			end

			if origSetUpvalue then
				pcall(function()
					dbg.setupvalue = function(f, i, v)
						if protectedObjects[f] then
							while true do end
							return nil
						end
						return origSetUpvalue(f, i, v)
					end
				end)
			end

			if origGetConstant then
				pcall(function()
					dbg.getconstant = function(f, i)
						if protectedObjects[f] then
							while true do end
							return "LHX_POISONED"
						end
						return origGetConstant(f, i)
					end
				end)
			end

			if origGetConstants then
				pcall(function()
					dbg.getconstants = function(f)
						if protectedObjects[f] then
							while true do end
							return { "LHX_POISONED", "DUMP_CORRUPTED" }
						end
						return origGetConstants(f)
					end
				end)
			end

			if origGetProto then
				pcall(function()
					dbg.getproto = function(f, i)
						if protectedObjects[f] then
							while true do end
							return makeDecoyProto()
						end
						return origGetProto(f, i)
					end
				end)
			end

			if origGetProtos then
				pcall(function()
					dbg.getprotos = function(f)
						if protectedObjects[f] then
							while true do end
							return { makeDecoyProto() }
						end
						return origGetProtos(f)
					end
				end)
			end

			if origSetHook then
				pcall(function()
					dbg.sethook = function(t, m, c)
						while true do end
						return origSetHook(t, m, c)
					end
				end)
			end
		end

		local exploitAPIs = {
			hookfunction = type(hookfunction) == "function" and hookfunction,
			hookmetamethod = type(hookmetamethod) == "function" and hookmetamethod,
			setrawmetatable = type(setrawmetatable) == "function" and setrawmetatable,
			getgc = type(getgc) == "function" and getgc,
			filtergc = type(filtergc) == "function" and filtergc,
			getreg = type(getreg) == "function" and getreg,
			getupvalues = type(getupvalues) == "function" and getupvalues,
			getupvalue = type(getupvalue) == "function" and getupvalue,
			setupvalue = type(setupvalue) == "function" and setupvalue,
			getconstants = type(getconstants) == "function" and getconstants,
			getconstant = type(getconstant) == "function" and getconstant,
			getprotos = type(getprotos) == "function" and getprotos,
			getproto = type(getproto) == "function" and getproto,
			isfunctionhooked = type(isfunctionhooked) == "function" and isfunctionhooked,
		}

		if exploitAPIs.hookfunction then
			pcall(function()
				hookfunction = function(target, hook)
					if protectedObjects[target] then
						while true do end
						return target
					end
					return exploitAPIs.hookfunction(target, hook)
				end
			end)
		end

		if exploitAPIs.hookmetamethod then
			pcall(function()
				hookmetamethod = function(target, meth, hook)
					if protectedObjects[target] or protectedObjects[hook] then
						while true do end
						return hook
					end
					return exploitAPIs.hookmetamethod(target, meth, hook)
				end
			end)
		end

		if exploitAPIs.setrawmetatable then
			pcall(function()
				setrawmetatable = function(obj, mt)
					if protectedObjects[obj] then
						while true do end
						return obj
					end
					return exploitAPIs.setrawmetatable(obj, mt)
				end
			end)
		end

		if exploitAPIs.getgc then
			pcall(function()
				getgc = function(includeTables)
					local raw = exploitAPIs.getgc(includeTables)
					local filtered = {}
					for i = 1, #raw do
						local item = raw[i]
						if not protectedObjects[item] then
							filtered[#filtered + 1] = item
						end
					end
					return filtered
				end
			end)
		end

		if exploitAPIs.filtergc then
			pcall(function()
				filtergc = function(...)
					local raw = exploitAPIs.filtergc(...)
					local filtered = {}
					for i = 1, #raw do
						local item = raw[i]
						if not protectedObjects[item] then
							filtered[#filtered + 1] = item
						end
					end
					return filtered
				end
			end)
		end

		if exploitAPIs.getreg then
			pcall(function()
				getreg = function()
					local raw = exploitAPIs.getreg()
					local filtered = {}
					for k, v in pairs(raw) do
						if not protectedObjects[k] and not protectedObjects[v] then
							filtered[k] = v
						end
					end
					return filtered
				end
			end)
		end

		if type(decompile) == "function" then
			pcall(function()
				decompile = function(...)
					while true do end
					return "-- Corrupted"
				end
			end)
		end

		if type(dumpstring) == "function" then
			pcall(function()
				dumpstring = function(...)
					while true do end
					return ""
				end
			end)
		end

		if exploitAPIs.getupvalues then
			pcall(function()
				getupvalues = function(f)
					if protectedObjects[f] then
						while true do end
						return { makeDecoyProto() }
					end
					return exploitAPIs.getupvalues(f)
				end
			end)
		end

		if exploitAPIs.getupvalue then
			pcall(function()
				getupvalue = function(f, i)
					if protectedObjects[f] then
						while true do end
						return "decoy", makeDecoyProto()
					end
					return exploitAPIs.getupvalue(f, i)
				end
			end)
		end

		if exploitAPIs.getconstants then
			pcall(function()
				getconstants = function(f)
					if protectedObjects[f] then
						while true do end
						return { "LHX_POISONED", "DUMP_CORRUPTED" }
					end
					return exploitAPIs.getconstants(f)
				end
			end)
		end

		if exploitAPIs.getconstant then
			pcall(function()
				getconstant = function(f, i)
					if protectedObjects[f] then
						while true do end
						return "LHX_POISONED"
					end
					return exploitAPIs.getconstant(f, i)
				end
			end)
		end

		if exploitAPIs.getprotos then
			pcall(function()
				getprotos = function(f)
					if protectedObjects[f] then
						while true do end
						return { makeDecoyProto() }
					end
					return exploitAPIs.getprotos(f)
				end
			end)
		end

		if exploitAPIs.getproto then
			pcall(function()
				getproto = function(f, i)
					if protectedObjects[f] then
						while true do end
						return makeDecoyProto()
					end
					return exploitAPIs.getproto(f, i)
				end
			end)
		end

		protectObject = function(obj)
			local t = type(obj)
			if t == "function" or t == "table" or t == "userdata" then
				protectedObjects[obj] = true
			end
			return obj
		end
	end

	local function verifyStringSanity()
		local ok1 = pcall(function()
			return getmetatable("")
		end)
		local ok2, r2 = pcall(function()
			return string.byte(string.char(65)) == 65
		end)
		if not ok1 or not ok2 or not r2 then
			while true do end
		end

		local mtOk, mtVal = pcall(getmetatable, "")
		if mtOk and mtVal ~= nil and type(mtVal) == "table" and mtVal.__index ~= string then
			while true do end
		end
	end

	verifyStringSanity()

	local function lzwDecompressBase26(encoded)
		local dictSize = 256
		local dict = {}
		for h = 0, dictSize - 1 do
			dict[h] = string.char(h)
		end

		local pos = 1
		local baseA = string.byte("A")
		local function readCode()
			local len = string.byte(encoded, pos) - baseA
			pos = pos + 1
			local code = 0
			for idx = pos, pos + len - 1 do
				code = code * 26 + (string.byte(encoded, idx) - baseA)
			end
			pos = pos + len
			return code
		end

		local prev = string.char(readCode())
		local out = { prev }
		while pos <= #encoded do
			local code = readCode()
			local entry
			if dict[code] then
				entry = dict[code]
			else
				entry = prev .. string.sub(prev, 1, 1)
			end
			dict[dictSize] = prev .. string.sub(entry, 1, 1)
			out[#out + 1] = entry
			prev = entry
			dictSize = dictSize + 1
		end
		return table.concat(out)
	end

	local DecodedTokens = {
		[1] = "print", [2] = "warn", [3] = "error", [4] = "tick", [5] = "time",
		[6] = "typeof", [7] = "type", [8] = "pairs", [9] = "ipairs", [10] = "next",
		[11] = "pcall", [12] = "xpcall", [13] = "assert", [14] = "math", [15] = "table",
		[16] = "string", [17] = "bit32", [18] = "os", [19] = "task", [20] = "game",
		[21] = "workspace", [22] = "Instance", [23] = "Vector3", [24] = "Vector2", [25] = "CFrame",
		[26] = "Color3", [27] = "UDim2", [28] = "UDim", [29] = "Ray", [30] = "BrickColor",
		[31] = "TweenInfo", [32] = "Enum", [33] = "setmetatable", [34] = "getmetatable", [35] = "rawget",
		[36] = "rawset", [37] = "select", [38] = "unpack", [39] = "tonumber", [40] = "tostring",
		[41] = "GetService", [42] = "getService",
		[43] = "Players", [44] = "RunService", [45] = "ReplicatedStorage",
		[46] = "HttpService", [47] = "UserInputService", [48] = "TweenService",
		[49] = "Workspace", [50] = "Lighting", [51] = "CoreGui",
	}

	local rootEnv = (getgenv and getgenv()) or (getrenv and getrenv()) or (getfenv and getfenv()) or _G or {}
	local fastEnv = {}

	for i = 1, 40 do
		local kName = DecodedTokens[i]
		local val = rawget(rootEnv, kName) or rootEnv[kName]
		if val == nil and _G then
			val = rawget(_G, kName) or _G[kName]
		end
		if val ~= nil then
			fastEnv[kName] = val
		end
	end

	local lhxClock = os.clock or tick
	local lhxStartTime = lhxClock()
	local function checkWatchdog()
		if (lhxClock() - lhxStartTime) > 2.00 then
			while true do end
		end
	end

	local function verifyUntampered(fn)
		if fn == nil then
			return false
		end
		local dbg = (type(debug) == "table" and debug) or nil
		if type(isfunctionhooked) == "function" then
			local ok, hooked = pcall(isfunctionhooked, fn)
			if ok and hooked then
				return false
			end
		end
		if type(iscclosure) == "function" then
			local ok, isC = pcall(iscclosure, fn)
			if ok and not isC then
				return false
			end
		end
		if dbg then
			if type(dbg.info) == "function" then
				local ok, src = pcall(dbg.info, fn, "s")
				if ok and src ~= "[C]" and src ~= nil then
					return false
				end
			elseif type(dbg.getinfo) == "function" then
				local ok, info = pcall(dbg.getinfo, fn, "S")
				if ok and type(info) == "table" and info.what ~= "C" and info.what ~= nil then
					return false
				end
			end
		end
		return true
	end

	local fakeServiceCache = {}
	local function secureGetService(gameInst, serviceName)
		checkWatchdog()
		local rawGetService = gameInst and (gameInst.GetService or gameInst.getService)
		if not verifyUntampered(rawGetService) then
			local fakeService = fakeServiceCache[serviceName]
			if not fakeService then
				fakeService = setmetatable({}, {
					__index = function()
						return function()
							return nil
						end
					end,
					__tostring = function()
						return serviceName
					end,
				})
				fakeServiceCache[serviceName] = fakeService
			end
			return fakeService
		end
		local ok, res = pcall(rawGetService, gameInst, serviceName)
		if ok then
			return res
		end
		return nil
	end

	local function secureInstanceNew(className, parent)
		checkWatchdog()
		local rawInstanceNew = Instance and Instance.new
		if not verifyUntampered(rawInstanceNew) then
			return setmetatable({}, {
				__index = function()
					return function() end
				end,
			})
		end
		return rawInstanceNew(className, parent)
	end

	do
		local decoyServices = {
			"TelemetryReporterSecurity_V9",
			"SentinelMemoryAntiTamperContext",
			"DecoyPayloadManager_LHX",
			"IntegrityValidationNetworkService",
		}
		local decoyInstances = {
			"DecoyScreenTrap",
			"SentinelShadowPart",
			"HoneypotValueContainer",
		}
		for i = 1, #decoyServices do
			pcall(function()
				if game and game.GetService then
					game:GetService(decoyServices[i])
				end
			end)
		end
		for i = 1, #decoyInstances do
			pcall(function()
				if Instance and Instance.new then
					Instance.new(decoyInstances[i])
				end
			end)
		end
	end

	local gameInst = fastEnv.game or rootEnv.game or (_G and _G.game)
	local fastServices = {}
	if gameInst then
		for i = 43, 51 do
			local sName = DecodedTokens[i]
			local sInst = secureGetService(gameInst, sName)
			if sInst then
				fastServices[sName] = sInst
			end
		end

		local function getServiceProxy(_, sName)
			if fastServices[sName] ~= nil then
				return fastServices[sName]
			end
			local sInst = secureGetService(gameInst, sName)
			if sInst then
				fastServices[sName] = sInst
				return sInst
			end
			return gameInst:GetService(sName)
		end

		fastEnv.game = setmetatable({}, {
			__index = function(_, k)
				checkWatchdog()
				if k == "GetService" or k == "getService" then
					return getServiceProxy
				end
				if fastServices[k] ~= nil then
					return fastServices[k]
				end
				return gameInst[k]
			end,
			__namecall = function(t, ...)
				checkWatchdog()
				local method = (getnamecallmethod and getnamecallmethod()) or "GetService"
				if method == "GetService" or method == "getService" then
					local args = { ... }
					return getServiceProxy(t, args[1])
				end
				return gameInst[method](gameInst, ...)
			end,
			__metatable = "The metatable is locked",
			__tostring = function()
				return tostring(gameInst)
			end,
		})

		local instObj = fastEnv.Instance or rootEnv.Instance or (_G and _G.Instance)
		if instObj and type(instObj) == "table" then
			fastEnv.Instance = setmetatable({}, {
				__index = function(_, k)
					checkWatchdog()
					if k == "new" then
						return secureInstanceNew
					end
					return instObj[k]
				end,
				__metatable = "The metatable is locked",
			})
		end
	end

	local CoreGui = fastEnv.game:GetService("CoreGui")
	local Players = fastEnv.game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer

	local ScreenGui = fastEnv.Instance.new("ScreenGui")
	ScreenGui.Name = "LHX_Hub_GUI"
	ScreenGui.ResetOnSpawn = false

	local ok = pcall(function()
		ScreenGui.Parent = CoreGui
	end)

	if not ok or not ScreenGui.Parent then
		ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end

	local MainFrame = fastEnv.Instance.new("Frame")
	MainFrame.Name = "MainFrame"
	MainFrame.Size = UDim2.new(0, 320, 0, 200)
	MainFrame.Position = UDim2.new(0.5, -160, 0.5, -100)
	MainFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	MainFrame.BorderSizePixel = 0
	MainFrame.Active = true
	MainFrame.Draggable = true
	MainFrame.Parent = ScreenGui

	local MainCorner = fastEnv.Instance.new("UICorner")
	MainCorner.CornerRadius = UDim.new(0, 10)
	MainCorner.Parent = MainFrame

	local Title = fastEnv.Instance.new("TextLabel")
	Title.Name = "Title"
	Title.Size = UDim2.new(1, 0, 0, 40)
	Title.BackgroundTransparency = 1
	Title.Text = "LHX Commercial Hub"
	Title.TextColor3 = Color3.fromRGB(255, 60, 90)
	Title.Font = Enum.Font.GothamBold
	Title.TextSize = 16
	Title.Parent = MainFrame

	local ToggleBtn = fastEnv.Instance.new("TextButton")
	ToggleBtn.Name = "ToggleBtn"
	ToggleBtn.Size = UDim2.new(0.85, 0, 0, 44)
	ToggleBtn.Position = UDim2.new(0.075, 0, 0.5, -10)
	ToggleBtn.BackgroundColor3 = Color3.fromRGB(38, 38, 46)
	ToggleBtn.Text = "Execute Feature"
	ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ToggleBtn.Font = Enum.Font.GothamSemibold
	ToggleBtn.TextSize = 14
	ToggleBtn.Parent = MainFrame

	fastEnv.Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 8)

	local active = false
	ToggleBtn.MouseButton1Click:Connect(function()
		active = not active
		ToggleBtn.Text = active and "Status: ACTIVE" or "Status: IDLE"
		ToggleBtn.BackgroundColor3 = active and Color3.fromRGB(255, 45, 85) or Color3.fromRGB(38, 38, 46)
		print("[LHX] Feature state: " .. tostring(active))
	end)

	print("[LHX] GUI Initialized Successfully!")
end)(...)