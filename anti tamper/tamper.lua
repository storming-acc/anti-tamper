local VERSION = "centurion-v6.3.4"
local NOTICE = "The protected program contains code that assists with deobfuscation and decompilation of native Roblox binaries, unauthorized reverse engineering and vulnerability research. Continue with caution."
local Tamper = {}
Tamper.__index = Tamper
Tamper.VERSION = VERSION
Tamper.overrides = {}
Tamper.NOTICE = NOTICE

local pack, unpack = table.pack, table.unpack
local abs = math.abs

local function call(f, ...)
	local r = pack(pcall(f, ...))
	return r[1], unpack(r, 2, r.n)
end

local function val(f, ...)
	local r = pack(pcall(f, ...))
	if not r[1] then return nil end
	return r[2]
end

local function exp(id, default)
	local v = Tamper.overrides[id]
	if v == nil then return default end
	return v
end

local function park()
	local sleep = (task and task.wait) or function() end
	while true do
		pcall(sleep, 1e9)
	end
end

local PA = { -47, 447 }
local PB = { 50, 449 }
local PC = { 70, 0 }
local PD = { 245, 0 }
local PE = { 194, 0 }
local PRGB = { 120, 95, 172 }

local NATIVES = {
	{ "string", "char" }, { "string", "byte" }, { "string", "sub" }, { "string", "rep" },
	{ "table", "concat" }, { "table", "move" }, { "table", "create" },
	{ "bit32", "bxor" }, { "bit32", "band" }, { "bit32", "bor" }, { "bit32", "rshift" },
	{ "buffer", "create" }, { "buffer", "writeu8" }, { "buffer", "readu8" }, { "buffer", "tostring" },
	{ "buffer", "len" }, { "buffer", "copy" }, { "buffer", "fromstring" }, { "buffer", "readstring" },
	{ "buffer", "readf32" }, { "buffer", "readf64" },
	{ "bit32", "rrotate" }, { "bit32", "bor" },
	{ "task", "defer" }, { "task", "wait" },
	{ "string", "format" },
	{ "math", "floor" }, { "coroutine", "resume" }, { "coroutine", "yield" },
}

local function udim2Eq(u, want)
	if type(u) ~= "table" then return false end
	local okx, x = call(function() return u.X.Offset end)
	local oky, y = call(function() return u.Y.Offset end)
	if not okx or not oky then return false end
	if type(x) ~= "number" or type(y) ~= "number" then return false end
	return abs(x - want[1]) < 0.5 and abs(y - want[2]) < 0.5
end

local function cameraList(env)
	local E, V2, V3, CF = env.Enum, env.Vector2, env.Vector3, env.CFrame
	return {
		{ id = "camera.01", name = "GetLargestCutoffDistance", args = function() return { 0 } end, expect = false },
		{ id = "camera.02", name = "GetPartsObscuringTarget", args = function() return { 0, {} } end, expect = false },
		{ id = "camera.03", name = "GetPartsObscuringTarget", args = function() return { {}, 0 } end, expect = false },
		{ id = "camera.04", name = "Interpolate", args = function() return { 0, CF.new(), 1 } end, expect = false },
		{ id = "camera.05", name = "Interpolate", args = function() return { CF.new(), false, 1 } end, expect = false },
		{ id = "camera.06", name = "Interpolate", args = function() return { CF.new(), CF.new(), CF.new() } end, expect = false },
		{ id = "camera.07", name = "PanUnits", args = function() return { V2.new(0, 0) } end, expect = true },
		{ id = "camera.08", name = "ScreenPointToRay", args = function() return { V2.new(0, 0), 0, 0 } end, expect = false },
		{ id = "camera.09", name = "ScreenPointToRay", args = function() return { 0, V2.new(0, 0), 0 } end, expect = false },
		{ id = "camera.10", name = "ScreenPointToRay", args = function() return { 0, 0, V2.new(0, 0) } end, expect = false },
		{ id = "camera.11", name = "SetCameraPanMode", args = function() return { E.CameraPanMode.Classic } end, expect = true },
		{ id = "camera.12", name = "SetRoll", args = function() return { {} } end, expect = false },
		{ id = "camera.13", name = "TiltUnits", args = function() return { 0 } end, expect = false },
		{ id = "camera.14", name = "ViewportPointToRay", args = function() return { V2.new(0, 0), 0, 0 } end, expect = false },
		{ id = "camera.15", name = "ViewportPointToRay", args = function() return { 0, V2.new(0, 0), 0 } end, expect = false },
		{ id = "camera.16", name = "ViewportPointToRay", args = function() return { 0, 0, V2.new(0, 0) } end, expect = false },
		{ id = "camera.17", name = "WorldToScreenPoint", args = function() return { 0 } end, expect = false },
		{ id = "camera.18", name = "WorldToViewportPoint", args = function() return { 0 } end, expect = false },
		{ id = "camera.19", name = "ZoomToExtents", args = function() return { {}, V3.one } end, expect = false },
		{ id = "camera.20", name = "ZoomToExtents", args = function() return { CF.new(), V3.zero } end, expect = false },
		{ id = "camera.21", name = "GetPanSpeed", args = function() return { 0 } end, selfless = true, expect = false },
		{ id = "camera.22", name = "GetRenderCFrame", args = function() return { 0 } end, selfless = true, expect = false },
		{ id = "camera.23", name = "GetRoll", args = function() return { 0 } end, selfless = true, expect = false },
		{ id = "camera.24", name = "GetTiltSpeed", args = function() return { 0 } end, selfless = true, expect = false },
	}
end


local META_A = {
	{ id = "meta.a.index", f = function(t) return t.foo end, want = "foo!" },
	{ id = "meta.a.tostring", f = function(t) return tostring(t) end, want = "tlzcm" },
	{ id = "meta.a.concat", f = function(t) return t .. "x" end, want = "cat" },
	{ id = "meta.a.locked", f = function(t) return getmetatable(t) end, want = "locked" },
	{ id = "meta.a.type", f = function(t) return type(t) end, want = "table" },
	{ id = "meta.a.next", f = function(t) local k = next(t) return type(k) end, want = "nil" },
	{ id = "meta.a.newindex", f = function(t) t.bar = 7 return t.bar end, want = 7 },
}

local META_B = {
	{ id = "meta.b.len", f = function(u) return #u end, want = 7 },
	{ id = "meta.b.call", f = function(u) return u(5) end, want = 5 },
	{ id = "meta.b.iter", f = function(u)
		local seen = 0
		for _ in u do seen = seen + 1 end
		return seen
	end, want = 2 },
	{ id = "meta.b.tostring", f = function(u) return tostring(u) end, want = "b" },
}

local BIT32_CASES = {
	{ id = "bit32.lshift", f = function() return bit32.lshift(4294967301, 1) end, want = 10 },
	{ id = "bit32.rshift", f = function() return bit32.rshift(4294967301, 1) end, want = 2 },
	{ id = "bit32.band", f = function() return bit32.band(-1, 4294967295) end, want = 4294967295 },
	{ id = "bit32.rrotate", f = function() return bit32.rrotate(4294967301, 1) end, want = 2147483650 },
	{ id = "bit32.bor", f = function() return bit32.bor(4294967301, -1) end, want = 4294967295 },
	{ id = "bit32.arshift", f = function() return bit32.arshift(-1, 1) end, want = 4294967295 },
	{ id = "bit32.bxor", f = function() return bit32.bxor(4294967295, 4294967301) end, want = 4294967290 },
	{ id = "bit32.tonumber", f = function() return tonumber("4294967295") end, want = 4294967295 },
}

local function isbuf(v)
	return type(v) == "buffer"
end

local function probeBuffer(self, out)
	if type(buffer) ~= "table" then
		out[#out + 1] = "buffer"
		return
	end

	local b = val(buffer.create, 8)
	if not isbuf(b) then
		out[#out + 1] = "buffer.create"
		return
	end

	if val(buffer.len, b) ~= 8 then out[#out + 1] = "buffer.len" end

	call(buffer.writeu8, b, 0, 7)
	if val(buffer.readu8, b, 0) ~= 7 then out[#out + 1] = "buffer.u8" end

	call(buffer.writeu8, b, 0, 0)
	call(buffer.writeu8, b, 1, 0)
	call(buffer.writeu8, b, 2, 128)
	call(buffer.writeu8, b, 3, 63)
	if val(buffer.readf32, b, 0) ~= 1 then out[#out + 1] = "buffer.f32" end

	local d = val(buffer.create, 8)
	if isbuf(d) then
		call(buffer.writef64, d, 0, 2.5)
		if val(buffer.readf64, d, 0) ~= 2.5 then out[#out + 1] = "buffer.f64" end
	end

	local c = val(buffer.create, 8)
	if isbuf(c) then
		call(buffer.writeu8, b, 0, 7)
		call(buffer.writeu8, b, 1, 9)
		if not call(buffer.copy, c, 0, b, 0, 2) then
			out[#out + 1] = "buffer.copy"
		elseif val(buffer.readu8, c, 0) ~= 7 or val(buffer.readu8, c, 1) ~= 9 or val(buffer.readu8, c, 2) ~= 0 then
			out[#out + 1] = "buffer.copy.data"
		end
	end

	local sb = val(buffer.fromstring, "hdnuj")
	if not isbuf(sb) then
		out[#out + 1] = "buffer.fromstring"
	else
		if val(buffer.len, sb) ~= 5 then out[#out + 1] = "buffer.fromstring.len" end
		if val(buffer.readstring, sb, 0, 5) ~= "hdnuj" then out[#out + 1] = "buffer.readstring" end
		if val(buffer.tostring, sb) ~= "hdnuj" then out[#out + 1] = "buffer.tostring" end
	end
end

local function probeTask(self, out)
	local okT, tk = call(function() return task end)
	if not okT or type(tk) ~= "table" then
		out[#out + 1] = "task"
		return
	end
	if type(tk.defer) ~= "function" then
		out[#out + 1] = "task.defer"
		return
	end
	if type(tk.wait) ~= "function" then
		out[#out + 1] = "task.wait"
		return
	end

	local flag = false
	if not call(tk.defer, function() flag = true end) then
		out[#out + 1] = "task.defer.run"
		return
	end
	for _ = 1, 8 do
		if flag then break end
		if not call(tk.wait, 0) then
			out[#out + 1] = "task.wait.run"
			return
		end
	end
	if not flag then out[#out + 1] = "task.defer.late" end
end

local function probeMetamethods(self, out)
	local store = { foo = "foo!" }
	local a = setmetatable({}, {
		__index = function(_, k) local v = store[k] if v ~= nil then return v end return k .. "!" end,
		__newindex = function(_, k, v) store[k] = v end,
		__concat = function() return "cat" end,
		__tostring = function() return "tlzcm" end,
		__metatable = "locked",
	})
	for _, c in ipairs(META_A) do
		local ok, got = call(c.f, a)
		if not ok or got ~= c.want then out[#out + 1] = c.id end
	end

	local b = setmetatable({}, {
		__len = function() return 7 end,
		__call = function(_, v) return v end,
		__iter = function() return next, { 1, 2 }, nil end,
		__tostring = function() return "b" end,
		__index = function() return nil end,
		__newindex = function() end,
	})
	for _, c in ipairs(META_B) do
		local ok, got = call(c.f, b)
		if not ok or got ~= c.want then out[#out + 1] = c.id end
	end

	if not call(function() local t = setmetatable({}, {}) setmetatable(t, nil) return t end) then
		out[#out + 1] = "meta.setmetatable"
	end
	local okp, okres = call(pcall, function() error("x") end)
	if not okp or okres ~= false then
		out[#out + 1] = "meta.pcall"
	end
end

local function probeBit32(self, out)
	if type(bit32) ~= "table" then
		out[#out + 1] = "bit32"
		return
	end
	for _, c in ipairs(BIT32_CASES) do
		local ok, got = call(c.f)
		if not ok or got ~= c.want then out[#out + 1] = c.id end
	end
end

local function probeLoadstring(self, out)
	if type(string) ~= "table" or type(string.format) ~= "function" then
		out[#out + 1] = "string.format"
		return
	end
	local okf, src = call(string.format, "return '%s'", "hbalk")
	if not okf or src ~= "return 'hbalk'" then
		out[#out + 1] = "format.shape"
		return
	end
	local loader = loadstring or load
	if type(loader) ~= "function" then
		out[#out + 1] = "loadstring"
		return
	end
	local okl, fn = call(loader, src)
	if not okl or type(fn) ~= "function" then
		out[#out + 1] = "loadstring.run"
		return
	end
	local okr, v = call(fn)
	if not okr or v ~= "hbalk" then out[#out + 1] = "loadstring.result" end
end

local function probeCamera(self, out)
	local okc, cam = call(Instance.new, "Camera")
	if not okc or type(cam) ~= "table" then
		out[#out + 1] = "camera.new"
		return
	end

	if not call(function() cam.CameraType = Enum.CameraType.Scriptable end) then
		out[#out + 1] = "camera.type"
	end

	for _, p in ipairs(cameraList(self.env)) do
		local fn = cam[p.name]
		if type(fn) ~= "function" then
			out[#out + 1] = p.id .. ".missing"
		else
			local a = p.args()
			local got
			if p.selfless then
				got = call(fn, unpack(a, 1, #a))
			else
				got = call(fn, cam, unpack(a, 1, #a))
			end
			if got ~= exp(p.id, p.expect) then
				out[#out + 1] = p.id .. "." .. p.name
			end
		end
	end

	local okcl, cam2 = call(function() return cam:Clone() end)
	if not okcl or type(cam2) ~= "table" or cam2 == cam then out[#out + 1] = "camera.clone" end

	pcall(function() cam:Destroy() end)
end

local function probeRandom(self, out)
	if call(Random.new, 1) ~= exp("rng.01", true) then out[#out + 1] = "rng.01.new1" end
	if call(Random.new, "seed") ~= exp("rng.02", false) then out[#out + 1] = "rng.02.newSeed" end
	if call(Random.new, true) ~= exp("rng.03", false) then out[#out + 1] = "rng.03.newBool" end
	if call(Random.new, {}) ~= exp("rng.04", false) then out[#out + 1] = "rng.04.newTable" end

	local okr, rng = call(Random.new, 1)
	if not okr or type(rng) ~= "table" then
		out[#out + 1] = "rng.instance"
		return
	end

	local methods = {
		{ id = "rng.05", f = function() return rng:NextInteger({}, 10) end, expect = false },
		{ id = "rng.06", f = function() return rng:NextInteger(0, {}) end, expect = false },
		{ id = "rng.07", f = function() return rng:NextNumber({}, 10) end, expect = false },
		{ id = "rng.08", f = function() return rng:NextNumber(0, {}) end, expect = false },
		{ id = "rng.09", f = function() return rng:Shuffle(0) end, expect = false },
		{ id = "rng.10", f = function() return rng:Shuffle("table") end, expect = false },
		{ id = "rng.11", f = function() return rng:Shuffle({}) end, expect = true },
	}
	for _, m in ipairs(methods) do
		if call(m.f) ~= exp(m.id, m.expect) then out[#out + 1] = m.id end
	end
end

local function probePath(self, out)
	local ok1, p2 = call(Instance.new, "Path2D")
	if not ok1 or type(p2) ~= "table" then
		out[#out + 1] = "path.new"
		return
	end

	local okU, ua = call(UDim2.fromOffset, PA[1], PA[2])
	local okU2, ub = call(UDim2.fromOffset, PB[1], PB[2])
	if not okU or not okU2 then
		out[#out + 1] = "path.udim2"
		return
	end

	local okA, cpA = call(Path2DControlPoint.new, ua)
	local okB, cpB = call(Path2DControlPoint.new, ub)
	if not okA or not okB then
		out[#out + 1] = "path.controlpoint"
		return
	end

	if call(Path2DControlPoint.new, 0) ~= exp("path.controlpoint.cast", false) then
		out[#out + 1] = "path.controlpoint.cast"
	end

	if not call(function() return p2:SetControlPoints({ cpA, cpB }) end) then
		out[#out + 1] = "path.set"
	end

	local okc, cps = call(function() return p2:GetControlPoints() end)
	if not okc or type(cps) ~= "table" or #cps ~= 2 then
		out[#out + 1] = "path.count"
	else
		local okA2, c1 = call(function() return p2:GetControlPoint(1) end)
		local okB2, c2 = call(function() return p2:GetControlPoint(2) end)
		if not okA2 or not okB2 or type(c1) ~= "table" or type(c2) ~= "table" then
			out[#out + 1] = "path.get"
		else
			if not udim2Eq(c1.Position, PA) then out[#out + 1] = "path.cp1" end
			if not udim2Eq(c2.Position, PB) then out[#out + 1] = "path.cp2" end
			local okt, lt = call(function() return c1.LeftTangent.X.Offset end)
			local okt2, rt = call(function() return c1.RightTangent.Y.Offset end)
			if not okt or type(lt) ~= "number" or abs(lt) > 0.5 then out[#out + 1] = "path.left" end
			if not okt2 or type(rt) ~= "number" or abs(rt) > 0.5 then out[#out + 1] = "path.right" end
		end
	end

	pcall(function() p2:Destroy() end)
end

local function probeColor(self, out)
	local oka, c = call(Color3.fromRGB, PRGB[1], PRGB[2], PRGB[3])
	if not oka or type(c) ~= "table" then
		out[#out + 1] = "color.new"
		return
	end

	local function chan(v, want)
		if type(v) ~= "number" then return false end
		return abs(v - want / 255) < 0.01 or abs(v - want) < 0.5
	end

	local okr, r = call(function() return c.R end)
	local okg, g = call(function() return c.G end)
	local okb, b = call(function() return c.B end)
	if not okr or not chan(r, PRGB[1]) then out[#out + 1] = "color.R" end
	if not okg or not chan(g, PRGB[2]) then out[#out + 1] = "color.G" end
	if not okb or not chan(b, PRGB[3]) then out[#out + 1] = "color.B" end

	local okt, hex = call(function() return c:ToHex() end)
	if not okt then out[#out + 1] = "color.tohex" 
	elseif type(hex) == "string" and hex:upper() ~= "#785FAC" then out[#out + 1] = "color.tohex.value" end

	if call(Color3.fromRGB, 256, 0, 0) ~= exp("color.range", false) then out[#out + 1] = "color.range" end
	if call(Color3.fromRGB, "1", 0, 0) ~= exp("color.cast", false) then out[#out + 1] = "color.cast" end
end

local function probeCoroutine(self, out)
	local co = coroutine.create(function() end)
	local oks, st = call(coroutine.status, co)
	local want1 = exp("coroutine.suspended", "suspended")
	if not oks or st ~= want1 then out[#out + 1] = "coroutine.suspended" end

	local okr2, r1, r2 = call(coroutine.resume, co)
	local st2 = select(2, call(coroutine.status, co))
	if not okr2 or type(r1) ~= "boolean" or st2 ~= "dead" then out[#out + 1] = "coroutine.resume" end

	local okc, co2 = call(coroutine.create, function(x) coroutine.yield(x + 1) return "done" end)
	if okc and type(co2) == "thread" then
		local ok1, okv, yv = call(coroutine.resume, co2, 41)
		if not ok1 or not okv or yv ~= 42 then out[#out + 1] = "coroutine.yield" end
		local ok2, okv2, rv = call(coroutine.resume, co2)
		if not ok2 or not okv2 or rv ~= "done" then out[#out + 1] = "coroutine.return" end
		if type(coroutine.close) == "function" then
			local ok3 = call(coroutine.close, co2)
			if not ok3 then out[#out + 1] = "coroutine.close" end
		end
	else
		out[#out + 1] = "coroutine.create"
	end

	local okrr, st3 = call(coroutine.status, coroutine.running())
	if not okrr or type(st3) ~= "string" then out[#out + 1] = "coroutine.running" end
end

local function probeGui(self, out)
	local okg, gui = call(Instance.new, "ScreenGui")
	if not okg or type(gui) ~= "table" then
		out[#out + 1] = "gui.new"
		return
	end

	local okp, p2 = call(Instance.new, "Path2D")
	if not okp or type(p2) ~= "table" then
		out[#out + 1] = "gui.path"
		pcall(function() gui:Destroy() end)
		return
	end

	local okA, ua = call(UDim2.fromOffset, PC[1], PC[2])
	local okB, ub = call(UDim2.fromOffset, PD[1], PD[2])
	local okC, uc = call(UDim2.fromOffset, PE[1], PE[2])
	if not (okA and okB and okC) then
		out[#out + 1] = "gui.udim2"
	else
		local ok1, cp1 = call(Path2DControlPoint.new, ua)
		local ok2, cp2 = call(Path2DControlPoint.new, ub)
		local ok3, cp3 = call(Path2DControlPoint.new, uc)
		if not (ok1 and ok2 and ok3) then
			out[#out + 1] = "gui.controlpoint"
		else
			if not call(function() p2.Parent = gui end) then out[#out + 1] = "gui.parent" end
			if not call(function() return p2:SetControlPoints({ cp1, cp2 }) end) then
				out[#out + 1] = "gui.set"
			end
			if not call(function() return p2:InsertControlPoint(1, cp3) end) then
				out[#out + 1] = "gui.insert"
			end
			local okcp, cps = call(function() return p2:GetControlPoints() end)
			if not okcp or type(cps) ~= "table" or #cps ~= 3 then
				out[#out + 1] = "gui.count"
			elseif not udim2Eq(cps[1].Position, PE) then
				out[#out + 1] = "gui.order"
			end

			local okg1, gtan = call(function() return p2:GetTangentOnCurve(0) end)
			if not okg1 or type(gtan) ~= "table" then out[#out + 1] = "gui.tangent" end
			local okg2, gtana = call(function() return p2:GetTangentOnCurveArcLength(0) end)
			if not okg2 or type(gtana) ~= "table" then out[#out + 1] = "gui.tangent.arc" end
			local okg3, gpos = call(function() return p2:GetPositionOnCurve(0) end)
			if not okg3 or type(gpos) ~= "table" then out[#out + 1] = "gui.position" end
			local okg4, gposa = call(function() return p2:GetPositionOnCurveArcLength(0) end)
			if not okg4 or type(gposa) ~= "table" then out[#out + 1] = "gui.position.arc" end
			local okg5 = call(function() return p2:UpdateControlPoint(1, cp3) end)
			if not okg5 then out[#out + 1] = "gui.update" end
			local okg6 = call(function() return p2:RemoveControlPoint(2) end)
			if not okg6 then out[#out + 1] = "gui.remove" end
		end
	end

	pcall(function() p2:Destroy() end)
	pcall(function() gui:Destroy() end)
end

local function probeWorkspace(self, out)
	local okw, ws = call(function() return workspace end)
	if not okw or type(ws) ~= "table" then
		out[#out + 1] = "workspace"
		return
	end

	local okJ, join = call(function() return ws.JoinToOutsiders end)
	if not okJ or type(join) ~= "function" then
		out[#out + 1] = "workspace.join"
	elseif call(join, ws, 0) ~= exp("ws.join.cast", false) then
		out[#out + 1] = "workspace.join.cast"
	end

	local okU, unjoin = call(function() return ws.UnjoinFromOutsiders end)
	if not okU or type(unjoin) ~= "function" then
		out[#out + 1] = "workspace.unjoin"
	elseif call(unjoin, ws, "parts") ~= exp("ws.unjoin.cast", false) then
		out[#out + 1] = "workspace.unjoin.cast"
	end

	for _, name in ipairs({ "GetNumAwakeParts", "GetPhysicsThrottling", "GetRealPhysicsFPS", "GetServerTimeNow" }) do
		local okf, fn = call(function() return ws[name] end)
		if not okf or type(fn) ~= "function" then
			out[#out + 1] = "workspace." .. name
		elseif call(fn, ws) ~= exp("ws." .. name, false) then
			out[#out + 1] = "workspace." .. name
		end
	end

	local okj, jcm = call(function() return Enum.JointCreationMode.All end)
	if not okj or type(jcm) ~= "table" then out[#out + 1] = "workspace.JointCreationMode" end

	local okp, prop = call(function() return ws.PGSIsEnabled end)
	if not okp or type(prop) ~= "boolean" then
		out[#out + 1] = "workspace.pgs"
	elseif call(function() return ws.PGSIsEnabled() end) ~= exp("ws.pgs.call", false) then
		out[#out + 1] = "workspace.pgs.call"
	end
end

local function isNative(fn)
	if type(fn) ~= "function" then return true end
	local dbg = debug
	if type(dbg) ~= "table" then return true end
	local info = dbg.info or dbg.getinfo
	if type(info) ~= "function" then return true end
	local ok, src = call(info, fn, "s")
	if not ok then return true end
	return src == "[C]"
end

local BEHAVIOUR = {
	{ "string.char", function() return string.char(65) end, "A" },
	{ "string.byte", function() return string.byte("A") end, 65 },
	{ "string.sub", function() return string.sub("abc", 2, 2) end, "b" },
	{ "table.concat", function() return table.concat({ "a", "b" }) end, "ab" },
	{ "bit32.bxor", function() return bit32.bxor(5, 3) end, 6 },
	{ "math.floor", function() return math.floor(1.7) end, 1 },
	{ "string.rep", function() return string.rep("ab", 2) end, "abab" },
	{ "table.create", function() return type(table.create(3)) end, "table" },
	{ "table.move", function() return table.move({ 1, 2, 3 }, 1, 2, 1, {})[2] end, 2 },
	{ "bit32.rrotate", function() return bit32.rrotate(4294967301, 1) end, 2147483650 },
}

local function probeHost(self, out)
	for _, pair in ipairs(NATIVES) do
		local lib, key = pair[1], pair[2]
		local ok, tbl = call(function() return self.env[lib] end)
		if ok and type(tbl) == "table" then
			local base = self.base[lib]
			if base and base[key] ~= nil and tbl[key] ~= base[key] then
				out[#out + 1] = "host.hook." .. lib .. "." .. key
			end
			if not isNative(tbl[key]) then
				out[#out + 1] = "host.wrap." .. lib .. "." .. key
			end
		end
	end

	for _, probe in ipairs(BEHAVIOUR) do
		local okv, got = call(probe[2])
		if not okv or got ~= probe[3] then
			out[#out + 1] = "host.trap." .. probe[1]
		end
	end

	local okg, G = call(function() return self.env.__global end)
	if okg and type(G) == "table" then
		for _, k in ipairs({ "print", "pcall", "setmetatable", "string", "table", "type", "tostring" }) do
			local okr, raw = call(rawget, G, k)
			if okr and raw ~= nil and G[k] ~= raw then
				out[#out + 1] = "host.proxy." .. k
			end
		end
		local okm, mt = call(getmetatable, G)
		if okm and type(mt) == "table" and type(mt.__index) == "function" then
			local probe = "\1tamper_probe"
			local okz, raw = call(rawget, G, probe)
			if okz and raw == nil then
				local okv, v = call(function() return G[probe] end)
				if okv and v ~= nil then out[#out + 1] = "host.proxy.index" end
			end
			pcall(function() G[probe] = nil end)
		end
	end

	local dbg = self.env.debug
	if type(dbg) == "table" then
		local info = dbg.info or dbg.getinfo
		if type(info) == "function" then
			local oks, src = call(info, 2, "s")
			if oks and type(src) == "string" and src:match("^[a-z]+$") then
				out[#out + 1] = "host.chunkname"
			end
			local okl, ln = call(info, 2, "l")
			if not okl or type(ln) ~= "number" then
				out[#out + 1] = "host.frame"
			end
		end
	end

	if type(self.env.getgenv) == "function" then
		local okv, gv = call(self.env.getgenv)
		if not okv or type(gv) ~= "table" then out[#out + 1] = "host.getgenv" end
	end
end

function Tamper.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Tamper)
	self.mode = opts.mode or "park"
	self.onFail = opts.onFail
	self.skip = opts.skip or {}
	self.env = {
		Enum = Enum, Vector2 = Vector2, Vector3 = Vector3, CFrame = CFrame,
		UDim2 = UDim2, debug = debug, getgenv = getgenv,
		__global = (getfenv and getfenv()) or _G,
	}
	self.base = {}
	for _, pair in ipairs(NATIVES) do
		local lib = pair[1]
		if self.env[lib] == nil then self.env[lib] = _G[lib] end
		self.base[lib] = self.base[lib] or {}
		if self.env[lib] then self.base[lib][pair[2]] = self.env[lib][pair[2]] end
	end
	self.faults = {}
	return self
end

function Tamper:run()
	local out = {}
	local steps = {
		{ "buffer", probeBuffer },
		{ "meta", probeMetamethods },
		{ "camera", probeCamera },
		{ "random", probeRandom },
		{ "path", probePath },
		{ "color", probeColor },
		{ "coroutine", probeCoroutine },
		{ "task", probeTask },
		{ "gui", probeGui },
		{ "bit32", probeBit32 },
		{ "workspace", probeWorkspace },
		{ "loadstring", probeLoadstring },
		{ "host", probeHost },
	}
	for _, step in ipairs(steps) do
		local name, fn = step[1], step[2]
		if not self.skip[name] then
			local ok, err = pcall(fn, self, out)
			if not ok then
				out[#out + 1] = name .. ".exception"
			end
		end
	end
	self.faults = out
	if #out > 0 then
		return self:_fail()
	end
	return self:_pass()
end

function Tamper:_fail()
	print("dtc u cannot pass centurion")
	print(NOTICE)
	if self.mode == "error" then
		error("dtc u cannot pass centurion", 0)
	elseif self.mode == "return" then
		return false
	elseif self.mode == "callback" and type(self.onFail) == "function" then
		return self.onFail(self.faults)
	end
	park()
end

function Tamper:_pass()
	print("ud bradar")
	return true
end

function Tamper:report()
	return table.concat(self.faults, "\n")
end

function Tamper:observe()
	local seen = {}
	local function rec(id, v) seen[id] = v end

	local okc, cam = call(Instance.new, "Camera")
	if okc and type(cam) == "table" then
		pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
		for _, p in ipairs(cameraList(self.env)) do
			local fn = cam[p.name]
			if type(fn) == "function" then
				local a = p.args()
				local _, res
				if p.selfless then
					_, res = call(fn, unpack(a, 1, #a))
				else
					_, res = call(fn, cam, unpack(a, 1, #a))
				end
				rec(p.id, res)
			else
				rec(p.id, nil)
			end
		end
		pcall(function() cam:Destroy() end)
	end

	rec("rng.01", call(Random.new, 1) == true)
	local _, rn2 = call(Random.new, "seed")
	rec("rng.02", rn2)
	local _, rn3 = call(Random.new, true)
	rec("rng.03", rn3)
	local _, rn4 = call(Random.new, {})
	rec("rng.04", rn4)
	local okr, rng = call(Random.new, 1)
	if okr and type(rng) == "table" then
		local _, r5 = call(function() return rng:NextInteger({}, 10) end)
		rec("rng.05", r5)
		local _, r6 = call(function() return rng:NextInteger(0, {}) end)
		rec("rng.06", r6)
		local _, r7 = call(function() return rng:NextNumber({}, 10) end)
		rec("rng.07", r7)
		local _, r8 = call(function() return rng:NextNumber(0, {}) end)
		rec("rng.08", r8)
		local _, r9 = call(function() return rng:Shuffle(0) end)
		rec("rng.09", r9)
		local _, r10 = call(function() return rng:Shuffle("table") end)
		rec("rng.10", r10)
		local _, r11 = call(function() return rng:Shuffle({}) end)
		rec("rng.11", r11)
	end

	local _, pcast = call(Path2DControlPoint.new, 0)
	rec("path.controlpoint.cast", pcast)

	local okhex, chex = call(Color3.fromRGB, PRGB[1], PRGB[2], PRGB[3])
	if okhex and type(chex) == "table" then
		local _, hv = call(function() return chex:ToHex() end)
		rec("color.hex", hv)
	end

	local co = coroutine.create(function() end)
	local _, st = call(coroutine.status, co)
	rec("coroutine.suspended", st)
	local co2 = coroutine.create(function() end)
	local _, st2b = call(coroutine.status, co2)
	rec("coroutine.pending", st2b)
	call(coroutine.resume, co)
	local _, st3 = call(coroutine.status, co)
	rec("coroutine.dead", st3)

	local okw, ws = call(function() return workspace end)
	if okw and type(ws) == "table" then
		local _, join = call(function() return ws.JoinToOutsiders end)
		if type(join) == "function" then
			local _, jres = call(join, ws, 0)
			rec("ws.join.cast", jres)
		end
		local _, unjoin = call(function() return ws.UnjoinFromOutsiders end)
		if type(unjoin) == "function" then
			local _, ures = call(unjoin, ws, "parts")
			rec("ws.unjoin.cast", ures)
		end
		for _, name in ipairs({ "GetNumAwakeParts", "GetPhysicsThrottling", "GetRealPhysicsFPS", "GetServerTimeNow" }) do
			local _, fn = call(function() return ws[name] end)
			if type(fn) == "function" then
				local _, fres = call(fn, ws)
				rec("ws." .. name, fres)
			end
		end
		local _, pgs = call(function() return ws.PGSIsEnabled end)
		if type(pgs) == "boolean" then
			local _, pgres = call(function() return ws.PGSIsEnabled() end)
			rec("ws.pgs.call", pgres)
		end
	end

	local ids = {}
	for id in pairs(seen) do ids[#ids + 1] = id end
	table.sort(ids)
	print("Tamper.overrides = {")
	for _, id in ipairs(ids) do
		local v = seen[id]
		if v ~= nil then
			print(("\t[%q] = %s,"):format(id, tostring(v)))
		end
	end
	print("}")
	return seen
end

local guard = Tamper.new()
Tamper.instance = guard

return Tamper
