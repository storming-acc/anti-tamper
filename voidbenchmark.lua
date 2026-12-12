local checks = {}
local function reg(name, fn) table.insert(checks, {name = name, fn = fn}) end

reg("natives_are_c", function()
    local n = {type,pcall,error,tostring,tonumber,rawequal,rawget,getmetatable,xpcall,select,math.floor}
    for _,v in ipairs(n) do
        if type(v) ~= "function" then return false end
        if type(debug) == "table" and type(debug.info) == "function" then
            local ok,src = pcall(debug.info,v,"s")
            if not ok or src ~= "[C]" then return false end
        end
    end
    return true
end)

reg("primitive_semantics", function()
    local k,v = {}, {}
    local p = setmetatable({[k]=v},{__index=function() return k end})
    if type(k) ~= "table" or type(false) ~= "boolean" or type(0) ~= "number" then return false end
    if not rawequal(k,k) or rawequal(k,v) then return false end
    if rawget(p,k) ~= v or rawget(p,1) ~= nil or p[1] ~= k then return false end
    if type(getmetatable(p)) ~= "table" then return false end
    if tonumber(" -23 ") ~= -23 or tonumber("not-a-number") ~= nil then return false end
    if math.floor(-1.25) ~= -2 or select("#",nil,false,nil) ~= 3 then return false end
    return true
end)

reg("pcall_error_returns", function()
    local k = {}
    local ok,a,b = pcall(function() return k,nil end)
    if not ok or not rawequal(a,k) or b ~= nil then return false end
    local eok,ev = pcall(function() error(k,0) end)
    if eok or not rawequal(ev,k) then return false end
    return true
end)

reg("table_freeze", function()
    if type(table.freeze) == "function" and type(table.isfrozen) == "function" then
        local f = {1}
        local r = table.freeze(f)
        if r ~= f or not table.isfrozen(f) then return false end
        if pcall(function() f[1] = 2 end) then return false end
        if f[1] ~= 1 then return false end
    end
    return true
end)

reg("legacy_alias_distinct", function()
    if elapsedTime ~= nil and elapsedTime == ElapsedTime then return false end
    if BrickColor.Random ~= nil and BrickColor.Random == BrickColor.random then return false end
    if workspace ~= Workspace then return false end
    if gcinfo ~= nil and gcinfo == collectgarbage then return false end
    return true
end)

reg("env_resolvable", function()
    local env = _ENV or (getfenv and getfenv()) or _G
    if type(env) ~= "table" then return false end
    return true
end)

reg("basic_roblox_env", function()
    if type(typeof) ~= "function" then return false end
    if type(getgenv) == "function" then
        local ok,gv = pcall(getgenv)
        if not ok or type(gv) ~= "table" then return false end
    end
    if type(Instance) ~= "table" or type(Instance.new) ~= "function" then return false end
    return true
end)

reg("primitives_all_functions", function()
    local lib = {
        pcall = pcall, xpcall = xpcall, select = select, type = type,
        ipairs = ipairs, tostring = tostring, rawget = rawget,
        setmetatable = setmetatable, getmetatable = getmetatable, next = next,
        tonumber = tonumber, rawequal = rawequal, error = error
    }
    for _,fn in pairs(lib) do if type(fn) ~= "function" then return false end end
    if type(math.floor) ~= "function" then return false end
    if type(table.pack) == "function" and table.pack(1,2,3).n ~= 3 then return false end
    if type(table.create) == "function" and type(table.create(0)) ~= "table" then return false end
    if type(table.concat) == "function" and table.concat({"a","b"}) ~= "ab" then return false end
    if type(table.unpack) == "function" and select("#",table.unpack({7,8})) ~= 2 then return false end
    if type(bit32) == "table" and type(bit32.bxor) == "function" and bit32.bxor(0,0) ~= 0 then return false end
    if type(bit32) == "table" and type(bit32.band) == "function" and bit32.band(255,15) ~= 15 then return false end
    return true
end)

reg("materialservice_roundtrip", function()
    local rsOk,rs = pcall(function() return game:GetService("RunService") end)
    if rsOk and rs:IsClient() then
        local msOk,ms = pcall(function() return game:GetService("MaterialService") end)
        if msOk and ms ~= nil then
            local s = Enum.Material.SmoothPlastic
            local a = pcall(function() ms:SetBaseMaterialOverride(s,"g2s") end)
            local b = pcall(function() ms:SetBaseMaterialOverride(s,"g1xzxc") end)
            if not a or not b then return false
            else
                local got = ms:GetBaseMaterialOverride(s)
                pcall(function() ms:SetBaseMaterialOverride(s,"") end)
                if got ~= "g1xzxc" then return false end
            end
        end
    end
    return true
end)

reg("game_identity", function()
    if typeof(game) ~= "Instance" or game.ClassName ~= "DataModel" then return false end
    if typeof(workspace) ~= "Instance" or workspace.ClassName ~= "Workspace" then return false end
    local rsOk,rs = pcall(function() return game:GetService("RunService") end)
    if not rsOk or typeof(rs) ~= "Instance" or rs.ClassName ~= "RunService" then return false end
    return true
end)

reg("hooks", function()
    local targets = {'print','type','pcall','tostring','typeof','loadstring','load','require','setmetatable','newproxy'}
    local function h(fn)
        if type(fn) ~= "function" then return true end
        local iOk,info = pcall(debug.getinfo,fn)
        if not iOk or type(info) ~= "table" or info.what ~= "C" then return false end
        if type(iscclosure) == "function" then
            local ok,res = pcall(iscclosure,fn)
            if ok and res ~= true then return false end
        end
        return true
    end
    for _,name in ipairs(targets) do
        local env = _ENV or _G
        local v = env[name]
        if not h(v) then return false end
    end
    return true
end)

reg("heartbeat", function()
    local t = 0
    local start = os.clock()
    local conn = game:GetService("RunService").Heartbeat:Connect(function() t += 1 end)
    repeat task.wait() until t >= 2
    conn:Disconnect()
    if (os.clock() - start) < 0.0016 then return false end
    return true
end)

reg("luau_runtime", function()
    if _VERSION ~= "Luau" and type(version) == "function" then
        local vOk,v = pcall(version)
        if vOk and type(v) == "string" and v:find("0.") then return false end
    end
    if workspace ~= Workspace then return false end
    return true
end)

reg("datatypes", function()
    if typeof(Vector3) ~= "table" or typeof(Vector3.new) ~= "function" then return false end
    local v3 = Vector3.new(3,4,0)
    if typeof(v3) ~= "Vector3" or v3.Magnitude ~= 5 then return false end
    local cr = Vector3.new(1,0,0):Cross(Vector3.new(0,1,0))
    if cr.X ~= 0 or cr.Y ~= 0 or cr.Z ~= 1 then return false end
    if typeof(CFrame) ~= "table" or typeof(CFrame.new) ~= "function" then return false end
    local cf = CFrame.new(1,2,3)
    if typeof(cf) ~= "CFrame" or cf.Position ~= Vector3.new(1,2,3) then return false end
    local cf2 = cf * CFrame.new(1,1,1)
    if cf2.Position ~= Vector3.new(2,3,4) then return false end
    if typeof(Color3) ~= "table" or typeof(Color3.new) ~= "function" then return false end
    local c3 = Color3.new(1,0,0)
    if typeof(c3) ~= "Color3" or c3.R ~= 1 or c3.G ~= 0 or c3.B ~= 0 then return false end
    if typeof(UDim2) ~= "table" or typeof(UDim2.new) ~= "function" then return false end
    local ud = UDim2.new(1,0,2,0)
    if typeof(ud) ~= "UDim2" or ud.X.Scale ~= 1 or ud.Y.Scale ~= 2 then return false end
    return true
end)

reg("instance_part", function()
    local pOk,part = pcall(function() return Instance.new("Part") end)
    if not pOk or typeof(part) ~= "Instance" then return false
    elseif part.ClassName ~= "Part" then return false
    elseif not part:IsA("BasePart") then return false
    elseif not part:IsA("PVInstance") then return false
    elseif not part:IsA("Instance") then return false
    else
        local dOk = pcall(function() part:Destroy() end)
        if not dOk then return false end
    end
    return true
end)

reg("enum_keys", function()
    local kOk,kc = pcall(function() return Enum.KeyCode end)
    if not kOk or typeof(kc) ~= "Enum" then return false end
    local wOk,w = pcall(function() return Enum.KeyCode.W end)
    if not wOk or typeof(w) ~= "EnumItem" then return false end
    if w.Name ~= "W" or typeof(w.Value) ~= "number" then return false end
    local uOk,ui = pcall(function() return Enum.UserInputType end)
    if not uOk or typeof(ui) ~= "Enum" then return false end
    return true
end)

reg("game_props", function()
    if typeof(game) ~= "Instance" then return false end
    if typeof(game.GameId) ~= "number" or typeof(game.PlaceId) ~= "number" or typeof(game.JobId) ~= "string" then return false end
    local plOk,pl = pcall(function() return game:GetService("Players") end)
    if not plOk or typeof(pl) ~= "Instance" or pl.ClassName ~= "Players" then return false end
    if typeof(pl.LocalPlayer) ~= "Instance" then return false end
    if pl.LocalPlayer.ClassName ~= "Player" then return false end
    return true
end)

reg("buffer", function()
    if type(buffer) ~= "table" then return false end
    local buf = buffer.create(256)
    if type(buf) ~= "buffer" then return false end
    if buffer.len(buf) ~= 256 then return false end
    buffer.writeu8(buf,0,42)
    if buffer.readu8(buf,0) ~= 42 then return false end
    return true
end)

reg("random", function()
    if type(Random) ~= "table" or type(Random.new) ~= "function" then return false end
    local rOk,rng = pcall(Random.new)
    if not rOk or typeof(rng) ~= "Random" then return false end
    local iOk,i = pcall(function() return rng:NextInteger(1,10) end)
    if not iOk or type(i) ~= "number" then return false end
    local nOk,n = pcall(function() return rng:NextNumber() end)
    if not nOk or type(n) ~= "number" then return false end
    if not pcall(function() return rng:NextUnitVector() end) then return false end
    return true
end)

reg("coroutines", function()
    if type(coroutine) ~= "table" then return false end
    local c1 = type(coroutine.create) == "function"
    local c2 = type(coroutine.resume) == "function"
    local c3 = type(coroutine.status) == "function"
    local c4 = type(coroutine.close) == "function"
    local c5 = type(coroutine.wrap) == "function"
    if not (c1 and c2 and c3 and c4 and c5) then return false end
    local ok,th = pcall(coroutine.create, function() end)
    if not ok then return false end
    if not pcall(coroutine.resume, th) then return false end
    return true
end)

reg("workspace_parent", function()
    if typeof(workspace) ~= "Instance" or typeof(game) ~= "Instance" then return false end
    if workspace.Parent ~= game then return false end
    local sOk = pcall(function() workspace.Parent = nil end)
    if sOk then return false end
    return true
end)

reg("utf8", function()
    if type(utf8) ~= "table" then return false end
    local u1 = type(utf8.char) == "function"
    local u2 = type(utf8.codepoint) == "function"
    local u3 = type(utf8.len) == "function"
    local u4 = type(utf8.offset) == "function"
    local u5 = type(utf8.codes) == "function"
    local u6 = type(utf8.nfcnormalize) == "function"
    local u7 = type(utf8.nfdnormalize) == "function"
    if not (u1 and u2 and u3 and u4 and u5 and u6 and u7) then return false end
    local ok,str = pcall(utf8.char, 65,66,67)
    if not ok or type(str) ~= "string" then return false end
    return true
end)

reg("httpservice", function()
    local hOk,hs = pcall(function() return game:GetService("HttpService") end)
    if not hOk or typeof(hs) ~= "Instance" or hs.ClassName ~= "HttpService" then return false end
    return true
end)

reg("enum_structure", function()
    if typeof(Enum) ~= "Enums" then return false end
    if type(getmetatable(Enum)) ~= "string" then return false end
    local kOk,kc = pcall(function() return Enum.KeyCode end)
    if not kOk or typeof(kc) ~= "Enum" then return false end
    local wOk,w = pcall(function() return Enum.KeyCode.W end)
    if not wOk or typeof(w) ~= "EnumItem" then return false end
    if type(w.Name) ~= "string" or w.Name ~= "W" then return false end
    if type(w.Value) ~= "number" then return false end
    local eOk,et = pcall(function() return w.EnumType end)
    if not eOk or typeof(et) ~= "Enum" then return false end
    return true
end)

reg("task_lib", function()
    if type(task) ~= "table" then return false end
    local t1 = type(task.spawn) == "function"
    local t2 = type(task.defer) == "function"
    local t3 = type(task.delay) == "function"
    local t4 = type(task.wait) == "function"
    local t5 = type(task.cancel) == "function"
    if not (t1 and t2 and t3 and t4 and t5) then return false end
    return true
end)

reg("math_lib", function()
    if type(math) ~= "table" then return false end
    local m1 = type(math.pi) == "number"
    local m2 = type(math.abs) == "function"
    local m3 = type(math.floor) == "function"
    local m4 = type(math.ceil) == "function"
    local m5 = type(math.max) == "function"
    local m6 = type(math.min) == "function"
    local m7 = type(math.random) == "function"
    if not (m1 and m2 and m3 and m4 and m5 and m6 and m7) then return false end
    return true
end)

reg("path2d", function()
    if type(Path2DControlPoint) ~= "table" or type(Path2DControlPoint.new) ~= "function" then return false end
    local pOk,pt = pcall(function() return Path2DControlPoint.new(UDim2.new(0,0,0,0)) end)
    if not pOk or typeof(pt) ~= "Path2DControlPoint" then return false end
    local gOk,g = pcall(function() return Instance.new("ScreenGui") end)
    if gOk and typeof(g) == "Instance" then
        local ppOk,pp = pcall(function() return Instance.new("Path2D") end)
        if ppOk and typeof(pp) == "Instance" then
            pp.Parent = g
            if type(pp.SetControlPoints) ~= "function"
                or type(pp.GetLength) ~= "function"
                or type(pp.GetPositionOnCurveArcLength) ~= "function"
                or type(pp.GetTangentOnCurveArcLength) ~= "function"
                or type(pp.GetTangentOnCurve) ~= "function" then
                return false
            end
            local okLen,len = pcall(function() return pp:GetLength() end)
            if not okLen or type(len) ~= "number" or len < 0 then return false end
        else return false end
        pcall(function() g:Destroy() end)
    end
    return true
end)

reg("runservice_methods", function()
    local rsOk,rs = pcall(function() return game:GetService("RunService") end)
    if rsOk and typeof(rs) == "Instance" then
        local r1 = type(rs.IsStudio) == "function"
        local r2 = type(rs.IsClient) == "function"
        local r3 = type(rs.IsServer) == "function"
        if not (r1 and r2 and r3) then return false end
        local s = pcall(function() return rs:IsStudio() end)
        local c = pcall(function() return rs:IsClient() end)
        local v = pcall(function() return rs:IsServer() end)
        if not (s or c or v) then return false end
    end
    return true
end)

reg("table_lib", function()
    if type(table) ~= "table" then return false end
    local t1 = type(table.insert) == "function"
    local t2 = type(table.concat) == "function"
    local t3 = type(table.pack) == "function"
    local t4 = type(table.move) == "function"
    local t5 = type(table.create) == "function"
    local t6 = type(table.clear) == "function"
    if not (t1 and t2 and t3 and t4 and t5 and t6) then return false end
    return true
end)

reg("string_lib", function()
    if type(string) ~= "table" then return false end
    if type(string.char) ~= "function" or type(string.byte) ~= "function" or type(string.sub) ~= "function" then return false end
    local abc = string.char(65,66,67)
    local luau = string.char(76,117,97,117)
    if string.byte(abc,2) ~= 66 or string.sub(luau,1,2) ~= string.char(76,117) then return false end
    if type(string.rep) ~= "function" or string.rep("x",3) ~= "xxx" then return false end
    if type(string.reverse) ~= "function" or string.reverse("abc\0") ~= "\0cba" then return false end
    if type(string.format) ~= "function" or string.format("%02x:%s",15,"ok") ~= "0f:ok" then return false end
    return true
end)

reg("string_sanity", function()
    if not pcall(function() return getmetatable("") end) then return false end
    if not pcall(function() return string.byte(string.char(65)) == 65 end) then return false end
    local sOk,sMt = pcall(getmetatable, "")
    if sOk and sMt ~= nil and type(sMt) == "table" and sMt.__index ~= string then return false end
    return true
end)

reg("table_behaviors", function()
    local list = {4,1,3}
    table.insert(list,2,9)
    local removed = table.remove(list,3)
    table.sort(list)
    if removed ~= 1 or table.concat(list,",") ~= "3,4,9" then return false end
    local dSum,dCount = 0,0
    for k,v in pairs({alpha=1,beta=2}) do
        if k == "alpha" or k == "beta" then dSum = dSum + v; dCount = dCount + 1 end
    end
    if dCount ~= 2 or dSum ~= 3 then return false end
    local ipCount = 0
    for idx,val in ipairs({3,5,7}) do
        if val ~= idx*2+1 then return false end
        ipCount = ipCount + 1
    end
    if ipCount ~= 3 then return false end
    return true
end)

reg("math_behaviors", function()
    if math.min(9,3,7) ~= 3 or math.max(9,3,7) ~= 9 then return false end
    local nan = 0/0
    if not (math.huge > 1e308 and nan ~= nan) then return false end
    return true
end)

reg("bit32", function()
    if type(bit32) == "table" and type(bit32.bxor) == "function" then
        if bit32.bxor(0x55555555,0x0F0F0F0F) ~= 0x5A5A5A5A then return false end
        if bit32.bxor(255,255) ~= 0 then return false end
        if bit32.band(255,15) ~= 15 then return false end
    end
    return true
end)

reg("loadstring_env", function()
    if type(loadstring) == "function" then
        local envFn = (getfenv and getfenv()) or _ENV
        if type(envFn) == "table" then
            local prev = envFn.TSagp
            envFn.TSagp = "TSagp"
            local compiled = loadstring("return TSagp")
            local ok = compiled ~= nil and compiled() == "TSagp"
            envFn.TSagp = prev
            if not ok then return false end
        end
    end
    return true
end)

reg("task_shims_distinct", function()
    if type(wait) == "function" and type(task.wait) == "function" then
        if rawequal(wait, task.wait) then return false end
    end
    if type(spawn) == "function" and type(task.spawn) == "function" then
        if rawequal(spawn, task.spawn) then return false end
    end
    if type(delay) == "function" and type(task.delay) == "function" then
        if rawequal(delay, task.delay) then return false end
    end
    return true
end)

reg("env_tamper", function()
    local ok = pcall(function()
        local env = _ENV or (getfenv and getfenv()) or _G
        if type(env) == "table" then
            local mt = getmetatable(env)
            if mt ~= nil then
                if mt.__index ~= nil then
                    local r = pcall(mt.__index, env, "\0")
                    if r == true then error("x") end
                end
                if mt.__newindex ~= nil then
                    local r = pcall(mt.__newindex, env, "\0", nil)
                    if r == true then error("x") end
                end
            end
        end
    end)
    return ok
end)

reg("int16_vectors", function()
    if not Vector3int16 or not Vector2int16 then return false end
    if not vector or type(vector.create) ~= "function" then return false end
    local v = vector.create(17468,1,1)
    local v2 = Vector2int16.new(6767676,6767676)
    if v.X ~= v2.X then return false end
    return true
end)

reg("floatcurve", function()
    if not FloatCurveKey or type(FloatCurveKey.new) ~= "function" then return false end
    if not Enum or not Enum.KeyInterpolationMode or not Enum.KeyInterpolationMode.Linear then return false end
    local kOk,key = pcall(function() return FloatCurveKey.new(0.125,1337.5,Enum.KeyInterpolationMode.Linear) end)
    if not kOk or typeof(key) ~= "FloatCurveKey" then return false end
    if key.Time ~= 0.125 or key.Value ~= 1337.5 or key.Interpolation ~= Enum.KeyInterpolationMode.Linear then return false end
    if pcall(function() return FloatCurveKey.new(1,2,"Linear") end) then return false end
    if pcall(function() return FloatCurveKey.new() end) then return false end
    local cOk,curve = pcall(function() return Instance.new("FloatCurve") end)
    if not cOk or typeof(curve) ~= "Instance" or curve.ClassName ~= "FloatCurve" then return false end
    local sOk,sRes = pcall(function() return curve:SetKeys({key}) end)
    if not sOk or sRes ~= 1 or curve.Length ~= 1 then return false end
    local rOk,rKey = pcall(function() return curve:GetKeyAtIndex(1) end)
    if not rOk or typeof(rKey) ~= "FloatCurveKey" or rKey.Time ~= key.Time or rKey.Value ~= key.Value then return false end
    local vOk,vVal = pcall(function() return curve:GetValueAtTime(0.125) end)
    if not vOk or vVal ~= 1337.5 then return false end
    curve:Destroy()
    return true
end)

reg("textchat_defer", function()
    local tcOk,tc = pcall(function() return game:GetService("TextChatService") end)
    if not tcOk or typeof(tc) ~= "Instance" then return false end
    local dOk = pcall(function() task.defer(coroutine.yield) end)
    if not dOk then return false end
    return true
end)

reg("loadstring_hook", function()
    local function probeLS()
        local ls = loadstring
        if type(ls) ~= "function" then return true end
        if type(iscclosure) == "function" then
            local ok,res = pcall(iscclosure,ls)
            if not ok or res == false then return true end
        end
        if type(islclosure) == "function" then
            local ok,res = pcall(islclosure,ls)
            if not ok or res == true then return true end
        end
        if type(isfunctionhooked) == "function" then
            local ok,res = pcall(isfunctionhooked,ls)
            if not ok or res == true then return true end
        end
        local iscustom = isnewcclosure or iscustomcclosure
        if type(iscustom) == "function" then
            local ok,res = pcall(iscustom,ls)
            if not ok or res == true then return true end
        end
        if debug and type(debug.info) == "function" then
            local ok,src = pcall(debug.info,ls,"s")
            if not ok or src ~= "[C]" then return true end
        end
        return false
    end
    if probeLS() then return false end
    return true
end)

reg("http_spy", function()
    local function gatherHttp()
        local fns = {}
        if type(request) == "function" then fns[#fns+1] = request end
        if type(http_request) == "function" then fns[#fns+1] = http_request end
        if type(http) == "table" and type(http.request) == "function" then fns[#fns+1] = http.request end
        if type(syn) == "table" and type(syn.request) == "function" then fns[#fns+1] = syn.request end
        local ok,httpGet = pcall(function() return game.HttpGet end)
        if ok and type(httpGet) == "function" then fns[#fns+1] = httpGet end
        return fns
    end
    for _,fn in ipairs(gatherHttp()) do
        if type(isfunctionhooked) == "function" then
            local ok,res = pcall(isfunctionhooked,fn)
            if not ok or res == true then return false end
        end
        local c_res,l_res = nil,nil
        if type(iscclosure) == "function" then
            local ok,res = pcall(iscclosure,fn)
            if ok then c_res = res end
        end
        if type(islclosure) == "function" then
            local ok,res = pcall(islclosure,fn)
            if ok then l_res = res end
        end
        if l_res == true or c_res == false then return false end
        if debug and type(debug.info) == "function" then
            local ok,src = pcall(debug.info,fn,"s")
            if not ok or src ~= "[C]" then return false end
        end
    end
    return true
end)

reg("core_snapshot", function()
    local snap = {
        a = assert, e = error, gm = getmetatable,
        n = next, p = pairs, pc = pcall, rq = rawequal,
        rg = rawget, rs = rawset, sl = select,
        sm = setmetatable, tn = tonumber, ts = tostring,
        ty = type, xp = xpcall,
        sb = string.byte, sc = string.char, ss = string.sub,
        ti = table.insert, tr = table.remove, mf = math.floor,
    }
    local ran = false
    local okPC = pcall(function() ran = true end)
    if not okPC or not ran then return false end
    local eOk,eMsg = pcall(function() error("LFAT",0) end)
    if eOk ~= false or type(eMsg) ~= "string" or not string.find(eMsg,"LFAT",1,true) then return false end
    local xpOk,xpMsg = xpcall(function() error("LFAT",0) end, function(x) return "handled:" .. tostring(x) end)
    if xpOk ~= false or type(xpMsg) ~= "string" or not string.find(xpMsg,"handled:",1,true) then return false end
    if select("#","head",nil,"tail") ~= 3 then return false end
    if select(1,7,8) ~= 7 then return false end
    if tonumber("10") ~= 10 then return false end
    if tostring(1) ~= "1" then return false end
    if string.char(65) ~= "A" then return false end
    if math.floor(1.9) ~= 1 or math.floor(-1.25) ~= -2 then return false end
    if math.abs(-17) ~= 17 then return false end
    if tonumber("ff",16) ~= 255 then return false end
    if snap.n ~= next or snap.p ~= pairs or snap.sm ~= setmetatable then return false end
    if snap.a ~= assert or snap.e ~= error or snap.pc ~= pcall then return false end
    if snap.rg ~= rawget or snap.rs ~= rawset or snap.sl ~= select then return false end
    if snap.ty ~= type or snap.ts ~= tostring or snap.tn ~= tonumber then return false end
    if string.byte ~= snap.sb or string.char ~= snap.sc or string.sub ~= snap.ss then return false end
    if table.insert ~= snap.ti or table.remove ~= snap.tr or math.floor ~= snap.mf then return false end
    return true
end)

reg("metamethods", function()
    local hits = 0
    local back = {}
    local probe = setmetatable({value = 4}, {
        __index = function(_,k) hits = hits + 1; return "index:" .. tostring(k) end,
        __newindex = function(_,k,v) back[k] = v end,
        __add = function(l,r) return rawget(l,"value") + rawget(r,"value") end,
        __tostring = function() return "object" end,
    })
    probe.assigned = 99
    rawset(probe,"direct",123)
    local sum = probe + {value = 6}
    local missing = probe.missing
    if hits < 1 then return false end
    if missing ~= "index:missing" then return false end
    if back.assigned ~= 99 then return false end
    if rawget(probe,"direct") ~= 123 then return false end
    if sum ~= 10 then return false end
    if tostring(probe) ~= "object" then return false end
    if getmetatable(probe) == nil then return false end
    return true
end)

reg("closure_semantics", function()
    if type(iscclosure) ~= "function" or type(islclosure) ~= "function" then return false end
    local okC,cRes = pcall(iscclosure, Instance.new)
    if not okC or cRes ~= true then return false end
    local okL,lRes = pcall(islclosure, function() end)
    if not okL or lRes ~= true then return false end
    return true
end)

reg("debug_info", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then return false end
    local aOk,a = pcall(debug.info, 1, "s")
    local bOk,b = pcall(debug.info, 1, "s")
    if not aOk or not bOk or a ~= b then return false end
    return true
end)

reg("debug_info_shape", function()
    if type(debug) ~= "table" or type(debug.info) ~= "function" then return false end
    local s,l,n,a,v,f = debug.info(debug.info,"slnaf")
    if s ~= "[C]" or l ~= -1 then return false end
    if type(n) ~= "string" or n ~= "info" then return false end
    if a ~= 0 or v ~= true then return false end
    if not rawequal(f, debug.info) then return false end
    return true
end)

reg("function_identity", function()
    local pOk,pVal = pcall(function() return pcall(function() return "VB5dxCk" end) end)
    if not pOk or pVal ~= true then return false end
    local rOk,rVal = pcall(function() return string.rep("x",3) == "xxx" end)
    if not rOk or not rVal then return false end
    return true
end)

reg("function_env_boundary", function()
    if type(getfenv) ~= "function" or type(setfenv) ~= "function" then return false end
    local ge = getfenv(UDim2.new)
    if type(ge) ~= "table" then return false end
    if pcall(setfenv, UDim2.new, {}) then return false end
    local function lc() return true end
    local pe = {marker = "private"}
    setfenv(lc, pe)
    if not rawequal(getfenv(lc), pe) then return false end
    return true
end)

reg("folder_lifecycle", function()
    local fOk,folder = pcall(function() return Instance.new("Folder") end)
    if not fOk or typeof(folder) ~= "Instance" or folder.ClassName ~= "Folder" then return false end
    pcall(function() folder.Name = "d6JGhIy" end)
    pcall(function() folder.Parent = nil end)
    if not pcall(function() folder:Destroy() end) then return false end
    local pOk,parent = pcall(function() return folder.Parent end)
    if pOk and parent ~= nil then return false end
    return true
end)

reg("signal_identity_semantics", function()
    local evOk,ev = pcall(function() return Instance.new("BindableEvent") end)
    if not evOk or typeof(ev) ~= "Instance" then return false end
    local s1 = ev.Event
    local s2 = ev.Event
    if s1 ~= s2 then return false end
    if rawequal(s1,s2) then return false end
    if typeof(s1) ~= "RBXScriptSignal" then return false end
    pcall(function() ev:Destroy() end)
    return true
end)

reg("enum_fromname_freshness", function()
    local eOk,et = pcall(function() return Enum.HumanoidStateType end)
    if not eOk or typeof(et) ~= "Enum" then return false end
    if rawequal(et.FromName, et.FromName) then return false end
    if rawequal(et.FromValue, et.FromValue) then return false end
    if et:FromName("X") ~= nil then return false end
    if et:FromValue(0) ~= Enum.HumanoidStateType.FallingDown then return false end
    if pcall(et.FromName) then return false end
    if pcall(et.FromValue) then return false end
    return true
end)

reg("buffer_flood", function()
    if type(buffer) ~= "table" then return true end
    local rng = Random.new(1234)
    local noise = {}
    for i = 1, 32 do
        local b = buffer.create(rng:NextInteger(32,1024))
        buffer.writeu8(b,0,rng:NextInteger(0,255))
        buffer.writeu16(b,1,rng:NextInteger(0,65535))
        buffer.writeu32(b,3,rng:NextInteger(0,65535)*65536 + rng:NextInteger(0,65535))
        buffer.writei32(b,7,rng:NextInteger(-2147483648,2147483647))
        buffer.writef32(b,11,rng:NextNumber())
        buffer.writef64(b,15,rng:NextNumber())
        buffer.writestring(b,23,string.char(rng:NextInteger(65,90)))
        buffer.fill(b,0,0,4)
        local len = buffer.len(b)
        rawset(noise,i,len + buffer.readu8(b,0) + buffer.readu32(b,3))
        if i % 4 == 0 then task.wait() end
    end
    if #noise < 1 then noise[1] = 0 end
    return true
end)

reg("lune", function()
    local idx = {
        "@lune/datetime","@lune/fs","@lune/luau","@lune/net",
        "@lune/process","@lune/regex","@lune/roblox","@lune/serde",
        "@lune/stdio","@lune/task",
    }
    local envs = {_G = _G}
    local okE,e1 = pcall(function() return _ENV end)
    if okE and e1 and e1 ~= _G then envs["_ENV"] = e1 end
    local okF,fv = pcall(function()
        local fn = load("return _ENV") or loadstring("return _ENV")
        return fn and fn()
    end)
    if okF and fv and fv ~= _G then envs["fenv"] = fv end
    for _,t in next,envs do
        for _,k in next,idx do
            if t[k] ~= nil then return false end
        end
    end
    for _,k in next,idx do
        local ok,res = pcall(require, k)
        if ok and res ~= nil then return false end
    end
    return true
end)

-- ============================================================
-- BENCHMARK RUNNER
-- ============================================================

local total = 0
local pass = 0
local fail = 0
local failed = {}

print("=== Anti-Tamper Benchmark ===")
print("")

for i, c in ipairs(checks) do
    total = total + 1
    local ok, result = pcall(c.fn)
    if ok and result == true then
        pass = pass + 1
        print(string.format("[PASS] %d/%d %s", i, #checks, c.name))
    else
        fail = fail + 1
        table.insert(failed, c.name)
        local reason = ok and "returned false" or ("errored: " .. tostring(result))
        print(string.format("[FAIL] %d/%d %s (%s)", i, #checks, c.name, reason))
    end
end

local rate = (total > 0) and (pass / total * 100) or 0

print("")
print("=== Results ===")
print(string.format("Total:   %d", total))
print(string.format("Passed:  %d", pass))
print(string.format("Failed:  %d", fail))
print(string.format("Rate:    %.2f%%", rate))
print("")

if fail > 0 then
    print("Failed checks:")
    for _, name in ipairs(failed) do
        print("  - " .. name)
    end
    print("")
end

if rate >= 100 then
    print("Wow, 100% | Seems like you were a good boy for Daddy Void")
end