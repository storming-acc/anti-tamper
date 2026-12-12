local _P = "pass"
local _D = "dtc"
local _c = 0

local function _f(fn)
    local ok, res = pcall(fn)
    if not ok or res ~= true then _c += 1 end
end

_f(function()
    return typeof(Vector3.new()) == "Vector3"
        and typeof(CFrame.new())   == "CFrame"
        and typeof(game)           == "Instance"
        and typeof(Color3.new())   == "Color3"
        and typeof(BrickColor.new()) == "BrickColor"
end)

_f(function()
    return game:IsA("DataModel")
        and type(game.PlaceId) == "number"
        and game.PlaceId >= 0
end)

_f(function()
    return workspace:IsA("Workspace")
end)

_f(function()
    local RS = game:GetService("RunService")
    return RS ~= nil
        and typeof(RS.Heartbeat)     == "RBXScriptSignal"
        and typeof(RS.RenderStepped) == "RBXScriptSignal"
        and type(RS.IsRunning)       == "function"
end)

_f(function()
    local RS = game:GetService("RunService")
    return type(RS:IsRunning()) == "boolean"
end)

_f(function()
    return type(task) == "table"
        and type(task.wait)  == "function"
        and type(task.spawn) == "function"
        and type(task.delay) == "function"
        and type(task.defer) == "function"
end)

_f(function()
    local f = Instance.new("Folder")
    local ok = typeof(f) == "Instance" and f:IsA("Folder")
    f:Destroy()
    return ok
end)

_f(function()
    local Players = game:GetService("Players")
    return Players ~= nil
        and typeof(Players) == "Instance"
        and Players:IsA("Players")
end)

_f(function()
    local HS   = game:GetService("HttpService")
    local guid = HS:GenerateGUID(false)
    return type(guid) == "string" and #guid == 36
end)

_f(function()
    local TS = game:GetService("TweenService")
    return TS ~= nil and typeof(TS) == "Instance"
end)

_f(function()
    return type(bit32) == "table"
        and bit32.band(0xFF, 0x0F)  == 0x0F
        and bit32.bor(0xF0, 0x0F)   == 0xFF
        and bit32.bxor(0xFF, 0x0F)  == 0xF0
        and bit32.lshift(1, 4)      == 16
        and bit32.rshift(16, 4)     == 1
        and bit32.bnot(0)           == 0xFFFFFFFF
end)

_f(function()
    return type(utf8) == "table"
        and utf8.len("hello") == 5
        and type(utf8.charpattern) == "string"
end)

_f(function()
    local v = Vector3.new(3, 4, 0)
    local v2 = Vector3.new(1, 0, 0)
    local v3 = Vector3.new(0, 1, 0)
    local cr = v2:Cross(v3)
    return math.abs(v.Magnitude - 5)   < 0.0001
        and math.abs(v2:Dot(v2) - 1)   < 0.0001
        and math.abs(cr.Z - 1)         < 0.0001
        and typeof(cr)                  == "Vector3"
end)

_f(function()
    local cf = CFrame.new(1, 2, 3)
    return math.abs(cf.X - 1) < 0.0001
        and math.abs(cf.Y - 2) < 0.0001
        and math.abs(cf.Z - 3) < 0.0001
        and typeof(cf.Position) == "Vector3"
end)

_f(function()
    local c = Color3.new(1, 0, 0)
    return math.abs(c.R - 1) < 0.0001
        and math.abs(c.G)     < 0.0001
        and math.abs(c.B)     < 0.0001
end)

_f(function()
    return 1/0    ==  math.huge
        and -1/0  == -math.huge
        and 0/0   ~=  0/0
        and math.floor(1.9)       == 1
        and math.ceil(1.1)        == 2
        and math.max(1, 2, 3)     == 3
        and math.min(1, 2, 3)     == 1
        and math.abs(-7)          == 7
        and math.sqrt(9)          == 3
end)

_f(function()
    return string.byte("A")              == 65
        and string.char(65)              == "A"
        and string.upper("abc")          == "ABC"
        and string.lower("XYZ")          == "xyz"
        and string.sub("hello", 2, 3)    == "el"
        and string.len("hello")          == 5
        and string.reverse("abc")        == "cba"
        and string.format("%d", 42)      == "42"
        and string.format("%x", 255)     == "ff"
        and string.format("%.2f", 3.14159) == "3.14"
end)

_f(function()
    local t = {3, 1, 4, 1, 5}
    table.sort(t)
    if t[1] ~= 1 or t[#t] ~= 5 then return false end
    if table.concat({1, 2, 3}, ",") ~= "1,2,3" then return false end
    local pk = table.pack(10, 20, 30)
    if pk.n ~= 3 or pk[2] ~= 20 then return false end
    local a, b, c = table.unpack({10, 20, 30})
    if a ~= 10 or b ~= 20 or c ~= 30 then return false end
    return true
end)

_f(function()
    local co = coroutine.create(function()
        coroutine.yield(42)
        return 99
    end)
    local ok1, v1 = coroutine.resume(co)
    local ok2, v2 = coroutine.resume(co)
    return ok1 and ok2
        and v1 == 42
        and v2 == 99
        and coroutine.status(co) == "dead"
end)

_f(function()
    local ok, err = pcall(function() error("s_7x3k") end)
    if ok or not err:find("s_7x3k") then return false end
    local ok2, msg = xpcall(
        function() error("xe_99") end,
        function(e) return "C:" .. tostring(e) end
    )
    return not ok2 and tostring(msg):find("C:") ~= nil
end)

_f(function()
    local mt = {}
    local obj = setmetatable({}, mt)
    mt.__index    = function(_, k) return k .. "_v" end
    mt.__newindex = function(t, k, v) rawset(t, k, v * 2) end
    if obj.hello ~= "hello_v" then return false end
    obj.n = 5
    if rawget(obj, "n") ~= 10 then return false end
    return true
end)

_f(function()
    local t = {1, 2, 3, 4, 5}
    return rawequal(1, 1)    == true
        and rawequal(1, 2)   == false
        and rawlen(t)        == 5
        and rawlen("hello")  == 5
end)

_f(function()
    return select('#', 1, 2, 3) == 3
        and select(2, 10, 20, 30) == 20
end)

_f(function()
    local t = tick()
    return type(t) == "number" and t > 1000000000
end)

if _c == 0 then
    print(_P)
else
    print(_D)
end