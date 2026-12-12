do
    local _P = "pass"
    local _D = "dtc"
    local _c = 0
    local _probe = 0
    local _bType, _bTypeof, _bPcall, _bError = type, typeof, pcall, error
    local _bGetService, _bInstanceNew = game.GetService, Instance.new
    local _bAbs, _bByte = math.abs, string.byte
    local _bPrint, _bWarn, _bGetfenv, _bLoadstring = print, warn, getfenv, loadstring
    local _bRawlen = rawlen
    local _bIscclosure, _bIsclosure = iscclosure, isclosure
    local _bDebugInfo = type(debug) == "table" and rawget(debug, "info") or nil

    local function _trip(n)
        local msg = "Your dumper got detected LOL😂 [probe " .. n .. "]"
        local logged = _bPcall(_bWarn, msg)
        if not logged then _bPcall(_bPrint, msg) end
        _bError(msg, 0)
    end

    local function _f(fn)
        _probe = _probe + 1
        local ok, res = _bPcall(fn)
        if not ok or res ~= true then
            _c = _c + 1
            _trip(_probe)
        end
    end

    _f(function() return typeof(Vector3.new()) == "Vector3" and typeof(CFrame.new()) == "CFrame" and typeof(game) == "Instance" and typeof(Color3.new()) == "Color3" and typeof(BrickColor.new()) == "BrickColor" end)
    _f(function() return game:IsA("DataModel") and type(game.PlaceId) == "number" and game.PlaceId >= 0 end)
    _f(function() return workspace:IsA("Workspace") end)
    _f(function() local rs = game:GetService("RunService") return rs ~= nil and typeof(rs.Heartbeat) == "RBXScriptSignal" and typeof(rs.RenderStepped) == "RBXScriptSignal" and type(rs.IsRunning) == "function" and type(rs:IsRunning()) == "boolean" end)
    _f(function() return type(task) == "table" and type(task.wait) == "function" and type(task.spawn) == "function" and type(task.delay) == "function" and type(task.defer) == "function" end)
    _f(function() local f = Instance.new("Folder") local ok = typeof(f) == "Instance" and f:IsA("Folder") f:Destroy() return ok end)
    _f(function() local players = game:GetService("Players") return players ~= nil and typeof(players) == "Instance" and players:IsA("Players") end)
    _f(function() local hs = game:GetService("HttpService") local guid = hs:GenerateGUID(false) return type(guid) == "string" and #guid == 36 end)
    _f(function() local ts = game:GetService("TweenService") return ts ~= nil and typeof(ts) == "Instance" end)
    _f(function() return type(bit32) == "table" and bit32.band(255, 15) == 15 and bit32.bor(240, 15) == 255 and bit32.bxor(255, 15) == 240 and bit32.lshift(1, 4) == 16 and bit32.rshift(16, 4) == 1 and bit32.bnot(0) == 4294967295 end)
    _f(function() return type(utf8) == "table" and utf8.len("hello") == 5 and type(utf8.charpattern) == "string" end)
    _f(function() local v = Vector3.new(3, 4, 0) local v2 = Vector3.new(1, 0, 0) local v3 = Vector3.new(0, 1, 0) local cr = v2:Cross(v3) return math.abs(v.Magnitude - 5) < 0.0001 and math.abs(v2:Dot(v2) - 1) < 0.0001 and math.abs(cr.Z - 1) < 0.0001 and typeof(cr) == "Vector3" end)
    _f(function() local cf = CFrame.new(1, 2, 3) return math.abs(cf.X - 1) < 0.0001 and math.abs(cf.Y - 2) < 0.0001 and math.abs(cf.Z - 3) < 0.0001 and typeof(cf.Position) == "Vector3" end)
    _f(function() local c = Color3.new(1, 0, 0) return math.abs(c.R - 1) < 0.0001 and math.abs(c.G) < 0.0001 and math.abs(c.B) < 0.0001 end)
    _f(function() return 1 / 0 == math.huge and -1 / 0 == -math.huge and 0 / 0 ~= 0 / 0 and math.floor(1.9) == 1 and math.ceil(1.1) == 2 and math.max(1, 2, 3) == 3 and math.min(1, 2, 3) == 1 and math.abs(-7) == 7 and math.sqrt(9) == 3 end)
    _f(function() return string.byte("A") == 65 and string.char(65) == "A" and string.upper("abc") == "ABC" and string.lower("XYZ") == "xyz" and string.sub("hello", 2, 3) == "el" and string.len("hello") == 5 and string.reverse("abc") == "cba" and string.format("%d", 42) == "42" and string.format("%x", 255) == "ff" and string.format("%.2f", 3.14159) == "3.14" end)
    _f(function() local t = {3, 1, 4, 1, 5} table.sort(t) if t[1] ~= 1 or t[#t] ~= 5 then return false end if table.concat({1, 2, 3}, ",") ~= "1,2,3" then return false end if type(table.pack) ~= "function" or type(table.unpack) ~= "function" then return false end local pk = table.pack(10, 20, 30) if pk.n ~= 3 or pk[2] ~= 20 then return false end local a, b, c = table.unpack({10, 20, 30}) return a == 10 and b == 20 and c == 30 end)
    _f(function() local co = coroutine.create(function() coroutine.yield(42) return 99 end) local ok1, v1 = coroutine.resume(co) local ok2, v2 = coroutine.resume(co) return ok1 and ok2 and v1 == 42 and v2 == 99 and coroutine.status(co) == "dead" end)
    _f(function() local ok, err = _bPcall(function() _bError("s_7x3k") end) if ok or type(err) ~= "string" or not string.find(err, "s_7x3k", 1, true) then return false end local ok2, msg = xpcall(function() _bError("xe_99") end, function(e) return "C:" .. tostring(e) end) return not ok2 and string.find(tostring(msg), "C:", 1, true) ~= nil end)
    _f(function() local mt = {} local obj = setmetatable({}, mt) mt.__index = function(_, k) return k .. "_v" end mt.__newindex = function(t, k, v) rawset(t, k, v * 2) end if obj.hello ~= "hello_v" then return false end obj.n = 5 return rawget(obj, "n") == 10 end)
    _f(function() local t = {1, 2, 3, 4, 5} if not rawequal(1, 1) or rawequal(1, 2) then return false end if type(rawlen) == "function" then if not rawequal(rawlen, _bRawlen) or rawlen(t) ~= 5 then return false end local ok, n = _bPcall(rawlen, "hello") if ok and n ~= 5 then return false end end return true end)
    _f(function() return select("#", 1, 2, 3) == 3 and select(2, 10, 20, 30) == 20 end)
    _f(function() return type(tick) ~= "function" or type(tick()) == "number" end)
    _f(function()
        local okType, typeResult = _bPcall(type, 123)
        local okTypeof, typeofResult = _bPcall(typeof, Vector3.new())
        local okAbs, absResult = _bPcall(math.abs, -17)
        local okByte, byteResult = _bPcall(string.byte, "A")
        local okService, service = _bPcall(function() return game:GetService("RunService") end)
        local okIsA, isRunService = false, false
        if okService and service ~= nil then
            okIsA, isRunService = _bPcall(function() return service:IsA("RunService") end)
        end
        return okType and typeResult == "number" and okTypeof and typeofResult == "Vector3"
            and okAbs and absResult == 17 and okByte and byteResult == 65
            and okService and service ~= nil and okIsA and isRunService == true
            and _bType(pcall) == "function" and _bType(error) == "function"
    end)
    _f(function() local rs1 = game:GetService("RunService") local rs2 = game:GetService("RunService") local ps1 = game:GetService("Players") local ps2 = game:GetService("Players") return rawequal(rs1, rs2) and rawequal(ps1, ps2) and rs1:IsA("RunService") and ps1:IsA("Players") end)
    _f(function() local item = Enum.Material.Plastic return typeof(item) == "EnumItem" and item.Name == "Plastic" and item.EnumType == Enum.Material end)
    _f(function() local a = Vector3.new(2, 3, 4) local b = Vector3.new(5, 7, 11) local sum = a + b local recovered = sum - b return typeof(sum) == "Vector3" and sum.X == 7 and sum.Y == 10 and sum.Z == 15 and (recovered - a).Magnitude < 0.0001 end)
    _f(function() local cf = CFrame.new(7, -2, 9) * CFrame.Angles(0.3, 0.7, -0.2) local point = Vector3.new(3, 4, 5) local roundTrip = cf:PointToObjectSpace(cf:PointToWorldSpace(point)) return typeof(roundTrip) == "Vector3" and (roundTrip - point).Magnitude < 0.0001 end)
    _f(function() local x = bit32.bxor(0xA5, 0x3C) return x == 0x99 and bit32.bxor(x, 0x3C) == 0xA5 and bit32.extract(0xA5, 4, 4) == 10 end)
    _f(function() local t = {alpha = 3, beta = 7, gamma = 11} local count, sum = 0, 0 for _, value in pairs(t) do count = count + 1 sum = sum + value end local key, value = next(t) return count == 3 and sum == 21 and key ~= nil and t[key] == value end)
    _f(function()
        local envs = {}
        local function push(fn, strict) if type(fn) ~= "function" then return end local ok, e = _bPcall(fn) if ok and type(e) == "table" then envs[#envs + 1] = {env = e, strict = strict == true} end end
        if type(getfenv) == "function" then push(function() return getfenv(0) end, true) push(getfenv, true) end
        if type(getrenv) == "function" then push(getrenv, false) end
        if type(getgenv) == "function" then push(getgenv, false) end
        if type(_G) == "table" then envs[#envs + 1] = {env = _G, strict = false} end
        local expected = {type = _bType, typeof = _bTypeof, pcall = _bPcall, error = _bError, print = _bPrint, warn = _bWarn}
        local names = {"print", "warn", "getfenv", "setfenv", "loadstring", "load", "type", "typeof", "pcall", "error"}
        for _, entry in ipairs(envs) do for _, name in ipairs(names) do local v = rawget(entry.env, name) local baseline = expected[name] if entry.strict and baseline ~= nil and v ~= nil and v ~= baseline then return false end if v ~= nil and (name == "print" or name == "warn" or name == "loadstring" or name == "load") and type(v) ~= "function" then return false end end end
        return true
    end)
    _f(function() if type(debug) ~= "table" or type(debug.getinfo) ~= "function" then return true end local names = {"type", "typeof", "pcall", "error", "rawget", "rawset", "rawequal", "next", "pairs"} for _, n in ipairs(names) do local fn = type(_G) == "table" and rawget(_G, n) or nil if type(fn) == "function" then local ok, info = _bPcall(debug.getinfo, fn, "S") if not ok or type(info) ~= "table" or type(info.what) ~= "string" then return true end if info.what ~= "C" then return false end end end return true end)
    _f(function() if type(_G) ~= "table" then return true end local mt = getmetatable(_G) local proxy = type(mt) == "table" and mt.__index ~= nil for _, n in ipairs({"print", "warn", "getfenv", "loadstring"}) do local raw = rawget(_G, n) local direct = _G[n] if raw == nil and direct ~= nil then if not proxy or _G[n] ~= direct then return false end end if raw ~= nil and direct ~= raw then return false end end return true end)
    _f(function() if type(debug) ~= "table" or type(debug.getinfo) ~= "function" then return true end local self_fn local detected = false self_fn = function() local probe = setmetatable({}, {__tostring = function() local luaFrames = 0 for i = 2, 12 do local ok, info = _bPcall(debug.getinfo, i, "Sf") if not ok or type(info) ~= "table" or not info.func then break end if info.func == self_fn then break end if info.what ~= "C" then luaFrames = luaFrames + 1 local src = string.lower(tostring(info.source or info.short_src or "")) if string.find(src, "dumper", 1, true) or string.find(src, "decomp", 1, true) or string.find(src, "spy", 1, true) or string.find(src, "hook", 1, true) or luaFrames >= 3 then detected = true return end end end end}) _bPcall(_bPrint, probe) _bPcall(_bWarn, probe) end self_fn() return not detected end)
    _f(function() if type(debug) ~= "table" then return true end local registryFn = rawget(debug, "getregistry") if type(registryFn) ~= "function" then return true end local ok, reg = _bPcall(registryFn) if not ok or type(reg) ~= "table" then return true end local sigs = {"stage:boot", "stage:decode begin", "stage:integrity ok", "stage:deserialize ok", "stage:compile ok", "stage:run ok", "Logged -- Ran", "Dynamic Load", "AZT"} local hits = 0 local function scan(t, depth) if depth > 2 or type(t) ~= "table" then return end for _, v in pairs(t) do if type(v) == "string" then for _, s in ipairs(sigs) do if string.find(v, s, 1, true) then hits = hits + 1 break end end if hits >= 2 then return end elseif type(v) == "table" and depth < 2 then scan(v, depth + 1) if hits >= 2 then return end end end end scan(reg, 0) return hits < 2 end)
    _f(function() local ref = {print = print, warn = warn, getfenv = getfenv, loadstring = loadstring} if type(task) == "table" and type(task.wait) == "function" then _bPcall(task.wait, 0) end if type(_G) ~= "table" then return true end for k, v in pairs(ref) do local now = rawget(_G, k) if now ~= nil and now ~= v then return false end end return true end)
    _f(function() local sample = function() return true end if _bType(_bIscclosure) == "function" then if not rawequal(iscclosure, _bIscclosure) then return false end local okBuiltin, builtin = _bPcall(_bIscclosure, _bType) local okSample, sampleResult = _bPcall(_bIscclosure, sample) if okBuiltin and okSample then if _bType(builtin) ~= "boolean" or _bType(sampleResult) ~= "boolean" then return false end if builtin ~= true or sampleResult ~= false then return false end end end if _bType(_bIsclosure) == "function" then if not rawequal(isclosure, _bIsclosure) then return false end local okBuiltin, builtin = _bPcall(_bIsclosure, _bType) local okSample, sampleResult = _bPcall(_bIsclosure, sample) if okBuiltin and okSample then if _bType(builtin) ~= "boolean" or _bType(sampleResult) ~= "boolean" then return false end end end return true end)
    _f(function() if _bType(debug) ~= "table" or _bType(_bDebugInfo) ~= "function" then return true end if not rawequal(rawget(debug, "info"), _bDebugInfo) then return false end local function sample(a, b, ...) return a end local ok, source, line, name, argc, vararg, inspected = _bPcall(_bDebugInfo, sample, "slnaf") if not ok then return false end if _bType(source) ~= "string" or _bType(line) ~= "number" then return false end if name ~= nil and _bType(name) ~= "string" then return false end if argc ~= 2 or vararg ~= true or not rawequal(inspected, sample) then return false end return true end)
    _f(function()
        local cs = game:GetService("CollectionService")
        local sig = cs:GetInstanceAddedSignal("ErcveilProbe")
        if typeof(sig) ~= "RBXScriptSignal" then return false end
        if type(sig.Connect) ~= "function" then return false end
        local conn = sig:Connect(function() end)
        if typeof(conn) ~= "RBXScriptConnection" then return false end
        if type(conn.Disconnect) ~= "function" then return false end
        conn:Disconnect()
        return true
    end)
    _f(function()
        if type(debug) ~= "table" or type(debug.info) ~= "function" then return true end
        local s, l, n, a, v = debug.info(print, "slnaf")
        if s ~= "[C]" then return false end
        if l ~= -1 then return false end
        return true
    end)
    _f(function()
        local uis = game:GetService("UserInputService")
        return type(uis.TouchEnabled) == "boolean" and type(uis.KeyboardEnabled) == "boolean"
    end)
    _f(function()
        if type(string.pack) ~= "function" then return true end
        local packed = string.pack("I4", 123456789)
        local unpacked = string.unpack("<I4", packed)
        return unpacked == 123456789 and #packed == 4
    end)
    _f(function()
        if type(task) ~= "table" then return true end
        local t = os.clock()
        task.wait(0.1)
        return (os.clock() - t) >= 0.09
    end)
    _f(function()
        if type(math.noise) ~= "function" then return true end
        local n = math.noise(1.5, 2.5, 3.5)
        return type(n) == "number" and n ~= 0
    end)
    _f(function()
        local cam = workspace.CurrentCamera
        if not cam then return true end
        return typeof(cam) == "Instance" and cam:IsA("Camera")
    end)
    _f(function()
        local hs = game:GetService("HttpService")
        local s = hs:JSONEncode({a = 1})
        return type(s) == "string" and string.find(s, "a") ~= nil
    end)
    _f(function()
        local cf = CFrame.new(1, 2, 3) * CFrame.Angles(math.pi/4, math.pi/4, math.pi/4)
        local pos = cf.Position
        return math.abs(pos.X - 1.0000000000000002) < 1e-10 or math.abs(pos.X - 0.9999999999999998) < 1e-10 or math.abs(pos.X - 1) < 1e-10
    end)
    _f(function()
        local p = Instance.new("Folder")
        local c = Instance.new("Folder")
        c.Parent = p
        local ok = c.Parent == p and #p:GetChildren() == 1 and p:FindFirstChildOfClass("Folder") == c
        p:Destroy()
        return ok
    end)
    _f(function()
        return string.format("%q", "test") == '"test"' and string.format("%x", 255) == "ff"
    end)
    _f(function()
        local t = {Vector3.new(3,0,0), Vector3.new(1,0,0), Vector3.new(2,0,0)}
        table.sort(t, function(a, b) return a.X < b.X end)
        return t[1].X == 1 and t[2].X == 2 and t[3].X == 3
    end)
    _bPcall(_bPrint, _P)
end