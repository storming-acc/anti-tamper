local Step = require("../step")
local RandomStrings = require("../randomstrings")
local Parser = require("../parser")
local Enums = require("../enums")
local logger = require("../../logger")

local AntiTamper = Step:extend()
AntiTamper.Description = "This Step Breaks your Script when it is modified. This is only effective when using the new VM."
AntiTamper.Name = "Anti Tamper"

AntiTamper.SettingsDescriptor = {
	UseDebug = {
		type = "boolean",
		default = true,
		description = "Use debug library. (Recommended, however scripts will not work without debug library.)",
	},
	DebugDtc = {
		type = "boolean",
		default = false,
		description = "Show DTC count on kick instead of default message.",
	},
}

local function generateSanityCheck()
	local sanityCheckAnswers = {}
	local sanityPasses = math.random(1, 10)
	for i = 1, sanityPasses do
		sanityCheckAnswers[i] = (math.random(1, 2 ^ 24) % 2 == 1)
	end
	local primaryCheck = RandomStrings.randomString()
	local codeParts = {}
	local function addCode(fmt, ...)
		table.insert(codeParts, string.format(fmt, ...))
	end

	local function generateAssignment(idx)
		local index = math.min(idx, sanityPasses)
		addCode("            valid = %s;\n", tostring(sanityCheckAnswers[index]))
	end
	local function generateValidation(idx)
		local index = math.min(idx - 1, sanityPasses)
		addCode("            if valid == %s then\n", tostring(sanityCheckAnswers[index]))
		addCode("            else\n")
		addCode("                while true do end\n")
		addCode("            end\n")
	end

	addCode("do local valid = '%s';", primaryCheck)
	addCode("for i = 0, %d do\n", sanityPasses)
	for i = 0, sanityPasses do
		if i == 0 then
			addCode("        if i == 0 then\n")
			addCode("            if valid ~= '%s' then\n", primaryCheck)
			addCode("                while true do end\n")
			addCode("            end\n")
			addCode("            valid = %s;\n", tostring(sanityCheckAnswers[1]))
		elseif i == 1 then
			addCode("        elseif i == 1 then\n")
			addCode("            if valid == %s then\n", tostring(sanityCheckAnswers[1]))
			addCode("            end\n")
		else
			addCode("        elseif i == %d then\n", i)
			if i % 2 == 0 then
				generateAssignment(i)
			else
				generateValidation(i)
			end
		end
	end
	addCode("        end\n")
	addCode("    end\n")
	addCode("do valid = true end\n")
	return table.concat(codeParts)
end

local function generateSecureKey()
	local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"
	local key = "REALTIME_"
	for i = 1, 16 do
		key = key .. chars:sub(math.random(1, #chars), math.random(1, #chars))
	end
	return key
end

function AntiTamper:init(settings) end

function AntiTamper:apply(ast, pipeline)
	local code = generateSanityCheck()

	if self.UseDebug then
		code = code .. string.format([[
			local sethook = debug and debug.sethook or function() end;
			local allowedLine = nil;
			local called = 0;
			sethook(function(s, line)
				if not line then return end
				called = called + 1;
				if allowedLine then
					if allowedLine ~= line then
						sethook(error, "l", 5);
					end
				else
					allowedLine = line;
				end
			end, "l", 5);
			(function() end)();
			(function() end)();
			sethook();
			if called < 2 then
				detected("debug_hook_calls");
			end

			local funcs = {pcall, string.char, debug.info}
			for i = 1, #funcs do
				if debug.info(funcs[i], "s") ~= "[C]" then
					detected("debug_hook_func_what");
				end
				if debug.getupvalue(funcs[i], 1) then
					detected("debug_hook_upvalue");
				end
			end
		]])
	end

	code = code .. "local debugDtc = " .. tostring(self.DebugDtc or false) .. ";\n" .. [[
		local dtcList = {};
		local function detected(name)
			if debugDtc then
				warn("[DTC] " .. tostring(name));
			end
			valid = false;
		end
		local function dtcDetected(name)
			if debugDtc then
				warn("[DTC] " .. tostring(name));
			end
			dtcList[#dtcList + 1] = name;
		end

		local gmatch = string.gmatch;
		local err = function() error("Tamper detected", 0) end;
		local random = math.random;
		local tblconcat = table.concat;
		local n = random(3, 65);
		local acc1 = 0;
		local acc2 = 0;
		local antiTamperOk, antiTamperErr = pcall(function()

		do
			local c = {
				{"DistributedGameTime", workspace.DistributedGameTime >= 0, true},
				{"PlaceVersion", game.PlaceVersion > 0 or 1, true},
				{"JobId", game.JobId ~= "", true},
				{"GameId", game.GameId > 0, true},
				{"TouchEnabled", game:GetService("UserInputService").TouchEnabled ~= nil, true},
				{"KeyboardEnabled", game:GetService("UserInputService").KeyboardEnabled ~= nil, true},
				{"MouseEnabled", game:GetService("UserInputService").MouseEnabled ~= nil, true},
				{"HttpEnabled", game:GetService("HttpService").HttpEnabled, false},
				{"SoundService.RespectFilteringEnabled", game:GetService("SoundService").RespectFilteringEnabled, true},
				{"CurrentCamera", workspace.CurrentCamera ~= nil, true},
				{"Terrain", workspace:FindFirstChildOfClass("Terrain") ~= nil, true},
				{"Players", game:GetService("Players") ~= nil, true}
			}
			local failed = false;
			for _, v in ipairs(c) do
				if v[2] ~= v[3] then
					failed = true;
					break;
				end
			end
			if failed then
				detected("c_table_validation");
			end
		end

		do
			local integrityState = true;
			local secureKey = "]] .. generateSecureKey() .. [[";
			local function verifyCore()
				local ok1, a1 = pcall(debug.info, task.spawn, "a");
				local ok2, a2 = pcall(debug.info, print, "a");
				if not ok1 or not ok2 or a1 ~= 0 or a2 ~= 0 then return false; end
				return true;
			end
			local function performStaticChecks()
				if not verifyCore() then return false; end
				local isStackValid = true;
				local _, stackErr = pcall(function()
					local function checkStack(depth)
						if depth > 0 then checkStack(depth - 1) else error("stack_marker"); end
					end
					checkStack(3);
				end);
				if not stackErr or not string.find(stackErr, "stack_marker") then isStackValid = false; end
				if not isStackValid then return false; end
				local isNativeBehavior = true;
				local sampleTable = {x = 10, y = 20};
				if #sampleTable ~= 0 or table.find(sampleTable, 10) ~= nil then isNativeBehavior = false; end
				if not isNativeBehavior then return false; end
				local isStringSecure = true;
				local _, strCheck = pcall(string.sub, "luau_secure", 1, 4);
				if strCheck ~= "luau" then isStringSecure = false; end
				if not isStringSecure then return false; end
				local isTypeSecure = true;
				if type(pcall) ~= "function" or type(print) ~= "function" then isTypeSecure = false; end
				if not isTypeSecure then return false; end
				local isMathSecure = true;
				if math.sqrt(16) ~= 4 or math.ceil(4.2) ~= 5 then isMathSecure = false; end
				if not isMathSecure then return false; end
				local stringIntegrity = true;
				if string.lower("ABC") ~= "abc" or string.upper("abc") ~= "ABC" or string.len("123") ~= 3 then stringIntegrity = false; end
				if not stringIntegrity then return false; end
				local tableFunctions = true;
				if type(table.insert) ~= "function" or type(table.remove) ~= "function" or type(table.concat) ~= "function" then tableFunctions = false; end
				if not tableFunctions then return false; end
				local luauPackCheck = true;
				if type(table.insert) ~= "function" or type(table.remove) ~= "function" then luauPackCheck = false; end
				if not luauPackCheck then return false; end
				local stringFormatCheck = true;
				if string.format("%d", 100) ~= "100" or string.format("%s", "test") ~= "test" then stringFormatCheck = false; end
				if not stringFormatCheck then return false; end
				local bitwiseCheck = true;
				if bit32.band(5, 3) ~= 1 or bit32.bor(4, 2) ~= 6 or bit32.bxor(5, 3) ~= 6 then bitwiseCheck = false; end
				if not bitwiseCheck then return false; end
				local tableClearCheck = true;
				local clearTable = {1, 2, 3};
				table.clear(clearTable);
				if next(clearTable) ~= nil then tableClearCheck = false; end
				if not tableClearCheck then return false; end
				return true;
			end
			local function runRealTimeMonitor()
				while integrityState do
					if not verifyCore() then integrityState = false; end
					local schedulerCheck = pcall(function()
						if type(task.spawn) ~= "function" or type(task.wait) ~= "function" then integrityState = false; end
					end);
					if not schedulerCheck then integrityState = false; end
					local tableIntegrity = pcall(function()
						local t = {A = 1};
						if next(t) ~= "A" or #t ~= 0 then integrityState = false; end
					end);
					if not tableIntegrity then integrityState = false; end
					local clockCheck = pcall(function()
						local t1 = os.clock();
						local t2 = os.clock();
						if t2 < t1 then integrityState = false; end
					end);
					if not clockCheck then integrityState = false; end
					local typeVerification = pcall(function()
						if type(integrityState) ~= "boolean" or type(secureKey) ~= "string" then integrityState = false; end
					end);
					if not typeVerification then integrityState = false; end
					local pcallBehavior = pcall(function()
						local s, e = pcall(function() error("loop_test"); end);
						if s or not e or not string.find(e, "loop_test") then integrityState = false; end
					end);
					if not pcallBehavior then integrityState = false; end
					local mathLoopCheck = pcall(function()
						if math.abs(-5) ~= 5 or math.max(1, 10) ~= 10 or math.min(1, 10) ~= 1 then integrityState = false; end
					end);
					if not mathLoopCheck then integrityState = false; end
					local stringMatchCheck = pcall(function()
						if string.match("hello", "ell") ~= "ell" or string.gsub("apple", "p", "b") ~= "abble" then integrityState = false; end
					end);
					if not stringMatchCheck then integrityState = false; end
					local pairsBehavior = pcall(function()
						local count = 0;
						for k, v in pairs({1, 2, 3}) do count = count + 1; end
						if count ~= 3 then integrityState = false; end
					end);
					if not pairsBehavior then integrityState = false; end
					local coroutineBehavior = pcall(function()
						local co = coroutine.create(function() coroutine.yield("running"); end);
						local _, res = coroutine.resume(co);
						if res ~= "running" or coroutine.status(co) ~= "suspended" then integrityState = false; end
					end);
					if not coroutineBehavior then integrityState = false; end
					local xpcallBehavior = pcall(function()
						local handled = false;
						xpcall(function() error("xpcall_test"); end, function(err) if string.find(err, "xpcall_test") then handled = true; end end);
						if not handled then integrityState = false; end
					end);
					if not xpcallBehavior then integrityState = false; end
					local stringByteCheck = pcall(function()
						if string.byte("A") ~= 65 or string.char(66) ~= "B" then integrityState = false; end
					end);
					if not stringByteCheck then integrityState = false; end
					if not integrityState then
						while true do
							pcall(function() return coroutine.yield(); end);
						end
					end
					task.wait(0.1);
				end
			end
			local isExecutionSafe, verificationResult = pcall(performStaticChecks);
			if not isExecutionSafe or verificationResult ~= true then
				detected("static_checks_failed");
			else
				task.spawn(runRealTimeMonitor);
			end
		end

		do
			local function runAdvancedDiagnostic()
				local startTime = os.clock();
				for i = 1, 1000 do
					local _ = math.sin(i);
				end
				local duration = os.clock() - startTime;
				if duration > 0.05 then
					return false;
				end
				local callerOk, callerSource = pcall(function()
					return debug.info(3, "s");
				end);
				if callerOk and callerSource then
					if string.find(callerSource, "=[") or string.find(callerSource, "string") then
						return false;
					end
				end
				local _, err = pcall(function()
					return loadstring("local a = 1")();
				end);
				if err and (string.find(string.lower(err), "log") or string.find(string.lower(err), "env")) then
					return false;
				end
				local testFunc = math.random;
				local isNative = pcall(function()
					return debug.info(testFunc, "a") == 0;
				end);
				if not isNative then
					return false;
				end
				return true;
			end
			local success, state = pcall(runAdvancedDiagnostic);
			if not success or state ~= true then
				detected("advanced_diagnostic");
			end
		end

		do
			local output = tostring(function() end);
			local hexval = output:match("^function: 0x(%x+)$");
			if not hexval or #hexval ~= 16 then
				detected("function_hex");
			end
		end

		do
			local ok = pcall(function()
				local st = SharedTable.new();
				st["count"] = 10;
				local seenOld = nil;
				SharedTable.update(st, "count", function(old)
					seenOld = old;
					return old + 5;
				end);
				if not (seenOld == 10 and st["count"] == 15) then
					detected("shared_table");
				end
			end);
			if not ok then
				detected("shared_table");
			end
		end

		-- c_* detection checks moved to detects_backup.lua
		do
			local ok = pcall(function()
				local filter = Instance.new("AudioFilter");
				filter.FilterType = Enum.AudioFilterType.Lowpass12dB;
				filter.Frequency = 1000;
				filter.Q = 1;
				local gainAtLow = filter:GetGainAt(100);
				local gainAtCutoff = filter:GetGainAt(1000);
				local gainAtHigh = filter:GetGainAt(10000);
				filter:Destroy();
				if not (type(gainAtLow) == "number" and gainAtLow > gainAtHigh) then
					detected("audio_filter");
				end
			end);
			if not ok then detected("audio_filter"); end
		end

		local function genErr()
			local r = math.random;
			local x1 = ]] .. tostring(math.random(1, 2^24)) .. [[;
			local x2 = ]] .. tostring(math.random(1, 2^24)) .. [[;
			local a = x1 - "]] .. RandomStrings.randomString() .. [[" ^ x2;
			local s = "]] .. RandomStrings.randomString() .. [[";
			return s / a;
		end

		do
			local ok, p = pcall(function() return Instance.new("Part") end)
			if ok and p then
				local t = {
					{255,0,0},
					{256,0,0},
					{-1,0,0},
					{math.huge,0,0},
					{0/0,0,0},
					{999999,0,0},
					{1/255,0,0},
				}
				local s = "0000000"
				local o = {}
				for i,v in ipairs(t) do
					local ok,b = pcall(function()
						local r,g,b = v[1],v[2],v[3]
						p.Color = Color3.new(r,g,b)
						local c = p.Color
						return c.R == r and c.G == g and c.B == b
					end)
					o[i] = ok and (b and "1" or "0") or "0"
				end
				if table.concat(o) ~= s then
					detected("instance_color");
				end
			else
				detected("instance_color");
			end
		end

		do
			local ok = pcall(function()
				Instance.new("Instance")
			end)
			if ok then
				detected("instance_new_instance");
			end
		end

		do
			local ok = pcall(writefile, "idk.exe", "lol")
			if ok then
				detected("writefile");
			end
		end

		do
	local r1, r2, r3, r4, r5, r6, r7

	local function check(name, fn)
		local ok, ret = pcall(fn)
		return ok and (ret and 1 or 0) or 0
	end

	r1 = check("CFrame NaN", function()
		local c = CFrame.new(0/0,0,0)
		local s = tostring(c)
		return s:find("nan") ~= nil
	end)

	r2 = check("UDim2 string", function()
		local u = UDim2.new("1",0,0,0)
		return u.X.Scale == "1"
	end)

	r3 = check("BrickColor", function()
		local b = BrickColor.new(9999)
		return b.Number == 9999
	end)

	r4 = check("buffer.create", function()
		local ok = pcall(function()
			buffer.create(-1)
		end)
		return ok
	end)

	r5 = check("task.wait", function()
		local n = task.wait(-1)
		return n == -1
	end)

	r6 = check("PhysicalProperties NaN", function()
		local p = PhysicalProperties.new(0/0,0,0,0,0)
		local s = tostring(p)
		return s:find("nan") ~= nil
	end)

	r7 = check("float precision", function()
		local n = 0.123456789123456789
		local s = string.format("%.20f", n)
		return s == "0.12345678912345678900"
	end)

	local o = {r1, r2, r3, r4, r5, r6, r7}
	local result = ""

	for i = 1, 7 do
		result = result .. tostring(o[i])
	end

	if result ~= "0000000" then
		detected("luau_robustness")
	end
end

		local pcallRet = {pcall(function() return genErr(); end)};
		local origMsg = pcallRet[2];
		local line = tonumber(tostring(origMsg):match(':(%d*):'));
		for i = 1, n do
			local len = math.random(1, 100);
			local n2 = random(0, 255);
			local pos = random(1, len);
			local shouldErr = random(1, 2) == 1;
			local msg = origMsg:gsub(':(%d*):', ':' .. tostring(random(0, 10000)) .. ':');
			local arr = {pcall(function()
				if random(1, 2) == 1 or i == n then
					local line2;
					do
						local r1 = {pcall(function() return genErr(); end)};
						local s1 = tostring(r1[2]);
						local m1 = s1:match(':(%d*):');
						line2 = tonumber(m1);
					end
					valid = valid and line == line2;
				end
				if shouldErr then
					error(msg, 0);
				end
				local arr = {};
				for i = 1, len do
					arr[i] = random(0, 255);
				end
				arr[pos] = n2;
				return arr;
			end)};
			if shouldErr then
				valid = valid and arr[1] == false and arr[2] == msg;
			else
				valid = valid and arr[1];
				acc1 = (acc1 + (arr[2][pos] or 0)) % 256;
				acc2 = (acc2 + n2) % 256;
			end
		end
		valid = valid and acc1 == acc2;

		local dtcCount = 0;

		do
			local telSuccess = pcall(function()
				game:GetService("TeleportService"):Teleport(nil);
			end);
			if telSuccess then
				dtcDetected("teleport_service");
			end
		end

		do
			local ok, player = pcall(function()
				return game:GetService("Players");
			end)
			if ok and player and player.LocalPlayer then
				local starttm = tick();
				local conn;
				conn = player.LocalPlayer.CharacterAdded:Connect(function(newchar)
					conn:Disconnect();
					if tick() - starttm < 0.1 then
						dtcDetected("character_added");
					end
				end);
			elseif not ok then
				dtcDetected("character_added");
			end
		end

		if #dtcList > 0 or dtcCount > 0 then
			if debugDtc and #dtcList > 0 then
				warn("[DTC] Checks triggered: " .. table.concat(dtcList, ", "));
			end
			repeat until true;
		end
		end)
		if not antiTamperOk then
			detected(antiTamperErr or "runtime_error")
		end

		if not valid then
			err()
		end
	end
	]]

	local parsed = Parser:new({LuaVersion = Enums.LuaVersion.LuaU}):parse(code);
	local doStat = parsed.body.statements[1];
	doStat.body.scope:setParent(ast.body.scope);
	table.insert(ast.body.statements, 1, doStat);

	return ast;
end

return AntiTamper;
