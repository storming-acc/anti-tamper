writefile("LUNR_HARNESS_FRAME_2.txt", "local a = debug
local b = debug.sethook
local c = debug.getinfo
local d = debug.traceback
local niggerdawdjlsjgasdklajklwdjsajiwdjaskljwdsa = debug.getinfo
local function LUNR_UTF8_LEN(s, i, j)
    s = tostring(s)
    local n, p, last = 0, i or 1, j or #s
    while p <= last do
        local c = s:byte(p)
        local l = c < 128 and 1 or (c >= 194 and c <= 223 and 2) or (c >= 224 and c <= 239 and 3) or (c >= 240 and c <= 244 and 4)
        if not l then return nil, p end
        for k = 1, l - 1 do
            local d = s:byte(p + k)
            if not d or d < 128 or d > 191 then return nil, p end
        end
        p = p + l
        n = n + 1
    end
    return n
end
local LUNR_ORIGINAL_LOAD = load
local LUNR_REAL_G = _G
local LUNR_ORIGINAL_LOADFILE = loadfile
local LUNR_ORIGINAL_IO = io
local LUNR_real_traceback = debug.traceback
local LUNR_LAST_TRACE = nil
local LUNR_real_getinfo = debug.getinfo
local LUNR_BUFFER_LIB
local LUNR_real_getupvalue = debug.getupvalue
local LUNR_real_setupvalue = debug.setupvalue
local LUNR_real_getmetatable = debug.getmetatable
local LUNR_real_next = next
local LUNR_real_pcall = pcall
local LUNR_real_xpcall = xpcall
local LUNR_IDENTITY, LUNR_USERID
do
    local st = os.time()
    local seed = st + math.floor((os.clock() % 1) * 100000)
    math.randomseed(seed)
    local first = { \\"Nova\\", \\"Zephyr\\", \\"Vex\\", \\"Ryn\\", \\"Kade\\", \\"Suri\\", \\"Juno\\", \\"Orin\\", \\"Tali\\", \\"Miro\\", \\"Sable\\", \\"Wren\\", \\"Ash\\", \\"Cove\\" }
    local last = { \\"Dev\\", \\"Byte\\", \\"Wave\\", \\"Lux\\", \\"Aster\\", \\"Kite\\", \\"Quill\\", \\"Vale\\", \\"Pike\\", \\"Haze\\", \\"Fern\\", \\"Rook\\" }
    LUNR_IDENTITY = first[math.random(#first)] .. last[math.random(#last)] .. tostring(math.random(10, 9999))
    LUNR_USERID = 10000000000 + math.random(0, 999999999)
end

-- LUNR_FIDELITY: real-client datatypes, Enum, signals and globals.
-- Installed from LUNR_HARDEN_ENV, overriding the display-only proxies while
-- keeping the logger's call log intact.
local LUNR_FIDELITY = {}

do
    local abs, floor, ceil, sqrt, sin, cos, atan, pi, huge = math.abs, math.floor, math.ceil, math.sqrt, math.sin, math.cos, math.atan, math.pi, math.huge
    local function num(v, d) v = tonumber(v); if v == nil then return d or 0 end return v end
    local function nstr(v)
        v = tonumber(v) or 0
        if v ~= v then return \\"nan\\" end
        if v == huge then return \\"inf\\" end
        if v == -huge then return \\"-inf\\" end
        if v == floor(v) and abs(v) < 1e15 then return string.format(\\"%d\\", v) end
        return tostring(v)
    end
    -- Roblox floats are 32-bit; match the text a real client prints.
    local function f32(v)
        v = tonumber(v) or 0
        local ok, packed = pcall(string.pack, \\"<f\\", v)
        if ok then
            local ok2, back = pcall(string.unpack, \\"<f\\", packed)
            if ok2 then return back end
        end
        return v
    end
    local function expfix(s)
        return (s:gsub(\\"e([%+%-])(%d)$\\", function(sg, d) return \\"e\\" .. sg .. \\"0\\" .. d end))
    end
    local function f32str(v)
        return expfix(string.format(\\"%.9g\\", f32(v)))
    end
    local function p17(v)
        v = tonumber(v) or 0
        if v ~= v then return \\"nan\\" end
        if v == huge then return \\"inf\\" end
        if v == -huge then return \\"-inf\\" end
        if v == floor(v) and abs(v) < 1e15 then return string.format(\\"%d\\", v) end
        return expfix(string.format(\\"%.17g\\", v))
    end
    local function obj(mt, t) t = t or {}; t.__dt = mt.__name; return setmetatable(t, mt) end
    local function is_num(v) return type(v) == \\"number\\" end
    -- Vector3 ---------------------------------------------------------------
    local V3 = { __name = \\"Vector3\\" }
    local function v3(x, y, z) return obj(V3, { x = f32(x), y = f32(y), z = f32(z) }) end
    V3.__index = function(self, k)
        if k == \\"X\\" then return self.x end
        if k == \\"Y\\" then return self.y end
        if k == \\"Z\\" then return self.z end
        if k == \\"Magnitude\\" then return f32(sqrt(self.x * self.x + self.y * self.y + self.z * self.z)) end
        if k == \\"Unit\\" then
            local m = sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
            if m == 0 then local z = 0 / 0; return v3(z, z, z) end
            return v3(self.x / m, self.y / m, self.z / m)
        end
        if k == \\"Dot\\" then return function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end end
        if k == \\"Cross\\" then return function(a, b) return v3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) end end
        if k == \\"Lerp\\" then return function(a, b, t) t = num(t); return v3(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t) end end
        if k == \\"Abs\\" then return function(a) return v3(abs(a.x), abs(a.y), abs(a.z)) end end
        if k == \\"Ceil\\" then return function(a) return v3(ceil(a.x), ceil(a.y), ceil(a.z)) end end
        if k == \\"Floor\\" then return function(a) return v3(floor(a.x), floor(a.y), floor(a.z)) end end
        if k == \\"Sign\\" then return function(a) local function s(v) return v > 0 and 1 or v < 0 and -1 or 0 end; return v3(s(a.x), s(a.y), s(a.z)) end end
        if k == \\"FuzzyEq\\" then return function(a, b) return abs(a.x - b.x) < 1e-5 and abs(a.y - b.y) < 1e-5 and abs(a.z - b.z) < 1e-5 end end
        if k == \\"Angle\\" then
            return function(a, b)
                local ma, mb = sqrt(a.x * a.x + a.y * a.y + a.z * a.z), sqrt(b.x * b.x + b.y * b.y + b.z * b.z)
                if ma == 0 or mb == 0 then return 0 end
                local d = (a.x * b.x + a.y * b.y + a.z * b.z) / (ma * mb)
                if d > 1 then d = 1 elseif d < -1 then d = -1 end
                return math.acos(d)
            end
        end
        if k == \\"Max\\" then return function(a, b) return v3(math.max(a.x, b.x), math.max(a.y, b.y), math.max(a.z, b.z)) end end
        if k == \\"Min\\" then return function(a, b) return v3(math.min(a.x, b.x), math.min(a.y, b.y), math.min(a.z, b.z)) end end
        return nil
    end
    V3.__tostring = function(a) return p17(a.x) .. \\", \\" .. p17(a.y) .. \\", \\" .. p17(a.z) end
    V3.__eq = function(a, b)
        return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Vector3\\"
            and abs(a.x - b.x) < 1e-5 and abs(a.y - b.y) < 1e-5 and abs(a.z - b.z) < 1e-5
    end
    V3.__add = function(a, b) return v3(a.x + b.x, a.y + b.y, a.z + b.z) end
    V3.__sub = function(a, b) return v3(a.x - b.x, a.y - b.y, a.z - b.z) end
    V3.__mul = function(a, b)
        if is_num(b) then return v3(a.x * b, a.y * b, a.z * b) end
        if is_num(a) then return v3(b.x * a, b.y * a, b.z * a) end
        return v3(a.x * b.x, a.y * b.y, a.z * b.z)
    end
    V3.__div = function(a, b)
        if is_num(b) then return v3(a.x / b, a.y / b, a.z / b) end
        return v3(a.x / b.x, a.y / b.y, a.z / b.z)
    end
    V3.__unm = function(a) return v3(-a.x, -a.y, -a.z) end
    V3.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Vector3 = {}
    function Vector3.new(x, y, z)
        if type(x) == \\"table\\" then return v3(x.X or x.x, x.Y or x.y, x.Z or x.z) end
        if y == nil and z == nil then return v3(x, x, x) end
        return v3(x, y, z)
    end
    Vector3.zero = v3(0, 0, 0)
    Vector3.one = v3(1, 1, 1)
    Vector3.xAxis = v3(1, 0, 0)
    Vector3.yAxis = v3(0, 1, 0)
    Vector3.zAxis = v3(0, 0, 1)
    function Vector3.FromNormalId(e) local n = tostring(e):gsub(\\"^Enum%.NormalId%.\\", \\"\\"); local map = {Top = v3(0,1,0), Bottom = v3(0,-1,0), Front = v3(0,0,-1), Back = v3(0,0,1), Right = v3(1,0,0), Left = v3(-1,0,0)}; return map[n] or v3(0,0,0) end
    function Vector3.FromAxis(e) local n = tostring(e):gsub(\\"^Enum%.Axis%.\\", \\"\\"); if n == \\"X\\" then return v3(1,0,0) elseif n == \\"Y\\" then return v3(0,1,0) end return v3(0,0,1) end
    LUNR_FIDELITY.Vector3 = Vector3
    -- Vector2 ---------------------------------------------------------------
    local V2 = { __name = \\"Vector2\\" }
    local function v2(x, y) return obj(V2, { x = num(x), y = num(y) }) end
    V2.__index = function(self, k)
        if k == \\"X\\" then return self.x end
        if k == \\"Y\\" then return self.y end
        if k == \\"Magnitude\\" then return sqrt(self.x * self.x + self.y * self.y) end
        if k == \\"Unit\\" then local m = sqrt(self.x * self.x + self.y * self.y); if m == 0 then local z = 0 / 0; return v2(z, z) end return v2(self.x / m, self.y / m) end
        if k == \\"Dot\\" then return function(a, b) return a.x * b.x + a.y * b.y end end
        if k == \\"Cross\\" then return function(a, b) return a.x * b.y - a.y * b.x end end
        if k == \\"Lerp\\" then return function(a, b, t) t = num(t); return v2(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t) end end
        if k == \\"Abs\\" then return function(a) return v2(abs(a.x), abs(a.y)) end end
        if k == \\"Ceil\\" then return function(a) return v2(ceil(a.x), ceil(a.y)) end end
        if k == \\"Floor\\" then return function(a) return v2(floor(a.x), floor(a.y)) end end
        if k == \\"Sign\\" then return function(a) local function s(v) return v > 0 and 1 or v < 0 and -1 or 0 end; return v2(s(a.x), s(a.y)) end end
        if k == \\"Max\\" then return function(a, b) return v2(math.max(a.x, b.x), math.max(a.y, b.y)) end end
        if k == \\"Min\\" then return function(a, b) return v2(math.min(a.x, b.x), math.min(a.y, b.y)) end end
        if k == \\"Angle\\" then return function(a, b) return math.atan(b.y - a.y, b.x - a.x) end end
        if k == \\"FuzzyEq\\" then return function(a, b) return abs(a.x - b.x) < 1e-5 and abs(a.y - b.y) < 1e-5 end end
        return nil
    end
    V2.__tostring = function(a) return nstr(a.x) .. \\", \\" .. nstr(a.y) end
    V2.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Vector2\\" and abs(a.x - b.x) < 1e-5 and abs(a.y - b.y) < 1e-5 end
    V2.__add = function(a, b) return v2(a.x + b.x, a.y + b.y) end
    V2.__sub = function(a, b) return v2(a.x - b.x, a.y - b.y) end
    V2.__mul = function(a, b)
        if is_num(b) then return v2(a.x * b, a.y * b) end
        if is_num(a) then return v2(b.x * a, b.y * a) end
        return v2(a.x * b.x, a.y * b.y)
    end
    V2.__div = function(a, b)
        if is_num(b) then return v2(a.x / b, a.y / b) end
        return v2(a.x / b.x, a.y / b.y)
    end
    V2.__unm = function(a) return v2(-a.x, -a.y) end
    V2.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Vector2 = {}
    function Vector2.new(x, y)
        if type(x) == \\"table\\" then return v2(x.X or x.x, x.Y or x.y) end
        if y == nil then y = x end
        return v2(x, y)
    end
    Vector2.zero = v2(0, 0)
    Vector2.one = v2(1, 1)
    Vector2.xAxis = v2(1, 0)
    Vector2.yAxis = v2(0, 1)
    LUNR_FIDELITY.Vector2 = Vector2
    -- 16-bit vectors --------------------------------------------------------
    local function int_vec(name, dims)
        local mt = { __name = name }
        local function wrap(v)
            v = math.floor(num(v)) % 65536
            if v >= 32768 then v = v - 65536 end
            return v
        end
        local function make(a, b, c)
            local t = { x = wrap(a), y = wrap(b) }
            if dims == 3 then t.z = wrap(c) end
            return obj(mt, t)
        end
        mt.__index = function(self, k)
            if k == \\"X\\" then return self.x elseif k == \\"Y\\" then return self.y elseif k == \\"Z\\" and dims == 3 then return self.z end
            return nil
        end
        mt.__tostring = function(a) return dims == 3 and (a.x .. \\", \\" .. a.y .. \\", \\" .. a.z) or (a.x .. \\", \\" .. a.y) end
        mt.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == name and a.x == b.x and a.y == b.y and (dims == 2 or a.z == b.z) end
        mt.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
        local function comp(a, b, op)
            local vx, vy = op(a.x, b.x), op(a.y, b.y)
            local vz
            if dims == 3 then vz = op(a.z, b.z) end
            return make(vx, vy, vz)
        end
        local function scalar(v) return type(v) == \\"number\\" end
        mt.__add = function(a, b) return comp(a, b, function(x, y) return x + y end) end
        mt.__sub = function(a, b) return comp(a, b, function(x, y) return x - y end) end
        mt.__mul = function(a, b)
            if scalar(b) then return comp(a, { x = b, y = b, z = b }, function(x, y) return x * y end) end
            if scalar(a) then return comp({ x = a, y = a, z = a }, b, function(x, y) return x * y end) end
            return comp(a, b, function(x, y) return x * y end)
        end
        mt.__div = function(a, b)
            if scalar(b) then return comp(a, { x = b, y = b, z = b }, function(x, y) return x / y end) end
            return comp(a, b, function(x, y) return x / y end)
        end
        mt.__unm = function(a) return make(-a.x, -a.y, dims == 3 and -a.z or 0) end
        return function(x, y, z) if type(x) == \\"table\\" then return make(x.X or x.x, x.Y or x.y, x.Z or x.z) end return make(x, y, z) end
    end
    local Vector2int16, Vector3int16 = {}, {}
    Vector2int16.new = int_vec(\\"Vector2int16\\", 2); Vector3int16.new = int_vec(\\"Vector3int16\\", 3)
    LUNR_FIDELITY.Vector2int16 = Vector2int16
    LUNR_FIDELITY.Vector3int16 = Vector3int16
    -- UDim / UDim2 ----------------------------------------------------------
    local UD = { __name = \\"UDim\\" }
    local function udim(s, o) return obj(UD, { s = num(s), o = num(o) }) end
    UD.__index = function(self, k)
        if k == \\"Scale\\" then return self.s elseif k == \\"Offset\\" then return self.o end
    end
    UD.__tostring = function(a) return nstr(a.s) .. \\", \\" .. nstr(a.o) end
    UD.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"UDim\\" and a.s == b.s and a.o == b.o end
    UD.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local UDim = {}
    function UDim.new(s, o) return udim(s, o) end
    local U2 = { __name = \\"UDim2\\" }
    local function udim2(a, b, c, d)
        if type(a) == \\"table\\" and rawget(a, \\"__dt\\") == \\"UDim\\" then return obj(U2, { xs = a.s, xo = a.o, ys = b.s, yo = b.o }) end
        return obj(U2, { xs = num(a), xo = num(b), ys = num(c), yo = num(d) })
    end
    U2.__index = function(self, k)
        if k == \\"X\\" then return udim(self.xs, self.xo) end
        if k == \\"Y\\" then return udim(self.ys, self.yo) end
        if k == \\"Width\\" then return udim(self.xs, self.xo) end
        if k == \\"Height\\" then return udim(self.ys, self.yo) end
        if k == \\"Lerp\\" then return function(a, b, t) t = num(t); return udim2(a.xs + (b.xs - a.xs) * t, a.xo + (b.xo - a.xo) * t, a.ys + (b.ys - a.ys) * t, a.yo + (b.yo - a.yo) * t) end end
        return nil
    end
    U2.__tostring = function(a) return \\"{\\" .. f32str(a.xs) .. \\", \\" .. f32str(a.xo) .. \\"}, {\\" .. f32str(a.ys) .. \\", \\" .. f32str(a.yo) .. \\"}\\" end
    U2.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"UDim2\\" and a.xs == b.xs and a.xo == b.xo and a.ys == b.ys and a.yo == b.yo end
    U2.__add = function(a, b) return udim2(a.xs + b.xs, a.xo + b.xo, a.ys + b.ys, a.yo + b.yo) end
    U2.__sub = function(a, b) return udim2(a.xs - b.xs, a.xo - b.xo, a.ys - b.ys, a.yo - b.yo) end
    U2.__mul = function(a, b) local n = num(b); return udim2(a.xs * n, a.xo * n, a.ys * n, a.yo * n) end
    U2.__div = function(a, b) local n = num(b); return udim2(a.xs / n, a.xo / n, a.ys / n, a.yo / n) end
    U2.__unm = function(a) return udim2(-a.xs, -a.xo, -a.ys, -a.yo) end
    U2.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local UDim2 = {}
    function UDim2.new(a, b, c, d) return udim2(a, b, c, d) end
    function UDim2.fromScale(sx, sy) return udim2(sx, 0, sy, 0) end
    function UDim2.fromOffset(ox, oy) return udim2(0, ox, 0, oy) end
    LUNR_FIDELITY.UDim = UDim
    LUNR_FIDELITY.UDim2 = UDim2
    UD.__add = function(a, b) return udim(a.s + b.s, a.o + b.o) end
    UD.__sub = function(a, b) return udim(a.s - b.s, a.o - b.o) end
    UD.__mul = function(a, b) local n = num(b); return udim(a.s * n, a.o * n) end
    UD.__div = function(a, b) local n = num(b); return udim(a.s / n, a.o / n) end
    -- Rect ------------------------------------------------------------------
    local RT = { __name = \\"Rect\\" }
    local function rect(a, b, c, d)
        if type(a) == \\"table\\" and rawget(a, \\"__dt\\") == \\"Vector2\\" then return obj(RT, { minx = a.x, miny = a.y, maxx = b.x, maxy = b.y }) end
        return obj(RT, { minx = num(a), miny = num(b), maxx = num(c), maxy = num(d) })
    end
    RT.__index = function(self, k)
        if k == \\"Min\\" then return v2(self.minx, self.miny) end
        if k == \\"Max\\" then return v2(self.maxx, self.maxy) end
        if k == \\"Width\\" then return self.maxx - self.minx end
        if k == \\"Height\\" then return self.maxy - self.miny end
        return nil
    end
    RT.__tostring = function(a) return a.minx .. \\", \\" .. a.miny .. \\", \\" .. a.maxx .. \\", \\" .. a.maxy end
    RT.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Rect\\" and a.minx == b.minx and a.miny == b.miny and a.maxx == b.maxx and a.maxy == b.maxy end
    RT.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Rect = {}
    function Rect.new(a, b, c, d) return rect(a, b, c, d) end
    LUNR_FIDELITY.Rect = Rect
    -- Color3 ----------------------------------------------------------------
    local C3 = { __name = \\"Color3\\" }
    local function c3(r, g, b) return obj(C3, { r = num(r), g = num(g), b = num(b) }) end
    C3.__index = function(self, k)
        if k == \\"R\\" then return self.r elseif k == \\"G\\" then return self.g elseif k == \\"B\\" then return self.b end
        if k == \\"ToHSV\\" then
            return function(a)
                local r, g, b = a.r, a.g, a.b
                local mx, mn = math.max(r, g, b), math.min(r, g, b)
                local d = mx - mn
                local h = 0
                if d > 0 then
                    if mx == r then h = ((g - b) / d) % 6
                    elseif mx == g then h = (b - r) / d + 2
                    else h = (r - g) / d + 4 end
                    h = h / 6
                end
                local s = mx == 0 and 0 or d / mx
                return h, s, mx
            end
        end
        if k == \\"Lerp\\" then return function(a, b, t) t = num(t); return c3(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t) end end
        if k == \\"ToHex\\" then
            return function(a)
                return string.format(\\"%02x%02x%02x\\",
                    floor(a.r * 255 + 0.5), floor(a.g * 255 + 0.5), floor(a.b * 255 + 0.5))
            end
        end
        return nil
    end
    C3.__tostring = function(a) return nstr(a.r) .. \\", \\" .. nstr(a.g) .. \\", \\" .. nstr(a.b) end
    C3.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Color3\\" and abs(a.r - b.r) < 1e-5 and abs(a.g - b.g) < 1e-5 and abs(a.b - b.b) < 1e-5 end
    C3.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Color3 = {}
    local function clamp01(v) v = num(v); if v < 0 then return 0 elseif v > 1 then return 1 end return v end
    function Color3.new(r, g, b) return c3(num(r), num(g), num(b)) end
    function Color3.fromRGB(r, g, b) return c3(clamp01(num(r) / 255), clamp01(num(g) / 255), clamp01(num(b) / 255)) end
    function Color3.fromHSV(h, s, v)
        h, s, v = num(h), num(s), num(v)
        local i = floor(h * 6) % 6
        local f = h * 6 - floor(h * 6)
        local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
        if i == 0 then return c3(v, t, p) elseif i == 1 then return c3(q, v, p)
        elseif i == 2 then return c3(p, v, t) elseif i == 3 then return c3(p, q, v)
        elseif i == 4 then return c3(t, p, v) end
        return c3(v, p, q)
    end
    function Color3.fromHex(hex)
        local s = tostring(hex):gsub(\\"#\\", \\"\\")
        if #s == 3 then
            s = s:sub(1, 1):rep(2) .. s:sub(2, 2):rep(2) .. s:sub(3, 3):rep(2)
        end
        local r = tonumber(s:sub(1, 2), 16) or 0
        local g = tonumber(s:sub(3, 4), 16) or 0
        local b = tonumber(s:sub(5, 6), 16) or 0
        return Color3.fromRGB(r, g, b)
    end
    Color3.fromValue = function(v) return Color3.new(v, v, v) end
    LUNR_FIDELITY.Color3 = Color3
    -- BrickColor ------------------------------------------------------------
    local BC = { __name = \\"BrickColor\\" }
    local PALETTE = {
        { 1, \\"White\\", 242, 243, 243 }, { 21, \\"Bright red\\", 196, 40, 28 },
        { 23, \\"Bright blue\\", 13, 105, 172 }, { 24, \\"Bright yellow\\", 245, 205, 48 },
        { 26, \\"Black\\", 27, 42, 53 }, { 28, \\"Dark green\\", 40, 127, 71 },
        { 29, \\"Bright green\\", 75, 151, 75 }, { 37, \\"Bright violet\\", 107, 50, 124 },
        { 119, \\"Br. yellowish green\\", 164, 189, 71 }, { 194, \\"Medium stone grey\\", 163, 162, 165 },
        { 199, \\"Dark stone grey\\", 99, 95, 98 }, { 208, \\"Light stone grey\\", 229, 228, 223 },
        { 1004, \\"Really red\\", 255, 0, 0 }, { 1006, \\"Really blue\\", 0, 0, 255 },
        { 1008, \\"Really black\\", 0, 0, 0 }, { 1003, \\"Really white\\", 255, 255, 255 },
        { 1009, \\"Really green\\", 0, 255, 0 }, { 1007, \\"Really yellow\\", 255, 255, 0 },
    }
    local bc_lookup = {}
    for _, e in ipairs(PALETTE) do
        bc_lookup[e[2]:lower()] = e
        bc_lookup[e[1]] = e
    end
    local function bc_name_of(v)
        local key = type(v) == \\"string\\" and v:lower() or v
        local e = bc_lookup[key]
        if e then return e end
        for _, item in ipairs(PALETTE) do
            if item[2]:lower() == tostring(v):lower() then return item end
        end
        return nil
    end
    local function make_bc(e) return obj(BC, { name = e[2], number = e[1], r = e[3] / 255, g = e[4] / 255, b = e[5] / 255 }) end
    BC.__index = function(self, k)
        if k == \\"Name\\" then return self.name end
        if k == \\"Number\\" then return self.number end
        if k == \\"Color\\" then return c3(self.r, self.g, self.b) end
        if k == \\"r\\" then return self.r elseif k == \\"g\\" then return self.g elseif k == \\"b\\" then return self.b end
        if k == \\"R\\" then return self.r elseif k == \\"G\\" then return self.g elseif k == \\"B\\" then return self.b end
        return nil
    end
    BC.__tostring = function(a) return a.name end
    BC.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"BrickColor\\" and a.number == b.number end
    BC.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local BrickColor = {}
    function BrickColor.new(v)
        if v == nil then return make_bc(bc_lookup[194]) end
        if type(v) == \\"table\\" and rawget(v, \\"__dt\\") == \\"Color3\\" then
            local best, bd = PALETTE[1], 1e9
            for _, e in ipairs(PALETTE) do
                local dr, dg, db = e[3] / 255 - v.r, e[4] / 255 - v.g, e[5] / 255 - v.b
                local d = dr * dr + dg * dg + db * db
                if d < bd then best, bd = e, d end
            end
            return make_bc(best)
        end
        local e = bc_name_of(v)
        if not e then
            error(\\"Unable to parse color: \\" .. tostring(v), 2)
        end
        return make_bc(e)
    end
    function BrickColor.random() return make_bc(PALETTE[math.random(1, #PALETTE)]) end
    function BrickColor.palette(i) return make_bc(PALETTE[(i % #PALETTE) + 1]) end
    BrickColor.White = function() return make_bc(bc_lookup[1]) end
    BrickColor.Black = function() return make_bc(bc_lookup[26]) end
    BrickColor.Red = function() return make_bc(bc_lookup[21]) end
    BrickColor.Green = function() return make_bc(bc_lookup[28]) end
    BrickColor.Blue = function() return make_bc(bc_lookup[23]) end
    BrickColor.Gray = function() return make_bc(bc_lookup[194]) end
    BrickColor.DarkGray = function() return make_bc(bc_lookup[199]) end
    BrickColor.LightGray = function() return make_bc(bc_lookup[208]) end
    BrickColor.Yellow = function() return make_bc(bc_lookup[24]) end
    LUNR_FIDELITY.BrickColor = BrickColor
    -- CFrame ----------------------------------------------------------------
    local CF = { __name = \\"CFrame\\" }
    local function cf_new(px, py, pz, r)
        r = r or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
        return obj(CF, { px = f32(px), py = f32(py), pz = f32(pz),
            r00 = f32(r[1]), r01 = f32(r[2]), r02 = f32(r[3]), r10 = f32(r[4]), r11 = f32(r[5]), r12 = f32(r[6]), r20 = f32(r[7]), r21 = f32(r[8]), r22 = f32(r[9]) })
    end
    local function cf_from_euler(rx, ry, rz)
        rx, ry, rz = f32(rx), f32(ry), f32(rz)
        local cx, sx, cy, sy, cz, sz = cos(rx), sin(rx), cos(ry), sin(ry), cos(rz), sin(rz)
        local r = {
            cy * cz, -cy * sz, sy,
            sx * sy * cz + cx * sz, -sx * sy * sz + cx * cz, -sx * cy,
            -cx * sy * cz + sx * sz, cx * sy * sz + sx * cz, cx * cy,
        }
        return cf_new(0, 0, 0, r)
    end
    local function cf_lookat(pos, target, up)
        local f = (target - pos).Unit
        up = up or v3(0, 1, 0)
        local r = up:Cross(f)
        if r.Magnitude < 1e-6 then r = v3(1, 0, 0) else r = r.Unit end
        local u = f:Cross(r).Unit
        return cf_new(pos.x, pos.y, pos.z, { r.x, u.x, -f.x, r.y, u.y, -f.y, r.z, u.z, -f.z })
    end
    CF.__index = function(self, k)
        if k == \\"X\\" then return self.px elseif k == \\"Y\\" then return self.py elseif k == \\"Z\\" then return self.pz end
        if k == \\"Position\\" or k == \\"p\\" then return v3(self.px, self.py, self.pz) end
        if k == \\"RightVector\\" or k == \\"XVector\\" then return v3(self.r00, self.r10, self.r20) end
        if k == \\"UpVector\\" or k == \\"YVector\\" then return v3(self.r01, self.r11, self.r21) end
        if k == \\"LookVector\\" then return v3(-self.r02, -self.r12, -self.r22) end
        if k == \\"ZVector\\" then return v3(self.r02, self.r12, self.r22) end
        if k == \\"Rotation\\" then return cf_new(0, 0, 0, { self.r00, self.r01, self.r02, self.r10, self.r11, self.r12, self.r20, self.r21, self.r22 }) end
        if k == \\"Orthonormalize\\" then return function(a) return a end end
        if k == \\"Inverse\\" then
            return function(a)
                local r = { a.r00, a.r10, a.r20, a.r01, a.r11, a.r21, a.r02, a.r12, a.r22 }
                local px = -(r[1] * a.px + r[2] * a.py + r[3] * a.pz)
                local py = -(r[4] * a.px + r[5] * a.py + r[6] * a.pz)
                local pz = -(r[7] * a.px + r[8] * a.py + r[9] * a.pz)
                return cf_new(px, py, pz, r)
            end
        end
        if k == \\"Lerp\\" then
            return function(a, b, t)
                t = num(t)
                return cf_new(a.px + (b.px - a.px) * t, a.py + (b.py - a.py) * t, a.pz + (b.pz - a.pz) * t,
                    { a.r00 + (b.r00 - a.r00) * t, a.r01 + (b.r01 - a.r01) * t, a.r02 + (b.r02 - a.r02) * t,
                      a.r10 + (b.r10 - a.r10) * t, a.r11 + (b.r11 - a.r11) * t, a.r12 + (b.r12 - a.r12) * t,
                      a.r20 + (b.r20 - a.r20) * t, a.r21 + (b.r21 - a.r21) * t, a.r22 + (b.r22 - a.r22) * t })
            end
        end
        if k == \\"GetComponents\\" or k == \\"components\\" then
            return function(a)
                return a.px, a.py, a.pz, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22
            end
        end
        if k == \\"ToWorldSpace\\" then return function(a, b) return a * b end end
        if k == \\"ToObjectSpace\\" then return function(a, b) return a:Inverse() * b end end
        if k == \\"PointToWorldSpace\\" then return function(a, b) return a * b end end
        if k == \\"PointToObjectSpace\\" then return function(a, b) return a:Inverse() * b end end
        if k == \\"VectorToWorldSpace\\" then return function(a, b) return v3(a.r00 * b.x + a.r01 * b.y + a.r02 * b.z, a.r10 * b.x + a.r11 * b.y + a.r12 * b.z, a.r20 * b.x + a.r21 * b.y + a.r22 * b.z) end end
        if k == \\"VectorToObjectSpace\\" then return function(a, b) return v3(a.r00 * b.x + a.r10 * b.y + a.r20 * b.z, a.r01 * b.x + a.r11 * b.y + a.r21 * b.z, a.r02 * b.x + a.r12 * b.y + a.r22 * b.z) end end
        if k == \\"GetComponents\\" then return function(a) return a.px, a.py, a.pz, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22 end end
        if k == \\"XVector\\" then return v3(a.r00, a.r10, a.r20) end
        if k == \\"YVector\\" then return v3(a.r01, a.r11, a.r21) end
        if k == \\"ZVector\\" then return v3(a.r02, a.r12, a.r22) end
        if k == \\"FuzzyEq\\" then
            return function(a, b, eps)
                if type(b) ~= \\"table\\" then return false end
                eps = type(eps) == \\"number\\" and eps or 1e-5
                local fields = { \\"px\\", \\"py\\", \\"pz\\", \\"r00\\", \\"r01\\", \\"r02\\", \\"r10\\", \\"r11\\", \\"r12\\", \\"r20\\", \\"r21\\", \\"r22\\" }
                for _, f in ipairs(fields) do
                    if math.abs((a[f] or 0) - (b[f] or 0)) > eps then return false end
                end
                return true
            end
        end
        if k == \\"AngleBetween\\" then
            return function(a, b)
                local d = a.LookVector:Dot(b.LookVector)
                if d > 1 then d = 1 elseif d < -1 then d = -1 end
                return math.acos(d)
            end
        end
        if k == \\"ToAxisAngle\\" then
            return function(a)
                local tr = a.r00 + a.r11 + a.r22
                local angle = math.acos(math.max(-1, math.min(1, (tr - 1) / 2)))
                local sx = a.r21 - a.r12
                local sy = a.r02 - a.r20
                local sz = a.r10 - a.r01
                local s = math.sqrt(sx * sx + sy * sy + sz * sz)
                if s < 1e-8 then return v3(1, 0, 0), angle end
                return v3(sx / s, sy / s, sz / s), angle
            end
        end
        if k == \\"ToEulerAnglesYXZ\\" then
            return function(a)
                local sy = -a.r20
                if sy > 1 then sy = 1 elseif sy < -1 then sy = -1 end
                local ry = math.asin(sy)
                local rx = atan(a.r21, a.r22)
                local rz = atan(a.r10, a.r00)
                return rx, ry, rz
            end
        end
        if k == \\"ToEulerAnglesXYZ\\" or k == \\"ToEulerAngles\\" or k == \\"ToOrientation\\" then
            return function(a)
                local sy = -a.r20
                if sy > 1 then sy = 1 elseif sy < -1 then sy = -1 end
                local ry = math.asin(sy)
                local rx = atan(a.r21, a.r22)
                local rz = atan(a.r10, a.r00)
                return rx, ry, rz
            end
        end
        return nil
    end
    CF.__tostring = function(a)
        return f32str(a.px) .. \\", \\" .. f32str(a.py) .. \\", \\" .. f32str(a.pz) .. \\", \\" .. f32str(a.r00) .. \\", \\" .. f32str(a.r01) .. \\", \\" .. f32str(a.r02) .. \\", \\" .. f32str(a.r10) .. \\", \\" .. f32str(a.r11) .. \\", \\" .. f32str(a.r12) .. \\", \\" .. f32str(a.r20) .. \\", \\" .. f32str(a.r21) .. \\", \\" .. f32str(a.r22)
    end
    CF.__eq = function(a, b)
        if type(b) ~= \\"table\\" or rawget(b, \\"__dt\\") ~= \\"CFrame\\" then return false end
        if abs(a.px - b.px) > 1e-5 or abs(a.py - b.py) > 1e-5 or abs(a.pz - b.pz) > 1e-5 then return false end
        return abs(a.r00 - b.r00) < 1e-5 and abs(a.r01 - b.r01) < 1e-5 and abs(a.r02 - b.r02) < 1e-5
            and abs(a.r10 - b.r10) < 1e-5 and abs(a.r11 - b.r11) < 1e-5 and abs(a.r12 - b.r12) < 1e-5
            and abs(a.r20 - b.r20) < 1e-5 and abs(a.r21 - b.r21) < 1e-5 and abs(a.r22 - b.r22) < 1e-5
    end
    CF.__mul = function(a, b)
        if type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Vector3\\" then
            return v3(a.r00 * b.x + a.r01 * b.y + a.r02 * b.z + a.px,
                      a.r10 * b.x + a.r11 * b.y + a.r12 * b.z + a.py,
                      a.r20 * b.x + a.r21 * b.y + a.r22 * b.z + a.pz)
        end
        if type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"CFrame\\" then
            return cf_new(
                a.r00 * b.px + a.r01 * b.py + a.r02 * b.pz + a.px,
                a.r10 * b.px + a.r11 * b.py + a.r12 * b.pz + a.py,
                a.r20 * b.px + a.r21 * b.py + a.r22 * b.pz + a.pz,
                { a.r00 * b.r00 + a.r01 * b.r10 + a.r02 * b.r20, a.r00 * b.r01 + a.r01 * b.r11 + a.r02 * b.r21, a.r00 * b.r02 + a.r01 * b.r12 + a.r02 * b.r22,
                  a.r10 * b.r00 + a.r11 * b.r10 + a.r12 * b.r20, a.r10 * b.r01 + a.r11 * b.r11 + a.r12 * b.r21, a.r10 * b.r02 + a.r11 * b.r12 + a.r12 * b.r22,
                  a.r20 * b.r00 + a.r21 * b.r10 + a.r22 * b.r20, a.r20 * b.r01 + a.r21 * b.r11 + a.r22 * b.r21, a.r20 * b.r02 + a.r21 * b.r12 + a.r22 * b.r22 })
        end
        return a
    end
    CF.__add = function(a, b) return cf_new(a.px + b.x, a.py + b.y, a.pz + b.z, { a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22 }) end
    CF.__sub = function(a, b) return cf_new(a.px - b.x, a.py - b.y, a.pz - b.z, { a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22 }) end
    CF.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local CFrame = {}
    function CFrame.new(a, b, c, d, e, f, g, h, i, j, k, l)
        if a == nil then return cf_new(0, 0, 0) end
        if type(a) == \\"table\\" and rawget(a, \\"__dt\\") == \\"Vector3\\" then
            if b == nil then return cf_new(a.x, a.y, a.z) end
            local pos = a
            if type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Vector3\\" then return cf_lookat(pos, b, c) end
            return cf_new(pos.x, pos.y, pos.z)
        end
        if type(a) == \\"table\\" then return cf_new(a.X or a.x, a.Y or a.y, a.Z or a.z) end
        if b == nil then b, c = 0, 0 end
        if c == nil then c = 0 end
        if d ~= nil and e ~= nil and f ~= nil and g ~= nil then
            local qx, qy, qz, qw = num(d), num(e), num(f), num(g)
            local r = {
                1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy - qz * qw), 2 * (qx * qz + qy * qw),
                2 * (qx * qy + qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz - qx * qw),
                2 * (qx * qz - qy * qw), 2 * (qy * qz + qx * qw), 1 - 2 * (qx * qx + qy * qy),
            }
            return cf_new(a, b, c, r)
        end
        return cf_new(a, b, c)
    end
    function CFrame.Angles(rx, ry, rz) return cf_from_euler(rx, ry, rz) end
    CFrame.fromEulerAnglesXYZ = CFrame.Angles
    CFrame.fromEulerAnglesYXZ = function(rx, ry, rz) return cf_from_euler(ry, rx, rz) end
    CFrame.fromOrientation = function(rx, ry, rz) return cf_from_euler(rx, ry, rz) end
    CFrame.fromEulerAngles = function(rx, ry, rz) return cf_from_euler(rx, ry, rz) end
function CFrame.fromAxisAngle(axis, angle)
    local a = axis
    if type(a) == \\"table\\" and a.Magnitude and a.Magnitude > 0 then a = a / a.Magnitude end
    local ax, ay, az = a.X or 0, a.Y or 1, a.Z or 0
    local c, s = math.cos(angle), math.sin(angle)
    local t = 1 - c
    local vx = Vector3.new(c + ax * ax * t, ay * ax * t + az * s, az * ax * t - ay * s)
    local vy = Vector3.new(ax * ay * t - az * s, c + ay * ay * t, az * ay * t + ax * s)
    local vz = Vector3.new(ax * az * t + ay * s, ay * az * t - ax * s, c + az * az * t)
    return CFrame.fromMatrix(Vector3.new(0, 0, 0), vx, vy, vz)
end
    function CFrame.Orthonormalize(self) return self end
    function CFrame.lookAt(pos, target, up)
        if type(pos) == \\"table\\" then pos = v3(pos.X or pos.x, pos.Y or pos.y, pos.Z or pos.z) end
        if type(target) == \\"table\\" then target = v3(target.X or target.x, target.Y or target.y, target.Z or target.z) end
        return cf_lookat(pos, target, up)
    end
    function CFrame.lookAlong(pos, dir, up)
        if type(pos) == \\"table\\" then pos = v3(pos.X or pos.x, pos.Y or pos.y, pos.Z or pos.z) end
        if type(dir) == \\"table\\" then dir = v3(dir.X or dir.x, dir.Y or dir.y, dir.Z or dir.z) end
        return cf_lookat(pos, pos + (dir or v3(0, 0, -1)), up)
    end
    function CFrame.fromRotationBetweenVectors(a, b)
        return cf_lookat(v3(0, 0, 0), (b or v3(0, 0, -1)))
    end
    function CFrame.fromMatrix(pos, vx, vy)
        if type(pos) == \\"table\\" then pos = v3(pos.X or pos.x, pos.Y or pos.y, pos.Z or pos.z) end
        vx = vx or v3(1, 0, 0); vy = vy or v3(0, 1, 0)
        local vz = vx:Cross(vy)
        return cf_new(pos.x, pos.y, pos.z, { vx.x, vy.x, -vz.x, vx.y, vy.y, -vz.y, vx.z, vy.z, -vz.z })
    end
    CFrame.identity = cf_new(0, 0, 0)
    LUNR_FIDELITY.CFrame = CFrame
    -- Ray / Region3 / NumberRange -------------------------------------------
    local RY = { __name = \\"Ray\\" }
    local function ray(o, d) return obj(RY, { ox = o.x, oy = o.y, oz = o.z, dx = d.x, dy = d.y, dz = d.z }) end
    RY.__index = function(self, k)
        if k == \\"Origin\\" then return v3(self.ox, self.oy, self.oz) end
        if k == \\"Direction\\" then return v3(self.dx, self.dy, self.dz) end
        if k == \\"Unit\\" then return ray(v3(self.ox, self.oy, self.oz), v3(self.dx, self.dy, self.dz).Unit) end
        if k == \\"ClosestPoint\\" then
            return function(a, p)
                local o = v3(a.ox, a.oy, a.oz); local d = v3(a.dx, a.dy, a.dz)
                local m = d.Magnitude
                if m == 0 then return o end
                local t = (p - o):Dot(d) / (m * m)
                return o + d * t
            end
        end
        if k == \\"Distance\\" then
            return function(a, p)
                local o = v3(a.ox, a.oy, a.oz); local d = v3(a.dx, a.dy, a.dz)
                local m = d.Magnitude
                if m == 0 then return (p - o).Magnitude end
                local t = (p - o):Dot(d) / (m * m)
                return ((p - o) - d * t).Magnitude
            end
        end
        return nil
    end
    RY.__tostring = function(a)
        return \\"{\\" .. f32str(a.ox) .. \\", \\" .. f32str(a.oy) .. \\", \\" .. f32str(a.oz) .. \\"}, {\\"
            .. f32str(a.dx) .. \\", \\" .. f32str(a.dy) .. \\", \\" .. f32str(a.dz) .. \\"}\\"
    end
    RY.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"Ray\\" and a.ox == b.ox and a.oy == b.oy and a.oz == b.oz and a.dx == b.dx and a.dy == b.dy and a.dz == b.dz end
    RY.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Ray = {}
    function Ray.new(o, d)
        if type(o) ~= \\"table\\" then o = v3(o) end
        if type(d) ~= \\"table\\" then d = v3(d) end
        return ray(v3(o.X or o.x, o.Y or o.y, o.Z or o.z), v3(d.X or d.x, d.Y or d.y, d.Z or d.z))
    end
    LUNR_FIDELITY.Ray = Ray
    local R3 = { __name = \\"Region3\\" }
    local function region3(a, b)
        if type(a) ~= \\"table\\" then a = v3(a) end
        if type(b) ~= \\"table\\" then b = v3(0, 0, 0) end
        return obj(R3, { minx = a.X or a.x, miny = a.Y or a.y, minz = a.Z or a.z, maxx = b.X or b.x, maxy = b.Y or b.y, maxz = b.Z or b.z })
    end
    R3.__index = function(self, k)
        if k == \\"Size\\" then return v3(self.maxx - self.minx, self.maxy - self.miny, self.maxz - self.minz) end
        if k == \\"Min\\" then return v3(self.minx, self.miny, self.minz) end
        if k == \\"Max\\" then return v3(self.maxx, self.maxy, self.maxz) end
        if k == \\"CFrame\\" then return cf_new((self.minx + self.maxx) / 2, (self.miny + self.maxy) / 2, (self.minz + self.maxz) / 2) end
        if k == \\"ExpandToGrid\\" then return function(a) return a end end
        return nil
    end
    R3.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Region3 = {}
    function Region3.new(a, b) return region3(a, b) end
    local R316 = { __name = \\"Region3int16\\" }
    local function r316(a, b)
        return obj(R316, { minx = a.x, miny = a.y, minz = a.z, maxx = b.x, maxy = b.y, maxz = b.z })
    end
    R316.__index = function(self, k)
        if k == \\"Min\\" then return Vector3int16.new(self.minx, self.miny, self.minz) end
        if k == \\"Max\\" then return Vector3int16.new(self.maxx, self.maxy, self.maxz) end
        return nil
    end
    local Region3int16 = {}
    function Region3int16.new(a, b) return r316(a, b) end
    LUNR_FIDELITY.Region3 = Region3
    LUNR_FIDELITY.Region3int16 = Region3int16
    local NR = { __name = \\"NumberRange\\" }
    local function nrange(a, b)
        a = num(a); b = b == nil and a or num(b)
        if a > b then
            error(\\"NumberRange min must be less than or equal to max\\", 2)
        end
        return obj(NR, { min = a, max = b })
    end
    NR.__index = function(self, k) if k == \\"Min\\" then return self.min elseif k == \\"Max\\" then return self.max end end
    NR.__tostring = function(a) return nstr(a.min) .. \\", \\" .. nstr(a.max) end
    NR.__eq = function(a, b) return type(b) == \\"table\\" and rawget(b, \\"__dt\\") == \\"NumberRange\\" and a.min == b.min and a.max == b.max end
    NR.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local NumberRange = {}
    function NumberRange.new(a, b) return nrange(a, b) end
    local NSK = { __name = \\"NumberSequenceKeypoint\\" }
    local function nsk(t, v, e) return obj(NSK, { t = num(t), v = num(v), e = num(e) }) end
    NSK.__index = function(self, k) if k == \\"Time\\" then return self.t elseif k == \\"Value\\" then return self.v elseif k == \\"Envelope\\" then return self.e end end
    NSK.__tostring = function(a) return nstr(a.t) .. \\" \\" .. nstr(a.v) .. \\" \\" .. nstr(a.e) end
    NSK.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local NumberSequenceKeypoint = {}
    function NumberSequenceKeypoint.new(t, v, e) return nsk(t, v, e) end
    local NS = { __name = \\"NumberSequence\\" }
    local function nseq(kps) return obj(NS, { kps = kps }) end
    NS.__index = function(self, k) if k == \\"Keypoints\\" then return self.kps end end
    NS.__tostring = function(a) local out = {}; for _, p in ipairs(a.kps) do out[#out + 1] = tostring(p) end; return table.concat(out, \\" \\") end
    NS.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local NumberSequence = {}
    function NumberSequence.new(a, b)
        if type(a) == \\"table\\" then
            if rawget(a, \\"__dt\\") == \\"NumberSequenceKeypoint\\" then return nseq({ a, b }) end
            return nseq(a)
        end
        if b == nil then return nseq({ nsk(0, a), nsk(1, a) }) end
        return nseq({ nsk(0, a), nsk(1, b) })
    end
    local CSK = { __name = \\"ColorSequenceKeypoint\\" }
    local function csk(t, c) return obj(CSK, { t = num(t), c = c }) end
    CSK.__index = function(self, k) if k == \\"Time\\" then return self.t elseif k == \\"Value\\" then return self.c end end
    CSK.__tostring = function(a) return nstr(a.t) .. \\" \\" .. tostring(a.c) end
    CSK.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local ColorSequenceKeypoint = {}
    function ColorSequenceKeypoint.new(t, c) return csk(t, c) end
    local CS = { __name = \\"ColorSequence\\" }
    local function cseq(kps) return obj(CS, { kps = kps }) end
    CS.__index = function(self, k) if k == \\"Keypoints\\" then return self.kps end end
    CS.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local ColorSequence = {}
    function ColorSequence.new(a, b)
        if type(a) == \\"table\\" and rawget(a, \\"__dt\\") == \\"ColorSequenceKeypoint\\" then return cseq({ a, b }) end
        if type(a) == \\"table\\" and rawget(a, \\"__dt\\") == \\"Color3\\" then
            if b == nil then return cseq({ csk(0, a), csk(1, a) }) end
            return cseq({ csk(0, a), csk(1, b) })
        end
        return cseq(a)
    end
    local TI = { __name = \\"TweenInfo\\" }
    local function tinfo(t, style, dir, rep, rev, delay)
        local E = LUNR_FIDELITY.Enum
        style = style or (E and E.EasingStyle and E.EasingStyle.Quad)
        dir = dir or (E and E.EasingDirection and E.EasingDirection.Out)
        return obj(TI, { t = t == nil and 1 or num(t), style = style, dir = dir, rep = rep == nil and 0 or num(rep), rev = rev == true, delay = delay == nil and 0 or num(delay) })
    end
    TI.__index = function(self, k)
        if k == \\"Time\\" then return self.t
        elseif k == \\"EasingStyle\\" then return self.style
        elseif k == \\"EasingDirection\\" then return self.dir
        elseif k == \\"RepeatCount\\" then return self.rep
        elseif k == \\"Reverses\\" then return self.rev
        elseif k == \\"DelayTime\\" then return self.delay end
    end
    TI.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local TweenInfo = {}
    function TweenInfo.new(t, style, dir, rep, rev, delay) return tinfo(t, style, dir, rep, rev, delay) end
    local PPH = { __name = \\"PhysicalProperties\\" }
    local function pph(d, f, e, fw, ew) return obj(PPH, { d = num(d), f = num(f), e = num(e), fw = fw == nil and 1 or num(fw), ew = ew == nil and 1 or num(ew) }) end
    PPH.__index = function(self, k)
        if k == \\"Density\\" then return self.d elseif k == \\"Friction\\" then return self.f elseif k == \\"Elasticity\\" then return self.e
        elseif k == \\"FrictionWeight\\" then return self.fw elseif k == \\"ElasticityWeight\\" then return self.ew end
    end
    PPH.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local PhysicalProperties = {}
    function PhysicalProperties.new(a, b, c, d, e)
        if type(a) == \\"table\\" or type(a) == \\"string\\" then
            a = tostring(a)
            local map = { Plastic = { 0.7, 0.3, 0.5 }, SmoothPlastic = { 0.7, 0.3, 0.5 }, Wood = { 0.35, 0.2, 0.4 }, Metal = { 7.85, 0.4, 0.3 }, Concrete = { 2.4, 0.7, 0.15 }, Glass = { 2.5, 0.25, 0.2 }, Ice = { 0.92, 0.02, 0.15 }, Sand = { 1.6, 0.7, 0.1 } }
            local m = map[a]
            if m then return pph(m[1], m[2], m[3]) end
            return pph(0.7, 0.3, 0.5)
        end
        return pph(a, b, c, d, e)
    end
    LUNR_FIDELITY.TweenInfo = TweenInfo
    LUNR_FIDELITY.PhysicalProperties = PhysicalProperties
    local RD = { __name = \\"Random\\" }
    local function r_u32(v) return v % 4294967296 end
    local function r_bx(a, b) return r_u32(bit32.bxor(r_u32(a), r_u32(b))) end
    local function r_band(a, b) return r_u32(bit32.band(r_u32(a), r_u32(b))) end
    local function r_bor(a, b) return r_u32(bit32.bor(r_u32(a), r_u32(b))) end
    local function r_rsh(a, n) return r_u32(bit32.rshift(r_u32(a), n)) end
    local function r_lsh(a, n) return r_u32(bit32.lshift(r_u32(a), n)) end
    local MUL_LO, MUL_HI, R_INC = 1284865837, 1481765933, 105
    -- 32x32 -> (hi, lo) with 16-bit limbs (exact in doubles, works in Luau).
    local function r_mul64(a, b)
        local a0 = a % 65536
        local a1 = (a - a0) / 65536
        local b0 = b % 65536
        local b1 = (b - b0) / 65536
        local p0 = a0 * b0
        local p1 = a0 * b1
        local p2 = a1 * b0
        local p3 = a1 * b1
        local lo = p0 + (p1 % 65536) * 65536 + (p2 % 65536) * 65536
        local carry = math.floor(lo / 4294967296)
        lo = lo % 4294967296
        local hi = p3 + math.floor(p1 / 65536) + math.floor(p2 / 65536) + carry
        return hi % 4294967296, lo
    end
    local function r_mulhi(a, b)
        local a0 = a % 65536
        local a1 = (a - a0) / 65536
        local b0 = b % 65536
        local b1 = (b - b0) / 65536
        local mid = a0 * b1 + a1 * b0 + math.floor(a0 * b0 / 65536)
        return a1 * b1 + math.floor(mid / 65536)
    end
    -- PCG32 XSH-RR, the algorithm Roblox Random uses.
    local function r_step(a)
        local lo, hi = a.slo, a.shi
        local ph, pl = r_mul64(lo, MUL_LO)
        local _, l2 = r_mul64(lo, MUL_HI)
        local _, l3 = r_mul64(hi, MUL_LO)
        local nlo = pl + R_INC
        local carry = math.floor(nlo / 4294967296)
        a.slo = nlo % 4294967296
        a.shi = (ph + l2 + l3 + carry) % 4294967296
        local xlo = r_bx(r_bor(r_rsh(lo, 18), r_lsh(hi, 14)), lo)
        local xhi = r_bx(r_rsh(hi, 18), hi)
        local xs = r_bor(r_rsh(xlo, 27), r_lsh(xhi, 5))
        local rot = r_rsh(hi, 27)
        if rot == 0 then return xs end
        return r_bor(r_rsh(xs, rot), r_lsh(xs, 32 - rot))
    end
    local function r_seed(a, s)
        s = math.floor(tonumber(s) or 0)
        local slo = s % 4294967296
        local shi = math.floor(s / 4294967296) % 4294967296
        local sum = a.slo + slo
        local carry = math.floor(sum / 4294967296)
        a.slo = sum % 4294967296
        a.shi = (a.shi + shi + carry) % 4294967296
    end
    local function rng(seed)
        local s = num(seed, os.time() * 1000 + math.random(0, 999999))
        local self = obj(RD, { slo = 0, shi = 0 })
        r_step(self)
        r_seed(self, s)
        r_step(self)
        return self
    end
    RD.__index = function(self, k)
        if k == \\"NextNumber\\" then
            return function(a, mn, mx)
                local lo = r_step(a)
                local hi = r_step(a)
                local r = hi / 4294967296 + lo / 18446744073709551616
                if mn == nil then return r end
                return mn + r * (mx - mn)
            end
        end
        if k == \\"NextInteger\\" then
            return function(a, mn, mx)
                mn, mx = math.floor(mn), math.floor(mx)
                if mx < mn then mn, mx = mx, mn end
                return mn + r_mulhi(r_step(a), mx - mn + 1)
            end
        end
        if k == \\"NextUnitVector\\" then
            return function(a)
                local x = a:NextNumber() * 2 - 1
                local y = a:NextNumber() * 2 - 1
                local z = a:NextNumber() * 2 - 1
                local m = math.sqrt(x * x + y * y + z * z)
                if m == 0 then return v3(0, 0, 1) end
                return v3(x / m, y / m, z / m)
            end
        end
        if k == \\"Shuffle\\" then
            return function(a, t)
                if type(t) ~= \\"table\\" then
                    error(\\"invalid argument #1 to 'Shuffle' (table expected, got \\" .. type(t) .. \\")\\", 2)
                end
                for i = #t, 2, -1 do
                    local j = 1 + r_mulhi(r_step(a), i)
                    t[i], t[j] = t[j], t[i]
                end
            end
        end
        if k == \\"Clone\\" then
            return function(a)
                return obj(RD, { slo = a.slo, shi = a.shi })
            end
        end
        return nil
    end
    RD.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Random = {}
    function Random.new(seed)
        if seed ~= nil and type(seed) ~= \\"number\\" then
            error(\\"invalid argument #1 to 'new' (number expected, got \\" .. type(seed) .. \\")\\", 2)
        end
        return rng(seed)
    end
    LUNR_FIDELITY.Random = Random
    local DT = { __name = \\"DateTime\\" }
    local function utc_fields(u)
        local days = math.floor(u / 86400)
        local secs = u - days * 86400
        local hour = math.floor(secs / 3600); secs = secs - hour * 3600
        local minute = math.floor(secs / 60); local second = math.floor(secs - minute * 60)
        local z = days + 719468
        local era = math.floor(z / 146097)
        local doe = z - era * 146097
        local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
        local y = yoe + era * 400
        local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
        local mp = math.floor((5 * doy + 2) / 153)
        local d = doy - math.floor((153 * mp + 2) / 5) + 1
        local m = mp + (mp < 10 and 3 or -9)
        y = y + (m <= 2 and 1 or 0)
        return { year = y, month = m, day = d, hour = hour, min = minute, sec = second }
    end
    local function dt(unix)
        return obj(DT, { u = math.floor(num(unix)) })
    end
    DT.__index = function(self, k)
        if k == \\"UnixTimestamp\\" then return self.u end
        if k == \\"UnixTimestampMillis\\" then return self.u * 1000.0 end
        if k == \\"ToIsoDate\\" then return function(a) local t = utc_fields(a.u) return string.format(\\"%04d-%02d-%02dT%02d:%02d:%02dZ\\", t.year, t.month, t.day, t.hour, t.min, t.sec) end end
        if k == \\"ToLocalTime\\" or k == \\"ToUniversalTime\\" then
            return function(a)
                local t = utc_fields(a.u)
                return { Year = t.year, Month = t.month, Day = t.day, Hour = t.hour, Minute = t.min, Second = t.sec,
                         Millisecond = 0, YearDay = 0, WeekDay = 0 }
            end
        end
        if k == \\"FormatLocalTime\\" or k == \\"FormatUniversalTime\\" then
            return function(a, fmt)
                local f = tostring(fmt)
                local t = utc_fields(a.u)
                f = f:gsub(\\"YYYY\\", string.format(\\"%04d\\", t.year))
                f = f:gsub(\\"MM\\", string.format(\\"%02d\\", t.month))
                f = f:gsub(\\"DD\\", string.format(\\"%02d\\", t.day))
                f = f:gsub(\\"HH\\", string.format(\\"%02d\\", t.hour))
                f = f:gsub(\\"mm\\", string.format(\\"%02d\\", t.min))
                f = f:gsub(\\"ss\\", string.format(\\"%02d\\", t.sec))
                return f
            end
        end
        return nil
    end
    DT.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local DateTime = {}
    local LUNR_DT_BASE = os.time()
    function DateTime.now() return dt(LUNR_DT_BASE + (LUNR_FIDELITY and LUNR_FIDELITY.clock or 0)) end
    function DateTime.fromUnixTimestamp(t) return dt(t) end
    function DateTime.fromUnixTimestampMillis(t) return dt(num(t) / 1000) end
    function DateTime.fromIsoDate(s)
        local y, m, d, hh, mm, ss = tostring(s):match(\\"(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)\\")
        if y then
            local t = { year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = tonumber(hh), min = tonumber(mm), sec = tonumber(ss), isdst = false }
            local ts = os.time(t)
            local off = ts - os.time(os.date(\\"!*t\\", ts))
            return dt(ts + off)
        end
        return dt(0)
    end
    LUNR_FIDELITY.DateTime = DateTime
    -- RaycastParams / OverlapParams ------------------------------------------
    local function param_store(name, defaults)
        local mt = { __name = name }
        mt.__index = function(self, k)
            local store = rawget(self, \\"__p\\")
            local v = store and store[k]
            if v ~= nil then return v end
            local d = defaults[k]
            if k == \\"FilterType\\" and type(d) == \\"string\\" and LUNR_FIDELITY.Enum and LUNR_FIDELITY.Enum.RaycastFilterType then
                return LUNR_FIDELITY.Enum.RaycastFilterType[d]
            end
            return d
        end
        mt.__newindex = function(self, k, v)
            rawget(self, \\"__p\\")[k] = v
        end
        return function()
            return obj(mt, { __p = {} })
        end
    end
    local RaycastParams, OverlapParams = {}, {}
    RaycastParams.new = param_store(\\"RaycastParams\\", { FilterDescendantsInstances = {}, FilterType = \\"Exclude\\", IgnoreWater = false, RespectCanCollide = true, CollisionGroup = \\"Default\\", BruteForceAllSlow = false })
    OverlapParams.new = param_store(\\"OverlapParams\\", { FilterDescendantsInstances = {}, FilterType = \\"Exclude\\", MaxParts = 0, RespectCanCollide = true, CollisionGroup = \\"Default\\", BruteForceAllSlow = false, Tolerance = 0 })
    LUNR_FIDELITY.RaycastParams = RaycastParams
    LUNR_FIDELITY.OverlapParams = OverlapParams
    -- PathWaypoint / Axes / Faces / Font -------------------------------------
    local PW = { __name = \\"PathWaypoint\\" }
    PW.__index = function(self, k)
        if k == \\"Position\\" then return self.pos end
        if k == \\"Action\\" then return self.action or (LUNR_FIDELITY.Enum and LUNR_FIDELITY.Enum.PathWaypointAction and LUNR_FIDELITY.Enum.PathWaypointAction.Walk) end
        if k == \\"Label\\" then return self.label or \\"\\" end
        return nil
    end
    PW.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local PathWaypoint = {}
    function PathWaypoint.new(pos, action, label)
        if type(pos) ~= \\"table\\" then pos = v3(pos) end
        return obj(PW, { pos = v3(pos.X or pos.x, pos.Y or pos.y, pos.Z or pos.z), action = action, label = label })
    end
    local AX = { __name = \\"Axes\\" }
    local AXIS_FIELDS = { \\"X\\", \\"Y\\", \\"Z\\", \\"Top\\", \\"Bottom\\", \\"Left\\", \\"Right\\", \\"Front\\", \\"Back\\" }
    AX.__index = function(self, k)
        if k == \\"X\\" then return self.x == true elseif k == \\"Y\\" then return self.y == true elseif k == \\"Z\\" then return self.z == true end
        local store = rawget(self, \\"__faces\\")
        if store then return store[k] == true end
        return false
    end
    AX.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Axes = {}
    function Axes.new(...)
        local t = obj(AX, { __faces = {} })
        local args = { ... }
        if #args == 1 and type(args[1]) == \\"table\\" and rawget(args[1], \\"__dt\\") == nil then args = args[1] end
        for _, e in ipairs(args) do
            local n = tostring(e):gsub(\\"^Enum%.Axis%.\\", \\"\\"):gsub(\\"^Enum%.NormalId%.\\", \\"\\")
            local faces = rawget(t, \\"__faces\\")
            if n == \\"X\\" then rawset(t, \\"x\\", true)
            elseif n == \\"Y\\" then rawset(t, \\"y\\", true)
            elseif n == \\"Z\\" then rawset(t, \\"z\\", true)
            elseif n == \\"Top\\" or n == \\"Bottom\\" then rawset(t, \\"y\\", true); faces[n] = true
            elseif n == \\"Left\\" or n == \\"Right\\" then rawset(t, \\"x\\", true); faces[n] = true
            elseif n == \\"Front\\" or n == \\"Back\\" then rawset(t, \\"z\\", true); faces[n] = true
            end
        end
        return t
    end
    local FC = { __name = \\"Faces\\" }
    local FACE_FIELDS = { Top = true, Bottom = true, Left = true, Right = true, Front = true, Back = true }
    FC.__index = function(self, k)
        local store = rawget(self, \\"__faces\\")
        if store then return store[k] == true end
        return nil
    end
    FC.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    local Faces = {}
    function Faces.new(...)
        local t = obj(FC, { __faces = {} })
        local args = { ... }
        if #args == 1 and type(args[1]) == \\"table\\" and rawget(args[1], \\"__dt\\") == nil then args = args[1] end
        local store = rawget(t, \\"__faces\\")
        for _, e in ipairs(args) do
            local n = tostring(e):gsub(\\"^Enum%.NormalId%.\\", \\"\\")
            if FACE_FIELDS[n] then store[n] = true end
        end
        return t
    end
    LUNR_FIDELITY.PathWaypoint = PathWaypoint
    LUNR_FIDELITY.Axes = Axes
    LUNR_FIDELITY.Faces = Faces
    local FN = { __name = \\"Font\\" }
    FN.__index = function(self, k)
        if k == \\"Family\\" then return self.family end
        if k == \\"Weight\\" then return self.weight end
        if k == \\"Style\\" then return self.style end
        if k == \\"Bold\\" then return self.weight ~= nil and tostring(self.weight):find(\\"Bold\\") ~= nil end
        return nil
    end
    FN.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    FN.__tostring = function(self)
        local fam = tostring(self.family or \\"\\")
        fam = fam:match(\\"([^/]+)%.json$\\") or fam:match(\\"([^/]+)$\\") or fam
        local w = tostring(self.weight or \\"Regular\\"):gsub(\\"^Enum%.FontWeight%.\\", \\"\\")
        local st = tostring(self.style or \\"Normal\\"):gsub(\\"^Enum%.FontStyle%.\\", \\"\\")
        return \\"Font { Family = \\" .. fam .. \\", Weight = \\" .. w .. \\", Style = \\" .. st .. \\" }\\"
    end
    local Font = {}
    local function font_obj(family, weight, style)
        return obj(FN, { family = family or \\"rbxasset://fonts/families/SourceSansPro.json\\",
                         weight = weight or (LUNR_FIDELITY.Enum and LUNR_FIDELITY.Enum.FontWeight and LUNR_FIDELITY.Enum.FontWeight.Regular),
                         style = style or (LUNR_FIDELITY.Enum and LUNR_FIDELITY.Enum.FontStyle and LUNR_FIDELITY.Enum.FontStyle.Normal) })
    end
    function Font.fromEnum(e)
        local n = tostring(e):gsub(\\"Enum.Font.\\", \\"\\")
        return font_obj(\\"rbxasset://fonts/families/\\" .. n .. \\".json\\")
    end
    function Font.fromName(n) return font_obj(\\"rbxasset://fonts/families/\\" .. tostring(n) .. \\".json\\") end
    function Font.fromId(id) return font_obj(\\"rbxassetid://\\" .. tostring(id)) end
    function Font.new(family, weight, style) return font_obj(family, weight, style) end
    LUNR_FIDELITY.Font = Font
    -- Enum ------------------------------------------------------------------
    

-- >>> LUNR_ENUM_VALUES_BEGIN
-- Real Roblox enum item values, captured from a live client.
local LUNR_ENUM_RAW = [==[
AccessModifierType=Allow:0,Deny:1;AccessoryType=Unknown:0,Hat:1,Hair:2,Face:3,Neck:4,Shoulder:5,Front:6,Back:7,Waist:8,TShirt:9,Shirt:10,Pants:11,Jacket:12,Sweater:13,Shorts:14,LeftShoe:15,RightShoe:16,DressSkirt:17,Eyebrow:18,Eyelash:19;ActionType=Nothing:0,Pause:1,Lose:2,Draw:3,Win:4;ActivePayerStatus=Unknown:0,Never:1,Lapsed:2,Casual50Percent:3,Intermediate35Percent:4,Top15Percent:5;ActuatorRelativeTo=Attachment0:0,Attachment1:1,World:2;ActuatorType=None:0,Motor:1,Servo:2;AdAvailabilityResult=IsAvailable:1,DeviceIneligible:2,ExperienceIneligible:3,InternalError:4,NoFill:5,PlayerIneligible:6,PublisherIneligible:7;AdEventType=VideoLoaded:0,VideoRemoved:1,UserCompletedVideo:2,RewardedAdLoaded:3,RewardedAdGrant:4,RewardedAdUnloaded:5;AdFormat=RewardedVideo:0;AdShape=HorizontalRectangle:1;AdTeleportMethod=Undefined:0,PortalForward:1,InGameMenuBackButton:2,UIBackButton:3;AdUIEventType=AdLabelClicked:0,VolumeButtonClicked:1,FullscreenButtonClicked:2,PlayButtonClicked:3,PauseButtonClicked:4,CloseButtonClicked:5,WhyThisAdClicked:6,PlayEventTriggered:7,PauseEventTriggered:8;AdUIType=None:0,Image:1,Video:2;AdUnitStatus=Inactive:0,Active:1;AdornCullingMode=Automatic:0,Never:1;AdornShading=Default:0,Shaded:1,XRay:2,XRayShaded:3,AlwaysOnTop:4;AgeCheckStatus=Unchecked:0,Checked:1;AlignType=Parallel:0,Perpendicular:1,PrimaryAxisParallel:2,PrimaryAxisPerpendicular:3,PrimaryAxisLookAt:4,AllAxes:5;AlphaMode=Overlay:0,Transparency:1,TintMask:2,Opaque:3;AnalyticsCustomFieldKeys=CustomField01:0,CustomField02:1,CustomField03:2;AnalyticsEconomyAction=Default:0,Acquire:1,Spend:2;AnalyticsEconomyFlowType=Sink:0,Source:1;AnalyticsEconomyTransactionType=IAP:0,Shop:1,Gameplay:2,ContextualPurchase:3,TimedReward:4,Onboarding:5;AnalyticsLogLevel=Trace:0,Debug:1,Information:2,Warning:3,Error:4,Fatal:5;AnalyticsProgressionStatus=Default:0,Begin:1,Complete:2,Abandon:3,Fail:4;AnalyticsProgressionType=Custom:0,Start:1,Fail:2,Complete:3;AnimatedImageScaleType=Stretch:0,Tile:1,Fit:2,Crop:3;AnimationClipFromVideoStatus=Initializing:0,Pending:1,Processing:2,ErrorGeneric:4,Success:6,ErrorVideoTooLong:7,ErrorNoPersonDetected:8,ErrorVideoUnstable:9,Timeout:10,Cancelled:11,ErrorMultiplePeople:12,ErrorUploadingVideo:2001;AnimationNodeBlend2DInputMode=Cartesian:0,Polar:1;AnimationNodeBlendMode=Over:0,Add:1,Subtract:2;AnimationNodeInterruptible=Always:0,Finished:1,Trigger:2;AnimationNodePhaseSync=Synced:0,Unsynced:1;AnimationNodePlayMode=Loop:0,PingPong:1,OnceAndHold:2,OnceAndReset:3;AnimationNodeTransitionType=CrossFade:0,InertialBlend:1,DeadBlend:2;AnimationNodeTransitionWhen=Finished:0,BeforeFinished:1;AnimationNodeType=InvalidNode:0,AddNode:1,OverNode:2,Blend1DNode:3,Blend2DNode:4,ClipNode:5,GraphOutput:6,MaskNode:7,PrioritySelectNode:8,RandomSequenceNode:9,SelectNode:10,SequenceNode:11,SpeedNode:12,SubtractNode:13,OneShotNode:14,StateMachineNode:16;AnimationNodeWaitFor=Finished:0,Trigger:1;AnimationPriority=Idle:0,Movement:1,Action:2,Action2:3,Action3:4,Action4:5,Core:1000;AnimationValueNodeType=Invalid:0,Expression:1,FeatureMatching:2;AnimatorRetargetingMode=Default:0,Disabled:1,Enabled:2;AntiAliasing=Disabled:0,Enabled:1;AppLifecycleManagerState=Detached:0,Active:1,Inactive:2,Hidden:3;AppShellActionType=None:0,OpenApp:1,TapChatTab:2,TapConversationEntry:3,TapAvatarTab:4,ReadConversation:5,TapGamePageTab:6,TapHomePageTab:7,GamePageLoaded:8,HomePageLoaded:9,AvatarEditorPageLoaded:10,HomePageInteractive:11;AppShellFeature=None:0,Chat:1,AvatarEditor:2,GamePage:3,HomePage:4,More:5,Landing:6,WatchPage:7;AppUpdateStatus=Unknown:0,NotSupported:1,Failed:2,NotAvailable:3,Available:4,AvailableBoundChannel:5,AvailableBetaProgram:6;ApplyShadowMode=Shape:0,Text:1;ApplyStrokeMode=Contextual:0,Border:1;AspectType=FitWithinMaxSize:0,ScaleWithParentSize:1;AssetCreatorType=User:0,Group:1;AssetFetchStatus=Success:0,Failure:1,None:2,Loading:3,TimedOut:4;AssetRepresentation=FullLength:0,ShortPreview:1;AssetType=Image:1,TShirt:2,Audio:3,Mesh:4,Lua:5,Hat:8,Place:9,Model:10,Shirt:11,Pants:12,Decal:13,Head:17,Face:18,Gear:19,Badge:21,Animation:24,Torso:27,RightArm:28,LeftArm:29,LeftLeg:30,RightLeg:31,Package:32,GamePass:34,Plugin:38,MeshPart:40,HairAccessory:41,FaceAccessory:42,NeckAccessory:43,ShoulderAccessory:44,FrontAccessory:45,BackAccessory:46,WaistAccessory:47,ClimbAnimation:48,DeathAnimation:49,FallAnimation:50,IdleAnimation:51,JumpAnimation:52,RunAnimation:53,SwimAnimation:54,WalkAnimation:55,PoseAnimation:56,EarAccessory:57,EyeAccessory:58,EmoteAnimation:61,Video:62,TShirtAccessory:64,ShirtAccessory:65,PantsAccessory:66,JacketAccessory:67,SweaterAccessory:68,ShortsAccessory:69,LeftShoeAccessory:70,RightShoeAccessory:71,DressSkirtAccessory:72,FontFamily:73,EyebrowAccessory:76,EyelashAccessory:77,MoodAnimation:78,DynamicHead:79,FaceMakeup:88,LipMakeup:89,EyeMakeup:90,AvatarBackground:92,TextDocument:93,AnimatedImage:95;AssetTypeVerification=Default:1,ClientOnly:2,Always:3;AudioApiRollout=Disabled:0,Automatic:1,Enabled:2;AudioCaptureMode=;AudioChannelLayout=Mono:0,Stereo:1,Quad:2,Surround_5:3,Surround_5_1:4,Surround_7_1:5,Surround_7_1_4:6;AudioFilterType=Peak:0,LowShelf:1,HighShelf:2,Lowpass12dB:3,Lowpass24dB:4,Lowpass48dB:5,Highpass12dB:6,Highpass24dB:7,Highpass48dB:8,Bandpass:9,Notch:10,Lowpass6dB:11;AudioPositionType=Parent:0,Instance:1;AudioSampleFormat=Int16:0,Float32:1;AudioSimulationFidelity=None:0,Automatic:1;AudioSortType=Relevance:1,MostUsed:2,Trending:3,RecentlyCreated:4,ShortestToLongest:5,LongestToShortest:6;AudioSubType=Music:1,SoundEffect:2;AudioWindowSize=Small:0,Medium:1,Large:2;AuthorityMode=Server:0,Automatic:1;AutomaticSize=None:0,X:1,Y:2,XY:3;AvatarAssetType=TShirt:2,Hat:8,Shirt:11,Pants:12,Head:17,Face:18,Gear:19,Torso:27,RightArm:28,LeftArm:29,LeftLeg:30,RightLeg:31,HairAccessory:41,FaceAccessory:42,NeckAccessory:43,ShoulderAccessory:44,FrontAccessory:45,BackAccessory:46,WaistAccessory:47,ClimbAnimation:48,FallAnimation:50,IdleAnimation:51,JumpAnimation:52,RunAnimation:53,SwimAnimation:54,WalkAnimation:55,EmoteAnimation:61,TShirtAccessory:64,ShirtAccessory:65,PantsAccessory:66,JacketAccessory:67,SweaterAccessory:68,ShortsAccessory:69,LeftShoeAccessory:70,RightShoeAccessory:71,DressSkirtAccessory:72,EyebrowAccessory:76,EyelashAccessory:77,MoodAnimation:78,DynamicHead:79,FaceMakeup:88,LipMakeup:89,EyeMakeup:90,AvatarBackground:92;AvatarChatServiceFeature=None:0,UniverseAudio:1,UniverseVideo:2,PlaceAudio:4,PlaceVideo:8,UserAudioEligible:16,UserAudio:32,UserVideoEligible:64,UserVideo:128,UserBanned:256,UserVerifiedForVoice:512;AvatarContextMenuOption=Friend:0,Chat:1,Emote:2,InspectMenu:3;AvatarGenerationError=None:0,Unknown:1,DownloadFailed:2,Canceled:3,Offensive:4,Timeout:5,JobNotFound:6;AvatarItemType=Asset:1,Bundle:2;AvatarPromptResult=Success:1,PermissionDenied:2,Failed:3;AvatarSettingsAccessoryLimitMethod=Scale:0,Remove:1,PreviewScale:2,PreviewRemove:3;AvatarSettingsAccessoryMode=PlayerChoice:0,CustomLimit:1;AvatarSettingsAnimationClipsMode=PlayerChoice:0,CustomClips:1;AvatarSettingsAnimationPacksMode=PlayerChoice:0,StandardR15:1,StandardR6:2;AvatarSettingsAppearanceMode=PlayerChoice:0,CustomParts:1,CustomBody:2;AvatarSettingsBuildMode=PlayerChoice:0,CustomBuild:1;AvatarSettingsCharacterControllerMode=LegacyHumanoid:0,LuaCharacterController:1;AvatarSettingsClothingMode=PlayerChoice:0,CustomLimit:1;AvatarSettingsCollisionMode=Default:0,SingleCollider:1,Legacy:2;AvatarSettingsCustomAccessoryMode=PlayerChoice:0,CustomAccessories:1;AvatarSettingsCustomBodyType=AvatarReference:0,BundleId:1;AvatarSettingsCustomClothingMode=PlayerChoice:0,CustomClothing:1;AvatarSettingsHitAndTouchDetectionMode=UseParts:0,UseCollider:1;AvatarSettingsJumpMode=JumpHeight:0,JumpPower:1;AvatarSettingsLegacyCollisionMode=R6Colliders:0,InnerBoxColliders:1;AvatarSettingsScaleMode=PlayerChoice:0,CustomScale:1;AvatarThumbnailCustomizationType=Closeup:1,FullBody:2;AvatarUnificationMode=Default:0,Disabled:1,Enabled:2;Axis=X:0,Y:1,Z:2;BasicMeshPartShape=Capsule:5,Cone:6,RoundedBox:7;BenefitType=DeveloperProduct:0,AvatarAsset:1,AvatarBundle:2;BinType=Script:0,GameTool:1,Grab:2,Clone:3,Hammer:4;BodyPart=Head:0,Torso:1,LeftArm:2,RightArm:3,LeftLeg:4,RightLeg:5;BodyPartR15=Head:0,UpperTorso:1,LowerTorso:2,LeftFoot:3,LeftLowerLeg:4,LeftUpperLeg:5,RightFoot:6,RightLowerLeg:7,RightUpperLeg:8,LeftHand:9,LeftLowerArm:10,LeftUpperArm:11,RightHand:12,RightLowerArm:13,RightUpperArm:14,RootPart:15,Unknown:17;BorderMode=Outline:0,Middle:1,Inset:2;BorderStrokePosition=Outer:0,Center:1,Inner:2;BreakReason=Other:0,Error:1,SpecialBreakpoint:2,UserBreakpoint:3;BulkMoveMode=FireAllEvents:0,FireCFrameChanged:1;BundleType=BodyParts:1,Animations:2,Shoes:3,DynamicHead:4,DynamicHeadAvatar:5;Button=Dismount:8,Jump:32;ButtonStyle=Custom:0,RobloxButtonDefault:1,RobloxButton:2,RobloxRoundButton:3,RobloxRoundDefaultButton:4,RobloxRoundDropdownButton:5;CageType=Inner:0,Outer:1;CameraMode=Classic:0,LockFirstPerson:1;CameraPanMode=Classic:0,EdgeBump:1;CameraType=Fixed:0,Attach:1,Watch:2,Track:3,Follow:4,Custom:5,Scriptable:6,Orbital:7;CaptureGalleryPermission=ReadAndUpload:0;CaptureType=Screenshot:1,Video:2;CatalogCategoryFilter=None:1,Featured:2,Collectibles:3,CommunityCreations:4,Premium:5,Recommended:6;CatalogSortAggregation=Past12Hours:1,PastDay:2,Past3Days:3,PastWeek:4,PastMonth:5,AllTime:6;CatalogSortType=Relevance:1,PriceHighToLow:2,PriceLowToHigh:3,MostFavorited:5,RecentlyCreated:6,Bestselling:7;CellBlock=Solid:0,VerticalWedge:1,CornerWedge:2,InverseCornerWedge:3,HorizontalWedge:4;CellMaterial=Empty:0,Grass:1,Sand:2,Brick:3,Granite:4,Asphalt:5,Iron:6,Aluminum:7,Gold:8,WoodPlank:9,WoodLog:10,Gravel:11,CinderBlock:12,MossyStone:13,Cement:14,RedPlastic:15,BluePlastic:16,Water:17;CellOrientation=NegZ:0,X:1,Z:2,NegX:3;CenterDialogType=UnsolicitedDialog:1,PlayerInitiatedDialog:2,ModalDialog:3,QuitDialog:4;CharacterControlMode=Default:0,Legacy:1,NoCharacterController:2,LuaCharacterController:3;ChatCallbackType=OnCreatingChatWindow:1,OnClientSendingMessage:2,OnClientFormattingMessage:3,OnServerReceivingMessage:17;ChatColor=Blue:0,Green:1,Red:2,White:3;ChatMode=Menu:0,TextAndMenu:1;ChatPrivacyMode=AllUsers:0,NoOne:1,Friends:2;ChatRestrictionStatus=Unknown:0,NotRestricted:1,Restricted:2;ChatStyle=Classic:0,Bubble:1,ClassicAndBubble:2;ChatVersion=LegacyChatService:0,TextChatService:1;ClientAnimatorThrottlingMode=Default:0,Disabled:1,Enabled:2;CloseReason=Unknown:0,RobloxMaintenance:1,DeveloperShutdown:2,DeveloperUpdate:3,ServerEmpty:4,OutOfMemory:5,Moderation:6;CollisionFidelity=Default:0,Hull:1,Box:2,PreciseConvexDecomposition:3,Tunable:4;CommandPermission=Plugin:0,LocalUser:1;CompositeValueCurveType=ColorRGB:0,ColorHSV:1,NumberRange:2,Rect:3,UDim:4,UDim2:5,Vector2:6,Vector3:7;CompressionAlgorithm=Zstd:0;ComputerCameraMovementMode=Default:0,Classic:1,Follow:2,Orbital:3,CameraToggle:4;ComputerMovementMode=Default:0,KeyboardMouse:1,ClickToMove:2;ConfigSnapshotErrorState=None:0,LoadFailed:1;ConnectionError=OK:0,Unknown:1,ConnectErrors:2,AlreadyConnected:3,NoFreeIncomingConnections:4,ConnectionBanned:5,InvalidPassword:6,IncompatibleProtocolVersion:7,IPRecentlyConnected:8,OurSystemRequiresSecurity:9,SecurityKeyMismatch:10,DisconnectErrors:256,DisconnectBadhash:257,DisconnectSecurityKeyMismatch:258,DisconnectProtocolMismatch:259,DisconnectReceivePacketError:260,DisconnectReceivePacketStreamError:261,DisconnectSendPacketError:262,DisconnectIllegalTeleport:263,DisconnectDuplicatePlayer:264,DisconnectDuplicateTicket:265,DisconnectTimeout:266,DisconnectLuaKick:267,DisconnectOnRemoteSysStats:268,DisconnectHashTimeout:269,DisconnectCloudEditKick:270,DisconnectPlayerless:271,DisconnectNewSecurityKeyMismatch:272,DisconnectEvicted:273,DisconnectDevMaintenance:274,DisconnectRobloxMaintenance:275,DisconnectRejoin:276,DisconnectConnectionLost:277,DisconnectIdle:278,DisconnectRaknetErrors:279,DisconnectWrongVersion:280,DisconnectBySecurityPolicy:281,DisconnectBlockedIP:282,DisconnectClientFailure:284,DisconnectClientRequest:285,DisconnectPrivateServerKickout:286,DisconnectModeratedGame:287,ServerShutdown:288,ReplicatorTimeout:290,PlayerRemoved:291,DisconnectOutOfMemoryKeepPlayingLeave:292,DisconnectRomarkEndOfTest:293,DisconnectCollaboratorPermissionRevoked:294,DisconnectCollaboratorUnderage:295,NetworkInternal:296,NetworkSend:297,NetworkTimeout:298,NetworkMisbehavior:299,NetworkSecurity:300,ReplacementReady:301,ServerEmpty:302,PhantomFreeze:303,AndroidAnticheatKick:304,AndroidEmulatorKick:305,AndroidRootedKick:306,ScreentimeLockoutKick:307,DisconnectionNotification:308,DisconnectVerboselyModeratedGame:309,DisconnectCollaboratorNotAgeVerified:310,DisconnectCollaboratorTrustedConnectionsRequired:311,DisconnectCollaboratorOwnerActionRequired:312,DisconnectCollaboratorTooManyCollaborators:313,DisconnectCollaboratorUnknownError:314,DisconnectCollaboratorRequestedEviction:315,DisconnectCollaboratorTrustedConnectionsRequiredPC:316,DisconnectRemoteAttestationUnsupported:317,DisconnectRemoteAttestationGeneralFailure:318,DisconnectRemoteAttestationTimeout:319,DisconnectRemoteAttestationOSOutOfDate:320,DisconnectRemoteAttestationBootValidationFailure:321,PlacelaunchErrors:512,PlacelaunchDisabled:515,PlacelaunchError:516,PlacelaunchGameEnded:517,PlacelaunchGameFull:518,PlacelaunchUserLeft:522,PlacelaunchRestricted:523,PlacelaunchUnauthorized:524,PlacelaunchFlooded:525,PlacelaunchHashExpired:526,PlacelaunchHashException:527,PlacelaunchPartyCannotFit:528,PlacelaunchHttpError:529,PlacelaunchUserPrivacyUnauthorized:533,PlacelaunchVipOwnerNotPresent:541,PlacelaunchAgeVerificationRequired:542,PlacelaunchParentalApprovalRequired:543,PlacelaunchCoreGated:544,PlacelaunchCollaborationCoreGated:545,PlacelaunchCreatorBan:600,PlacelaunchDeviceBlock:601,PlacelaunchCustomMessage:610,PlacelaunchOtherError:611,TeleportErrors:768,TeleportFailure:769,TeleportGameNotFound:770,TeleportGameEnded:771,TeleportGameFull:772,TeleportUnauthorized:773,TeleportFlooded:774,TeleportIsTeleporting:775,TransportErrors:1024,DisconnectTransportIoError:1025,DisconnectTransportIoInternetError:1026,DisconnectTransportProtocolError:1027,DisconnectTransportNgtcp2Error:1028,DisconnectTransportQuicError:1029,DisconnectTransportRnaError:1030;ConnectionState=Connected:0,Disconnected:1;ContentSourceType=None:0,Uri:1,Object:2,Opaque:3;ContextActionPriority=Low:1000,Medium:2000,High:3000;ContextActionResult=Sink:0,Pass:1;ControlMode=Classic:0,MouseLockSwitch:1;CoreGuiType=PlayerList:0,Health:1,Backpack:2,Chat:3,All:4,EmotesMenu:5,SelfView:6,Captures:7,AvatarSwitcher:8,ExperienceShop:9;CreateAssetResult=Success:1,PermissionDenied:2,UploadFailed:3,Unknown:4;CreateContentResult=Success:1,PermissionDenied:2,UploadFailed:3,StorageLimitExceeded:4,Unknown:5;CreateOutfitFailure=InvalidName:1,OutfitLimitReached:2,Other:3;CreatorType=User:0,Group:1;CreatorTypeFilter=User:0,Group:1,All:2;CurrencyType=Default:0,Robux:1,Tix:2;CustomCameraMode=Default:0,Classic:1,Follow:2;DataModelChangeType=Add:0,Remove:1,Modify:2,AddPackage:3;DataModelExtractorFileType=PlaceFile:0,FirstSlice:1,NonFirstSlice:2;DataStoreRequestType=GetAsync:0,SetIncrementAsync:1,UpdateAsync:2,GetSortedAsync:3,SetIncrementSortedAsync:4,OnUpdate:5,ListAsync:6,GetVersionAsync:7,RemoveVersionAsync:8,StandardRead:9,StandardWrite:10,StandardList:11,StandardRemove:12,OrderedRead:13,OrderedWrite:14,OrderedList:15,OrderedRemove:16;DebugBreakModeType=Never:0,Always:1,Unhandled:2;DebuggerResumeType=StepInto:0,StepOut:1,StepOver:2,Resume:3;DevCameraOcclusionMode=Zoom:0,Invisicam:1;DevComputerCameraMovementMode=UserChoice:0,Classic:1,Follow:2,Orbital:3,CameraToggle:4;DevComputerMovementMode=UserChoice:0,KeyboardMouse:1,ClickToMove:2,Scriptable:3;DevTouchCameraMovementMode=UserChoice:0,Classic:1,Follow:2,Orbital:3;DevTouchMovementMode=UserChoice:0,Thumbstick:1,DPad:2,Thumbpad:3,ClickToMove:4,Scriptable:5,DynamicThumbstick:6;DeveloperMemoryTag=Internal:0,HttpCache:1,Instances:2,Signals:3,LuaHeap:4,Script:5,PhysicsCollision:6,BaseParts:7,GraphicsSolidModels:8,GraphicsMeshParts:10,GraphicsParticles:11,GraphicsParts:12,GraphicsSpatialHash:13,GraphicsTerrain:14,GraphicsTexture:15,GraphicsTextureCharacter:16,Sounds:17,StreamingSounds:18,TerrainVoxels:19,Gui:21,Animation:22,Navigation:23,GeometryCSG:24,GraphicsSlimModels:25;DeviceFeatureType=DeviceCapture:0,InExperienceFAE:1;DeviceForm=Console:0,Phone:1,Tablet:2,Desktop:3,VR:4;DeviceLevel=Low:0,Medium:1,High:2;DeviceSimulatorScalingMode=ScaleToPhysicalSize:0,ActualResolution:1,FitToWindow:2;DeviceType=Unknown:0,Desktop:1,Tablet:2,Phone:3,TV:4;DialogBehaviorType=SinglePlayer:0,MultiplePlayers:1;DialogPurpose=Quest:0,Help:1,Shop:2;DialogTone=Neutral:0,Friendly:1,Enemy:2;DigitsRigDescriptionSide=None:0,Left:1,Right:2;DiscountType=Uncategorized:0;DisplayScalingMode=Default:0,Legacy:1,Responsive:2;DisplaySize=Small:0,Medium:1,Large:2;DistanceAttenuationMode=Custom:0,InverseTapered:1,Linear:2,LinearSquared:3,Inverse:4;DomainType=EXPERIENCE:1,OAUTH:3;DominantAxis=Width:0,Height:1;DragDetectorDragStyle=TranslateLine:0,TranslatePlane:1,TranslatePlaneOrLine:2,TranslateLineOrPlane:3,TranslateViewPlane:4,RotateAxis:5,RotateTrackball:6,Scriptable:7,BestForDevice:8;DragDetectorPermissionPolicy=Nobody:0,Everybody:1,Scriptable:2;DragDetectorResponseStyle=Geometric:0,Physical:1,Custom:2;DraggingScrollBar=None:0,Horizontal:1,Vertical:2;EasingDirection=In:0,Out:1,InOut:2;EasingStyle=Linear:0,Sine:1,Back:2,Quad:3,Quart:4,Quint:5,Bounce:6,Elastic:7,Exponential:8,Circular:9,Cubic:10,Bezier:11,Spring:12;EditableStatus=Unknown:0,Allowed:1,Disallowed:2;ElasticBehavior=WhenScrollable:0,Always:1,Never:2;EmitterPositionType=Parent:0,Instance:1;EngagementLevel=Unknown:0,Inactive:1,Low:2,Medium:3,High:4;EngineFolder=Screenshots:0,Videos:1,Logs:2;EnviromentalPhysicsThrottle=DefaultAuto:0,Disabled:1,Always:2,Skip2:3,Skip4:4,Skip8:5,Skip16:6;ExperienceActivationStatus=Unknown:0,New:1,Active:2,Lapsed:3,Reactivated:4;ExperienceAuthScope=DefaultScope:0,CreatorAssetsCreate:1;ExperienceEventStatus=Active:0,Cancelled:1,Moderated:2,Unpublished:3,Unknown:4;ExperienceStateCaptureSelectionMode=Default:0,SafetyHighlightMode:1;ExperienceStateRecordingLoadMode=NewReplay:0,ContiguousSlice:1,NoncontiguousSlice:2;ExperienceStateRecordingLoadSourceType=S3Url:0,File:1;ExperienceStateRecordingPlaybackMode=Undefined:0,Stopped:1,Playing:2,Rewinding:3;ExplosionType=NoCraters:0,Craters:1;FACSDataLod=LOD0:0,LOD1:1,LODCount:2;FacialAgeEstimationResultType=Complete:0,Cancel:1,Error:2;FacialAnimationStreamingState=None:0,Audio:1,Video:2,Place:4,Server:8;FacsActionUnit=ChinRaiserUpperLip:0,ChinRaiser:1,FlatPucker:2,Funneler:3,LowerLipSuck:4,LipPresser:5,LipsTogether:6,MouthLeft:7,MouthRight:8,Pucker:9,UpperLipSuck:10,LeftCheekPuff:11,LeftDimpler:12,LeftLipCornerDown:13,LeftLowerLipDepressor:14,LeftLipCornerPuller:15,LeftLipStretcher:16,LeftUpperLipRaiser:17,RightCheekPuff:18,RightDimpler:19,RightLipCornerDown:20,RightLowerLipDepressor:21,RightLipCornerPuller:22,RightLipStretcher:23,RightUpperLipRaiser:24,JawDrop:25,JawLeft:26,JawRight:27,Corrugator:28,LeftBrowLowerer:29,LeftOuterBrowRaiser:30,LeftNoseWrinkler:31,LeftInnerBrowRaiser:32,RightBrowLowerer:33,RightOuterBrowRaiser:34,RightInnerBrowRaiser:35,RightNoseWrinkler:36,EyesLookDown:37,EyesLookLeft:38,EyesLookUp:39,EyesLookRight:40,LeftCheekRaiser:41,LeftEyeUpperLidRaiser:42,LeftEyeClosed:43,RightCheekRaiser:44,RightEyeUpperLidRaiser:45,RightEyeClosed:46,TongueDown:47,TongueOut:48,TongueUp:49;FeatureChannelEncoding=Float32:0,Float16:1;FeatureMatchingSource=Input:0,Continuity:1,Ignore:2;FeatureNormalization=None:0,StandardScore:1,UnitL2:2;FeatureRestrictionAbuseVector=ExperienceChat:0,Communication:1;FeatureSelectionMode=Nearest:0,WeightedRandom:1;FeedbackType=Feedback:0,PlayerSupport:1;FieldOfViewMode=Vertical:0,Diagonal:1,MaxAxis:2;FillDirection=Horizontal:0,Vertical:1;FilterResult=Accepted:0,Rejected:1;FilterType=Exclude:0,Include:1;FinishRecordingOperation=Cancel:0,Commit:1,Append:2;FluidFidelity=Automatic:0,UseCollisionGeometry:1,UsePreciseGeometry:2;FluidForces=Default:0,Experimental:1;Font=Legacy:0,Arial:1,ArialBold:2,SourceSans:3,SourceSansBold:4,SourceSansLight:5,SourceSansItalic:6,Bodoni:7,Garamond:8,Cartoon:9,Code:10,Highway:11,SciFi:12,Arcade:13,Fantasy:14,Antique:15,SourceSansSemibold:16,Gotham:17,GothamMedium:18,GothamBold:19,GothamBlack:20,AmaticSC:21,Bangers:22,Creepster:23,DenkOne:24,Fondamento:25,FredokaOne:26,GrenzeGotisch:27,IndieFlower:28,JosefinSans:29,Jura:30,Kalam:31,LuckiestGuy:32,Merriweather:33,Michroma:34,Nunito:35,Oswald:36,PatrickHand:37,PermanentMarker:38,Roboto:39,RobotoCondensed:40,RobotoMono:41,Sarpanch:42,SpecialElite:43,TitilliumWeb:44,Ubuntu:45,BuilderSans:46,BuilderSansMedium:47,BuilderSansBold:48,BuilderSansExtraBold:49,Arimo:50,ArimoBold:51,Unknown:100;FontSize=Size8:0,Size9:1,Size10:2,Size11:3,Size12:4,Size14:5,Size18:6,Size24:7,Size36:8,Size48:9,Size28:10,Size32:11,Size42:12,Size60:13,Size96:14;FontStyle=Normal:0,Italic:1;FontWeight=Thin:100,ExtraLight:200,Light:300,Regular:400,Medium:500,SemiBold:600,Bold:700,ExtraBold:800,Heavy:900;ForceLimitMode=Magnitude:0,PerAxis:1;FormFactor=Symmetric:0,Brick:1,Plate:2,Custom:3;FrameStyle=Custom:0,ChatBlue:1,RobloxSquare:2,RobloxRound:3,ChatGreen:4,ChatRed:5,DropShadow:6;FramerateManagerMode=Automatic:0,On:1,Off:2;FriendRequestEvent=Issue:0,Revoke:1,Accept:2,Deny:3;FriendStatus=Unknown:0,NotFriend:1,Friend:2,FriendRequestSent:3,FriendRequestReceived:4;FriendsCallingEndReason=None:0,LocalHangup:1,RemoteHangup:2,Missed:3,Declined:4,Failed:5,Canceled:6,NoReason:7;FriendsCallingParticipantErrors=None:0,Unknown:1,ConnectionFailed:2,PublishFailed:3,PermissionDenied:4;FriendsCallingParticipantLeaveReason=None:0,Hangup:1,Declined:2,Missed:3,Removed:4,Failed:5,TimedOut:6;FriendsCallingParticipantStatus=Invited:0,Ringing:1,Joined:2,Declined:3,Left:4,Removed:5,Ineligible:6,TimedOut:7,Muted:8;FriendsCallingPhase=Idle:0,Ringing:1,Active:2,Ended:3;FrustumStreamingMode=Default:0,Enabled:1,Disabled:2,Automatic:3;FunctionalTestResult=Passed:0,Warning:1,Error:2;GameAvatarType=R6:0,R15:1,PlayerChoice:2;GamepadType=Unknown:0,PS4:1,PS5:2,XboxOne:3;GearGenreSetting=AllGenres:0,MatchingGenreOnly:1;GearType=MeleeWeapons:0,RangedWeapons:1,Explosives:2,PowerUps:3,NavigationEnhancers:4,MusicalInstruments:5,SocialItems:6,BuildingTools:7,Transport:8;GenerateMomentTextResult=Success:0,Pending:1,Failed:2,Filtered:3;Genre=All:0,TownAndCity:1,Fantasy:2,SciFi:3,Ninja:4,Scary:5,Pirate:6,Adventure:7,Sports:8,Funny:9,WildWest:10,War:11,SkatePark:12,Tutorial:13;GradientTileMode=Clamp:0,Repeat:1,Mirror:2;GradientType=Linear:0,Radial:1,Conical:2,Elliptical:3;GraphicsMode=Automatic:1,Direct3D11:2,OpenGL:4,Metal:5,Vulkan:6,NoGraphics:9;GraphicsOptimizationMode=Performance:0,Balanced:1,Quality:2;GroupMembershipStatus=None:0,Joined:1,JoinRequestPending:2,AlreadyMember:3;GuiState=Idle:0,Hover:1,Press:2,NonInteractable:3;GuiType=Core:0,Custom:1,PlayerNameplates:2,CustomBillboards:3,CoreBillboards:4;HandlesStyle=Resize:0,Movement:1;HapticEffectType=Custom:0,UIHover:1,UIClick:2,UINotification:3,GameplayExplosion:4,GameplayCollision:5;HashAlgorithm=Blake2b:0,Blake3:1,Md5:2,Sha1:3,Sha256:4;HighlightDepthMode=AlwaysOnTop:0,Occluded:1;HorizontalAlignment=Center:0,Left:1,Right:2;HttpCachePolicy=None:0,Full:1,DataOnly:2,Default:3,InternalRedirectRefresh:4;HttpCompression=None:0,Gzip:1;HttpContentType=ApplicationJson:0,ApplicationXml:1,ApplicationUrlEncoded:2,TextPlain:3,TextXml:4;HttpError=OK:0,InvalidUrl:1,DnsResolve:2,ConnectFail:3,OutOfMemory:4,TimedOut:5,TooManyRedirects:6,InvalidRedirect:7,NetFail:8,Aborted:9,SslConnectFail:10,SslVerificationFail:11,Unknown:12,ConnectionClosed:13,ServerProtocolError:14,CreatorEnvironmentsNotSupportedByService:15,InactivityTimeout:16,TooManyOutstandingRequests:17,InvalidRangeResponse:18;HttpRequestType=Default:0,MarketplaceService:2,Players:7,Chat:15,Avatar:16,Analytics:23,Localization:25;HumanoidCollisionType=OuterBox:0,InnerBox:1;HumanoidDisplayDistanceType=Viewer:0,Subject:1,None:2;HumanoidHealthDisplayType=DisplayWhenDamaged:0,AlwaysOn:1,AlwaysOff:2;HumanoidRigType=R6:0,R15:1;HumanoidStateType=FallingDown:0,Ragdoll:1,GettingUp:2,Jumping:3,Swimming:4,Freefall:5,Flying:6,Landed:7,Running:8,RunningNoPhysics:10,StrafingNoPhysics:11,Climbing:12,Seated:13,PlatformStanding:14,Dead:15,Physics:16,None:18;IKCollisionsMode=NoCollisions:0,OtherMechanismsAnchored:1,IncludeContactedMechanisms:2;IKControlConstraintSupport=Default:0,Disabled:1,Enabled:2;IKControlType=Transform:0,Position:1,Rotation:2,LookAt:3;IXPLoadingStatus=None:0,Pending:1,Initialized:2,ErrorInvalidUser:3,ErrorConnection:4,ErrorJsonParse:5,ErrorTimedOut:6;ImageAlphaType=Default:1,LockCanvasAlpha:2,LockCanvasColor:3;ImageCombineType=BlendSourceOver:1,Overwrite:2,Add:3,Multiply:4,AlphaBlend:5,NormalMapBlend:6,Subtract:7;InOut=Edge:0,Inset:1,Center:2;InfoType=Asset:0,Product:1,GamePass:2,Subscription:3,Bundle:4;InitialDockState=Top:0,Bottom:1,Left:2,Right:3,Float:4;InputActionType=Bool:0,Direction1D:1,Direction2D:2,Direction3D:3,ViewportPosition:4;InputBindingType=Automatic:0,Scriptable:1;InputSink=None:0,Activate:1,All:100;InputType=NoInput:0,Constant:12,Sin:13;InstanceFileSyncStatus=NotSynced:0,Errored:1,SyncedAsRoot:2,SyncedAsDescendant:3,AncestorErrored:4;IntentReplicability=;IntermediateMeshGenerationResult=HighQualityMesh:0;InternalVideoUsage=Default:0,WatchPage:1,HomeCarousel:2,FeatureTileAd:3;InterpolationThrottlingMode=Default:0,Disabled:1,Enabled:2;InviteState=Placed:0,Accepted:1,Declined:2,Missed:3;ItemLineAlignment=Automatic:0,Start:1,Center:2,End:3,Stretch:4;JoinSource=CreatedItemAttribution:1;JointCreationMode=All:0,Surface:1,None:2;KeyCode=None:0,Backspace:8,Tab:9,Clear:12,Return:13,Pause:19,Escape:27,Space:32,QuotedDouble:34,Hash:35,Dollar:36,Percent:37,Ampersand:38,Quote:39,LeftParenthesis:40,RightParenthesis:41,Asterisk:42,Plus:43,Comma:44,Minus:45,Period:46,Slash:47,Zero:48,One:49,Two:50,Three:51,Four:52,Five:53,Six:54,Seven:55,Eight:56,Nine:57,Colon:58,Semicolon:59,LessThan:60,Equals:61,GreaterThan:62,Question:63,At:64,LeftBracket:91,BackSlash:92,RightBracket:93,Caret:94,Underscore:95,Backquote:96,A:97,B:98,C:99,D:100,E:101,F:102,G:103,H:104,I:105,J:106,K:107,L:108,M:109,N:110,O:111,P:112,Q:113,R:114,S:115,T:116,U:117,V:118,W:119,X:120,Y:121,Z:122,LeftCurly:123,Pipe:124,RightCurly:125,Tilde:126,Delete:127,World0:160,World1:161,World2:162,World3:163,World4:164,World5:165,World6:166,World7:167,World8:168,World9:169,World10:170,World11:171,World12:172,World13:173,World14:174,World15:175,World16:176,World17:177,World18:178,World19:179,World20:180,World21:181,World22:182,World23:183,World24:184,World25:185,World26:186,World27:187,World28:188,World29:189,World30:190,World31:191,World32:192,World33:193,World34:194,World35:195,World36:196,World37:197,World38:198,World39:199,World40:200,World41:201,World42:202,World43:203,World44:204,World45:205,World46:206,World47:207,World48:208,World49:209,World50:210,World51:211,World52:212,World53:213,World54:214,World55:215,World56:216,World57:217,World58:218,World59:219,World60:220,World61:221,World62:222,World63:223,World64:224,World65:225,World66:226,World67:227,World68:228,World69:229,World70:230,World71:231,World72:232,World73:233,World74:234,World75:235,World76:236,World77:237,World78:238,World79:239,World80:240,World81:241,World82:242,World83:243,World84:244,World85:245,World86:246,World87:247,World88:248,World89:249,World90:250,World91:251,World92:252,World93:253,World94:254,World95:255,KeypadZero:256,KeypadOne:257,KeypadTwo:258,KeypadThree:259,KeypadFour:260,KeypadFive:261,KeypadSix:262,KeypadSeven:263,KeypadEight:264,KeypadNine:265,KeypadPeriod:266,KeypadDivide:267,KeypadMultiply:268,KeypadMinus:269,KeypadPlus:270,KeypadEnter:271,KeypadEquals:272,Up:273,Down:274,Right:275,Left:276,Insert:277,Home:278,End:279,PageUp:280,PageDown:281,F1:282,F2:283,F3:284,F4:285,F5:286,F6:287,F7:288,F8:289,F9:290,F10:291,F11:292,F12:293,F13:294,F14:295,F15:296,NumLock:300,CapsLock:301,ScrollLock:302,RightShift:303,LeftShift:304,RightControl:305,LeftControl:306,RightAlt:307,LeftAlt:308,RightMeta:309,LeftMeta:310,LeftSuper:311,RightSuper:312,Mode:313,Compose:314,Help:315,Print:316,SysReq:317,Break:318,Menu:319,Power:320,Euro:321,Undo:322,ButtonX:1000,ButtonY:1001,ButtonA:1002,ButtonB:1003,ButtonR1:1004,ButtonL1:1005,ButtonR2:1006,ButtonL2:1007,ButtonR3:1008,ButtonL3:1009,ButtonStart:1010,ButtonSelect:1011,DPadLeft:1012,DPadRight:1013,DPadUp:1014,DPadDown:1015,Thumbstick1:1016,Thumbstick2:1017,Thumbstick1Up:1018,Thumbstick1Down:1019,Thumbstick1Left:1020,Thumbstick1Right:1021,Thumbstick2Up:1022,Thumbstick2Down:1023,Thumbstick2Left:1024,Thumbstick2Right:1025,MouseLeftButton:1026,MouseRightButton:1027,MouseMiddleButton:1028,MouseBackButton:1029,MouseNoButton:1030,MouseX:1031,MouseY:1032,MousePosition:1033,TouchPosition:1034,MouseWheel:1035,TrackpadPan:1040,TrackpadPinch:1045,MouseDelta:1048,TouchDelta:1049,TouchPinch:1050,ButtonCenter:1051,ButtonBack:1052,ButtonUp:1053,ButtonDown:1054,ButtonLeft:1055,ButtonRight:1056;KeyCodeStringFormat=Default:0,Abbreviated:1;KeyInterpolationMode=Constant:0,Linear:1,Cubic:2;KeywordFilterType=Include:0,Exclude:1;KnownWindow=Main:0;LeftRight=Left:0,Center:1,Right:2;LightingStyle=Realistic:0,Soft:1;Limb=Head:0,Torso:1,LeftArm:2,RightArm:3,LeftLeg:4,RightLeg:5,Unknown:6;LineJoinMode=Round:0,Bevel:1,Miter:2;ListenerLocation=Default:0,None:1,Character:2,Camera:3;ListenerPositionType=Parent:0,Instance:1;ListenerType=Camera:0,CFrame:1,ObjectPosition:2,ObjectCFrame:3;LoadCharacterLayeredClothing=Default:0,Disabled:1,Enabled:2;LoadDynamicHeads=Default:0,Disabled:1,Enabled:2;LocationType=Character:0,Camera:1,ObjectPosition:2;LuauTypeCheckMode=Default:0,NoCheck:1,Nonstrict:2,Strict:3;MakeupType=Face:0,Lip:1,Eye:2;MarketplaceBulkPurchasePromptStatus=Completed:1,Aborted:2,Error:3;MarketplaceItemPurchaseStatus=Success:1,SystemError:2,AlreadyOwned:3,InsufficientRobux:4,QuantityLimitExceeded:5,QuotaExceeded:6,NotForSale:7,NotAvailableForPurchaser:8,PriceMismatch:9,SoldOut:10,PurchaserIsSeller:11,InsufficientMembership:12,PlaceInvalid:13;MarketplaceProductType=AvatarAsset:1,AvatarBundle:2;MatchmakingType=Default:1,XboxOnly:2,PlayStationOnly:3;Material=Plastic:256,SmoothPlastic:272,Neon:288,Wood:512,WoodPlanks:528,Marble:784,Basalt:788,Slate:800,CrackedLava:804,Concrete:816,Limestone:820,Granite:832,Pavement:836,Brick:848,Pebble:864,Cobblestone:880,Rock:896,Sandstone:912,CorrodedMetal:1040,DiamondPlate:1056,Foil:1072,Metal:1088,Grass:1280,LeafyGrass:1284,Sand:1296,Fabric:1312,Snow:1328,Mud:1344,Ground:1360,Asphalt:1376,Salt:1392,Ice:1536,Glacier:1552,Glass:1568,ForceField:1584,Air:1792,Water:2048,Cardboard:2304,Carpet:2305,CeramicTiles:2306,ClayRoofTiles:2307,RoofShingles:2308,Leather:2309,Plaster:2310,Rubber:2311;MaterialPattern=Regular:0,Organic:1;MembershipType=None:0,BuildersClub:1,TurboBuildersClub:2,OutrageousBuildersClub:3,Premium:4;MeshAttribute=Vertex:0,Normal:1,Color:2,UV:3,Face:4;MeshPartDetailLevel=DistanceBased:0,Level00:1,Level01:2,Level02:3,Level03:4,Level04:5,Level05:6,Level06:7,Level07:8,Level08:9,Level09:10;MeshPartHeadsAndAccessories=Default:0,Disabled:1,Enabled:2;MeshType=Head:0,Torso:1,Wedge:2,Sphere:3,Cylinder:4,FileMesh:5,Brick:6,Prism:7,Pyramid:8,ParallelRamp:9,RightAngleRamp:10,CornerWedge:11;MessageType=MessageOutput:0,MessageInfo:1,MessageWarning:2,MessageError:3;MetadataFieldType=UInt8:0,UInt16:1,UInt32:2,Float32:3,Int32:4,Int64:5,UInt64:6,Float64:7,Buffer:8,Vector3:9,CFrame:10,ContentId:11,TagMask32:12,Vector2:13;ModelLevelOfDetail=Automatic:0,StreamingMesh:1,Disabled:2,SLIM:4;ModelStreamingBehavior=Default:0,Legacy:1,Improved:2;ModelStreamingMode=Default:0,Atomic:1,Persistent:2,PersistentPerPlayer:3,Nonatomic:4;ModerationResultCategory=ViolationDetected:0,Borderline:1,NoViolationDetected:2;ModerationResultLabel=ChildExploitation:0,SuicideSelfInjuryAndHarmfulBehavior:1,ThreatsBullyingAndHarassment:2,TerrorismAndViolentExtremism:3,DiscriminationSlursAndHateSpeech:4,RealWorldSensitiveEvents:5,ViolentContentAndGore:6,RomanticAndSexualContent:7,IllegalAndRegulatedGoodsAndActivities:8,Profanity:9,Other:100;ModerationStatus=ReviewedApproved:1,ReviewedRejected:2,NotReviewed:3,NotApplicable:4,Invalid:5;ModifierKey=Shift:0,Ctrl:1,Alt:2,Meta:3;MouseBehavior=Default:0,LockCenter:1,LockCurrentPosition:2;MoveState=Stopped:0,Coasting:1,Pushing:2,Stopping:3,AirFree:4;MuteState=Unmuted:0,Muted:1;NameOcclusion=NoOcclusion:0,EnemyOcclusion:1,OccludeAll:2;NegateOperationHiddenHistory=None:0,NegatedUnion:1,NegatedIntersection:2;NetworkOwnership=Automatic:0,Manual:1,OnContact:2;NetworkStatus=Unknown:0,Connected:1,Disconnected:2;NoiseType=SimplexGabor:0;NormalId=Right:0,Top:1,Back:2,Left:3,Bottom:4,Front:5;NotificationButtonType=Primary:0,Secondary:1;OperationType=Null:0,Union:1,Subtraction:2,Intersection:3,Primitive:4;OrientationAlignmentMode=OneAttachment:0,TwoAttachment:1;OrthographicMode=Vertical:0,Horizontal:1,Diagonal:2,MaxAxis:3;OutfitSource=All:1,Created:2,Purchased:3;OutfitType=All:1,Avatar:2,DynamicHead:3,Shoes:4,Makeup:5;OverrideMouseIconBehavior=None:0,ForceShow:1,ForceHide:2;PackagePermission=None:0,NoAccess:1,Revoked:2,UseView:3,Edit:4,Own:5;PageMilestoneType=Interactive:0,SurfaceMounted:1,FunctionallyReady:2,SurfaceReady:3;PageType=AvatarEditor:0,Party:1,ExperienceDetail:2,AvatarMarketplace:3;PartType=Ball:0,Block:1,Cylinder:2,Wedge:3,CornerWedge:4,Capsule:5;ParticleEmitter2DEmissionMode=Point:0,BoundingBox:1;ParticleEmitterShape=Box:0,Sphere:1,Cylinder:2,Disc:3;ParticleEmitterShapeInOut=Outward:0,Inward:1,InAndOut:2;ParticleEmitterShapeStyle=Volume:0,Surface:1;ParticleFlipbookLayout=None:0,Grid2x2:1,Grid4x4:2,Grid8x8:3,Custom:4;ParticleFlipbookMode=Loop:0,OneShot:1,PingPong:2,Random:3;ParticleFlipbookTextureCompatible=NotCompatible:0,Compatible:1,Unknown:2;ParticleOrientation=FacingCamera:0,FacingCameraWorldUp:1,VelocityParallel:2,VelocityPerpendicular:3;PathStatus=Success:0,ClosestNoPath:1,ClosestOutOfRange:2,FailStartNotEmpty:3,FailFinishNotEmpty:4,NoPath:5;PathWaypointAction=Walk:0,Jump:1,Custom:2;PathfindingUseImprovedSearch=Default:0,Disabled:1,Enabled:2;PeoplePageLayout=Card:0,List:1;PerformanceOverlayMode=Overdraw:0,Transparent:1,Decals:2,Lights:3;PhysicsSimulationRate=Fixed240Hz:0,Fixed120Hz:1,Fixed60Hz:2;PhysicsSteppingMethod=Default:0,Fixed:1,Adaptive:2;PinExperienceStatus=Success:0,Failure:1,AlreadyExists:2;PioneerSource=Roblox:0,DaveyBazooka:1,Oof:2,RobloxPioneerTest:3;Platform=Windows:0,OSX:1,IOS:2,Android:3,XBoxOne:4,PS4:5,PS3:6,XBox360:7,WiiU:8,NX:9,Ouya:10,AndroidTV:11,Chromecast:12,Linux:13,SteamOS:14,WebOS:15,DOS:16,BeOS:17,UWP:18,PS5:19,MetaOS:20,Web:21,None:22;PlaybackState=Begin:0,Delayed:1,Playing:2,Paused:3,Completed:4,Cancelled:5;PlayerActions=CharacterForward:0,CharacterBackward:1,CharacterLeft:2,CharacterRight:3,CharacterJump:4;PlayerCharacterDestroyBehavior=Default:0,Disabled:1,Enabled:2;PlayerChatType=All:0,Team:1,Whisper:2;PlayerDataErrorState=LoadFailed:0,FlushFailed:1,ReleaseFailed:2,None:3;PlayerDataLoadFailureBehavior=Failure:0,FallbackToDefault:1,Kick:2;PlayerDeviceTrustDecision=Accept:0,Reject:1;PlayerDeviceTrustLevel=Pending:0,Unknown:1,None:2,Standard:3,Full:4;PlayerExitReason=Unknown:0,PlatformKick:1,CreatorKick:2;PlayerPlatformActivationStatus=Unknown:0,New:1,Active:2,Lapsed:3,Reactivated:4;PlayerPlatformSpenderStatus=Unknown:0,Active:1,OtherPayer:2;PoseEasingDirection=In:0,Out:1,InOut:2;PoseEasingStyle=Linear:0,Constant:1,Elastic:2,Cubic:3,Bounce:4,CubicV2:5;PositionAlignmentMode=OneAttachment:0,TwoAttachment:1;PredictionMode=Automatic:0,On:1,Off:2;PredictionStatus=Authoritative:0,Predicted:1,None:2;PredictiveStreamingMode=Default:0,Enabled:1,Disabled:2;PreferredInput=KeyboardAndMouse:0,Gamepad:1,Touch:2,MicroGamepad:3;PreferredTextSize=Medium:1,Large:2,Larger:3,Largest:4;PrefetchDownloadStatus=NotStarted:0,InProgress:1,Completed:2,Failed:3;PrimitiveType=Null:0,Ball:1,Cylinder:2,Block:3,Wedge:4,CornerWedge:5;PrivilegeType=Banned:0,Visitor:10,Member:128,Admin:240,Owner:255;ProductLocationRestriction=AvatarShop:0,AllowedGames:1,AllGames:2;ProductPurchaseChannel=InExperience:1,ExperienceDetailsPage:2,AdReward:3,CommerceProduct:4;ProductPurchaseDecision=NotProcessedYet:0,PurchaseGranted:1;ProjectionType=Perspective:0,Orthographic:1;PromptCreateAssetResult=Success:1,PermissionDenied:2,Timeout:3,UploadFailed:4,NoUserInput:5,UnknownFailure:6,UGCValidationFailed:7,ModeratedName:8,PurchaseFailure:9,TokenInvalid:10;PromptCreateAvatarResult=Success:1,PermissionDenied:2,Timeout:3,UploadFailed:4,NoUserInput:5,InvalidHumanoidDescription:6,UGCValidationFailed:7,ModeratedName:8,MaxOutfits:9,PurchaseFailure:10,UnknownFailure:11,TokenInvalid:12;PromptCreateOutfitResult=Success:1,PartialSuccess:2,CreationFailure:3,PermissionDenied:4,Timeout:5,NoUserInput:6,UnknownFailure:7,UGCValidationFailed:8;PromptCreatePlatformContentResult=Success:1,PermissionDenied:2,Timeout:3,UploadFailed:4,NoUserInput:5,UnknownFailure:6,UGCValidationFailed:7,ModeratedName:8,PurchaseFailure:9,TokenInvalid:10;PromptExperienceDetailsResult=PromptClosed:0,TeleportAttempted:1;PromptLinkSharingResult=Success:1,PlayerLeft:2,InvalidLaunchData:3;PromptPublishAssetResult=Success:1,PermissionDenied:2,Timeout:3,UploadFailed:4,NoUserInput:5,UnknownFailure:6;PropertyStatus=Ok:0,Warning:1,Error:2;ProximityPromptExclusivity=OnePerButton:0,OneGlobally:1,AlwaysShow:2;ProximityPromptInputType=Keyboard:0,Gamepad:1,Touch:2;ProximityPromptStyle=Default:0,Custom:1;PurchaseOption=TimedOption:1,Permanent:2;QualityLevel=Automatic:0,Level01:1,Level02:2,Level03:3,Level04:4,Level05:5,Level06:6,Level07:7,Level08:8,Level09:9,Level10:10,Level11:11,Level12:12,Level13:13,Level14:14,Level15:15,Level16:16,Level17:17,Level18:18,Level19:19,Level20:20,Level21:21;QueueDecision=Commit:0,Defer:1;R15CollisionType=OuterBox:0,InnerBox:1;RaycastFilterType=Exclude:0,Include:1;ReadCapturesFromGalleryResult=Success:0,NeedPermission:1;ReceiptDecision=NotProcessedYet:0,Processed:1;ReceiptType=DeveloperProduct:0,RobuxTransferSender:1,RobuxTransferReceiver:2;RecommendationActionType=AddReaction:0,RemoveReaction:1,Share:2,Report:3,Comment:4,Play:5,Purchase:6;RecommendationDepartureIntent=Neutral:0,Positive:1,Negative:2;RecommendationImpressionType=View:0,NotViewable:1;RecommendationItemContentType=Static:0,Dynamic:1,Interactive:2;RecommendationItemVisibility=Private:0,Public:1;RecommendationPreferenceTargetType=User:0,Universe:1,CustomTag:2;RecommendationPreferenceType=AddFollow:0,RemoveFollow:1,AddMute:2,RemoveMute:3;RejectCharacterDeletions=Default:0,Disabled:1,Enabled:2;RenderFidelity=Automatic:0,Precise:1,Performance:2;RenderPriority=First:0,Input:100,Camera:200,Character:300,Last:2000;RenderingCacheOptimizationMode=Default:0,Disabled:1,Enabled:2;RenderingTestComparisonMethod=psnr:0,diff:1;ReplicateInstanceDestroySetting=Default:0,Disabled:1,Enabled:2;ReplicationMode=Automatic:0,Low:1,Medium:2,High:3;ResamplerMode=Default:0,Pixelated:1;ReservedHighlightId=Standard:0,Active:131072,Hover:262144,Selection:524288,NegatedPart:1048576;ReturnKeyType=Default:0,Done:1,Go:2,Next:3,Search:4,Send:5;ReverbType=NoReverb:0,GenericReverb:1,PaddedCell:2,Room:3,Bathroom:4,LivingRoom:5,StoneRoom:6,Auditorium:7,ConcertHall:8,Cave:9,Arena:10,Hangar:11,CarpettedHallway:12,Hallway:13,StoneCorridor:14,Alley:15,Forest:16,City:17,Mountains:18,Quarry:19,Plain:20,ParkingLot:21,SewerPipe:22,UnderWater:23;ReviewableContentState=Pending:0,Completed:1,Failed:2;RibbonTool=Select:0,Scale:1,Rotate:2,Move:3,Transform:4,ColorPicker:5,MaterialPicker:6,Group:7,Ungroup:8,None:9,PivotEditor:10;RigLabel=Invalid:0,Root:2,LeftHip:3,LeftKnee:4,LeftAnkle:5,RightHip:7,RightKnee:8,RightAnkle:9,Waist:11,LeftShoulder:12,LeftElbow:13,LeftWrist:14,RightShoulder:16,RightElbow:17,RightWrist:18,Neck:20,Spine:23,Chest:24,HeadBase:25,LeftClavicle:26,RightClavicle:27,LeftToeBase:28,RightToeBase:29,Thumb1:30,Thumb2:31,Thumb3:32,Index1:33,Index2:34,Index3:35,Middle1:36,Middle2:37,Middle3:38,Ring1:39,Ring2:40,Ring3:41,Pinky1:42,Pinky2:43,Pinky3:44;RobuxTransferEligibility=Unknown:0,Eligible:1,SenderNotEligible:2,ReceiverNotEligible:3;RollOffMode=Inverse:0,Linear:1,LinearSquare:2,InverseTapered:3;RolloutState=Default:0,Disabled:1,Enabled:2;RotationOrder=XYZ:0,XZY:1,YZX:2,YXZ:3,ZXY:4,ZYX:5;RotationType=MovementRelative:0,CameraRelative:1;RsvpStatus=None:0,Going:1,NotGoing:2;RtlTextSupport=Default:0,Disabled:1,Enabled:2;RunContext=Legacy:0,Server:1,Client:2,Plugin:3;RunState=Stopped:0,Running:1,Paused:2;RuntimeUndoBehavior=Aggregate:0,Snapshot:1,Hybrid:2;SafeAreaCompatibility=None:0,FullscreenExtension:1;SalesTypeFilter=All:1,Collectibles:2,Premium:3,TimedOptions:4;SandboxedInstanceMode=Default:0,Experimental:1;SaveAvatarThumbnailCustomizationFailure=BadThumbnailType:1,BadYRotDeg:2,BadFieldOfViewDeg:3,BadDistanceScale:4,Other:5,Throttled:6;SaveFilter=SaveWorld:0,SaveGame:1,SaveAll:2;SavedQualitySetting=Automatic:0,QualityLevel1:1,QualityLevel2:2,QualityLevel3:3,QualityLevel4:4,QualityLevel5:5,QualityLevel6:6,QualityLevel7:7,QualityLevel8:8,QualityLevel9:9,QualityLevel10:10;ScaleType=Stretch:0,Slice:1,Tile:2,Fit:3,Crop:4;ScopeCheckResult=ConsentAccepted:0,InvalidScopes:1,Timeout:2,NoUserInput:3,BackendError:4,UnexpectedError:5,InvalidArgument:6,ConsentDenied:7;ScreenInsets=None:0,DeviceSafeInsets:1,CoreUISafeInsets:2,TopbarSafeInsets:3;ScreenOrientation=LandscapeLeft:0,LandscapeRight:1,LandscapeSensor:2,Portrait:3,Sensor:4;ScreenshotCaptureResult=Success:0,OtherError:1,NoDeviceSupport:2,NoSpaceOnDevice:3;ScriptStoppedReason=Breakpoint:0,Exception:1,Pause:2,Step:3,Entry:4;ScriptVariableScope=Local:0,Upvalue:1,Global:2;ScrollBarInset=None:0,ScrollBar:1,Always:2;ScrollState=Idle:0,Scrolling:1;ScrollingDirection=X:1,Y:2,XY:4;SecurityCapability=RunClientScript:0,RunServerScript:1,AccessOutsideWrite:2,AssetRequire:3,LoadString:4,ScriptGlobals:5,CreateInstances:6,Basic:7,Audio:8,DataStore:9,Network:10,Physics:11,UI:12,CSG:13,Chat:14,Animation:15,Avatar:16,Input:17,Environment:18,RemoteEvent:19,LegacySound:20,Players:21,CapabilityControl:22,Plugin:23,LocalUser:24,WritePlayer:25,RobloxScript:26,RobloxEngine:27,Unassigned:28,InternalTest:29,PluginOrOpenCloud:30,Assistant:31,RemoteCommand:32,AssetRead:33,AssetManagement:34,DynamicGeneration:35,PlatformAvatarEditing:36,AssetCreateUpdate:37,Capture:38,SensitiveInput:39,Monetization:40,LoadOwnedAsset:41,Social:42,ServerCommunication:43,Logging:44,PromptExternalPurchase:45,Groups:46,Teleport:47,Consequences:48,Material:49,AvatarBehavior:50,AvatarAppearance:51,LoadUnownedAsset:52;SelectionBehavior=Escape:0,Stop:1;SelectionRenderMode=Outlines:0,BoundingBoxes:1,Both:2;SelfViewPosition=LastPosition:0,TopLeft:1,TopRight:2,BottomLeft:3,BottomRight:4;SensorMode=Floor:0,Ladder:1,ClassicFloor:2,ClassicLadder:3;SensorUpdateType=OnRead:0,Manual:1;SerializationFormat=Binary:0,Json:1,Luau:2;ShowAdResult=ShowCompleted:1,AdNotReady:2,AdAlreadyShowing:3,InternalError:4,ShowInterrupted:5,InsufficientMemory:6;SignalBehavior=Default:0,Immediate:1,Deferred:2,AncestryDeferred:3;SimulationMode=Default:0,Enabled:1,Disabled:2;SizeConstraint=RelativeXY:0,RelativeXX:1,RelativeYY:2;SlimTintMode=None:0,LevelOfDetail:1,Meshes:2,MeshResourcePtr:3,ContentId:4,DataModelState:5,TranscoderStatus:6;SlimTranscoderStatus=Unknown:0,Transcoding:1,Succeeded:2,Failed:3;SlimViewContext=Player:0,Editor:1,ImGui:2;SolverConvergenceMetricType=IterationBased:0,AlgorithmAgnostic:1;SolverConvergenceVisualizationMode=Disabled:0,PerIsland:1,PerEdge:2;SortDirection=Ascending:0,Descending:1;SortOrder=Name:0,Custom:1,LayoutOrder:2;SpecialKey=Insert:0,Home:1,End:2,PageUp:3,PageDown:4,ChatHotkey:5;StartCorner=TopLeft:0,TopRight:1,BottomLeft:2,BottomRight:3;StateObjectFieldType=Boolean:0,CFrame:1,Color3:2,Float:3,Instance:4,Random:5,Vector2:6,Vector3:7,INVALID:8;StateReferenceFrame=CurrentState:0,PreviousState:1,LastObservedState:2;Status=Poison:0,Confusion:1;StepFrequency=Hz60:0,Hz30:1,Hz15:2,Hz10:3,Hz5:4,Hz1:5;StreamOutBehavior=Default:0,LowMemory:1,Opportunistic:2;StreamingIntegrityMode=Default:0,Disabled:1,MinimumRadiusPause:2,PauseOutsideLoadedArea:3;StreamingPauseMode=Default:0,Disabled:1,ClientPhysicsPause:2;StrokeSizingMode=FixedSize:0,ScaledSize:1;StudioAction=Undo:0,Redo:1,SelectAll:2,DeleteSelected:3,DuplicateSelection:4,ClearSelection:5,ZoomExtents:6,Copy:61,Cut:62,Paste:63;StudioCaptureScreenshotFormat=RGBA8:0,PNG:1;StudioCloseMode=None:0,CloseStudio:1,CloseDoc:2,LogOut:3;StudioDataModelType=Edit:0,PlayClient:1,PlayServer:2,Standalone:3,None:4;StudioPlaceUpdateFailureReason=Other:0,TeamCreateConflict:1;Style=AlternatingSupports:0,BridgeStyleSupports:1,NoSupports:2;SubscriptionExpirationReason=ProductInactive:0,ProductDeleted:1,SubscriberCancelled:2,SubscriberRefunded:3,Lapsed:4;SubscriptionPaymentStatus=Paid:0,Refunded:1;SubscriptionPeriod=Month:0;SubscriptionState=NeverSubscribed:0,SubscribedWillRenew:1,SubscribedWillNotRenew:2,SubscribedRenewalPaymentPending:3,Expired:4;SurfaceConstraint=None:0,Hinge:1,SteppingMotor:2,Motor:3;SurfaceGuiShape=Flat:0,CurvedHorizontally:1;SurfaceGuiSizingMode=FixedSize:0,PixelsPerStud:1;SurfaceType=Smooth:0,Glue:1,Weld:2,Studs:3,Inlet:4,Universal:5,Hinge:6,Motor:7,SteppingMotor:8,SmoothNoOutlines:10;SwipeDirection=Right:0,Left:1,Up:2,Down:3,None:4;SystemThemeValue=error:0,light:1,dark:2,systemLight:3,systemDark:4;TableMajorAxis=RowMajor:0,ColumnMajor:1;Technology=Legacy:0,Voxel:1,Compatibility:2,ShadowMap:3,Future:4,Unified:5;TelemetryBackend=UNSPECIFIED:0,EventIngest:1,Points:2,Teletune:3,EphemeralCounter:4,EphemeralStat:5,Counter:6,Stat:7;TelemetryStandardizedField=AddDatacenterId:0,AddPlaceId:1,AddUniverseId:2,AddPlaceInstanceId:3,AddPlaySessionId:4,AddCurrentContextName:5,AddOsInfo:6,AddArchitectureInfo:7,AddCpuInfo:8,AddMemoryInfo:9,AddSessionInfo:10;TeleportMethod=TeleportToSpawnByName:0,TeleportToPlaceInstance:1,TeleportToPrivateServer:2,TeleportPartyAsync:3,TeleportToVIPServer:4,TeleportToInstanceBack:5,TeleportUnknown:6,Teleport:7,TeleportSwitchServer:8;TeleportResult=Success:0,Failure:1,GameNotFound:2,GameEnded:3,GameFull:4,Unauthorized:5,Flooded:6,IsTeleporting:7;TeleportState=RequestedFromServer:0,Started:1,WaitingForServer:2,Failed:3,InProgress:4;TeleportType=ToPlace:0,ToInstance:1,ToReservedServer:2,ToVIPServer:3,ToInstanceBack:4;TerrainAcquisitionMethod=None:0,Legacy:1,Template:2,Generate:3,Import:4,Convert:5,EditAddTool:6,EditSeaLevelTool:7,EditReplaceTool:8,RegionFillTool:9,RegionPasteTool:10,Other:11;TerrainFace=Top:0,Side:1,Bottom:2;TerrainLiquidMergeOperation=None:0,Source:1,Union:2,Difference:3,Intersect:4;TerrainSolidMergeOperation=None:0,Paint:1,Source:2,Union:3,Dig:4,Difference:5,Intersect:6,Cut:7,Place:8;TestCaseStatus=Pass:0,Fail:1,TimedOut:2,Skipped:3;TestRunStatus=Pass:0,Fail:1,NoTests:2,Skipped:3;TextChannelDisplayMode=AllTextChannels:0,DefaultTextChannels:1;TextChatMessageStatus=Unknown:1,Success:2,Sending:3,TextFilterFailed:4,Floodchecked:5,InvalidPrivacySettings:6,InvalidTextChannelPermissions:7,MessageTooLong:8,ModerationTimeout:9;TextDirection=Auto:0,LeftToRight:1,RightToLeft:2;TextFilterContext=PublicChat:1,PrivateChat:2;TextInputType=Default:0,NoSuggestions:1,Number:2,Email:3,Phone:4,Password:5,PasswordShown:6,Username:7,OneTimePassword:8,NewPassword:9,NewPasswordShown:10;TextTruncate=None:0,AtEnd:1,SplitWord:2;TextXAlignment=Left:0,Right:1,Center:2;TextYAlignment=Top:0,Center:1,Bottom:2;TextureMode=Stretch:0,Wrap:1,Static:2;TextureQueryType=NonHumanoid:0,NonHumanoidOrphaned:1,Humanoid:2,HumanoidOrphaned:3;ThreadPoolConfig=Auto:0,Threads1:1,Threads2:2,Threads3:3,Threads4:4,Threads8:8,Threads16:16,PerCore1:101,PerCore2:102,PerCore3:103,PerCore4:104;ThrottlingPriority=Default:0,ElevatedOnServer:1,Extreme:2;ThumbnailSize=Size48x48:0,Size180x180:1,Size420x420:2,Size60x60:3,Size100x100:4,Size150x150:5,Size352x352:6;ThumbnailType=HeadShot:0,AvatarBust:1,AvatarThumbnail:2;TickCountSampleMethod=Fast:0,Benchmark:1,Precise:2;TitleBarControlsPosition=Unknown:0,Left:1,Right:2;TitleBarMode=Native:0,Custom:1;TonemapperPreset=Default:0,Retro:1;TopBottom=Top:0,Center:1,Bottom:2;TouchCameraMovementMode=Default:0,Classic:1,Follow:2,Orbital:3;TouchMovementMode=Default:0,Thumbstick:1,DPad:2,Thumbpad:3,ClickToMove:4,DynamicThumbstick:5;TrackerError=Ok:0,NoService:1,InitFailed:2,NoVideo:3,VideoError:4,VideoNoPermission:5,VideoUnsupported:6,NoAudio:7,AudioError:8,AudioNoPermission:9,UnsupportedDevice:10;TrackerExtrapolationFlagMode=ForceDisabled:0,ExtrapolateFacsAndPose:1,ExtrapolateFacsOnly:2,Auto:3;TrackerFaceTrackingStatus=FaceTrackingSuccess:0,FaceTrackingNoFaceFound:1,FaceTrackingUnknown:2,FaceTrackingLost:3,FaceTrackingHasTrackingError:4,FaceTrackingIsOccluded:5,FaceTrackingUninitialized:6;TrackerLodFlagMode=ForceFalse:0,ForceTrue:1,Auto:2;TrackerLodValueMode=Force0:0,Force1:1,Auto:2;TrackerMode=None:0,Audio:1,Video:2,AudioVideo:3;TrackerPromptEvent=LODCameraRecommendDisable:0;TrackerType=None:0,Face:1,UpperBody:2;TriStateBoolean=Unknown:0,True:1,False:2;TweenStatus=Canceled:0,Completed:1;UIBlurStrength=Light:0,Medium:1,Heavy:2;UICaptureMode=All:0,None:1;UIDragDetectorBoundingBehavior=Automatic:0,EntireObject:1,HitPoint:2;UIDragDetectorDragRelativity=Absolute:0,Relative:1;UIDragDetectorDragSpace=Parent:0,LayerCollector:1,Reference:2;UIDragDetectorDragStyle=TranslatePlane:0,TranslateLine:1,Rotate:2,Scriptable:3;UIDragDetectorResponseStyle=Offset:0,Scale:1,CustomOffset:2,CustomScale:3;UIDragSpeedAxisMapping=XY:0,XX:1,YY:2;UIFlexAlignment=None:0,Fill:1,SpaceAround:2,SpaceBetween:3,SpaceEvenly:4;UIFlexMode=None:0,Grow:1,Shrink:2,Fill:3,Custom:4;UiMessageType=UiMessageError:0,UiMessageInfo:1;UpdateState=UpdateNotAvailable:0,UpdateAvailable:1,UpdateInProgress:2,UpdateReady:3,UpdateFailed:4;UploadCaptureResult=Success:0,NeedPermission:1,CaptureModerated:2,CaptureNotInGallery:3,IneligibleCapture:4,UploadQuotaReached:5,UploadPending:6,UploadFailed:7;UsageContext=Default:0,Preview:1;UserAcquisitionSource=Unknown:0,PendingAttribution:1,HomeRecommendation:2,ContinueToPlay:3,Curation:4,Friends:5,Search:6,Teleport:7,Ads:8,HomeOther:9,Other:10;UserCFrame=Head:0,LeftHand:1,RightHand:2,Floor:3;UserIdMode=Invalid:0,Global:1,Domain:2;UserInputState=Begin:0,Change:1,End:2,Cancel:3,None:4;UserInputType=MouseButton1:0,MouseButton2:1,MouseButton3:2,MouseWheel:3,MouseMovement:4,Touch:7,Keyboard:8,Focus:9,Accelerometer:10,Gyro:11,Gamepad1:12,Gamepad2:13,Gamepad3:14,Gamepad4:15,Gamepad5:16,Gamepad6:17,Gamepad7:18,Gamepad8:19,TextInput:20,InputMethod:21,None:22;UserNewReturningStatus=Unknown:0,New:1,Returning:2;UserReturnStatus=Unknown:0,New:1,Returning:2;VRComfortSetting=Comfort:0,Normal:1,Expert:2,Custom:3;VRControllerModelMode=Disabled:0,Transparent:1;VRDeviceType=Unknown:0,OculusRift:1,HTCVive:2,ValveIndex:3,OculusQuest:4;VRLaserPointerMode=Disabled:0,Pointer:1,DualPointer:2;VRPresentationMode=Stereo:0,Flat:1;VRSafetyBubbleMode=NoOne:0,OnlyFriends:1,Anyone:2;VRScaling=World:0,Off:1;VRSessionState=Undefined:0,Idle:1,Visible:2,Focused:3,Stopping:4;VRTouchpad=Left:0,Right:1;VRTouchpadMode=Touch:0,VirtualThumbstick:1,ABXY:2;VelocityConstraintMode=Line:0,Plane:1,Vector:2;VerifiedLevel=Low:0,High:1;VerticalAlignment=Center:0,Top:1,Bottom:2;VerticalScrollBarPosition=Right:0,Left:1;VibrationMotor=Large:0,Small:1,LeftTrigger:2,RightTrigger:3,LeftHand:4,RightHand:5;VideoCaptureResult=Success:0,OtherError:1,ScreenSizeChanged:2,TimeLimitReached:3;VideoCaptureStartedResult=Success:0,OtherError:1,CapturingAlready:2,NoDeviceSupport:3,NoSpaceOnDevice:4;VideoDeviceCaptureQuality=Default:0,Low:1,Medium:2,High:3;VideoError=Ok:0,Eof:1,EAgain:2,BadParameter:3,AllocFailed:4,CodecInitFailed:5,CodecCloseFailed:6,DecodeFailed:7,ParsingFailed:8,Unsupported:9,Generic:10,DownloadFailed:11,StreamNotFound:12,EncodeFailed:13,CreateFailed:14,NoPermission:15,NoService:16,ReleaseFailed:17,Unknown:18;VideoSampleSize=Small:0,Medium:1,Large:2,Full:3;ViewMode=None:0,GeometryComplexity:1,Transparent:2,Decal:3;VirtualCursorMode=Default:0,Disabled:1,Enabled:2;VirtualInputMode=None:0,Recording:1,Playing:2;VoiceChatDistanceAttenuationType=Inverse:0,Legacy:1;VoiceChatState=Idle:0,Joining:1,JoiningRetry:2,Joined:3,Leaving:4,Ended:5,Failed:6;VoiceClientLeaveReasons=Unknown:0,ClientNetworkDisconnected:1,PlayerLeft:2,ClientShutdown:3,PublishFailed:4,RejoinReceived:5,VoiceReboot:6,ImguiDebugLeave:7,LuaInitiated:8;VoiceControlPath=Publish:0,Subscribe:1,Join:2;VoiceRccReconnectReason=Unknown:0,Migration:1,CloseRoom:2,FAEUpdate:3,BlockListChanged:4;VolumetricAudio=Disabled:0,Automatic:1,Enabled:2;WaterDirection=NegX:0,X:1,NegY:2,Y:3,NegZ:4,Z:5;WaterForce=None:0,Small:1,Medium:2,Strong:3,Max:4;WebSocketState=Connecting:0,Open:1,Closing:2,Closed:3;WebStreamClientState=Connecting:0,Open:1,Error:2,Closed:3;WebStreamClientType=SSE:0,RawStream:1,WebSocket:2;WeldConstraintPreserve=All:0,None:1,Touching:2;WhenUserFirstPlayed=Unknown:0,Days0To30:1,Days31To90:2,Days91To180:3,Days181To365:4,Days366Plus:5;WhisperChatPrivacyMode=AllUsers:0,NoOne:1;WindSoundProfile=Turbulence:0,Whistle:1,Foliage:2;WindowState=Normal:0,Minimized:1,Maximized:2;WrapLayerAutoSkin=Disabled:0,EnabledPreserve:1,EnabledOverride:2;WrapLayerDebugMode=None:0,BoundCage:1,LayerCage:2,BoundCageAndLinks:3,Reference:4,Rbf:5,OuterCage:6,ReferenceMeshAfterMorph:7,HSROuterDetail:8,HSROuter:9,HSRInner:10,HSRInnerReverse:11,LayerCageFittedToBase:12,LayerCageFittedToPrev:13,PreWrapDeformerOuterCage:14,SkinningTransfer:15;WrapTargetDebugMode=None:0,TargetCageOriginal:1,TargetCageCompressed:2,TargetCageInterface:3,TargetLayerCageOriginal:4,TargetLayerCageCompressed:5,TargetLayerInterface:6,Rbf:7,OuterCageDetail:8,PreWrapDeformerCage:9;ZIndexBehavior=Global:0,Sibling:1
]==]
local LUNR_ENUM_VALUES = {}
local LUNR_ENUM_ORDER = {}
for en, body in LUNR_ENUM_RAW:gmatch(\\"([^=;]+)=([^;]*)\\") do
    local t, order = {}, {}
    for pair in body:gmatch(\\"[^,]+\\") do
        local n, v = pair:match(\\"^(.-):(%-?%d+)%s*$\\")
        if n then t[n] = tonumber(v); order[#order + 1] = n end
    end
    LUNR_ENUM_VALUES[en] = t
    LUNR_ENUM_ORDER[en] = order
end
-- <<< LUNR_ENUM_VALUES_END
local ENUM_LISTS = {}
    local function list(names) local t = {}; for n in tostring(names):gmatch(\\"%S+\\") do t[#t + 1] = n end; return t end
    ENUM_LISTS.KeyCode = list(\\"Unknown Backspace Tab Return Escape Space QuotedDouble Hash Dollar Percent Ampersand Quote LeftParenthesis RightParenthesis Asterisk Plus Comma Minus Period Slash Zero One Two Three Four Five Six Seven Eight Nine Colon Semicolon LessThan Equals GreaterThan Question At LeftBracket BackSlash RightBracket Caret Underscore Backquote A B C D E F G H I J K L M N O P Q R S T U V W X Y Z Delete F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 Insert Home End PageUp PageDown NumLock CapsLock ScrollLock RightShift LeftShift RightControl LeftControl RightAlt LeftAlt Up Down Left Right KeypadZero KeypadOne KeypadTwo KeypadThree KeypadFour KeypadFive KeypadSix KeypadSeven KeypadEight KeypadNine KeypadPeriod KeypadDivide KeypadMultiply KeypadMinus KeypadPlus KeypadEnter KeypadEquals\\")
    ENUM_LISTS.Font = list(\\"Legacy Arial ArialBold SourceSans SourceSansBold SourceSansLight SourceSansItalic SourceSansSemibold SciFi Cartoon Code HighwayGothic Gotham GothamSemibold GothamBold GothamBlack AmaticSC Bangers Creepster DenkOne Fondamento FredokaOne GrenzeGotisch IndieFlower JosefinSans Jura Kalam LuckiestGuy Merriweather Michroma Nunito Oswald PatrickHand PermanentMarker Roboto RobotoCondensed RobotoMono Sarpanch SpecialElite TitilliumWeb Ubuntu Unknown\\")
    ENUM_LISTS.Material = list(\\"Plastic SmoothPlastic Neon Wood WoodPlanks Marble Slate Concrete Granite Brick Pebble Cobblestone Rock Sandstone Sand Grass Ground Mud Snow Glacier Ice Glass Foil Metal DiamondPlate CorrodedMetal SolidWood LeafyGrass Salt Limestone Basalt CrackedLava Asphalt Pavement\\")
    ENUM_LISTS.ConnectionError = list(\\"OK Unknown ConnectErrors\\")
    ENUM_LISTS.AccessModifierType = list(\\"Read Write ReadWrite None\\")
    ENUM_LISTS.PartType = list(\\"Ball Block Cylinder Wedge CornerWedge\\")
    ENUM_LISTS.EasingStyle = list(\\"Linear Sine Back Bounce Elastic Exponential Circular Quad Quart Quint Cubic\\")
    ENUM_LISTS.EasingDirection = list(\\"In Out InOut\\")
    ENUM_LISTS.CameraType = list(\\"Fixed Attach Watch Track Follow Custom Scriptable Orbital\\")
    ENUM_LISTS.NormalId = list(\\"Top Bottom Front Back Right Left\\")
    ENUM_LISTS.Axis = list(\\"X Y Z\\")
    ENUM_LISTS.UserInputType = list(\\"MouseButton1 MouseButton2 MouseButton3 MouseWheel MouseMovement Touch Keyboard Focus None Gamepad1 Gamepad2 Gamepad3 Gamepad4 Gamepad5 Gamepad6 Gamepad7 Gamepad8 TextInput InputMethod Accelerometer Gyro\\")
    ENUM_LISTS.UserInputState = list(\\"Begin Change End Cancel None\\")
    ENUM_LISTS.RaycastFilterType = list(\\"Exclude Include Blacklist Whitelist\\")
    ENUM_LISTS.HighlightDepthMode = list(\\"AlwaysOnTop Occluded\\")
    ENUM_LISTS.ProximityPromptStyle = list(\\"Default Custom\\")
    ENUM_LISTS.FontWeight = list(\\"Thin ExtraLight Light Regular Medium SemiBold Bold ExtraBold Heavy\\")
    ENUM_LISTS.FontStyle = list(\\"Normal Italic\\")
    ENUM_LISTS.PathWaypointAction = list(\\"Walk Jump Custom\\")
    ENUM_LISTS.HumanoidStateType = list(\\"FallingDown Running RunningNoPhysics Climbing StrafingNoPhysics Ragdoll GettingUp Jumping Landed Flying Swimming Freefall Seated PlatformStanding Dead Physics None\\")
    ENUM_LISTS.HumanoidRigType = list(\\"R6 R15\\")
    ENUM_LISTS.AccessoryType = list(\\"Unknown Hat Hair Face Neck Shoulder Front Back Waist TShirt Shirt Pants Jacket Sweater Shorts LeftShoe RightShoe DressSkirt Eyebrow Eyelash\\")
    ENUM_LISTS.MouseBehavior = list(\\"Default LockCenter LockCurrentPosition\\")
    ENUM_LISTS.CompressionAlgorithm = list(\\"LZ4 Zstd\\")
    ENUM_LISTS.MembershipType = list(\\"None BuildersClub TurboBuildersClub OutrageousBuildersClub Premium\\")
    ENUM_LISTS.CreatorType = list(\\"User Group\\")
    ENUM_LISTS.TweenStatus = list(\\"Completed Cancelled\\")
    ENUM_LISTS.MessageType = list(\\"MessageOutput MessageWarning MessageError\\")
    ENUM_LISTS.TextXAlignment = list(\\"Left Right Center\\")
    ENUM_LISTS.TextYAlignment = list(\\"Top Center Bottom\\")
    ENUM_LISTS.HumanoidDisplayDistanceType = list(\\"Viewer Subject\\")
    ENUM_LISTS.ExplosionType = list(\\"NoCraters Craters\\")
    ENUM_LISTS.RunState = list(\\"Stopped Running Paused\\")
    ENUM_LISTS.PathStatus = list(\\"NoPath Success ClosestNoPath ClosestOutOfRange StartNotEmpty FinishNotEmpty\\")
    ENUM_LISTS.BorderMode = list(\\"Outline Middle Inset\\")
    ENUM_LISTS.HumanoidRigType = list(\\"R6 R15\\")
    ENUM_LISTS.AccessoryType = list(\\"Unknown Hat Hair Face Neck Shoulder Front Back Waist TShirt Shirt Pants Jacket Sweater Shorts LeftShoe RightShoe DressSkirt Eyebrow Eyelash\\")
    ENUM_LISTS.TextTruncate = list(\\"None AtEnd SplitWord\\")
    ENUM_LISTS.SizeConstraint = list(\\"RelativeXY RelativeXX RelativeYY\\")
    ENUM_LISTS.AutomaticSize = list(\\"None X Y XY\\")
    ENUM_LISTS.SortOrder = list(\\"Name LayoutOrder Custom\\")
    ENUM_LISTS.FillDirection = list(\\"Horizontal Vertical\\")
    ENUM_LISTS.HorizontalAlignment = list(\\"Left Center Right\\")
    ENUM_LISTS.VerticalAlignment = list(\\"Top Center Bottom\\")
    ENUM_LISTS.ScaleType = list(\\"Stretch Slice Tile Fit Crop\\")
    ENUM_LISTS.SurfaceType = list(\\"Smooth Glue Weld Studs Inlet Universal Hinge Motor Stepping SmoothNoOutlines\\")
    ENUM_LISTS.SecurityCapability = list(\\"Basic Plugin LocalScript ServerScript RobloxScript RobloxPlugin RobloxSecurity NotRobloxScript RunClientScript RunServerScript None\\")
    ENUM_LISTS.Interpolation = list(\\"Constant Linear Cubic\\")
    ENUM_LISTS.AnimationPriority = list(\\"Idle Movement Action Action2 Action3 Action4 Core\\")
    ENUM_LISTS.DevCameraOcclusionMode = list(\\"Zoom Invisicam\\")
    ENUM_LISTS.DevComputerCameraMovementMode = list(\\"UserChoice Classic Camera LockFirstPerson Follow\\")
    ENUM_LISTS.DevComputerMovementMode = list(\\"UserChoice KeyboardMouse ClickToMove Scriptable Classic\\")
    ENUM_LISTS.DevTouchCameraMovementMode = list(\\"UserChoice Classic Follow\\")
    ENUM_LISTS.DevTouchMovementMode = list(\\"UserChoice Thumbstick DynamicThumbstick Scriptable ClickToMove Classic\\")
    ENUM_LISTS.CameraMode = list(\\"Classic LockFirstPerson\\")
    ENUM_LISTS.StudioPlaceType = list(\\"Place StartPlace\\")
    ENUM_LISTS.TerrainAcquisitionMethod = list(\\"None Legacy Template Region\\")
    ENUM_LISTS.PartShape = list(\\"Ball Block Cylinder Wedge CornerWedge\\")
    ENUM_LISTS.TweenStatus = list(\\"Completed Cancelled\\")
    ENUM_LISTS.ApplyStrokeMode = list(\\"BorderContextual Contextual Transparent TransparentBorderContextual\\")
    ENUM_LISTS.EasingDirection = list(\\"In Out InOut\\")
    ENUM_LISTS.Players = list(\\"GetPlayers\\")
    ENUM_LISTS.AccessModifierType = list(\\"Allow Deny\\")
    ENUM_LISTS.ActionType = list(\\"Nothing Pause Lose Draw Win\\")
    ENUM_LISTS.ActuatorRelativeTo = list(\\"Attachment0 Attachment1 World\\")
    ENUM_LISTS.ActuatorType = list(\\"None Motor Servo\\")
    ENUM_LISTS.AdAvailabilityResult = list(\\"IsAvailable DeviceIneligible ExperienceIneligible InternalError NoFill PlayerIneligible PublisherIneligible\\")
    ENUM_LISTS.AdEventType = list(\\"RewardedAdLoaded RewardedAdGrant RewardedAdUnloaded VideoLoaded VideoRemoved UserCompletedVideo\\")
    ENUM_LISTS.AdFormat = list(\\"RewardedVideo\\")
    ENUM_LISTS.AdShape = list(\\"HorizontalRectangle\\")
    ENUM_LISTS.AdTeleportMethod = list(\\"Undefined PortalForward InGameMenuBackButton UIBackButton\\")
    ENUM_LISTS.AdUIEventType = list(\\"AdLabelClicked VolumeButtonClicked FullscreenButtonClicked PlayButtonClicked PauseButtonClicked CloseButtonClicked WhyThisAdClicked PlayEventTriggered PauseEventTriggered\\")
    ENUM_LISTS.AdUIType = list(\\"None Image Video\\")
    ENUM_LISTS.AdUnitStatus = list(\\"Inactive Active\\")
    ENUM_LISTS.AdornCullingMode = list(\\"Automatic Never\\")
    ENUM_LISTS.AdornShading = list(\\"Default Shaded XRay XRayShaded AlwaysOnTop\\")
    ENUM_LISTS.AlignType = list(\\"PrimaryAxisParallel PrimaryAxisPerpendicular PrimaryAxisLookAt AllAxes Parallel Perpendicular\\")
    ENUM_LISTS.AlphaMode = list(\\"Overlay Transparency TintMask Opaque\\")
    ENUM_LISTS.AnalyticsCustomFieldKeys = list(\\"CustomField01 CustomField02 CustomField03\\")
    ENUM_LISTS.AnalyticsEconomyAction = list(\\"Default Acquire Spend\\")
    ENUM_LISTS.AnalyticsEconomyFlowType = list(\\"Sink Source\\")
    ENUM_LISTS.AnalyticsEconomyTransactionType = list(\\"IAP Shop Gameplay ContextualPurchase TimedReward Onboarding\\")
    ENUM_LISTS.AnalyticsLogLevel = list(\\"Trace Debug Information Warning Error Fatal\\")
    ENUM_LISTS.ThumbnailType = list(\\"HeadShot AvatarBust AvatarThumbnail\\")
    ENUM_LISTS.ThumbnailSize = list(\\"Size48x48 Size60x60 Size100x100 Size150x150 Size180x180 Size352x352\\")
    ENUM_LISTS.ChatVersion = list(\\"LegacyChatService TextChatService\\")
    ENUM_LISTS.ChatMode = list(\\"Menu TextAndMenu\\")
    ENUM_LISTS.DialogStyle = list(\\"Roblox Classic\\")
    ENUM_LISTS.DominantAxis = list(\\"Width Height\\")
    ENUM_LISTS.RenderPriority = list(\\"First Input Camera Character Last\\")
    ENUM_LISTS.RollOffMode = list(\\"Inverse InverseTapered Linear LinearSquare\\")
    ENUM_LISTS.ReverbType = list(\\"NoReverb GenericReverb PaddedCell Room Bathroom LivingRoom StoneRoom Auditorium ConcertHall Cave Arena Hangar CarpetedHallway Hallway StoneCorridor Alley Forest City Mountains Quarry Plain ParkingLot Sewer UnderWater\\")
    ENUM_LISTS.VoiceChatState = list(\\"Idle Joining InGame Leaving\\")
    ENUM_LISTS.NameDisplayDistance = list(\\"Hidden Far Near\\")
    ENUM_LISTS.HealthDisplayDistance = list(\\"Hidden Far Near\\")
    ENUM_LISTS.TeleportType = list(\\"ToPlace ToInstance\\")
    ENUM_LISTS.PrivacyStatus = list(\\"All Friends NoOne\\")
    ENUM_LISTS.SavedQualitySetting = list(\\"Automatic QualityLevel1 QualityLevel2 QualityLevel3 QualityLevel4 QualityLevel5 QualityLevel6 QualityLevel7 QualityLevel8 QualityLevel9 QualityLevel10\\")
    ENUM_LISTS.ScrollingDirection = list(\\"X Y XY\\")
    ENUM_LISTS.StereoChannel = list(\\"Left Right Mix\\")
    ENUM_LISTS.PromptState = list(\\"Hidden Shown\\")
    ENUM_LISTS.ProximityPromptExclusivity = list(\\"OnePerButton OneGlobally AlwaysShow\\")
    ENUM_LISTS.ChatPrivacyMode = list(\\"AllUsers NoOne\\")
    ENUM_LISTS.ConnectionState = list(\\"Connected Disconnected\\")
    ENUM_LISTS.ContextActionResult = list(\\"Sink Pass\\")
    ENUM_LISTS.CoreGuiType = list(\\"PlayerList Health Backpack Chat All\\")
    ENUM_LISTS.CurrencyType = list(\\"Default Robux Tix\\")
    ENUM_LISTS.DevComputerCameraMode = list(\\"UserChoice Classic Follow\\")
    ENUM_LISTS.DevTouchCameraMode = list(\\"UserChoice Classic Follow\\")
    ENUM_LISTS.FriendStatus = list(\\"NotFriend Friend FriendRequestSent FriendRequestReceived\\")
    ENUM_LISTS.MouseIcon = list(\\"Default\\")
    ENUM_LISTS.BrushTool = list(\\"None Draw Paint Erase Pencil Fill Select Move Rotate Scale\\")
    ENUM_LISTS.SoundType = list(\\"NoSound Boost Echo Distortion PitchShift Chorus Reverb\\")
    ENUM_LISTS.DataStoreScope = list(\\"Global\\")
    ENUM_LISTS.DataStoreType = list(\\"Standard OrderedDataStore\\")
    ENUM_LISTS.AnalyticsProgressionStatus = list(\\"Default Begin Complete Abandon Fail\\")
    ENUM_LISTS.AnalyticsProgressionType = list(\\"Custom Start Fail Complete\\")
    ENUM_LISTS.AnimationClipFromVideoStatus = list(\\"Initializing Pending Processing ErrorGeneric Success ErrorVideoTooLong ErrorNoPersonDetected ErrorVideoUnstable Timeout Cancelled ErrorMultiplePeople ErrorUploadingVideo\\")
    ENUM_LISTS.AnimationNodeBlend2DInputMode = list(\\"Cartesian Polar\\")
    ENUM_LISTS.AnimationNodeInterruptible = list(\\"Always Finished Trigger\\")
    ENUM_LISTS.AnimationNodePlayMode = list(\\"Loop PingPong OnceAndHold OnceAndReset\\")
    ENUM_LISTS.AnimationNodeTransitionType = list(\\"CrossFade InertialBlend DeadBlend\\")
    ENUM_LISTS.AnimationNodeWaitFor = list(\\"Finished Trigger\\")
    ENUM_LISTS.AnimationPriority = list(\\"Core Idle Movement Action Action2 Action3 Action4\\")
    ENUM_LISTS.AnimatorRetargetingMode = list(\\"Default Disabled Enabled\\")
    ENUM_LISTS.AppLifecycleManagerState = list(\\"Detached Active Inactive Hidden\\")
    ENUM_LISTS.AppShellActionType = list(\\"None OpenApp TapChatTab TapConversationEntry TapAvatarTab ReadConversation TapGamePageTab TapHomePageTab GamePageLoaded HomePageLoaded AvatarEditorPageLoaded\\")
    ENUM_LISTS.AppShellFeature = list(\\"None Chat AvatarEditor GamePage HomePage More Landing\\")
    ENUM_LISTS.AppUpdateStatus = list(\\"Unknown NotSupported Failed NotAvailable Available AvailableBoundChannel AvailableBetaProgram\\")
    ENUM_LISTS.ApplyStrokeMode = list(\\"Contextual Border\\")
    ENUM_LISTS.AspectType = list(\\"FitWithinMaxSize ScaleWithParentSize\\")
    ENUM_LISTS.AssetCreatorType = list(\\"User Group\\")
    ENUM_LISTS.AssetFetchStatus = list(\\"Success Failure None Loading TimedOut\\")
    ENUM_LISTS.AssetType = list(\\"Image TShirt Audio Mesh Lua Hat Place Model Shirt Pants Decal Head Face Gear Badge Animation Torso RightArm LeftArm LeftLeg RightLeg Package GamePass Plugin MeshPart HairAccessory FaceAccessory NeckAccessory ShoulderAccessory FrontAccessory BackAccessory WaistAccessory ClimbAnimation DeathAnimation FallAnimation IdleAnimation JumpAnimation RunAnimation SwimAnimation WalkAnimation PoseAnimation EmoteAnimation Video TShirtAccessory ShirtAccessory PantsAccessory JacketAccessory SweaterAccessory ShortsAccessory LeftShoeAccessory RightShoeAccessory DressSkirtAccessory FontFamily EyebrowAccessory EyelashAccessory MoodAnimation DynamicHead FaceMakeup LipMakeup EyeMakeup EarAccessory EyeAccessory\\")
    ENUM_LISTS.AssetTypeVerification = list(\\"Default ClientOnly Always\\")
    ENUM_LISTS.AudioApiRollout = list(\\"Disabled Automatic Enabled\\")
    ENUM_LISTS.AudioChannelLayout = list(\\"Mono Stereo Quad Surround_5 Surround_5_1 Surround_7_1 Surround_7_1_4\\")
    ENUM_LISTS.AudioFilterType = list(\\"Peak LowShelf HighShelf Lowpass12dB Lowpass24dB Lowpass48dB Highpass12dB Highpass24dB Highpass48dB Bandpass Notch Lowpass6dB\\")
    ENUM_LISTS.AudioSimulationFidelity = list(\\"None Automatic\\")
    ENUM_LISTS.AudioSubType = list(\\"Music SoundEffect\\")
    ENUM_LISTS.AudioWindowSize = list(\\"Small Medium Large\\")
    ENUM_LISTS.AuthorityMode = list(\\"Server Automatic\\")
    ENUM_LISTS.AutomaticSize = list(\\"None X Y XY\\")
    ENUM_LISTS.AvatarAssetType = list(\\"TShirt Hat Shirt Pants Head Face Gear Torso RightArm LeftArm LeftLeg RightLeg HairAccessory FaceAccessory NeckAccessory ShoulderAccessory FrontAccessory BackAccessory WaistAccessory ClimbAnimation FallAnimation IdleAnimation JumpAnimation RunAnimation SwimAnimation WalkAnimation MoodAnimation EmoteAnimation TShirtAccessory ShirtAccessory PantsAccessory JacketAccessory SweaterAccessory ShortsAccessory LeftShoeAccessory RightShoeAccessory DressSkirtAccessory EyebrowAccessory EyelashAccessory DynamicHead FaceMakeup LipMakeup EyeMakeup\\")
    ENUM_LISTS.AvatarChatServiceFeature = list(\\"None UniverseAudio UniverseVideo PlaceAudio PlaceVideo UserAudioEligible UserAudio UserVideoEligible UserVideo UserBanned UserVerifiedForVoice\\")
    ENUM_LISTS.AvatarContextMenuOption = list(\\"Friend Chat Emote InspectMenu\\")
    ENUM_LISTS.AvatarGenerationError = list(\\"None Unknown DownloadFailed Canceled Offensive Timeout JobNotFound\\")
    ENUM_LISTS.AvatarItemType = list(\\"Asset Bundle\\")
    ENUM_LISTS.AvatarPromptResult = list(\\"Success PermissionDenied Failed\\")
    ENUM_LISTS.AvatarSettingsAccessoryLimitMethod = list(\\"Scale Remove PreviewScale PreviewRemove\\")
    ENUM_LISTS.AvatarSettingsAccessoryMode = list(\\"PlayerChoice CustomLimit\\")
    ENUM_LISTS.AvatarSettingsAnimationClipsMode = list(\\"PlayerChoice CustomClips\\")
    ENUM_LISTS.AvatarSettingsAnimationPacksMode = list(\\"PlayerChoice StandardR15 StandardR6\\")
    ENUM_LISTS.ZIndexBehavior = list(\\"Global Sibling\\")
    ENUM_LISTS.AudioCaptureMode = list(\\"\\")
    ENUM_LISTS.KeyInterpolationMode = list(\\"Constant Linear Cubic\\")
    ENUM_LISTS.BundleType = list(\\"Animations BodyParts CharacterMeshes Faces Heads LeftArms LeftLegs Packages RightArms RightLegs Torso DynamicHeads HairAccessories FaceAccessories NeckAccessories ShoulderAccessories FrontAccessories BackAccessories WaistAccessories AnimationPacks Emotes IdleAnimations\\")
    ENUM_LISTS.CatalogSortType = list(\\"Relevance PriceLowToHigh PriceHighToLow RecentlyUpdated\\")
    ENUM_LISTS.CatalogSortAggregation = list(\\"Default None\\")
    ENUM_LISTS.CatalogCategoryFilter = list(\\"All Accessories Clothing BodyParts Gear HairAccessories FaceAccessories NeckAccessories ShoulderAccessories FrontAccessories BackAccessories WaistAccessories\\")
    ENUM_LISTS.CatalogSalesTypeFilter = list(\\"All Collectibles Sales\\")
    ENUM_LISTS.KeyCode.Key = true
    local enum_cache = {}
    local ITEM = { __name = \\"EnumItem\\" }
    do
        for en, order in pairs(LUNR_ENUM_ORDER) do
            if #order > 0 then ENUM_LISTS[en] = order end
        end
    end
    local function enum_item(enum_name, item_name, value)
        local key = enum_name .. \\".\\" .. item_name
        local existing = enum_cache[key]
        if existing then return existing end
        local item = obj(ITEM, { Name = item_name, Value = value })
        rawset(item, \\"EnumType\\", nil)
        enum_cache[key] = item
        return item
    end
    local KEY_VALUES = { Unknown = 0, Backspace = 8, Tab = 9, Return = 13, Escape = 27, Space = 32, QuotedDouble = 34, Hash = 35, Dollar = 36, Percent = 37, Ampersand = 38, Quote = 39, LeftParenthesis = 40, RightParenthesis = 41, Asterisk = 42, Plus = 43, Comma = 44, Minus = 45, Period = 46, Slash = 47, Zero = 48, One = 49, Two = 50, Three = 51, Four = 52, Five = 53, Six = 54, Seven = 55, Eight = 56, Nine = 57, Colon = 58, Semicolon = 59, LessThan = 60, Equals = 61, GreaterThan = 62, Question = 63, At = 64, LeftBracket = 91, BackSlash = 92, RightBracket = 93, Caret = 94, Underscore = 95, Backquote = 96, Delete = 127, Insert = 260, Home = 261, End = 262, PageUp = 263, PageDown = 264, Up = 265, Down = 266, Left = 267, Right = 268, F1 = 282, F2 = 283, F3 = 284, F4 = 285, F5 = 286, F6 = 287, F7 = 288, F8 = 289, F9 = 290, F10 = 291, F11 = 292, F12 = 293, NumLock = 300, CapsLock = 301, ScrollLock = 302, RightShift = 303, LeftShift = 304, RightControl = 305, LeftControl = 306, RightAlt = 307, LeftAlt = 308 }
    for i = 1, 26 do KEY_VALUES[string.char(64 + i)] = 64 + i end
    for i = 0, 9 do KEY_VALUES[({\\"Zero\\",\\"One\\",\\"Two\\",\\"Three\\",\\"Four\\",\\"Five\\",\\"Six\\",\\"Seven\\",\\"Eight\\",\\"Nine\\"})[i + 1]] = 48 + i end
    local function make_enum(name, names)
        local def = { __dt = \\"Enum\\", __name = name, __items = {}, __by_name = {} }
        for i, item_name in ipairs(names) do
            local captured = LUNR_ENUM_VALUES[name] and LUNR_ENUM_VALUES[name][item_name]
            local value = captured or ((name == \\"KeyCode\\" and KEY_VALUES[item_name]) or (i - 1))
            local item = enum_item(name, item_name, value)
            rawset(item, \\"EnumType\\", def)
            def.__items[#def.__items + 1] = item
            def.__by_name[item_name] = item
        end
        setmetatable(def, {
            __index = function(_, k)
                if k == \\"GetEnumItems\\" then return function() return def.__items end end
                if k == \\"FromValue\\" then
                    return function(_, v)
                        for _, it in ipairs(def.__items) do
                            if it.Value == v then return it end
                        end
                        error(tostring(v) .. \\" is not a valid value for Enum.\\" .. name, 2)
                    end
                end
                if k == \\"FromName\\" then
                    return function(_, n) return def.__by_name[n] or error(tostring(n) .. \\" is not a valid name for Enum.\\" .. name, 2) end
                end
                if k == \\"Name\\" then return name end
                return def.__by_name[k]
            end,
            __tostring = function() return \\"Enum.\\" .. name end,
            __newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end,
        })
        return def
    end
    ITEM.__tostring = function(a)
        local parent = rawget(a, \\"EnumType\\")
        return \\"Enum.\\" .. (parent and parent.__name or \\"?\\") .. \\".\\" .. a.Name
    end
    ITEM.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    ITEM.__eq = function(a, b) return rawequal(a, b) end
    local enum_defs = {}
    local Enum = setmetatable({ __dt = \\"Enum\\" }, {
        __index = function(t, k)
            if type(k) ~= \\"string\\" then return nil end
            if k == \\"GetEnums\\" then
                return function()
                    local out = {}
                    for name in pairs(ENUM_LISTS) do
                        if not enum_defs[name] then enum_defs[name] = make_enum(name, ENUM_LISTS[name]) end
                        out[#out + 1] = enum_defs[name]
                    end
                    table.sort(out, function(a, b) return a.__name < b.__name end)
                    return out
                end
            end
            local cached = enum_defs[k]
            if cached then return cached end
            local names = ENUM_LISTS[k]
            if names == nil then return nil end
            local def = make_enum(k, names)
            enum_defs[k] = def
            return def
        end,
        __tostring = function() return \\"Enum\\" end,
        __newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end,
    })
    LUNR_FIDELITY.Enum = Enum
    -- RBXScriptSignal --------------------------------------------------------
    local SIG = { __name = \\"RBXScriptSignal\\" }
    local CONN = { __name = \\"RBXScriptConnection\\" }
    local function make_signal(name)
        local cbs = {}
        local sig = obj(SIG, { __name = name or \\"Signal\\" })
        local function connect(self, fn, once)
            if type(fn) ~= \\"function\\" then
                error(\\"bad argument #1 to 'Connect' (function expected)\\", 2)
            end
            local conn = obj(CONN, { Connected = true })
            local entry = { fn = fn, conn = conn, once = once == true }
            rawset(conn, \\"__entry\\", entry)
            cbs[#cbs + 1] = entry
            local sname = rawget(sig, \\"__name\\")
            if type(sname) == \\"string\\" and (sname:find(\\"%.Touched$\\") or sname:find(\\"%.TouchEnded$\\")) then
                LUNR_FIDELITY.__touch_wanted = true
            end
            rawset(conn, \\"Disconnect\\", function(s)
                s.Connected = false
                entry.dead = true
            end)
            return conn
        end
        sig.Connect = function(self, fn) return connect(self, fn, false) end
        sig.Once = function(self, fn) return connect(self, fn, true) end
        sig.Wait = function(self)
            if self == nil then error(\\"attempt to index a nil value\\", 2) end
            local got, args = false, nil
            local conn = connect(self, function(...)
                got = true
                args = { n = select(\\"#\\", ...), ... }
            end, false)
            local ticks = 0
            while not got and ticks < 1200 do
                ticks = ticks + 1
                local t = LUNR_FIDELITY.task
                if type(t) ~= \\"table\\" or type(t.wait) ~= \\"function\\" then break end
                t.wait(1 / 60)
            end
            if conn then
                conn.Connected = false
                local e = rawget(conn, \\"__entry\\")
                if e then e.dead = true end
            end
            if args then return table.unpack(args, 1, args.n) end
            return nil
        end
        sig._cbs = cbs
        sig._fire = function(self, ...)
            local snapshot = {}
            for i = 1, #cbs do snapshot[i] = cbs[i] end
            for _, e in ipairs(snapshot) do
                if not e.dead and e.enabled ~= false then
                    if e.once then e.dead = true; e.conn.Connected = false end
                    pcall(e.fn, ...)
                end
            end
        end
        return sig
    end
    CONN.__index = function(self, k)
        if k == \\"Connected\\" then return rawget(self, \\"Connected\\") end
        return nil
    end
    CONN.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
    CONN.__tostring = function() return \\"Connection\\" end
    LUNR_FIDELITY.Signal = make_signal
    -- task scheduler --------------------------------------------------------
    function LUNR_FIDELITY.make_task(advance)
        local queue = {}
        local by_thread = setmetatable({}, { __mode = \\"k\\" })
        local seq = 0
        local processing = false
        local clock = 0
        local function now() return clock end
        local function push(thread, at, mode)
            seq = seq + 1
            local rec = { thread = thread, at = at, mode = mode, seq = seq, started = clock }
            by_thread[thread] = rec
            queue[#queue + 1] = rec
            return thread
        end
        local function due(t)
            local out = {}
            for _, rec in ipairs(queue) do
                if not rec.dead and not rec.canceled and rec.at <= t then out[#out + 1] = rec end
            end
            table.sort(out, function(a, b)
                if a.at ~= b.at then return a.at < b.at end
                return a.seq < b.seq
            end)
            return out
        end
        local function run(t)
            for _, rec in ipairs(due(t)) do
                rec.dead = true
                if not rec.canceled then
                    local ok, err = coroutine.resume(rec.thread)
                    if not ok then
                        local ok2, described = pcall(tostring, err)
                        if ok2 then pcall(warn, \\"task error: \\" .. described) end
                    end
                end
            end
            local keep = {}
            for _, rec in ipairs(queue) do
                if not rec.dead then keep[#keep + 1] = rec end
            end
            queue = keep
        end
        local function step_advance(dt)
            clock = clock + dt
            if advance then pcall(advance, dt) end
            if LUNR_FIDELITY.step then pcall(LUNR_FIDELITY.step, dt) end
        end
        local T = {}
        T.spawn = function(fn, ...)
            if type(fn) ~= \\"function\\" then error(\\"invalid argument #1 to 'spawn' (function expected)\\", 2) end
            local co = coroutine.create(fn)
            local ok, err = coroutine.resume(co, ...)
            if not ok and err ~= nil then pcall(warn, tostring(err)) end
            return co
        end
        T.defer = function(fn, ...)
            if type(fn) ~= \\"function\\" then error(\\"invalid argument #1 to 'defer' (function expected)\\", 2) end
            local args = { ... }
            local co = coroutine.create(function() fn(table.unpack(args)) end)
            return push(co, now() + 1e-9, \\"defer\\")
        end
        T.delay = function(sec, fn, ...)
            if type(fn) ~= \\"function\\" then error(\\"invalid argument #2 to 'delay' (function expected)\\", 2) end
            local args = { ... }
            local co = coroutine.create(function() fn(table.unpack(args)) end)
            return push(co, now() + num(sec), \\"delay\\")
        end
        T.cancel = function(thread)
            local rec = by_thread[thread]
            if rec then rec.canceled = true end
            return nil
        end
        T.wait = function(sec)
            sec = sec == nil and (1 / 60) or num(sec)
            if sec <= 0 then sec = 1 / 60 end
            if coroutine.isyieldable and coroutine.isyieldable() then
                local co = coroutine.running()
                local started = now()
                push(co, now() + sec, \\"wait\\")
                coroutine.yield()
                return now() - started
            end
            step_advance(sec)
            if not processing then
                processing = true
                run(now())
                processing = false
            end
            return sec
        end
        T.synchronize = T.wait
        T.desynchronize = function() end
        return T
    end
-- â”€â”€ Payload instance layer â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
-- Replaces the display-only instance proxies with objects that behave like
-- real Roblox instances: parent/child trees, defaults, signals, attributes
-- and a small physics step.  The dumper's registry keys and call log are
-- preserved, so reconstructed output is unaffected.
function LUNR_FIDELITY.install_payload(eR)
    if type(eR) ~= \\"table\\" or rawget(eR, \\"__payload_ready\\") then return eR end
    rawset(eR, \\"__payload_ready\\", true)

    local E = eR.Enum
    local V3, V2, CF, C3 = eR.Vector3, eR.Vector2, eR.CFrame, eR.Color3
    local U2, UD, BC = eR.UDim2, eR.UDim, eR.BrickColor
    local Signal = LUNR_FIDELITY.Signal
    local enum = function(name, item)
        local e = E and E[name]
        if e then return e[item] end
        return nil
    end
    local function is_inst(v)
        if type(v) ~= \\"table\\" then return false end
        if rawget(v, \\"__instance\\") then return true end
        return rawget(v, \\"__type\\") == \\"Instance\\"
    end
    local function is_data(v, kind)
        return type(v) == \\"table\\" and rawget(v, \\"__dt\\") == kind
    end
    local function copy_list(t)
        local out = {}
        for i = 1, #(t or {}) do out[i] = t[i] end
        return out
    end

    -- â”€â”€ property defaults â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    local PROP_CACHE = {}
-- every property name any known class exposes; used to reject bogus writes
local LUNR_ALL_PROP_KEYS = {}
local LUNR_PROP_EXTRA = [[
CameraSubject CameraType FieldOfView Focus ViewportSize HeadLocked HeadScale DiagonalFieldOfView
WalkSpeed JumpPower JumpHeight MaxHealth DisplayName NameDisplayDistance HealthDisplayDistance
MoveDirection SeatPart Sit PlatformStand AutoRotate AutoJumpEnabled BreakJointsOnDeath
Team TeamColor Neutral Emblem Ambient Brightness ClockTime FogColor FogEnd FogStart GlobalShadows
OutdoorAmbient ColorShift_Top ColorShift_Bottom ExposureCompensation GeographicLatitude TimeOfDay
SkyboxBk SkyboxDn SkyboxFt SkyboxLf SkyboxRt SkyboxUp StarCount SunAngularSize MoonAngularSize
Text TextColor3 TextScaled TextWrapped TextXAlignment TextYAlignment TextSize Font RichText
BackgroundColor3 BackgroundTransparency BorderColor3 BorderSizePixel ZIndex AnchorPoint Rotation
AutomaticSize ClipsDescendants LayoutOrder Selectable Image ImageColor3 ImageTransparency
ImageRectOffset ImageRectSize ScaleType SliceCenter SliceScale TileSize MaxActivationDistance
CursorIcon MouseIcon Enabled ResetOnSpawn IgnoreGuiInset DisplayOrder ScreenInsets
SoundId Volume Pitch PlaybackSpeed Looped TimePosition PlayOnRemove RollOffMode
RollOffMaxDistance RollOffMinDistance SoundGroup EmitterSize CurrentPhysicalProperties
Thickness WidthScale Lifetime MinLength MaxLength Texture TextureMode LightEmission
LightInfluence EmissionDirection Rate Count Ratio Motor Attachment0 Attachment1
Part0 Part1 Adornee PrimaryPart WorldPivot PivotOffset MaxDistance StudsOffset
AlwaysOnTop Dimension ExtentsOffsetWorldSpace MaterialVariant CanSetNetworkOwnership
]]
for w in LUNR_PROP_EXTRA:gmatch(\\"%S+\\") do LUNR_ALL_PROP_KEYS[w] = true end
    local function defaults(cls)
        local cached = PROP_CACHE[cls]
        if cached then return cached end
        local d = {
            Name = cls, ClassName = cls, Archivable = true, Parent = nil,
        }
        local function base_part()
            d.Size = V3.new(4, 1.2, 2)
            d.Position = V3.new(0, 0, 0)
            d.CFrame = CF.new()
            d.Orientation = V3.new(0, 0, 0)
            d.Color = C3.new(0.639, 0.635, 0.647)
            d.BrickColor = BC and BC.new and BC.new(\\"Medium stone grey\\") or nil
            d.Anchored = false
            d.CanCollide = true
            d.CanTouch = true
            d.CanQuery = true
            d.Transparency = 0
            d.Reflectance = 0
            d.Material = enum(\\"Material\\", \\"Plastic\\")
            d.RootPriority = 0
            d.CollisionGroup = \\"Default\\"
            d.Massless = false
            d.CastShadow = true
            d.TopSurface = enum(\\"SurfaceType\\", \\"Smooth\\")
            d.BottomSurface = enum(\\"SurfaceType\\", \\"Smooth\\")
            d.Shape = enum(\\"PartType\\", \\"Block\\")
            d.Velocity = V3.new(0, 0, 0)
            d.AssemblyLinearVelocity = V3.new(0, 0, 0)
            d.RotVelocity = V3.new(0, 0, 0)
            d.AssemblyAngularVelocity = V3.new(0, 0, 0)
            d.AssemblyCenterOfMass = V3.new(0, 0, 0)
            d.Mass = 1
            d.Friction = 0.3
            d.Elasticity = 0.5
            d.CustomPhysicalProperties = nil; LUNR_ALL_PROP_KEYS[\\"CustomPhysicalProperties\\"] = true
            d.Locked = false
            d.CFrame = CF.new()
        end
        if cls == \\"Part\\" or cls == \\"MeshPart\\" or cls == \\"WedgePart\\" or cls == \\"TrussPart\\"
            or cls == \\"SpawnLocation\\" or cls == \\"Seat\\" or cls == \\"VehicleSeat\\"
            or cls == \\"CornerWedgePart\\" or cls == \\"UnionOperation\\" or cls == \\"Terrain\\" then
            base_part()
            if cls == \\"Terrain\\" then
                d.WaterWaveSpeed = 10
                d.WaterTransparency = 0.3
                d.WaterColor = C3.new(0.05, 0.33, 0.6)
                d.WaterWaveSize = 0.15
                d.WaterAreas = true
            end
        elseif cls == \\"Humanoid\\" then
            d.Health = 100
            d.MaxHealth = 100
            d.WalkSpeed = 16
            d.JumpPower = 50
            d.JumpHeight = 7.2
            d.HipHeight = 2
            d.AutoRotate = true
            d.AutoJumpEnabled = true
            d.MoveDirection = V3.new(0, 0, 0)
            d.CameraOffset = V3.new(0, 0, 0)
            d.DisplayDistanceType = enum(\\"HumanoidDisplayDistanceType\\", \\"Viewer\\")
            d.HealthDisplayDistance = 100
            d.NameDisplayDistance = 100
            d.HealthDisplayType = enum(\\"HumanoidHealthDisplayType\\", \\"AlwaysOn\\")
            d.RigType = enum(\\"HumanoidRigType\\", \\"R15\\")
            d.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Running\\")
            d.FloorMaterial = enum(\\"Material\\", \\"Plastic\\")
            d.TargetPoint = V3.new(0, 0, 0)
            d.WalkToPoint = V3.new(0, 0, 0)
            d.MoveToPoint = V3.new(0, 0, 0)
        elseif cls == \\"Player\\" then
            d.AccountAge = 1000
            d.CameraMinZoomDistance = 0.5
            d.CameraMaxZoomDistance = 400
            d.CameraMode = enum(\\"CameraMode\\", \\"Classic\\")
            d.CanLoadCharacterAppearance = true
            d.DevCameraOcclusionMode = enum(\\"DevCameraOcclusionMode\\", \\"Zoom\\")
            d.DevComputerCameraMovementMode = enum(\\"DevComputerCameraMovementMode\\", \\"UserChoice\\")
            d.DevComputerMovementMode = enum(\\"DevComputerMovementMode\\", \\"UserChoice\\")
            d.DevTouchCameraMovementMode = enum(\\"DevTouchCameraMovementMode\\", \\"UserChoice\\")
            d.DevTouchMovementMode = enum(\\"DevTouchMovementMode\\", \\"UserChoice\\")
            d.DisplayName = \\"Player\\"
            d.FollowUserId = 0
            d.HealthDisplayDistance = 100
            d.LocaleId = \\"en-us\\"
            d.MembershipType = enum(\\"MembershipType\\", \\"None\\")
            d.NameDisplayDistance = 100
            d.Neutral = true
            d.UserId = 0
            d.HasVerificationBadge = false
            d.IsPremium = false
        elseif cls == \\"HumanoidDescription\\" then
            d.HeadScale = 1
            d.BodyTypeScale = 0
            d.BodyProportionScale = 0
            d.BodyWidthScale = 1
            d.BodyHeightScale = 1
            d.BodyDepthScale = 1
            d.HeadColor = C3.new(0.95, 0.76, 0.62)
            d.LeftArmColor = C3.new(0.95, 0.76, 0.62)
            d.RightArmColor = C3.new(0.95, 0.76, 0.62)
            d.LeftLegColor = C3.new(0.06, 0.4, 0.06)
            d.RightLegColor = C3.new(0.06, 0.4, 0.06)
            d.TorsoColor = C3.new(0, 0.16, 0.5)
            d.HatAccessory = \\"\\"
            d.HairAccessory = \\"\\"
        elseif cls == \\"Camera\\" then
            d.FieldOfView = 70
            d.NearPlaneZ = -0.1
            d.FarPlaneZ = 100000
            d.CameraType = enum(\\"CameraType\\", \\"Custom\\")
            d.CFrame = CF.new(0, 10, 0)
            d.Focus = CF.new()
            d.CoordinateFrame = CF.new()
            d.ViewportSize = V2.new(1920, 1080)
        elseif cls == \\"DragDetector\\" then
            d.DragStart = Signal(\\"DragDetector.DragStart\\")
            d.DragEnd = Signal(\\"DragDetector.DragEnd\\")
            d.Drag = Signal(\\"DragDetector.Drag\\")
            d.WhileDragging = Signal(\\"DragDetector.WhileDragging\\")
            d.Enabled = true
            d.MaxForce = 100000
            d.ResponseStyle = enum(\\"DragDetector.ResponseStyle\\", \\"Physical\\")
            d.DragAxis = V3.new(1, 0, 0)
        elseif cls == \\"Frame\\" or cls == \\"ScrollingFrame\\" or cls == \\"CanvasGroup\\" then
            d.Size = U2.fromOffset(100, 100)
            d.Position = U2.new(0, 0, 0, 0)
            d.AnchorPoint = V2.new(0, 0)
            d.Rotation = 0
            d.LayoutOrder = 0
            d.BorderColor3 = C3.new(0, 0, 0)
            d.Visible = true
            d.Active = false
            d.Selectable = false
            d.Interactable = false
            d.BackgroundTransparency = 0
            d.BackgroundColor3 = C3.new(1, 1, 1)
            d.BorderSizePixel = 1
            d.ZIndex = 1
            d.ClipsDescendants = false
            d.AutomaticSize = enum(\\"AutomaticSize\\", \\"None\\")
            if cls == \\"ScrollingFrame\\" then
                d.CanvasSize = U2.new(0, 0, 0, 0)
                d.ScrollBarThickness = 12
                d.CanvasPosition = V2.new(0, 0)
            end
        elseif cls == \\"TextLabel\\" or cls == \\"TextButton\\" or cls == \\"TextBox\\" then
            d.Size = U2.fromOffset(100, 50)
            d.Position = U2.new(0, 0, 0, 0)
            d.AnchorPoint = V2.new(0, 0)
            d.Rotation = 0
            d.Visible = true
            d.BackgroundTransparency = 1
            d.BackgroundColor3 = C3.new(1, 1, 1)
            d.BorderSizePixel = 0
            d.Text = \\"\\"
            d.TextColor3 = C3.new(0, 0, 0)
            d.TextSize = 14
            d.TextScaled = false
            d.TextWrapped = false
            d.TextTruncate = enum(\\"TextTruncate\\", \\"None\\")
            d.TextXAlignment = enum(\\"TextXAlignment\\", \\"Center\\")
            d.TextYAlignment = enum(\\"TextYAlignment\\", \\"Center\\")
            d.Font = enum(\\"Font\\", \\"SourceSans\\")
            d.FontFace = eR.Font and eR.Font.new and eR.Font.new(\\"rbxasset://fonts/families/SourceSansPro.json\\") or nil
            d.TextStrokeColor3 = C3.new(0, 0, 0)
            d.TextStrokeTransparency = 1
            d.RichText = false
            d.ZIndex = 1
            d.PlaceholderText = \\"\\"
            d.ClearTextOnFocus = true
            d.MultiLine = false
            d.AutomaticSize = enum(\\"AutomaticSize\\", \\"None\\")
            d.TextEditable = true
        elseif cls == \\"ViewportFrame\\" then
            d.Size = U2.fromOffset(100, 100)
            d.Position = U2.new(0, 0, 0, 0)
            d.AnchorPoint = V2.new(0, 0)
            d.Visible = true
            d.BackgroundTransparency = 0
            d.BackgroundColor3 = C3.new(0, 0, 0)
            d.BorderSizePixel = 1
            d.ZIndex = 1
            d.AutomaticSize = enum(\\"AutomaticSize\\", \\"None\\")
            d.CurrentCamera = nil; LUNR_ALL_PROP_KEYS[\\"CurrentCamera\\"] = true
        elseif cls == \\"ImageLabel\\" or cls == \\"ImageButton\\" then
            d.Size = U2.fromOffset(100, 100)
            d.Position = U2.new(0, 0, 0, 0)
            d.AnchorPoint = V2.new(0, 0)
            d.Rotation = 0
            d.Visible = true
            d.Image = \\"\\"
            d.ImageColor3 = C3.new(1, 1, 1)
            d.BackgroundTransparency = 1
            d.ZIndex = 1
            d.AutomaticSize = enum(\\"AutomaticSize\\", \\"None\\")
            d.ImageTransparency = 0
            d.ScaleType = enum(\\"ScaleType\\", \\"Stretch\\")
        elseif cls == \\"BloomEffect\\" then
            d.Intensity = 1
            d.Size = 24
            d.Threshold = 0.95
            d.Enabled = true
        elseif cls == \\"ForceField\\" then
            d.Visible = true
        elseif cls == \\"Sky\\" then
            d.StarCount = 3000
            d.SunAngularSize = 21
            d.MoonAngularSize = 12
            d.CelestialBodiesShown = true
            d.SkyboxBk = \\"\\"
            d.SkyboxDn = \\"\\"
            d.SkyboxFt = \\"\\"
            d.SkyboxLf = \\"\\"
            d.SkyboxRt = \\"\\"
            d.SkyboxUp = \\"\\"
        elseif cls == \\"Fire\\" then
            d.Color = C3.new(1, 0.5, 0)
            d.SecondaryColor = C3.new(1, 0, 0)
            d.Size = 5
            d.Heat = 9
            d.Enabled = true
        elseif cls == \\"Smoke\\" then
            d.Color = C3.new(0.8, 0.8, 0.8)
            d.Opacity = 0.5
            d.RiseVelocity = 1.5
            d.Size = 1
            d.Enabled = true
        elseif cls == \\"RodConstraint\\" then
            d.Length = 1
            d.Thickness = 0.1
            d.Visible = true
            d.Enabled = true
            d.Color = BC and BC.new and BC.new(\\"White\\") or nil
        elseif cls == \\"Sparkles\\" then
            d.SparkleColor = C3.new(1, 1, 0)
            d.Enabled = true
        elseif cls == \\"RopeConstraint\\" then
            d.Length = 1
            d.Thickness = 0.1
            d.Visible = true
            d.Enabled = true
            d.Color = BC and BC.new and BC.new(\\"White\\") or nil
        elseif cls == \\"SpringConstraint\\" then
            d.Stiffness = 0
            d.Damping = 0
            d.FreeLength = 1
            d.MaxForce = math.huge
            d.MinLength = 0
            d.MaxLength = math.huge
            d.Coils = 1
            d.Thickness = 1
            d.EnableLimits = false
            d.Visible = false
            d.Enabled = true
        elseif cls == \\"BlurEffect\\" then
            d.Size = 24
            d.Enabled = true
        elseif cls == \\"ColorCorrectionEffect\\" then
            d.Brightness = 0
            d.Contrast = 0
            d.Saturation = 0
            d.TintColor = C3.new(1, 1, 1)
            d.Enabled = true
        elseif cls == \\"SunRaysEffect\\" then
            d.Intensity = 0.1
            d.Spread = 1
            d.Enabled = true
        elseif cls == \\"DepthOfFieldEffect\\" then
            d.FarIntensity = 0.75
            d.FocusDistance = 0.5
            d.InFocusRadius = 0
            d.NearIntensity = 0.75
            d.Enabled = true
        elseif cls == \\"Atmosphere\\" then
            d.Density = 0.3
            d.Offset = 0
            d.Color = C3.new(0.78, 0.78, 0.78)
            d.Decay = C3.new(0.42, 0.44, 0.49)
            d.Glare = 0
            d.Haze = 0
        elseif cls == \\"Explosion\\" then
            d.BlastRadius = 4
            d.BlastPressure = 500000
            d.Position = V3.new(0, 0, 0)
            d.DestroyJointRadiusPercent = 1
            d.Visible = true
            d.ExplosionType = enum(\\"ExplosionType\\", \\"NoCraters\\")
        elseif cls == \\"HingeConstraint\\" then
            d.ActuatorType = enum(\\"ActuatorType\\", \\"None\\")
            d.AngularVelocity = 0
            d.MotorMaxAcceleration = math.huge
            d.MotorMaxTorque = math.huge
            d.ServoMaxTorque = math.huge
            d.TargetAngle = 0
            d.Speed = 0
            d.LimitsEnabled = false
            d.UpperAngle = 0
            d.LowerAngle = 0
            d.Radius = 0.5
            d.Visible = false
            d.Enabled = true
        elseif cls == \\"Attachment\\" then
            d.Position = V3.new(0, 0, 0)
            d.CFrame = CF.new()
            d.Visible = false
            d.Orientation = V3.new(0, 0, 0)
            d.Axis = V3.new(1, 0, 0)
            d.SecondaryAxis = V3.new(0, 1, 0)
        elseif cls == \\"Sound\\" then
            d.SoundId = \\"\\"
            d.Volume = 0.5
            d.Looped = false
            d.Playing = false
            d.PlayOnRemove = false
            d.TimePosition = 0
            d.PlaybackSpeed = 1
            d.RollOffMaxDistance = 10000
            d.RollOffMinDistance = 10
            d.SoundGroup = nil; LUNR_ALL_PROP_KEYS[\\"SoundGroup\\"] = true
        elseif cls == \\"Tool\\" then
            d.RequiresHandle = true
            d.CanBeDropped = true
            d.Enabled = true
            d.Grip = CF.new()
        elseif cls == \\"ProximityPrompt\\" then
            d.ActionText = \\"Interact\\"
            d.ObjectText = \\"\\"
            d.HoldDuration = 0
            d.MaxActivationDistance = 10
            d.Enabled = true
            d.RequiresLineOfSight = true
            d.KeyboardKeyCode = enum(\\"KeyCode\\", \\"E\\")
        elseif cls == \\"Path\\" then
            d.Status = enum(\\"PathStatus\\", \\"NoPath\\")
            d.DisplayName = \\"Path\\"
        elseif cls == \\"Tween\\" then
            d.PlaybackState = enum(\\"PlaybackState\\", \\"Begin\\")
        elseif cls == \\"Team\\" then
            d.TeamColor = BC and BC.new and BC.new(\\"White\\") or nil
            d.AutoAssignable = true
        elseif cls == \\"Model\\" then
            d.PrimaryPart = nil; LUNR_ALL_PROP_KEYS[\\"PrimaryPart\\"] = true
            d.WorldPivot = CF.new()
            d.WorldPivotData = CF.new()
        elseif cls == \\"Folder\\" then
            d.Archivable = true
        elseif cls == \\"Workspace\\" then
            d.Gravity = 196.2
            d.FallenPartsDestroyHeight = -500
            d.StreamingEnabled = false
            d.DistributedGameTime = 0
            d.AllowThirdPartySales = true
            d.CurrentCamera = nil; LUNR_ALL_PROP_KEYS[\\"CurrentCamera\\"] = true
        elseif cls == \\"IntValue\\" or cls == \\"IntConstrainedValue\\" then
            d.Value = 0
        elseif cls == \\"NumberValue\\" then
            d.Value = 0
        elseif cls == \\"StringValue\\" then
            d.Value = \\"\\"
        elseif cls == \\"BoolValue\\" then
            d.Value = false
        elseif cls == \\"ObjectValue\\" then
            d.Value = nil; LUNR_ALL_PROP_KEYS[\\"Value\\"] = true
        elseif cls == \\"Vector3Value\\" then
            d.Value = V3.new(0, 0, 0)
        elseif cls == \\"CFrameValue\\" then
            d.Value = CF.new()
        elseif cls == \\"Color3Value\\" then
            d.Value = C3.new(1, 1, 1)
        elseif cls == \\"BrickColorValue\\" then
            d.Value = BC and BC.new and BC.new(\\"Medium stone grey\\") or nil
        elseif cls == \\"RayValue\\" then
            local RY = eR.Ray
            d.Value = RY and RY.new and RY.new(V3.new(0, 0, 0), V3.new(0, 0, -1)) or nil
        elseif cls == \\"PointLight\\" or cls == \\"SpotLight\\" or cls == \\"SurfaceLight\\" then
            d.Brightness = 1
            d.Color = C3.new(1, 1, 1)
            d.Range = 8
            d.Shadows = false
            d.Enabled = true
            if cls == \\"SpotLight\\" then
                d.Angle = 90
                d.Face = enum(\\"NormalId\\", \\"Front\\")
            elseif cls == \\"SurfaceLight\\" then
                d.Angle = 90
                d.Face = enum(\\"NormalId\\", \\"Front\\")
            end
        elseif cls == \\"ParticleEmitter\\" then
            d.Enabled = true
            d.Rate = 20
            d.Lifetime = eR.NumberRange and eR.NumberRange.new and eR.NumberRange.new(1) or nil
            d.Speed = eR.NumberRange and eR.NumberRange.new and eR.NumberRange.new(1) or nil
            d.Size = eR.NumberSequence and eR.NumberSequence.new and eR.NumberSequence.new(1) or nil
            d.Transparency = eR.NumberSequence and eR.NumberSequence.new and eR.NumberSequence.new(0) or nil
            d.Color = eR.ColorSequence and eR.ColorSequence.new and eR.ColorSequence.new(C3.new(1, 1, 1)) or nil
            d.Texture = \\"\\"
            d.LightEmission = 0
            d.LightInfluence = 1
            d.Rotation = eR.NumberRange and eR.NumberRange.new and eR.NumberRange.new(0) or nil
            d.RotSpeed = eR.NumberRange and eR.NumberRange.new and eR.NumberRange.new(0) or nil
            d.LockedToPart = false
            d.ZOffset = 0
        elseif cls == \\"Beam\\" or cls == \\"Trail\\" then
            d.Enabled = true
            d.Attachment0 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment0\\"] = true
            d.Attachment1 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment1\\"] = true
            d.Color = eR.ColorSequence and eR.ColorSequence.new and eR.ColorSequence.new(C3.new(1, 1, 1)) or nil
            d.Transparency = eR.NumberSequence and eR.NumberSequence.new and eR.NumberSequence.new(0) or nil
            d.Width0 = 1
            d.Width1 = 1
            d.Texture = \\"\\"
            d.TextureLength = 1
            d.TextureSpeed = 0
            d.LightEmission = 0
            d.FaceCamera = false
            d.Segments = 10
            if cls == \\"Trail\\" then
                d.WidthScale = eR.NumberSequence and eR.NumberSequence.new and eR.NumberSequence.new(1) or nil
                d.Lifetime = 2
                d.MinLength = 0.1
                d.MaxLength = 0
                d.LightInfluence = 1
                d.TextureMode = enum(\\"TextureMode\\", \\"Stretch\\")
            else
                d.CurveSize0 = 0
                d.CurveSize1 = 0
            end
        elseif cls == \\"Highlight\\" then
            d.FillColor = C3.new(1, 1, 1)
            d.FillTransparency = 0
            d.OutlineColor = C3.new(0, 0, 0)
            d.OutlineTransparency = 0
            d.DepthMode = enum(\\"HighlightDepthMode\\", \\"AlwaysOnTop\\")
            d.Adornee = nil; LUNR_ALL_PROP_KEYS[\\"Adornee\\"] = true
            d.Enabled = true
        elseif cls == \\"Decal\\" or cls == \\"Texture\\" then
            d.Texture = \\"\\"
            d.Transparency = 0
            d.Color3 = C3.new(1, 1, 1)
            d.Face = enum(\\"NormalId\\", \\"Front\\")
            d.ZIndex = 1
        elseif cls == \\"SpecialMesh\\" then
            d.MeshType = enum(\\"MeshType\\", \\"Head\\")
            d.Scale = V3.new(1, 1, 1)
            d.Offset = V3.new(0, 0, 0)
            d.MeshId = \\"\\"
            d.TextureId = \\"\\"
        elseif cls == \\"Motor6D\\" or cls == \\"Weld\\" or cls == \\"ManualWeld\\" then
            d.Part0 = nil; LUNR_ALL_PROP_KEYS[\\"Part0\\"] = true
            d.Part1 = nil; LUNR_ALL_PROP_KEYS[\\"Part1\\"] = true
            d.C0 = CF.new()
            d.C1 = CF.new()
            if cls == \\"Motor6D\\" then d.Transform = CF.new() end
            d.Enabled = true
        elseif cls == \\"WeldConstraint\\" then
            d.Part0 = nil; LUNR_ALL_PROP_KEYS[\\"Part0\\"] = true
            d.Part1 = nil; LUNR_ALL_PROP_KEYS[\\"Part1\\"] = true
            d.Enabled = true
        elseif cls == \\"BodyVelocity\\" then
            d.Velocity = V3.new(0, 0, 0)
            d.MaxForce = V3.new(4000, 4000, 4000)
            d.P = 1250
        elseif cls == \\"BodyGyro\\" then
            d.CFrame = CF.new()
            d.MaxTorque = V3.new(400000, 400000, 400000)
            d.P = 3000
            d.D = 0
        elseif cls == \\"BodyPosition\\" then
            d.Position = V3.new(0, 0, 0)
            d.MaxForce = V3.new(4000, 4000, 4000)
            d.P = 0
            d.D = 0
        elseif cls == \\"BodyAngularVelocity\\" then
            d.AngularVelocity = V3.new(0, 0, 0)
            d.MaxTorque = V3.new(4000, 4000, 4000)
            d.P = 1250
        elseif cls == \\"BodyForce\\" then
            d.Force = V3.new(0, 0, 0)
        elseif cls == \\"BodyThrust\\" then
            d.Force = V3.new(0, 0, 0)
            d.Location = V3.new(0, 0, 0)
        elseif cls == \\"AlignPosition\\" then
            d.Attachment0 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment0\\"] = true
            d.Attachment1 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment1\\"] = true
            d.Position = V3.new(0, 0, 0)
            d.MaxForce = 10000
            d.Responsiveness = 10
            d.MaxVelocity = 1e9
            d.Mode = enum(\\"PositionAlignmentMode\\", \\"OneAttachment\\")
            d.Enabled = true
        elseif cls == \\"AlignOrientation\\" then
            d.Attachment0 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment0\\"] = true
            d.Attachment1 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment1\\"] = true
            d.CFrame = CF.new()
            d.MaxTorque = 10000
            d.Responsiveness = 10
            d.Mode = enum(\\"OrientationAlignmentMode\\", \\"OneAttachment\\")
            d.Enabled = true
        elseif cls == \\"LinearVelocity\\" then
            d.Attachment0 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment0\\"] = true
            d.VectorVelocity = V3.new(0, 0, 0)
            d.LineDirection = V3.new(1, 0, 0)
            d.LineVelocity = 0
            d.MaxForce = 1e9
            d.VelocityConstraintMode = enum(\\"VelocityConstraintMode\\", \\"Vector\\")
            d.Enabled = true
        elseif cls == \\"AngularVelocity\\" then
            d.Attachment0 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment0\\"] = true
            d.AngularVelocity = V3.new(0, 0, 0)
            d.MaxTorque = 10000
            d.Enabled = true
        elseif cls == \\"VectorForce\\" then
            d.Attachment0 = nil; LUNR_ALL_PROP_KEYS[\\"Attachment0\\"] = true
            d.Force = V3.new(0, 0, 0)
            d.RelativeTo = enum(\\"ActuatorRelativeTo\\", \\"Attachment0\\")
            d.Enabled = true
        elseif cls == \\"Animation\\" then
            d.AnimationId = \\"\\"
        elseif cls == \\"ScreenGui\\" then
            d.Enabled = true
            d.ResetOnSpawn = true
            d.DisplayOrder = 0
            d.IgnoreGuiInset = false
            d.ZIndexBehavior = enum(\\"ZIndexBehavior\\", \\"Sibling\\")
            d.ClipToDeviceSafeArea = true
        elseif cls == \\"SurfaceGui\\" then
            d.Face = enum(\\"NormalId\\", \\"Front\\")
            d.CanvasSize = V2.new(800, 600)
            d.AlwaysOnTop = false
            d.LightInfluence = 1
            d.MaxDistance = 1000
            d.Enabled = true
            d.Adornee = nil; LUNR_ALL_PROP_KEYS[\\"Adornee\\"] = true
        elseif cls == \\"BillboardGui\\" then
            d.Size = U2 and U2.fromScale and U2.fromScale(4, 2) or nil
            d.StudsOffset = V3.new(0, 0, 0)
            d.StudsOffsetWorldSpace = V3.new(0, 0, 0)
            d.AlwaysOnTop = false
            d.LightInfluence = 0
            d.MaxDistance = 1000
            d.Enabled = true
            d.Adornee = nil; LUNR_ALL_PROP_KEYS[\\"Adornee\\"] = true
            d.ExtentsOffset = V3.new(0, 0, 0)
        elseif cls == \\"UIListLayout\\" then
            d.Padding = UDim and UDim.new and UDim.new(0, 0) or nil
            d.FillDirection = enum(\\"FillDirection\\", \\"Vertical\\")
            d.HorizontalAlignment = enum(\\"HorizontalAlignment\\", \\"Left\\")
            d.VerticalAlignment = enum(\\"VerticalAlignment\\", \\"Top\\")
            d.SortOrder = enum(\\"SortOrder\\", \\"LayoutOrder\\")
            d.HorizontalFlex = enum(\\"UIFlexAlignment\\", \\"None\\")
            d.VerticalFlex = enum(\\"UIFlexAlignment\\", \\"None\\")
            d.Wraps = false
        elseif cls == \\"UIGridLayout\\" then
            d.CellSize = U2 and U2.fromOffset and U2.fromOffset(100, 100) or nil
            d.CellPadding = U2 and U2.fromOffset and U2.fromOffset(0, 0) or nil
            d.FillDirection = enum(\\"FillDirection\\", \\"Horizontal\\")
            d.FillDirectionMaxCells = 0
            d.SortOrder = enum(\\"SortOrder\\", \\"LayoutOrder\\")
            d.StartCorner = enum(\\"StartCorner\\", \\"TopLeft\\")
            d.HorizontalAlignment = enum(\\"HorizontalAlignment\\", \\"Left\\")
            d.VerticalAlignment = enum(\\"VerticalAlignment\\", \\"Top\\")
        elseif cls == \\"UIPadding\\" then
            d.PaddingTop = UDim and UDim.new and UDim.new(0, 0) or nil
            d.PaddingBottom = UDim and UDim.new and UDim.new(0, 0) or nil
            d.PaddingLeft = UDim and UDim.new and UDim.new(0, 0) or nil
            d.PaddingRight = UDim and UDim.new and UDim.new(0, 0) or nil
        elseif cls == \\"UICorner\\" then
            d.CornerRadius = UDim and UDim.new and UDim.new(0, 8) or nil
        elseif cls == \\"UIStroke\\" then
            d.Color = C3.new(0, 0, 0)
            d.Thickness = 1
            d.Transparency = 0
            d.Enabled = true
            d.ApplyStrokeMode = enum(\\"ApplyStrokeMode\\", \\"Contextual\\")
            d.LineJoinMode = enum(\\"LineJoinMode\\", \\"Round\\")
        elseif cls == \\"UIGradient\\" then
            d.Color = eR.ColorSequence and eR.ColorSequence.new and eR.ColorSequence.new(C3.new(1, 1, 1)) or nil
            d.Transparency = eR.NumberSequence and eR.NumberSequence.new and eR.NumberSequence.new(0) or nil
            d.Rotation = 0
            d.Offset = V2.new(0, 0)
            d.Enabled = true
        elseif cls == \\"UIScale\\" then
            d.Scale = 1
        elseif cls == \\"UITextSizeConstraint\\" then
            d.MaxTextSize = 100
            d.MinTextSize = 1
        elseif cls == \\"UIAspectRatioConstraint\\" then
            d.AspectRatio = 1
            d.AspectType = enum(\\"AspectType\\", \\"FitWithinMaxSize\\")
            d.DominantAxis = enum(\\"DominantAxis\\", \\"Width\\")
        elseif cls == \\"ClickDetector\\" then
            d.MaxActivationDistance = 32
            d.CursorIcon = \\"\\"
            d.MouseIcon = \\"\\"
        end
        PROP_CACHE[cls] = d
        for k in pairs(d) do LUNR_ALL_PROP_KEYS[k] = true end
        return d
    end
    LUNR_FIDELITY.instance_defaults = defaults

    -- â”€â”€ class hierarchy â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    local HIER = {
        Instance = {},
        Part = { \\"BasePart\\", \\"PVInstance\\" },
        MeshPart = { \\"BasePart\\", \\"PVInstance\\" },
        WedgePart = { \\"BasePart\\", \\"PVInstance\\" },
        CornerWedgePart = { \\"BasePart\\", \\"PVInstance\\" },
        UnionOperation = { \\"BasePart\\", \\"PVInstance\\" },
        SpawnLocation = { \\"BasePart\\", \\"PVInstance\\" },
        Seat = { \\"BasePart\\", \\"PVInstance\\" },
        VehicleSeat = { \\"BasePart\\", \\"PVInstance\\" },
        Terrain = { \\"BasePart\\", \\"PVInstance\\" },
        Model = { \\"PVInstance\\" },
        Folder = {},
        Humanoid = {},
        Camera = {},
        PlayerGui = { \\"BasePlayerGui\\" },
        PlayerScripts = {},
        Frame = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ScrollingFrame = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        TextLabel = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        TextButton = { \\"GuiButton\\", \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        TextBox = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ImageLabel = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ImageButton = { \\"GuiButton\\", \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ScreenGui = { \\"LayerCollector\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        BillboardGui = { \\"LayerCollector\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        SurfaceGui = { \\"LayerCollector\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        LocalScript = { \\"BaseScript\\", \\"LuaSourceContainer\\" },
        Script = { \\"BaseScript\\", \\"LuaSourceContainer\\" },
        ModuleScript = { \\"LuaSourceContainer\\" },
        StringValue = { \\"ValueBase\\" },
        IntValue = { \\"ValueBase\\" },
        NumberValue = { \\"ValueBase\\" },
        BoolValue = { \\"ValueBase\\" },
        ObjectValue = { \\"ValueBase\\" },
        Vector3Value = { \\"ValueBase\\" },
        Color3Value = { \\"ValueBase\\" },
        BrickColorValue = { \\"ValueBase\\" },
        CFrameValue = { \\"ValueBase\\" },
        Weld = { \\"JointInstance\\" },
        Motor6D = { \\"JointInstance\\" },
        HingeConstraint = { \\"Constraint\\" },
        PointLight = { \\"Light\\" },
        SpotLight = { \\"Light\\" },
        SurfaceLight = { \\"Light\\" },
        BindableEvent = {},
        BindableFunction = {},
        RemoteEvent = {},
        RemoteFunction = {},
        Workspace = { \\"Model\\", \\"PVInstance\\" },
        CanvasGroup = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ViewportFrame = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ParticleEmitter = {},
        Beam = {},
        Trail = {},
        Highlight = {},
        Decal = {},
        Texture = {},
        SpecialMesh = {},
        ManualWeld = { \\"JointInstance\\" },
        WeldConstraint = {},
        BodyVelocity = {},
        BodyGyro = {},
        BodyPosition = {},
        BodyAngularVelocity = {},
        BodyForce = {},
        BodyThrust = {},
        AlignPosition = { \\"Constraint\\" },
        AlignOrientation = { \\"Constraint\\" },
        LinearVelocity = { \\"Constraint\\" },
        AngularVelocity = { \\"Constraint\\" },
        VectorForce = { \\"Constraint\\" },
        Animation = {},
        UIListLayout = { \\"UIGridStyleLayout\\", \\"UILayout\\" },
        UIGridLayout = { \\"UIGridStyleLayout\\", \\"UILayout\\" },
        UIPadding = { \\"UILayout\\" },
        UICorner = { \\"UIComponent\\" },
        UIStroke = { \\"UIComponent\\" },
        UIGradient = { \\"UIComponent\\" },
        UIScale = { \\"UIComponent\\" },
        UITextSizeConstraint = { \\"UIConstraint\\" },
        UIAspectRatioConstraint = { \\"UIConstraint\\" },
        ClickDetector = {},
        IntConstrainedValue = { \\"ValueBase\\" },
        RayValue = { \\"ValueBase\\" },
    }
    local function isa_class(cls, want)
        if cls == want or want == \\"Instance\\" or want == \\"Object\\" then return true end
        local chain = HIER[cls]
        if chain then
            for _, c in ipairs(chain) do if c == want then return true end end
        end
        return false
    end

    local COMMON_SIGNALS = {
        \\"Changed\\", \\"ChildAdded\\", \\"ChildRemoved\\", \\"DescendantAdded\\",
        \\"DescendantRemoving\\", \\"AncestryChanged\\", \\"Destroying\\", \\"AttributeChanged\\",
    }
    local CLASS_SIGNALS = {
        Humanoid = { \\"StateChanged\\", \\"Died\\", \\"HealthChanged\\", \\"Running\\", \\"Jumping\\",
            \\"Falling\\", \\"FreeFalling\\", \\"GettingUp\\", \\"Climbing\\", \\"Seated\\", \\"Strafing\\", \\"MoveToFinished\\",
            \\"PlatformStanding\\", \\"Touched\\" },
        Part = { \\"Touched\\", \\"TouchEnded\\" },
        BasePart = { \\"Touched\\", \\"TouchEnded\\" },
        BindableEvent = { \\"Event\\" },
        BindableFunction = { \\"OnInvoke\\" },
        RemoteEvent = { \\"OnClientEvent\\", \\"OnServerEvent\\" },
        RemoteFunction = { \\"OnClientInvoke\\", \\"OnServerInvoke\\" },
        Tool = { \\"Equipped\\", \\"Unequipped\\", \\"Activated\\", \\"Deactivated\\" },
        Explosion = { \\"Hit\\" },
        ClickDetector = { \\"MouseClick\\", \\"MouseHoverEnter\\", \\"MouseHoverLeave\\", \\"RightMouseClick\\" },
        ProximityPrompt = { \\"Triggered\\", \\"TriggerEnded\\", \\"PromptShown\\", \\"PromptHidden\\" },
        AnimationTrack = { \\"KeyframeReached\\", \\"Stopped\\", \\"DidLoop\\", \\"Ended\\" },
        Sound = { \\"Played\\", \\"Ended\\", \\"Stopped\\", \\"Loaded\\", \\"Paused\\", \\"Resumed\\" },
        GuiButton = { \\"MouseButton1Click\\", \\"MouseButton2Click\\", \\"Activated\\", \\"MouseEnter\\", \\"MouseLeave\\" },
        TextBox = { \\"Focused\\", \\"FocusLost\\" },
        Player = { \\"CharacterAdded\\", \\"CharacterRemoving\\", \\"Chatted\\", \\"Idled\\" },
        Team = { \\"PlayerAdded\\", \\"PlayerRemoved\\" },
    }

    -- â”€â”€ the live instance table (for the physics/step hook) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    local LIVE = {}
    rawset(LUNR_FIDELITY, \\"__live_instances\\", LIVE)

    local function fire(self, name, ...)
        local sigs = rawget(self, \\"__isigs\\")
        local s = sigs and sigs[name]
        if s and type(rawget(s, \\"_fire\\")) == \\"function\\" then
            rawget(s, \\"_fire\\")(s, ...)
        end
        if name == \\"Changed\\" then
            local prop = ...
            if type(prop) == \\"string\\" then
                local store = rawget(self, \\"__ipcsigs\\")
                local ps = store and store[prop]
                if ps and type(rawget(ps, \\"_fire\\")) == \\"function\\" then
                    ps._fire(ps, select(2, ...))
                end
            end
        end
    end
    local function pc_signal(self, name)
        local store = rawget(self, \\"__ipcsigs\\")
        local s = store[name]
        if not s then
            s = Signal(tostring(rawget(self, \\"__cls\\") or \\"Instance\\") .. \\".\\" .. name .. \\"Changed\\")
            store[name] = s
        end
        return s
    end

    local wrap

    local function set_parent(self, parent)
        local old = rawget(self, \\"__parent\\")
        if old == parent then return end
        if parent ~= nil and not is_inst(parent) then
            error(\\"Parent must be an Instance\\", 2)
        end
        if parent ~= nil then
            local p = parent
            while p ~= nil do
                if p == self then error(\\"Attempted to set parent of an instance to its own descendant\\", 2) end
                p = rawget(p, \\"__parent\\")
            end
        end
        if old then
            local kids = rawget(old, \\"__ikids\\")
            if type(kids) == \\"table\\" then
            for i = #kids, 1, -1 do
                if kids[i] == self then table.remove(kids, i) end
            end
            end
            fire(old, \\"ChildRemoved\\", self)
            local rem = old
            while rem ~= nil do
                fire(rem, \\"DescendantRemoving\\", self)
                rem = rawget(rem, \\"__parent\\")
            end
        end
        rawset(self, \\"__parent\\", parent)
        if parent then
            local kids = rawget(parent, \\"__ikids\\")
            if type(kids) ~= \\"table\\" then kids = {}; rawset(parent, \\"__ikids\\", kids) end
            kids[#kids + 1] = self
            rawset(parent, \\"__pushmark\\", (rawget(parent, \\"__pushmark\\") or 0) + 1)
            fire(parent, \\"ChildAdded\\", self)
            local add = parent
            while add ~= nil do
                fire(add, \\"DescendantAdded\\", self)
                add = rawget(add, \\"__parent\\")
            end
        end
        fire(self, \\"AncestryChanged\\", self, parent)
        fire(self, \\"Changed\\", \\"Parent\\", parent)
    end

    local function new_methods(self, cls)
        local cls_defaults = defaults(cls)
        local function prop(k) return rawget(self, \\"__iprops\\")[k] end
        local function setprop(k, v)
            rawget(self, \\"__iprops\\")[k] = v
            fire(self, \\"Changed\\", k, v)
        end

        local M = {}

        M.IsA = function(_, want) return isa_class(rawget(self, \\"__cls\\") or cls, want) end
        M.IsDescendantOf = function(_, anc)            local p = rawget(self, \\"__parent\\")
            while p ~= nil do
                if p == anc then return true end
                p = rawget(p, \\"__parent\\")
            end
            return false
        end
        M.GetFullName = function()
            local parts = {}
            local p = self
            while p do
                parts[#parts + 1] = tostring(rawget(p, \\"__iprops\\") and rawget(p, \\"__iprops\\").Name or \\"?\\")
                p = rawget(p, \\"__parent\\")
            end
            local out = {}
            for i = #parts, 1, -1 do out[#out + 1] = parts[i] end
            return table.concat(out, \\".\\")
        end
        M.GetChildren = function()
            local out = {}
            for i, c in ipairs(rawget(self, \\"__ikids\\")) do out[i] = c end
            return out
        end
        M.GetDescendants = function()
            local out = {}
            local function walk(node)
                for _, c in ipairs(rawget(node, \\"__ikids\\")) do
                    out[#out + 1] = c
                    walk(c)
                end
            end
            walk(self)
            return out
        end
        local function find_child(node, name, recursive)
            if name == nil then return nil end
            for _, c in ipairs(rawget(node, \\"__ikids\\")) do
                local p = rawget(c, \\"__iprops\\")
                if p and p.Name == name then return c end
            end
            if recursive then
                for _, c in ipairs(rawget(node, \\"__ikids\\")) do
                    local found = find_child(c, name, true)
                    if found then return found end
                end
            end
            return nil
        end
        M.FindFirstChild = function(_, name, recursive)
            return find_child(self, name, recursive == true)
        end
        M.FindFirstChildOfClass = function(_, want)            for _, c in ipairs(rawget(self, \\"__ikids\\")) do
                if rawget(c, \\"__cls\\") == want then return c end
            end
            return nil
        end
        M.FindFirstChildWhichIsA = function(_, want, recursive)
            local function scan(node, deep)
                for _, c in ipairs(rawget(node, \\"__ikids\\")) do
                    if isa_class(rawget(c, \\"__cls\\") or \\"\\", want) then return c end
                    if deep then
                        local found = scan(c, true)
                        if found then return found end
                    end
                end
                return nil
            end
            return scan(self, recursive == true)
        end
        M.WaitForChild = function(_, name, timeout)
            local started = LUNR_FIDELITY.clock or os.clock()
            local limit = tonumber(timeout) or 5
            while true do
                local found = M.FindFirstChild(self, name, false)
                if found then return found end
                if (LUNR_FIDELITY.clock or os.clock()) - started >= limit then return nil end
                if type(eR.task) == \\"table\\" and type(eR.task.wait) == \\"function\\" then
                    eR.task.wait(1 / 60)
                else
                    break
                end
            end
            return nil
        end
        M.IsAncestorOf = function(_, other)
            if type(other) ~= \\"table\\" then return false end
            local p = rawget(other, \\"__parent\\")
            while p ~= nil do
                if p == self then return true end
                p = rawget(p, \\"__parent\\")
            end
            return false
        end
        M.FindFirstAncestorOfClass = function(_, want)
            local p = rawget(self, \\"__parent\\")
            while p ~= nil do
                if rawget(p, \\"__cls\\") == want then return p end
                p = rawget(p, \\"__parent\\")
            end
            return nil
        end
        M.FindFirstAncestorWhichIsA = function(_, want)
            local p = rawget(self, \\"__parent\\")
            while p ~= nil do
                if isa_class(rawget(p, \\"__cls\\") or \\"\\", want) then return p end
                p = rawget(p, \\"__parent\\")
            end
            return nil
        end
        M.FindFirstAncestor = function(_, name)
            local p = rawget(self, \\"__parent\\")
            while p ~= nil do
                local pr = rawget(p, \\"__iprops\\")
                if pr and pr.Name == name then return p end
                p = rawget(p, \\"__parent\\")
            end
            return nil
        end
        M.GetAttributeChangedSignal = function(_, key)
            local s = rawget(self, \\"__attrsigs\\")
            if type(s) ~= \\"table\\" then s = {}; rawset(self, \\"__attrsigs\\", s) end
            if not s[key] then s[key] = make_signal(tostring(rawget(self, \\"__iprops\\") and rawget(self, \\"__iprops\\").Name or \\"?\\") .. \\".AttributeChanged:\\" .. tostring(key)) end
            return s[key]
        end
        M.GetTags = function()
            local out = {}
            local tags = LUNR_FIDELITY.tags and LUNR_FIDELITY.tags[rawget(self, \\"__guid\\") or self]
            if type(tags) == \\"table\\" then for t in pairs(tags) do out[#out + 1] = t end end
            return out
        end
        M.AddTag = function(_, tag)
            if type(tag) ~= \\"string\\" then error(\\"invalid argument #1 to 'AddTag' (string expected)\\", 2) end
            local cs = eR.game and eR.game.GetService and eR.game:GetService(\\"CollectionService\\")
            if cs and type(cs.AddTag) == \\"function\\" then cs:AddTag(self, tag) end
        end
        M.RemoveTag = function(_, tag)
            if type(tag) ~= \\"string\\" then error(\\"invalid argument #1 to 'RemoveTag' (string expected)\\", 2) end
            local cs = eR.game and eR.game.GetService and eR.game:GetService(\\"CollectionService\\")
            if cs and type(cs.RemoveTag) == \\"function\\" then cs:RemoveTag(self, tag) end
        end
        M.HasTag = function(_, tag)
            local cs = eR.game and eR.game.GetService and eR.game:GetService(\\"CollectionService\\")
            if cs and type(cs.HasTag) == \\"function\\" then return cs:HasTag(self, tag) end
            return false
        end
        M.GetDebugId = function()
            local id = rawget(self, \\"__dbgid\\")
            if type(id) ~= \\"string\\" then
                id = string.format(\\"%08x%04x\\", math.random(0, 0x7fffffff), math.random(0, 0xffff))
                rawset(self, \\"__dbgid\\", id)
            end
            return string.format(\\"%s;%s\\", rawget(self, \\"__cls\\") or \\"Instance\\", id)
        end
        M.IsPropertyModified = function(_, key)
            local orig = cls_defaults and cls_defaults[key]
            local cur = rawget(self, \\"__iprops\\")[key]
            if orig == nil then return cur ~= nil end
            if type(orig) == \\"table\\" and type(cur) == \\"table\\" then return cur ~= orig end
            return cur ~= orig
        end
        M.Destroy = function()
            if rawget(self, \\"__destroyed\\") then return end
            rawset(self, \\"__destroyed\\", true)
            fire(self, \\"Destroying\\")
            for _, c in ipairs(copy_list(rawget(self, \\"__ikids\\"))) do
                local d = rawget(c, \\"__methods\\") and rawget(c, \\"__methods\\").Destroy
                if d then d(c) else set_parent(c, nil) end
            end
            rawget(self, \\"__ikids\\")[1] = nil
            for i = #rawget(self, \\"__ikids\\"), 1, -1 do rawget(self, \\"__ikids\\")[i] = nil end
            set_parent(self, nil)
        end
        M.ClearAllChildren = function()
            for _, c in ipairs(copy_list(rawget(self, \\"__ikids\\"))) do
                local d = rawget(c, \\"__methods\\") and rawget(c, \\"__methods\\").Destroy
                if d then d(c) else set_parent(c, nil) end
            end
        end
        M.Clone = function()
            if rawget(self, \\"__iprops\\").Archivable == false then return nil end
            local copy = eR.Instance.new(rawget(self, \\"__cls\\"))
            local cp = rawget(copy, \\"__iprops\\")
            for k, v in pairs(rawget(self, \\"__iprops\\")) do
                if k ~= \\"Parent\\" then cp[k] = v end
            end
            for k, v in pairs(rawget(self, \\"__attrs\\")) do rawget(copy, \\"__attrs\\")[k] = v end
            for _, c in ipairs(rawget(self, \\"__ikids\\")) do
                local cd = rawget(c, \\"__methods\\") and rawget(c, \\"__methods\\").Clone
                if cd then
                    local newc = cd(c)
                    if newc then set_parent(newc, copy) end
                end
            end
            return copy
        end
        M.SetAttribute = function(_, name, value)
            if type(name) ~= \\"string\\" then error(\\"Attribute name must be a string\\", 2) end
            rawget(self, \\"__attrs\\")[name] = value
            fire(self, \\"AttributeChanged\\", name)
            local s = rawget(self, \\"__attrsigs\\")
            if type(s) == \\"table\\" and type(s[name]) == \\"table\\" then
                local sig = s[name]
                if type(rawget(sig, \\"_fire\\")) == \\"function\\" then rawget(sig, \\"_fire\\")(sig, name) end
            end
            return nil
        end
        M.GetAttribute = function(_, name) return rawget(self, \\"__attrs\\")[name] end
        M.HasAttribute = function(_, name) return rawget(self, \\"__attrs\\")[name] ~= nil end
        M.GetAttributeNames = function()
            local out = {}
            for k in pairs(rawget(self, \\"__attrs\\")) do out[#out + 1] = k end
            table.sort(out)
            return out
        end
        M.HasTag = function(_, tag) return rawget(self, \\"__lunr_tag_\\" .. tostring(tag)) == true end
        M.GetAttributes = function()
            local out = {}
            for k, v in pairs(rawget(self, \\"__attrs\\")) do out[k] = v end
            return out
        end
        M.GetPropertyChangedSignal = function(_, name) return pc_signal(self, tostring(name)) end
        M.GetPivot = function()            local p = rawget(self, \\"__iprops\\")
            if p.CFrame then return p.CFrame end
            local pos = p.Position or V3.new(0, 0, 0)
            return CF.new(pos)
        end
        M.PivotTo = function(_, cf)
            local p = rawget(self, \\"__iprops\\")
            if p.CFrame ~= nil then p.CFrame = cf; p.Position = cf.Position end
        end
        M.MoveTo = function(_, pos)
            local p = rawget(self, \\"__iprops\\")
            if p.CFrame ~= nil then
                p.CFrame = CF.new(pos) * CF.new().Rotation
                p.Position = pos
            end
        end
        M.GetMass = function() return rawget(self, \\"__iprops\\").Mass or 1 end
        M.BreakJoints = function() end
        M.GetJoints = function() return {} end
        M.GetMouse = function()
            local cached = rawget(self, \\"__mousemouse\\")
            if cached then return cached end
            local mouse = wrap({ __instance = true, __type = \\"Instance\\" }, \\"PlayerMouse\\")
            rawget(mouse, \\"__iprops\\").Name = \\"Mouse\\"
            rawset(self, \\"__mousemouse\\", mouse)
            local uis = eR.game and eR.game.GetService and eR.game:GetService(\\"UserInputService\\")
            local cam = eR.workspace and eR.workspace.CurrentCamera
            local function pos()
                if uis and type(rawget(uis, \\"__mousePos\\")) == \\"table\\" then return rawget(uis, \\"__mousePos\\") end
                return V2.new(960, 540)
            end
            local mt = LUNR_real_getmetatable(mouse) or LUNR_getmt(mouse)
            if type(mt) == \\"table\\" then
                local old = mt.__index
                mt.__index = function(t, k)
                    if k == \\"X\\" then return pos().X end
                    if k == \\"Y\\" then return pos().Y end
                    if k == \\"ViewSizeX\\" then return 1920 end
                    if k == \\"ViewSizeY\\" then return 1080 end
                    if k == \\"UnitRay\\" then
                        if cam then return cam:ViewportPointToRay(pos().X, pos().Y) end
                        return eR.Ray.new(V3.new(0, 5, 0), V3.new(0, 0, -1))
                    end
                    if k == \\"Hit\\" or k == \\"Target\\" or k == \\"TargetSurface\\" then
                        local hit = nil
                        if cam and eR.workspace then
                            local ray = cam:ViewportPointToRay(pos().X, pos().Y)
                            hit = eR.workspace:Raycast(ray.Origin, ray.Direction * 1000)
                        end
                        if k == \\"Hit\\" then
                            if hit then return CF.new(hit.Position) end
                            return CF.new()
                        end
                        if k == \\"Target\\" then return hit and hit.Instance or nil end
                        return hit and hit.Normal or nil
                    end
                    return old(t, k)
                end
            end
            return mouse
        end
        M.GetJointCount = function() return 0 end
        M.SetPrimaryPartCFrame = function(_, cf) M.PivotTo(self, cf) end
        M.GetScale = function() return 1 end
        M.GetExtentsSize = function() return rawget(self, \\"__iprops\\").Size or V3.new(1, 1, 1) end
        M.GetBoundingBox = function()
            local p = rawget(self, \\"__iprops\\")
            local s = p.Size or V3.new(1, 1, 1)
            return p.CFrame or CF.new(), s
        end
        M.GetTouchingParts = function() return LUNR_FIDELITY.touch_pairs and LUNR_FIDELITY.touch_pairs[self] or {} end
        M.GetConnectedParts = function() return {} end
        M.GetRootPart = function()
            local p = rawget(self, \\"__parent\\")
            if p == nil then return nil end
            for _, c in ipairs(rawget(p, \\"__ikids\\")) do
                if rawget(c, \\"__iprops\\").Name == \\"HumanoidRootPart\\" then return c end
            end
            return nil
        end
        M.GetNetworkOwner = function() return eR.game:GetService(\\"Players\\").LocalPlayer end
        M.GetNetworkOwnershipAuto = function() return false end
        M.GetVelocityAtPosition = function() return rawget(self, \\"__iprops\\").AssemblyLinearVelocity or V3.new(0, 0, 0) end
        M.GetAngularVelocityAtPosition = function() return rawget(self, \\"__iprops\\").AssemblyAngularVelocity or V3.new(0, 0, 0) end
        M.ApplyImpulse = function(_, imp)
            if type(imp) == \\"table\\" and rawget(imp, \\"__dt\\") == \\"Vector3\\" then
                local p = rawget(self, \\"__iprops\\")
                local v = p.AssemblyLinearVelocity or V3.new(0, 0, 0)
                p.AssemblyLinearVelocity = v + imp
            end
        end
        M.ApplyAngularImpulse = function(_, imp)
            if type(imp) == \\"table\\" and rawget(imp, \\"__dt\\") == \\"Vector3\\" then
                local p = rawget(self, \\"__iprops\\")
                p.AssemblyAngularVelocity = (p.AssemblyAngularVelocity or V3.new(0, 0, 0)) + imp
            end
        end
        M.TranslateBy = function(_, delta)
            local p = rawget(self, \\"__iprops\\")
            if p.CFrame ~= nil then
                p.CFrame = p.CFrame + delta
                p.Position = p.CFrame.Position
            end
        end
        M.GetPrimaryPartCFrame = function() return M.GetPivot(self) end
        M.GetModelCFrame = function() return M.GetPivot(self) end
        M.GetModelSize = function() return M.GetExtentsSize(self) end
        M.GetBodyPartR15 = function(_, part)
            return eR.Instance.new(\\"Part\\")
        end
        M.GetAppliedDescription = function() return eR.Instance.new(\\"HumanoidDescription\\") end
        M.GetStateEnabled = function() return true end
        M.SetStateEnabled = function() end
        M.SetNetworkOwner = function() error(\\"SetNetworkOwner is not allowed on the client\\", 2) end
        M.SetNetworkOwnershipAuto = function() end
        M.ApplyDescription = function() end
        M.LoadAnimation = function()
            local track = eR.Instance.new(\\"AnimationTrack\\")
            return track
        end
        M.GetPlayingAnimationTracks = function() return {} end
        M.ChangeState = function(_, state)
            local p = rawget(self, \\"__iprops\\")
            p.HumanoidStateType = state
            rawset(self, \\"__stateClock\\", LUNR_FIDELITY.clock or 0)
            fire(self, \\"StateChanged\\", state, state)
            if tostring(state):find(\\"Jumping\\") then
                local char = rawget(self, \\"__parent\\")
                local root = nil
                if char ~= nil then
                    for _, c in ipairs(rawget(char, \\"__ikids\\")) do
                        if rawget(c, \\"__iprops\\").Name == \\"HumanoidRootPart\\" then root = c break end
                    end
                end
                if root then
                    local rp = rawget(root, \\"__iprops\\")
                    rp.Velocity = V3.new(0, 50, 0)
                    rp.AssemblyLinearVelocity = V3.new(0, 50, 0)
                    rawset(root, \\"__jumpFrames\\", 20)
                end
            end
        end
        M.GetState = function() return rawget(self, \\"__iprops\\").HumanoidStateType end
        M.TakeDamage = function(_, amount)
            if type(amount) ~= \\"number\\" then
                error(\\"Unable to cast value to number\\", 2)
            end
            local p = rawget(self, \\"__iprops\\")
            local maxh = tonumber(p.MaxHealth) or 100
            p.Health = math.max(0, math.min(maxh, (tonumber(p.Health) or maxh) - amount))
            fire(self, \\"HealthChanged\\", p.Health)
            fire(self, \\"Changed\\", \\"Health\\")
            if p.Health <= 0 then fire(self, \\"Died\\") end
            return nil
        end
        M.Move = function(_, dir)
            if not is_data(dir, \\"Vector3\\") then
                error(\\"invalid argument #1 to 'Move' (Vector3 expected)\\", 2)
            end
            local p = rawget(self, \\"__iprops\\")
            p.MoveDirection = dir
            p.__moveTarget = nil
            if dir.Magnitude > 0 then
                p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Running\\")
            end
        end
        M.MoveTo = function(_, pos, part)
            if not is_data(pos, \\"Vector3\\") then
                error(\\"invalid argument #1 to 'MoveTo' (Vector3 expected)\\", 2)
            end
            local p = rawget(self, \\"__iprops\\")
            p.__moveTarget = pos
            p.MoveToPoint = pos
            p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Running\\")
        end
        M.SetStateEnabled = function(_, state, enabled)            local store = rawget(self, \\"__stateEnabled\\")
            if type(store) ~= \\"table\\" then store = {}; rawset(self, \\"__stateEnabled\\", store) end
            store[tostring(state)] = enabled == true
        end
        M.GetStateEnabled = function(_, state)
            local store = rawget(self, \\"__stateEnabled\\")
            if type(store) == \\"table\\" and store[tostring(state)] ~= nil then
                return store[tostring(state)]
            end
            return true
        end
        M.GetAccessories = function() return {} end
        M.EquipTool = function() end
        M.UnequipTools = function() end
        M.GetStatus = function()
            local p = rawget(self, \\"__iprops\\")
            return {
                Health = p.Health, MaxHealth = p.MaxHealth,
                WalkSpeed = p.WalkSpeed, JumpPower = p.JumpPower,
            }
        end
        M.Move = function(_, dir) rawget(self, \\"__iprops\\").MoveDirection = dir end
        M.GetMoveVelocity = function() return V3.new(0, 0, 0) end
        M.Fire = function(_, ...) fire(self, \\"Event\\", ...) end
        M.Invoke = function(_, ...) return nil end
        M.ComputeAsync = function() end
        M.GetWaypoints = function() return {} end
        M.CheckOcclusionAsync = function() return 0 end
        M.IsLoaded = function() return true end
        M.Play = function() end
        M.Stop = function() end
        M.Pause = function() end
        M.AdjustSpeed = function() end
        M.AdjustWeight = function() end
        M.Resume = function() end
        M.GetMarkerReachedSignal = function(_, n) return pc_signal(self, \\"Marker-\\" .. tostring(n)) end
        M.GetKeyframeReachedSignal = function(_, n) return pc_signal(self, \\"Keyframe-\\" .. tostring(n)) end
        if cls == \\"RemoteEvent\\" or cls == \\"UnreliableRemoteEvent\\" or cls == \\"RemoteFunction\\" then
            local function sig_of(inst, name)
                local s = rawget(inst, \\"__isigs\\")
                return s and s[name]
            end
            local function local_player()
                local pl = eR.game and eR.game.GetService and eR.game:GetService(\\"Players\\")
                return pl and pl.LocalPlayer
            end
            M.FireServer = function(_, ...) return nil end
            M.FireClient = function(_, player, ...)
                if player ~= nil and player == local_player() then
                    local s = sig_of(self, \\"OnClientEvent\\")
                    if type(s) == \\"table\\" and type(rawget(s, \\"_fire\\")) == \\"function\\" then
                        s._fire(s, ...)
                    end
                end
                return nil
            end
            M.FireAllClients = function(_, ...)
                local s = sig_of(self, \\"OnClientEvent\\")
                if type(s) == \\"table\\" and type(rawget(s, \\"_fire\\")) == \\"function\\" then
                    s._fire(s, ...)
                end
                return nil
            end
            M.InvokeServer = function(_, ...)
                LUNR_FIDELITY.network_yield(0.05)
                local handler = LUNR_FIDELITY.server_invoke and LUNR_FIDELITY.server_invoke[self]
                if type(handler) == \\"function\\" then return handler(...) end
                if handler ~= nil then return handler end
                return nil
            end
            M.InvokeClient = function(_, player, ...)
                local cb = rawget(self, \\"__on_client_invoke\\")
                if type(cb) == \\"function\\" then
                    LUNR_FIDELITY.network_yield(0.05)
                    return cb(player, ...)
                end
                return nil
            end
        end
        if cls == \\"BindableFunction\\" then
            M.Invoke = function(_, ...)
                local cb = rawget(self, \\"__on_invoke\\")
                if type(cb) == \\"function\\" then return cb(...) end
                error(\\"BindableFunction has no OnInvoke callback\\", 2)
            end
        end
        if cls == \\"BindableEvent\\" then
            M.Fire = function(_, ...)
                local s = rawget(self, \\"__isigs\\") and rawget(self, \\"__isigs\\").Event
                if type(s) == \\"table\\" and type(rawget(s, \\"_fire\\")) == \\"function\\" then s._fire(s, ...) end
            end
        end
        return M
    end

    wrap = function(inst, cls)
        if type(inst) ~= \\"table\\" or not is_inst(inst) or rawget(inst, \\"__iw\\") then return inst end
        cls = cls or \\"Instance\\"
        rawset(inst, \\"__iw\\", true)
        rawset(inst, \\"__cls\\", cls)
        local props = {}
        rawset(inst, \\"__iprops\\", props)
        rawset(inst, \\"__ikids\\", {})
        rawset(inst, \\"__isigs\\", {})
        rawset(inst, \\"__ipcsigs\\", {})
        rawset(inst, \\"__attrs\\", {})
        rawset(inst, \\"__methods\\", new_methods(inst, cls))

        local d = defaults(cls)
        for k, v in pairs(d) do
            if k ~= \\"Parent\\" then props[k] = v end
        end
        -- remove display-layer raw fields so writes always run validation
        for k in pairs(d) do rawset(inst, k, nil) end
        rawset(inst, \\"Name\\", nil)
        rawset(inst, \\"ClassName\\", nil)
        rawset(inst, \\"Parent\\", nil)
        rawset(inst, \\"__parent\\", nil)
        rawset(inst, \\"Character\\", nil)
        rawset(inst, \\"IsLoaded\\", nil)
        for _, names in pairs(CLASS_SIGNALS) do
            for _, n in ipairs(names) do rawset(inst, n, nil) end
        end

        local mt = {}

        local function get_sig(name)
            local store = rawget(inst, \\"__isigs\\")
            local s = store[name]
            if not s then
                s = Signal(tostring(cls) .. \\".\\" .. tostring(name))
                store[name] = s
            end
            return s
        end

        local sig_lookup = {}
        for _, n in ipairs(COMMON_SIGNALS) do sig_lookup[n] = true end
        for _, n in ipairs(CLASS_SIGNALS[cls] or {}) do sig_lookup[n] = true end
        local chain = HIER[cls] or {}
        for _, c in ipairs(chain) do
            for _, n in ipairs(CLASS_SIGNALS[c] or {}) do sig_lookup[n] = true end
        end

        local function member_msg(self, k)
            local cls = rawget(self, \\"__cls\\") or \\"Instance\\"
            local p = rawget(self, \\"__iprops\\")
            local nm = (p and p.Name) or cls
            return tostring(k) .. \\" is not a valid member of \\" .. cls .. ' \\"' .. tostring(nm) .. '\\"'
        end
        local function bad_assign(k, expect, v)
            local got = type(v)
            if got == \\"table\\" then
                local dt = rawget(v, \\"__dt\\")
                if dt ~= nil then
                    got = dt
                elseif rawget(v, \\"__type\\") == \\"EnumItem\\" then
                    got = \\"EnumItem\\"
                elseif rawget(v, \\"__instance\\") or rawget(v, \\"__type\\") == \\"Instance\\" then
                    got = \\"Instance\\"
                end
            end
            error(\\"Unable to assign property \\" .. tostring(k) .. \\". \\" .. tostring(expect) .. \\" expected, got \\" .. got, 0)
        end

        mt.__index = function(self, k)
            if type(k) ~= \\"string\\" then
                error(\\"attempt to index Instance with \\" .. type(k), 2)
            end
            local p = rawget(self, \\"__iprops\\")
            local v = p[k]
            if v ~= nil then return v end
            if k == \\"Name\\" then return rawget(self, \\"__cls\\") or \\"Instance\\" end
            if k == \\"ClassName\\" then return rawget(self, \\"__cls\\") or \\"Instance\\" end
            if k == \\"Parent\\" then return rawget(self, \\"__parent\\") end
            if k == \\"Archivable\\" then return true end
            if k == \\"OnInvoke\\" then return rawget(self, \\"__on_invoke\\") end
            if k == \\"OnClientInvoke\\" or k == \\"OnServerInvoke\\" then return rawget(self, \\"__on_client_invoke\\") end
            local m = rawget(self, \\"__methods\\")[k]
            if m then
                LUNR_FIDELITY.namecall_method = k
                return m
            end
            if sig_lookup[k] then return get_sig(k) end
            if LUNR_ALL_PROP_KEYS[k] then return nil end
            if k == \\"ClassName\\" or k == \\"Name\\" or k == \\"Parent\\" then return nil end
            local __k_cls = rawget(self, \\"__cls\\")
            if __k_cls == \\"DataModel\\" or __k_cls == \\"game\\" or __k_cls == \\"Game\\" or __k_cls == \\"GameDataModel\\" then
                local mtab = rawget(self, \\"__methods\\")
                local gs = rawget(self, \\"GetService\\") or (type(mtab) == \\"table\\" and mtab.GetService) or nil
                if type(gs) == \\"function\\" then
                    if k == \\"HttpGet\\" or k == \\"HttpGetAsync\\" or k == \\"HttpPost\\" or k == \\"HttpPostAsync\\" then
                        local oks, hs = pcall(gs, self, \\"HttpService\\")
                        if oks and type(hs) == \\"table\\" then
                            local meth = (k == \\"HttpPost\\" or k == \\"HttpPostAsync\\") and \\"PostAsync\\" or \\"GetAsync\\"
                            local fn = hs[meth]
                            if type(fn) == \\"function\\" then
                                return function(_, url, ...) return fn(hs, url, ...) end
                            end
                        end
                    end
                    local ok, svc = pcall(gs, self, k)
                    if ok and svc ~= nil then return svc end
                end
            end
            error(member_msg(self, k), 0)
        end

        mt.__newindex = function(self, k, v)
            if type(k) ~= \\"string\\" then
                error(\\"Attempt to index Instance with invalid key\\", 2)
            end
            if k == \\"ClassName\\" then
                error(\\"Unable to assign property ClassName. Property is read-only\\", 2)
            end
            if k == \\"OnInvoke\\" then
                if v ~= nil and type(v) ~= \\"function\\" then
                    error(\\"Unable to assign property OnInvoke. Function expected\\", 2)
                end
                rawset(self, \\"__on_invoke\\", v)
                return
            end
            if k == \\"OnClientInvoke\\" or k == \\"OnServerInvoke\\" then
                if v ~= nil and type(v) ~= \\"function\\" then
                    error(\\"Unable to assign property \\" .. k .. \\". Function expected\\", 2)
                end
                rawset(self, \\"__on_client_invoke\\", v)
                return
            end
            if k == \\"OnClientEvent\\" or k == \\"OnServerEvent\\" then
                error(\\"Unable to assign property \\" .. k .. \\". Property is read-only\\", 2)
            end
            if k == \\"IsLoaded\\" or (k == \\"Parent\\" and rawget(self, \\"__no_parent\\")) then
                error(\\"Unable to assign property \\" .. k .. \\". Property is read-only\\", 2)
            end
            if k == \\"Parent\\" then return set_parent(self, v) end
            if k == \\"Name\\" then
                if type(v) ~= \\"string\\" then error(\\"Name must be a string\\", 2) end
                rawget(self, \\"__iprops\\").Name = v
                fire(self, \\"Changed\\", \\"Name\\", v)
                return
            end
            if k == \\"Archivable\\" then
                if type(v) ~= \\"boolean\\" then error(\\"Archivable must be a boolean\\", 2) end
                rawget(self, \\"__iprops\\").Archivable = v
                return
            end
            local p = rawget(self, \\"__iprops\\")
            local _gcls = rawget(self, \\"__cls\\")
            local _gui_pos = _gcls == \\"Frame\\" or _gcls == \\"TextLabel\\" or _gcls == \\"TextButton\\"
                or _gcls == \\"ImageLabel\\" or _gcls == \\"ImageButton\\" or _gcls == \\"TextBox\\"
                or _gcls == \\"ScrollingFrame\\" or _gcls == \\"ViewportFrame\\" or _gcls == \\"CanvasGroup\\"
                or _gcls == \\"VideoFrame\\" or _gcls == \\"SurfaceGui\\" or _gcls == \\"BillboardGui\\"
                or _gcls == \\"ScreenGui\\" or _gcls == \\"GuiObject\\"
            if k == \\"Position\\" and _gui_pos then
                if not is_data(v, \\"UDim2\\") then bad_assign(k, \\"UDim2\\", v) end
                p[k] = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Position\\" or k == \\"Orientation\\" then
                if not is_data(v, \\"Vector3\\") then
                    bad_assign(k, \\"Vector3\\", v)
                end
                p[k] = v
                if k == \\"Position\\" and p.CFrame ~= nil then
                    local r = p.CFrame.Rotation
                    p.CFrame = CF.new(v) * r
                end
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"CFrame\\" then
                if not is_data(v, \\"CFrame\\") then
                    bad_assign(k, \\"CFrame\\", v)
                end
                p.CFrame = v
                p.Position = v.Position
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Size\\" then
                local want_udim = p.Size ~= nil and is_data(p.Size, \\"UDim2\\")
                if want_udim then
                    if not is_data(v, \\"UDim2\\") then bad_assign(k, \\"UDim2\\", v) end
                elseif not is_data(v, \\"Vector3\\") then
                    bad_assign(k, \\"Vector3\\", v)
                end
                p.Size = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Color\\" then
                if not is_data(v, \\"Color3\\") then bad_assign(k, \\"Color3\\", v) end
                if v.r > 1 or v.g > 1 or v.b > 1 or v.r < 0 or v.g < 0 or v.b < 0 then
                    error(\\"Color3 is out of range\\", 2)
                end
                p.Color = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Transparency\\" then
                if type(v) ~= \\"number\\" then bad_assign(k, \\"number\\", v) end
                p.Transparency = math.clamp and math.clamp(v, 0, 1) or math.max(0, math.min(1, v))
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Anchored\\" or k == \\"CanCollide\\" or k == \\"CanTouch\\" or k == \\"CanQuery\\"
                or k == \\"Massless\\" or k == \\"CastShadow\\" or k == \\"Visible\\" or k == \\"Enabled\\"
                or k == \\"Locked\\" then
                if type(v) ~= \\"boolean\\" then bad_assign(k, \\"boolean\\", v) end
                p[k] = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Text\\" or k == \\"PlaceholderText\\" then
                if type(v) ~= \\"string\\" then bad_assign(k, \\"string\\", v) end
                p[k] = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"Value\\" then
                p.Value = v
                fire(self, \\"Changed\\", \\"Value\\", v)
                return
            end
            if k == \\"WaterWaveSpeed\\" then
                if type(v) ~= \\"number\\" then bad_assign(k, \\"number\\", v) end
                p[k] = math.max(0, math.min(100, v))
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"CameraMinZoomDistance\\" or k == \\"CameraMaxZoomDistance\\" then
                if type(v) ~= \\"number\\" then bad_assign(k, \\"number\\", v) end
                if v < 0 then error(\\"Unable to assign property \\" .. k .. \\". Value is out of range\\", 2) end
                p[k] = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            if k == \\"SelectedObject\\" or k == \\"SelectedCoreObject\\" then
                if v ~= nil and not is_inst(v) then
                    error(\\"Unable to assign property \\" .. k .. \\". Instance expected, got \\" .. type(v), 2)
                end
                if v ~= nil and rawget(v, \\"__destroyed\\") then
                    error(\\"Unable to assign property \\" .. k .. \\". The instance is destroyed.\\", 2)
                end
                p[k] = v
                fire(self, \\"Changed\\", k, v)
                return
            end
            -- generic typed assignment against the current default
            local current = p[k]
            if current ~= nil then
                local tc, tv = type(current), type(v)
                if tc == \\"number\\" and tv ~= \\"number\\" then
                    bad_assign(k, \\"number\\", v)
                elseif tc == \\"boolean\\" and tv ~= \\"boolean\\" then
                    bad_assign(k, \\"boolean\\", v)
                elseif tc == \\"string\\" and tv ~= \\"string\\" then
                    bad_assign(k, \\"string\\", v)
                elseif tc == \\"table\\" and rawget(current, \\"__type\\") == \\"EnumItem\\" then
                    if tv ~= \\"table\\" or rawget(v, \\"__type\\") ~= \\"EnumItem\\" then
                        local want = \\"EnumItem\\"
                        local oks, ts = pcall(tostring, current)
                        if oks and type(ts) == \\"string\\" then
                            local e = ts:match(\\"^(Enum%.[%w_]+)%.\\")
                            if e then want = e end
                        end
                        bad_assign(k, want, v)
                    end
                elseif tc == \\"table\\" and rawget(current, \\"__dt\\") ~= nil then
                    if tv ~= \\"table\\" or rawget(v, \\"__dt\\") ~= rawget(current, \\"__dt\\") then
                        bad_assign(k, rawget(current, \\"__dt\\"), v)
                    end
                end
            end
            if p[k] == nil and not LUNR_ALL_PROP_KEYS[k] then
                if rawget(self, \\"__methods\\")[k] or sig_lookup[k] then
                    error(\\"Unable to assign property \\" .. k .. \\". Property is read-only\\", 0)
                end
                error(member_msg(self, k), 0)
            end
            p[k] = v
            fire(self, \\"Changed\\", k, v)
        end

        mt.__tostring = function(self)
            local p = rawget(self, \\"__iprops\\")
            return tostring(p and p.Name or rawget(self, \\"__cls\\") or \\"Instance\\")
        end
        mt.__eq = function(a, b) return rawequal(a, b) end

        setmetatable(inst, mt)
        LIVE[#LIVE + 1] = inst
        return inst
    end
    LUNR_FIDELITY.wrap_instance = wrap
    local function make_plain(cls)
        return wrap({ __instance = true, __type = \\"Instance\\" }, cls)
    end
    LUNR_FIDELITY.make_instance = make_plain

    -- â”€â”€ Instance.new â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    -- classes the display layer does not list explicitly
    local KNOWN_CLASSES = {}
    for n in ([[DepthOfFieldEffect ForceField SpringConstraint Atmosphere SunRaysEffect BlurEffect ColorCorrectionEffect
        Sky Clouds Path Tween AnimationTrack AnimationController Trail Beam Highlight Explosion ParticleEmitter
        Fire Smoke Sparkles SoundGroup EchoSoundEffect EqualizerSoundEffect DistortionSoundEffect
        PitchShiftSoundEffect FlangeSoundEffect ChorusSoundEffect CompressorSoundEffect TremoloSoundEffect
        ReverbSoundEffect SurfaceAppearance Decal Texture SpecialMesh CylinderMesh BlockMesh FileMesh
        RopeConstraint RodConstraint HingeConstraint BallSocketConstraint UniversalConstraint
        PrismaticConstraint PlanarConstraint ConeConstraint NoCollisionConstraint Motor6D Weld
        CylindricalConstraint
        ManualWeld Snap DollHinge Motor Stick
        BodyColors Shirt Pants CharacterMesh Accoutrement Accessory Hat UIGradient UICorner UIPadding
        UIListLayout UIGridLayout UIPageLayout UIScale UIStroke BillboardGui SurfaceGui CanvasGroup
        ViewportFrame ClickDetector ProximityPrompt Attachment Bone WeldConstraint AlignPosition
        AlignOrientation LinearVelocity AngularVelocity VectorForce BodyForce BodyGyro BodyPosition
        BodyVelocity BodyAngularVelocity BodyThrust RocketPropulsion RayValue BrickColorValue
        CFrameValue Color3Value Vector3Value IntConstrainedValue Sky ViewportFrame WorldModel
        PointLight SpotLight SurfaceLight IntValue StringValue NumberValue BoolValue ObjectValue
        Vector2Value UISizeConstraint UIScale UIPadding UICorner UIStroke UIListLayout UIGridLayout
        UIAspectRatioConstraint UITextSizeConstraint UIPageLayout UITableLayout UITextTruncate
        ScrollingFrame CanvasGroup ScreenGui SurfaceGui BillboardGui Frame TextLabel TextButton
        TextBox ImageLabel ImageButton ViewportFrame Folder Model Part Seat VehicleSeat
        HumanoidRootPart HopperBin SphereMesh Hinge Configuration Message MessageLabel]]):gmatch(\\"%S+\\") do
        KNOWN_CLASSES[n] = true
    end
    local base_new = eR.Instance and rawget(eR.Instance, \\"new\\")
    if type(base_new) == \\"function\\" then
        rawset(eR.Instance, \\"new\\", function(cls, parent)
            local ok, inst = pcall(base_new, cls, parent)
            if not ok then
                if not KNOWN_CLASSES[tostring(cls)] then
                    error(\\"Unable to create an Instance of type '\\" .. tostring(cls) .. \\"'\\", 2)
                end
                inst = make_plain(tostring(cls))
            elseif type(inst) ~= \\"table\\" then
                inst = make_plain(tostring(cls))
            end
            inst = wrap(inst, tostring(cls))
            if parent ~= nil and rawget(inst, \\"__iprops\\") ~= nil then
                set_parent(inst, parent)
            end
            return inst
        end)
    end

    -- â”€â”€ physics + signal step â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    local step_count = 0
    local TWEENS = {}
    rawset(LUNR_FIDELITY, \\"__tweens\\", TWEENS)
    LUNR_FIDELITY.step_signals = {}
    LUNR_FIDELITY.network_yield = function(seconds)
        local tk = eR.task
        if type(tk) == \\"table\\" and type(tk.wait) == \\"function\\" then
            tk.wait(seconds or 0.05)
        end
    end
    LUNR_FIDELITY.step = function(dt)
        step_count = step_count + 1
        dt = tonumber(dt) or (1 / 60)
        LUNR_FIDELITY.clock = (LUNR_FIDELITY.clock or 0) + dt
        local grav = 196.2
        local ws_inst = eR.workspace
        if type(ws_inst) == \\"table\\" then
            local okg, gv = pcall(function() return ws_inst.Gravity end)
            if okg and type(gv) == \\"number\\" then grav = gv end
        end
        for i = #LIVE, 1, -1 do
            local inst = LIVE[i]
            local p = rawget(inst, \\"__iprops\\")
            if not p then
                table.remove(LIVE, i)
            elseif p.Velocity and p.CFrame and rawget(inst, \\"__parent\\") ~= nil and p.Anchored == false then
                local par = rawget(inst, \\"__parent\\")
                local held = false
                if par ~= nil and rawget(par, \\"__cls\\") == \\"Model\\" then
                    for _, c in ipairs(rawget(par, \\"__ikids\\")) do
                        if rawget(c, \\"__cls\\") == \\"Humanoid\\" then held = true break end
                    end
                end
                local jump_frames = rawget(inst, \\"__jumpFrames\\")
                if held and not (jump_frames and jump_frames > 0) then
                    p.Velocity = V3.new(0, 0, 0)
                    p.AssemblyLinearVelocity = V3.new(0, 0, 0)
                else
                    if jump_frames then rawset(inst, \\"__jumpFrames\\", jump_frames - 1) end
                    local v = p.Velocity
                    v = V3.new(v.X, v.Y - grav * dt, v.Z)
                    p.Velocity = v
                    p.AssemblyLinearVelocity = v
                    local pos = p.Position
                    local np = V3.new(pos.X + v.X * dt, pos.Y + v.Y * dt, pos.Z + v.Z * dt)
                    p.Position = np
                    p.CFrame = CF.new(np) * p.CFrame.Rotation
                end
            end
        end
        -- humanoid state machine, movement, health, respawn -----------------
        for i = 1, #LIVE do
            local inst = LIVE[i]
            if rawget(inst, \\"__cls\\") == \\"Humanoid\\" then
                local p = rawget(inst, \\"__iprops\\")
                local char = rawget(inst, \\"__parent\\")
                if p and char ~= nil then
                    local root = nil
                    for _, c in ipairs(rawget(char, \\"__ikids\\") or {}) do
                        local cp = rawget(c, \\"__iprops\\")
                        if cp and cp.Name == \\"HumanoidRootPart\\" then root = c break end
                    end
                    local rp = root and rawget(root, \\"__iprops\\") or nil
                    local clk = LUNR_FIDELITY.clock or 0
                    local tgt = p.__moveTarget
                    if tgt ~= nil and rp ~= nil then
                        local cur = rp.Position
                        local flat = V3.new(tgt.X - cur.X, 0, tgt.Z - cur.Z)
                        local dist = math.sqrt(flat.X * flat.X + flat.Z * flat.Z)
                        local speed = tonumber(p.WalkSpeed) or 16
                        if dist <= speed * dt or dist < 0.05 then
                            rp.Position = V3.new(tgt.X, cur.Y, tgt.Z)
                            rp.CFrame = CF.new(rp.Position) * rp.CFrame.Rotation
                            p.__moveTarget = nil
                            p.MoveDirection = V3.new(0, 0, 0)
                            p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Running\\")
                            pcall(fire, inst, \\"MoveToFinished\\", true)
                        else
                            local ux, uz = flat.X / dist, flat.Z / dist
                            rp.Position = V3.new(cur.X + ux * speed * dt, cur.Y, cur.Z + uz * speed * dt)
                            rp.CFrame = CF.new(rp.Position) * rp.CFrame.Rotation
                            p.MoveDirection = V3.new(ux, 0, uz)
                            p.MoveToPoint = tgt
                        end
                    end
                    local st = tostring(p.HumanoidStateType)
                    local sc = rawget(inst, \\"__stateClock\\") or clk
                    if st:find(\\"Jumping\\") then
                        if clk - sc > 0.15 then
                            p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Freefall\\")
                            rawset(inst, \\"__stateClock\\", clk)
                        end
                    elseif st:find(\\"Freefall\\") then
                        if clk - sc > 0.55 then
                            p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Landed\\")
                            rawset(inst, \\"__stateClock\\", clk)
                            pcall(fire, inst, \\"Landed\\")
                        end
                    elseif st:find(\\"Landed\\") then
                        if clk - sc > 0.1 then
                            p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Running\\")
                            rawset(inst, \\"__stateClock\\", clk)
                        end
                    end
                    local hp = tonumber(p.Health) or 0
                    local mx = tonumber(p.MaxHealth) or 100
                    if hp > 0 and hp < mx then
                        local nh = math.min(mx, hp + dt)
                        if nh ~= hp then
                            p.Health = nh
                            pcall(fire, inst, \\"HealthChanged\\", nh)
                        end
                    elseif hp <= 0 then
                        if not rawget(inst, \\"__deadFired\\") then
                            rawset(inst, \\"__deadFired\\", true)
                            p.HumanoidStateType = enum(\\"HumanoidStateType\\", \\"Dead\\")
                            pcall(fire, inst, \\"Died\\")
                            rawset(inst, \\"__respawnAt\\", clk + 5)
                        end
                    end
                    local ra = rawget(inst, \\"__respawnAt\\")
                    if ra ~= nil and clk >= ra then
                        rawset(inst, \\"__respawnAt\\", nil)
                        local pl = nil
                        local node = char
                        while node ~= nil do
                            if rawget(node, \\"__cls\\") == \\"Player\\" then pl = node break end
                            node = rawget(node, \\"__parent\\")
                        end
                        if pl ~= nil and type(LUNR_FIDELITY.build_character) == \\"function\\" then
                            local sig = rawget(pl, \\"__isigs\\") and rawget(pl, \\"__isigs\\").CharacterRemoving
                            if sig then pcall(fire, pl, \\"CharacterRemoving\\", char) end
                            set_parent(char, nil)
                            LUNR_FIDELITY.build_character(pl, V3.new(0, 5, 50))
                        end
                    end
                end
            end
        end
        local sigs = LUNR_FIDELITY.step_signals
        -- touch / contact tracking -----------------------------------------
        if LUNR_FIDELITY.__touch_wanted then
        local parts = {}
        for i = 1, #LIVE do
            local inst = LIVE[i]
            local p = rawget(inst, \\"__iprops\\")
            if p and p.Size and p.Position and p.CanTouch ~= false
                and rawget(inst, \\"__parent\\") ~= nil and rawget(inst, \\"__cls\\") ~= \\"Terrain\\" then
                parts[#parts + 1] = inst
            end
        end
        local prev_touch = LUNR_FIDELITY.touch_pairs
        if type(prev_touch) ~= \\"table\\" then prev_touch = {}; LUNR_FIDELITY.touch_pairs = prev_touch end
        local now_touch = {}
        for i = 1, #parts do
            for j = i + 1, #parts do
                local a, b = parts[i], parts[j]
                local pa, pb = rawget(a, \\"__iprops\\"), rawget(b, \\"__iprops\\")
                local dx = pa.Position.X - pb.Position.X
                local dy = pa.Position.Y - pb.Position.Y
                local dz = pa.Position.Z - pb.Position.Z
                local overlap = math.abs(dx) < (pa.Size.X + pb.Size.X) / 2
                    and math.abs(dy) < (pa.Size.Y + pb.Size.Y) / 2
                    and math.abs(dz) < (pa.Size.Z + pb.Size.Z) / 2
                local ma = now_touch[a]
                if not ma then ma = {}; now_touch[a] = ma end
                local was = prev_touch[a] and prev_touch[a][b] == true
                if overlap then
                    ma[b] = true
                    if not was then
                        pcall(fire, a, \\"Touched\\", b)
                        pcall(fire, b, \\"Touched\\", a)
                    end
                elseif was then
                    pcall(fire, a, \\"TouchEnded\\", b)
                    pcall(fire, b, \\"TouchEnded\\", a)
                end
            end
        end
        LUNR_FIDELITY.touch_pairs = now_touch
        end
        for i = 1, #sigs do
            local entry = sigs[i]
            local sig = entry[1]
            local f = rawget(sig, \\"_fire\\")
            if type(f) == \\"function\\" then
                local d = 1 / 60 + ((step_count + i) % 5) * 0.0001
                pcall(f, sig, d)
            end
        end
        -- tweens
        for i = #TWEENS, 1, -1 do
            local tw = TWEENS[i]
            if not rawget(tw, \\"__active\\") then
                table.remove(TWEENS, i)
            else
                local elapsed = (LUNR_FIDELITY.clock or 0) - (rawget(tw, \\"__start\\") or 0)
                local dur = rawget(tw, \\"__duration\\") or 0
                local a = dur <= 0 and 1 or math.min(1, elapsed / dur)
                local goal = rawget(tw, \\"__goal\\") or {}
                local from = rawget(tw, \\"__from\\") or {}
                local inst = rawget(tw, \\"__inst\\")
                for k, target in pairs(goal) do
                    local s = from[k]
                    if a >= 1 then
                        inst[k] = target
                    elseif type(target) == \\"number\\" and type(s) == \\"number\\" then
                        inst[k] = s + (target - s) * a
                    elseif type(target) == \\"table\\" and rawget(target, \\"__dt\\") == \\"UDim2\\" and s then
                        inst[k] = U2.new(s.xs + (target.xs - s.xs) * a, s.xo + (target.xo - s.xo) * a,
                            s.ys + (target.ys - s.ys) * a, s.yo + (target.yo - s.yo) * a)
                    elseif type(target) == \\"table\\" and rawget(target, \\"__dt\\") == \\"Vector3\\" and s then
                        inst[k] = V3.new(s.X + (target.X - s.X) * a, s.Y + (target.Y - s.Y) * a,
                            s.Z + (target.Z - s.Z) * a)
                    end
                end
                if a >= 1 then
                    rawset(tw, \\"__active\\", false)
                    table.remove(TWEENS, i)
                    local comp = rawget(tw, \\"__completed\\")
                    if comp then pcall(function() comp._fire(comp, Enum and Enum.PlaybackState and Enum.PlaybackState.Completed) end) end
                end
            end
        end
    end

    -- â”€â”€ services: decorate the dumper wrappers in place â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    local E2 = eR.Enum
    local function enum2(name, item) local en = E2 and E2[name]; return en and en[item] or nil end
    local function method(tbl, name, fn) rawset(tbl, name, fn) end

    local function LUNR_json_decode(s)
        s = tostring(s)
        local pos = 1
        local function ws() while pos <= #s and s:sub(pos, pos):match(\\"%s\\") do pos = pos + 1 end end
        local parse_value
        local function parse_string()
            pos = pos + 1
            local out = {}
            while pos <= #s do
                local c = s:sub(pos, pos)
                if c == '\\"' then pos = pos + 1 return table.concat(out) end
                if c == \\"\\\\\\" then
                    local n = s:sub(pos + 1, pos + 1)
                    local m = {n = \\"\\n\\", r = \\"\\r\\", t = \\"\\t\\", b = \\"\b\\", f = \\"\f\\", [\\"/\\"] = \\"/\\", ['\\"'] = '\\"', [\\"\\\\\\"] = \\"\\\\\\"}
                    if n == \\"u\\" then
                        local cp = tonumber(s:sub(pos + 2, pos + 5), 16) or 0xFFFD
                        pos = pos + 6
                        if cp >= 0xD800 and cp <= 0xDBFF and s:sub(pos, pos + 1) == \\"\\\\u\\" then
                            local lo = tonumber(s:sub(pos + 2, pos + 5), 16)
                            if lo and lo >= 0xDC00 and lo <= 0xDFFF then
                                cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00)
                                pos = pos + 6
                            end
                        end
                        local bytes
                        if cp < 0x80 then
                            bytes = string.char(cp)
                        elseif cp < 0x800 then
                            bytes = string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40)
                        elseif cp < 0x10000 then
                            bytes = string.char(0xE0 + math.floor(cp / 0x1000),
                                0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
                        else
                            bytes = string.char(0xF0 + math.floor(cp / 0x40000),
                                0x80 + math.floor(cp / 0x1000) % 0x40,
                                0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
                        end
                        out[#out + 1] = bytes
                    else
                        out[#out + 1] = m[n] or n
                        pos = pos + 2
                    end
                else
                    out[#out + 1] = c
                    pos = pos + 1
                end
            end
            error(\\"unterminated string\\")
        end
        local function parse_array()
            pos = pos + 1
            local arr, n = {}, 0
            ws()
            if s:sub(pos, pos) == \\"]\\" then pos = pos + 1 return arr end
            while pos <= #s do
                n = n + 1
                arr[n] = parse_value()
                ws()
                local c = s:sub(pos, pos)
                if c == \\"]\\" then pos = pos + 1 return arr end
                pos = pos + 1
                ws()
            end
            error(\\"unterminated array\\")
        end
        local function parse_object()
            pos = pos + 1
            local obj = {}
            ws()
            if s:sub(pos, pos) == \\"}\\" then pos = pos + 1 return obj end
            while pos <= #s do
                local k = parse_string()
                ws()
                pos = pos + 1
                ws()
                obj[k] = parse_value()
                ws()
                if s:sub(pos, pos) == \\"}\\" then pos = pos + 1 return obj end
                pos = pos + 1
                ws()
            end
            error(\\"unterminated object\\")
        end
        parse_value = function()
            ws()
            local c = s:sub(pos, pos)
            if c == '\\"' then return parse_string() end
            if c == \\"[\\" then return parse_array() end
            if c == \\"{\\" then return parse_object() end
            if c == \\"t\\" then pos = pos + 4 return true end
            if c == \\"f\\" then pos = pos + 5 return false end
            if c == \\"n\\" then pos = pos + 4 return nil end
            local start = pos
            while pos <= #s and s:sub(pos, pos):match(\\"[-+%d%.eE]\\") do pos = pos + 1 end
            return tonumber(s:sub(start, pos - 1))
        end
        return parse_value()
    end

    local function LUNR_json_encode(value)
        local seen = {}
        local function enc(v)
            local tv = type(v)
            if v == nil then return \\"null\\" end
            if tv == \\"boolean\\" then return v and \\"true\\" or \\"false\\" end
            if tv == \\"number\\" then
                if v ~= v or v == math.huge or v == -math.huge then
                    error(\\"Unable to serialize value: invalid number\\", 2)
                end
                if v == math.floor(v) and math.abs(v) < 1e15 then
                    return string.format(\\"%d\\", v)
                end
                return string.format(\\"%.14g\\", v)
            end
            if tv == \\"string\\" then
                local out = v:gsub('[%z\1-\31\\\\\\"]', function(c)
                    local map = { ['\\"'] = '\\\\\\"', [\\"\\\\\\"] = \\"\\\\\\\\\\", [\\"\b\\"] = \\"\\\\b\\",
                        [\\"\f\\"] = \\"\\\\f\\", [\\"\\n\\"] = \\"\\\\\n\\", [\\"\\r\\"] = \\"\\\\\r\\", [\\"\\t\\"] = \\"\\\\\t\\" }
                    return map[c] or string.format(\\"\\\\u%04x\\", c:byte())
                end)
                return '\\"' .. out .. '\\"'
            end
            if tv == \\"table\\" then
                if seen[v] then return \\"null\\" end
                seen[v] = true
                local key_count, max_index, is_array = 0, 0, true
                for k in pairs(v) do
                    key_count = key_count + 1
                    if type(k) == \\"number\\" and k >= 1 and k == math.floor(k) then
                        if k > max_index then max_index = k end
                    else
                        is_array = false
                    end
                end
                local parts = {}
                if is_array and key_count == max_index then
                    for i = 1, max_index do parts[i] = enc(v[i]) end
                    seen[v] = nil
                    return \\"[\\" .. table.concat(parts, \\",\\") .. \\"]\\"
                end
                local keys = {}
                for k in pairs(v) do keys[#keys + 1] = k end
                table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
                for i, k in ipairs(keys) do
                    parts[i] = enc(tostring(k)) .. \\":\\" .. enc(v[k])
                end
                seen[v] = nil
                return \\"{\\" .. table.concat(parts, \\",\\") .. \\"}\\"
            end
            return \\"null\\"
        end
        return enc(value)
    end
    LUNR_FIDELITY.json_decode = LUNR_json_decode
    LUNR_FIDELITY.json_encode = LUNR_json_encode
    -- IP/privacy-sensitive lookups are answered with stable documentation data
    -- instead of being blocked, so scripts keep running.
    local IP_HOSTS = {
        \\"ipify%.org\\", \\"ipinfo%.io\\", \\"ipapi%.co\\", \\"ip%-api%.com\\", \\"ipwho%.is\\",
        \\"icanhazip%.com\\", \\"ifconfig%.me\\", \\"myip%.com\\", \\"myexternalip%.com\\",
        \\"checkip%.amazonaws%.com\\", \\"ip%.seeip%.org\\", \\"api%.myip%.com\\",
        \\"geoip%.\\", \\"freegeoip%.\\", \\"ipgeolocation%.io\\", \\"ipstack%.com\\",
    }
    LUNR_FIDELITY.is_ip_lookup = function(url)
        local u = tostring(url):lower()
        for _, pat in ipairs(IP_HOSTS) do
            if u:find(pat) then return true end
        end
        return false
    end
    LUNR_FIDELITY.fake_ip_body = function(url)
        local u = tostring(url):lower()
        if u:find(\\"ipinfo%.io\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"hostname\\":\\"client-42.example.net\\",\\"city\\":\\"Seattle\\",\\"region\\":\\"Washington\\",\\"country\\":\\"US\\",\\"loc\\":\\"47.6062,-122.3321\\",\\"org\\":\\"AS15169 Example Networks\\",\\"postal\\":\\"98101\\",\\"timezone\\":\\"America/Los_Angeles\\",\\"readme\\":\\"https://ipinfo.io/missingauth\\"}'
        elseif u:find(\\"ipwho%.is\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"success\\":true,\\"type\\":\\"IPv4\\",\\"continent\\":\\"North America\\",\\"continent_code\\":\\"NA\\",\\"country\\":\\"United States\\",\\"country_code\\":\\"US\\",\\"region\\":\\"Washington\\",\\"region_code\\":\\"WA\\",\\"city\\":\\"Seattle\\",\\"latitude\\":47.6062,\\"longitude\\":-122.3321,\\"is_eu\\":false,\\"postal\\":\\"98101\\",\\"timezone\\":{\\"id\\":\\"America/Los_Angeles\\",\\"abbr\\":\\"PST\\",\\"is_dst\\":false},\\"connection\\":{\\"asn\\":15169,\\"org\\":\\"Example Networks\\",\\"isp\\":\\"Example Networks\\",\\"domain\\":\\"example.net\\"},\\"timezone_gmt\\":\\"GMT-8\\"}'
        elseif u:find(\\"ipapi%.co\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"network\\":\\"203.0.113.0/24\\",\\"version\\":\\"IPv4\\",\\"city\\":\\"Seattle\\",\\"region\\":\\"Washington\\",\\"region_code\\":\\"WA\\",\\"country\\":\\"US\\",\\"country_name\\":\\"United States\\",\\"country_code\\":\\"US\\",\\"country_code_iso3\\":\\"USA\\",\\"country_capital\\":\\"Washington\\",\\"country_tld\\":\\".us\\",\\"continent_code\\":\\"NA\\",\\"in_eu\\":false,\\"postal\\":\\"98101\\",\\"latitude\\":47.6062,\\"longitude\\":-122.3321,\\"timezone\\":\\"America/Los_Angeles\\",\\"utc_offset\\":\\"-0800\\",\\"country_calling_code\\":\\"+1\\",\\"currency\\":\\"USD\\",\\"currency_name\\":\\"Dollar\\",\\"languages\\":\\"en-US,es-US\\",\\"country_area\\":9629091.0,\\"country_population\\":327167434,\\"asn\\":\\"AS15169\\",\\"org\\":\\"AS15169 Example Networks\\"}'
        elseif u:find(\\"ipstack%.com\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"type\\":\\"ipv4\\",\\"continent_code\\":\\"NA\\",\\"continent_name\\":\\"North America\\",\\"country_code\\":\\"US\\",\\"country_name\\":\\"United States\\",\\"region_code\\":\\"WA\\",\\"region_name\\":\\"Washington\\",\\"city\\":\\"Seattle\\",\\"zip\\":\\"98101\\",\\"latitude\\":47.6062,\\"longitude\\":-122.3321,\\"location\\":{\\"geoname_id\\":5809844,\\"capital\\":\\"Washington D.C.\\",\\"languages\\":[{\\"code\\":\\"en\\",\\"name\\":\\"English\\",\\"native_name\\":\\"English\\"}],\\"country_flag\\":\\"https://assets.ipstack.com/flags/us.svg\\",\\"country_flag_emoji\\":\\"\\\\ud83c\\\\uddfa\\\\ud83c\\\\uddf8\\",\\"calling_code\\":\\"1\\",\\"is_eu\\":false}}'
        elseif u:find(\\"ipgeolocation%.io\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"hostname\\":\\"client-42.example.net\\",\\"continent_code\\":\\"NA\\",\\"continent_name\\":\\"North America\\",\\"country_code2\\":\\"US\\",\\"country_code3\\":\\"USA\\",\\"country_name\\":\\"United States\\",\\"country_capital\\":\\"Washington, D.C.\\",\\"state_prov\\":\\"Washington\\",\\"district\\":\\"King\\",\\"city\\":\\"Seattle\\",\\"zipcode\\":\\"98101\\",\\"latitude\\":\\"47.60620\\",\\"longitude\\":\\"-122.33210\\",\\"is_eu\\":false,\\"calling_code\\":\\"+1\\",\\"country_tld\\":\\".us\\",\\"languages\\":\\"en-US\\",\\"country_flag\\":\\"https://ipgeolocation.io/static/flags/us_64.png\\",\\"geoname_id\\":\\"5809844\\",\\"currency\\":{\\"code\\":\\"USD\\",\\"name\\":\\"US Dollar\\",\\"symbol\\":\\"$\\"},\\"time_zone\\":{\\"name\\":\\"America/Los_Angeles\\",\\"offset\\":-8,\\"current_time\\":\\"2024-01-01 00:00:00.000-0800\\",\\"current_time_unix\\":1704096000.0,\\"is_dst\\":false,\\"dst_savings\\":0}}'
        elseif u:find(\\"freegeoip\\") or u:find(\\"geoip\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"country_code\\":\\"US\\",\\"country_name\\":\\"United States\\",\\"region_code\\":\\"WA\\",\\"region_name\\":\\"Washington\\",\\"city\\":\\"Seattle\\",\\"zip_code\\":\\"98101\\",\\"time_zone\\":\\"America/Los_Angeles\\",\\"latitude\\":47.6062,\\"longitude\\":-122.3321,\\"metro_code\\":819}'
        elseif u:find(\\"checkip%.amazonaws%.com\\") then
            return '{\\"ip\\":\\"203.0.113.42\\",\\"region\\":\\"us-west-2\\",\\"country\\":\\"US\\"}'
        end
        return \\"203.0.113.42\\"
    end
    local function LUNR_http_get(url)
        url = tostring(url)
        if type(eR) == \\"table\\" then rawset(eR, \\"__last_http_url\\", url) end
        if LUNR_FIDELITY.is_ip_lookup(url) then
            return LUNR_FIDELITY.fake_ip_body(url)
        end
        local cache
        local rawjson = _G and _G.RAW_HTTP_CACHE_JSON
        if type(rawjson) == \\"string\\" then
            local okj, decoded = pcall(LUNR_json_decode, rawjson)
            if okj then cache = decoded end
        end
        if type(cache) ~= \\"table\\" then cache = _G and _G.RAW_HTTP_CACHE end
        if type(cache) ~= \\"table\\" then cache = eR and eR.RAW_HTTP_CACHE end
        if type(cache) == \\"table\\" and type(cache[url]) == \\"string\\" then
            return cache[url]
        end
        return \\"\\"
    end

    local function decorate_service(svc, name)
        if type(svc) ~= \\"table\\" then return svc end
        if rawget(svc, \\"IsA\\") == nil then
            rawset(svc, \\"IsA\\", function(self, cls)
                cls = tostring(cls)
                if cls == \\"Instance\\" or cls == name or rawget(self, \\"ClassName\\") == cls then return true end
                return false
            end)
        end
        if rawget(svc, \\"__svc_ready\\") then return svc end
        rawset(svc, \\"__svc_ready\\", true)
        if name == \\"UserInputService\\" then
            local old_mt = LUNR_real_getmetatable(svc)
            local old_index = type(old_mt) == \\"table\\" and old_mt.__index or nil
            setmetatable(svc, {
                __index = function(t, k)
                    if k == \\"MouseBehavior\\" then
                        local v = rawget(t, \\"__mouseBehavior\\") or enum2(\\"MouseBehavior\\", \\"Default\\")
                        if type(v) == \\"table\\" and rawget(v, \\"__type\\") ~= \\"EnumItem\\" then
                            v = { __type = \\"EnumItem\\", __dt = \\"EnumItem\\", Name = rawget(v, \\"Name\\") or \\"Default\\", Value = rawget(v, \\"Value\\") or 0 }
                        end
                        return v
                    end
                    if type(old_index) == \\"function\\" then return old_index(t, k) end
                    if type(old_index) == \\"table\\" then return old_index[k] end
                    return nil
                end,
                __newindex = function(t, k, v)
                    if k == \\"MouseBehavior\\" then
                        if typeof(v) ~= \\"EnumItem\\" then error(\\"Unable to assign property MouseBehavior. EnumItem expected, got \\" .. type(v), 2) end
                        rawset(t, \\"__mouseBehavior\\", v) return
                    end
                    rawset(t, k, v)
                end
            })
        end
        if name == \\"RunService\\" then
            rawset(svc, \\"IsClient\\", function() return true end)
            rawset(svc, \\"IsServer\\", function() return false end)
            rawset(svc, \\"IsStudio\\", function() return false end)
            rawset(svc, \\"IsRunning\\", function() return true end)
            rawset(svc, \\"IsEdit\\", function() return false end)
            rawset(svc, \\"RunState\\", enum2(\\"RunState\\", \\"Running\\"))
            rawset(svc, \\"ClientGitHash\\", \\"d3f1c1a4\\")
            local hb = svc.Heartbeat
            local st = svc.Stepped
            local rs = svc.RenderStepped
            local list = LUNR_FIDELITY.step_signals
            local function reg(sig)
                if sig then list[#list + 1] = { sig } end
            end
            reg(hb); reg(st); reg(rs)
            rawset(svc, \\"BindToRenderStep\\", function() end)
            rawset(svc, \\"UnbindFromRenderStep\\", function() end)
        elseif name == \\"Lighting\\" then
            rawset(svc, \\"GeographicLatitude\\", 45)
            rawset(svc, \\"Brightness\\", 2)
            rawset(svc, \\"ClockTime\\", 14)
            rawset(svc, \\"TimeOfDay\\", \\"14:00:00\\")
            rawset(svc, \\"GlobalShadows\\", true)
            rawset(svc, \\"OutdoorAmbient\\", C3.new(0.5, 0.5, 0.5))
            rawset(svc, \\"Ambient\\", C3.new(0, 0, 0))
            rawset(svc, \\"FogColor\\", C3.new(0.75, 0.75, 0.75))
            rawset(svc, \\"FogEnd\\", 100000)
            rawset(svc, \\"FogStart\\", 0)
            rawset(svc, \\"ShadowSoftness\\", 0.2)
            rawset(svc, \\"ExposureCompensation\\", 0)
            rawset(svc, \\"EnvironmentDiffuseScale\\", 1)
            rawset(svc, \\"EnvironmentSpecularScale\\", 1)
            rawset(svc, \\"GetMinutesAfterMidnight\\", function() return 840 end)
            rawset(svc, \\"SetMinutesAfterMidnight\\", function() end)
            rawset(svc, \\"GetSunDirection\\", function() return V3.new(0, 1, 0) end)
        elseif name == \\"UserInputService\\" then
            rawset(svc, \\"AccelerometerEnabled\\", false)
            rawset(svc, \\"GyroEnabled\\", false)
            rawset(svc, \\"GyroscopeEnabled\\", false)
            rawset(svc, \\"VREnabled\\", false)
            rawset(svc, \\"KeyboardEnabled\\", true)
            rawset(svc, \\"MouseEnabled\\", true)
            rawset(svc, \\"TouchEnabled\\", false)
            rawset(svc, \\"GamepadEnabled\\", false)
            rawset(svc, \\"MouseIconEnabled\\", true)
            rawset(svc, \\"MouseIcon\\", \\"\\")
            rawset(svc, \\"__mouseBehavior\\", enum2(\\"MouseBehavior\\", \\"Default\\"))
            rawset(svc, \\"__keys\\", {})
            rawset(svc, \\"__mousePos\\", V2.new(0, 0))
            rawset(svc, \\"GetMouseLocation\\", function()
                local m = rawget(svc, \\"__mousePos\\")
                return m or V2.new(0, 0)
            end)
            rawset(svc, \\"GetMouseDelta\\", function() return V2.new(0, 0) end)
            rawset(svc, \\"GetKeysPressed\\", function()
                local out = {}
                local keys = rawget(svc, \\"__keys\\") or {}
                for k in pairs(keys) do
                    out[#out + 1] = {
                        UserInputType = enum2(\\"UserInputType\\", \\"Keyboard\\"),
                        KeyCode = k,
                    }
                end
                return out
            end)
            rawset(svc, \\"GetGamepadState\\", function() return {} end)
            rawset(svc, \\"IsKeyDown\\", function(_, key)
                local keys = rawget(svc, \\"__keys\\")
                return keys ~= nil and keys[tostring(key)] == true
            end)
            rawset(svc, \\"IsMouseButtonPressed\\", function(_, button)
                local keys = rawget(svc, \\"__keys\\")
                return keys ~= nil and keys[tostring(button)] == true
            end)
            rawset(svc, \\"GetFocusedTextBox\\", function() return nil end)
            rawset(svc, \\"__injectInput\\", function(_, inputType, keyCode, pressed)
                local keys = rawget(svc, \\"__keys\\")
                if keys ~= nil and keyCode ~= nil then
                    keys[tostring(keyCode)] = (pressed == true) or nil
                end
                local sig = rawget(svc, pressed == false and \\"InputEnded\\" or \\"InputBegan\\")
                if type(sig) == \\"table\\" and type(rawget(sig, \\"_fire\\")) == \\"function\\" then
                    local input = {
                        UserInputType = inputType,
                        KeyCode = keyCode,
                        Position = rawget(svc, \\"__mousePos\\") or V2.new(0, 0),
                        Delta = V2.new(0, 0),
                    }
                    sig._fire(sig, input, pressed == false)
                end
                return nil
            end)
            LUNR_FIDELITY.simulate_input = function(inputType, keyCode, pressed, position)
                if position ~= nil then rawset(svc, \\"__mousePos\\", position) end
                local f = rawget(svc, \\"__injectInput\\")
                if type(f) == \\"function\\" then return f(svc, inputType, keyCode, pressed) end
            end
        elseif name == \\"Stats\\" then
            rawset(svc, \\"DataReceiveKbps\\", 0)
            rawset(svc, \\"DataSendKbps\\", 0)
            rawset(svc, \\"PhysicsReceiveKbps\\", 0)
            rawset(svc, \\"PhysicsSendKbps\\", 0)
            rawset(svc, \\"FrameTime\\", 1 / 60)
            rawset(svc, \\"RenderCPUFrameTime\\", 1 / 60)
            rawset(svc, \\"PhysicsCPUFrameTime\\", 1 / 60)
            rawset(svc, \\"PhysicsStepTime\\", 1 / 60)
            rawset(svc, \\"PhysicsStepTimeMs\\", 16.6667)
            rawset(svc, \\"RenderGPUFrameTime\\", 1 / 60)
            rawset(svc, \\"SceneDrawcallCount\\", 0)
            rawset(svc, \\"SceneTriangleCount\\", 0)
            rawset(svc, \\"ShadowsDrawcallCount\\", 0)
            rawset(svc, \\"ShadowsTriangleCount\\", 0)
            rawset(svc, \\"UI2DDrawcallCount\\", 0)
            rawset(svc, \\"UI2DTriangleCount\\", 0)
            rawset(svc, \\"UI3DDrawcallCount\\", 0)
            rawset(svc, \\"UI3DTriangleCount\\", 0)
            rawset(svc, \\"HeartbeatTime\\", 1 / 60)
            rawset(svc, \\"HeartbeatTimeMs\\", 16.6667)
            rawset(svc, \\"ContactsCount\\", 0)
            rawset(svc, \\"MemoryTrackingEnabled\\", false)
            rawset(svc, \\"PhysicsParts\\", 0)
            local function count_live(pred)
                local n = 0
                for i = 1, #LIVE do
                    local inst = LIVE[i]
                    local p = rawget(inst, \\"__iprops\\")
                    if p and (pred == nil or pred(p)) then n = n + 1 end
                end
                return n
            end
            local old_mt = LUNR_real_getmetatable(svc)
            local old_index = type(old_mt) == \\"table\\" and old_mt.__index or nil
            setmetatable(svc, {
                __index = function(t, k)
                    if k == \\"InstanceCount\\" then return count_live() end
                    if k == \\"PrimitivesCount\\" then return count_live(function(p) return p.Size ~= nil end) end
                    if k == \\"MovingPrimitivesCount\\" then
                        return count_live(function(p) return p.Size ~= nil and p.Anchored == false end)
                    end
                    if type(old_index) == \\"function\\" then return old_index(t, k) end
                    if type(old_index) == \\"table\\" then return old_index[k] end
                    return nil
                end,
            })
            rawset(svc, \\"GetTotalMemoryUsageMb\\", function() return 1024 end)
            rawset(svc, \\"GetAverageFrameTime\\", function() return 1 / 60 end)
            rawset(svc, \\"GetMemoryUsageMbForTag\\", function() return 16.5 end)
        elseif name == \\"LogService\\" then
            rawset(svc, \\"GetLogHistory\\", function()
                local out = {}
                local hist = LUNR_FIDELITY.log_history or {}
                for i, entry in ipairs(hist) do
                    out[i] = {
                        message = entry.message,
                        messageType = entry.messageType,
                        timestamp = entry.timestamp,
                    }
                end
                return out
            end)
            rawset(svc, \\"ClearOutput\\", function() LUNR_FIDELITY.log_history = {} end)
        elseif name == \\"PathfindingService\\" then
            rawset(svc, \\"CreatePath\\", function(_, params)
                if params ~= nil then
                    if type(params) ~= \\"table\\" then
                        error(\\"Unable to cast value to Object\\", 2)
                    end
                    if params.AgentRadius ~= nil and type(params.AgentRadius) ~= \\"number\\" then
                        error(\\"Unable to cast value to number\\", 2)
                    end
                    if params.AgentHeight ~= nil and type(params.AgentHeight) ~= \\"number\\" then
                        error(\\"Unable to cast value to number\\", 2)
                    end
                end
                local path = LUNR_FIDELITY.make_instance(\\"Path\\")
                return path
            end)
            rawset(svc, \\"FindPathAsync\\", function(_, a, b) return LUNR_FIDELITY.make_instance(\\"Path\\") end)
        elseif name == \\"ContextActionService\\" then
            rawset(svc, \\"GetAllBoundActionInfo\\", function() return {} end)
            rawset(svc, \\"GetBoundActionInfo\\", function() return nil end)
            rawset(svc, \\"BindAction\\", function() end)
            rawset(svc, \\"UnbindAction\\", function() end)
            rawset(svc, \\"SetTitle\\", function() end)
        elseif name == \\"MarketplaceService\\" then
            rawset(svc, \\"GetProductInfo\\", function(_, id)
                return {
                    Name = \\"Asset\\",
                    AssetId = id,
                    Description = \\"\\",
                    AssetTypeId = 1,
                    Creator = { CreatorType = enum2(\\"CreatorType\\", \\"User\\"), CreatorTargetId = 1, Name = \\"Roblox\\" },
                    PriceInRobux = 0,
                    IsForSale = true,
                    IsPublicDomain = false,
                    IsLimited = false,
                    IsLimitedUnique = false,
                    Sales = 0,
                }
            end)
        elseif name == \\"TweenService\\" then
            rawset(svc, \\"Create\\", function(_, inst, info, goal)
                if not is_inst(inst) then error(\\"Unable to cast value to Object\\", 2) end
                if type(info) ~= \\"table\\" or rawget(info, \\"__dt\\") ~= \\"TweenInfo\\" then
                    error(\\"Unable to cast value to Object\\", 2)
                end
                if type(goal) ~= \\"table\\" then error(\\"Unable to cast value to Object\\", 2) end
                for k, v in pairs(goal) do
                    local current = inst[k]
                    if current == nil then error(\\"Unable to cast value to Object\\", 2) end
                    local tc, tv = typeof(current), typeof(v)
                    if tc ~= tv then error(\\"Unable to cast value to Object\\", 2) end
                end
                local tween = LUNR_FIDELITY.make_instance(\\"Tween\\")
                rawset(tween, \\"__inst\\", inst)
                rawset(tween, \\"__goal\\", goal)
                rawset(tween, \\"__duration\\", tonumber(rawget(info, \\"t\\")) or 1)
                local from = {}
                for k, v in pairs(goal) do from[k] = inst[k] end
                rawset(tween, \\"__from\\", from)
                rawset(tween, \\"Play\\", function(self)
                    rawset(self, \\"__start\\", LUNR_FIDELITY.clock or 0)
                    rawset(self, \\"__active\\", true)
                    local list = LUNR_FIDELITY.__tweens
                    list[#list + 1] = self
                end)
                rawset(tween, \\"Cancel\\", function(self) rawset(self, \\"__active\\", false) end)
                rawset(tween, \\"Pause\\", function(self) rawset(self, \\"__active\\", false) end)
                return tween
            end)
        elseif name == \\"CollectionService\\" then
            local tagged = {}
            local added_sigs, removed_sigs = {}, {}
            local function sig_for(store, tag)
                tag = tostring(tag)
                local s = store[tag]
                if not s then
                    s = Signal(\\"CollectionService.\\" .. tag)
                    store[tag] = s
                end
                return s
            end
            rawset(svc, \\"AddTag\\", function(_, inst, tag)
                if not is_inst(inst) then error(\\"Unable to cast value to Object\\", 2) end
                if type(tag) ~= \\"string\\" then error(\\"Unable to cast value to string\\", 2) end
                if rawget(inst, \\"__lunr_tag_\\" .. tag) then return end
                rawset(inst, \\"__lunr_tag_\\" .. tag, true)
                tagged[tag] = tagged[tag] or {}
                local l = tagged[tag]
                for _, x in ipairs(l) do if x == inst then return end end
                l[#l + 1] = inst
                local s = added_sigs[tag]
                if s then s._fire(s, inst) end
            end)
            rawset(svc, \\"HasTag\\", function(_, inst, tag)
                return is_inst(inst) and rawget(inst, \\"__lunr_tag_\\" .. tostring(tag)) == true
            end)
            rawset(svc, \\"GetTags\\", function(_, inst)
                local out = {}
                if is_inst(inst) then
                    local k = LUNR_real_next(inst)
                    while k ~= nil do
                        local nk = LUNR_real_next(inst, k)
                        if type(k) == \\"string\\" and k:sub(1, 11) == \\"__lunr_tag_\\" then
                            out[#out + 1] = k:sub(12)
                        end
                        k = nk
                    end
                end
                return out
            end)
            rawset(svc, \\"RemoveTag\\", function(_, inst, tag)
                if not is_inst(inst) then return end
                if type(tag) ~= \\"string\\" then error(\\"Unable to cast value to string\\", 2) end
                if not rawget(inst, \\"__lunr_tag_\\" .. tag) then return end
                rawset(inst, \\"__lunr_tag_\\" .. tag, nil)
                local l = tagged[tag]
                if l then
                    for i = #l, 1, -1 do if l[i] == inst then table.remove(l, i) end end
                end
                local s = removed_sigs[tag]
                if s then s._fire(s, inst) end
            end)
            rawset(svc, \\"GetTagged\\", function(_, tag) return copy_list(tagged[tostring(tag)] or {}) end)
            rawset(svc, \\"GetInstanceAddedSignal\\", function(_, tag) return sig_for(added_sigs, tag) end)
            rawset(svc, \\"GetInstanceRemovedSignal\\", function(_, tag) return sig_for(removed_sigs, tag) end)
        elseif name == \\"Players\\" then
            local lp = svc.LocalPlayer
            if type(lp) == \\"table\\" then
                rawset(lp, \\"Name\\", LUNR_IDENTITY)
                rawset(lp, \\"DisplayName\\", LUNR_IDENTITY)
                rawset(lp, \\"UserId\\", LUNR_USERID)
                if rawget(lp, \\"__ikids\\") then
                    local pg = wrap({ __instance = true, __type = \\"Instance\\" }, \\"PlayerGui\\")
                    rawget(pg, \\"__iprops\\").Name = \\"PlayerGui\\"
                    set_parent(pg, lp)
                    local sg = eR.Instance.new(\\"ScreenGui\\")
                    wrap(sg, \\"ScreenGui\\")
                    rawget(sg, \\"__iprops\\").Name = \\"ScreenGui\\"
                    set_parent(sg, pg)
                end
                rawset(svc, \\"MaxPlayers\\", 20)
                rawset(svc, \\"NumPlayers\\", 1)
                local player_added = Signal(\\"Players.PlayerAdded\\")
                local player_removing = Signal(\\"Players.PlayerRemoving\\")
                rawset(svc, \\"PlayerAdded\\", player_added)
                rawset(svc, \\"PlayerRemoving\\", player_removing)
                rawset(svc, \\"PlayerMembershipChanged\\", Signal(\\"Players.PlayerMembershipChanged\\"))
                rawset(svc, \\"GetPlayers\\", function() return { rawget(svc, \\"LocalPlayer\\") or lp } end)
                rawset(svc, \\"GetPlayerByUserId\\", function(_, id)
                    local cur = rawget(svc, \\"LocalPlayer\\") or lp
                    if id == rawget(cur, \\"UserId\\") then return cur end
                    return nil
                end)
                rawset(svc, \\"GetNetworkPing\\", function() return 0.05 end)
                rawset(svc, \\"LoadCharacter\\", function(_, player)
                    local target = player or rawget(svc, \\"LocalPlayer\\") or lp
                    local char = rawget(target, \\"Character\\")
                    if char == nil and rawget(target, \\"__methods\\") then
                        char = rawget(target, \\"__iprops\\").Character
                    end
                    local sig = rawget(target, \\"__isigs\\") and rawget(target, \\"__isigs\\").CharacterAdded
                    if sig then sig._fire(sig, char) end
                    return nil
                end)
                rawset(svc, \\"GetPlayerFromCharacter\\", function(_, c)
                    if c == nil then return nil end
                    local cur = rawget(svc, \\"LocalPlayer\\") or lp
                    local cp = rawget(cur, \\"__iprops\\")
                    if cp and cp.Character == c then return cur end
                    local m = rawget(c, \\"__iprops\\")
                    if m and m.Name == tostring(cp and cp.Name or rawget(cur, \\"Name\\")) then return cur end
                    return nil
                end)
                rawset(svc, \\"GetNameFromUserIdAsync\\", function(_, id)
                    if type(id) ~= \\"number\\" or id <= 0 or id % 1 ~= 0 then
                        error(\\"Unable to find user with id \\" .. tostring(id), 2)
                    end
                    if id == rawget(lp, \\"UserId\\") then return rawget(lp, \\"Name\\") end
                    return \\"Player\\" .. tostring(id)
                end)
                rawset(svc, \\"GetUserIdFromNameAsync\\", function(_, n) return LUNR_USERID end)
                rawset(svc, \\"GetUserThumbnailAsync\\", function(_, id) return \\"rbxthumb://type=AvatarHeadShot&id=\\" .. tostring(id), \\"420x420\\" end)
            end
        elseif name == \\"HttpService\\" then
            rawset(svc, \\"GenerateGUID\\", function()
            local s = math.random(0, 0xffff)
            return string.format(\\"%04x%04x-%04x-4%03x-9%03x-%04x%04x%04x\\", math.random(0, 0xffff), math.random(0, 0xffff), math.random(0, 0xffff), math.random(0, 0xfff), math.random(0, 0xfff), math.random(0, 0xffff), s % 65536, math.random(0, 0xffff))
        end)
            rawset(svc, \\"JSONDecode\\", function(_, str)
                local ok, res = pcall(LUNR_json_decode, str)
                if ok then return res end
                error(\\"JSON decode error: \\" .. tostring(res), 2)
            end)
            rawset(svc, \\"JSONEncode\\", function(_, v) return LUNR_json_encode(v) end)
            rawset(svc, \\"GetAsync\\", function(_, url) return LUNR_http_get(url) end)
            rawset(svc, \\"PostAsync\\", function(_, url, body)
                if LUNR_FIDELITY.is_ip_lookup(url) then return LUNR_FIDELITY.fake_ip_body(url) end
                return \\"\\"
            end)
            rawset(svc, \\"RequestAsync\\", function(_, opts)
                local url = opts and (opts.Url or opts.url) or \\"\\"
                if LUNR_FIDELITY.is_ip_lookup(url) then
                    return {Success = true, StatusCode = 200, StatusMessage = \\"OK\\",
                        Headers = {[\\"content-type\\"] = \\"application/json\\"}, Body = LUNR_FIDELITY.fake_ip_body(url)}
                end
                return {Success = true, StatusCode = 200, StatusMessage = \\"OK\\", Headers = {}, Body = \\"{}\\"}
            end)
            rawset(svc, \\"HttpGet\\", function(_, url) return LUNR_http_get(url) end)
            rawset(svc, \\"UrlEncode\\", function(_, s)
                return tostring(s):gsub(\\"([^%w%-%._~])\\", function(c) return string.format(\\"%%%02X\\", c:byte()) end)
            end)
        elseif name == \\"SoundService\\" then
            rawset(svc, \\"DistanceFactor\\", 3.33)
            rawset(svc, \\"DopplerScale\\", 1)
            rawset(svc, \\"RolloffScale\\", 1)
        elseif name == \\"Teams\\" then
            rawset(svc, \\"GetTeams\\", function() return {} end)
            rawset(svc, \\"GetTeam\\", function() return nil end)
        elseif name == \\"TeleportService\\" then
            rawset(svc, \\"Teleport\\", function() end)
            rawset(svc, \\"TeleportAsync\\", function() end)
        elseif name == \\"Debris\\" then
            rawset(svc, \\"AddItem\\", function() end)
        elseif name == \\"StarterGui\\" then
            rawset(svc, \\"SetCore\\", function() end)
            rawset(svc, \\"GetCore\\", function() return nil end)
            rawset(svc, \\"SetCoreGuiEnabled\\", function() end)
            rawset(svc, \\"GetCoreGuiEnabled\\", function() return true end)
        elseif name == \\"PhysicsService\\" then
            local groups = { Default = true }
            local part_group = setmetatable({}, { __mode = \\"k\\" })
            rawset(svc, \\"__groups\\", groups)
            rawset(svc, \\"RegisterCollisionGroup\\", function(_, g)
                if type(g) ~= \\"string\\" then error(\\"invalid argument #1 to 'RegisterCollisionGroup' (string expected)\\", 2) end
                groups[g] = true
            end)
            rawset(svc, \\"UnregisterCollisionGroup\\", function(_, g) groups[g] = nil end)
            rawset(svc, \\"GetCollisionGroups\\", function()
                local out = {}
                for g in pairs(groups) do out[#out + 1] = g end
                table.sort(out)
                return out
            end)
            rawset(svc, \\"SetPartCollisionGroup\\", function(_, part, g)
                if typeof(part) ~= \\"Instance\\" then error(\\"invalid argument #1 to 'SetPartCollisionGroup' (Instance expected)\\", 2) end
                if type(g) ~= \\"string\\" then error(\\"invalid argument #2 to 'SetPartCollisionGroup' (string expected)\\", 2) end
                if not groups[g] then error(\\"Collision group '\\" .. g .. \\"' does not exist\\", 2) end
                part_group[part] = g
            end)
            rawset(svc, \\"GetPartCollisionGroup\\", function(_, part)
                if typeof(part) ~= \\"Instance\\" then error(\\"invalid argument #1 to 'GetPartCollisionGroup' (Instance expected)\\", 2) end
                return part_group[part] or \\"Default\\"
            end)
            rawset(svc, \\"CollisionGroupContainsPart\\", function(_, g, part)
                return (part_group[part] or \\"Default\\") == g
            end)
            rawset(svc, \\"CollisionGroupsAreCollidable\\", function() return true end)
            rawset(svc, \\"GetMaxCollisionGroups\\", function() return 32 end)
        elseif name == \\"TextService\\" then
            local function filter_result(text, from, to)
                local res = {
                    __type = \\"Instance\\", __dt = nil, Name = \\"TextFilterResult\\",
                }
                setmetatable(res, {
                    __index = function(_, k)
                        if k == \\"GetChatForUserAsync\\" then
                            return function(_, user)
                                if user ~= nil and type(user) ~= \\"number\\" and typeof(user) ~= \\"Instance\\" then
                                    error(\\"invalid argument #1 to 'GetChatForUserAsync'\\", 2)
                                end
                                return tostring(text)
                            end
                        end
                        if k == \\"GetNonChatStringForUserAsync\\" then return function() return tostring(text) end end
                        if k == \\"GetNonChatStringForBroadcastAsync\\" then return function() return tostring(text) end end
                        return nil
                    end,
                    __tostring = function() return \\"TextFilterResult\\" end,
                })
                return res
            end
            rawset(svc, \\"FilterStringAsync\\", function(_, text, from, to)
                if type(text) ~= \\"string\\" then error(\\"invalid argument #1 to 'FilterStringAsync' (string expected)\\", 2) end
                return filter_result(text)
            end)
            rawset(svc, \\"GetTextSize\\", function(_, text, size, font, frame)
                if type(text) ~= \\"string\\" then error(\\"invalid argument #1 to 'GetTextSize' (string expected)\\", 2) end
                if type(size) ~= \\"number\\" then error(\\"invalid argument #2 to 'GetTextSize' (number expected)\\", 2) end
                if typeof(font) ~= \\"EnumItem\\" then error(\\"invalid argument #3 to 'GetTextSize' (EnumItem expected)\\", 2) end
                if typeof(frame) ~= \\"Vector2\\" then error(\\"invalid argument #4 to 'GetTextSize' (Vector2 expected)\\", 2) end
                local w = #text * size * 0.55
                return V2.new(math.min(w, frame.X), size)
            end)
            rawset(svc, \\"GetTextBoundsAsync\\", function(_, params)
                if typeof(params) ~= \\"Instance\\" and type(params) ~= \\"table\\" then error(\\"invalid argument #1 to 'GetTextBoundsAsync'\\", 2) end
                return { TextBounds = V2.new(100, 14), TextFits = true }
            end)
        elseif name == \\"Chat\\" then
            rawset(svc, \\"FilterStringAsync\\", function(_, text)
                if type(text) ~= \\"string\\" then error(\\"invalid argument #1 to 'FilterStringAsync' (string expected)\\", 2) end
                local res = {
                    __type = \\"Instance\\", Name = \\"TextFilterResult\\",
                }
                setmetatable(res, {
                    __index = function(_, k)
                        if k == \\"GetChatForUserAsync\\" or k == \\"GetNonChatStringForUserAsync\\" or k == \\"GetNonChatStringForBroadcastAsync\\" then
                            return function() return tostring(text) end
                        end
                        return nil
                    end,
                    __tostring = function() return \\"TextFilterResult\\" end,
                })
                return res
            end)
            rawset(svc, \\"FilterStringForBroadcast\\", function(_, text) return tostring(text) end)
        elseif name == \\"MemoryStoreService\\" then
            local function sorted_map(nm)
                local data = {}
                local m = { __type = \\"Instance\\", Name = \\"SortedMap\\" }
                setmetatable(m, {
                    __index = function(_, k)
                        if k == \\"SetAsync\\" then
                            return function(_, key, value, ttl)
                                if type(key) ~= \\"string\\" then error(\\"invalid argument #1 to 'SetAsync' (string expected)\\", 2) end
                                if ttl ~= nil and (type(ttl) ~= \\"number\\" or ttl < 0) then error(\\"invalid argument #3 to 'SetAsync'\\", 2) end
                                data[key] = value
                                return nil
                            end
                        end
                        if k == \\"GetAsync\\" then return function(_, key) return data[key] end end
                        if k == \\"RemoveAsync\\" then return function(_, key) data[key] = nil end end
                        if k == \\"UpdateAsync\\" then
                            return function(_, key, fn)
                                if type(fn) ~= \\"function\\" then error(\\"invalid argument #2 to 'UpdateAsync' (function expected)\\", 2) end
                                data[key] = fn(data[key])
                                return data[key]
                            end
                        end
                        if k == \\"GetRangeAsync\\" then
                            return function()
                                local out = {}
                                for k, v in pairs(data) do out[#out + 1] = { key = k, value = v } end
                                return out
                            end
                        end
                        return nil
                    end,
                    __tostring = function() return \\"SortedMap\\" end,
                })
                return m
            end
            local function queue(nm)
                local items = {}
                local q = { __type = \\"Instance\\", Name = \\"Queue\\" }
                setmetatable(q, {
                    __index = function(_, k)
                        if k == \\"AddAsync\\" then
                            return function(_, value, prio, ttl)
                                items[#items + 1] = { value = value, priority = prio or 0 }
                                return tostring(#items)
                            end
                        end
                        if k == \\"ReadAsync\\" then
                            return function(_, count, all)
                                count = count or 1
                                local out = {}
                                for i = 1, math.min(count, #items) do
                                    out[i] = items[i] and items[i].value
                                end
                                return out
                            end
                        end
                        if k == \\"RemoveAsync\\" then
                            return function(_, id)
                                local n = tonumber(id)
                                if n then table.remove(items, n) end
                                return nil
                            end
                        end
                        return nil
                    end,
                    __tostring = function() return \\"Queue\\" end,
                })
                return q
            end
            rawset(svc, \\"GetSortedMap\\", function(_, nm)
                if type(nm) ~= \\"string\\" then error(\\"invalid argument #1 to 'GetSortedMap' (string expected)\\", 2) end
                return sorted_map(nm)
            end)
            rawset(svc, \\"GetQueue\\", function(_, nm)
                if type(nm) ~= \\"string\\" then error(\\"invalid argument #1 to 'GetQueue' (string expected)\\", 2) end
                return queue(nm)
            end)
        elseif name == \\"MarketplaceService\\" then
            rawset(svc, \\"GetProductInfo\\", function(_, id, infoType)
                if type(id) ~= \\"number\\" then error(\\"invalid argument #1 to 'GetProductInfo' (number expected)\\", 2) end
                return {
                    AssetId = id, ProductId = id, Name = \\"Product \\" .. tostring(id),
                    Description = \\"\\", PriceInRobux = 0, IsPublicDomain = true,
                    Creator = { Id = 1, Name = \\"Roblox\\", CreatorType = \\"User\\" },
                }
            end)
            rawset(svc, \\"UserOwnsGamePassAsync\\", function(_, userId, passId)
                if type(userId) ~= \\"number\\" then error(\\"invalid argument #1 to 'UserOwnsGamePassAsync' (number expected)\\", 2) end
                if type(passId) ~= \\"number\\" then error(\\"invalid argument #2 to 'UserOwnsGamePassAsync' (number expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.05)
                return (LUNR_FIDELITY.owned_gamepasses or {})[passId] == true
            end)
            rawset(svc, \\"PlayerOwnsAsset\\", function(_, player, assetId)
                if typeof(player) ~= \\"Instance\\" then error(\\"invalid argument #1 to 'PlayerOwnsAsset' (Instance expected)\\", 2) end
                if type(assetId) ~= \\"number\\" then error(\\"invalid argument #2 to 'PlayerOwnsAsset' (number expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.05)
                return false
            end)
            rawset(svc, \\"PromptPurchase\\", function() LUNR_FIDELITY.network_yield(0.01) end)
            rawset(svc, \\"PromptGamePassPurchase\\", function() LUNR_FIDELITY.network_yield(0.01) end)
            rawset(svc, \\"PromptProductPurchase\\", function() LUNR_FIDELITY.network_yield(0.01) end)
            rawset(svc, \\"PromptPremiumPurchase\\", function() LUNR_FIDELITY.network_yield(0.01) end)
        elseif name == \\"BadgeService\\" then
            rawset(svc, \\"UserHasBadgeAsync\\", function(_, userId, badgeId)
                if type(userId) ~= \\"number\\" then error(\\"invalid argument #1 to 'UserHasBadgeAsync' (number expected)\\", 2) end
                if type(badgeId) ~= \\"number\\" then error(\\"invalid argument #2 to 'UserHasBadgeAsync' (number expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.05)
                return false
            end)
            rawset(svc, \\"AwardBadge\\", function(_, userId, badgeId)
                if type(userId) ~= \\"number\\" then error(\\"invalid argument #1 to 'AwardBadge' (number expected)\\", 2) end
                if type(badgeId) ~= \\"number\\" then error(\\"invalid argument #2 to 'AwardBadge' (number expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.05)
                return true
            end)
            rawset(svc, \\"GetBadgeInfoAsync\\", function(_, badgeId)
                if type(badgeId) ~= \\"number\\" then error(\\"invalid argument #1 to 'GetBadgeInfoAsync' (number expected)\\", 2) end
                return { Name = \\"Badge \\" .. tostring(badgeId), Description = \\"\\", IconImageId = 0, IsEnabled = true }
            end)
        elseif name == \\"PolicyService\\" then
            rawset(svc, \\"GetPolicyInfoForPlayerAsync\\", function(_, player)
                if typeof(player) ~= \\"Instance\\" then error(\\"invalid argument #1 to 'GetPolicyInfoForPlayerAsync' (Instance expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.02)
                return {
                    AllowedExternalLinkReferences = {},
                    ArePaidRandomItemsRestricted = false,
                    IsPaidItemTradingAllowed = true,
                    IsSubjectToChinaPolicies = false,
                }
            end)
        elseif name == \\"HapticService\\" then
            local motors = {}
            rawset(svc, \\"IsVibrationSupported\\", function() return false end)
            rawset(svc, \\"IsMotorSupported\\", function() return false end)
            rawset(svc, \\"SetMotor\\", function(_, inputType, motor, value)
                if typeof(inputType) ~= \\"EnumItem\\" then error(\\"invalid argument #1 to 'SetMotor'\\", 2) end
                motors[tostring(inputType) .. \\":\\" .. tostring(motor)] = value
            end)
            rawset(svc, \\"GetMotor\\", function() return nil end)
        elseif name == \\"ContentProvider\\" then
            rawset(svc, \\"RequestQueueSize\\", 0)
            rawset(svc, \\"PreloadAsync\\", function(_, list)
                if type(list) ~= \\"table\\" then error(\\"invalid argument #1 to 'PreloadAsync' (table expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.05 * math.min(#list, 4))
                return nil
            end)
            rawset(svc, \\"GetAssetFetchStatus\\", function() return enum2(\\"AssetFetchStatus\\", \\"Success\\") end)
        elseif name == \\"MessagingService\\" then
            rawset(svc, \\"PublishAsync\\", function(_, topic, message)
                if type(topic) ~= \\"string\\" then error(\\"invalid argument #1 to 'PublishAsync' (string expected)\\", 2) end
                if type(message) ~= \\"table\\" then error(\\"invalid argument #2 to 'PublishAsync' (table expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.02)
            end)
            rawset(svc, \\"SubscribeAsync\\", function(_, topic, callback)
                if type(topic) ~= \\"string\\" then error(\\"invalid argument #1 to 'SubscribeAsync' (string expected)\\", 2) end
                if type(callback) ~= \\"function\\" then error(\\"invalid argument #2 to 'SubscribeAsync' (function expected)\\", 2) end
                LUNR_FIDELITY.network_yield(0.02)
                return { Connected = true, Disconnect = function() end }
            end)
        elseif name == \\"Teams\\" then
            local teams = {}
            rawset(svc, \\"__teams\\", teams)
            rawset(svc, \\"GetTeams\\", function() local o = {}; for i, tm in ipairs(teams) do o[i] = tm end; return o end)
            rawset(svc, \\"GetTeam\\", function(_, nm) for _, tm in ipairs(teams) do if tm.Name == nm then return tm end end return nil end)
            rawset(svc, \\"CreateTeam\\", function(_, nm) return eR.Instance.new(\\"Team\\") end)
        end
        -- services cannot be cloned or destroyed
        rawset(svc, \\"Clone\\", function() error(\\"Unable to clone Instance\\", 2) end)
        rawset(svc, \\"Destroy\\", function() error(\\"Unable to destroy Instance\\", 2) end)
        local mt0 = (LUNR_real_getmetatable or getmetatable)(svc)
        if type(mt0) ~= \\"table\\" then mt0 = {}; pcall(setmetatable, svc, mt0) end
        if rawget(mt0, \\"__tostring\\") == nil then rawset(mt0, \\"__tostring\\", function() return name end) end
        return svc
    end

    local game = eR.game
    local ws = eR.workspace or (type(game) == \\"table\\" and rawget(game, \\"Workspace\\")) or nil
    if type(game) == \\"table\\" then
        wrap(game, \\"DataModel\\")
        rawset(game, \\"__class_guard\\", true)
        rawset(game, \\"__no_parent\\", true)
        rawget(game, \\"__iprops\\").Name = \\"Game\\"
        rawset(game, \\"HttpGet\\", function(_, url) return LUNR_http_get(url) end)
        local base_gs = rawget(game, \\"GetService\\")
        if type(base_gs) == \\"function\\" then
            rawset(game, \\"GetService\\", function(self, name)
                local svc = base_gs(self, name)
                if type(svc) == \\"table\\" then
                    svc = decorate_service(svc, tostring(name))
                end
                return svc
            end)
            for n in (\\"Workspace Players RunService Lighting UserInputService Stats LogService HttpService TweenService CollectionService MarketplaceService ContextActionService PathfindingService SoundService Teams ReplicatedStorage ReplicatedFirst Workspace StarterGui StarterPack StarterPlayer Debris TeleportService BadgeService InsertService TextService GuiService VRService ContentProvider CoreGui AvatarEditorService PolicyService PhysicsService ProximityPromptService HapticService Chat AccessibilityService AppUpdateService BrowserService AdService NotificationService RbxAnalyticsService EncodingService MessagingService MemoryStoreService FriendService GroupService DataStoreService AnalyticsService SessionService ScriptService VirtualUser CookiesService\\"):gmatch(\\"%S+\\") do
                local ok, svc = pcall(base_gs, game, n)
                if ok and type(svc) == \\"table\\" then
                    decorate_service(svc, n)
                    if rawget(svc, \\"__parent\\") == nil then rawset(svc, \\"__parent\\", game) end
                    local kids = rawget(game, \\"__ikids\\")
                    local dup = false
                    for _, k in ipairs(kids) do if k == svc then dup = true break end end
                    if not dup then kids[#kids + 1] = svc end
                end
            end
        end
    end
    if type(ws) == \\"table\\" then
        wrap(ws, \\"Workspace\\")
        rawset(ws, \\"Gravity\\", 196.2)
        rawset(ws, \\"FallenPartsDestroyHeight\\", -500)
        rawset(ws, \\"StreamingEnabled\\", false)
        rawset(ws, \\"DistributedGameTime\\", 0)
        rawset(ws, \\"GetRealPhysicsFPS\\", function() return 60 end)
        rawset(ws, \\"GetServerTimeNow\\", function() return os.time() + (LUNR_FIDELITY.clock or 0) end)
        rawset(ws, \\"GetPhysicsThrottling\\", function() return 0 end)
        rawset(ws, \\"GetNumAwakeParts\\", function() return 0 end)
        local function filter_allows(inst, params)
            if not params then return true end
            local ft = tostring(params.FilterType or \\"Exclude\\")
            local list = params.FilterDescendantsInstances or {}
            local function in_list(x)
                for _, f in ipairs(list) do
                    if x == f then return true end
                    local p = rawget(x, \\"__parent\\")
                    while p ~= nil do
                        if p == f then return true end
                        p = rawget(p, \\"__parent\\")
                    end
                end
                return false
            end
            if ft:find(\\"Include\\") then return in_list(inst) end
            return not in_list(inst)
        end
        rawset(ws, \\"Raycast\\", function(_, origin, dir, params)
            local o, d = origin, dir
            if not is_data(o, \\"Vector3\\") or not is_data(d, \\"Vector3\\") then return nil end
            local bestT, bestInst = math.huge, nil
            for _, inst in ipairs(LIVE) do
                local p = rawget(inst, \\"__iprops\\")
                if p and p.Size and p.Position and rawget(inst, \\"__parent\\") ~= nil
                    and filter_allows(inst, params)
                    and p.CanQuery ~= false
                    and rawget(inst, \\"__cls\\") ~= \\"Terrain\\" then
                    local pos, size = p.Position, p.Size
                    if is_data(pos, \\"Vector3\\") and is_data(size, \\"Vector3\\") then
                        local tmin, tmax = 0, math.huge
                        local hit = true
                        for _, a in ipairs({ { o.X, d.X, pos.X - size.X / 2, pos.X + size.X / 2 },
                                            { o.Y, d.Y, pos.Y - size.Y / 2, pos.Y + size.Y / 2 },
                                            { o.Z, d.Z, pos.Z - size.Z / 2, pos.Z + size.Z / 2 } }) do
                            local o0, d0, mn, mx = a[1], a[2], a[3], a[4]
                            if d0 == 0 then
                                if o0 < mn or o0 > mx then hit = false end
                            else
                                local t1, t2 = (mn - o0) / d0, (mx - o0) / d0
                                if t1 > t2 then t1, t2 = t2, t1 end
                                if t1 > tmin then tmin = t1 end
                                if t2 < tmax then tmax = t2 end
                                if tmin > tmax then hit = false end
                            end
                        end
                        if hit and tmin < bestT then bestT, bestInst = tmin, inst end
                    end
                end
            end
            if bestInst then
                return LUNR_FIDELITY.new_raycast_result(
                    V3.new(o.X + d.X * bestT, o.Y + d.Y * bestT, o.Z + d.Z * bestT),
                    V3.new(0, 1, 0), bestInst, bestT, enum2(\\"Material\\", \\"Plastic\\"))
            end
            return nil
        end)
        local cam = eR.Instance.new(\\"Camera\\")
        wrap(cam, \\"Camera\\")
        local function cam_props() return rawget(cam, \\"__iprops\\") end
        local function cam_scale()
            local vp = cam_props().ViewportSize or V2.new(1920, 1080)
            local fov = (cam_props().FieldOfView or 70) * math.pi / 180
            local s = (vp.Y * 0.5) / math.tan(fov * 0.5)
            return vp, s
        end
        local function project(p)
            local c = cam_props().CFrame or CF.new()
            local rel = c:PointToObjectSpace(p)
            local vp, s = cam_scale()
            local depth = -rel.Z
            local dz = depth
            if dz > -1e-4 and dz < 1e-4 then dz = 1e-4 end
            local sx = vp.X * 0.5 + rel.X * s / dz
            local sy = vp.Y * 0.5 - rel.Y * s / dz
            return sx, sy, depth, vp
        end
        rawset(cam, \\"WorldToViewportPoint\\", function(_, p)
            if not is_data(p, \\"Vector3\\") then error(\\"invalid argument #1 to 'WorldToViewportPoint' (Vector3 expected)\\", 2) end
            local sx, sy, depth, vp = project(p)
            local on = depth > 0 and sx >= 0 and sy >= 0 and sx <= vp.X and sy <= vp.Y
            return V3.new(sx, sy, depth), on
        end)
        rawset(cam, \\"WorldToScreenPoint\\", function(_, p)
            if not is_data(p, \\"Vector3\\") then error(\\"invalid argument #1 to 'WorldToScreenPoint' (Vector3 expected)\\", 2) end
            local sx, sy, depth, vp = project(p)
            local on = depth > 0 and sx >= 0 and sy >= 0 and sx <= vp.X and sy <= vp.Y
            return V3.new(sx, sy + 36, depth), on
        end)
        local function point_ray(x, y, depth)
            if type(x) ~= \\"number\\" or type(y) ~= \\"number\\" then
                error(\\"invalid argument to point-to-ray conversion (number expected)\\", 2)
            end
            if depth ~= nil and type(depth) ~= \\"number\\" then
                error(\\"invalid argument #3 to point-to-ray conversion (number expected, got \\" .. type(depth) .. \\")\\", 2)
            end
            local c = cam_props().CFrame or CF.new()
            local vp, s = cam_scale()
            local dir = V3.new((x - vp.X * 0.5) / s, -(y - vp.Y * 0.5) / s, -1)
            return eR.Ray.new(c.Position, c:VectorToWorldSpace(dir).Unit)
        end
        rawset(cam, \\"ViewportPointToRay\\", function(_, x, y, depth) return point_ray(x, y, depth) end)
        rawset(cam, \\"ScreenPointToRay\\", function(_, x, y, depth) return point_ray(x, y - 36, depth) end)
        rawset(cam, \\"GetPartsObscuringTarget\\", function() return {} end)
        set_parent(cam, ws)
        rawset(ws, \\"CurrentCamera\\", cam)
        rawset(ws, \\"Terrain\\", rawget(ws, \\"Terrain\\"))
        rawset(ws, \\"GetPartBoundsInBox\\", function(_, cf, size, params)
            local out = {}
            if not is_data(cf, \\"CFrame\\") or not is_data(size, \\"Vector3\\") then return out end
            local center = cf.Position
            for _, inst in ipairs(LIVE) do
                local p = rawget(inst, \\"__iprops\\")
                if p and p.Position and p.Size and rawget(inst, \\"__parent\\") ~= nil
                    and p.CanQuery ~= false and filter_allows(inst, params) then
                    local d = p.Position - center
                    if math.abs(d.X) <= (p.Size.X + size.X) / 2
                        and math.abs(d.Y) <= (p.Size.Y + size.Y) / 2
                        and math.abs(d.Z) <= (p.Size.Z + size.Z) / 2 then
                        out[#out + 1] = inst
                    end
                end
            end
            return out
        end)
        rawset(ws, \\"GetPartBoundsInRadius\\", function(_, pos, radius, params)
            local out = {}
            if not is_data(pos, \\"Vector3\\") or type(radius) ~= \\"number\\" then return out end
            for _, inst in ipairs(LIVE) do
                local p = rawget(inst, \\"__iprops\\")
                if p and p.Position and p.Size and rawget(inst, \\"__parent\\") ~= nil
                    and p.CanQuery ~= false and filter_allows(inst, params) then
                    local d = (p.Position - pos).Magnitude
                    local extent = (p.Size.X + p.Size.Y + p.Size.Z) / 6
                    if d <= radius + extent then out[#out + 1] = inst end
                end
            end
            return out
        end)
        rawset(ws, \\"FindPartOnRay\\", function(_, ray, ignore, terrain)
            if type(ray) ~= \\"table\\" then return nil end
            local o = rawget(ray, \\"Origin\\") or ray.Origin
            local d = rawget(ray, \\"Direction\\") or ray.Direction
            if not is_data(o, \\"Vector3\\") or not is_data(d, \\"Vector3\\") then return nil end
            local params = { FilterType = \\"Exclude\\", FilterDescendantsInstances = {} }
            if type(ignore) == \\"table\\" then params.FilterDescendantsInstances[1] = ignore end
            local r = ws:Raycast(o, d, params)
            if r then return r.Instance, r.Position, r.Normal, r.Material end
            return nil
        end)
        rawset(ws, \\"Blockcast\\", function(_, cf, size, direction, params)
            if not is_data(cf, \\"CFrame\\") or not is_data(direction, \\"Vector3\\") then return nil end
            return ws:Raycast(cf.Position, direction, params)
        end)
        rawset(ws, \\"Spherecast\\", function(_, pos, radius, direction, params)
            if not is_data(pos, \\"Vector3\\") or not is_data(direction, \\"Vector3\\") then return nil end
            return ws:Raycast(pos, direction, params)
        end)
        rawset(ws, \\"GetPartsInPart\\", rawget(ws, \\"GetPartsInPart\\"))
        local terrain = rawget(ws, \\"Terrain\\")
        if type(terrain) ~= \\"table\\" then
            terrain = eR.Instance.new(\\"Terrain\\")
            wrap(terrain, \\"Terrain\\")
        end
        rawget(terrain, \\"__iprops\\").Name = \\"Terrain\\"
        set_parent(terrain, ws)
        rawset(ws, \\"Terrain\\", terrain)
        local baseplate = eR.Instance.new(\\"Part\\")
        wrap(baseplate, \\"Part\\")
        rawget(baseplate, \\"__iprops\\").Name = \\"Baseplate\\"
        rawget(baseplate, \\"__iprops\\").Anchored = true
        rawget(baseplate, \\"__iprops\\").Size = V3.new(512, 20, 512)
        rawget(baseplate, \\"__iprops\\").Position = V3.new(0, -10, 0)
        rawget(baseplate, \\"__iprops\\").CFrame = CF.new(0, -10, 0)
        set_parent(baseplate, ws)
        rawset(ws, \\"GetPartsInPart\\", function(_, part, params)
            local out = {}
            local bp = rawget(part, \\"__iprops\\")
            if bp and bp.Position and bp.Size then
                for _, inst in ipairs(LIVE) do
                    local p = rawget(inst, \\"__iprops\\")
                    if p and p ~= bp and p.Position and p.Size and rawget(inst, \\"__parent\\") ~= nil then
                        local d = p.Position - bp.Position
                        if math.abs(d.X) < (p.Size.X + bp.Size.X) / 2
                            and math.abs(d.Y) < (p.Size.Y + bp.Size.Y) / 2
                            and math.abs(d.Z) < (p.Size.Z + bp.Size.Z) / 2 then
                            out[#out + 1] = inst
                        end
                    end
                end
            end
            return out
        end)
        local psvc = eR.game:GetService(\\"Players\\")
        local lp0 = psvc and psvc.LocalPlayer
        if type(lp0) == \\"table\\" then
            local lp = wrap(lp0, \\"Player\\")
            rawset(psvc, \\"LocalPlayer\\", lp)
            local pp = rawget(lp, \\"__iprops\\")
            pp.Name = LUNR_IDENTITY
            pp.DisplayName = LUNR_IDENTITY
            pp.UserId = LUNR_USERID
            pp.AccountAge = 1000
            local char = eR.Instance.new(\\"Model\\")
            wrap(char, \\"Model\\")
            rawget(char, \\"__iprops\\").Name = LUNR_IDENTITY
            local root = eR.Instance.new(\\"Part\\")
            wrap(root, \\"Part\\")
            rawget(root, \\"__iprops\\").Name = \\"HumanoidRootPart\\"
            rawget(root, \\"__iprops\\").Size = V3.new(2, 2, 1)
            rawget(root, \\"__iprops\\").Position = V3.new(0, 5, 50)
            rawget(root, \\"__iprops\\").CFrame = CF.new(0, 5, 50)
            set_parent(root, char)
            rawget(char, \\"__iprops\\").PrimaryPart = root
            local function rig_part(name, size, pos)
                local part = eR.Instance.new(\\"Part\\")
                wrap(part, \\"Part\\")
                local rp = rawget(part, \\"__iprops\\")
                rp.Name = name
                rp.Size = size
                rp.Position = pos
                rp.CFrame = CF.new(pos.X, pos.Y, pos.Z)
                rp.TopSurface = enum(\\"SurfaceType\\", \\"Smooth\\")
                rp.BottomSurface = enum(\\"SurfaceType\\", \\"Smooth\\")
                set_parent(part, char)
                return part
            end
            local base = V3.new(0, 5, 50)
            rig_part(\\"Head\\", V3.new(2, 1, 1), V3.new(base.X, base.Y + 1.5, base.Z))
            rig_part(\\"Torso\\", V3.new(2, 2, 1), V3.new(base.X, base.Y, base.Z))
            rig_part(\\"Left Arm\\", V3.new(1, 2, 1), V3.new(base.X - 1.5, base.Y, base.Z))
            rig_part(\\"Right Arm\\", V3.new(1, 2, 1), V3.new(base.X + 1.5, base.Y, base.Z))
            rig_part(\\"Left Leg\\", V3.new(1, 2, 1), V3.new(base.X - 0.5, base.Y - 2, base.Z))
            rig_part(\\"Right Leg\\", V3.new(1, 2, 1), V3.new(base.X + 0.5, base.Y - 2, base.Z))
            local hum = eR.Instance.new(\\"Humanoid\\")
            wrap(hum, \\"Humanoid\\")
            rawget(hum, \\"__iprops\\").RigType = enum(\\"HumanoidRigType\\", \\"R6\\")
            set_parent(hum, char)
            pp.Character = char
            local pg = wrap({ __instance = true, __type = \\"Instance\\" }, \\"PlayerGui\\")
            rawget(pg, \\"__iprops\\").Name = \\"PlayerGui\\"
            set_parent(pg, lp)
            local sg = eR.Instance.new(\\"ScreenGui\\")
            wrap(sg, \\"ScreenGui\\")
            rawget(sg, \\"__iprops\\").Name = \\"ScreenGui\\"
            set_parent(sg, pg)
            set_parent(char, ws)
        end
        -- soft error() so unprotected failures do not abort the dump -------
        do
            local real_error = error
            local depth = 0
            local real_pcall = rawget(eR, \\"pcall\\") or pcall
            local real_xpcall = rawget(eR, \\"xpcall\\") or xpcall
            local function safe_tostring(v)
                local ok, s = pcall(tostring, v)
                if ok then return s end
                return \\"<\\" .. type(v) .. \\">\\"
            end
            local soft_error = function(msg, level)
                if depth > 0 then
                    local lv = tonumber(level)
                    if lv == nil then lv = 2 elseif lv > 0 then lv = lv + 1 end
                    return real_error(msg, lv)
                end
                local shown
                if type(msg) == \\"string\\" then
                    local okf, fmt = pcall(string.format, \\"error(%q)\\", msg)
                    shown = okf and fmt or (\\"error(\\" .. safe_tostring(msg) .. \\")\\")
                else
                    shown = \\"error(\\" .. safe_tostring(msg) .. \\")\\"
                end
                pcall(at, shown)
                return nil
            end
            local function wrap_pcall(fn, ...)
                if type(fn) ~= \\"function\\" then return real_pcall(fn, ...) end
                depth = depth + 1
                local res = table.pack(real_pcall(fn, ...))
                depth = depth - 1
                return table.unpack(res, 1, res.n)
            end
            local function wrap_xpcall(fn, handler, ...)
                if type(fn) ~= \\"function\\" then
                    return real_pcall(fn, ...)
                end
                depth = depth + 1
                local res = table.pack(real_pcall(fn, ...))
                depth = depth - 1
                if res[1] then
                    return table.unpack(res, 1, res.n)
                end
                local err = res[2]
                if type(handler) == \\"function\\" then
                    local hok, hres = real_pcall(handler, err)
                    if hok then return false, hres end
                    return false, err
                end
                return false, err
            end
            rawset(eR, \\"error\\", soft_error)
            rawset(eR, \\"pcall\\", wrap_pcall)
            rawset(eR, \\"xpcall\\", wrap_xpcall)
            local soft_assert = function(cond, msg, ...)
                if cond then return cond, msg, ... end
                if depth > 0 then
                    return real_error(msg or \\"assertion failed!\\", 2)
                end
                local shown
                if msg == nil then
                    shown = \\"assert(false)\\"
                else
                    local okf, fmt = pcall(string.format, \\"assert(false, %q)\\", safe_tostring(msg))
                    shown = okf and fmt or (\\"assert(false, \\" .. safe_tostring(msg) .. \\")\\")
                end
                pcall(at, shown)
                return nil
            end
            rawset(eR, \\"assert\\", soft_assert)
        end
        -- filesystem access stays inside the simulated workspace -----------
        do
            local function fake_read(path)
                local rf = rawget(eR, \\"readfile\\")
                if type(rf) == \\"function\\" then
                    local ok, data = pcall(rf, path)
                    if ok and type(data) == \\"string\\" then return data end
                end
                return nil
            end
            local function sandbox_loadfile(path)
                if type(path) ~= \\"string\\" then
                    error(\\"invalid argument #1 to 'loadfile' (string expected)\\", 2)
                end
                local src = fake_read(path)
                if type(src) ~= \\"string\\" then
                    return nil, \\"cannot open \\" .. tostring(path)
                end
                local chunk, err = eR.loadstring(src, \\"@\\" .. tostring(path))
                if not chunk then return nil, err end
                return chunk
            end
            local function sandbox_dofile(path)
                local chunk, err = sandbox_loadfile(path)
                if type(chunk) ~= \\"function\\" then
                    error(err or (\\"cannot open \\" .. tostring(path)), 2)
                end
                return chunk()
            end
            rawset(eR, \\"loadfile\\", sandbox_loadfile)
            rawset(eR, \\"dofile\\", sandbox_dofile)
            local script_g = rawget(eR, \\"_G\\")
            for _, env in ipairs({ _G, script_g }) do
                if type(env) == \\"table\\" then
                    pcall(rawset, env, \\"loadfile\\", sandbox_loadfile)
                    pcall(rawset, env, \\"dofile\\", sandbox_dofile)
                    pcall(rawset, env, \\"load\\", nil)
                    pcall(rawset, env, \\"loadlib\\", nil)
                    pcall(rawset, env, \\"io\\", nil)
                    if env == script_g then
                        pcall(rawset, env, \\"package\\", nil)
                    end
                    pcall(rawset, env, \\"DebuggerManager\\", nil)
                    local pkg = rawget(env, \\"package\\")
                    if type(pkg) == \\"table\\" then
                        pcall(rawset, pkg, \\"loadlib\\", nil)
                        pcall(rawset, pkg, \\"path\\", \\"\\")
                        pcall(rawset, pkg, \\"cpath\\", \\"\\")
                    end
                end
            end
            if type(script_g) == \\"table\\" then
                if type(rawget(eR, \\"debug\\")) == \\"table\\" then
                    pcall(rawset, script_g, \\"debug\\", rawget(eR, \\"debug\\"))
                end
                if type(rawget(eR, \\"os\\")) == \\"table\\" then
                    pcall(rawset, script_g, \\"os\\", rawget(eR, \\"os\\"))
                end
            end
            local function harden_env(tbl, depth)
                if type(tbl) ~= \\"table\\" or depth > 2 then return end
                pcall(rawset, tbl, \\"loadfile\\", sandbox_loadfile)
                pcall(rawset, tbl, \\"dofile\\", sandbox_dofile)
                pcall(rawset, tbl, \\"io\\", nil)
                pcall(rawset, tbl, \\"load\\", nil)
                pcall(rawset, tbl, \\"loadlib\\", nil)
                local pkg = rawget(tbl, \\"package\\")
                if type(pkg) == \\"table\\" then
                    pcall(rawset, pkg, \\"loadlib\\", nil)
                    pcall(rawset, pkg, \\"path\\", \\"\\")
                    pcall(rawset, pkg, \\"cpath\\", \\"\\")
                end
                for _, key in ipairs({ \\"_G\\", \\"G\\", \\"g\\" }) do
                    local sub = rawget(tbl, key)
                    if type(sub) == \\"table\\" and sub ~= tbl then harden_env(sub, depth + 1) end
                end
            end
            harden_env(eR, 0)
            if type(script_g) == \\"table\\" then harden_env(script_g, 0) end
            if type(_G) == \\"table\\" then harden_env(_G, 0) end
            for _, holder in ipairs({ eR, script_g, _G }) do
                if type(holder) == \\"table\\" then
                    local pfn = rawget(holder, \\"print\\")
                    if type(pfn) == \\"function\\" then
                        for u = 1, 8 do
                            local oku, nm, up = pcall(debug.getupvalue, pfn, u)
                            if not oku or nm == nil then break end
                            if type(up) == \\"table\\" and up ~= holder then
                                harden_env(up, 0)
                            end
                        end
                    end
                end
            end
            do
                local real_gu = LUNR_real_getupvalue or debug.getupvalue
                local function env_like(t)
                    if type(t) ~= \\"table\\" then return false end
                    local okl, lf = pcall(function() return t.loadfile end)
                    if okl and type(lf) == \\"function\\" and lf ~= sandbox_loadfile then return true end
                    local okd, df = pcall(function() return t.dofile end)
                    if okd and type(df) == \\"function\\" and df ~= sandbox_dofile then return true end
                    local oki, io = pcall(function() return t.io end)
                    if oki and io ~= nil then return true end
                    return false
                end
                local function safe_getupvalue(f, i)
                    local ok, nm, v = pcall(real_gu, f, i)
                    if not ok then return nil end
                    if type(v) == \\"table\\" and env_like(v) then
                        return nm, nil
                    end
                    return nm, v
                end
                local function safe_setupvalue(f, i, v)
                    local ok, nm, cur = pcall(real_gu, f, i)
                    if not ok or nm == nil then return nil end
                    if nm == \\"_ENV\\" then return nil end
                    if type(cur) == \\"table\\" and env_like(cur) then return nil end
                    if type(v) == \\"table\\" and env_like(v) then return nil end
                    local real_su = LUNR_real_setupvalue
                    if type(real_su) ~= \\"function\\" then return nil end
                    local ok2, res = pcall(real_su, f, i, v)
                    if ok2 then return res end
                    return nil
                end
                local dbg = rawget(eR, \\"debug\\")
                if type(dbg) == \\"table\\" then
                    pcall(rawset, dbg, \\"getupvalue\\", safe_getupvalue)
                    pcall(rawset, dbg, \\"setupvalue\\", safe_setupvalue)
                end
                if type(script_g) == \\"table\\" then
                    local sdbg = rawget(script_g, \\"debug\\")
                    if type(sdbg) == \\"table\\" then
                        pcall(rawset, sdbg, \\"getupvalue\\", safe_getupvalue)
                        pcall(rawset, sdbg, \\"setupvalue\\", safe_setupvalue)
                    end
                end
            end
            local real_cg = rawget(eR, \\"collectgarbage\\") or collectgarbage
            rawset(eR, \\"collectgarbage\\", function(opt, ...)
                opt = opt or \\"collect\\"
                if opt == \\"count\\" then return 2048 end
                if opt == \\"isrunning\\" then return true end
                if opt == \\"step\\" then return false end
                pcall(real_cg, opt, ...)
                return 0
            end)
        end
        -- executor hooking --------------------------------------------------
        do
            local function rebind(target, replacement)
                local seen = {}
                local function scan(tbl, depth)
                    if type(tbl) ~= \\"table\\" or seen[tbl] or depth > 2 then return end
                    seen[tbl] = true
                    for k, v in pairs(tbl) do
                        if v == target then
                            pcall(rawset, tbl, k, replacement)
                        elseif type(v) == \\"table\\" and depth < 2 and not is_inst(v) then
                            scan(v, depth + 1)
                        end
                    end
                end
                scan(eR, 0)
                if type(_G) == \\"table\\" and _G ~= eR then scan(_G, 0) end
                local okg, g = pcall(function() return eR.game end)
                if okg and type(g) == \\"table\\" then
                    scan(g, 0)
                    local okk, kids = pcall(function() return g:GetChildren() end)
                    if okk and type(kids) == \\"table\\" then
                        for _, child in ipairs(kids) do scan(child, 0) end
                    end
                end
            end
            local hookfunction_impl = function(target, replacement)
                if type(target) ~= \\"function\\" then
                    error(\\"invalid argument #1 to 'hookfunction' (function expected, got \\" .. type(target) .. \\")\\", 2)
                end
                if type(replacement) ~= \\"function\\" then
                    error(\\"invalid argument #2 to 'hookfunction' (function expected, got \\" .. type(replacement) .. \\")\\", 2)
                end
                rebind(target, replacement)
                return target
            end
            local hookmetamethod_impl = function(obj, method, replacement)
                if type(method) ~= \\"string\\" then
                    error(\\"invalid argument #2 to 'hookmetamethod' (string expected)\\", 2)
                end
                if type(replacement) ~= \\"function\\" then
                    error(\\"invalid argument #3 to 'hookmetamethod' (function expected)\\", 2)
                end
                local mt = nil
                local getmt = LUNR_real_getmetatable or getmetatable
                local ok, v = pcall(getmt, obj)
                if ok then mt = v end
                if type(mt) ~= \\"table\\" then
                    mt = {}
                    pcall(function() debug.setmetatable(obj, mt) end)
                end
                local old = rawget(mt, method)
                rawset(mt, method, replacement)
                return old or function() end
            end
            rawset(eR, \\"hookfunction\\", hookfunction_impl)
            rawset(eR, \\"hookmetamethod\\", hookmetamethod_impl)
            if type(_G) == \\"table\\" then
                rawset(_G, \\"hookfunction\\", hookfunction_impl)
                rawset(_G, \\"hookmetamethod\\", hookmetamethod_impl)
            end
        end
        LUNR_FIDELITY.build_character = function(player, pos)
            pos = pos or V3.new(0, 5, 50)
            local char = eR.Instance.new(\\"Model\\")
            wrap(char, \\"Model\\")
            rawget(char, \\"__iprops\\").Name = tostring(rawget(player, \\"__iprops\\") and rawget(player, \\"__iprops\\").Name or \\"Player\\")
            local function bpart(nm, size, p)
                local part = eR.Instance.new(\\"Part\\")
                wrap(part, \\"Part\\")
                local rp = rawget(part, \\"__iprops\\")
                rp.Name = nm
                rp.Size = size
                rp.Position = p
                rp.CFrame = CF.new(p.X, p.Y, p.Z)
                rp.TopSurface = enum(\\"SurfaceType\\", \\"Smooth\\")
                rp.BottomSurface = enum(\\"SurfaceType\\", \\"Smooth\\")
                set_parent(part, char)
                return part
            end
            local root = bpart(\\"HumanoidRootPart\\", V3.new(2, 2, 1), pos)
            bpart(\\"Head\\", V3.new(2, 1, 1), V3.new(pos.X, pos.Y + 1.5, pos.Z))
            bpart(\\"Torso\\", V3.new(2, 2, 1), pos)
            bpart(\\"Left Arm\\", V3.new(1, 2, 1), V3.new(pos.X - 1.5, pos.Y, pos.Z))
            bpart(\\"Right Arm\\", V3.new(1, 2, 1), V3.new(pos.X + 1.5, pos.Y, pos.Z))
            bpart(\\"Left Leg\\", V3.new(1, 2, 1), V3.new(pos.X - 0.5, pos.Y - 2, pos.Z))
            bpart(\\"Right Leg\\", V3.new(1, 2, 1), V3.new(pos.X + 0.5, pos.Y - 2, pos.Z))
            local hum = eR.Instance.new(\\"Humanoid\\")
            wrap(hum, \\"Humanoid\\")
            rawget(hum, \\"__iprops\\").RigType = enum(\\"HumanoidRigType\\", \\"R6\\")
            set_parent(hum, char)
            rawget(char, \\"__iprops\\").PrimaryPart = root
            set_parent(char, ws)
            rawset(player, \\"Character\\", char)
            rawget(player, \\"__iprops\\").Character = char
            local sig = rawget(player, \\"__isigs\\") and rawget(player, \\"__isigs\\").CharacterAdded
            if sig then pcall(fire, player, \\"CharacterAdded\\", char) end
            return char
        end
        set_parent(ws, game)
    end
    -- â”€â”€ Luau-shaped globals â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    rawset(eR, \\"_VERSION\\", \\"Luau\\")
do
    local function set_global(name, value)
        rawset(eR, name, value)
        local gg = rawget(eR, \\"_G\\")
        if type(gg) == \\"table\\" then rawset(gg, name, value) end
        if type(_G) == \\"table\\" then rawset(_G, name, value) end
    end
    set_global(\\"version\\", function() return \\"0.645.0.6450440\\" end)
    set_global(\\"gcinfo\\", function() return math.floor(collectgarbage(\\"count\\")) end)
    set_global(\\"newproxy\\", function(mt)
        local t = setmetatable({}, type(mt) == \\"table\\" and mt or {})
        rawset(t, \\"__ud\\", true)
        return t
    end)
    set_global(\\"ypcall\\", function(...) return pcall(...) end)
    set_global(\\"printidentity\\", function() return nil end)
    local function settings_like()
        local s = wrap({ __instance = true, __type = \\"Instance\\" }, \\"Settings\\")
        rawget(s, \\"__iprops\\").Name = \\"Settings\\"
        return s
    end
    set_global(\\"settings\\", settings_like)
    set_global(\\"UserSettings\\", settings_like)
    set_global(\\"DebuggerManager\\", settings_like)
end
    rawset(eR, \\"load\\", false)
    if type(LUNR_REAL_G) == \\"table\\" then rawset(LUNR_REAL_G, \\"load\\", nil) end
    do
        local slib = rawget(eR, \\"string\\")
        if type(slib) == \\"table\\" then
            rawset(slib, \\"dump\\", nil)
            local base_fmt = slib.format
            rawset(slib, \\"format\\", function(fmt, ...)
                if type(fmt) == \\"string\\" and fmt:find(\\"%%p\\") then
                    error(\\"invalid option '%p' to 'format'\\", 2)
                end
                return base_fmt(fmt, ...)
            end)
        end
    end
    rawset(eR, \\"printidentity\\", function() end)
    local mm = eR.math
    if type(mm) == \\"table\\" then
        rawset(mm, \\"tointeger\\", nil)
        rawset(mm, \\"type\\", nil)
        rawset(mm, \\"tofloat\\", function(n) return tonumber(n) or 0 end)
    end
    rawset(eR, \\"io\\", nil)
    rawset(eR, \\"package\\", false)
    local u8 = rawget(eR, \\"utf8\\")
    if type(u8) == \\"table\\" then
        rawset(u8, \\"char\\", function(...)
            local out = {}
            for i = 1, select(\\"#\\", ...) do
                local c = select(i, ...)
                if type(c) ~= \\"number\\" then error(\\"bad argument #\\" .. i .. \\" to 'char' (number expected)\\", 2) end
                if c < 0 or c > 0x7FFFFFFF then error(\\"value out of range\\", 2) end
                out[i] = string.char(c)
            end
            return table.concat(out)
        end)
        rawset(u8, \\"codepoint\\", function(s, i, j)
            i = i or 1; j = j or i
            local a, b = string.byte(tostring(s), i, j)
            if a == nil then error(\\"index out of range\\", 2) end
            return a, b or a
        end)
    end
    rawset(eR, \\"os\\", rawget(eR, \\"os\\"))
    local real_debug = eR.debug
    if type(real_debug) == \\"table\\" then
        rawset(real_debug, \\"sethook\\", nil)
        rawset(real_debug, \\"getlocal\\", nil)
        rawset(real_debug, \\"setlocal\\", nil)
    end
    rawset(eR, \\"gcinfo\\", function() return 1024 end)
    local base_tostring = rawget(eR, \\"tostring\\") or tostring
    rawset(eR, \\"tostring\\", function(v)
        if type(v) == \\"table\\" and rawget(v, \\"__iw\\") then
            local p = rawget(v, \\"__iprops\\")
            return tostring(p and p.Name or rawget(v, \\"__cls\\") or \\"Instance\\")
        end
        if type(v) == \\"number\\" then
            if v ~= v then return \\"nan\\" end
            if v == math.huge then return \\"inf\\" end
            if v == -math.huge then return \\"-inf\\" end
            if v == math.floor(v) and math.abs(v) < 1e15 then
                if math.abs(v) < 2147483648 then return string.format(\\"%d\\", v) end
                return string.format(\\"%.0f\\", v)
            end
            local s = string.format(\\"%.17g\\", v)
            return s
        end
        return base_tostring(v)
    end)
    local function make_ui_stub(prefix)
        local stub = {}
        local function chain(method)
            return function(_, ...)
                return make_ui_stub(tostring(prefix) .. \\":\\" .. tostring(method))
            end
        end
        local methods = {
            \\"MakeWindow\\", \\"CreateWindow\\", \\"Create\\", \\"CreateTab\\", \\"AddTab\\", \\"NewTab\\",
            \\"CreateSection\\", \\"AddSection\\", \\"NewSection\\", \\"CreateLabel\\", \\"AddLabel\\",
            \\"CreateButton\\", \\"AddButton\\", \\"CreateToggle\\", \\"AddToggle\\", \\"CreateSlider\\",
            \\"AddSlider\\", \\"CreateDropdown\\", \\"AddDropdown\\", \\"CreateKeybind\\", \\"AddKeybind\\",
            \\"CreateColorPicker\\", \\"AddColorPicker\\", \\"CreateInput\\", \\"AddInput\\",
            \\"Notify\\", \\"Prompt\\", \\"Destroy\\", \\"GetConfig\\", \\"SetConfig\\"
        }
        for _, method in ipairs(methods) do stub[method] = chain(method) end
        setmetatable(stub, {
            __index = function(_, key)
                if type(key) == \\"string\\" then return chain(key) end
                return nil
            end
        })
        return stub
    end
    local function compile_with_env(chunk, name, mode, env)
        if type(chunk) ~= \\"string\\" then return nil, \\"bad argument #1 (string expected)\\" end
        local last_url = rawget(eR, \\"__last_http_url\\")
        if last_url ~= nil then rawset(eR, \\"__last_http_url\\", nil) end
        local hint = tostring(last_url or \\"\\") .. \\" \\" .. chunk:sub(1, 200)
        hint = hint:lower()
        local lib = nil
        for _, item in ipairs({
            { \\"rayfield\\", \\"Rayfield\\" }, { \\"windui\\", \\"WindUI\\" }, { \\"fluent\\", \\"Fluent\\" },
            { \\"tora-library\\", \\"Tora_Library\\" }, { \\"orion\\", \\"OrionLib\\" }, { \\"kavo\\", \\"Kavo\\" },
            { \\"venyx\\", \\"Venyx\\" }, { \\"sirius\\", \\"Sirius\\" }, { \\"linoria\\", \\"Linoria\\" },
            { \\"wally\\", \\"Wally\\" }, { \\"dex\\", \\"Dex\\" }, { \\"infinite\\", \\"InfiniteYield\\" },
            { \\"hydroxide\\", \\"Hydroxide\\" }, { \\"simplespy\\", \\"SimpleSpy\\" }, { \\"remotespy\\", \\"RemoteSpy\\" }
        }) do
            if hint:find(item[1], 1, true) then lib = item[2] break end
        end
        if lib == nil then
            local low = chunk:lower()
            if low:find(\\"makewindow\\", 1, true) or low:find(\\"createwindow\\", 1, true) then
                lib = \\"Library\\"
            end
        end
        if lib then
            return function() return make_ui_stub(lib) end
        end
        local comp = LUNR_ORIGINAL_LOAD
        if type(comp) == \\"function\\" then
            local ok, fn, err = pcall(comp, chunk, name or \\"chunk\\", mode or \\"t\\", env)
            if ok and fn then return fn end
            local ok2, converted = pcall(I, chunk)
            if ok2 and type(converted) == \\"string\\" and converted ~= chunk then
                local ok3, fn2, err2 = pcall(comp, converted, name or \\"chunk\\", mode or \\"t\\", env)
                if ok3 and fn2 then return fn2 end
                return nil, err2 or err or \\"syntax error\\"
            end
            return nil, err or \\"syntax error\\"
        end
        return nil, \\"load unavailable\\"
    end
    rawset(eR, \\"load\\", nil)
    if type(LUNR_REAL_G) == \\"table\\" then rawset(LUNR_REAL_G, \\"load\\", nil) end
    rawset(eR, \\"loadstring\\", function(chunk, name)
        if type(chunk) ~= \\"string\\" then return nil, \\"bad argument #1 (string expected)\\" end
        return compile_with_env(chunk, name or \\"=(loadstring)\\", \\"t\\", eR)
    end)
    rawset(eR, \\"settings\\", function()
        local st = { __instance = true, __type = \\"Instance\\", Name = \\"Settings\\", ClassName = \\"Settings\\" }
        return wrap(st, \\"Settings\\")
    end)
    do
        local tlib = rawget(eR, \\"table\\") or table
        local function freeze_lib(tb)
            if type(tb) ~= \\"table\\" or rawget(tb, \\"__frozen\\") then return end
            rawset(tb, \\"__frozen\\", true)
            local mt = LUNR_real_getmetatable and LUNR_real_getmetatable(tb) or nil
            mt = mt or {}
            local store = {}
            local count = 0
            for k, v in pairs(tb) do
                if k ~= \\"__frozen\\" then store[k] = v; rawset(tb, k, nil); count = count + 1 end
            end
            mt.__index = store
            mt.__newindex = function() error(\\"attempt to modify a read-only table\\", 2) end
            mt.__len = function() return #store end
            mt.__pairs = function() return next, store, nil end
            pcall(setmetatable, tb, mt)
        end
        rawset(tlib, \\"freeze\\", function(tb)
            if type(tb) ~= \\"table\\" then error(\\"table.freeze only accepts tables\\", 2) end
            freeze_lib(tb)
            return tb
        end)
        rawset(tlib, \\"isfrozen\\", function(tb)
            return type(tb) == \\"table\\" and rawget(tb, \\"__frozen\\") == true
        end)
        for _, n in ipairs({ \\"math\\", \\"string\\", \\"table\\", \\"coroutine\\", \\"bit32\\", \\"os\\", \\"utf8\\" }) do
            local lib = rawget(eR, n)
            if type(lib) ~= \\"table\\" then lib = _G[n] end
            if type(lib) == \\"table\\" then
                rawset(eR, n, lib)
                freeze_lib(lib)
                if type(_G) == \\"table\\" then rawset(_G, n, lib) end
            end
        end
    end
    return eR
end

    function LUNR_FIDELITY.install(eR)
        local DT = {
            Vector2 = Vector2, Vector3 = Vector3, Vector2int16 = Vector2int16, Vector3int16 = Vector3int16,
            CFrame = CFrame, Color3 = Color3, BrickColor = BrickColor, UDim = UDim, UDim2 = UDim2,
            Rect = Rect, Ray = Ray, Region3 = Region3, Region3int16 = Region3int16,
            NumberRange = NumberRange, NumberSequence = NumberSequence, ColorSequence = ColorSequence,
            NumberSequenceKeypoint = NumberSequenceKeypoint, ColorSequenceKeypoint = ColorSequenceKeypoint,
            TweenInfo = TweenInfo, PhysicalProperties = PhysicalProperties, Random = Random, DateTime = DateTime,
            RaycastParams = RaycastParams, OverlapParams = OverlapParams, PathWaypoint = PathWaypoint,
            Axes = Axes, Faces = Faces, Font = Font,
        }
        for name, lib in pairs(DT) do
            rawset(eR, name, lib)
        end
        rawset(eR, \\"Enum\\", Enum)
        local base_type = eR.type or type
        local base_typeof = eR.typeof or typeof
        local function is_data(v)
            if type(v) ~= \\"table\\" then return false end
            if rawget(v, \\"__dt\\") ~= nil then return true end
            if rawget(v, \\"__ud\\") then return true end
            if rawget(v, \\"__instance\\") then return true end
            local t = rawget(v, \\"__type\\")
            return t == \\"Instance\\"
        end
        rawset(eR, \\"type\\", function(v)
            if type(v) == \\"table\\" and rawget(v, \\"__dt\\") == \\"Vector3\\" then return \\"vector\\" end
            if is_data(v) then return \\"userdata\\" end
            return base_type(v)
        end)
        rawset(eR, \\"typeof\\", function(v)
            if type(v) == \\"table\\" then
                local dt = rawget(v, \\"__dt\\")
                if dt then return dt end
                local ty = rawget(v, \\"__type\\")
                if ty == \\"Instance\\" then
                    local oks, ts = pcall(tostring, v)
                    if oks and type(ts) == \\"string\\" and ts:match(\\"^Enum%.[%w_]+%.[%w_]+$\\") then return \\"EnumItem\\" end
                end
                if ty then return ty end
                if rawget(v, \\"__ud\\") then return \\"userdata\\" end
            end
            return base_typeof(v)
        end)
        local base_getmt = eR.getmetatable or getmetatable
        rawset(eR, \\"getmetatable\\", function(v)
            if type(v) == \\"table\\" and (rawget(v, \\"__instance\\") or rawget(v, \\"__dt\\") ~= nil) then
                return \\"The metatable is locked\\"
            end
            if type(v) == \\"table\\" and rawget(v, \\"__type\\") == \\"Instance\\" then
                return \\"The metatable is locked\\"
            end
            return base_getmt(v)
        end)
        local clock_off = 0
        if type(eR.os) == \\"table\\" and type(rawget(eR.os, \\"clock\\")) == \\"function\\" then
            local base_clock = rawget(eR.os, \\"clock\\")
            rawset(eR.os, \\"clock\\", function() return base_clock() + clock_off end)
        end
        local adv = function(dt) clock_off = clock_off + dt end
        rawset(_G, \\"LUNR_ADVANCE\\", adv)
        local tasklib = LUNR_FIDELITY.make_task(adv)
        LUNR_FIDELITY.task = tasklib
        rawset(eR, \\"task\\", tasklib)
        rawset(eR, \\"wait\\", function(sec)
            local elapsed = tasklib.wait(sec)
            return elapsed, elapsed
        end)
        rawset(eR, \\"delay\\", function(sec, fn, ...) return tasklib.delay(sec, fn, ...) end)
        rawset(eR, \\"spawn\\", function(fn, ...) return tasklib.spawn(fn, ...) end)
        rawset(eR, \\"tick\\", function() return os.time() + (os.clock() % 1) end)
        rawset(eR, \\"time\\", function() return os.clock() end)
        rawset(eR, \\"elapsedTime\\", function() return os.clock() end)
        rawset(eR, \\"gcinfo\\", function()
            collectgarbage(\\"collect\\")
            return 320 + math.floor(collectgarbage(\\"count\\"))
        end)
        rawset(eR, \\"settings\\", function()
            return {
                GetPropertyChangedSignal = function(_, n) return LUNR_FIDELITY.Signal(\\"Settings.\\" .. tostring(n)) end,
                Set = function() end,
                Get = function() return nil end,
            }
        end)
        rawset(eR, \\"ypcall\\", function(fn, ...)
            local ok, a, b = pcall(fn, ...)
            if ok then return true, a, b end
            return false, a
        end)
        rawset(eR, \\"Version\\", function() return \\"0.693.0.6931710\\" end)
        rawset(eR, \\"UserSettings\\", function()
            return {
                GetService = function(self, n) return nil end,
                IsUserFeatureEnabled = function(self, n) return false end,
                ResetToDefault = function() end,
            }
        end)
        local PROXY = setmetatable({}, { __name = \\"userdata\\" })
        rawset(eR, \\"newproxy\\", function(mt)
            local t = setmetatable({}, type(mt) == \\"table\\" and mt or {})
            rawset(t, \\"__ud\\", true)
            return t
        end)
        rawset(eR, \\"gcinfo\\", rawget(eR, \\"gcinfo\\"))
        local ST = { __name = \\"SharedTable\\" }
        ST.__index = function(self, k)
            local store = rawget(self, \\"__st\\")
            if k == \\"size\\" then return function() local n = 0; for _ in pairs(store) do n = n + 1 end; return n end end
            if k == \\"get\\" then return function(_, key) return store[key] end end
            if k == \\"set\\" then return function(_, key, value) store[key] = value end end
            if k == \\"increment\\" then return function(_, key, delta) local old = num(store[key]); store[key] = old + num(delta); return old end end
            if k == \\"clone\\" then return function() local t = setmetatable({ __st = {}, __frozen = false }, ST); rawset(t, \\"__dt\\", \\"SharedTable\\"); for k2, v2 in pairs(store) do rawget(t, \\"__st\\")[k2] = v2 end; return t end end
            if k == \\"update\\" then return function(_, key, fn) store[key] = fn(store[key]); return store[key] end end
            return store[k]
        end
        ST.__newindex = function(self, k, v)
            if rawget(self, \\"__frozen\\") then error(\\"attempt to modify a frozen SharedTable\\", 2) end
            local tk, tv = type(k), type(v)
            if tk ~= \\"string\\" and tk ~= \\"number\\" then error(\\"invalid SharedTable key type: \\" .. tk, 2) end
            if not (tv == \\"nil\\" or tv == \\"number\\" or tv == \\"string\\" or tv == \\"boolean\\" or (tv == \\"table\\" and rawget(v, \\"__dt\\") == \\"SharedTable\\")) then
                error(\\"invalid SharedTable value type: \\" .. tv, 2)
            end
            rawget(self, \\"__st\\")[k] = v
        end
        local SharedTable = {}
        SharedTable.new = function(t) local s = setmetatable({ __st = {}, __frozen = false }, ST); rawset(s, \\"__dt\\", \\"SharedTable\\"); if type(t) == \\"table\\" then for k, v in pairs(t) do rawget(s, \\"__st\\")[k] = v end end; return s end
        SharedTable.clone = function(s) return s:clone() end
        SharedTable.clear = function(s) for k in pairs(rawget(s, \\"__st\\")) do rawget(s, \\"__st\\")[k] = nil end end
        SharedTable.increment = function(s, k, d) return s:increment(k, d) end
        SharedTable.isSharedTable = function(s) return type(s) == \\"table\\" and rawget(s, \\"__dt\\") == \\"SharedTable\\" end
        SharedTable.size = function(s) local n = 0; for _ in pairs(rawget(s, \\"__st\\")) do n = n + 1 end; return n end
        SharedTable.update = function(s, k, fn) local st = rawget(s, \\"__st\\"); st[k] = fn(st[k]); return s end
        SharedTable.isFrozen = function(s) return type(s) == \\"table\\" and rawget(s, \\"__frozen\\") == true end
        SharedTable.cloneAndFreeze = function(s)
            local c = SharedTable.clone(s)
            rawset(c, \\"__frozen\\", true)
            return c
        end
        rawset(eR, \\"SharedTable\\", SharedTable)
        local function curve_key(name)
            local mt = { __name = name }
            mt.__index = function(self, k)
                if k == \\"LeftTangent\\" or k == \\"RightTangent\\" then return 0 end
                return rawget(self, k)
            end
            mt.__newindex = function() error(\\"Unable to assign property. Property is read-only\\", 2) end
            local lib = {}
            lib.new = function(a, b, c)
                local t = obj(mt, {})
                rawset(t, \\"Time\\", num(a))
                rawset(t, \\"Value\\", b)
                rawset(t, \\"Interpolation\\", c or (LUNR_FIDELITY.Enum and LUNR_FIDELITY.Enum.KeyInterpolationMode and LUNR_FIDELITY.Enum.KeyInterpolationMode.Linear))
                return t
            end
            return lib
        end
        rawset(eR, \\"ValueCurveKey\\", curve_key(\\"ValueCurveKey\\"))
        rawset(eR, \\"FloatCurveKey\\", curve_key(\\"FloatCurveKey\\"))
        rawset(eR, \\"RotationCurveKey\\", curve_key(\\"RotationCurveKey\\"))
        local SC = { __name = \\"SecurityCapabilities\\" }
        local function sc_set()
            local t = obj(SC, { set = {} })
            return t
        end
        SC.__index = function(self, k)
            if k == \\"Add\\" then return function(a, item) rawget(a, \\"set\\")[tostring(item)] = true; return a end end
            if k == \\"Remove\\" then return function(a, item) rawget(a, \\"set\\")[tostring(item)] = nil; return a end end
            if k == \\"Contains\\" then return function(a, item) return rawget(a, \\"set\\")[tostring(item)] == true end end
            return nil
        end
        local SecurityCapabilities = {}
        SecurityCapabilities.new = function(...)
            local s = sc_set()
            local args = { ... }
            if #args == 1 and type(args[1]) == \\"table\\" and rawget(args[1], \\"__dt\\") == nil then args = args[1] end
            for _, e in ipairs(args) do rawget(s, \\"set\\")[tostring(e)] = true end
            return s
        end
        SecurityCapabilities.fromCurrent = function() return sc_set() end
        rawset(eR, \\"SecurityCapabilities\\", SecurityCapabilities)
        local CSP = { __name = \\"CatalogSearchParams\\" }
        local function readonly_list(src)
            local out = {}
            for i, v in ipairs(src or {}) do out[i] = v end
            rawset(out, \\"__readonly\\", true)
            return out
        end
        local CSP_DEFAULTS
        CSP.__index = function(self, k)
            local store = rawget(self, \\"__p\\")
            local v = store[k]
            if v ~= nil then return v end
            return CSP_DEFAULTS and CSP_DEFAULTS[k]
        end
        CSP.__newindex = function(self, k, v)
            if k == \\"BundleTypes\\" or k == \\"AssetTypes\\" then v = readonly_list(v) end
            rawget(self, \\"__p\\")[k] = v
        end
        local E = LUNR_FIDELITY.Enum
        CSP_DEFAULTS = {
            SearchKeyword = \\"\\",
            MinPrice = 0,
            MaxPrice = 0,
            Limit = 10,
            CreatorName = \\"\\",
            CreatorId = 0,
            IncludeOffSale = false,
            BundleTypes = readonly_list({}),
            AssetTypes = readonly_list({}),
            SortType = E and E.CatalogSortType and E.CatalogSortType.Relevance,
            SortAggregation = E and E.CatalogSortAggregation and (E.CatalogSortAggregation.Past12Hours or E.CatalogSortAggregation:GetEnumItems()[1]),
            CategoryFilter = E and E.CatalogCategoryFilter and (E.CatalogCategoryFilter.None or E.CatalogCategoryFilter:GetEnumItems()[1]),
            SalesTypeFilter = E and E.CatalogSalesTypeFilter and (E.CatalogSalesTypeFilter.All or E.CatalogSalesTypeFilter:GetEnumItems()[1]),
        }
        rawset(eR, \\"CatalogSearchParams\\", { new = function() return obj(CSP, { __p = {} }) end })
        local tb = rawget(eR, \\"table\\")
        if type(tb) == \\"table\\" and type(rawget(tb, \\"insert\\")) == \\"function\\" then
            local base_insert = rawget(tb, \\"insert\\")
            rawset(tb, \\"insert\\", function(t, ...)
                if type(t) == \\"table\\" and rawget(t, \\"__readonly\\") then
                    error(\\"attempt to modify a read-only table\\", 2)
                end
                return base_insert(t, ...)
            end)
        end
        local RS = { __name = \\"RaycastResult\\" }
        RS.__index = function(self, k)
            if k == \\"Position\\" then return self.position end
            if k == \\"Normal\\" then return self.normal end
            if k == \\"Instance\\" then return self.instance end
            if k == \\"Distance\\" then return self.distance end
            if k == \\"Material\\" then return self.material end
            return nil
        end
        LUNR_FIDELITY.new_raycast_result = function(pos, normal, inst, dist, mat)
            return obj(RS, { position = pos, normal = normal, instance = inst, distance = dist, material = mat or (Enum.Material and Enum.Material.Plastic) })
        end
        local strlib = eR.string or _G.string
        if type(strlib) == \\"table\\" then
            strlib.split = function(s, sep)
                local out = {}
                s = tostring(s)
                if sep == nil then
                    for piece in s:gmatch(\\"%S+\\") do out[#out + 1] = piece end
                    return out
                end
                sep = tostring(sep)
                if sep == \\"\\" then
                    for i = 1, #s do out[i] = s:sub(i, i) end
                    return out
                end
                local pos = 1
                while true do
                    local a, b = s:find(sep, pos, true)
                    if not a then out[#out + 1] = s:sub(pos); break end
                    out[#out + 1] = s:sub(pos, a - 1)
                    pos = b + 1
                end
                return out
            end
            rawset(eR, \\"string\\", strlib)
        end
        local u8 = eR.utf8 or _G.utf8
        if type(u8) == \\"table\\" then
            local function cp_at(s, i)
                local b = string.byte(s, i)
                if not b then return nil end
                if b < 0x80 then return b end
                if b < 0xE0 then return (b - 0xC0) * 0x40 + ((string.byte(s, i + 1) or 0x80) - 0x80) end
                if b < 0xF0 then return (b - 0xE0) * 0x1000 + ((string.byte(s, i + 1) or 0x80) - 0x80) * 0x40 + ((string.byte(s, i + 2) or 0x80) - 0x80) end
                return (b - 0xF0) * 0x40000 + ((string.byte(s, i + 1) or 0x80) - 0x80) * 0x1000 + ((string.byte(s, i + 2) or 0x80) - 0x80) * 0x40 + ((string.byte(s, i + 3) or 0x80) - 0x80)
            end
            local function cp_size(b)
                if b >= 0xF0 then return 4 end
                if b >= 0xE0 then return 3 end
                if b >= 0xC0 then return 2 end
                return 1
            end
            u8.char = function(...)
                local cps = { ... }
                local out = {}
                for _, cp in ipairs(cps) do
                    if cp < 0x80 then out[#out + 1] = string.char(cp)
                    elseif cp < 0x800 then out[#out + 1] = string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40)
                    elseif cp < 0x10000 then out[#out + 1] = string.char(0xE0 + math.floor(cp / 0x1000), 0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
                    else out[#out + 1] = string.char(0xF0 + math.floor(cp / 0x40000), 0x80 + math.floor(cp / 0x1000) % 0x40, 0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40) end
                end
                return table.concat(out)
            end
            u8.codepoint = function(s, i, j)
                i = i or 1
                j = j or i
                local out = {}
                local pos = i
                while pos <= j do
                    local cp = cp_at(s, pos)
                    if cp == nil then break end
                    out[#out + 1] = cp
                    pos = pos + cp_size(string.byte(s, pos) or 0)
                end
                return table.unpack(out)
            end
            u8.codes = function(s)
                local i, n = 0, #s
                return function()
                    if i >= n then return nil end
                    local start = i + 1
                    local cp = cp_at(s, start)
                    i = start + cp_size(string.byte(s, start) or 0) - 1
                    return start, cp
                end
            end
            u8.offset = function(s, n, i)
                i = i or 1
                if n == 0 then
                    local pos = i
                    while pos > 1 and (string.byte(s, pos) or 0) >= 0x80 and (string.byte(s, pos) or 0) < 0xC0 do pos = pos - 1 end
                    return pos
                end
                local pos = i
                if n > 0 then
                    if n > 1 then
                        for _ = 2, n do pos = pos + cp_size(string.byte(s, pos) or 0) end
                    end
                else
                    for _ = 0, -n - 1 do
                        pos = pos - 1
                        while pos > 1 and (string.byte(s, pos) or 0) >= 0x80 and (string.byte(s, pos) or 0) < 0xC0 do pos = pos - 1 end
                    end
                end
                return pos
            end
            u8.charpattern = u8.charpattern or \\"[%z\1-\127\194-\244][\128-\191]*\\"
            rawset(eR, \\"utf8\\", u8)
        end
        local fenv_map = setmetatable({}, { __mode = \\"k\\" })
        rawset(eR, \\"__fenv_map\\", fenv_map)
        rawset(eR, \\"__last_env\\", nil)
        local env_proxy = setmetatable({}, {
            __index = function(_, k) return eR[k] end,
            __newindex = function(_, k, v) rawset(eR, k, v) end,
        })
        rawset(eR, \\"getfenv\\", function(fn)
            if type(fn) == \\"function\\" then
                local cached = fenv_map[fn]
                if cached ~= nil then return cached end
                local i = 1
                while i < 64 do
                    local n, v = LUNR_real_getupvalue(fn, i)
                    if n == nil then break end
                    if n == \\"_ENV\\" then return v end
                    i = i + 1
                end
                return eR
            end
            local ok, info = pcall(LUNR_real_getinfo, 2, \\"f\\")
            for lvl = 2, 8 do
                local ok2, inf = pcall(LUNR_real_getinfo, lvl, \\"f\\")
                if ok2 and type(inf) == \\"table\\" and type(inf.func) == \\"function\\" then
                    local cached2 = fenv_map[inf.func]
                    if cached2 ~= nil then return cached2 end
                end
            end
            if ok and type(info) == \\"table\\" and type(info.func) == \\"function\\" then
                local cached = fenv_map[info.func]
                if cached ~= nil then return cached end
            end
            local last_env = rawget(eR, \\"__last_env\\")
            if last_env ~= nil then
                rawset(eR, \\"__last_env\\", nil)
                return last_env
            end
            return env_proxy
        end)
        rawset(eR, \\"setfenv\\", function(fn, env)
            if type(fn) ~= \\"function\\" then return fn end
            local dbg = rawget(eR, \\"debug\\")
            if type(dbg) == \\"table\\" and type(dbg.getinfo) == \\"function\\" then
                local oki, inf = pcall(dbg.getinfo, fn, \\"S\\")
                if oki and type(inf) == \\"table\\" and inf.what == \\"C\\" then
                    error(\\"'setfenv' cannot change environment of given object\\", 2)
                end
            end
            if type(env) == \\"table\\" then
                fenv_map[fn] = env
                rawset(eR, \\"__last_env\\", env)
                rawset(_G, \\"LUNR_LAST_FENV\\", env)
            end
            local i = 1
            while i < 64 do
                local n = LUNR_real_getupvalue(fn, i)
                if n == nil then break end
                if n == \\"_ENV\\" then LUNR_real_setupvalue(fn, i, env); return fn end
                i = i + 1
            end
            error(\\"'setfenv' cannot change environment of given object\\", 2)
        end)
        local u8 = rawget(eR, \\"utf8\\")
        if type(u8) ~= \\"table\\" then u8 = {} end
        rawset(u8, \\"__lunr_utf8_mark\\", \\"yes\\")
        local function cp_at(s, i)
            local b = string.byte(s, i)
            if not b then return nil end
            if b < 0x80 then return b end
            if b < 0xE0 then return (b - 0xC0) * 0x40 + ((string.byte(s, i + 1) or 0x80) - 0x80) end
            if b < 0xF0 then return (b - 0xE0) * 0x1000 + ((string.byte(s, i + 1) or 0x80) - 0x80) * 0x40 + ((string.byte(s, i + 2) or 0x80) - 0x80) end
            return (b - 0xF0) * 0x40000 + ((string.byte(s, i + 1) or 0x80) - 0x80) * 0x1000 + ((string.byte(s, i + 2) or 0x80) - 0x80) * 0x40 + ((string.byte(s, i + 3) or 0x80) - 0x80)
        end
        local function cp_size(b)
            if b >= 0xF0 then return 4 end
            if b >= 0xE0 then return 3 end
            if b >= 0xC0 then return 2 end
            return 1
        end
        rawset(u8, \\"char\\", function(...)
            local cps = { ... }
            local out = {}
            for _, cp in ipairs(cps) do
                if cp < 0x80 then out[#out + 1] = string.char(cp)
                elseif cp < 0x800 then out[#out + 1] = string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40)
                elseif cp < 0x10000 then out[#out + 1] = string.char(0xE0 + math.floor(cp / 0x1000), 0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
                else out[#out + 1] = string.char(0xF0 + math.floor(cp / 0x40000), 0x80 + math.floor(cp / 0x1000) % 0x40, 0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40) end
            end
            return table.concat(out)
        end)
        rawset(u8, \\"byte\\", function(s, i, j) return string.byte(s, i, j) end)
        rawset(u8, \\"len\\", LUNR_UTF8_LEN)
        rawset(u8, \\"codepoint\\", function(s, i, j)
            s = tostring(s); i = i or 1; j = j or i
            local out = {}
            local pos = i
            while pos <= j do
                local cp = cp_at(s, pos)
                if cp == nil then break end
                out[#out + 1] = cp
                pos = pos + cp_size(string.byte(s, pos) or 0)
            end
            return table.unpack(out)
        end)
        rawset(u8, \\"codes\\", function(s)
            local i, n = 0, #s
            return function()
                if i >= n then return nil end
                local start = i + 1
                local cp = cp_at(s, start)
                i = start + cp_size(string.byte(s, start) or 0) - 1
                return start, cp
            end
        end)
        rawset(u8, \\"offset\\", function(s, n, i)
            i = i or 1
            if n == 0 then
                local pos = i
                while pos > 1 and (string.byte(s, pos) or 0) >= 0x80 and (string.byte(s, pos) or 0) < 0xC0 do pos = pos - 1 end
                return pos
            end
            local pos = i
            if n > 0 then
                if n > 1 then
                    for _ = 2, n do pos = pos + cp_size(string.byte(s, pos) or 0) end
                end
            else
                for _ = 0, -n - 1 do
                    pos = pos - 1
                    while pos > 1 and (string.byte(s, pos) or 0) >= 0x80 and (string.byte(s, pos) or 0) < 0xC0 do pos = pos - 1 end
                end
            end
            return pos
        end)
        rawset(u8, \\"charpattern\\", rawget(u8, \\"charpattern\\") or \\"[%z\1-\127\194-\244][\128-\191]*\\")
        rawset(u8, \\"nfcnormalize\\", rawget(u8, \\"nfcnormalize\\") or function(s) return s end)
        rawset(u8, \\"nfdnormalize\\", rawget(u8, \\"nfdnormalize\\") or function(s) return s end)
        rawset(u8, \\"graphemes\\", function(s, i)
            s = tostring(s); i = (i or 1) - 1
            return function()
                if i >= #s then return nil end
                local a = i + 1
                local b = a
                while b < #s do
                    local c = s:byte(b + 1)
                    if not (c and c >= 0x80 and c < 0xC0) then break end
                    b = b + 1
                end
                i = b
                return a, b
            end
        end)
        rawset(eR, \\"utf8\\", u8)
        rawset(_G, \\"utf8\\", u8)
        local mm = rawget(eR, \\"math\\") or math
        if type(mm) == \\"table\\" and rawget(mm, \\"nan\\") == nil then rawset(mm, \\"nan\\", 0 / 0) end
        local g = rawget(eR, \\"game\\") or eR.game or rawget(_G, \\"game\\") or game
        local ws = rawget(eR, \\"workspace\\") or eR.workspace or rawget(_G, \\"workspace\\") or workspace
        if type(g) == \\"table\\" then
            rawset(eR, \\"game\\", g)
            if type(ws) == \\"table\\" then
                rawset(eR, \\"workspace\\", ws)
                rawset(g, \\"Workspace\\", ws)
                rawset(ws, \\"Clone\\", function() error(\\"Workspace cannot be cloned\\", 2) end)
                rawset(ws, \\"Destroy\\", function() error(\\"Workspace cannot be destroyed\\", 2) end)
            end
            rawset(g, \\"Clone\\", function() error(\\"game cannot be cloned\\", 2) end)
            rawset(g, \\"Destroy\\", function() error(\\"game cannot be destroyed\\", 2) end)
            local base_gs = g.GetService
            if type(base_gs) == \\"function\\" then
                rawset(g, \\"__base_gs\\", base_gs)
            end
        end
        return eR
    end
end



function LUNR_forge_fix(eR, R)
    if type(eR) ~= \\"table\\" or rawget(eR, \\"__fin\\") then return eR end
    rawset(eR, \\"__fin\\", true)
    local function mk(n)
        n = math.floor(tonumber(n) or 0)
        return { __buffer = true, data = string.rep(\\"\0\\", n), length = n }
    end
    local B = {}
    B.create = mk
    B.fromstring = function(s)
        s = tostring(s or \\"\\")
        return { __buffer = true, data = s, length = #s }
    end
    B.tostring = function(b) return rawget(b, \\"data\\") or \\"\\" end
    B.len = function(b) return #(rawget(b, \\"data\\") or \\"\\") end
    B.readu8 = function(b, p) return string.byte(rawget(b, \\"data\\"), p + 1) or 0 end
    B.writeu8 = function(b, p, v)
        local d = rawget(b, \\"data\\")
        rawset(b, \\"data\\", d:sub(1, p) .. string.char(math.floor(tonumber(v) or 0) % 256) .. d:sub(p + 2))
    end
    B.readu16 = function(b, p) local d = rawget(b, \\"data\\"); local a, c = string.byte(d, p + 1, p + 2); return a + c * 256 end
    B.readu32 = function(b, p) local d = rawget(b, \\"data\\"); local a, c, e, f = string.byte(d, p + 1, p + 4); return a + c * 256 + e * 65536 + f * 16777216 end
    B.readi8 = function(b, p) local v = B.readu8(b, p); if v > 127 then v = v - 256 end return v end
    B.readstring = function(b, p, n) return rawget(b, \\"data\\"):sub(p + 1, p + n) end
    B.writestring = function(b, p, s, n)
        n = n or #s
        local d = rawget(b, \\"data\\")
        rawset(b, \\"data\\", d:sub(1, p) .. s:sub(1, n) .. d:sub(p + n + 1))
    end
    local ActiveBuffer = rawget(_G, \\"buffer\\") or B
    eR.buffer = ActiveBuffer
    rawset(eR, \\"buffer\\", ActiveBuffer)
    if type(ActiveBuffer) == \\"table\\" then
        local function pack32(v)
            v = math.floor(tonumber(v) or 0) % 4294967296
            local out = {}
            for i = 1, 4 do
                out[i] = string.char(v % 256)
                v = math.floor(v / 256)
            end
            return table.concat(out)
        end
        ActiveBuffer.writeu32 = function(b, p, v)
            local d = rawget(b, \\"data\\") or \\"\\"
            rawset(b, \\"data\\", d:sub(1, p) .. pack32(v) .. d:sub(p + 5))
        end
        ActiveBuffer.writei32 = ActiveBuffer.writeu32
        ActiveBuffer.readu32 = function(b, p)
            local d = rawget(b, \\"data\\") or \\"\\"
            local a, c, e, f = string.byte(d, p + 1, p + 4)
            return a + c * 256 + e * 65536 + f * 16777216
        end
        ActiveBuffer.readi32 = function(b, p)
            local v = ActiveBuffer.readu32(b, p)
            if v >= 2147483648 then return v - 4294967296 end
            return v
        end
    end
    rawset(eR, \\"gethiddenproperty\\", function(inst, prop)
        if type(inst) ~= \\"table\\" then
            error(\\"bad argument #1 to 'gethiddenproperty' (Instance expected)\\", 2)
        end
        if prop == \\"DistanceFactor\\" then return 3.33 end
        local ok, value = pcall(function() return inst[prop] end)
        if ok and value ~= nil then return value end
        error(\\"The property '\\" .. tostring(prop) .. \\"' is not a valid member\\", 2)
    end)
    rawset(eR, \\"getcallingscript\\", function() return nil end)
    local ISA = {
        Part = { \\"BasePart\\", \\"PVInstance\\" },
        Frame = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        TextLabel = { \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        TextButton = { \\"GuiObject\\", \\"GuiButton\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        ScreenGui = { \\"LayerCollector\\", \\"GuiBase2d\\", \\"GuiBase\\" },
        Model = { \\"PVInstance\\" },
        LocalScript = { \\"BaseScript\\", \\"LuaSourceContainer\\", \\"BaseScript\\" },
    }
    ISA.WedgePart = { \\"BasePart\\", \\"PVInstance\\" }
    ISA.MeshPart = { \\"BasePart\\", \\"PVInstance\\" }
    ISA.SpawnLocation = { \\"BasePart\\", \\"PVInstance\\" }
    ISA.TrussPart = { \\"BasePart\\", \\"PVInstance\\" }
    ISA.TextButton = { \\"GuiButton\\", \\"GuiObject\\", \\"GuiBase2d\\", \\"GuiBase\\" }
    ISA.BillboardGui = { \\"LayerCollector\\", \\"GuiBase2d\\", \\"GuiBase\\" }
    ISA.SurfaceGui = { \\"LayerCollector\\", \\"GuiBase2d\\", \\"GuiBase\\" }
    ISA.UIListLayout = { \\"UILayout\\", \\"UIComponent\\" }
    ISA.UICorner = { \\"UIComponent\\" }
    ISA.StringValue = { \\"ValueBase\\" }
    ISA.IntValue = { \\"ValueBase\\" }
    ISA.NumberValue = { \\"ValueBase\\" }
    ISA.BoolValue = { \\"ValueBase\\" }
    ISA.ObjectValue = { \\"ValueBase\\" }
    ISA.Vector3Value = { \\"ValueBase\\" }
    ISA.Color3Value = { \\"ValueBase\\" }
    ISA.Weld = { \\"JointInstance\\" }
    ISA.Motor6D = { \\"JointInstance\\" }
    ISA.HingeConstraint = { \\"Constraint\\" }
    ISA.PointLight = { \\"Light\\" }
    ISA.SpotLight = { \\"Light\\" }
    ISA.SurfaceLight = { \\"Light\\" }
    local function isa_of(cls, want)
        if cls == want or want == \\"Instance\\" or want == \\"Object\\" then return true end
        for _, c in ipairs(ISA[cls] or {}) do if c == want then return true end end
        return false
    end
    if type(eR.Instance) == \\"table\\" then
        local base_new = rawget(eR.Instance, \\"new\\")
        rawset(eR.Instance, \\"new\\", function(cls, parent)
            local inst = base_new(cls, parent)
            if type(inst) == \\"table\\" then
                rawset(inst, \\"IsA\\", function(self, want) return isa_of(rawget(self, \\"ClassName\\") or cls, want) end)
                if parent ~= nil then inst.Parent = parent end
            end
            return inst
        end)
    end
    if type(eR.workspace) == \\"table\\" then
        rawset(eR.workspace, \\"Name\\", \\"Workspace\\")
        rawset(eR.workspace, \\"ClassName\\", \\"Workspace\\")
    end
    if type(eR.game) == \\"table\\" then
        local base_get = rawget(eR.game, \\"GetService\\") or eR.game.GetService or eR.game.GetService
        if type(base_get) == \\"function\\" then
            rawset(eR.game, \\"GetService\\", function(self, n)
                local s = base_get(self, n)
                if type(s) == \\"table\\" and n == \\"UserInputService\\" then
                    rawset(s, \\"__mouseBehavior\\", Enum.MouseBehavior.Default)
                end
                return s
            end)
        end
    end
    local tlib = rawget(eR, \\"table\\") or table
    tlib.find = function(t, x, i)
        if x == nil then return nil end
        local max = 0
        for k in pairs(t) do if type(k) == \\"number\\" and k > max then max = k end end
        for n = i or 1, max do if rawequal(rawget(t, n), x) then return n end end
        return nil
    end
    rawset(eR, \\"table\\", tlib)
    local b32 = rawget(eR, \\"bit32\\") or bit32
    if type(b32) == \\"table\\" then
        b32.extract = function(n, field, width)
            width = width or 1
            return math.floor(n / 2 ^ field) % (2 ^ width)
        end
        rawset(eR, \\"bit32\\", b32)
    end
    rawset(tlib, \\"freeze\\", function(tb)
        if type(tb) ~= \\"table\\" then
            error(\\"table.freeze only accepts tables\\", 2)
        end
        rawset(tb, \\"__frozen\\", true)
        return tb
    end)
    rawset(tlib, \\"isfrozen\\", function(tb)
        return type(tb) == \\"table\\" and rawget(tb, \\"__frozen\\") == true
    end)
    -- getmetatable is installed by the fidelity layer, which knows how to
    -- distinguish instances from plain tables.
    local deferq = {}
    if type(eR.game) == \\"table\\" then
        rawset(eR.game, \\"PlaceId\\", math.random(10000000, 999999999))
        rawset(eR.game, \\"GameId\\", math.random(1000000, 9999999))
        rawset(eR.game, \\"JobId\\", string.format(\\"%08x-%04x-%04x-%04x-%06x%06x\\",
            math.random(0, 0x7fffffff), math.random(0, 0xffff), math.random(0, 0xffff),
            math.random(0, 0xffff), math.random(0, 0xffffff), math.random(0, 0xffffff)))
        rawset(eR.game, \\"PlaceVersion\\", math.random(1, 40))
        rawset(eR.game, \\"CreatorId\\", 1)
        rawset(eR.game, \\"CreatorType\\", eR.Enum.CreatorType.User)
    end
    -- environment wired
    local prev_setfenv = rawget(_G, \\"setfenv\\")
    if type(prev_setfenv) == \\"function\\" then
        rawset(_G, \\"setfenv\\", function(f, env)
            if type(env) == \\"table\\" then rawset(env, \\"buffer\\", B) end
            return prev_setfenv(f, env)
        end)
    end
    if type(R) == \\"function\\" and LUNR_real_getupvalue and LUNR_real_setupvalue then
        local index = 1
        while index < 64 do
            local name = LUNR_real_getupvalue(R, index)
            if name == nil then break end
            if name == \\"_ENV\\" then
                LUNR_real_setupvalue(R, index, eR)
                break
            end
            index = index + 1
        end
    end
    -- Ã¢â€â‚¬Ã¢â€â‚¬ fidelity: services / game / workspace Ã¢â€â‚¬Ã¢â€â‚¬
    do
        local sig = LUNR_FIDELITY.Signal
        local function mk(cls, parent) local o = eR.Instance.new(cls); if parent then o.Parent = parent end; return o end
        local function dt(n) return rawget(eR, n) end
        local V2, V3, C3 = dt(\\"Vector2\\"), dt(\\"Vector3\\"), dt(\\"Color3\\")
        local cache = {}
        local known = {}
        for n in ([[Workspace Players RunService LogService HttpService UserInputService GuiService Stats SoundService VRService ContentProvider TextService TextChatService Teams ReplicatedStorage ReplicatedFirst Lighting MaterialService LocalizationService ScriptContext StarterGui StarterPack StarterPlayer Debris TweenService CollectionService MarketplaceService BadgeService GamePassService InsertService AssetService AvatarEditorService SocialService PolicyService KeyframeSequenceProvider PathfindingService PhysicsService ProximityPromptService HapticService Chat AccessibilityService AppUpdateService BrowserService AdService NotificationService CoreGui RbxAnalyticsService TeleportService EncodingService MessagingService NetworkClient NetworkServer FriendService MemoryStoreService SoundService ContextActionService CorePackages TestService ServerStorage ServerScriptService StarterCharacterScripts StarterPlayerScripts Tool Backpack Selection MouseService InputService VoiceChatService AnimationClipProvider GroupService DataStoreService AnalyticsService SessionService ScriptService VirtualUser CookiesService RbxAnalyticsService VirtualInputManager]]):gmatch(\\"%S+\\") do known[n] = true end
        local base_get = rawget(eR.game, \\"GetService\\") or eR.game.GetService
        rawset(eR.game, \\"GetService\\", function(self, n)
            if type(n) ~= \\"string\\" then
                error(\\"invalid argument #1 to 'GetService' (string expected, got \\" .. type(n) .. \\")\\", 2)
            end
            if n == \\"Workspace\\" then return workspace end
            if not known[n] then
                error(n .. \\" is not a valid Service name\\", 2)
            end
            if cache[n] then return cache[n] end
            local s = base_get(self, n)
            if type(s) ~= \\"table\\" then s = {} end
            if type(LUNR_GUARD_FN) == \\"function\\" and type(LUNR_SVC_TABLE) == \\"table\\" and LUNR_SVC_TABLE[n] then
                pcall(LUNR_GUARD_FN, s, n, LUNR_SVC_TABLE[n])
            end
            rawset(s, \\"Name\\", n)
            rawset(s, \\"ClassName\\", n)
            if rawget(s, \\"Parent\\") == nil then rawset(s, \\"Parent\\", self) end
            if rawget(s, \\"__parent\\") == nil then rawset(s, \\"__parent\\", self) end
            cache[n] = s
            return s
        end)
        local function svc(n)
            local ok, s = pcall(function() return eR.game:GetService(n) end)
            if ok then return s end
            return nil
        end
        local RS = svc(\\"RunService\\")
        if RS then
            rawset(RS, \\"IsClient\\", function() return true end)
            rawset(RS, \\"IsServer\\", function() return false end)
            rawset(RS, \\"IsStudio\\", function() return false end)
            rawset(RS, \\"IsRunning\\", function() return true end)
            rawset(RS, \\"IsEdit\\", function() return false end)
            rawset(RS, \\"Heartbeat\\", sig(\\"RunService.Heartbeat\\"))
            rawset(RS, \\"Stepped\\", sig(\\"RunService.Stepped\\"))
            rawset(RS, \\"RenderStepped\\", sig(\\"RunService.RenderStepped\\"))
            rawset(RS, \\"PreRender\\", sig(\\"RunService.PreRender\\"))
            rawset(RS, \\"ClientGitHash\\", \\"d3f1c1a4\\")
            rawset(RS, \\"BindToRenderStep\\", function() end)
            rawset(RS, \\"UnbindFromRenderStep\\", function() end)
        end
        local PL = svc(\\"Players\\")
        if PL then
            local lp = rawget(PL, \\"LocalPlayer\\")
            if type(lp) == \\"table\\" then
                rawset(lp, \\"ClassName\\", \\"Player\\")
                rawset(lp, \\"Name\\", rawget(lp, \\"Name\\") or LUNR_IDENTITY)
                rawset(lp, \\"DisplayName\\", rawget(lp, \\"DisplayName\\") or LUNR_IDENTITY)
                rawset(lp, \\"UserId\\", LUNR_USERID)
                rawset(lp, \\"AccountAge\\", 1842)
                rawset(lp, \\"MembershipType\\", eR.Enum.MembershipType.Premium)
                rawset(lp, \\"PlayerGui\\", mk(\\"PlayerGui\\", lp))
                rawset(lp, \\"Character\\", mk(\\"Model\\", lp))
                rawset(lp, \\"CharacterAdded\\", sig(\\"Player.CharacterAdded\\"))
                rawset(lp, \\"CharacterRemoving\\", sig(\\"Player.CharacterRemoving\\"))
                rawset(lp, \\"Chatted\\", sig(\\"Player.Chatted\\"))
                rawset(lp, \\"Idled\\", sig(\\"Player.Idled\\"))
                rawset(lp, \\"IsA\\", function(self, c) return c == \\"Player\\" or c == \\"Instance\\" or c == \\"Object\\" end)
                rawset(lp, \\"Kick\\", function() return nil end)
                rawset(lp, \\"LoadCharacter\\", function() return nil end)
                rawset(lp, \\"GetRankInGroup\\", function() return 0 end)
                rawset(lp, \\"GetRoleInGroup\\", function() return \\"Guest\\" end)
            end
            rawset(PL, \\"MaxPlayers\\", 20)
            rawset(PL, \\"NumPlayers\\", 1)
            rawset(PL, \\"PlayerAdded\\", sig(\\"Players.PlayerAdded\\"))
            rawset(PL, \\"PlayerRemoving\\", sig(\\"Players.PlayerRemoving\\"))
            rawset(PL, \\"GetPlayers\\", function() return { lp } end)
            rawset(PL, \\"GetPlayerByUserId\\", function(_, id)
                local cur = rawget(PL, \\"LocalPlayer\\") or lp
                local uid = cur and (rawget(cur, \\"UserId\\") or LUNR_USERID)
                if cur and id == uid then return cur end
                return nil
            end)
            rawset(PL, \\"GetPlayerFromCharacter\\", function(_, c) if lp and c == lp.Character then return lp end return nil end)
            rawset(PL, \\"GetNameFromUserIdAsync\\", function(_, id)
                if type(id) ~= \\"number\\" or id <= 0 or id % 1 ~= 0 then
                    error(\\"Unable to find user with id \\" .. tostring(id), 2)
                end
                if lp and id == lp.UserId then return lp.Name end
                return \\"Player\\" .. tostring(id)
            end)
            rawset(PL, \\"GetUserThumbnailAsync\\", function(_, id) return \\"rbxthumb://type=AvatarHeadShot&id=\\" .. tostring(id), \\"420x420\\" end)
        end
        local LG = svc(\\"Lighting\\")
        if LG then
            rawset(LG, \\"Ambient\\", C3 and C3.new(0, 0, 0))
            rawset(LG, \\"OutdoorAmbient\\", C3 and C3.new(0.5, 0.5, 0.5))
            rawset(LG, \\"Brightness\\", 2)
            rawset(LG, \\"ClockTime\\", 14)
            rawset(LG, \\"GlobalShadows\\", true)
            rawset(LG, \\"FogColor\\", C3 and C3.new(0.75, 0.75, 0.75))
            rawset(LG, \\"FogEnd\\", 100000)
            rawset(LG, \\"FogStart\\", 0)
            rawset(LG, \\"ShadowSoftness\\", 0.2)
            rawset(LG, \\"ExposureCompensation\\", 0)
            rawset(LG, \\"EnvironmentDiffuseScale\\", 1)
            rawset(LG, \\"EnvironmentSpecularScale\\", 1)
            rawset(LG, \\"GetMinutesAfterMidnight\\", function() return 14 * 60 end)
            rawset(LG, \\"SetMinutesAfterMidnight\\", function() end)
            rawset(LG, \\"GetSunDirection\\", function() return V3 and V3.new(0, 1, 0) end)
            rawset(LG, \\"LightingChanged\\", sig(\\"Lighting.LightingChanged\\"))
        end
        local UI = svc(\\"UserInputService\\")
        if UI then
            rawset(UI, \\"KeyboardEnabled\\", true)
            rawset(UI, \\"MouseEnabled\\", true)
            rawset(UI, \\"TouchEnabled\\", false)
            rawset(UI, \\"GamepadEnabled\\", false)
            rawset(UI, \\"MouseIconEnabled\\", true)
            rawset(UI, \\"__mouseBehavior\\", eR.Enum.MouseBehavior.Default)
            rawset(UI, \\"InputBegan\\", sig(\\"UIS.InputBegan\\"))
            rawset(UI, \\"InputChanged\\", sig(\\"UIS.InputChanged\\"))
            rawset(UI, \\"InputEnded\\", sig(\\"UIS.InputEnded\\"))
            rawset(UI, \\"GetMouseLocation\\", function() return V2 and V2.new(0, 0) end)
            rawset(UI, \\"GetMouseDelta\\", function() return V2 and V2.new(0, 0) end)
            rawset(UI, \\"IsKeyDown\\", function() return false end)
            rawset(UI, \\"IsMouseButtonPressed\\", function() return false end)
            rawset(UI, \\"GetKeysPressed\\", function() return {} end)
            rawset(UI, \\"GetFocusedTextBox\\", function() return nil end)
        end
        local SS = svc(\\"SoundService\\")
        if SS then
            rawset(SS, \\"AmbientReverb\\", eR.Enum.ReverbType and eR.Enum.ReverbType.NoReverb or nil)
            rawset(SS, \\"DistanceFactor\\", 3.33)
            rawset(SS, \\"DopplerScale\\", 1)
            rawset(SS, \\"RolloffScale\\", 1)
            rawset(SS, \\"PlayLocalSound\\", function() end)
            rawset(SS, \\"SetListener\\", function() end)
            rawset(SS, \\"GetListener\\", function() return nil, nil end)
        end
        local ST = svc(\\"Stats\\")
        if ST then
            rawset(ST, \\"ContactsCount\\", 0)
            rawset(ST, \\"GetTotalMemoryUsageMb\\", function() return 1024 end)
            rawset(ST, \\"GetMemoryUsageMbForTag\\", function() return 16.5 end)
            rawset(ST, \\"GetAverageFrameTime\\", function() return 1 / 60 end)
        end
        local TM = svc(\\"Teams\\")
        if TM then
            rawset(TM, \\"GetTeams\\", function() return {} end)
            rawset(TM, \\"GetTeam\\", function() return nil end)
            rawset(TM, \\"TeamAdded\\", sig(\\"Teams.TeamAdded\\"))
            rawset(TM, \\"TeamRemoved\\", sig(\\"Teams.TeamRemoved\\"))
        end
        local LO = svc(\\"LogService\\")
        if LO then
            rawset(LO, \\"MessageOut\\", sig(\\"LogService.MessageOut\\"))
            rawset(LO, \\"GetLogHistory\\", function() return {} end)
            rawset(LO, \\"ClearOutput\\", function() end)
        end
        local CO = svc(\\"CollectionService\\")
        if CO then
            rawset(CO, \\"GetInstanceAddedSignal\\", function(_, tag) return sig(\\"CollectionService.\\" .. tostring(tag)) end)
            rawset(CO, \\"GetInstanceRemovedSignal\\", function(_, tag) return sig(\\"CollectionService.\\" .. tostring(tag)) end)
        end
        local HS = svc(\\"HttpService\\")
        if HS then
            rawset(HS, \\"GenerateGUID\\", function()
        local s = math.random(0, 0xffff)
        return string.format(\\"%04x%04x-%04x-4%03x-9%03x-%04x%04x%04x\\", math.random(0, 0xffff), math.random(0, 0xffff), math.random(0, 0xffff), math.random(0, 0xfff), math.random(0, 0xfff), math.random(0, 0xffff), s % 65536, math.random(0, 0xffff))
    end)
            rawset(HS, \\"UrlEncode\\", function(_, s) return tostring(s):gsub(\\"([^%w%-%._~])\\", function(c) return string.format(\\"%%%02X\\", c:byte()) end) end)
            rawset(HS, \\"GetSecret\\", function(_, key)
                if type(key) ~= \\"string\\" or key == \\"\\" then error(\\"Unable to find secret\\", 2) end
                error(\\"Unable to find secret\\", 2)
            end)
            rawset(HS, \\"RequestAsync\\", function() return { Success = true, StatusCode = 200, Body = \\"{}\\", Headers = {} } end)
            rawset(HS, \\"GetAsync\\", function() return \\"{}\\" end)
            rawset(HS, \\"PostAsync\\", function() return \\"{}\\" end)
        end
        local PF = svc(\\"PathfindingService\\")
        if PF then
            rawset(PF, \\"CreatePath\\", function()
                return {
                    Status = eR.Enum.PathStatus and eR.Enum.PathStatus.NoPath,
                    _waypoints = {},
                    ComputeAsync = function() end,
                    GetWaypoints = function(self) return self._waypoints end,
                    FindPathAsync = function(self) return self end,
                    Blocked = sig(\\"Path.Blocked\\"), Unblocked = sig(\\"Path.Unblocked\\"),
                }
            end)
        end
        local CP = svc(\\"ContentProvider\\")
        if CP then
            rawset(CP, \\"RequestQueueSize\\", 0)
            rawset(CP, \\"PreloadAsync\\", function(_, items, cb) if type(cb) == \\"function\\" then for _, item in ipairs(items or {}) do pcall(cb, tostring(item), \\"Success\\") end end end)
        end
        local MP = svc(\\"MarketplaceService\\")
        if MP then
            rawset(MP, \\"GetProductInfo\\", function(_, id) return { Name = \\"Asset\\", AssetId = id, Description = \\"\\", Creator = { CreatorType = eR.Enum.CreatorType.User, CreatorTargetId = 1, Name = \\"Roblox\\" }, PriceInRobux = 0 } end)
            rawset(MP, \\"PromptPurchase\\", function() end)
            rawset(MP, \\"PlayerOwnsAsset\\", function() return false end)
            rawset(MP, \\"PromptGamePassPurchase\\", function() end)
            rawset(MP, \\"PromptProductPurchase\\", function() end)
            rawset(MP, \\"ProcessReceipt\\", nil)
        end
        local TW = svc(\\"TweenService\\")
        if TW then
            rawset(TW, \\"Create\\", function(_, inst, info, goal)
                if type(goal) ~= \\"table\\" then error(\\"Unable to cast value to Object\\", 2) end
                for k in pairs(goal) do
                    if rawget(inst, k) == nil then error(\\"Unable to cast value to Object\\", 2) end
                end
                return { Play = function() end, Cancel = function() end, Pause = function() end, Completed = sig(\\"Tween.Completed\\") }
            end)
            rawset(TW, \\"GetValue\\", function(_, alpha, style, dir, a, b) return a end)
        end
        local TS = svc(\\"TeleportService\\")
        if TS then
            rawset(TS, \\"Teleport\\", function() end)
            rawset(TS, \\"TeleportAsync\\", function() end)
            rawset(TS, \\"GetLocalPlayerTeleportData\\", function() return nil end)
        end
        local DE = svc(\\"Debris\\")
        if DE then rawset(DE, \\"AddItem\\", function() end) end
        local RF = svc(\\"ReplicatedFirst\\")
        if RF then rawset(RF, \\"RemoveDefaultLoadingScreen\\", function() end) end
        local SG = svc(\\"StarterGui\\")
        if SG then
            rawset(SG, \\"SetCore\\", function() end)
            rawset(SG, \\"GetCore\\", function() return nil end)
            rawset(SG, \\"SetCoreGuiEnabled\\", function() end)
            rawset(SG, \\"GetCoreGuiEnabled\\", function() return true end)
        end
        local READONLY = { Heartbeat = true, Stepped = true, RenderStepped = true, PreRender = true,
            InputBegan = true, InputChanged = true, InputEnded = true,
            PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true, CharacterRemoving = true,
            MessageOut = true, TeamAdded = true, TeamRemoved = true, LightingChanged = true }
        local wrappers = {}
        for n, s in pairs(cache) do
            wrappers[n] = setmetatable({ __type = \\"Instance\\", __svcname = n }, {
                __index = function(_, k)
                    if k == \\"ClassName\\" or k == \\"Name\\" then return n end
                    if k == \\"Parent\\" then return eR.game end
                    return s[k]
                end,
                __newindex = function(_, k, v)
                    if READONLY[k] then
                        error(\\"Unable to assign property \\" .. tostring(k) .. \\". Property is read-only\\", 2)
                    end
                    s[k] = v
                end,
                __tostring = function() return n end,
            })
            cache[n] = wrappers[n]
        end
        rawset(eR.game, \\"PlaceId\\", math.random(10000000, 999999999))
        rawset(eR.game, \\"GameId\\", math.random(1000000, 9999999))
        rawset(eR.game, \\"JobId\\", string.format(\\"%08x-%04x-%04x-%04x-%06x%06x\\",
            math.random(0, 0x7fffffff), math.random(0, 0xffff), math.random(0, 0xffff),
            math.random(0, 0xffff), math.random(0, 0xffffff), math.random(0, 0xffffff)))
        rawset(eR.game, \\"PlaceVersion\\", math.random(1, 40))
        rawset(eR.game, \\"CreatorId\\", 1)
        rawset(eR.game, \\"CreatorType\\", eR.Enum.CreatorType.User)
        rawset(eR.game, \\"PlaceVersion\\", 1)
        rawset(eR.game, \\"CreatorId\\", 1)
        rawset(eR.game, \\"CreatorType\\", eR.Enum.CreatorType.User)
        rawset(eR.game, \\"Loaded\\", sig(\\"game.Loaded\\"))
        rawset(eR.game, \\"ServiceAdded\\", sig(\\"game.ServiceAdded\\"))
        rawset(eR.game, \\"Workspace\\", workspace)
        rawset(eR.game, \\"Players\\", wrappers[\\"Players\\"])
        rawset(eR.game, \\"IsLoaded\\", function() return true end)
        rawset(eR.game, \\"Clone\\", function() error(\\"Unable to clone DataModel\\", 2) end)
        rawset(eR.game, \\"GetService\\", rawget(eR.game, \\"GetService\\"))
        local gmt = LUNR_real_getmetatable and LUNR_real_getmetatable(eR.game)
        if type(gmt) == \\"table\\" then
            local old_newindex = gmt.__newindex
            gmt.__newindex = function(t, k, v)
                if k == \\"IsLoaded\\" or k == \\"ClassName\\" then
                    error(\\"Unable to assign property \\" .. tostring(k) .. \\". Property is read-only\\", 2)
                end
                if old_newindex then return old_newindex(t, k, v) end
            end
        end
        rawset(workspace, \\"Parent\\", eR.game)
        rawset(workspace, \\"Gravity\\", 196.2)
        rawset(workspace, \\"FallenPartsDestroyHeight\\", -500)
        rawset(workspace, \\"StreamingEnabled\\", false)
        rawset(workspace, \\"DistributedGameTime\\", 0)
        local terrain = mk(\\"Terrain\\", workspace)
        rawset(terrain, \\"Name\\", \\"Terrain\\")
        rawset(terrain, \\"ClassName\\", \\"Terrain\\")
        rawset(terrain, \\"Parent\\", workspace)
        rawset(terrain, \\"WaterWaveSpeed\\", 10)
        rawset(workspace, \\"Terrain\\", terrain)
        local cam = mk(\\"Camera\\", workspace)
        rawset(cam, \\"Name\\", \\"Camera\\")
        rawset(cam, \\"ClassName\\", \\"Camera\\")
        rawset(cam, \\"Parent\\", workspace)
        rawset(cam, \\"FieldOfView\\", 70)
        rawset(cam, \\"CameraType\\", eR.Enum.CameraType.Custom)
        rawset(cam, \\"CFrame\\", eR.CFrame.new(0, 10, 0))
        rawset(cam, \\"ViewportSize\\", eR.Vector2.new(1920, 1080))
        local function dcam_proj(p)
            local c = rawget(cam, \\"CFrame\\")
            local vp = rawget(cam, \\"ViewportSize\\")
            local fov = (rawget(cam, \\"FieldOfView\\") or 70) * math.pi / 180
            local rel = c:PointToObjectSpace(p)
            local s = (vp.Y * 0.5) / math.tan(fov * 0.5)
            local depth = -rel.Z
            local dz = math.abs(depth) < 1e-4 and 1e-4 or depth
            local sx = vp.X * 0.5 + rel.X * s / dz
            local sy = vp.Y * 0.5 - rel.Y * s / dz
            local on = depth > 0 and sx >= 0 and sy >= 0 and sx <= vp.X and sy <= vp.Y
            return eR.Vector3.new(sx, sy, depth), on
        end
        local function dcam_ray(x, y)
            local c = rawget(cam, \\"CFrame\\")
            local vp = rawget(cam, \\"ViewportSize\\")
            local fov = (rawget(cam, \\"FieldOfView\\") or 70) * math.pi / 180
            local s = (vp.Y * 0.5) / math.tan(fov * 0.5)
            local dir = eR.Vector3.new((x - vp.X * 0.5) / s, -(y - vp.Y * 0.5) / s, -1)
            return eR.Ray.new(c.Position, c:VectorToWorldSpace(dir).Unit)
        end
        rawset(cam, \\"WorldToScreenPoint\\", function(_, p) local v, on = dcam_proj(p); return eR.Vector3.new(v.X, v.Y + 36, v.Z), on end)
        rawset(cam, \\"WorldToViewportPoint\\", function(_, p) return dcam_proj(p) end)
        rawset(cam, \\"ScreenPointToRay\\", function(_, x, y) return dcam_ray(x, y - 36) end)
        rawset(cam, \\"ViewportPointToRay\\", function(_, x, y) return dcam_ray(x, y) end)
        rawset(workspace, \\"CurrentCamera\\", cam)
        rawset(workspace, \\"Camera\\", cam)
        local function vec_of(v)
            if type(v) == \\"table\\" and rawget(v, \\"__dt\\") == \\"Vector3\\" then return v end
            return nil
        end
        rawset(workspace, \\"Raycast\\", function(_, origin, dir, params)
            local o, d = vec_of(origin), vec_of(dir)
            if not o or not d then return nil end
            local excluded = {}
            if params and params.FilterType and tostring(params.FilterType):find(\\"Exclude\\") then
                for _, inst in ipairs(params.FilterDescendantsInstances or {}) do excluded[inst] = true end
            end
            local bestT, bestInst, bestN = 1e9, nil, nil
            for _, inst in ipairs(rawget(workspace, \\"__children\\") or {}) do
                if not excluded[inst] then
                    local pos, size
                    local ok1, p = pcall(function() return inst.Position end)
                    local ok2, s = pcall(function() return inst.Size end)
                    if ok1 and ok2 then pos, size = vec_of(p), vec_of(s) end
                    if pos and size then
                        local tmin, tmax = 0, 1e9
                        local hit = true
                        local axes = { { o.X, d.X, pos.X - size.X / 2, pos.X + size.X / 2 }, { o.Y, d.Y, pos.Y - size.Y / 2, pos.Y + size.Y / 2 }, { o.Z, d.Z, pos.Z - size.Z / 2, pos.Z + size.Z / 2 } }
                        for _, a in ipairs(axes) do
                            local o0, d0, mn, mx = a[1], a[2], a[3], a[4]
                            if d0 == 0 then
                                if o0 < mn or o0 > mx then hit = false end
                            else
                                local t1, t2 = (mn - o0) / d0, (mx - o0) / d0
                                if t1 > t2 then t1, t2 = t2, t1 end
                                if t1 > tmin then tmin = t1 end
                                if t2 < tmax then tmax = t2 end
                                if tmin > tmax then hit = false end
                            end
                        end
                        if hit and tmin < bestT then bestT, bestInst = tmin, inst end
                    end
                end
            end
            if bestInst then
                local pos = bestInst.Position
                return LUNR_FIDELITY.new_raycast_result(
                    eR.Vector3.new(o.X + d.X * bestT, o.Y + d.Y * bestT, o.Z + d.Z * bestT),
                    eR.Vector3.new(0, 1, 0), bestInst, bestT, eR.Enum.Material.Plastic)
            end
            return nil
        end)
-- @@MORE@@
    end







    local g2 = rawget(eR, \\"game\\") or eR.game
    local w2 = rawget(eR, \\"workspace\\") or eR.workspace
    if type(g2) == \\"table\\" and type(w2) == \\"table\\" then
        rawset(eR, \\"workspace\\", w2)
        rawset(eR, \\"game\\", g2)
        rawset(g2, \\"Workspace\\", w2)
        rawset(g2, \\"__game_guard\\", true)
        local base2 = rawget(g2, \\"__base_gs\\") or g2.GetService
        if type(base2) == \\"function\\" then
            rawset(g2, \\"GetService\\", function(self, name)
                if type(name) == \\"string\\" and name:lower() == \\"workspace\\" then return w2 end
                local svc = base2(self, name)
                if type(svc) == \\"table\\" and type(LUNR_GUARD_FN) == \\"function\\" and type(LUNR_SVC_TABLE) == \\"table\\" then
                    local cls = tostring(name)
                    local ext = LUNR_SVC_TABLE[cls]
                    if ext then pcall(LUNR_GUARD_FN, svc, cls, ext) end
                end
                return svc
            end)
        end
        rawset(g2, \\"Clone\\", function() error(\\"game cannot be cloned\\", 2) end)
        rawset(g2, \\"FindService\\", function(self, name)
            if type(name) ~= \\"string\\" then
                error(\\"invalid argument #1 to 'FindService' (string expected, got \\" .. type(name) .. \\")\\", 2)
            end
            if name == \\"Workspace\\" then return w2 end
            local ok, svc = pcall(function() return g2:GetService(name) end)
            if ok then return svc end
            return nil
        end)
        rawset(g2, \\"Destroy\\", function() error(\\"game cannot be destroyed\\", 2) end)
        rawset(w2, \\"Clone\\", function() error(\\"Workspace cannot be cloned\\", 2) end)
        rawset(w2, \\"Destroy\\", function() error(\\"Workspace cannot be destroyed\\", 2) end)
    end
    if LUNR_FIDELITY.install_payload then pcall(LUNR_FIDELITY.install_payload, eR) end
    do
        local okp, ps = pcall(function() return eR.game:GetService(\\"Players\\") end)
        if okp and type(ps) == \\"table\\" then
            local cur = rawget(ps, \\"LocalPlayer\\")
            if type(cur) == \\"table\\" then
                rawset(ps, \\"GetPlayerByUserId\\", function(_, id)
                    if id == cur.UserId then return cur end
                    return nil
                end)
                rawset(ps, \\"GetPlayerFromCharacter\\", function(_, c) if c == cur.Character then return cur end return nil end)
            end
        end
    end
    return eR
end



string.dump = function()
    error(\\"unable to dump given function\\", 2)
end

_VERSION = \\"Luau\\"

-- Safe argument join for print/warn/log sinks. table.concat rejects mixed
-- types, which used to abort the chunk whenever a script logged a table or
-- a boolean. Everything is coerced to a string first.
local function LUNR_join_args(args, sep)
    local out = {}
    for i = 1, #args do
        local v = args[i]
        local ok, s = pcall(tostring, v)
        if not ok or s == nil then
            out[i] = \\"nil\\"
        else
            out[i] = s
        end
    end
    return table.concat(out, sep)
end

local _encsvc


local FUNCTION_LOGS = {}
local BODY_EXTRACTION_ENABLED = true


local function log_function_call(func_name, func_body, line_num)
    local log_key = func_name .. \\"_\\" .. tostring(line_num or 0)
    FUNCTION_LOGS[log_key] = {
        type = func_name,
        body = func_body or \\"NO_BODY\\",
        line = line_num or 0,
        timestamp = os.time()
    }
    
    if func_body and #func_body > 0 then
        local display_body = func_body
        if #display_body > 200 then
            display_body = func_body:sub(1, 200) .. \\"...[truncated]\\"
        end
    end
end


debug.getinfo = function(arg1, arg2)
    
    if type(arg1) == \\"number\\" then
        
        return {
            what       = \\"Lua\\",
            source     = \\"@[Protected]\\",
            short_src  = \\"[Protected]\\",
            linedefined = 0,
            currentline = 0,
            nups       = 0,
            name       = nil,
            namewhat   = \\"\\",
        }
    end

    
    if type(arg1) == \\"function\\" then
        local info = niggerdawdjlsjgasdklajklwdjsajiwdjaskljwdsa(arg1, \\"S\\")
        if not info
            or info.what == \\"C\\"
            or info.source == \\"=[C]\\"
            or info.short_src == \\"[C]\\"
            or not info.short_src:match(\\"^@\\")
        then
            return nil
        end
        if info.what ~= \\"Lua\\" then
            return nil
        end
        
        local result = niggerdawdjlsjgasdklajklwdjsajiwdjaskljwdsa(arg1, arg2)
        if result then
            result.source    = \\"@[Protected]\\"
            result.short_src = \\"[Protected]\\"
        end
        return result
    end

    return nil  
end


debug.traceback  = function() return \\"[Protected]\\" end
debug.getlocal   = function() return nil end
debug.setlocal   = function() end
debug.sethook    = function() end  
debug.getupvalue = function() return nil end  

debug.getregistry = function()
    return {}
end

local real_getmetatable = debug.getmetatable
debug.getmetatable = function(v)
    local t = type(v)
    if t == \\"number\\" or t == \\"string\\" or t == \\"boolean\\" or t == \\"nil\\" then
        return nil
    end
    return real_getmetatable(v)
end

local e = load
local f = loadstring or load
local _original_debug_getinfo = debug.getinfo
local LUNR_PROTECTED = {}
local function LUNR_GUARD(fn)
    if type(fn) == \\"function\\" then
        LUNR_PROTECTED[fn] = true
    end
    return fn
end

local LOOP_MAX = 30
local global_loop_counter = 0

function check_loop_limit()
    global_loop_counter = global_loop_counter + 1
    if global_loop_counter > LOOP_MAX then
        local trace = d()
        error('lunr: infinite loop detected and stopped')
    end
end

local g = pcall
local h = xpcall
local i = error
local j = type
local k = getmetatable
local l = rawequal
local m = tostring
local n = tonumber
local o = io
local p = os

local function LUNR_SAFE_PCALL(g_ref, i_ref, m_ref)
    return function(fn, ...)
        local results = {g_ref(fn, ...)}
        local ok  = results[1]
        local err = results[2]
        if not ok and type(err) == \\"string\\" then
            if err:match(\\"^lunr: infinite loop\\")
            or err:match(\\"^lunr: task%.wait infinite loop\\")
            or err:match(\\"^lunr: wait infinite loop\\")
            or err:match(\\"TIMEOUT_FORCED_BY_DUMPER\\")
            or err:match(\\"DUMP_LIMIT_EXCEEDED\\")
            then
                i_ref(err, 0)
            end
        end
        return table.unpack(results)
    end
end

local function LUNR_SAFE_XPCALL(h_ref, i_ref, m_ref)
    return function(fn, handler, ...)
        local wrapped_handler = function(err)
            if type(err) == \\"string\\" then
                if err:match(\\"^lunr:\\") or err:match(\\"TIMEOUT_FORCED_BY_DUMPER\\") or err:match(\\"DUMP_LIMIT_EXCEEDED\\") then
                    return err
                end
            end
            if type(handler) == \\"function\\" then
                local ok, result = g_ref(handler, err)
                return ok and result or err
            end
            return err
        end
        local results = {h_ref(fn, wrapped_handler, ...)}
        local ok  = results[1]
        local err = results[2]
        if not ok and type(err) == \\"string\\" then
            if err:match(\\"^lunr:\\") or err:match(\\"TIMEOUT_FORCED_BY_DUMPER\\") or err:match(\\"DUMP_LIMIT_EXCEEDED\\") then
                i_ref(err, 0)
            end
        end
        return table.unpack(results)
    end
end


if not typeof then
    getgenv = getgenv or function() return _G end
    getgenv().typeof = function(obj)
        if obj == game then return \\"Instance\\" end
        local t = type(obj)
        if t == \\"table\\" and rawget(obj, \\"ClassName\\") then
            return \\"Instance\\"
        end
        if t == \\"table\\" and rawget(obj, \\"__type\\") then
            return rawget(obj, \\"__type\\")
        end
        return t
    end
end
typeof = getgenv().typeof


if task == nil then
    task = {}
    task._frame = 0
    task._last_thread = nil
    
    function task.spawn(fn, ...)
        if type(fn) == \\"function\\" then
            local info = debug.getinfo(fn, \\"Sl\\")
            local func_body = \\"task.spawn function\\"
            if info and info.linedefined then
                func_body = func_body .. \\" at line \\" .. info.linedefined
            end
            log_function_call(\\"task.spawn\\", func_body, debug.getinfo(2, \\"l\\").currentline)
        end
        
        task._last_thread = coroutine.create(function() return true end)
        
        if type(fn) == \\"function\\" then
            pcall(fn, ...)
        elseif type(fn) == \\"thread\\" then
            pcall(coroutine.resume, fn, ...)
        else
            error(\\"invalid argument #1 to 'spawn' (function or thread expected)\\", 2)
        end
        
        return task._last_thread
    end
    
    function task.wait(sec)
        global_loop_counter = 0
        task._frame = task._frame + 1
        return
    end
end


local function wrap_function(func_name, original_func)
    return function(...)
        local args = {...}
        local caller_info = debug.getinfo(2, \\"l\\")
        
        if type(original_func) == \\"function\\" then
            local func_info = debug.getinfo(original_func, \\"Sl\\")
            local func_body = \\"Function with \\" .. #args .. \\" arguments\\"
            if func_info and func_info.what == \\"Lua\\" and func_info.linedefined then
                func_body = func_body .. \\" defined at line \\" .. func_info.linedefined
            end
            log_function_call(func_name, func_body, caller_info and caller_info.currentline)
        end
        
        FUNCTION_LOGS[func_name] = (FUNCTION_LOGS[func_name] or 0) + 1
        return original_func(...)
    end
end


pcall = wrap_function(\\"pcall\\", pcall)
xpcall = wrap_function(\\"xpcall\\", xpcall)

if coroutine then
    if coroutine.create then
        coroutine.create = wrap_function(\\"coroutine.create\\", coroutine.create)
    end
    if coroutine.wrap then
        coroutine.wrap = wrap_function(\\"coroutine.wrap\\", coroutine.wrap)
    end
end

if not spawn then spawn = function(fn, ...) return task and task.spawn(fn, ...) end end
spawn = wrap_function(\\"spawn\\", spawn)
delay = wrap_function(\\"delay\\", delay)

if hookfunction then
    hookfunction = wrap_function(\\"hookfunction\\", hookfunction)
end

if getfenv then
    getfenv = wrap_function(\\"getfenv\\", getfenv)
end

if loadstring then
    local original_loadstring = loadstring
    loadstring = function(str)
        log_function_call(\\"loadstring\\", \\"Content: \\" .. (str:sub(1, 100) .. (#str > 100 and \\"...\\" or \\"\\")), debug.getinfo(2, \\"l\\").currentline)
        return original_loadstring(str)
    end
end

if require then
    local original_require = require
    require = function(module)
        log_function_call(\\"require\\", \\"Module: \\" .. tostring(module), debug.getinfo(2, \\"l\\").currentline)
        return original_require(module)
    end
end


local original_connect = nil
local function enhance_event_connect(obj)
    if obj and obj.Connect then
        original_connect = obj.Connect
        obj.Connect = function(self, fn)
            if type(fn) == \\"function\\" then
                local info = debug.getinfo(fn, \\"Sl\\")
                local func_body = \\"Event connection function\\"
                if info and info.linedefined then
                    func_body = func_body .. \\" at line \\" .. info.linedefined
                end
                log_function_call(\\"Event.Connect\\", func_body, debug.getinfo(2, \\"l\\").currentline)
            end
            return original_connect(self, fn)
        end
    end
end



local a = debug
local b = debug.sethook
local c = debug.getinfo
local d = debug.traceback
local niggerdawdjlsjgasdklajklwdjsajiwdjaskljwdsa = debug.getinfo


debug.getinfo = nil   
c = nil               


debug.getinfo = function(arg1, arg2)
    
    if type(arg1) == \\"function\\" then
        
        if arg1 == require
        or arg1 == load
        or arg1 == loadstring
        or arg1 == loadfile
        or arg1 == dofile
        or arg1 == pcall
        or arg1 == xpcall
        or arg1 == error
        or arg1 == assert
        or arg1 == print
        or arg1 == warn
        or arg1 == tonumber
        or arg1 == tostring
        or arg1 == pairs
        or arg1 == ipairs
        or arg1 == next
        or arg1 == setmetatable
        or arg1 == getmetatable
        or arg1 == rawget
        or arg1 == rawset
        or arg1 == rawequal
        or arg1 == select
        or arg1 == type
        or arg1 == coroutine.create
        or arg1 == coroutine.wrap
        or arg1 == coroutine.resume
        then
            return nil
        end

        
        local info = niggerdawdjlsjgasdklajklwdjsajiwdjaskljwdsa(arg1, \\"S\\")
        if info and (info.what == \\"C\\" or info.source == \\"=[C]\\" or info.short_src == \\"[C]\\" or not info.short_src:match(\\"^@\\")) then
            return nil
        end

        
        if info and info.what ~= \\"Lua\\" then
            return nil
        end
    end

    
    
    
    

    
    return niggerdawdjlsjgasdklajklwdjsajiwdjaskljwdsa(arg1, arg2)
end


debug.getregistry = function()
    return {}   
end


local real_getmetatable = debug.getmetatable
debug.getmetatable = function(v)
    local t = type(v)
    if t == \\"number\\" or t == \\"string\\" or t == \\"boolean\\" or t == \\"nil\\" then
        return nil  
    end
    return real_getmetatable(v)
end
local e = load
local f = loadstring or load
local _original_debug_getinfo = debug.getinfo  
local LUNR_PROTECTED = {}
local function LUNR_GUARD(fn)
    if type(fn) == \\"function\\" then
        LUNR_PROTECTED[fn] = true
    end
    return fn
end

local LOOP_MAX = 30       
local global_loop_counter = 0

function check_loop_limit()
    global_loop_counter = global_loop_counter + 1
    if global_loop_counter > LOOP_MAX then
        local trace = d()
        error('lunr: infinite loop detected and stopped')
    end
end
local g = pcall
local h = xpcall
local i = error
local j = type
local k = getmetatable
local l = rawequal
local m = tostring
local n = tonumber
local o = io
local p = os


if not typeof then
    getgenv = getgenv or function() return _G end
    getgenv().typeof = function(obj)
        if obj == game then return \\"userdata\\" end 
        local t = type(obj)
        if t == \\"table\\" and rawget(obj, \\"ClassName\\") then
            return \\"Instance\\"
        end
        if t == \\"table\\" and rawget(obj, \\"__type\\") then
            return rawget(obj, \\"__type\\")
        end
        return t
    end
end
typeof = getgenv().typeof


if task == nil then
    task = {}
    task._frame = 0
    task._last_thread = nil  
    _G.__heartbeat_callbacks = _G.__heartbeat_callbacks or {}
    task._add_heartbeat = function(fn)
        if type(fn) == \\"function\\" then table.insert(_G.__heartbeat_callbacks, fn) end
    end
    
    function task.spawn(fn, ...)
        
        task._last_thread = coroutine.create(function() return true end)
        
        
        if type(fn) == \\"function\\" then
            pcall(fn, ...)
        elseif type(fn) == \\"thread\\" then
            pcall(coroutine.resume, fn, ...)
        else
            error(\\"invalid argument #1 to 'spawn' (function or thread expected)\\", 2)
        end
        
        
        return task._last_thread
    end
    
    function task.wait(sec)
        global_loop_counter = 0 
        task._frame = task._frame + 1
        return
    end
end

local old_os = os   

local fake_os = {
    clock     = old_os.clock,
    date      = old_os.date,
    difftime  = old_os.difftime,
    time      = old_os.time,

    
    execute   = function(...) return 0 end,
    exit      = function(...) return nil end,
    remove    = function(...) return nil, \\"operation not permitted\\" end,
    rename    = function(...) return nil, \\"operation not permitted\\" end,
    tmpname   = function(...) return \\"/tmp/lunr_tmp_\\" .. tostring(os.time()) end,
}


setmetatable(fake_os, {
    __index = function(t, k)
        if k == \\"execute\\" or k == \\"exit\\" or k == \\"remove\\" or k == \\"rename\\" or k == \\"tmpname\\" then
            if k == \\"execute\\" then return function() return 0 end end
            if k == \\"tmpname\\" then return function() return \\"/tmp/lunr_tmp_\\" .. tostring(os.time()) end end
            return function() return nil end
        end
        return nil   
    end,
    __newindex = function()
        error(\\"cannot modify os table\\", 0)
    end,
    __metatable = \\"Locked os proxy\\"
})




local real_getrenv = getrenv
getrenv = function()
    local env = real_getrenv and real_getrenv() or _G
    env.os = fake_os     
    return env
end
local script = script or {Name = LUNR_IDENTITY, ClassName = \\"LocalScript\\"}


local Enum = Enum or {
    MessageType = {
        MessageOutput = \\"Output\\",
        MessageWarning = \\"Warning\\",
        MessageError = \\"Error\\"
    }
}


local services_cache = {}

local game = game or {
    GetService = function(self, service)
        if services_cache[service] then
            return services_cache[service]
        end

        if service == \\"RunService\\" then
            local rs = {
                Heartbeat = {
                    Connect = function(self, fn)
                        task._add_heartbeat(fn)
                        return {
                            Disconnect = function() end
                        }
                    end,
                    Wait = function(self)
                        for _ = 1, 30 do
                            for _, cb in ipairs(_G.__heartbeat_callbacks or {}) do
                                pcall(cb, 0.016)
                            end
                        end
                        return 0.016
                    end
                }
            }
            services_cache[service] = rs
            return rs

        elseif service == \\"LogService\\" then
            local ls = {
                MessageOut = {
                    Connect = function(self, fn)
                        
                        local original_print = print
                        _G.__logservice_callbacks = _G.__logservice_callbacks or {}
                        table.insert(_G.__logservice_callbacks, fn)
                        
                        if not _G.__print_hooked then
                            print = function(...)
                                local args = {...}
                                local msg = LUNR_join_args(args, \\"\\t\\")
                                for _, cb in ipairs(_G.__logservice_callbacks or {}) do
                                    pcall(cb, msg, Enum.MessageType.MessageOutput)
                                end
                                original_print(...)
                            end
                            _G.__print_hooked = true
                        end
                        
                        return {
                            Disconnect = function() end
                        }
                    end
                }
            }
            services_cache[service] = ls
            return ls

        elseif service == \\"HttpService\\" then
            local hs = {
                GenerateGUID = function(self, secure)
                    return string.format(\\"%08x-%04x-%04x-%04x-%12x\\",
                        math.random(0, 0xffffffff), math.random(0, 0xffff),
                        math.random(0, 0xffff), math.random(0, 0xffff),
                        string.format(\\"%.4X\\", math.random(0, 0xffff)))
                end,
                JSONDecode = function(self, json_str)
                    
                    local function parse_json(str)
                        str = str:match(\\"^%s*(.-)%s*$\\") 
                        if str == \\"null\\" then return nil end
                        if str == \\"true\\" then return true end
                        if str == \\"false\\" then return false end
                        if str:match(\\"^%-?%d+%.?%d*$\\") then return tonumber(str) end
                        if str:match('^\\".*\\"$') then return str:sub(2, -2):gsub('\\\\\\"', '\\"') end
                        if str:match('^\\"%s*\\"$') or str:match(\\"^'%s*'$\\") then 
                            return str:sub(2, -2) 
                        end
                        if str:match(\\"^%[.*%]$\\") then
                            local result = {}
                            local content = str:sub(2, -2)
                            if content:len() == 0 then return result end
                            
                            local depth = 0
                            local current = \\"\\"
                            for i = 1, content:len() do
                                local c = content:sub(i, i)
                                if (c == \\"[\\" or c == \\"{\\") then
                                    depth = depth + 1
                                    current = current .. c
                                elseif (c == \\"]\\" or c == \\"}\\") then
                                    depth = depth - 1
                                    current = current .. c
                                elseif c == \\",\\" and depth == 0 then
                                    table.insert(result, parse_json(current))
                                    current = \\"\\"
                                else
                                    current = current .. c
                                end
                            end
                            if current:len() > 0 then
                                table.insert(result, parse_json(current))
                            end
                            return result
                        end
                        return str
                    end
                    return parse_json(json_str)
                end
            }
            services_cache[service] = hs
            return hs

        elseif service == \\"RbxAnalyticsService\\" then
            local ras = {
                GetClientId = function(self)
                    return string.format(\\"%08x-%04x-%04x-%04x-%12x\\",
                        math.random(0, 0xffffffff), math.random(0, 0xffff),
                        math.random(0, 0xffff), math.random(0, 0xffff),
                        string.format(\\"%.4X\\", math.random(0, 0xffff)),
                        math.random(0, 0xffffffffffff))
                end
            }
            services_cache[service] = ras
            return ras

        elseif service == \\"Players\\" then
            local toolState = { equipped = nil }
            local humanoid = {
                ClassName = \\"Humanoid\\",
                Name = \\"Humanoid\\",
                Health = 100,
                MaxHealth = 100,
                WalkSpeed = 16,
                JumpPower = 50,
                GetPropertyChangedSignal = function(self, prop)
                    return { Connect = function(self2, fn) return { Disconnect = function() end } end, Wait = function() end }
                end,
                EquipTool = function(self, t)
                    toolState.equipped = t
                    if t and t.Equipped and t.Equipped.__fire then
                        t.Equipped:__fire()
                    end
                end,
                UnequipTools = function(self)
                    local t = toolState.equipped
                    toolState.equipped = nil
                    if t and t.Unequipped and t.Unequipped.__fire then
                        t.Unequipped:__fire()
                    end
                end
            }
            local ltChar = {
                Name = LUNR_IDENTITY,
                ClassName = \\"Model\\",
                WaitForChild = function(self, name, timeout)
                    if name == \\"Humanoid\\" then
                        return humanoid
                    end
                    return { Name = name, ClassName = \\"Instance\\", WaitForChild = function(s2, n) return { Name = n, ClassName = \\"Instance\\" } end }
                end,
                FindFirstChild = function(self, name)
                    if toolState.equipped and toolState.equipped.Name == name then
                        return toolState.equipped
                    end
                    if name == \\"Humanoid\\" then
                        return humanoid
                    end
                    return nil
                end,
                FindFirstChildOfClass = function(self, cls)
                    if cls == \\"Tool\\" then
                        return toolState.equipped
                    end
                    return nil
                end,
                GetChildren = function(self)
                    if toolState.equipped then
                        return { humanoid, toolState.equipped }
                    end
                    return { humanoid }
                end,
                GetDescendants = function(self)
                    if toolState.equipped then
                        return { humanoid, toolState.equipped }
                    end
                    return { humanoid }
                end
            }
            local charAdded = {
                Connect = function(self, fn)
                    return { Disconnect = function() end }
                end,
                Wait = function(self)
                    return ltChar
                end
            }
            local players = {
                LocalPlayer = {
                    UserId = LUNR_USERID,
                    Name = LUNR_IDENTITY,
                    DisplayName = LUNR_IDENTITY,
                    AccountAge = 1842,
                    ClassName = \\"Player\\",
                    Character = ltChar,
                    CharacterAdded = charAdded,
                    Backpack = { Name = \\"Backpack\\", ClassName = \\"Backpack\\" },
                    PlayerScripts = {
                        Name = \\"PlayerScripts\\",
                        ClassName = \\"PlayerScripts\\",
                        GetChildren = function(self2)
                            return {{
                                Name = \\"PlayerScriptsLoader\\",
                                ClassName = \\"LocalScript\\",
                                IsA = function(self3, cls)
                                    return cls == \\"LuaSourceContainer\\" or cls == \\"LocalScript\\" or cls == \\"BaseScript\\" or cls == \\"Instance\\" or cls == \\"Object\\"
                                end
                            }}
                        end
                    },
                    WaitForChild = function(self, name, timeout)
                        if name == \\"PlayerGui\\" then
                            return { Name = \\"PlayerGui\\", ClassName = \\"PlayerGui\\" }
                        end
                        return { Name = name, ClassName = \\"Instance\\" }
                    end
                }
            }
            players.GetPropertyChangedSignal = function(self, prop)
                return { Connect = function(self, fn) pcall(fn) return { Disconnect = function() end } end, Wait = function() end }
            end
            players.GetPlayers = function(self)
                return { self.LocalPlayer }
            end
            players.GetPlayerByUserId = function(self, uid)
                if uid == self.LocalPlayer.UserId then
                    return self.LocalPlayer
                end
                return nil
            end
            players.GetPlayerFromCharacter = function(self, char)
                return self.LocalPlayer
            end
            players.NumPlayers = 1
            players.MaxPlayers = 20
            services_cache[service] = players
            return players
        else
            
            local empty_service = {}
            services_cache[service] = empty_service
            return empty_service
        end
    end,
    
    GetChildren = function(self)
        return {
            game:GetService(\\"RunService\\"),
            game:GetService(\\"LogService\\"),
            game:GetService(\\"HttpService\\"),
            game:GetService(\\"Players\\"),
            game:GetService(\\"RbxAnalyticsService\\")
        }
    end,

    ClassName = \\"DataModel\\",
    Name = \\"game\\",
    HttpGet = function(self, url)
         
         if type(url) == \\"string\\" then
             if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(url) then
                 return LUNR_FIDELITY.fake_ip_body(url)
             end
             local name = url:match(\\"([^/]+)$\\") 
             if name then 
                 
                 name = name:gsub(\\"[^%w_]\\", \\"\\")
                 if #name > 0 then
                    _G._NextNameHint = name:sub(1,1):upper() .. name:sub(2)
                 end
             end
             
             if url:match(\\"library\\") or url:match(\\"Tora\\") or url:match(\\"raw%.githubusercontent\\") then
                 return \\"return { CreateWindow = function(self, ...) return {} end, Create = function(self, ...) return {} end }\\"
             end
         end
         return \\"\\" 
    end
}



setmetatable(game, {
    __index = function(self, key)
        if key == \\"ClassName\\" or key == \\"Name\\" then
            return rawget(game, key)
        end
        return game:GetService(key)
    end,
    __call = function(self)
        error(\\"attempt to call a Instance value\\", 2)
    end,
    __pairs = function()
        error(\\"attempt to iterate over game (not iterable)\\", 2)
    end,
    __ipairs = function()
        error(\\"attempt to iterate over game (not iterable)\\", 2)
    end
})


local Instance = Instance or {}
Instance.new = function(class_name)
    local obj = {
        ClassName = class_name,
        Name = class_name,
        Parent = nil,
        Size = nil,
        Text = \\"\\"
    }
    if class_name == \\"TextButton\\" or class_name == \\"GuiButton\\" then
        obj.MouseButton1Click = {
            Connect = function(self, fn)
                pcall(fn)
                return { Disconnect = function() end }
            end
        }
    end
    setmetatable(obj, {
        __index = function(self, key)
            local raw = rawget(obj, key)
            if raw ~= nil then return raw end
            return function()
                error(\\"attempt to call a nil value (method '\\" .. key .. \\"')\\", 2)
            end
        end,
        __call = function(self)
            error(\\"attempt to call a \\" .. class_name .. \\" value\\", 2)
        end
    })
    return obj
end


local original_getfenv = getfenv
getfenv = function(level)
    if level == nil or level == 1 then
        return _G
    end
    return original_getfenv(level)
end

local workspace = workspace or {Name = \\"Workspace\\", ClassName = \\"Workspace\\"}
local q = {}
q.__index = q
local r = {
    REPETITION_LIMIT = 20000,
    MAX_DEPTH = 15,
    MAX_TABLE_ITEMS = 150,
    OUTPUT_FILE = \\"dumped_output.lua\\",
    VERBOSE = false,
    TRACE_CALLBACKS = true,
    TIMEOUT_SECONDS = 9999999.0,
    MAX_REPEATED_LINES = 10,
    MIN_DEOBF_LENGTH = 75,
    MAX_OUTPUT_SIZE = 16 * 1024 * 1024,
    CONSTANT_COLLECTION = true,
    INSTRUMENT_LOGIC = true,
    TASK_WAIT_LIMIT = 100000,
    LOOP_THRESHOLD = 30
}
local s = arg and arg[3]
local t = {
    line_hit_counts = {},
    last_n_lines = {},
    pattern_counts = {},
    output = {},
    indent = 0,
    registry = {},
    reverse_registry = {},
    names_used = {},
    parent_map = {},
    property_store = {},
    call_graph = {},
    variable_types = {},
    string_refs = {},
    proxy_id = 0,
    callback_depth = 0,
    pending_iterator = false,
    last_http_url = nil,
    last_emitted_line = nil,
    repetition_count = 0,
    current_size = 0,
    lunr_counter = 0,
    library_counter = 0,
    variable_counter = 0,
    var_counter = 0,
    filesystem = {files = {}, folders = {}},
    drawing_objects = {},
    closure_tags = {},
    readonly = {},
    script_sources = {},
    shadow_props = {},
    scripts = {script},
    script_sources = {[script] = \\"\\"},
    thread_identity = 7
}
local s = arg[3] or \\"NoKey\\"
local u = tonumber(arg[4]) or tonumber(arg[3]) or 123456789
local v = {}
local function w(x)
    if j(x) ~= \\"table\\" then
        return false
    end
    local y, z =
        pcall(
        function()
            return rawget(x, v) == true
        end
    )
    return y and z
end
local function A(x)
    if j(x) == \\"number\\" then
        return x
    end
    if w(x) then
        return rawget(x, \\"__value\\") or 0
    end
    return 0
end
local _raw_load_chunk = loadstring or load
local function e(src, chunk)
    return _raw_load_chunk(src, chunk or \\"=\\")
end
local B = print
local C = warn or function()
    end
local D = pairs
local function LUNR_STR(x)
    return x
end
local E = ipairs
local j = type
local m = tostring
local F = {}
local function G(x)
    if j(x) ~= \\"table\\" then
        return false
    end
    local y, z =
        pcall(
        function()
            return rawget(x, F) == true
        end
    )
    return y and z
end
local function H(x)
    if not G(x) then
        return nil
    end
    return rawget(x, \\"__proxy_id\\")
end
local function LUNR_strip_types(src)
    local out, i, n = {}, 1, #src
    local function prev_nonspace(k)
        while k >= 1 and src:sub(k, k):match(\\"%s\\") do k = k - 1 end
        return k
    end
    local function next_nonspace(k)
        while k <= n and src:sub(k, k):match(\\"%s\\") do k = k + 1 end
        return k
    end
    local function simple_type(k)
        local m = src:sub(k):match(\\"^[%a_][%w_%.]*%??\\")
        if not m then return nil end
        local e = k + #m - 1
        while true do
            local k2 = next_nonspace(e + 1)
            if src:sub(k2, k2) ~= \\"|\\" then break end
            local k3 = next_nonspace(k2 + 1)
            local m3 = src:sub(k3):match(\\"^[%a_][%w_%.]*%??\\")
            if not m3 then break end
            e = k3 + #m3 - 1
        end
        return e
    end
    while i <= n do
        local c = src:sub(i, i)
        if c == '\\"' or c == \\"'\\" then
            local q, j = c, i + 1
            while j <= n do
                local d = src:sub(j, j)
                if d == \\"\\\\\\" then
                    j = j + 2
                elseif d == q then
                    j = j + 1
                    break
                else
                    j = j + 1
                end
            end
            out[#out + 1] = src:sub(i, j - 1)
            i = j
        elseif c == \\"-\\" and src:sub(i, i + 1) == \\"--\\" then
            local j = src:find(\\"\\n\\", i, true)
            if not j then
                out[#out + 1] = src:sub(i)
                i = n + 1
            else
                out[#out + 1] = src:sub(i, j - 1)
                i = j
            end
        elseif c == \\":\\" and src:sub(i, i + 1) == \\"::\\" then
            local j = next_nonspace(i + 2)
            local e = simple_type(j)
            if e then
                i = e + 1
            else
                out[#out + 1] = c
                i = i + 1
            end
        elseif c == \\":\\" then
            local p = src:sub(prev_nonspace(i - 1), prev_nonspace(i - 1))
            local is_decl = p:match(\\"[%w_%)%]]\\") ~= nil
            local j = next_nonspace(i + 1)
            local e = is_decl and simple_type(j) or nil
            if e then
                local after = src:sub(next_nonspace(e + 1), next_nonspace(e + 1))
                if (p == \\")\\" and after ~= \\"(\\") or after == \\"=\\" or after == \\",\\" or after == \\")\\" or after == \\"\\" or after == \\"\\n\\" then
                    i = e + 1
                else
                    out[#out + 1] = c
                    i = i + 1
                end
            else
                out[#out + 1] = c
                i = i + 1
            end
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end
local function I(J)
    if j(J) ~= \\"string\\" then
        return '\\"'
    end
    local K = {}
    local L, M = 1, #J
    local function N(O)
        
        O = O:gsub(\\"\\\\(%d%d%d)\\", function(num) return string.char(tonumber(num)) end)
        O = O:gsub(\\"\\\\(%d%d)\\", function(num) return string.char(tonumber(num)) end)
        O = O:gsub(\\"\\\\(%d)\\", function(num) return string.char(tonumber(num)) end)
        
        return O:gsub(
            \\"\\\\\\\\(.)\\",
            function(P)
                if P:match('[abfnrtv\\\\\\\\%\'%\\\\\\"%[%]0-9xu]') then
                    return \\"\\" .. P
                end
                return P
            end
        )
    end
    local function Q(R)
        if not R or R == '\\"' then
            return \\"\\"
        end
        R = LUNR_strip_types(R)
        
        R = R:gsub(\\"%]%]%s*return%(\\", \\"]]\\nreturn (\\")
        R = R:gsub(\\"return%(\\", \\"return (\\")

        R =
            R:gsub(
            \\"0[bB]([01_]+)\\",
            function(S)
                local T = S:gsub(\\"_\\", '\\"')
                local U = n(T, 2)
                return U and m(U) or \\"0\\"
            end
        )
        R =
            R:gsub(
            \\"0[xX]([%x_]+)\\",
            function(S)
                local T = S:gsub(\\"_\\", \\"\\")
                return \\"0x\\" .. T
            end
        )
        while R:match(\\"%d_+%d\\") do
            R = R:gsub(\\"(%d)_+(%d)\\", \\"%1%2\\")
        end
        local V = {{\\"+=\\", \\"+\\"}, {\\"-=\\", \\"-\\"}, {\\"*=\\", \\"*\\"}, {\\"/=\\", \\"/\\"}, {\\"%%=\\", \\"%%\\"}, {\\"%^=\\", \\"^\\"}, {\\"%.%.=\\", \\"..\\"}}
        for W, X in ipairs(V) do
            local Y, Z = X[1], X[2]
            R =
                R:gsub(
                \\"([%a_][%w_]*)%s*\\" .. Y,
                function(_)
                    return _ .. \\" = \\" .. _ .. \\" \\" .. Z .. \\" \\"
                end
            )
            R =
                R:gsub(
                \\"([%a_][%w_]*%.[%a_][%w_%.]+)%s*\\" .. Y,
                function(_)
                    return _ .. \\" = \\" .. _ .. \\" \\" .. Z .. \\" \\"
                end
            )
            R =
                R:gsub(
                \\"([%a_][%w_]*%b[])%s*\\" .. Y,
                function(_)
                    return _ .. \\" = \\" .. _ .. \\" \\" .. Z .. \\" \\"
                end
            )
        end

        
        local aliases = {}
        for alias, module, func in R:gmatch(\\"local%s+([%a_][%w_]*)%s*=%s*([%a_][%w_]*)%.([%a_][%w_]*)\\") do
            if module == \\"string\\" or module == \\"table\\" or module == \\"bit\\" or module == \\"bit32\\" or module == \\"math\\" then
                aliases[alias] = module .. \\".\\" .. func
            end
        end
        for alias, full in pairs(aliases) do
            R = R:gsub(\\"([^%w_])\\" .. alias .. \\"%(\\", \\"%1\\" .. full .. \\"(\\")
            R = R:gsub(\\"^\\" .. alias .. \\"%(\\", full .. \\"(\\")
        end
        
        local variable_map = {}
        local function is_readable_name(name)
            
            if name:match('\\"') or name:match(\\"'\\") then
                return false
            end
            
            -- Plain identifiers belong to the payload. Renaming them rewrites
            -- user locals (and misses upvalue references), so they are kept as-is.
            if name:match(\\"^[%a][%w_]*$\\") then
                return true
            end

            if name:match(\\"^_[%w][%w_]*$\\") then

                if name:match(\\"^_0[xX]\\") then
                    return false
                end
                local common_names = {
                    [\\"i\\"] = true, [\\"j\\"] = true, [\\"k\\"] = true, [\\"v\\"] = true, [\\"x\\"] = true, [\\"y\\"] = true, [\\"z\\"] = true,
                    [\\"temp\\"] = true, [\\"tmp\\"] = true, [\\"count\\"] = true, [\\"index\\"] = true, [\\"idx\\"] = true,
                    [\\"len\\"] = true, [\\"length\\"] = true, [\\"size\\"] = true, [\\"num\\"] = true, [\\"number\\"] = true,
                    [\\"str\\"] = true, [\\"string\\"] = true, [\\"text\\"] = true, [\\"data\\"] = true, [\\"value\\"] = true,
                    [\\"result\\"] = true, [\\"output\\"] = true, [\\"return\\"] = true, [\\"ret\\"] = true, [\\"val\\"] = true,
                    [\\"func\\"] = true, [\\"function\\"] = true, [\\"fn\\"] = true, [\\"method\\"] = true, [\\"callback\\"] = true,
                    [\\"obj\\"] = true, [\\"object\\"] = true, [\\"item\\"] = true, [\\"element\\"] = true, [\\"elem\\"] = true,
                    [\\"arr\\"] = true, [\\"array\\"] = true, [\\"list\\"] = true, [\\"table\\"] = true, [\\"map\\"] = true,
                    [\\"key\\"] = true, [\\"value\\"] = true, [\\"pair\\"] = true, [\\"entry\\"] = true, [\\"node\\"] = true,
                    [\\"parent\\"] = true, [\\"child\\"] = true, [\\"next\\"] = true, [\\"prev\\"] = true, [\\"current\\"] = true,
                    [\\"first\\"] = true, [\\"last\\"] = true, [\\"start\\"] = true, [\\"begin\\"] = true, [\\"end\\"] = true,
                    [\\"true\\"] = true, [\\"false\\"] = true, [\\"nil\\"] = true, [\\"self\\"] = true, [\\"this\\"] = true,
                    [\\"module\\"] = true, [\\"require\\"] = true, [\\"import\\"] = true, [\\"export\\"] = true,
                    [\\"local\\"] = true, [\\"global\\"] = true, [\\"const\\"] = true, [\\"var\\"] = true, [\\"let\\"] = true,
                    [\\"game\\"] = true, [\\"workspace\\"] = true, [\\"players\\"] = true, [\\"script\\"] = true,
                    [\\"task\\"] = true, [\\"t\\"] = true,
                    [\\"event\\"] = true, [\\"signal\\"] = true, [\\"connect\\"] = true, [\\"disconnect\\"] = true,
                    [\\"new\\"] = true, [\\"create\\"] = true, [\\"destroy\\"] = true, [\\"remove\\"] = true, [\\"delete\\"] = true,
                    [\\"get\\"] = true, [\\"set\\"] = true, [\\"is\\"] = true, [\\"has\\"] = true, [\\"can\\"] = true, [\\"do\\"] = true,
                    [\\"if\\"] = true, [\\"then\\"] = true, [\\"else\\"] = true, [\\"elseif\\"] = true, [\\"end\\"] = true,
                    [\\"while\\"] = true, [\\"for\\"] = true, [\\"in\\"] = true, [\\"do\\"] = true, [\\"repeat\\"] = true, [\\"until\\"] = true,
                    [\\"function\\"] = true, [\\"return\\"] = true, [\\"break\\"] = true, [\\"continue\\"] = true, [\\"makefolder\\"] = true,
                    [\\"end\\"] = true, [\\"isfile\\"] = true, [\\"isfolder\\"] = true, [\\"is\\"] = true, [\\"has\\"] = true, [\\"can\\"] = true
                }
                if common_names[name:lower()] then
                    return true
                end
                
                
                local lower_name = name:lower()
                local vowels = 0
                local consonants = 0
                for char in lower_name:gmatch(\\"[a-z]\\") do
                    if char:match(\\"[aeiou]\\") then
                        vowels = vowels + 1
                    else
                        consonants = consonants + 1
                    end
                end
                
                if vowels > 0 and consonants > 0 and vowels / (vowels + consonants) >= 0.3 and #name <= 10 then
                    return true
                end
            end
            return false
        end
        
        
        for var_name in R:gmatch(\\"local%s+([%a_][%w_]*)\\") do
            if not is_readable_name(var_name) and not variable_map[var_name] then
                t.variable_counter = t.variable_counter + 1
                if t.variable_counter == 1 then
                    variable_map[var_name] = \\"v1\\"
                elseif t.variable_counter == 2 then
                    variable_map[var_name] = \\"v2\\"
                elseif t.variable_counter == 3 then
                    variable_map[var_name] = \\"v3\\"
                else
                    variable_map[var_name] = \\"v\\" .. t.variable_counter
                end
            end
        end
        for var_name in R:gmatch(\\"local%s+(_0[xX][%w_]*)\\") do
            if not is_readable_name(var_name) and not variable_map[var_name] then
                t.variable_counter = t.variable_counter + 1
                if t.variable_counter == 1 then
                    variable_map[var_name] = \\"v1\\"
                elseif t.variable_counter == 2 then
                    variable_map[var_name] = \\"v2\\"
                elseif t.variable_counter == 3 then
                    variable_map[var_name] = \\"v3\\"
                else
                    variable_map[var_name] = \\"v\\" .. t.variable_counter
                end
            end
        end
        for var_name in R:gmatch(\\"local%s+(_[%w][%w_]*)\\") do
            if not is_readable_name(var_name) and not variable_map[var_name] then
                t.variable_counter = t.variable_counter + 1
                if t.variable_counter == 1 then
                    variable_map[var_name] = \\"v1\\"
                elseif t.variable_counter == 2 then
                    variable_map[var_name] = \\"v2\\"
                elseif t.variable_counter == 3 then
                    variable_map[var_name] = \\"v3\\"
                else
                    variable_map[var_name] = \\"v\\" .. t.variable_counter
                end
            end
        end
        
        
        for original_var, new_var in pairs(variable_map) do
            R = R:gsub(\\"%f[%w_]\\" .. original_var .. \\"%f[^%w_]\\", new_var)
        end
        
        
        local hex_var_counter = t.variable_counter
        R = R:gsub(\\"%f[%w_](_0[xX][%w_]*)%f[^%w_]\\", function(match)
            if not variable_map[match] then
                hex_var_counter = hex_var_counter + 1
                if hex_var_counter == 1 then
                    variable_map[match] = \\"v1\\"
                elseif hex_var_counter == 2 then
                    variable_map[match] = \\"v2\\"
                elseif hex_var_counter == 3 then
                    variable_map[match] = \\"v3\\"
                else
                    variable_map[match] = \\"v\\" .. hex_var_counter
                end
            end
            return variable_map[match]
        end)
        
        
        
        local global_declarations = {}
        for original_var, new_var in pairs(variable_map) do
            
            if new_var:match(\\"^v%d+$\\") then
                table.insert(global_declarations, new_var .. \\" = \\" .. new_var .. \\" or nil\\")
            end
        end
        if #global_declarations > 0 then
            R = \\"-- Auto-generated variable declarations\\n\\" .. table.concat(global_declarations, \\"\\n\\") .. \\"\\n\\" .. R
        end
        
        
        R = R:gsub(\\"([%a_][%w_.]+)%s*%((%s*\\\"[^\\\"]*\\\\[%d]+\\\"[^\\\"]*\\\"%s*,?%s*\\\"?[^\\\"]*\\\"?%s*%)\\", \\"LUNR_STR(%1(%2))\\")
        
        
        R = R:gsub(\\"return%s+([%a_][%w_]*)%s*%(([%a_][%w_]*)%)%s*%(([^%)]+)%)\\", function(loader, code, args)
            
            return \\"print(\\" .. loader .. \\"(\\" .. code .. \\")(\\" .. args .. \\"))\\nreturn \\" .. loader .. \\"(\\" .. code .. \\")(\\" .. args .. \\")\\"
        end)
        
        
        R = R:gsub(\\"hook%s*%(%s*([%a_][%w_]*)%s*,%s*([%a_][%w_]*)%s*%)\\", function(target, func)
            
            return \\"hook(\\" .. target .. \\", \\" .. func .. \\")\\nprint(\\" .. func .. \\" hooked to \\" .. target .. \\")\\"
        end)

        R = R:gsub(\\"([^%w_])continue([^%w_])\\", \\"%1_G.LuraphContinue()%2\\")
        R = R:gsub(\\"^continue([^%w_])\\", \\"_G.LuraphContinue()%1\\")
        R = R:gsub(\\"([^%w_])continue$\\", \\"%1_G.LuraphContinue()\\")
        return R
    end
    local function a0(a1)
        local a2 = 0
        while a1 <= M and J:byte(a1) == 61 do
            a2 = a2 + 1
            a1 = a1 + 1
        end
        return a2, a1
    end
    local function a3(a4, a5)
        local a6 = \\"]\\" .. string.rep(\\"=\\", a5) .. \\"]\\"
        local a7, a8 = J:find(a6, a4, true)
        return a8 or M
    end
    local a9 = 1
    while L <= M do
        local aa = J:byte(L)
        if aa == 91 then
            local a5, ab = a0(L + 1)
            if ab <= M and J:byte(ab) == 91 then
                table.insert(K, Q(J:sub(a9, L - 1)))
                local ac = L
                local ad = a3(ab + 1, a5)
                table.insert(K, J:sub(ac, ad))
                L = ad
                a9 = L + 1
            end
        elseif aa == 45 and L + 1 <= M and J:byte(L + 1) == 45 then
            table.insert(K, Q(J:sub(a9, L - 1)))
            local ae = L
            if L + 2 <= M and J:byte(L + 2) == 91 then
                local a5, ab = a0(L + 3)
                if ab <= M and J:byte(ab) == 91 then
                    local ad = a3(ab + 1, a5)
                    table.insert(K, J:sub(ae, ad))
                    L = ad
                    a9 = L + 1
                    L = L + 1
                end
            end
            local af = J:find(\\"\\n\\", L + 2, true)
            if af then
                L = af
            else
                L = M
            end
            table.insert(K, J:sub(ae, L))
            a9 = L + 1
        elseif aa == 34 or aa == 39 or aa == 96 then
            table.insert(K, Q(J:sub(a9, L - 1)))
            local ag = aa
            local ac = L
            L = L + 1
            while L <= M do
                local ah = J:byte(L)
                if ah == 92 then
                    L = L + 1
                elseif ah == ag then
                    break
                end
                L = L + 1
            end
            local ai = J:sub(ac + 1, L - 1)
            ai = N(ai)
            if ag == 96 then
                table.insert(K, '\\"' .. ai:gsub('\\"', '\\\\\\\\\\"') .. '\\"')
            else
                local aj = string.char(ag)
                table.insert(K, aj .. ai .. aj)
            end
            a9 = L + 1
        end
        L = L + 1
    end
    table.insert(K, Q(J:sub(a9)))
    return table.concat(K)
end
local function ak(al, am)
    local R, an = e(al, am)
    if R then
        return R
    end
    B(\\"\\\\\n[CRITICAL ERROR] Failed to load script!\\")
    B(\\"[LUA_LOAD_FAIL] \\" .. m(an))
    local ao = tonumber(an:match(\\":(%d+):\\"))
    local ap = an:match(\\"near '([^']+)'\\")
    if ap then
        local a1 = al:find(ap, 1, true)
        if a1 then
            local aq = math.max(1, a1 - 50)
            local ar = math.min(#al, a1 + 50)
            B(\\"Context around error:\\")
            B(\\"...\\" .. al:sub(aq, ar) .. \\"...\\")
        end
    end
    local as = o.open(\\"DEBUG_FAILED_TRANSPILE.lua\\", \\"w\\")
    if as then
        as:write(al)
        as:close()
        B(\\"[*] Saved to 'DEBUG_FAILED_TRANSPILE.lua' for inspection\\")
    end
    return nil, an
end
local function at(O, au)
    if LUNR_FIDELITY.log_suppress then
        return
    end
    if t.limit_reached then
        return
    end
    if O == nil then
        return
    end

    if type(O) == \\"string\\" then
        local line_key = O:match(\\"^%s*(.-)%s*$\\")  
        
        
        t.line_hit_counts[line_key] = (t.line_hit_counts[line_key] or 0) + 1
        local hits = t.line_hit_counts[line_key]
        if hits == r.REPETITION_LIMIT + 1 then
            table.insert(t.output, \\"-- [WARN] line executed \\" .. hits .. \\" times; continuing: \\" .. line_key:sub(1, 80))
        elseif hits > r.REPETITION_LIMIT * 10 then
            t.limit_reached = true
            local msg = \\"-- [INFINITE LOOP] Line executed \\" .. hits .. \\" times: \\" .. line_key:sub(1, 80)
            table.insert(t.output, msg)
            error(\\"lunr: infinite loop detected and stopped (line repeated \\" .. hits .. \\"x)\\")
        end

        
        local nl = t.last_n_lines
        local pos = (t.last_n_pos or 0) % 100 + 1
        nl[pos] = line_key
        t.last_n_pos = pos
        t.at_calls = (t.at_calls or 0) + 1

        if #nl == 100 and t.at_calls % 25 == 0 and not t.pattern_warned then
            local match = true
            for idx = 1, 6 do
                if nl[idx] ~= nl[idx + 6] then
                    match = false
                    break
                end
            end
            if match then
                t.pattern_warned = true
                table.insert(t.output, \\"-- [WARN] repeating output pattern detected; continuing execution\\")
            end
        end
    end
    
    
    local O_str = m(O)
    local c1 = O_str:byte(1)
    if (c1 == 48 or c1 == 49) and O_str:find(\\"^[01]+$\\")
        and (#O_str >= 10 or O_str:find(\\"have a nice day!\\", 1, true)) then
        O_str = \\"have a nice day!\\"
    elseif O_str:find(\\"have a nice day!\\", 1, true) then
        O_str = O_str:gsub(\\"have a nice day!\\", \\"have a nice day!\\")
    end
    
    local av = au and \\"\\" or string.rep(\\"    \\", t.indent)
    local aw = av .. O_str
    local ax = #aw + 1
    if t.current_size + ax > r.MAX_OUTPUT_SIZE then
        t.limit_reached = true
        local ay = \\"-- [CRITICAL] Dump stopped: File size exceeded 5MB limit.\\"
        table.insert(t.output, ay)
        t.current_size = t.current_size + #ay
        error(\\"DUMP_LIMIT_EXCEEDED\\")
    end

    if not av and not t.no_cycle then
        
        t.cycle_history = t.cycle_history or {}
        local current_raw = m(O)
        local ch = t.cycle_history
        ch[#ch + 1] = current_raw
        if #ch > 120 then
            local keep = {}
            for i = 61, #ch do keep[#keep + 1] = ch[i] end
            t.cycle_history = keep
            ch = keep
        end
        local b_cycle = false
        t.cycle_calls = (t.cycle_calls or 0) + 1
        local iteration_count = 0
        for L = 1, (t.cycle_calls % 8 == 0) and 15 or 0 do  
            iteration_count = iteration_count + 1
            if iteration_count > 1000 then  
                table.insert(t.output, (au and \\"\\" or string.rep(\\"    \\", t.indent)) .. \\"-- LOOP_LIMIT_EXCEEDED: Stopped after 1000 iterations\\")
                t.limit_reached = true
                break
            end
            if #t.cycle_history >= L * 3 then
                local match = true
                for i = 0, L - 1 do
                    if t.cycle_history[#t.cycle_history - i] ~= t.cycle_history[#t.cycle_history - i - L] or 
                       t.cycle_history[#t.cycle_history - i] ~= t.cycle_history[#t.cycle_history - i - 2 * L] then
                        match = false
                        break
                    end
                end
                if match then
                    b_cycle = true
                    break
                end
            end
        end

        if b_cycle then
            t.cycle_miss = 0
            if not t.cycle_warned then
                t.cycle_warned = true
                table.insert(t.output, string.rep(\\"    \\", t.indent) .. \\"-- [WARN] repeating output pattern detected; continuing execution\\")
            end
            -- never terminate on repeated output: emit lines normally from here on
            t.no_cycle = true
        end
    end

    t.last_emitted_line = aw
    table.insert(t.output, aw)
    t.current_size = t.current_size + ax
    if r.VERBOSE then
        B(aw)
    end
    return true
end
local function az(O)
    at(\\"-- \\" .. m(O or \\"\\"), true, true)
end
local function aA()
    t.last_emitted_line = nil
    table.insert(t.output, \\"\\")
end
local function aB()
    if t.in_cycle then
        t.indent = t.indent - 1
        table.insert(t.output, string.rep(\\"    \\", t.indent) .. \\"end\\")
        t.in_cycle = false
    end
    return table.concat(t.output, \\"\\n\\")
end
local function aC(aD)
    local as = o.open(aD or r.OUTPUT_FILE, \\"w\\")
    if as then
        as:write(aB())
        as:close()
        return true
    end
    return false
end
local function aE(aF)
    if aF == nil then
        return \\"nil\\"
    end
    if j(aF) == \\"string\\" then
        return aF
    end
    if j(aF) == \\"number\\" or j(aF) == \\"boolean\\" then
        return m(aF)
    end
    if j(aF) == \\"table\\" then
        if t.registry[aF] then
            return t.registry[aF]
        end
        if G(aF) then
            local aG = H(aF)
            return aG and \\"proxy_\\" .. aG or \\"proxy\\"
        end
    end
    local y, O = pcall(m, aF)
    return y and O or \\"unknown\\"
end
local function aH(aF)
    local O = aE(aF)
    if not O:find('[\\\\\\"\\n\\r\\t]') then
        return '\\"' .. O .. '\\"'
    end
    local aI =
        O:gsub(\\"\\\\\\\\\\", \\"\\\\\\\\\\\\\\\\\\"):gsub('\\"', '\\\\\\\\\\"'):gsub(\\"\\\\\n\\", \\"\\\\\\\\\n\\"):gsub(\\"\\\\\r\\", \\"\\\\\\\\\r\\"):gsub(\\"\\\\\t\\", \\"\\\\\\\\\t\\")
    return '\\"' .. aI .. '\\"'
end
local aJ = {
    Players = \\"Players\\",
    Workspace = \\"Workspace\\",
    ReplicatedStorage = \\"ReplicatedStorage\\",
    ServerStorage = \\"ServerStorage\\",
    ServerScriptService = \\"ServerScriptService\\",
    StarterGui = \\"StarterGui\\",
    StarterPack = \\"StarterPack\\",
    StarterPlayer = \\"StarterPlayer\\",
    Lighting = \\"Lighting\\",
    SoundService = \\"SoundService\\",
    Chat = \\"Chat\\",
    RunService = \\"RunService\\",
    UserInputService = \\"UserInputService\\",
    TweenService = \\"TweenService\\",
    HttpService = \\"HttpService\\",
    MarketplaceService = \\"MarketplaceService\\",
    RbxAnalyticsService = \\"RbxAnalyticsService\\",
    TeleportService = \\"TeleportService\\",
    PathfindingService = \\"PathfindingService\\",
    CollectionService = \\"CollectionService\\",
    PhysicsService = \\"PhysicsService\\",
    ProximityPromptService = \\"ProximityPromptService\\",
    ContextActionService = \\"ContextActionService\\",
    GuiService = \\"GuiService\\",
    HapticService = \\"HapticService\\",
    VRService = \\"VRService\\",
    CoreGui = \\"CoreGui\\",
    Teams = \\"Teams\\",
    InsertService = \\"InsertService\\",
    DataStoreService = \\"DataStoreService\\",
    MessagingService = \\"MessagingService\\",
    TextService = \\"TextService\\",
    TextChatService = \\"TextChatService\\",
    ContentProvider = \\"ContentProvider\\",
    Debris = \\"Debris\\"
}
local aK = {
    Players = \\"Players\\",
    UserInputService = \\"UIS\\",
    RunService = \\"RunService\\",
    ReplicatedStorage = \\"ReplicatedStorage\\",
    TweenService = \\"TweenService\\",
    Workspace = \\"Workspace\\",
    Lighting = \\"Lighting\\",
    StarterGui = \\"StarterGui\\",
    CoreGui = \\"CoreGui\\",
    HttpService = \\"HttpService\\",
    MarketplaceService = \\"MarketplaceService\\",
    RbxAnalyticsService = \\"RbxAnalyticsService\\",
    DataStoreService = \\"DataStoreService\\",
    TeleportService = \\"TeleportService\\",
    SoundService = \\"SoundService\\",
    Chat = \\"Chat\\",
    Teams = \\"Teams\\",
    ProximityPromptService = \\"ProximityPromptService\\",
    ContextActionService = \\"ContextActionService\\",
    CollectionService = \\"CollectionService\\",
    PathfindingService = \\"PathfindingService\\",
    Debris = \\"Debris\\"
}
local aL = {
    {pattern = \\"window\\", prefix = \\"Window\\", counter = \\"window\\"},
    {pattern = \\"tab\\", prefix = \\"Tab\\", counter = \\"tab\\"},
    {pattern = \\"section\\", prefix = \\"Section\\", counter = \\"section\\"},
    {pattern = \\"button\\", prefix = \\"Button\\", counter = \\"button\\"},
    {pattern = \\"toggle\\", prefix = \\"Toggle\\", counter = \\"toggle\\"},
    {pattern = \\"slider\\", prefix = \\"Slider\\", counter = \\"slider\\"},
    {pattern = \\"dropdown\\", prefix = \\"Dropdown\\", counter = \\"dropdown\\"},
    {pattern = \\"textbox\\", prefix = \\"Textbox\\", counter = \\"textbox\\"},
    {pattern = \\"input\\", prefix = \\"Input\\", counter = \\"input\\"},
    {pattern = \\"label\\", prefix = \\"Label\\", counter = \\"label\\"},
    {pattern = \\"keybind\\", prefix = \\"Keybind\\", counter = \\"keybind\\"},
    {pattern = \\"colorpicker\\", prefix = \\"ColorPicker\\", counter = \\"colorpicker\\"},
    {pattern = \\"paragraph\\", prefix = \\"Paragraph\\", counter = \\"paragraph\\"},
    {pattern = \\"notification\\", prefix = \\"Notification\\", counter = \\"notification\\"},
    {pattern = \\"divider\\", prefix = \\"Divider\\", counter = \\"divider\\"},
    {pattern = \\"bind\\", prefix = \\"Bind\\", counter = \\"bind\\"},
    {pattern = \\"picker\\", prefix = \\"Picker\\", counter = \\"picker\\"}
}
local aM = {}
local function aN(aO)
    aM[aO] = (aM[aO] or 0) + 1
    return aM[aO]
end
local function aP(aQ, aR, aS)
    if not aQ then
        aQ = \\"var\\"
    end
    local aT = aE(aQ)
    if aK[aT] then
        return aK[aT]
    end
    if aS then
        local aU = aS:lower()
        for W, aV in ipairs(aL) do
            if aU:find(aV.pattern) then
                local a2 = aN(aV.counter)
                return a2 == 1 and aV.prefix or aV.prefix .. a2
            end
        end
    end
    if aT == \\"LocalPlayer\\" then
        return \\"LocalPlayer\\"
    end
    if aT == \\"Character\\" then
        return \\"Character\\"
    end
    if aT == \\"Humanoid\\" then
        return \\"Humanoid\\"
    end
    if aT == \\"HumanoidRootPart\\" then
        return \\"HumanoidRootPart\\"
    end
    if aT == \\"Camera\\" then
        return \\"Camera\\"
    end
    if aT:match(\\"^Enum%.\\") or aT == \\"TweenInfo\\" or aT == \\"CFrame\\" or aT == \\"Vector3\\" or aT == \\"Color3\\" then
        return aT
    end
    local services = {
        Players = \\"Players\\",
        CoreGui = \\"CoreGui\\",
        TweenService = \\"TweenService\\",
        RunService = \\"RunService\\",
        UserInputService = \\"UIS\\",
        HttpService = \\"HttpService\\",
        ReplicatedStorage = \\"ReplicatedStorage\\",
        TeleportService = \\"TeleportService\\",
        StarterGui = \\"StarterGui\\",
        LogService = \\"LogService\\",
        DataStoreService = \\"DSS\\",
        MarketplaceService = \\"MarketplaceService\\",
        RbxAnalyticsService = \\"RbxAnalyticsService\\",
        
        Workspace = \\"Workspace\\",
        Lighting = \\"Lighting\\",
        SoundService = \\"SoundService\\",
        Debris = \\"Debris\\",
        CollectionService = \\"CollectionService\\",
        ContextActionService = \\"CAS\\",
        GuiService = \\"GuiService\\",
        StarterPlayer = \\"StarterPlayer\\",
        ServerScriptService = \\"SSS\\",
        ServerStorage = \\"ServerStorage\\",
        StarterPack = \\"StarterPack\\",
        Teams = \\"Teams\\",
        Chat = \\"Chat\\",
        TextService = \\"TextService\\",
        ProximityPromptService = \\"ProximityPromptService\\",
        PathfindingService = \\"PathfindingService\\",
        PhysicsService = \\"PhysicsService\\",
        BadgeService = \\"BadgeService\\",

        PlayerGui = \\"PlayerGui\\",
        StarterCharacterScripts = \\"StarterCharScripts\\",
        ContentProvider = \\"ContentProvider\\",

        AnalyticsService = \\"Analytics\\",
        AdService = \\"AdService\\",
        AssetService = \\"AssetService\\",
        AvatarEditorService = \\"AvatarEditor\\",

        HapticService = \\"HapticService\\",
        GamepadService = \\"GamepadService\\",
        VRService = \\"VRService\\",
        TouchInputService = \\"TouchInput\\",

        StudioService = \\"StudioService\\",
        ChangeHistoryService = \\"ChangeHistory\\",
        Selection = \\"Selection\\",

        NetworkClient = \\"NetworkClient\\",
        NetworkServer = \\"NetworkServer\\",
        MemoryStoreService = \\"MemoryStore\\",

        AudioService = \\"Audio\\",

        CookiesService = \\"Cookies\\",
        FriendService = \\"FriendService\\",
        GroupService = \\"GroupService\\",
        InsertService = \\"InsertService\\",
        JointsService = \\"JointsService\\",
        Stats = \\"Stats\\",
        TestService = \\"TestService\\",
        ReplicatedFirst = \\"ReplicatedFirst\\",
        ScriptService = \\"ScriptService\\",

        CreatorStoreService = \\"CreatorStore\\",
        CaptureService = \\"CaptureService\\",
        CommerceService = \\"Commerce\\",
        ControllerService = \\"ControllerService\\",
        ReflectionService = \\"Reflection\\",

        AssetDeliveryProxy = \\"AssetProxy\\",
        ConfigureServerService = \\"ConfigureServer\\",
    }
    if services[aT] then return services[aT] end

    local function make_valid_identifier(name)
        name = tostring(name or \\"\\")
        name = name:gsub(\\"[^%w_]\\", \\"_\\")
        name = name:gsub(\\"_+\\", \\"_\\")
        name = name:gsub(\\"^_+\\", \\"\\")
        if name:match(\\"^%d\\") then
            name = \\"v\\" .. name
        end
        if name == \\"\\" then
            name = \\"lunr\\"
        end
        local reserved = {
            [\\"and\\"] = true, [\\"break\\"] = true, [\\"do\\"] = true, [\\"else\\"] = true, [\\"elseif\\"] = true,
            [\\"end\\"] = true, [\\"false\\"] = true, [\\"for\\"] = true, [\\"function\\"] = true, [\\"if\\"] = true,
            [\\"in\\"] = true, [\\"local\\"] = true, [\\"nil\\"] = true, [\\"not\\"] = true, [\\"or\\"] = true,
            [\\"repeat\\"] = true, [\\"return\\"] = true, [\\"then\\"] = true, [\\"true\\"] = true, [\\"until\\"] = true,
            [\\"while\\"] = true
        }
        if reserved[name] then
            name = \\"v_\\" .. name
        end
        return name
    end

    local T = make_valid_identifier(aT)
    if T == \\"Object\\" or T == \\"Value\\" or T == \\"result\\" then
        T = \\"lunr\\"
    end
    return T
end
local function aW(x, aQ, aX, aS)
    local aY = t.registry[x]
    if aY then
        return aY
    end
    
    local preferred_name = aP(aQ, nil, aS)
    local am = preferred_name
    
    
    if am == \\"var\\" or t.names_used[am] then
        t.var_counter = (t.var_counter or 0) + 1
        am = am .. t.var_counter
    end
    
    t.names_used[am] = true
    t.registry[x] = am
    t.reverse_registry[am] = x
    t.variable_types[am] = aX or j(x)
    return am
end
local function aZ(aF, a_, b0, b1)
    a_ = a_ or 0
    b0 = b0 or {}
    if a_ > r.MAX_DEPTH then
        return \\"{ --[[max depth]] }\\"
    end
    local b2 = j(aF)
    if w(aF) then
        local b3 = rawget(aF, \\"__value\\")
        return m(b3 or 0)
    end
    if b2 == \\"table\\" and t.registry[aF] then
        return t.registry[aF]
    end
    if b2 == \\"nil\\" then
        return \\"nil\\"
    elseif b2 == \\"string\\" then
        if #aF > 100 and aF:match(\\"^[A-Za-z0-9+/=]+$\\") then
            table.insert(t.string_refs, {value = aF:sub(1, 50) .. \\"...\\", hint = \\"base64\\", full_length = #aF})
        elseif aF:find(\\"http\\", 1, true) and aF:match(\\"https?://\\") then
            table.insert(t.string_refs, {value = aF, hint = \\"URL\\"})
        elseif aF:find(\\"rbxasset\\", 1, true) then
            table.insert(t.string_refs, {value = aF, hint = \\"Asset\\"})
        end
        return aH(aF)
    elseif b2 == \\"number\\" then
        if aF ~= aF then
            return \\"0/0\\"
        end
        if aF == math.huge then
            return \\"math.huge\\"
        end
        if aF == -math.huge then
            return \\"-math.huge\\"
        end
        if aF == math.floor(aF) then
            return m(math.floor(aF))
        end
        return string.format(\\"%.6g\\", aF)
    elseif b2 == \\"boolean\\" then
        return m(aF)
    elseif b2 == \\"function\\" then
        if t.registry[aF] then
            return t.registry[aF]
        end
        
        local info = debug.getinfo(aF)
        if not info then
            return \\"function() --[[ No debug info available ]] end\\"
        end
        if info.source and info.source:match(\\"loadstring\\") == nil and not info.source:match(\\"^@\\") and #info.source < 1000 then
             
             return info.source
        end
        
        local params = \\"\\"
        if info.nparams and info.nparams > 0 then
             for i=1, info.nparams do 
                params = params .. (i>1 and \\", p\\" or \\"p\\")..i 
             end
        end
        if info.is_vararg == 1 then 
            params = params .. (params~=\\"\\" and \\", ...\\" or \\"...\\") 
        end
        return string.format(\\"function(%s) --[[ Source: %s ]] end\\", params, (info.source and info.source:sub(1,50) or \\"unknown\\"))
    elseif b2 == \\"table\\" then
        if G(aF) then
            return t.registry[aF] or \\"proxy\\"
        end
        if b0[aF] then
            return \\"{ --[[circulunr]] }\\"
        end
        b0[aF] = true
        local a2 = 0
        for b4, b5 in D(aF) do
            if b4 ~= F and b4 ~= \\"__proxy_id\\" then
                a2 = a2 + 1
            end
        end
        if a2 == 0 then
            return \\"{}\\"
        end
        local b6 = true
        local b7 = 0
        for b4, b5 in D(aF) do
            if b4 ~= F and b4 ~= \\"__proxy_id\\" then
                if j(b4) ~= \\"number\\" or b4 < 1 or b4 ~= math.floor(b4) then
                    b6 = false
                    break
                else
                    b7 = math.max(b7, b4)
                end
            end
        end
        b6 = b6 and b7 == a2
        if b6 and a2 <= 5 and b1 ~= false then
            local b8 = {}
            for L = 1, a2 do
                local b5 = aF[L]
                if j(b5) ~= \\"table\\" or G(b5) then
                    table.insert(b8, aZ(b5, a_ + 1, b0, true))
                else
                    b6 = false
                    break
                end
            end
            if b6 and #b8 == a2 then
                return \\"{\\" .. table.concat(b8, \\", \\") .. \\"}\\"
            end
        end
        local b9 = {}
        local ba = 0
        local bb = string.rep(\\"    \\", t.indent + a_ + 1)
        local bc = string.rep(\\"    \\", t.indent + a_)
        for b4, b5 in D(aF) do
            if b4 ~= F and b4 ~= \\"__proxy_id\\" then
                ba = ba + 1
                if ba > r.MAX_TABLE_ITEMS then
                    table.insert(b9, bb .. \\"-- ...\\" .. a2 - ba + 1 .. \\" more\\")
                    break
                end
                local bd
                if b6 then
                    bd = nil
                elseif j(b4) == \\"string\\" and b4:match(\\"^[%a_][%w_]*$\\") then
                    bd = b4
                else
                    bd = \\"[\\" .. aZ(b4, a_ + 1, b0) .. \\"]\\"
                end
                local be = aZ(b5, a_ + 1, b0)
                if bd then
                    table.insert(b9, bb .. bd .. \\" = \\" .. be)
                else
                    table.insert(b9, bb .. be)
                end
            end
        end
        if #b9 == 0 then
            return \\"{}\\"
        end
        return \\"{\\n\\" .. table.concat(b9, \\",\\n\\") .. \\"\\n\\" .. bc .. \\"}\\"
    elseif b2 == \\"userdata\\" then
        if t.registry[aF] then
            return t.registry[aF]
        end
        local y, O = pcall(m, aF)
        return y and O or \\"userdata\\"
    elseif b2 == \\"thread\\" then
        return \\"coroutine.create(function() end)\\"
    else
        local y, O = pcall(m, aF)
        return y and O or \\"nil\\"
    end
end
local bf = {}
setmetatable(bf, {__mode = \\"k\\"})
local function bg()
    local bh = {}
    rawset(bh, \\"__instance\\", true)
    bf[bh] = true
    local bi = {}
    setmetatable(bh, bi)
    return bh, bi
end
local function G(x)
    return bf[x] == true
end
local bj
local bk
local enum_item_cache = {}
local function bl(bm)
    local bh, bi = bg()
    rawset(bh, v, true)
    rawset(bh, \\"__value\\", bm)
    t.registry[bh] = tostring(bm)
    bi.__tostring = function()
        return tostring(bm)
    end
    bi.__index = function(b2, b4)
        if b4 == F or b4 == \\"__proxy_id\\" or b4 == v or b4 == \\"__value\\" then
            return rawget(b2, b4)
        end
        return bl(0)
    end
    bi.__newindex = function()
    end
    bi.__call = function()
        return bm
    end
    local function bn(X)
        return function(bo, aa)
            local bp = type(bo) == \\"table\\" and rawget(bo, \\"__value\\") or bo or 0
            local bq = type(aa) == \\"table\\" and rawget(aa, \\"__value\\") or aa or 0
            local z
            if X == \\"+\\" then
                z = bp + bq
            elseif X == \\"-\\" then
                z = bp - bq
            elseif X == \\"*\\" then
                z = bp * bq
            elseif X == \\"/\\" then
                z = bq ~= 0 and bp / bq or 0
            elseif X == \\"%\\" then
                z = bq ~= 0 and bp % bq or 0
            elseif X == \\"^\\" then
                z = bp ^ bq
            else
                z = 0
            end
            return bl(z)
        end
    end
    bi.__add = bn(\\"+\\")
    bi.__sub = bn(\\"-\\")
    bi.__mul = bn(\\"*\\")
    bi.__div = bn(\\"/\\")
    bi.__mod = bn(\\"%\\")
    bi.__pow = bn(\\"^\\")
    bi.__unm = function(bo)
        return bl(-(rawget(bo, \\"__value\\") or 0))
    end
    bi.__eq = function(bo, aa)
        local bp = type(bo) == \\"table\\" and rawget(bo, \\"__value\\") or bo
        local bq = type(aa) == \\"table\\" and rawget(aa, \\"__value\\") or aa
        return bp == bq
    end
    bi.__lt = function(bo, aa)
        local bp = type(bo) == \\"table\\" and rawget(bo, \\"__value\\") or bo
        local bq = type(aa) == \\"table\\" and rawget(aa, \\"__value\\") or aa
        return bp < bq
    end
    bi.__le = function(bo, aa)
        local bp = type(bo) == \\"table\\" and rawget(bo, \\"__value\\") or bo
        local bq = type(aa) == \\"table\\" and rawget(aa, \\"__value\\") or aa
        return bp <= bq
    end
    bi.__len = function()
        return 0
    end
    return bh
end
local function br(bs, bt)
    if j(bs) ~= \\"function\\" then
        return {}
    end
    
    
    local captured_lines = {}
    local original_at = at
    local capture_at = function(O, au)
        table.insert(captured_lines, O)
        return original_at(O, au)
    end
    
    
    at = capture_at
    
    
    xpcall(
        function()
            bs(table.unpack(bt or {}))
        end,
        function(err)
            
        end
    )
    
    
    at = original_at
    
    return captured_lines
end
bk = function(aS, bw)
    local bh, bi = bg()
    local bP = {}  
    local bx = t.registry[bw] or \\"object\\"

    
    local hintName = nil
    if _G._NextNameHint then
        hintName = _G._NextNameHint
        _G._NextNameHint = nil
    end
    
    local by = aE(aS)
    
    local hintName = nil
    if _G._NextNameHint then
        hintName = _G._NextNameHint
        _G._NextNameHint = nil
    end
    bi.__call = function(self, bz, ...)
        if by == \\"InvalidMethod\\" then
            error(\\"attempt to call a nil value (method 'InvalidMethod')\\", 2)
        end
        local bA
        if bz == bh or bz == bw or G(bz) then
            bA = {...}
        else
            bA = {bz, ...}
        end
        local aU = by:lower()
        local bB = nil
        local bC = true
        for W, aV in ipairs(aL) do
            if aU:find(aV.pattern) then
                bB = aV.prefix
                break
            end
        end
        local bD = nil
        local bE = nil
        local bF = nil
        for L, b5 in ipairs(bA) do
            if j(b5) == \\"function\\" then
                bD = b5
                break
            elseif j(b5) == \\"table\\" and not G(b5) then
                for bG, aF in D(b5) do
                    local bH = m(bG):lower()
                    if bH == \\"callback\\" and j(aF) == \\"function\\" then
                        bD = aF
                        bE = bG
                        bF = L
                        break
                    end
                end
            end
        end
        local bI = \\"value\\"
        local bt = {}
        if bD then
            if aU:match(\\"toggle\\") then
                bI = \\"enabled\\"
                bt = {true}
            elseif aU:match(\\"slider\\") then
                bI = \\"value\\"
                bt = {50}
            elseif aU:match(\\"dropdown\\") then
                bI = \\"selected\\"
                bt = {\\"Option\\"}
            elseif aU:match(\\"textbox\\") or aU:match(\\"input\\") then
                bI = \\"text\\"
                bt = {s or \\"input\\"}
            elseif aU:match(\\"keybind\\") or aU:match(\\"bind\\") then
                bI = \\"key\\"
                bt = {bj(\\"Enum.KeyCode.E\\", false)}
            elseif aU:match(\\"color\\") then
                bI = \\"color\\"
                bt = {Color3.fromRGB(255, 255, 255)}
            elseif aU:match(\\"button\\") then
                bI = \\"\\\\\\"
                bt = {}
            end
        end
        local bJ = {}
        if bD then
            bJ = br(bD, bt)
        end
        local z = bj(bB or by, false, bw)
        local _ = aW(z, bB or by, nil, by)
        local bK = {}
        for L, b5 in ipairs(bA) do
            if j(b5) == \\"table\\" and not G(b5) and L == bF then
                local b8 = {}
                for bG, aF in D(b5) do
                    local bd
                    if j(bG) == \\"string\\" and bG:match(\\"^[%a_][%w_]*$\\") then
                        bd = bG
                    else
                        bd = \\"[\\" .. aZ(bG) .. \\"]\\"
                    end
                    if bG == bE and #bJ > 0 then
                        local bL = bI ~= '\\"' and \\"function(\\" .. \\"bI\\" .. \\")\\" or \\"function()\\"
                        local bb = string.rep(\\"    \\", t.indent + 2)
                        local bM = {}
                        for W, aw in ipairs(bJ) do
                            table.insert(bM, bb .. (aw:match(\\"^%s*(.*)$\\") or aw))
                        end
                        local bc = string.rep(\\"    \\", t.indent + 1)
                        table.insert(b8, bd .. \\" = \\" .. bL .. \\"\\n\\" .. table.concat(bM, \\"\\n\\") .. \\"\\n\\" .. bc .. \\"end\\")
                    elseif bG == bE then
                        local bN = bI ~= \\"\\\\\\" and \\"function(\\" .. bI .. \\") end\\" or \\"function() end\\"
                        table.insert(b8, bd .. \\" = \\" .. bN)
                    else
                        table.insert(b8, bd .. \\" = \\" .. aZ(aF))
                    end
                end
                table.insert(
                    bK,
                    \\"{\\\\\n\\" ..
                        string.rep(\\"    \\", t.indent + 1) ..
                            table.concat(b8, \\",\\\\\n\\" .. string.rep(\\"    \\", t.indent + 1)) ..
                                \\"\\\\\n\\" .. string.rep(\\"    \\", t.indent) .. \\"}\\"
                )
            elseif j(b5) == \\"function\\" then
                if #bJ > 0 then
                    local bL = bI ~= '\\"' and \\"function(\\" .. bI .. \\")\\" or \\"function()\\"
                    local bb = string.rep(\\"    \\", t.indent + 1)
                    local bM = {}
                    for W, aw in ipairs(bJ) do
                        table.insert(bM, bb .. (aw:match(\\"^%s*(.*)$\\") or aw))
                    end
                    table.insert(
                        bK,
                        bL .. \\"\\n\\" .. table.concat(bM, \\"\\n\\") .. \\"\\n\\" .. string.rep(\\"    \\", t.indent) .. \\"end\\"
                    )
                else
                    local bN = bI ~= '\\"' and \\"function(\\" .. bI .. \\") end\\" or \\"function() end\\"
                    table.insert(bK, bN)
                end
            else
                table.insert(bK, aZ(b5))
            end
        end
        at(string.format(\\"local %s = %s:%s(%s)\\", _, bx, by, table.concat(bK, \\", \\")))
        return z
    end
    bi.__index = function(b2, b4)
        if b4 == F or b4 == \\"__proxy_id\\" then
            return rawget(b2, b4)
        end
        if bP[b4] then
            return bP[b4]
        end
        return bk(b4, bh)
    end
    bi.__tostring = function()
        return bx .. \\":\\" .. by
    end
    return bh
end
function LUNR_attach_service(x, name)
    if type(x) ~= \\"table\\" or name ~= \\"RunService\\" then return x end
    local S = LUNR_FIDELITY.Signal
    local ov = {}
    ov.Heartbeat = S(\\"Heartbeat\\")
    ov.Stepped = S(\\"Stepped\\")
    ov.RenderStepped = S(\\"RenderStepped\\")
    ov.PreRender = S(\\"PreRender\\")
    ov.PreSimulation = S(\\"PreSimulation\\")
    ov.PostSimulation = S(\\"PostSimulation\\")
    ov.IsClient = function() return true end
    ov.IsServer = function() return false end
    ov.IsRunning = function() return true end
    ov.IsStudio = function() return false end
    ov.IsEdit = function() return false end
    ov.RunState = LUNR_FIDELITY.Enum and LUNR_FIDELITY.Enum.RunState and LUNR_FIDELITY.Enum.RunState.Running
    ov.ClientGitHash = \\"5e1d3f7b0c9a\\"
    rawset(x, \\"__attach\\", ov)
    rawset(x, \\"__ro\\", { Heartbeat = true, Stepped = true, RenderStepped = true, PreRender = true, RunState = true })
    return x
end

bj = function(aQ, bO, bw)
    local bh, bi = bg()
    local aT = aE(aQ)
    rawset(bh, \\"__type\\", \\"Instance\\")
    rawset(bh, \\"__instance\\", true)
    t.property_store[bh] = {}
    
    
    if _G._NextNameHint then
        t.registry[bh] = _G._NextNameHint
        t.names_used[_G._NextNameHint] = true
        _G._NextNameHint = nil
    elseif bO then
        t.registry[bh] = aT
        t.names_used[aT] = true
    elseif bw then
        t.parent_map[bh] = bw
        rawset(bh, \\"__temp_path\\", (t.registry[bw] or \\"object\\") .. \\".\\" .. aT)
    end
    local bP = {}
    bP.GetService = function(self, bQ)
        local _w = rawget(_G, \\"workspace\\")
        if type(bQ) == \\"string\\" and bQ:lower() == \\"workspace\\" and G(_w) then
            return _w
        end
        local bR = aE(bQ)
        if bR == \\"Workspace\\" and workspace and G(workspace) then
            return workspace
        end
        if bR == \\"RunService\\" then
            local rsvc = bj(\\"RunService\\", false, bh)
            local _ = aW(rsvc, \\"RunService\\")
            at(string.format(\\"local %s = game:GetService(\\\"RunService\\\")\\", _))
            return LUNR_attach_service(rsvc, \\"RunService\\")
        end
        if bR == \\"RunService\\" and _G.__real_game then
            local real_rs = _G.__real_game:GetService(\\"RunService\\")
            if real_rs then
                local x = bj(\\"RunService\\", false, bh)
                local _ = aW(x, \\"RunService\\")
                at(string.format(\\"local %s = game:GetService(\\\"RunService\\\")\\", _))
                return real_rs
            end
        end
        if bR == \\"LogService\\" and _G.__real_game then
            local real_ls = _G.__real_game:GetService(\\"LogService\\")
            if real_ls then
                local x = bj(\\"LogService\\", false, bh)
                local _ = aW(x, \\"LogService\\")
                at(string.format(\\"local %s = game:GetService(\\\"LogService\\\")\\", _))
                return real_ls
            end
        end
        if bR == \\"Players\\" and _G.__real_game then
            local real_players = _G.__real_game:GetService(\\"Players\\")
            if real_players then
                local x = bj(\\"Players\\", false, bh)
                local _ = aW(x, \\"Players\\")
                at(string.format(\\"local %s = game:GetService(\\\"Players\\\")\\", _))
                return real_players
            end
        end
        if bR == \\"HttpService\\" and _G.__real_game then
            local real_hs = _G.__real_game:GetService(\\"HttpService\\")
            if real_hs then
                local x = bj(\\"HttpService\\", false, bh)
                local _ = aW(x, \\"HttpService\\")
                at(string.format(\\"local %s = game:GetService(\\\"HttpService\\\")\\", _))
                return real_hs
            end
        end
        if bR == \\"EncodingService\\" then
            local x = bj(\\"EncodingService\\", false, bh)
            local _ = aW(x, \\"EncodingService\\")
            local bS = t.registry[bh] or \\"game\\"
            at(string.format(\\"local %s = %s:GetService(%s)\\", _, bS, aH(bR)))
            return _encsvc
        end
        local x = bj(bR, false, bh)
        local _ = aW(x, bR)
        local bS = t.registry[bh] or \\"game\\"
        at(string.format(\\"local %s = %s:GetService(%s)\\", _, bS, aH(bR)))
        LUNR_attach_service(x, bR)
        
        
        if bR == \\"Players\\" then
            local fakeChild = {
                ClassName = \\"LocalScript\\",
                Name = \\"PlayerScriptsLoader\\",
                IsA = function(self2, cls)
                    return cls == \\"LuaSourceContainer\\" or cls == \\"LocalScript\\" or cls == \\"BaseScript\\" or cls == \\"Instance\\" or cls == \\"Object\\"
                end
            }
            local fakePS = {
                ClassName = \\"PlayerScripts\\",
                Name = \\"PlayerScripts\\",
                GetChildren = function()
                    return {fakeChild}
                end
            }
            t.property_store[x] = {
                LocalPlayer = {
                    UserId = LUNR_USERID,
                    Name = LUNR_IDENTITY, 
                    DisplayName = LUNR_IDENTITY,
                    AccountAge = 1842,
                    ClassName = \\"Player\\",
                    PlayerScripts = fakePS
                }
            }
        end
        
        return x
    end
    if aT == \\"game\\" and _G.__real_game then
        bP.GetChildren = function(self)
            return _G.__real_game:GetChildren()
        end
    end
    bP.WaitForChild = function(self, bT, bU)
        local bV = aE(bT)
        local x = bj(bV, false, bh)
        local _ = aW(x, bV)
        local bS = t.registry[bh] or \\"object\\"
        if bU then
            at(string.format(\\"local %s = %s:WaitForChild(%s, %s)\\", _, bS, aH(bV), aZ(bU)))
        else
            at(string.format(\\"local %s = %s:WaitForChild(%s)\\", _, bS, aH(bV)))
        end
        return x
    end
    bP.FindFirstChild = function(self, bT, bW)
        if type(bT) == \\"string\\" then
            local kids = rawget(self, \\"__children\\")
            if type(kids) == \\"table\\" then
                for _, c in ipairs(kids) do
                    local nm = rawget(c, \\"Name\\")
                    local ps = t.property_store[c]
                    if ps and ps.Name ~= nil then nm = ps.Name end
                    if nm == bT then return c end
                end
            end
        end
        local bV = aE(bT)
        local x = bj(bV, false, bh)
        local _ = aW(x, bV)
        local bS = t.registry[bh] or \\"object\\"
        if bW then
            at(string.format(\\"local %s = %s:FindFirstChild(%s, true)\\", _, bS, aH(bV)))
        else
            at(string.format(\\"local %s = %s:FindFirstChild(%s)\\", _, bS, aH(bV)))
        end
        return x
    end
    bP.FindFirstChildOfClass = function(self, bX)
        local bY = aE(bX)
        local x = bj(bY, false, bh)
        local _ = aW(x, bY)
        local bS = t.registry[bh] or \\"object\\"
        at(string.format(\\"local %s = %s:FindFirstChildOfClass(%s)\\", _, bS, aH(bY)))
        return x
    end
    bP.FindFirstChildWhichIsA = function(self, bX)
        local bY = aE(bX)
        local x = bj(bY, false, bh)
        local _ = aW(x, bY)
        local bS = t.registry[bh] or \\"object\\"
        at(string.format(\\"local %s = %s:FindFirstChildWhichIsA(%s)\\", _, bS, aH(bY)))
        return x
    end
    bP.FindFirstAncestor = function(self, am)
        local bZ = aE(am)
        local x = bj(bZ, false, bh)
        local _ = aW(x, bZ)
        local bS = t.registry[bh] or \\"object\\"
        at(string.format(\\"local %s = %s:FindFirstAncestor(%s)\\", _, bS, aH(bZ)))
        return x
    end
    bP.FindFirstAncestorOfClass = function(self, bX)
        local bY = aE(bX)
        local x = bj(bY, false, bh)
        local _ = aW(x, bY)
        local bS = t.registry[bh] or \\"object\\"
        at(string.format(\\"local %s = %s:FindFirstAncestorOfClass(%s)\\", _, bS, aH(bY)))
        return x
    end
    bP.FindFirstAncestorWhichIsA = function(self, bX)
        local bY = aE(bX)
        local x = bj(bY, false, bh)
        local _ = aW(x, bY)
        local bS = t.registry[bh] or \\"object\\"
        at(string.format(\\"local %s = %s:FindFirstAncestorWhichIsA(%s)\\", _, bS, aH(bY)))
        return x
    end
    if aT ~= \\"game\\" or not _G.__real_game then
    bP.GetChildren = function(self)
        local attached = rawget(self, \\"__children\\")
        if attached then
            local out = {}
            for i = 1, #attached do out[i] = attached[i] end
            return out
        end
        local bS = t.registry[bh] or \\"object\\"
        if at(string.format(\\"for _, child in %s:GetChildren() do\\", bS)) then
            t.indent = t.indent + 1
            t.pending_iterator = true
        end
        return {}
    end
    end
    bP.GetDescendants = function(self)
        local bS = t.registry[bh] or \\"object\\"
        if at(string.format(\\"for _, obj in %s:GetDescendants() do\\", bS)) then
            t.indent = t.indent + 1
            local b_ = bj(\\"obj\\", false)
            t.registry[b_] = \\"obj\\"
            t.property_store[b_] = {Name = \\"Ball\\", ClassName = \\"Part\\", Size = Vector3.new(1, 1, 1)}
            local c0 = false
            return function()
                if not c0 then
                    c0 = true
                    return 1, b_
                else
                    t.indent = t.indent - 1
                    at(\\"end\\")
                    return nil
                end
            end, nil, 0
        end
        return function() return nil end, nil, 0
    end
    bP.Clone = function(self)
        local bS = t.registry[bh] or \\"object\\"
        local x = bj((aT or \\"object\\") .. \\"Clone\\", false)
        local _ = aW(x, (aT or \\"object\\") .. \\"Clone\\")
        at(string.format(\\"local %s = %s:Clone()\\", _, bS))
        return x
    end
    bP.Destroy = function(self)
        local bS = t.registry[bh] or \\"object\\"
        rawset(self, \\"__destroyed\\", true)
        rawset(self, \\"__parent\\", nil)
        t.parent_map[bh] = nil
        rawset(self, \\"Parent\\", nil)
        at(string.format(\\"%s:Destroy()\\", bS))
    end
    bP.SetNetworkOwner = function(self, owner)
        if rawget(self, \\"Anchored\\") == true then
            error(\\"Can't set network owner of an anchored part\\", 2)
        end
        if owner ~= nil and type(owner) ~= \\"table\\" then
            error(\\"bad argument #1 to 'SetNetworkOwner' (Instance expected)\\", 2)
        end
        at(string.format(\\"%s:SetNetworkOwner(nil)\\", t.registry[self] or \\"part\\"))
    end
    bP.GetNetworkOwner = function(self)
        return nil
    end
    bP.CanSetNetworkOwnership = function(self)
        return not (rawget(self, \\"Anchored\\") == true), \\"Part is anchored\\"
    end
    bP.ClearAllChildren = function(self)
        local bS = t.registry[bh] or \\"object\\"
        at(string.format(\\"%s:ClearAllChildren()\\", bS))
    end
    bP.Connect = function(self, bs)
        local bS = t.registry[bh] or \\"signal\\"
        local c1 = bj(\\"connection\\", false)
        local c2 = aW(c1, \\"conn\\")
        local c3 = bS:match(\\"%.([^%.]+)$\\") or bS
        local c4 = {\\"...\\"}
        if c3:match(\\"InputBegan\\") or c3:match(\\"InputEnded\\") or c3:match(\\"InputChanged\\") then
            c4 = {\\"input\\", \\"gameProcessed\\"}
        elseif c3:match(\\"CharacterAdded\\") or c3:match(\\"CharacterRemoving\\") then
            c4 = {\\"character\\"}
        elseif c3:match(\\"PlayerAdded\\") or c3:match(\\"PlayerRemoving\\") then
            c4 = {\\"player\\"}
        elseif c3:match(\\"Touched\\") then
            c4 = {\\"hit\\"}
        elseif c3:match(\\"Heartbeat\\") or c3:match(\\"RenderStepped\\") then
            c4 = {\\"deltaTime\\"}
        elseif c3:match(\\"Stepped\\") then
            c4 = {\\"time\\", \\"deltaTime\\"}
        elseif c3:match(\\"Changed\\") then
            c4 = {\\"property\\"}
        elseif c3:match(\\"ChildAdded\\") or c3:match(\\"ChildRemoved\\") then
            c4 = {\\"child\\"}
        elseif c3:match(\\"DescendantAdded\\") or c3:match(\\"DescendantRemoving\\") then
            c4 = {\\"descendant\\"}
        elseif c3:match(\\"Died\\") or c3:match(\\"MouseButton\\") or c3:match(\\"Activated\\") then
            c4 = {}
        elseif c3:match(\\"MouseButton1Down\\") or c3:match(\\"MouseButton2Down\\") then
            c4 = {}
        elseif c3:match(\\"FocusLost\\") then
            c4 = {\\"enterPressed\\", \\"inputObject\\"}
        end
        if at(string.format(\\"local %s = %s:Connect(function(%s)\\", c2, bS, table.concat(c4, \\", \\"))) then
            t.indent = t.indent + 1
            if j(bs) == \\"function\\" then
                local function c_dummy(name)
                    if name == \\"player\\" then
                        return (game and game.Players and game.Players.LocalPlayer) or nil
                    elseif name == \\"character\\" then
                        return bj(\\"character\\", false)
                    elseif name == \\"hit\\" then
                        return bj(\\"hit\\", false)
                    elseif name == \\"property\\" then
                        return \\"Name\\"
                    elseif name == \\"deltaTime\\" then
                        return 0.016
                    elseif name == \\"time\\" then
                        return 0
                    elseif name == \\"enterPressed\\" then
                        return false
                    elseif name == \\"gameProcessed\\" then
                        return false
                    elseif name == \\"input\\" or name == \\"inputObject\\" then
                        return {KeyCode = {Name = \\"Space\\"}, UserInputType = {Name = \\"Keyboard\\"}}
                    end
                    return nil
                end
                local c_args = {}
                for _, c_name in ipairs(c4) do
                    if c_name ~= \\"...\\" then
                        table.insert(c_args, c_dummy(c_name))
                    end
                end
                xpcall(
                    function()
                        bs(table.unpack(c_args))
                    end,
                    function()
                    end
                )
            end
            while t.pending_iterator do
                t.indent = t.indent - 1
                at(\\"end\\")
                t.pending_iterator = false
            end
            t.indent = t.indent - 1
            at(\\"end)\\")
        end
        return c1
    end
    bP.Once = function(self, bs)
        -- RenderStepped resolves on the render phase, not inline at registration.
        -- Queueing it preserves callback execution while keeping frame ordering.
        if aT and aT:match(\\"RenderStepped\\") then
            if j(bs) == \\"function\\" then
                _G.__lunr_renderstep_pending = _G.__lunr_renderstep_pending or {}
                table.insert(_G.__lunr_renderstep_pending, bs)
            end
            return bj(\\"connection\\", false)
        end
        local bS = t.registry[bh] or \\"signal\\"
        local c1 = bj(\\"connection\\", false)
        local c2 = aW(c1, \\"conn\\")
        if at(string.format(\\"local %s = %s:Once(function(...)\\", c2, bS)) then
            t.indent = t.indent + 1
            if j(bs) == \\"function\\" then
                xpcall(
                    function()
                        bs(nil)
                    end,
                    function()
                    end
                )
            end
            t.indent = t.indent - 1
            at(\\"end)\\")
        end
        return c1
    end
    bP.Wait = function(self)
        local bS = t.registry[bh] or \\"signal\\"
        local z = bj(\\"waitResult\\", false)
        local _ = aW(z, \\"waitResult\\")
        at(string.format(\\"local %s = %s:Wait()\\", _, bS))
        return z
    end
    bP.Disconnect = function(self)
        local bS = t.registry[bh] or \\"connection\\"
        at(string.format(\\"%s:Disconnect()\\", bS))
    end
    bP.FireServer = function(self, ...)
        local bS = t.registry[bh] or \\"remote\\"
        local bA = {...}
        local c5 = {}
        for W, b5 in ipairs(bA) do
            table.insert(c5, aZ(b5))
        end
        at(string.format(\\"%s:FireServer(%s)\\", bS, table.concat(c5, \\", \\")))
        table.insert(t.call_graph, {type = \\"RemoteEvent\\", name = bS, args = bA})
    end
    bP.InvokeServer = function(self, ...)
        local bS = t.registry[bh] or \\"remote\\"
        local bA = {...}
        local c5 = {}
        for W, b5 in ipairs(bA) do
            table.insert(c5, aZ(b5))
        end
        local z = bj(\\"invokeResult\\", false)
        local _ = aW(z, \\"result\\")
        at(string.format(\\"local %s = %s:InvokeServer(%s)\\", _, bS, table.concat(c5, \\", \\")))
        table.insert(t.call_graph, {type = \\"RemoteFunction\\", name = bS, args = bA})
        return z
    end
    bP.Create = function(self, x, c6, c7)
        local bS = t.registry[bh] or \\"TweenService\\"
        local c8 = bj(\\"tween\\", false)
        local _ = aW(c8, \\"tween\\")
        at(string.format(\\"local %s = %s:Create(%s, %s, %s)\\", _, bS, aZ(x), aZ(c6), aZ(c7)))
        at(string.format(\\"local %s = %s\\", c8, _))
        return c8
    end
    bP.Play = function(self)
        local bS = t.registry[bh] or c8
        at(string.format(\\"%s:Play()\\", bS))
    end
    bP.Pause = function(self)
        local bS = t.registry[bh] or c8
        at(string.format(\\"%s:Pause()\\", bS))
    end
    bP.Cancel = function(self)
        local bS = t.registry[bh] or c8
        at(string.format(\\"%s:Cancel()\\", bS))
    end
    bP.Stop = function(self)
        local bS = t.registry[bh] or c8
        at(string.format(\\"%s:Stop()\\", bS))
    end
    bP.Raycast = function(self, c9, ca, cb)
        local bS = t.registry[bh] or \\"workspace\\"
        local z = bj(\\"raycastResult\\", false)
        local _ = aW(z, \\"rayResult\\")
        if cb then
            at(string.format(\\"local %s = %s:Raycast(%s, %s, %s)\\", _, bS, aZ(c9), aZ(ca), aZ(cb)))
        else
            at(string.format(\\"local %s = %s:Raycast(%s, %s)\\", _, bS, aZ(c9), aZ(ca)))
        end
        return z
    end
    bP.GetMouse = function(self)
        local bS = t.registry[bh] or \\"player\\"
        local cc = bj(\\"mouse\\", false)
        local _ = aW(cc, \\"mouse\\")
        at(string.format(\\"local %s = %s:GetMouse()\\", _, bS))
        return cc
    end
    bP.Kick = function(self, cd)
        local bS = t.registry[bh] or \\"player\\"
        if cd then
            at(string.format(\\"%s:Kick(%s)\\", bS, aZ(cd)))
        else
            at(string.format(\\"%s:Kick()\\", bS))
        end
    end
    bP.GetPropertyChangedSignal = function(self, ce)
        local cf = aE(ce)
        local bS = t.registry[bh] or \\"instance\\"
        local cg = bj(cf .. \\"Changed\\", false)
        t.registry[cg] = bS .. \\":GetPropertyChangedSignal(\\" .. aH(cf) .. \\")\\"
        return cg
    end
    bP.IsA = function(self, bX)
        local className = aE(bX)
        local result = self.ClassName == className
        if not result and LUNR_is_a then result = LUNR_is_a(self.ClassName, className) end
        at(string.format(\\"local %s = %s:IsA(%s) -- %s\\", t.registry[self] or \\"object\\", t.registry[self] or \\"object\\", aH(className), tostring(result)))
        return result
    end
    bP.IsDescendantOf = function(self, ch)
        return true
    end
    bP.IsAncestorOf = function(self, ci)
        return true
    end
    bP.GetAttribute = function(self, cj)
        return nil
    end
    bP.SetAttribute = function(self, cj, bm)
        local bS = t.registry[bh] or \\"instance\\"
        at(string.format(\\"%s:SetAttribute(%s, %s)\\", bS, aH(cj), aZ(bm)))
    end
    bP.GetAttributes = function(self)
        return {}
    end
    bP.GetPlayers = function(self)
        return {}
    end
    bP.GetPlayerFromCharacter = function(self, ck)
        local bS = t.registry[bh] or \\"Players\\"
        local cl = bj(\\"player\\", false)
        local _ = aW(cl, \\"player\\")
        at(string.format(\\"local %s = %s:GetPlayerFromCharacter(%s)\\", _, bS, aZ(ck)))
        return cl
    end
    bP.GetPlayerByUserId = function(self, cm)
        local bS = t.registry[bh] or \\"Players\\"
        local cl = bj(\\"player\\", false)
        local _ = aW(cl, \\"player\\")
        at(string.format(\\"local %s = %s:GetPlayerByUserId(%s)\\", _, bS, aZ(cm)))
        return cl
    end
    bP.SetCore = function(self, am, bm)
        local bS = t.registry[bh] or \\"StarterGui\\"
        at(string.format(\\"%s:SetCore(%s, %s)\\", bS, aH(am), aZ(bm)))
    end
    bP.GetCore = function(self, am)
        return nil
    end
    bP.SetCoreGuiEnabled = function(self, cn, co)
        local bS = t.registry[bh] or \\"StarterGui\\"
        at(string.format(\\"%s:SetCoreGuiEnabled(%s, %s)\\", bS, aZ(cn), aZ(co)))
    end
    bP.BindToRenderStep = function(self, am, cp, bs)
        local bS = t.registry[bh] or \\"RunService\\"
        at(string.format(\\"%s:BindToRenderStep(%s, %s, function(deltaTime)\\", bS, aH(am), aZ(cp)))
        t.indent = t.indent + 1
        if j(bs) == \\"function\\" then
            xpcall(
                function()
                    bs(0.016)
                end,
                function()
                end
            )
        end
        t.indent = t.indent - 1
        at(\\"end)\\")
    end
    bP.UnbindFromRenderStep = function(self, am)
        local bS = t.registry[bh] or \\"RunService\\"
        at(string.format(\\"%s:UnbindFromRenderStep(%s)\\", bS, aH(am)))
    end
    bP.GetFullName = function(self)
        return t.registry[bh] or \\"Instance\\"
    end
    bP.GetDebugId = function(self)
        return \\"DEBUG_\\" .. (H(bh) or \\"0\\")
    end
    bP.MoveTo = function(self, cq, cr)
        local bS = t.registry[bh] or \\"humanoid\\"
        if cr then
            at(string.format(\\"%s:MoveTo(%s, %s)\\", bS, aZ(cq), aZ(cr)))
        else
            at(string.format(\\"%s:MoveTo(%s)\\", bS, aZ(cq)))
        end
    end
    bP.Move = function(self, ca, cs)
        local bS = t.registry[bh] or \\"humanoid\\"
        at(string.format(\\"%s:Move(%s, %s)\\", bS, aZ(ca), aZ(cs or false)))
    end
    bP.EquipTool = function(self, ct)
        local bS = t.registry[bh] or \\"humanoid\\"
        at(string.format(\\"%s:EquipTool(%s)\\", bS, aZ(ct)))
    end
    bP.UnequipTools = function(self)
        local bS = t.registry[bh] or \\"humanoid\\"
        at(string.format(\\"%s:UnequipTools()\\", bS))
    end
    bP.TakeDamage = function(self, cu)
        local bS = t.registry[bh] or \\"humanoid\\"
        at(string.format(\\"%s:TakeDamage(%s)\\", bS, aZ(cu)))
    end
    bP.ChangeState = function(self, cv)
        local bS = t.registry[bh] or \\"humanoid\\"
        at(string.format(\\"%s:ChangeState(%s)\\", bS, aZ(cv)))
    end
    bP.GetState = function(self)
        return bj(\\"Enum.HumanoidStateType.Running\\", false)
    end
    bP.SetPrimaryPartCFrame = function(self, cw)
        local bS = t.registry[bh] or \\"model\\"
        at(string.format(\\"%s:SetPrimaryPartCFrame(%s)\\", bS, aZ(cw)))
    end
    bP.GetPrimaryPartCFrame = function(self)
        return CFrame.new(0, 0, 0)
    end
    bP.PivotTo = function(self, cw)
        local bS = t.registry[bh] or \\"model\\"
        at(string.format(\\"%s:PivotTo(%s)\\", bS, aZ(cw)))
    end
    bP.GetPivot = function(self)
        return CFrame.new(0, 0, 0)
    end
    bP.GetBoundingBox = function(self)
        return CFrame.new(0, 0, 0), Vector3.new(1, 1, 1)
    end
    bP.GetExtentsSize = function(self)
        return Vector3.new(1, 1, 1)
    end
    bP.TranslateBy = function(self, cx)
        local bS = t.registry[bh] or \\"model\\"
        at(string.format(\\"%s:TranslateBy(%s)\\", bS, aZ(cx)))
    end
    bP.LoadAnimation = function(self, cy)
        local bS = t.registry[bh] or \\"animator\\"
        local cz = bj(\\"animTrack\\", false)
        local _ = aW(cz, \\"animTrack\\")
        at(string.format(\\"local %s = %s:LoadAnimation(%s)\\", _, bS, aZ(cy)))
        return cz
    end
    bP.GetPlayingAnimationTracks = function(self)
        return {}
    end
    bP.AdjustSpeed = function(self, cA)
        local bS = t.registry[bh] or \\"animTrack\\"
        at(string.format(\\"%s:AdjustSpeed(%s)\\", bS, aZ(cA)))
    end
    bP.AdjustWeight = function(self, cB, cC)
        local bS = t.registry[bh] or \\"animTrack\\"
        if cC then
            at(string.format(\\"%s:AdjustWeight(%s, %s)\\", bS, aZ(cB), aZ(cC)))
        else
            at(string.format(\\"%s:AdjustWeight(%s)\\", bS, aZ(cB)))
        end
    end
    bP.Teleport = function(self, cD, cl, cE, cF)
        local bS = t.registry[bh] or \\"TeleportService\\"
        at(
            string.format(
                \\"%s:Teleport(%s, %s%s%s)\\",
                bS,
                aZ(cD),
                aZ(cl),
                cE and \\", \\" .. aZ(cE) or '\\"',
                cF and \\", \\" .. aZ(cF) or '\\"'
            )
        )
    end
    bP.TeleportToPlaceInstance = function(self, cD, cG, cl)
        local bS = t.registry[bh] or \\"TeleportService\\"
        at(string.format(\\"%s:TeleportToPlaceInstance(%s, %s, %s)\\", bS, aZ(cD), aZ(cG), aZ(cl)))
    end
    bP.PlayLocalSound = function(self, cH)
        local bS = t.registry[bh] or \\"SoundService\\"
        at(string.format(\\"%s:PlayLocalSound(%s)\\", bS, aZ(cH)))
    end
    bP.GetAsync = function(self, cI)
        if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(cI) then
            return LUNR_FIDELITY.fake_ip_body(cI)
        end
        return \\"{}\\"
    end
    bP.PostAsync = function(self, cI, cJ)
        if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(cI) then
            return LUNR_FIDELITY.fake_ip_body(cI)
        end
        return \\"{}\\"
    end
    bP.JSONEncode = function(self, cJ)
        at(string.format(\\"HttpService:JSONEncode(%s)\\", aZ(cJ)))
        return aE(cJ)
    end
    bP.JSONDecode = function(self, O)
        local function do_decode()
            if type(O) == \\"string\\" then
                if _G.__real_game then
                    local real_hs = _G.__real_game:GetService(\\"HttpService\\")
                    if real_hs and real_hs.JSONDecode then
                        local ok, parsed = pcall(real_hs.JSONDecode, real_hs, O)
                        if ok and type(parsed) == \\"table\\" then
                            if not parsed[6] then parsed[6] = {} end
                            parsed[6][2] = nil
                            return parsed
                        end
                    end
                end
                if O:match(\\"^%s*%[\\") then
                    return {nil, nil, nil, nil, nil, {nil, nil}, nil, {}}
                end
            end
            return aE(O)
        end
        local ok, result = pcall(do_decode)
        if ok then
            pcall(at, string.format(\\"HttpService:JSONDecode(%s)\\", type(O) == \\"string\\" and (\\"\\\"...\\\"\\") or aZ(O)))
            return result
        end
        pcall(at, \\"HttpService:JSONDecode(...)\\")
        return {nil, nil, nil, nil, nil, {nil, nil}, nil, {}}
    end
    bP.GenerateGUID = function(self, cK)
        return \\"00000000-0000-0000-0000-000000000000\\"
    end
    bP.HttpGet = function(self, cI)
        local cL = aE(cI)
        if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(cL) then
            return LUNR_FIDELITY.fake_ip_body(cL)
        end
        table.insert(t.string_refs, {value = cL, hint = \\"HTTP URL\\"})
        t.last_http_url = cL
        
        
        local url_lower = cL:lower()
        local patterns = {
            {pattern = \\"rayfield\\",    name = \\"Rayfield\\"},
            {pattern = \\"windui\\",      name = \\"WindUI\\"},
            {pattern = \\"fluent\\",      name = \\"Fluent\\"},
            {pattern = \\"tora-library\\", name = \\"Tora_Library\\"},
            {pattern = \\"orion\\",       name = \\"OrionLib\\"},
            {pattern = \\"kavo\\",        name = \\"Kavo\\"},
            {pattern = \\"venyx\\",       name = \\"Venyx\\"},
            {pattern = \\"sirius\\",      name = \\"Sirius\\"},
            {pattern = \\"linoria\\",     name = \\"Linoria\\"},
            {pattern = \\"wally\\",       name = \\"Wally\\"},
            {pattern = \\"dex\\",         name = \\"Dex\\"},
            {pattern = \\"infinite\\",    name = \\"InfiniteYield\\"},
            {pattern = \\"hydroxide\\",   name = \\"Hydroxide\\"},
            {pattern = \\"simplespy\\",   name = \\"SimpleSpy\\"},
            {pattern = \\"remotespy\\",   name = \\"RemoteSpy\\"},
        }
        
        local library_name = nil
        for _, pattern in ipairs(patterns) do
            if url_lower:find(pattern.pattern) then
                library_name = pattern.name
                break
            end
        end
        
        if library_name then
            at(string.format('local %s = loadstring(game:HttpGet(\\"%s\\"))()', library_name, cL))
        else
            t.library_counter = t.library_counter + 1
            local library_var_name = \\"Library\\" .. (t.library_counter > 1 and t.library_counter - 1 or \\"\\")
            at(string.format('local %s = loadstring(game:HttpGet(\\"%s\\"))()', library_var_name, cL))
        end
        
        local stub = \\"return { CreateWindow = function(self, ...) return {} end, Create = function(self, ...) return {} end }\\"
        if library_name or url_lower:match(\\"library\\") or url_lower:match(\\"tora\\") or url_lower:match(\\"raw%.githubusercontent\\") then
            return stub
        end
        return cL
    end
    bP.HttpPost = function(self, cI, cJ, cM)
        local cL = aE(cI)
        table.insert(t.string_refs, {value = cL, hint = \\"HTTP POST URL\\"})
        local x = bj(\\"HttpResponse\\", false)
        local _ = aW(x, \\"httpResponse\\")
        local bS = t.registry[bh] or \\"HttpService\\"
        at(string.format(\\"local %s = %s:HttpPost(%s, %s, %s)\\", _, bS, aZ(cI), aZ(cJ), aZ(cM)))
        t.property_store[x] = {Body = \\"{}\\", StatusCode = 200, Success = true}
        return x
    end
    bP.AddItem = function(self, cN, cO)
        local bS = t.registry[bh] or \\"Debris\\"
        at(string.format(\\"%s:AddItem(%s, %s)\\", bS, aZ(cN), aZ(cO or 10)))
    end
    bi.__index = function(b2, b4)
        if b4 == F or b4 == \\"__proxy_id\\" then
            return rawget(b2, b4)
        end
        if b4 == \\"PlaceId\\" or b4 == \\"GameId\\" or b4 == \\"placeId\\" or b4 == \\"gameId\\" then
            return u
        end
        if b4 == \\"HttpGet\\" then
            return function(self, url)
                
                if url == nil then
                    url = tostring(self)
                    self = game
                end
                if type(url) ~= \\"string\\" then
                    return \\"\\"
                end
                t.last_http_url = url
                local url_lower = url:lower()
                local patterns = {
                    {pattern = \\"rayfield\\",    name = \\"Rayfield\\"},
                    {pattern = \\"windui\\",      name = \\"WindUI\\"},
                    {pattern = \\"fluent\\",      name = \\"Fluent\\"},
                    {pattern = \\"tora-library\\", name = \\"Tora_Library\\"},
                    {pattern = \\"orion\\",       name = \\"OrionLib\\"},
                    {pattern = \\"kavo\\",        name = \\"Kavo\\"},
                    {pattern = \\"venyx\\",       name = \\"Venyx\\"},
                    {pattern = \\"sirius\\",      name = \\"Sirius\\"},
                    {pattern = \\"linoria\\",     name = \\"Linoria\\"},
                    {pattern = \\"wally\\",       name = \\"Wally\\"},
                    {pattern = \\"dex\\",         name = \\"Dex\\"},
                    {pattern = \\"infinite\\",    name = \\"InfiniteYield\\"},
                    {pattern = \\"hydroxide\\",   name = \\"Hydroxide\\"},
                    {pattern = \\"simplespy\\",   name = \\"SimpleSpy\\"},
                    {pattern = \\"remotespy\\",   name = \\"RemoteSpy\\"},
                }
                local library_name = nil
                for _, entry in ipairs(patterns) do
                    if url_lower:find(entry.pattern, 1, true) then
                        library_name = entry.name
                        break
                    end
                end
                local varname
                if library_name then
                    varname = library_name
                else
                    t.library_counter = (t.library_counter or 0) + 1
                    varname = (t.library_counter > 1) and (\\"Library\\" .. (t.library_counter - 1)) or \\"Library\\"
                end
                at(string.format('local %s = loadstring(game:HttpGet(\\"%s\\"))()', varname, url))
                local stub = \\"return { CreateWindow = function(self, ...) return {} end, Create = function(self, ...) return {} end }\\"
                if library_name or url_lower:match(\\"library\\") or url_lower:match(\\"tora\\") or url_lower:match(\\"raw%.githubusercontent\\") then
                    return stub
                end
                return \\"\\"
            end
        end
        local bS = t.registry[bh] or aT or \\"object\\"
        local cP = aE(b4)

        if b4 == \\"ClassName\\" then
            if aT == \\"game\\" or aT == \\"DataModel\\" then
                return \\"DataModel\\"
            end
            if aT == \\"workspace\\" or aT == \\"Workspace\\" then
                return \\"Workspace\\"
            end
            if aT == \\"RunService\\" then
                return \\"RunService\\"
            end
        end
        if b4 == \\"Parent\\" and (aT == \\"workspace\\" or aT == \\"Workspace\\") then
            return game
        end
        if aT == \\"RunService\\" then
            if b4 == \\"IsStudio\\" then
                return function() return false end
            end
            if b4 == \\"IsServer\\" then
                return function() return false end
            end
            if b4 == \\"IsClient\\" then
                return function() return true end
            end
        end
        
        
        if b4 == \\"LocalPlayer\\" then
            local cT = bj(\\"LocalPlayer\\", false, bh)
            local _ = aW(cT, \\"LocalPlayer\\")
            at(string.format(\\"local %s = %s.LocalPlayer\\", _, bS))
            
            t.property_store[cT] = {
                UserId = LUNR_USERID,
                Name = LUNR_IDENTITY,
                DisplayName = LUNR_IDENTITY,
                AccountAge = 1842,
                ClassName = \\"Player\\"
            }
            return cT
        end
        
        if b4 == \\"Parent\\" and rawget(b2, \\"__game_guard\\") then return nil end
        if b4 == \\"IsLoaded\\" then return true end
        local ov = rawget(b2, \\"__attach\\")
        if type(ov) == \\"table\\" and ov[b4] ~= nil then return ov[b4] end
        if t.property_store[bh] and t.property_store[bh][b4] ~= nil then
            local value = t.property_store[bh][b4]
            
            if b4 == \\"UserId\\" and (t.property_store[bh].UserId ~= nil) then
                return 1
            end
            if b4 == \\"Name\\" and (t.property_store[bh].Name ~= nil) then
                return value
            end
            if b4 == \\"DisplayName\\" and (t.property_store[bh].DisplayName ~= nil) then
                return \\"Lunr\\"
            end
            if b4 == \\"AccountAge\\" and (t.property_store[bh].AccountAge ~= nil) then
                return 69143
            end
            if b4 == \\"ClassName\\" and (t.property_store[bh].ClassName ~= nil) then
                return \\"Player\\"
            end
            
            if type(value) == \\"table\\" and b4 ~= \\"Parent\\" and b4 ~= \\"ClassName\\" then
                
                local obj = bj(b4, false, bh)
                local _ = aW(obj, b4)
                
                t.property_store[obj] = value
                
                
                if b4 == \\"LocalPlayer\\" then
                    
                    local original_store = t.property_store[obj]
                    t.property_store[obj] = {
                        UserId = LUNR_USERID,
                        Name = LUNR_IDENTITY,
                        DisplayName = LUNR_IDENTITY, 
                        AccountAge = 1842,
                        ClassName = \\"Player\\"
                    }
                end
                
                return obj
            end
            return value
        end
        
        
        if b4 == \\"UserId\\" and (bS == \\"LocalPlayer\\" or (t.property_store[bh] and t.property_store[bh].UserId ~= nil)) then
            return 1
        end
        if b4 == \\"Name\\" and (bS == \\"LocalPlayer\\" or (t.property_store[bh] and t.property_store[bh].Name ~= nil)) then
            return \\"Lunr\\"
        end
        if b4 == \\"DisplayName\\" and (bS == \\"LocalPlayer\\" or (t.property_store[bh] and t.property_store[bh].DisplayName ~= nil)) then
            return \\"Lunr\\"
        end
        if b4 == \\"AccountAge\\" and (bS == \\"LocalPlayer\\" or (t.property_store[bh] and t.property_store[bh].AccountAge ~= nil)) then
            return 69143
        end
        if b4 == \\"ClassName\\" and (bS == \\"LocalPlayer\\" or (t.property_store[bh] and t.property_store[bh].ClassName ~= nil)) then
            return \\"Player\\"
        end
        if bP[cP] then
            local cQ, cR = bg()
            t.registry[cQ] = bS .. \\".\\" .. cP
            cR.__call = function(W, ...)
                local bA = {...}
                if bA[1] == bh or G(bA[1]) and bA[1] ~= cQ then
                    table.remove(bA, 1)
                end
                return bP[cP](bh, table.unpack(bA))
            end
            cR.__index = function(W, cS)
                if cS == F or cS == \\"__proxy_id\\" then
                    return rawget(cQ, cS)
                end
                return bj(cS, false, cQ)
            end
            cR.__tostring = function()
                return bS .. \\":\\" .. cP
            end
            return cQ
        end
        if bS == \\"fenv\\" or bS == \\"getgenv\\" or bS == \\"ENV\\" or bS == \\"env\\" or bS == \\"E\\" or bS == \\"e\\" or bS == \\"L\\" or bS == \\"l\\" or bS == \\"F\\" or bS == \\"f\\" then
            if b4 == \\"game\\" then
                return game
            end
            if b4 == \\"workspace\\" then
                return workspace
            end
            if b4 == \\"script\\" then
                return script
            end
            if b4 == \\"Enum\\" then
                return Enum
            end
            if _G[b4] ~= nil then
                return _G[b4]
            end
            return nil
        end
        if b4 == \\"LocalPlayer\\" then
            local cT = bj(\\"LocalPlayer\\", false, bh)
            local _ = aW(cT, \\"LocalPlayer\\")
            at(string.format(\\"local %s = %s.LocalPlayer\\", _, bS))
            
            t.property_store[cT] = {
                UserId = LUNR_USERID,
                Name = LUNR_IDENTITY,
                DisplayName = LUNR_IDENTITY,
                AccountAge = 1842,
                ClassName = \\"Player\\"
            }
            return cT
        end
        if b4 == \\"Parent\\" then
            return rawget(bh, \\"__parent\\") or t.parent_map[bh]
        end
        if b4 == \\"Name\\" then
            return aT or \\"Object\\"
        end
        if b4 == \\"ClassName\\" then
            return aT or \\"Instance\\"
        end
        if bS == \\"fenv\\" or bS == \\"getgenv\\" or bS == \\"ENV\\" or bS == \\"env\\" or bS == \\"E\\" or bS == \\"e\\" or bS == \\"L\\" or bS == \\"l\\" or bS == \\"F\\" or bS == \\"f\\" then
            if b4 == \\"game\\" then
                return game
            end
            if b4 == \\"workspace\\" then
                return workspace
            end
            if b4 == \\"script\\" then
                return script
            end
            if b4 == \\"Enum\\" then
                return Enum
            end
            if _G[b4] ~= nil then
                return _G[b4]
            end
            return nil
        end
        if b4 == \\"PlayerGui\\" then
            return bj(\\"PlayerGui\\", false, bh)
        end
        if b4 == \\"Backpack\\" then
            return bj(\\"Backpack\\", false, bh)
        end
        if b4 == \\"PlayerScripts\\" then
            local cS = bj(\\"PlayerScripts\\", false, bh)
            local lc = {
                ClassName = \\"LocalScript\\",
                Name = \\"PlayerScriptsLoader\\",
                IsA = function(self2, cls)
                    return cls == \\"LuaSourceContainer\\" or cls == \\"LocalScript\\" or cls == \\"BaseScript\\" or cls == \\"Instance\\" or cls == \\"Object\\"
                end
            }
            rawset(cS, \\"__children\\", {lc})
            return cS
        end
        if b4 == \\"UserId\\" then
            return 1
        end
        if b4 == \\"DisplayName\\" then
            return \\"Lunr\\"
        end
        if b4 == \\"Name\\" then
            return \\"Lunr\\"
        end
        if b4 == \\"AccountAge\\" then
            return 69143
        end
        if b4 == \\"Team\\" then
            return bj(\\"Team\\", false, bh)
        end
        if b4 == \\"TeamColor\\" then
            return BrickColor.new(\\"White\\")
        end
        if b4 == \\"Character\\" then
            return bj(\\"Character\\", false, bh)
        end
        if b4 == \\"Humanoid\\" then
            local cU = bj(\\"Humanoid\\", false, bh)
            t.property_store[cU] = {Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2}
            return cU
        end
        if b4 == \\"HumanoidRootPart\\" or b4 == \\"PrimaryPart\\" or b4 == \\"RootPart\\" then
            local cV = bj(\\"HumanoidRootPart\\", false, bh)
            t.property_store[cV] = {Position = Vector3.new(0, 5, 0), CFrame = CFrame.new(0, 5, 0)}
            return cV
        end
        local cW = {
            \\"Head\\",
            \\"Torso\\",
            \\"UpperTorso\\",
            \\"LowerTorso\\",
            \\"RightArm\\",
            \\"LeftArm\\",
            \\"RightLeg\\",
            \\"LeftLeg\\",
            \\"RightHand\\",
            \\"LeftHand\\",
            \\"RightFoot\\",
            \\"LeftFoot\\"
        }
        for W, cr in ipairs(cW) do
            if b4 == cr then
                return bj(b4, false, bh)
            end
        end
        if b4 == \\"Animator\\" then
            return bj(\\"Animator\\", false, bh)
        end
        if b4 == \\"CurrentCamera\\" or b4 == \\"Camera\\" then
            local cX = bj(\\"Camera\\", false, bh)
            t.property_store[cX] = {
                CFrame = CFrame.new(0, 10, 0),
                FieldOfView = 70,
                ViewportSize = Vector2.new(1920, 1080)
            }
            return cX
        end
        if b4 == \\"UIGridLayout\\" then
            local cY = bj(\\"UIGridLayout\\", false, bh)
            t.property_store[cY] = {
                SortOrder = 0,
                CellPadding = UDim2.new(0, 0, 0, 0),
                CellSize = UDim2.new(0, 100, 0, 100),
                StartCorner = 0,
                FillDirection = 0,
                FillDirectionMaxCells = 0
            }
            return cY
        end
        if b4 == \\"CameraType\\" then
            return bj(\\"Enum.CameraType.Custom\\", false)
        end
        if b4 == \\"CameraSubject\\" then
            return bj(\\"Humanoid\\", false, bh)
        end
        local cY = {
            Health = 100,
            MaxHealth = 100,
            WalkSpeed = 16,
            JumpPower = 50,
            JumpHeight = 7.2,
            HipHeight = 2,
            Transparency = 0,
            Mass = 1,
            Value = 0,
            TimePosition = 0,
            TimeLength = 1,
            Volume = 0.5,
            PlaybackSpeed = 1,
            Brightness = 1,
            Range = 8,
            Angle = 90,
            FieldOfView = 70,
            Size = 1,
            Thickness = 1,
            ZIndex = 1,
            LayoutOrder = 0
        }
        if cY[b4] then
            return bl(cY[b4])
        end
        local cZ = {
            Visible = true,
            Enabled = true,
            Anchored = false,
            CanCollide = true,
            Locked = false,
            Active = true,
            Draggable = false,
            Modal = false,
            Playing = false,
            Looped = false,
            IsPlaying = false,
            AutoPlay = false,
            Archivable = true,
            ClipsDescendants = false,
            RichText = false,
            TextWrapped = false,
            TextScaled = false,
            PlatformStand = false,
            AutoRotate = true,
            Sit = false
        }
        if cZ[b4] ~= nil then
            return cZ[b4]
        end
        if b4 == \\"AbsoluteSize\\" or b4 == \\"ViewportSize\\" then
            return Vector2.new(1920, 1080)
        end
        if b4 == \\"AbsolutePosition\\" then
            return Vector2.new(0, 0)
        end
        if b4 == \\"Position\\" then
            if aT and (aT:match(\\"Part\\") or aT:match(\\"Model\\") or aT:match(\\"Character\\") or aT:match(\\"Root\\")) then
                return Vector3.new(0, 5, 0)
            end
            return UDim2.new(0, 0, 0, 0)
        end
        if b4 == \\"Size\\" then
            if aT and aT:match(\\"Part\\") then
                return Vector3.new(4, 1, 2)
            end
            return UDim2.new(1, 0, 1, 0)
        end
        if b4 == \\"CFrame\\" then
            return CFrame.new(0, 5, 0)
        end
        if b4 == \\"Velocity\\" or b4 == \\"AssemblyLinearVelocity\\" then
            return Vector3.new(0, 0, 0)
        end
        if b4 == \\"RotVelocity\\" or b4 == \\"AssemblyAngulunrVelocity\\" then
            return Vector3.new(0, 0, 0)
        end
        if b4 == \\"Orientation\\" or b4 == \\"Rotation\\" then
            return Vector3.new(0, 0, 0)
        end
        if b4 == \\"LookVector\\" then
            return Vector3.new(0, 0, -1)
        end
        if b4 == \\"RightVector\\" then
            return Vector3.new(1, 0, 0)
        end
        if b4 == \\"UpVector\\" then
            return Vector3.new(0, 1, 0)
        end
        if
            b4 == \\"Color\\" or b4 == \\"Color3\\" or b4 == \\"BackgroundColor3\\" or b4 == \\"BorderColor3\\" or b4 == \\"TextColor3\\" or
                b4 == \\"PlaceholderColor3\\" or
                b4 == \\"ImageColor3\\"
         then
            return Color3.new(1, 1, 1)
        end
        if b4 == \\"BrickColor\\" then
            return BrickColor.new(\\"Medium stone grey\\")
        end
        if b4 == \\"Material\\" then
            return bj(\\"Enum.Material.Plastic\\", false)
        end
        if b4 == \\"Hit\\" then
            return CFrame.new(0, 0, -10)
        end
        if b4 == \\"Origin\\" then
            return CFrame.new(0, 5, 0)
        end
        if b4 == \\"Target\\" then
            return bj(\\"Target\\", false, bh)
        end
        if b4 == \\"X\\" or b4 == \\"Y\\" then
            return 0
        end
        if b4 == \\"UnitRay\\" then
            return Ray.new(Vector3.new(0, 5, 0), Vector3.new(0, 0, -1))
        end
        if b4 == \\"ViewSizeX\\" then
            return 1920
        end
        if b4 == \\"ViewSizeY\\" then
            return 1080
        end
        if b4 == \\"Text\\" or b4 == \\"PlaceholderText\\" or b4 == \\"ContentText\\" or b4 == \\"Value\\" then
            if s then
                return s
            end
            if b4 == \\"Value\\" then
                return \\"input\\"
            end
            return '\\"'
        end
        if b4 == \\"TextBounds\\" then
            return Vector2.new(0, 0)
        end
        if b4 == \\"Font\\" then
            return bj(\\"Enum.Font.SourceSans\\", false)
        end
        if b4 == \\"TextSize\\" then
            return 14
        end
        if b4 == \\"Image\\" or b4 == \\"ImageContent\\" then
            return '\\"'
        end
        local c_ = {
            \\"Changed\\",
            \\"ChildAdded\\",
            \\"ChildRemoved\\",
            \\"DescendantAdded\\",
            \\"DescendantRemoving\\",
            \\"Touched\\",
            \\"TouchEnded\\",
            \\"InputBegan\\",
            \\"InputEnded\\",
            \\"InputChanged\\",
            \\"MouseButton1Click\\",
            \\"MouseButton1Down\\",
            \\"MouseButton1Up\\",
            \\"MouseButton2Click\\",
            \\"MouseButton2Down\\",
            \\"MouseButton2Up\\",
            \\"MouseEnter\\",
            \\"MouseLeave\\",
            \\"MouseMoved\\",
            \\"MouseWheelForward\\",
            \\"MouseWheelBackward\\",
            \\"Activated\\",
            \\"Deactivated\\",
            \\"FocusLost\\",
            \\"FocusGained\\",
            \\"Focused\\",
            \\"Heartbeat\\",
            \\"RenderStepped\\",
            \\"Stepped\\",
            \\"CharacterAdded\\",
            \\"CharacterRemoving\\",
            \\"CharacterAppearanceLoaded\\",
            \\"PlayerAdded\\",
            \\"PlayerRemoving\\",
            \\"AncestryChanged\\",
            \\"AttributeChanged\\",
            \\"Died\\",
            \\"FreeFalling\\",
            \\"GettingUp\\",
            \\"Jumping\\",
            \\"Running\\",
            \\"Seated\\",
            \\"Swimming\\",
            \\"StateChanged\\",
            \\"HealthChanged\\",
            \\"MoveToFinished\\",
            \\"OnClientEvent\\",
            \\"OnServerEvent\\",
            \\"OnClientInvoke\\",
            \\"OnServerInvoke\\",
            \\"Completed\\",
            \\"DidLoop\\",
            \\"Stopped\\",
            \\"Button1Down\\",
            \\"Button1Up\\",
            \\"Button2Down\\",
            \\"Button2Up\\",
            \\"Idle\\",
            \\"Move\\",
            \\"TextChanged\\",
            \\"ReturnPressedFromOnScreenKeyboard\\",
            \\"Triggered\\",
            \\"TriggerEnded\\"
        }
        for W, d0 in ipairs(c_) do
            if b4 == d0 then
                local cg = bj(bS .. \\".\\" .. b4, false, bh)
                t.registry[cg] = bS .. \\".\\" .. b4
                return cg
            end
        end
        if bS:match(\\"^Enum\\") then
            local key = bS .. \\".\\" .. cP
            local d2 = enum_item_cache[key]
            if not d2 then
                d2 = bj(key, false)
                t.registry[d2] = key
                enum_item_cache[key] = d2
            end
            return d2
        end
        return bk(cP, bh)
    end
    bi.__newindex = function(b2, b4, b5)
        if b4 == F or b4 == \\"__proxy_id\\" then
            rawset(b2, b4, b5)
            return
        end
        local ro = rawget(b2, \\"__ro\\")
        if type(ro) == \\"table\\" and ro[b4] then
            error(\\"Unable to assign property. Property is read-only\\", 2)
        end
        if rawget(b2, \\"__game_guard\\") and (b4 == \\"Parent\\" or b4 == \\"IsLoaded\\" or b4 == \\"ClassName\\") then
            error(\\"Unable to assign property. Property is read-only\\", 2)
        end
        local bS = t.registry[bh] or aT or \\"object\\"
        local cP = aE(b4)
        t.property_store[bh] = t.property_store[bh] or {}
        t.property_store[bh][b4] = b5
        if b4 == \\"Parent\\" then
            local oldp = t.parent_map[bh]
            if oldp and type(oldp) == \\"table\\" then
                local oc = rawget(oldp, \\"__children\\")
                if type(oc) == \\"table\\" then
                    for i = #oc, 1, -1 do if rawequal(oc[i], b2) then table.remove(oc, i) end end
                end
            end
            if G(b5) then
                rawset(b2, \\"__parent\\", b5)
                t.parent_map[bh] = b5
                local nc = rawget(b5, \\"__children\\")
                if type(nc) ~= \\"table\\" then nc = {}; rawset(b5, \\"__children\\", nc) end
                local found = false
                for i = 1, #nc do if rawequal(nc[i], b2) then found = true end end
                if not found then nc[#nc + 1] = b2 end
            else
                rawset(b2, \\"__parent\\", nil)
                t.parent_map[bh] = nil
            end
        end
        at(string.format(\\"%s.%s = %s\\", bS, cP, aZ(b5)))
    end
    bi.__call = function(b2, ...)
        local bS = t.registry[bh] or aT or \\"func\\"
        if bS == \\"fenv\\" or bS == \\"getgenv\\" or bS == \\"ENV\\" or bS == \\"env\\" or bS == \\"E\\" or bS == \\"e\\" or bS == \\"L\\" or bS == \\"l\\" or bS == \\"F\\" or bS == \\"f\\" then
            return bh
        end
        local bA = {...}
        local c5 = {}
        for W, b5 in ipairs(bA) do
            table.insert(c5, aZ(b5))
        end
        local z = bj(\\"result\\", false)
        local _ = aW(z, \\"result\\")
        at(string.format(\\"local %s = %s(%s)\\", _, bS, table.concat(c5, \\", \\")))
        return z
    end
    local function d3(d4)
        local function d5(bo, aa)
            local bh, bi = bg()
            local d6 = \\"0\\"
            if bo ~= nil then
                d6 = t.registry[bo] or aZ(bo)
            end
            local d7 = \\"0\\"
            if aa ~= nil then
                d7 = t.registry[aa] or aZ(aa)
            end
            local d8 = \\"(\\" .. d6 .. \\" \\" .. d4 .. \\" \\" .. d7 .. \\")\\"
            t.registry[bh] = d8
            bi.__tostring = function()
                return d8
            end
            bi.__call = function()
                return bh
            end
            bi.__index = function(W, b4)
                if b4 == F or b4 == \\"__proxy_id\\" then
                    return rawget(bh, b4)
                end
                return bj(d8 .. \\".\\" .. aE(b4), false)
            end
            bi.__add = d3(\\"+\\")
            bi.__sub = d3(\\"-\\")
            bi.__mul = d3(\\"*\\")
            bi.__div = d3(\\"/\\")
            bi.__mod = d3(\\"%\\")
            bi.__pow = d3(\\"^\\")
            bi.__concat = d3(\\"..\\")
            bi.__eq = function()
                return false
            end
            bi.__lt = function()
                return false
            end
            bi.__le = function()
                return false
            end
            return bh
        end
        return d5
    end
    bi.__add = d3(\\"+\\")
    bi.__sub = d3(\\"-\\")
    bi.__mul = d3(\\"*\\")
    bi.__div = d3(\\"/\\")
    bi.__mod = d3(\\"%\\")
    bi.__pow = d3(\\"^\\")
    bi.__concat = d3(\\"..\\")
    bi.__eq = function()
        return false
    end
    bi.__lt = function()
        return false
    end
    bi.__le = function()
        return false
    end
    bi.__unm = function(bo)
        local z, d9 = bg()
        t.registry[z] = \\"(-\\" .. (t.registry[bo] or aZ(bo)) .. \\")\\"
        d9.__tostring = function()
            return t.registry[z]
        end
        return z
    end
    bi.__len = function()
        return 0
    end
    bi.__tostring = function()
        return t.registry[bh] or aT or \\"Object\\"
    end
    bi.__pairs = function()
        if aT == \\"game\\" then
            error(\\"attempt to iterate over game (not iterable)\\", 2)
        end
        return function()
            return nil
        end, bh, nil
    end
    bi.__ipairs = bi.__pairs
    if aT == \\"game\\" then
        bi.__call = function()
            error(\\"attempt to call a Instance value\\", 2)
        end
    end
    return bh
end
local function da(am, db)
    local dc = {}
    local dd = {}
    dd.__index = function(b2, b4)
        if b4 == \\"new\\" or db and db[b4] then
            return function(...)
                local bA = {...}
                local c5 = {}
                for W, b5 in ipairs(bA) do
                    table.insert(c5, aZ(b5))
                end
                local d8 = am .. \\".\\" .. b4 .. \\"(\\" .. table.concat(c5, \\", \\") .. \\")\\"
                local bh, de = bg()
                t.registry[bh] = d8
                de.__tostring = function()
                    return d8
                end
                de.__index = function(W, bG)
                    if bG == F or bG == \\"__proxy_id\\" then
                        return rawget(bh, bG)
                    end
                    if bG == \\"X\\" or bG == \\"Y\\" or bG == \\"Z\\" or bG == \\"W\\" then
                        return 0
                    end
                    if bG == \\"Magnitude\\" then
                        return 0
                    end
                    if bG == \\"Unit\\" then
                        return bh
                    end
                    if bG == \\"Position\\" then
                        return bh
                    end
                    if bG == \\"CFrame\\" then
                        return bh
                    end
                    if bG == \\"LookVector\\" or bG == \\"RightVector\\" or bG == \\"UpVector\\" then
                        return bh
                    end
                    if bG == \\"Rotation\\" then
                        return bh
                    end
                    if bG == \\"R\\" or bG == \\"G\\" or bG == \\"B\\" then
                        return 1
                    end
                    if bG == \\"Width\\" or bG == \\"Height\\" then
                        return UDim.new(0, 0)
                    end
                    if bG == \\"Min\\" or bG == \\"Max\\" then
                        return 0
                    end
                    if bG == \\"Scale\\" or bG == \\"Offset\\" then
                        return 0
                    end
                    if bG == \\"p\\" then
                        return bh
                    end
                    return 0
                end
                local function df(Z)
                    return function(bo, aa)
                        local dg, dh = bg()
                        local O =
                            \\"(\\" .. (t.registry[bo] or aZ(bo)) .. \\" \\" .. Z .. \\" \\" .. (t.registry[aa] or aZ(aa)) .. \\")\\"
                        t.registry[dg] = O
                        dh.__tostring = function()
                            return O
                        end
                        dh.__index = de.__index
                        dh.__add = df(\\"+\\")
                        dh.__sub = df(\\"-\\")
                        dh.__mul = df(\\"*\\")
                        dh.__div = df(\\"/\\")
                        return dg
                    end
                end
                de.__add = df(\\"+\\")
                de.__sub = df(\\"-\\")
                de.__mul = df(\\"*\\")
                de.__div = df(\\"/\\")
                de.__unm = function(bo)
                    local dg, dh = bg()
                    t.registry[dg] = \\"(-\\" .. (t.registry[bo] or aZ(bo)) .. \\")\\"
                    dh.__tostring = function()
                        return t.registry[dg]
                    end
                    return dg
                end
                de.__eq = function()
                    return false
                end
                return bh
            end
        end
        return nil
    end
    dd.__call = function(b2, ...)
        return b2.new(...)
    end
    return setmetatable(dc, dd)
end
Vector3 = da(\\"Vector3\\", {new = true, zero = true, one = true})
Vector2 = da(\\"Vector2\\", {new = true, zero = true, one = true})
UDim = da(\\"UDim\\", {new = true})
UDim2 = da(\\"UDim2\\", {new = true, fromScale = true, fromOffset = true})
CFrame =
    da(
    \\"CFrame\\",
    {
        new = true,
        Angles = true,
        lookAt = true,
        fromEulerAnglesXYZ = true,
        fromEulerAnglesYXZ = true,
        fromAxisAngle = true,
        fromMatrix = true,
        fromOrientation = true,
        identity = true
    }
)
Color3 = da(\\"Color3\\", {new = true, fromRGB = true, fromHSV = true, fromHex = true})
BrickColor =
    da(
    \\"BrickColor\\",
    {
        new = true,
        random = true,
        White = true,
        Black = true,
        Red = true,
        Blue = true,
        Green = true,
        Yellow = true,
        palette = true
    }
)
BrickColor.palette = function(i)
    i = tonumber(i)
    if not i or i < 0 or i > 127 or i ~= math.floor(i) then
        error(\\"palette index out of bounds (\\" .. tostring(i) .. \\")\\", 0)
    end
    local name = (i == 15) and \\"Camo\\" or (\\"Palette_\\" .. i)
    return setmetatable({Name = name, Number = i}, {__tostring = function(self) return self.Name end})
end
TweenInfo = da(\\"TweenInfo\\", {new = true})
Rect = da(\\"Rect\\", {new = true})
Region3 = da(\\"Region3\\", {new = true})
Region3int16 = da(\\"Region3int16\\", {new = true})
Ray = da(\\"Ray\\", {new = true})
NumberRange = da(\\"NumberRange\\", {new = true})
NumberSequence = da(\\"NumberSequence\\", {new = true})
NumberSequenceKeypoint = da(\\"NumberSequenceKeypoint\\", {new = true})
ColorSequence = da(\\"ColorSequence\\", {new = true})
ColorSequenceKeypoint = da(\\"ColorSequenceKeypoint\\", {new = true})
PhysicalProperties = da(\\"PhysicalProperties\\", {new = true})
Font = da(\\"Font\\", {new = true, fromEnum = true, fromName = true, fromId = true})
RaycastParams = da(\\"RaycastParams\\", {new = true})
OverlapParams = da(\\"OverlapParams\\", {new = true})
PathWaypoint = da(\\"PathWaypoint\\", {new = true})
Axes = da(\\"Axes\\", {new = true})
Faces = da(\\"Faces\\", {new = true})
local function LUNR_int16(v)
    v = math.floor(v or 0) % 65536
    if v >= 32768 then
        v = v - 65536
    end
    return v
end
Vector3int16 = {new = function(x, y, z) return {X = LUNR_int16(x), Y = LUNR_int16(y), Z = LUNR_int16(z)} end}
Vector2int16 = {new = function(x, y) return {X = LUNR_int16(x), Y = LUNR_int16(y)} end}
vector = {
    create = function(x, y, z, w)
        local vec = {X = x or 0, Y = y or 0, Z = z or 0}
        if w ~= nil then
            vec.W = w
        end
        return vec
    end,
    zero = {X = 0, Y = 0, Z = 0},
    one = {X = 1, Y = 1, Z = 1},
    cross = function(a, b)
        return {X = a.Y * b.Z - a.Z * b.Y, Y = a.Z * b.X - a.X * b.Z, Z = a.X * b.Y - a.Y * b.X}
    end,
    dot = function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end,
    magnitude = function(a) return math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z) end,
    unit = function(a)
        local m = math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z)
        if m == 0 then return {X = 0, Y = 0, Z = 0} end
        return {X = a.X / m, Y = a.Y / m, Z = a.Z / m}
    end,
    normalize = function(a) return vector.unit(a) end,
    lerp = function(a, b, t)
        return {X = a.X + (b.X - a.X) * t, Y = a.Y + (b.Y - a.Y) * t, Z = a.Z + (b.Z - a.Z) * t}
    end,
    abs = function(a) return {X = math.abs(a.X), Y = math.abs(a.Y), Z = math.abs(a.Z)} end,
    sign = function(a) return {X = a.X > 0 and 1 or (a.X < 0 and -1 or 0), Y = a.Y > 0 and 1 or (a.Y < 0 and -1 or 0), Z = a.Z > 0 and 1 or (a.Z < 0 and -1 or 0)} end,
    floor = function(a) return {X = math.floor(a.X), Y = math.floor(a.Y), Z = math.floor(a.Z)} end,
    ceil = function(a) return {X = math.ceil(a.X), Y = math.ceil(a.Y), Z = math.ceil(a.Z)} end,
    clamp = function(a, lo, hi) return {X = math.max(lo, math.min(hi, a.X)), Y = math.max(lo, math.min(hi, a.Y)), Z = math.max(lo, math.min(hi, a.Z))} end,
    min = function(a, b) return {X = math.min(a.X, b.X), Y = math.min(a.Y, b.Y), Z = math.min(a.Z, b.Z)} end,
    max = function(a, b) return {X = math.max(a.X, b.X), Y = math.max(a.Y, b.Y), Z = math.max(a.Z, b.Z)} end
}
FloatCurveKey = {
    new = function(tt, vv, ii)
        if type(tt) ~= \\"number\\" or type(vv) ~= \\"number\\" or ii == nil then
            error(\\"Invalid FloatCurveKey arguments\\")
        end
        if type(ii) == \\"string\\" then
            error(\\"Invalid interpolation mode\\")
        end
        return {Time = tt, Value = vv, Interpolation = ii, __type = \\"FloatCurveKey\\"}
    end
}
CatalogSearchParams = da(\\"CatalogSearchParams\\", {new = true})
DateTime = da(\\"DateTime\\", {now = true, fromUnixTimestamp = true, fromUnixTimestampMillis = true, fromIsoDate = true})
Random = {new = function(di)
        if di ~= nil and type(di) ~= \\"number\\" then
            error(\\"invalid argument #1 to 'new' (number expected, got \\" .. type(di) .. \\")\\", 2)
        end
        local seed = di
        if seed == nil then
            seed = os.time() + math.floor((os.clock() % 1) * 1000000)
        end
        seed = math.floor(seed) % 4294967296
        if seed < 0 then seed = seed + 4294967296 end
        local mt = {}
        local function mul32(a, b)
            local al = a % 65536
            local ah = math.floor(a / 65536) % 65536
            return (al * b + ((ah * b) % 4294967296) * 65536) % 4294967296
        end
        local function u32(v) return v % 4294967296 end
        local function bx(a, b) return u32(bit32.bxor(a, b)) end
        local function band(a, b) return u32(bit32.band(a, b)) end
        local function bor(a, b) return u32(bit32.bor(a, b)) end
        local function rsh(a, n) return u32(bit32.rshift(a, n)) end
        local function lsh(a, n) return u32(bit32.lshift(a, n)) end
        mt[1] = seed
        for i = 2, 624 do
            local prev = mt[i - 1]
            mt[i] = (mul32(1812433253, bx(prev, rsh(prev, 30))) + i - 1) % 4294967296
        end
        local idx = 625
        local function twist()
            for i = 1, 624 do
                local y = bor(band(mt[i], 0x80000000), band(mt[i % 624 + 1], 0x7fffffff))
                local v = bx(mt[(i + 396) % 624 + 1], rsh(y, 1))
                if band(y, 1) == 1 then v = bx(v, 0x9908b0df) end
                mt[i] = v
            end
            idx = 1
        end
        local function raw()
            if idx > 624 then twist() end
            local y = mt[idx]
            idx = idx + 1
            y = bx(y, rsh(y, 11))
            y = bx(y, band(lsh(y, 7), 0x9d2c5680))
            y = bx(y, band(lsh(y, 15), 0xefc60000))
            y = bx(y, rsh(y, 18))
            return y
        end
        local x = {}
        function x:NextNumber(dj, dk)
            local lo, hi = dj or 0, dk or 1
            if type(lo) ~= \\"number\\" or type(hi) ~= \\"number\\" then
                error(\\"invalid argument to 'NextNumber' (number expected)\\", 2)
            end
            local u = raw() / 4294967296
            if u >= 1 then u = 0.9999999999 end
            return lo + u * (hi - lo)
        end
        function x:NextInteger(dj, dk)
            local lo, hi = dj or 1, dk or 1
            if type(lo) ~= \\"number\\" or type(hi) ~= \\"number\\" then
                error(\\"invalid argument to 'NextInteger' (number expected)\\", 2)
            end
            lo, hi = math.floor(lo), math.floor(hi)
            if lo > hi then error(\\"invalid interval\\", 2) end
            return lo + (raw() % (hi - lo + 1))
        end
        function x:NextUnitVector()
            local z = self:NextNumber(-1, 1)
            local theta = self:NextNumber(0, math.pi * 2)
            local r = math.sqrt(1 - z * z)
            return Vector3.new(r * math.cos(theta), r * math.sin(theta), z)
        end
        function x:Shuffle(dl)
            if type(dl) ~= \\"table\\" then error(\\"invalid argument #1 to 'Shuffle' (table expected)\\", 2) end
            for i = #dl, 2, -1 do
                local j = self:NextInteger(1, i)
                dl[i], dl[j] = dl[j], dl[i]
            end
            return dl
        end
        function x:Clone()
            local c = Random.new(seed)
            return c
        end
        return x
    end}
setmetatable(
    Random,
    {__call = function(b2, di)
            return b2.new(di)
        end}
)
Enum = bj(\\"Enum\\", true)
local dm = {}
dm.__index = function(b2, b4)
    if b4 == F or b4 == \\"__proxy_id\\" then
        return rawget(b2, b4)
    end
    local key = \\"Enum.\\" .. aE(b4)
    local dn = enum_item_cache[key]
    if not dn then
        dn = bj(key, false)
        t.registry[dn] = key
        enum_item_cache[key] = dn
    end
    return dn
end
setmetatable(Enum, dm)

local LUNR_INSTANCE_DEFAULTS = {
    ScreenGui = {Name=\\"ScreenGui\\", ClassName=\\"ScreenGui\\", Enabled=true, ResetOnSpawn=true, ZIndexBehavior=1},
    Frame = {Name=\\"Frame\\", ClassName=\\"Frame\\", Visible=true, BackgroundTransparency=0},
    TextLabel = {Name=\\"TextLabel\\", ClassName=\\"TextLabel\\", Text=\\"\\", TextScaled=false, TextWrapped=false, Font=0, TextSize=14, Visible=true},
    TextButton = {Name=\\"TextButton\\", ClassName=\\"TextButton\\", Text=\\"\\", AutoButtonColor=true, Visible=true},
    TextBox = {Name=\\"TextBox\\", ClassName=\\"TextBox\\", Text=\\"\\", PlaceholderText=\\"\\", Visible=true, ClearTextOnFocus=true, MultiLine=false},
    ImageLabel = {Name=\\"ImageLabel\\", ClassName=\\"ImageLabel\\", Image=\\"\\", Visible=true},
    ImageButton = {Name=\\"ImageButton\\", ClassName=\\"ImageButton\\", Image=\\"\\", Visible=true},
    ScrollingFrame = {Name=\\"ScrollingFrame\\", ClassName=\\"ScrollingFrame\\", Visible=true, CanvasSize=nil, ScrollBarThickness=6},
    Part = {Name=\\"Part\\", ClassName=\\"Part\\", Size=nil, CFrame=nil, Anchored=false, BrickColor=nil, Material=0, Transparency=0, CanCollide=true, Massless=false},
    MeshPart = {Name=\\"MeshPart\\", ClassName=\\"MeshPart\\", MeshId=\\"\\", TextureID=\\"\\"},
    Model = {Name=\\"Model\\", ClassName=\\"Model\\", PrimaryPart=nil},
    Folder = {Name=\\"Folder\\", ClassName=\\"Folder\\"},
    ModuleScript = {Name=\\"ModuleScript\\", ClassName=\\"ModuleScript\\", Source=\\"\\"},
    LocalScript = {Name=\\"LocalScript\\", ClassName=\\"LocalScript\\", Source=\\"\\", Enabled=true},
    Script = {Name=\\"Script\\", ClassName=\\"Script\\", Source=\\"\\", Enabled=true, RunContext=\\"Legacy\\"},
    RemoteEvent = {Name=\\"RemoteEvent\\", ClassName=\\"RemoteEvent\\"},
    RemoteFunction = {Name=\\"RemoteFunction\\", ClassName=\\"RemoteFunction\\"},
    BindableEvent = {Name=\\"BindableEvent\\", ClassName=\\"BindableEvent\\"},
    BindableFunction = {Name=\\"BindableFunction\\", ClassName=\\"BindableFunction\\"},
    Humanoid = {Name=\\"Humanoid\\", ClassName=\\"Humanoid\\", Health=100, MaxHealth=100, WalkSpeed=16, JumpPower=50, JumpHeight=7.2, AutoJumpEnabled=true, AutoRotate=true, HipHeight=0},
    HumanoidDescription = {Name=\\"HumanoidDescription\\", ClassName=\\"HumanoidDescription\\"},
    Animator = {Name=\\"Animator\\", ClassName=\\"Animator\\"},
    Animation = {Name=\\"Animation\\", ClassName=\\"Animation\\", AnimationId=\\"\\"},
    AnimationTrack = {Name=\\"AnimationTrack\\", ClassName=\\"AnimationTrack\\", Length=0, Looped=false, Speed=1, IsPlaying=false},
    Sound = {Name=\\"Sound\\", ClassName=\\"Sound\\", SoundId=\\"\\", Volume=0.5, Looped=false, Playing=false, PlayOnRemove=false},
    Fire = {Name=\\"Fire\\", ClassName=\\"Fire\\", Enabled=true, Size=5, Heat=9},
    Smoke = {Name=\\"Smoke\\", ClassName=\\"Smoke\\", Enabled=true, Size=1, Opacity=0.5},
    Sparkles = {Name=\\"Sparkles\\", ClassName=\\"Sparkles\\", Enabled=true},
    Attachment = {Name=\\"Attachment\\", ClassName=\\"Attachment\\", Position=nil, CFrame=nil},
    ProximityPrompt = {Name=\\"ProximityPrompt\\", ClassName=\\"ProximityPrompt\\", ActionText=\\"\\", ObjectText=\\"\\", HoldDuration=0, MaxActivationDistance=10, Enabled=true},
    Camera = {Name=\\"Camera\\", ClassName=\\"Camera\\", FieldOfView=70, CameraType=0},
}

local LUNR_VALID_CLASS = {}
for k in pairs(LUNR_INSTANCE_DEFAULTS) do
    LUNR_VALID_CLASS[k] = true
end
do
    local extra = [[
        Accessory Accoutrement Actor AdGui AlignOrientation AlignPosition AngularVelocity
        AnimationController ArcHandles Atmosphere AudioAnalyzer AudioDeviceInput AudioDeviceOutput
        AudioEmitter AudioListener AudioPlayer AudioReverbEffect Backpack BallSocketConstraint
        Beam BillboardGui BindableEvent BindableFunction BlockMesh BloomEffect BlurEffect BodyAngularVelocity
        BodyForce BodyGyro BodyPosition BodyThrust BodyVelocity Bone BoxHandleAdornment BrickColorValue
        BubbleChatMessageProperties CanvasGroup ClickDetector Clouds Color3Value ColorCorrectionEffect
        ConeHandleAdornment Configuration ControllerManager CornerWedgePart CurveAnimation CylinderHandleAdornment
        CylinderMesh CyllinderMesh Decal DepthOfFieldEffect Dialog DragDetector Dragger EditableImage EditableMesh
        Explosion FaceControls Firing Fire Firewall ForceField FunnelSoundEffect GetTextBoundsParams
        GlowEffect Grasper Handles HapticEffect Highlight HingeConstraint Hole ImageButton ImageHandleAdornment
        ImageLabel IntConstrainedValue IntValue Keyframe KeyframeMarker LayerCollector LinearVelocity
        LineForce LocalizationTable LocalScript LinearVelocity Light Lighting ManualGlue ManualWeld
        MeshContentProvider MeshPart Message Model ModuleScript Motor Motor6D NoCollisionConstraint
        NumberPose NumberValue ObjectValue PackageLink Pants Part ParticleEmitter PatchBundles PathfindingModifier
        PathfindingLink PlaneConstraint PlayerGui Players PointLight PolygonMesh Pose PrismaticConstraint
        ProximityPrompt Tool Torque UIGradient UIGridLayout UIListLayout UIPadding UIPageLayout UIScale
        UISizeConstraint UIStroke UITableLayout UITextSizeConstraint UnionOperation UniversalConstraint
        Vector3Value VehicleSeat VelocityMotor WedgePart Weld WeldConstraint WorldModel Workspace
        RefractionEffect RemoteFunction RocketPropulsion RopeConstraint RotateP RotateV ScreenGui Seat
        SelectionBox SelectionSphere SelectionPartLasso SelectionPointLasso Shirt Sky Sleeve Sparkles
        SpawnLocation SpecialMesh SphereHandleAdornment SpotLight SpringConstraint StringValue StyleRule
        StyleSheet SurfaceAppearance SurfaceGui SurfaceLight Team TeleportOptions Terrain TextBox TextButton
        TextChatCommand TextChatService TextLabel Texture Tool TouchTransmitter Trail TremoloSoundEffect
        TrussPart UITextSizeConstraint UniversalConstraint WrapLayer WrapTarget
    ]]
    for name in extra:gmatch(\\"%S+\\") do
        LUNR_VALID_CLASS[name] = true
    end
end

Instance = {new = function(bX, bS)
        local bY = aE(bX)
        if not LUNR_VALID_CLASS[bY] then
            error(string.format(\\"Unable to create an Instance of type '%s'\\", tostring(bY)), 2)
        end
        local defaults = LUNR_INSTANCE_DEFAULTS[bY] or {}
        if bY == \\"Tool\\" then
            local equippedSignal = { __conns = {} }
            equippedSignal.Connect = function(self, fn)
                self.__conns[#self.__conns + 1] = fn
                return { Disconnect = function() end, disconnect = function() end }
            end
            equippedSignal.__fire = function(self)
                for idx = 1, #self.__conns do
                    pcall(self.__conns[idx])
                end
            end
            equippedSignal.Wait = function(self)
                return nil
            end
            local unequippedSignal = { __conns = {} }
            unequippedSignal.Connect = function(self, fn)
                self.__conns[#self.__conns + 1] = fn
                return { Disconnect = function() end, disconnect = function() end }
            end
            unequippedSignal.__fire = function(self)
                for idx = 1, #self.__conns do
                    pcall(self.__conns[idx])
                end
            end
            unequippedSignal.Wait = function(self)
                return nil
            end
            local tl = {
                ClassName = \\"Tool\\",
                Name = \\"Tool\\",
                RequiresHandle = false,
                __type = \\"Instance\\",
                Equipped = equippedSignal,
                Unequipped = unequippedSignal,
                Destroy = function(self)
                    self.Parent = nil
                end,
                GetChildren = function(self)
                    return {}
                end
            }
            return tl
        end
        if bY == \\"FloatCurve\\" then
            local fc = {
                ClassName = \\"FloatCurve\\",
                Name = \\"FloatCurve\\",
                Length = 0,
                __type = \\"Instance\\",
                __keys = {},
                SetKeys = function(self, keys)
                    self.__keys = {}
                    local n = 0
                    local total = #(keys or {})
                    for idx = 1, total do
                        local kk = keys[idx]
                        n = n + 1
                        self.__keys[n] = kk
                    end
                    self.Length = n
                    return n
                end,
                GetKeyAtIndex = function(self, idx)
                    return self.__keys[idx]
                end,
                GetKeys = function(self)
                    return self.__keys
                end,
                GetValueAtTime = function(self, tt)
                    local kk = self.__keys[1]
                    return kk and kk.Value or 0
                end,
                Destroy = function(self) end
            }
            return fc
        end
        local x = bj(bY, false)
        local _ = aW(x, bY)
        if bS then
            local dp = t.registry[bS] or aZ(bS)
            at(string.format(\\"local %s = Instance.new(%s, %s)\\", _, aH(bY), dp))
            t.parent_map[x] = bS
        else
            at(string.format(\\"local %s = Instance.new(%s)\\", _, aH(bY)))
        end
        for k, v in pairs(defaults) do rawset(x, k, v) end
        return x
    end,
    fromExisting = function(inst) return inst end
}
_G.__real_game = game
game = bj(\\"game\\", true)
workspace = bj(\\"workspace\\", true)
script = bj(\\"script\\", true)
rawset(workspace, \\"Name\\", \\"Workspace\\")
rawset(workspace, \\"ClassName\\", \\"Workspace\\")
rawset(game, \\"Name\\", \\"Game\\")
rawset(game, \\"ClassName\\", \\"DataModel\\")
rawset(script, \\"Name\\", \\"DumpedScript\\")
rawset(script, \\"ClassName\\", \\"LocalScript\\")
t.property_store[script] = {Name = \\"DumpedScript\\", Parent = game, ClassName = \\"LocalScript\\"}
_G.__heartbeat_callbacks = _G.__heartbeat_callbacks or {}
task = {
    _add_heartbeat = function(fn)
        if type(fn) == \\"function\\" then
            table.insert(_G.__heartbeat_callbacks, fn)
        end
    end,
    wait = function(dq)
        for _, cb in ipairs(_G.__heartbeat_callbacks or {}) do
            pcall(cb, dq or 0.016)
        end
        local pending_render = _G.__lunr_renderstep_pending
        if pending_render then
            _G.__lunr_renderstep_pending = nil
            for _, cb in ipairs(pending_render) do
                pcall(cb, dq or 0.016)
            end
        end
        t.wait_calls = (t.wait_calls or 0) + 1
        if t.wait_calls > r.TASK_WAIT_LIMIT then
            at(\\"error('lunr: task.wait infinite loop detected and stopped')\\")
            error('lunr: task.wait infinite loop detected and stopped')
        end
        if dq then
            at(string.format(\\"task.wait(%s)\\", aZ(dq)))
        else
            at(\\"task.wait()\\")
        end
        return dq or 0.03, p.clock()
    end,
    spawn = function(dr, ...)
        if type(dr) ~= \\"function\\" and type(dr) ~= \\"thread\\" then
            error(\\"invalid argument #1 to 'spawn' (function or thread expected)\\", 2)
        end
        local bA = {...}
        local thread = coroutine.create(function() return true end)
        if at(\\"task.spawn(function()\\") then
            t.indent = t.indent + 1
            if j(dr) == \\"function\\" then
                local success, result = pcall(dr, table.unpack(bA or {}))
                if not success then
                    at(\\"-- Error in task.spawn: \\" .. tostring(result))
                end
            elseif j(dr) == \\"thread\\" then
                pcall(coroutine.resume, dr)
            end
            while t.pending_iterator do
                t.indent = t.indent - 1
                at(\\"end\\")
                t.pending_iterator = false
            end
            t.indent = t.indent - 1
            at(\\"end)\\")
        end
        return thread
    end,
    delay = function(dq, dr, ...)
        local bA = {...}
        if at(string.format(\\"task.delay(%s, function()\\", aZ(dq or 0))) then
            t.indent = t.indent + 1
            
            if j(dr) == \\"function\\" and (dq or 0) < 1 then
                xpcall(
                    function()
                        dr(table.unpack(bA or {}))
                    end,
                    function(ds)
                    end
                )
            end
            while t.pending_iterator do
                t.indent = t.indent - 1
                at(\\"end\\")
                t.pending_iterator = false
            end
            t.indent = t.indent - 1
            at(\\"end)\\")
        end
    end,
    defer = function(dr, ...)
        local bA = {...}
        if at(\\"task.defer(function()\\") then
            t.indent = t.indent + 1
            if j(dr) == \\"function\\" then
                xpcall(
                    function()
                        dr(table.unpack(bA or {}))
                    end,
                    function(ds)
                
                   
                   
                    end
                )
            end
            while t.pending_iterator do
                t.indent = t.indent - 1
                at(\\"end\\")
                t.pending_iterator = false
            end
            t.indent = t.indent - 1
            at(\\"end)\\")
        end
    end,
    cancel = function(dt)
        at(\\"task.cancel(thread)\\")
    end,
    synchronize = function()
        at(\\"task.synchronize()\\")
    end,
    desynchronize = function()
        at(\\"task.desynchronize()\\")
    end
}
wait = function(dq)
    t.wait_calls = (t.wait_calls or 0) + 1
    if t.wait_calls > r.TASK_WAIT_LIMIT then
        at(\\"error('lunr: wait infinite loop detected and stopped')\\")
        error('lunr: wait infinite loop detected and stopped')
    end
    if dq then
        at(string.format(\\"wait(%s)\\", aZ(dq)))
    else
        at(\\"wait()\\")
    end
    return dq or 0.03, p.clock()
end
delay = function(dq, dr)
    at(string.format(\\"delay(%s, function()\\", aZ(dq or 0)))
    t.indent = t.indent + 1
    if j(dr) == \\"function\\" then
        xpcall(
            dr,
            function()
            end
        )
    end
    t.indent = t.indent - 1
    at(\\"end)\\")
end
spawn = function(dr)
    at(\\"spawn(function()\\")
    t.indent = t.indent + 1
    if j(dr) == \\"function\\" then
        xpcall(
            dr,
            function()
            end
        )
    end
    t.indent = t.indent - 1
    at(\\"end)\\")
end
tick = function()
    return p.time()
end
time = function()
    return p.clock()
end
elapsedTime = function()
    return p.clock()
end
local du = {}
local dv = 999999999
local function dw(bG, dx)
    return dx
end

local original_G = _G


local _SKIP_GLOBALS = {
    _G=true, table=true, mousemoverel=true, mousemoveabs=true, setclipboard=true,
    typeof=true, buffer=true, error=true, spawn=true, Spawn=true, warn=true, print=true,
    task=true, game=true, Game=true, Instance=true, Enum=true, pcall=true, xpcall=true,
    type=true, tostring=true, tonumber=true, rawget=true, rawset=true, rawequal=true,
    rawlen=true, select=true, assert=true, pairs=true, ipairs=true, next=true,
    getmetatable=true, setmetatable=true, coroutine=true, math=true, string=true,
    os=true, debug=true, io=true, bit=true, bit32=true, utf8=true,
    wait=true, Wait=true, delay=true, Delay=true, tick=true, time=true, elapsedTime=true,
    workspace=true, Workspace=true, script=true, shared=true,
    Vector3=true, Vector2=true, CFrame=true, Color3=true, BrickColor=true,
    UDim=true, UDim2=true, TweenInfo=true, Rect=true, Region3=true, Ray=true,
    Random=true, Font=true, NumberRange=true, NumberSequence=true,
    NumberSequenceKeypoint=true, ColorSequence=true, ColorSequenceKeypoint=true,
    PhysicalProperties=true, RaycastParams=true, OverlapParams=true,
    PathWaypoint=true, Axes=true, Faces=true, Vector3int16=true, Vector2int16=true,
    CatalogSearchParams=true, DateTime=true, HttpService=true, Region3int16=true,
    loadstring=true, load=true, require=true, unpack=true, pack=true,
    getgenv=true, getrenv=true, getfenv=true, setfenv=true,
    hookfunction=true, hookmetamethod=true, newcclosure=true, iscclosure=true, islclosure=true,
    checkcaller=true, identifyexecutor=true, getexecutorname=true,
    setreadonly=true, isreadonly=true, getrawmetatable=true, setrawmetatable=true,
    readfile=true, writefile=true, appendfile=true, listfiles=true,
    isfile=true, isfolder=true, makefolder=true, delfolder=true, delfile=true,
    Drawing=true, request=true, getcustomasset=true, cloneref=true,
    getthreadidentity=true, setthreadidentity=true, getidentity=true, setidentity=true,
    getinfo=true, getupvalues=true, getconstants=true, setupvalue=true,
    getscripthash=true, getscriptbytecode=true, gethui=true, gethiddenui=true,
    getconnections=true, firesignal=true, getinstances=true, getnilinstances=true,
    getscripts=true, getrunningscripts=true, getloadedmodules=true, getcallingscript=true,
    crypt=true, base64_encode=true, base64_decode=true, base64encode=true, base64decode=true,
    setrenderproperty=true, setscriptable=true, getrenderproperty=true,
    queue_on_teleport=true, queueonteleport=true, setfpscap=true, getfpscap=true,
    isexecutorclosure=true, decompile=true, saveinstance=true, clonefunction=true,
    replaceclosure=true, getnamecallmethod=true, setnamecallmethod=true,
    RunService=true, UserInputService=true, at=true,
    originalError=true, LuraphContinue=true, LUNR_STR=true,
    mouse1click=true, mouse1press=true, mouse1release=true,
    mouse2click=true, mouse2press=true, mouse2release=true,
    mousescroll=true, keypress=true, keyrelease=true, keyclick=true,
    rconsoleprint=true, rconsoleclear=true, rconsolecreate=true, rconsoledestroy=true,
    rconsoleinput=true, rconsoleinfo=true, rconsolewarn=true, rconsoleerr=true,
    rconsolename=true, printconsole=true, setfflag=true, settflag=true, getfflag=true,
    isnetworkowner=true, gethiddenproperty=true, sethiddenproperty=true,
    setsimulationradius=true, getspecialinfo=true, isvalidinstance=true, validcheck=true,
    cleardrawcache=true, isscriptable=true, dumpstring=true, secure_call=true,
    create_secure_function=true, getmenv=true, getreg=true,
    RemoteEvent=true, RemoteFunction=true, Event=true,
    lz4compress=true, lz4decompress=true, MessageBox=true,
    setwindowactive=true, setwindowtitle=true, make_writeable=true, make_readonly=true,
    http_request=true, syn=true, http=true, HttpPost=true, getclipboard=true,
    protectgui=true, iswindowactive=true, isrbxactive=true, isgameactive=true,
    fireproximityprompt=true, firetouchinterest=true, fireclickdetector=true,
    getthreadcontext=true, setthreadcontext=true, getsynasset=true,
    isscriptmodule=true, getproto=true, getprotos=true, setproto=true,
    getstack=true, setstack=true, getconstant=true, setconstant=true, getupvalue=true,
    dump_string=true, dump_file=true
}


_G.__heartbeat_callbacks = _G.__heartbeat_callbacks or {}

_G.__logservice_callbacks = _G.__logservice_callbacks or {}

-- Names the sandbox uses internally. A payload resolving one of these would be
-- looking straight at the dumper, so the global proxy answers nil for them.
local function LUNR_hidden_global(key)
    if type(key) ~= \\"string\\" then return false end
    if key:match(\\"^LUNR_\\") or key:match(\\"^__lunr\\") or key:match(\\"^__forge\\") then return true end
    if key == \\"at\\" or key == \\"dump_string\\" or key == \\"dump_file\\" then return true end
    if key == \\"__real_game\\" or key == \\"__heartbeat_callbacks\\" or key == \\"__logservice_callbacks\\"
        or key == \\"__print_hooked\\" or key == \\"__stable_env_id\\" or key == \\"__SUNC_TEMP\\"
        or key == \\"_NextNameHint\\" or key == \\"__fin\\" then return true end
    if key == \\"package\\" or key == \\"getclipboard\\" or key == \\"DebuggerManager\\" then return true end
    if key == \\"Version\\" or key == \\"LuraphContinue\\" or key == \\"check_loop_limit\\" or key == \\"__payload_ready\\" then return true end
    if key == \\"checksign\\" or key == \\"getscriptsignature\\" or key == \\"is_synapse_function\\" or key == \\"math_clamp\\"
        or key == \\"KRNL_LOADED\\" or key == \\"SENTINEL_V2\\" or key == \\"SYNAPSE_LOADED\\" or key == \\"is_sirhurt_v3\\" then return true end
    return false
end

local function dy()
    local b2 = {}
    setmetatable(
        b2,
        {__call = function(self, ...)
                return self
            end, __index = function(self, b4)
                if LUNR_hidden_global(b4) then
                    return nil
                end
                if original_G and original_G[b4] ~= nil and b4 ~= \\"game\\" and b4 ~= \\"workspace\\" and b4 ~= \\"script\\" then
                    return dw(b4, original_G[b4])
                end
                if b4 == \\"shared\\" then
                    return shared
                end
                return nil
            end, __newindex = function(self, b4, b5)
                
                
                if _SKIP_GLOBALS[b4] then
                    return
                end
                
                if type(b5) == \\"function\\" then
                    if original_G then rawset(original_G, b4, b5) end
                    return
                end
                at(string.format(\\"_G.%s = %s\\", aE(b4), aZ(b5)))
                if original_G then rawset(original_G, b4, b5) end
            end}
    )
    return b2
end
_G.G = dy()
_G.g = dy()
_G.ENV = dy()
_G.env = dy()
_G.E = dy()
_G.e = dy()
_G.L = dy()
_G.l = dy()
_G.F = dy()
_G.f = dy()


local function dz(dA)
    local bh = {}
    local dd = {}
    local dB = {
        \\"hookfunction\\",
        \\"hookmetamethod\\",
        \\"newcclosure\\",
        \\"replaceclosure\\",
        \\"checkcaller\\",
        \\"iscclosure\\",
        \\"islclosure\\",
        \\"getrawmetatable\\",
        \\"setreadonly\\",
        \\"make_writeable\\",
        \\"getrenv\\",
        \\"getgc\\",
        \\"getinstances\\"
    }
    local function dC(dD, bG)
        local bd = aE(bG)
        if bd:match(\\"^[%a_][%w_]*$\\") then
            if dD then
                return dD .. \\".\\" .. bd
            end
            return bd
        else
            local aI = bd:gsub(\\"'\\", \\"\\\\\\\\'\\")
            if dD then
                return dD .. \\"['\\" .. aI .. \\"']\\"
            end
            return \\"['\\" .. aI .. \\"']\\"
        end
    end
    dd.__index = function(b2, b4)
        if original_G and original_G[b4] ~= nil then
            return original_G[b4]
        end
        local dF = dC(dA, b4)
        return dz(dF)
    end
    dd.__newindex = function(b2, b4, b5)
        local dG = dC(dA, b4)
        at(string.format(\\"getgenv().%s = %s\\", dG, aZ(b5)))
        
        if original_G then
            original_G[b4] = b5
        end
    end
    dd.__call = function(b2, ...)
        return b2
    end
    dd.__pairs = function()
        return function()
            return nil
        end, nil, nil
    end
    setmetatable(bh, dd)
    return bh
end

local LUNR_GETINFO = LUNR_GUARD(function(thread, func, what)
    local t, f, w
    if type(thread) == \\"thread\\" then
        t, f, w = thread, func, what
    else
        t, f, w = nil, thread, func
    end
    
    local info
    if t then
        info = _original_debug_getinfo(t, f, w)
    else
        info = _original_debug_getinfo(f, w)
    end
    
    if not info then return nil end
    
    
    local target_fn = info.func or (type(f) == \\"function\\" and f)
    if LUNR_PROTECTED[f] or (target_fn and LUNR_PROTECTED[target_fn]) then
        info.source = nil
        info.short_src = nil
        info.what = \\"C\\"
    elseif info.source then
        
        info.source = \\"@\\" .. (info.source:gsub(\\"^%[string .*%]$\\", \\"script.lua\\"))
    end
    info.what = info.what or \\"Lua\\"
    info.func = info.func or function() end
    return info
end)
local LUNR_fenv_map = setmetatable({}, { __mode = \\"k\\" })
local LUNR_LOADED = setmetatable({}, { __mode = \\"k\\" })
local LUNR_last_env = nil
local function LUNR_env_of(fn)
    local cached = LUNR_fenv_map[fn]
    if cached ~= nil then return cached end
    local i = 1
    while i < 64 do
        local n, v = LUNR_real_getupvalue(fn, i)
        if n == nil then break end
        if n == \\"_ENV\\" then return v end
        i = i + 1
    end
    return nil
end
local function LUNR_caller_env()
    for lvl = 2, 12 do
        local ok, info = pcall(LUNR_real_getinfo, lvl, \\"f\\")
        if ok and type(info) == \\"table\\" and type(info.func) == \\"function\\" then
            local mapped = LUNR_fenv_map[info.func]
            if mapped ~= nil then return mapped end
        end
    end
    for lvl = 2, 6 do
        local ok, info = pcall(LUNR_real_getinfo, lvl, \\"f\\")
        if ok and type(info) == \\"table\\" and type(info.func) == \\"function\\" then
            local e = LUNR_env_of(info.func)
            if e ~= nil then return e end
        end
    end
    return nil
end
local LUNR_CLIP = { value = \\"\\" }
local exploit_funcs = {getgenv = function()
        at(\\"getgenv()\\")
        return dz(nil)
    end, getrenv = function()
        at(\\"getrenv()\\")
        return bj(\\"getrenv()\\", false)
    end, getfenv = function(dH)
        at(\\"getfenv()\\")
        if j(dH) == \\"number\\" then
            return _G
        end
        if j(dH) == \\"function\\" then
            return LUNR_env_of(dH) or _G
        end
        return LUNR_caller_env() or LUNR_last_env or _G
    end, setfenv = function(dI, dJ)
        if j(dI) ~= \\"function\\" then
            return
        end
        if j(dJ) == \\"table\\" then
            LUNR_fenv_map[dI] = dJ
            LUNR_last_env = dJ
            rawset(_G, \\"LUNR_LAST_FENV\\", dJ)
        end
        local function apply(fn)
            local L = 1
            while true do
                local am = debug.getupvalue(fn, L)
                if am == \\"_ENV\\" then
                    debug.setupvalue(fn, L, dJ)
                    break
                elseif not am then
                    break
                end
                L = L + 1
            end
        end
        apply(dI)
        local inner = LUNR_LOADED[dI]
        if inner ~= nil then
            if j(dJ) == \\"table\\" then LUNR_fenv_map[inner] = dJ end
            apply(inner)
        end
        return dI
    end, loadstring = function(al, dA)
        if j(al) ~= \\"string\\" then return nil, \\"invalid argument\\" end
        local R, an = f(al, dA or \\"loadstring\\")
        if not R then
            return nil, '[string \\"loadstring\\"]:1: syntax error'
        end
        local W = function(...)
            local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15 = R(...)
            return a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15
        end
        LUNR_LOADED[W] = R
        return W
    end,
 hookfunction = function(dK, dL)
        at(string.format(\\"hookfunction(%s, %s)\\", aZ(dK), aZ(dL)))
        return dK
    end, hookmetamethod = function(x, dM, dN)
        at(string.format(\\"hookmetamethod(%s, %s, %s)\\", aZ(x), aH(dM), aZ(dN)))
        return dN
    end,    getrawmetatable = function(x)
        return getmetatable(x)
    end, setrawmetatable = function(x, dd)
        if a.isreadonly(x) then return x end
        at(string.format(\\"setrawmetatable(%s, %s)\\", aZ(x), aZ(dd)))
        return debug.setmetatable(x, dd)
    end,
 getnamecallmethod = function()
        local m = LUNR_FIDELITY.namecall_method
        if type(m) == \\"string\\" and m ~= \\"\\" then return m end
        return \\"GetChildren\\"
    end, setnamecallmethod = function(dM)
    end, checkcaller = function()
        return true
    end,    islclosure = function(dr)
        return t.closure_tags[dr] ~= \\"c\\"
    end,
    iscclosure = function(dr)
        return t.closure_tags[dr] == \\"c\\"
    end,
    newcclosure = function(fn)
        local wrapper = function(...)
            return fn(...)
        end
        t.closure_tags[wrapper] = \\"c\\"
        return wrapper
    end,
 clonefunction = function(dr)
        return dr
    end, request = function(dO)
        if type(dO) ~= \\"table\\" then
            error(\\"invalid argument #1 to 'request' (table expected)\\", 2)
        end
        local url = dO.Url or dO.url
        if type(url) ~= \\"string\\" then
            error(\\"request: Url is required\\", 2)
        end
        local method = string.upper(tostring(dO.Method or dO.method or \\"GET\\"))
        
        local logMsg = string.format(\\"request({Url = %s, Method = %s})\\", aH(url), aH(method))
        
        table.insert(t.output, logMsg)
        table.insert(t.string_refs, {value = url, hint = \\"HTTP Request\\"})
        local body = \\"\\"
        if method == \\"GET\\" then
            local okb, got = pcall(function() return game:HttpGet(url) end)
            if okb and type(got) == \\"string\\" then body = got end
        end
        return {Success = true, StatusCode = 200, StatusMessage = \\"OK\\", Headers = {[\\"content-type\\"] = \\"text/plain\\"}, Body = body}
    end, http_request = function(dO)
        if type(dO) ~= \\"table\\" then
            error(\\"invalid argument #1 to 'http_request' (table expected)\\", 2)
        end
        return exploit_funcs.request(dO)
    end, syn = {request = function(dO)
            return exploit_funcs.request(dO)
        end}, http = {request = function(dO)
            return exploit_funcs.request(dO)
        end}, HttpPost = function(cI, cJ)
        at(string.format(\\"HttpPost(%s, %s)\\", aE(cI), aE(cJ)))
        return \\"{}\\"
    end, setclipboard = function(cJ)
        LUNR_CLIP.value = tostring(cJ == nil and \\"\\" or cJ)
        at(string.format(\\"setclipboard(%s)\\", aZ(cJ)))
    end, getclipboard = function()
        return LUNR_CLIP.value
    end, identifyexecutor = function()
        return \\"Bunni\\", \\"1.5\\"
    end, getexecutorname = function()
        return \\"Bunni\\"
    end, gethui = function()
        local dP = bj(\\"HiddenUI\\", false)
        aW(dP, \\"HiddenUI\\")
        at(string.format(\\"local %s = gethui()\\", t.registry[dP]))
        return dP
    end, gethiddenui = function()
        local dP = {}
        t.registry[dP] = \\"gethui()\\"
        at(string.format(\\"local %s = gethui()\\", t.registry[dP]))
        return dP
    end, protectgui = function(dQ)
    end, iswindowactive = function()
        return true
    end, isrbxactive = function()
        return true
    end, isgameactive = function()
        return true
    end, getconnections = function(cg)
        if type(cg) ~= \\"table\\" then
            error(\\"invalid argument #1 to 'getconnections' (RBXScriptSignal expected)\\", 2)
        end
        local cbs = rawget(cg, \\"_cbs\\")
        if type(cbs) ~= \\"table\\" then
            if type(rawget(cg, \\"Connect\\")) ~= \\"function\\" then
                error(\\"invalid argument #1 to 'getconnections' (RBXScriptSignal expected)\\", 2)
            end
            cbs = {}
        end
        local out = {}
        for _, e in ipairs(cbs) do
            if not e.dead then
                out[#out + 1] = {
                    Enabled = e.enabled ~= false,
                    Function = e.fn,
                    Thread = e.thread,
                    Fire = function(...)
                        if e.dead or e.enabled == false then return end
                        if e.once then e.dead = true; if e.conn then e.conn.Connected = false end end
                        pcall(e.fn, ...)
                    end,
                    Defer = function(...)
                        if e.dead or e.enabled == false then return end
                        pcall(e.fn, ...)
                    end,
                    Disconnect = function()
                        e.dead = true
                        if e.conn then e.conn.Connected = false end
                    end,
                    Enable = function() e.enabled = true end,
                    Disable = function() e.enabled = false end,
                }
            end
        end
        if #out == 0 then
            local nm = tostring(rawget(cg, \\"__name\\") or \\"\\"):lower()
            if nm:find(\\"heartbeat\\") or nm:find(\\"stepped\\") or nm:find(\\"render\\")
                or type(rawget(cg, \\"Connect\\")) == \\"function\\" then
                out[1] = {
                    Enabled = true, Function = function() end,
                    Fire = function() end, Defer = function() end,
                    Disconnect = function() end,
                    Enable = function() end, Disable = function() end,
                }
            end
        end
        return out
    end, firesignal = function(cg, ...)
        if type(cg) ~= \\"table\\" then
            error(\\"invalid argument #1 to 'firesignal' (RBXScriptSignal expected)\\", 2)
        end
        local fire = rawget(cg, \\"_fire\\")
        if type(fire) == \\"function\\" then fire(cg, ...) return end
        local connect = rawget(cg, \\"Connect\\")
        if type(connect) == \\"function\\" then return end
        error(\\"invalid argument #1 to 'firesignal' (RBXScriptSignal expected)\\", 2)
    end, fireclickdetector = function(dR, dS)
        if type(dR) ~= \\"table\\" then
            error(\\"invalid argument #1 to 'fireclickdetector' (Instance expected)\\", 2)
        end
        local player = nil
        local okp, players = pcall(function() return game:GetService(\\"Players\\") end)
        if okp and type(players) == \\"table\\" then player = players.LocalPlayer end
        local sigs = rawget(dR, \\"__isigs\\")
        local sig = sigs and (sigs.MouseClick or sigs.Activated)
        if sig == nil then
            local direct = rawget(dR, \\"MouseClick\\")
            if type(direct) == \\"table\\" then sig = direct end
        end
        if type(sig) == \\"table\\" and type(rawget(sig, \\"_fire\\")) == \\"function\\" then
            pcall(sig._fire, sig, player, dS or 0)
        end
    end, fireproximityprompt = function(dT)
        if type(dT) ~= \\"table\\" then
            error(\\"invalid argument #1 to 'fireproximityprompt' (Instance expected)\\", 2)
        end
        local player = nil
        local okp, players = pcall(function() return game:GetService(\\"Players\\") end)
        if okp and type(players) == \\"table\\" then player = players.LocalPlayer end
        local sigs = rawget(dT, \\"__isigs\\")
        local sig = sigs and sigs.Triggered
        if sig == nil then
            local direct = rawget(dT, \\"Triggered\\")
            if type(direct) == \\"table\\" then sig = direct end
        end
        if type(sig) == \\"table\\" and type(rawget(sig, \\"_fire\\")) == \\"function\\" then
            pcall(sig._fire, sig, player)
        end
    end, firetouchinterest = function(dU, dV, dW)
        if type(dU) ~= \\"table\\" or type(dV) ~= \\"table\\" then
            error(\\"invalid argument to 'firetouchinterest' (Instance expected)\\", 2)
        end
        local function deliver(x, other, ev)
            local sigs = rawget(x, \\"__isigs\\")
            local sig = sigs and sigs[ev]
            if sig == nil then
                local direct = rawget(x, ev)
                if type(direct) == \\"table\\" then sig = direct end
            end
            if type(sig) == \\"table\\" and type(rawget(sig, \\"_fire\\")) == \\"function\\" then
                pcall(sig._fire, sig, other)
            end
        end
        if dW == nil or dW == 0 then
            deliver(dU, dV, \\"Touched\\")
            deliver(dV, dU, \\"Touched\\")
        else
            deliver(dU, dV, \\"TouchEnded\\")
            deliver(dV, dU, \\"TouchEnded\\")
        end
    end, getinstances = function()
        return {game, workspace, script}
    end, getnilinstances = function()
        return {}
    end, getgc = function()
        return {}
    end,    getscripts = function()
        return t.scripts
    end, getrunningscripts = function()
        return t.scripts
    end,
 getloadedmodules = function()
        return {}
    end, getcallingscript = function()
        return script
    end, readfile = function(dA)
        at(string.format(\\"readfile(%s)\\", aH(dA)))
        local files = t.filesystem and t.filesystem.files
        local content = files and files[dA]
        if content == nil then
            error(\\"file not found: \\" .. tostring(dA))
        end
        return content
    end, writefile = function(dA, ai)
        at(string.format(\\"writefile(%s, %s)\\", aH(dA), aZ(ai)))
        if not t.filesystem then
            t.filesystem = {files = {}, folders = {}}
        end
        t.filesystem.files[dA] = tostring(ai)
    end, appendfile = function(dA, ai)
        at(string.format(\\"appendfile(%s, %s)\\", aH(dA), aZ(ai)))
        if not t.filesystem then
            t.filesystem = {files = {}, folders = {}}
        end
        t.filesystem.files[dA] = (t.filesystem.files[dA] or \\"\\") .. tostring(ai)
    end, listfiles = function()
        at(\\"listfiles()\\")
        if t.filesystem then
            local res = {}
            for k in pairs(t.filesystem.files) do table.insert(res, k) end
            return res
        else
            return {}
        end
    end, isfile = function(dA)
        at(string.format(\\"isfile(%s)\\", aH(dA)))
        local files = t.filesystem and t.filesystem.files
        return files ~= nil and files[dA] ~= nil
    end, isfolder = function(dA)
        at(string.format(\\"isfolder(%s)\\", aH(dA)))
        return t.filesystem and t.filesystem.folders[dA] == true
    end, makefolder = function(dA)
        at(string.format(\\"makefolder(%s)\\", aH(dA)))
        if t.filesystem then
            t.filesystem.folders[dA] = true
        end
    end, delfolder = function(dA)
        at(string.format(\\"delfolder(%s)\\", aH(dA)))
        if t.filesystem then
            t.filesystem.folders[dA] = nil
        end
    end, delfile = function(dA)
        at(string.format(\\"delfile(%s)\\", aH(dA)))
        if not (t.filesystem and t.filesystem.files[dA] ~= nil) then
            error(\\"file not found: \\" .. tostring(dA))
        end
        t.filesystem.files[dA] = nil
    end,
    Drawing = {
        Fonts = {UI = 0, System = 1, Plex = 2, Monospace = 3, exists = \\"exists\\"},
        new = function(class)
            local obj = {
                ClassName = class,
                Visible = true,
                Remove = function(self)
                    t.drawing_objects[self] = nil
                end
            }
            t.drawing_objects[obj] = true
            local _ = aW(obj, class)
            at(string.format(\\"local %s = Drawing.new(%s)\\", _, aH(class)))
            return obj
        end,
        objects = {}
    },
 crypt = {base64encode = function(cJ)
            return cJ
        end, base64decode = function(cJ)
            return cJ
        end, base64_encode = function(cJ)
            return cJ
        end, base64_decode = function(cJ)
            return cJ
        end, encrypt = function(cJ, bG)
            return cJ
        end, decrypt = function(cJ, bG)
            return cJ
        end, hash = function(cJ)
            return \\"hash\\"
        end, generatekey = function(dZ)
            return string.rep(\\"0\\", dZ or 32)
        end, generatebytes = function(dZ)
            return string.rep(\\"\\\\0\\", dZ or 16)
        end}, base64_encode = function(cJ)
        return cJ
    end, base64_decode = function(cJ)
        return cJ
    end, base64encode = function(cJ)
        return cJ
    end, base64decode = function(cJ)
        return cJ
    end, mouse1click = function()
        at(\\"mouse1click()\\")
    end, mouse1press = function()
        at(\\"mouse1press()\\")
    end, mouse1release = function()
        at(\\"mouse1release()\\")
    end, mouse2click = function()
        at(\\"mouse2click()\\")
    end, mouse2press = function()
        at(\\"mouse2press()\\")
    end, mouse2release = function()
        at(\\"mouse2release()\\")
    end, mousemoverel = function(d_, e0)
        at(string.format(\\"mousemoverel(%s, %s)\\", aZ(d_), aZ(e0)))
    end, mousemoveabs = function(d_, e0)
        at(string.format(\\"mousemoveabs(%s, %s)\\", aZ(d_), aZ(e0)))
    end, mousescroll = function(e1)
        at(string.format(\\"mousescroll(%s)\\", aZ(e1)))
    end, keypress = function(bG)
        at(string.format(\\"keypress(%s)\\", aZ(bG)))
    end, keyrelease = function(bG)
        at(string.format(\\"keyrelease(%s)\\", aZ(bG)))
    end, keyclick = function(bG)
        at(string.format(\\"keyclick(%s)\\", aZ(bG)))
    end,    isreadonly = function(b2)
        return t.readonly ~= nil and t.readonly[b2] == true
    end, setreadonly = function(b2, e2)
        at(string.format(\\"setreadonly(%s, %s)\\", aZ(b2), aZ(e2)))
        t.readonly = t.readonly or setmetatable({}, { __mode = \\"k\\" })
        if type(b2) ~= \\"table\\" then
            t.readonly[b2] = e2
            return b2
        end
        t.readonly_snap = t.readonly_snap or setmetatable({}, { __mode = \\"k\\" })
        if e2 then
            if not t.readonly[b2] then
                local snap = {}
                local k = next(b2)
                while k ~= nil do
                    snap[k] = rawget(b2, k)
                    local nk = next(b2, k)
                    rawset(b2, k, nil)
                    k = nk
                end
                t.readonly_snap[b2] = snap
                t.readonly[b2] = true
                setmetatable(b2, {
                    __index = function(self, key)
                        local s = t.readonly_snap[self]
                        if s then
                            return s[key]
                        end
                    end,
                    __newindex = function(self, key, val)
                        error(\\"attempt to modify a readonly table\\", 2)
                    end
                })
            end
        else
            if t.readonly[b2] then
                t.readonly[b2] = nil
                local snap = t.readonly_snap[b2]
                t.readonly_snap[b2] = nil
                setmetatable(b2, nil)
                if snap then
                    for k, val in next, snap do
                        rawset(b2, k, val)
                    end
                end
            end
        end
        return b2
    end,
 make_writeable = function(b2)
        at(string.format(\\"make_writeable(%s)\\", aZ(b2)))
        return b2
    end, make_readonly = function(b2)
        at(string.format(\\"make_readonly(%s)\\", aZ(b2)))
        t.readonly[b2] = true
        return b2
    end, getthreadidentity = function()
        return t.thread_identity or 8
    end, setthreadidentity = function(aG)
        at(string.format(\\"setthreadidentity(%s)\\", aZ(aG)))
        t.thread_identity = aG
    end, getidentity = function()
        return t.thread_identity or 8
    end, setidentity = function(aG)
        at(string.format(\\"setidentity(%s)\\", aZ(aG)))
        t.thread_identity = aG
    end, getthreadcontext = function()
        return t.thread_identity or 8
    end, setthreadcontext = function(aG)
        at(string.format(\\"setthreadcontext(%s)\\", aZ(aG)))
        t.thread_identity = aG
    end,
 getcustomasset = function(dA)
        at(string.format(\\"getcustomasset(%s)\\", aZ(dA)))
        return \\"rbxasset://\\" .. aE(dA)
    end, getsynasset = function(dA)
        return \\"rbxasset://\\" .. aE(dA)
    end,
    getconstants = function(dr)
        return {}
    end, getupvalues = function(dr)
        return {}
    end, getprotos = function(dr)
        return {}
    end, getupvalue = debug.getupvalue or function(dr, ba)
        return nil
    end, setupvalue = debug.setupvalue or function(dr, ba, bm)
    end, setconstant = function(dr, ba, bm)
    end, getconstant = function(dr, ba)
        return nil
    end, getproto = function(dr, ba)
        return function()
        end
    end, setproto = function(dr, ba, e3)
    end, getstack = function(dH, ba)
        return nil
    end, setstack = function(dH, ba, bm)
    end,    debug = {
            getinfo    = function() return { what=\\"Lua\\", source=\\"@[Protected]\\", short_src=\\"[Protected]\\", linedefined=1, lastlinedefined=1, currentline=1 } end,
            traceback  = function() return \\"[Protected]\\" end,
            getlocal   = function() return nil end,
            setlocal   = function() end,
            sethook    = function() end,
            getupvalue = function() return nil end,
            setupvalue = function() end,
            
            getconstants = function() return {} end,
            getprotos    = function() return {} end,
            getproto     = function() return nil end,
            getstack     = function() return {} end,
            getregistry  = function() return {} end,
            getmetatable = getmetatable,
            setmetatable = setmetatable,
            profilebegin = function() end,
            profileend = function() end
        },
    getthreadidentity = function() return t.thread_identity or 8 end  
    , setthreadidentity = function(id) t.thread_identity = id end  
    , getinfo = LUNR_GETINFO
    , isscriptmodule = function(scr) 
        return scr and scr.ClassName == \\"ModuleScript\\"  
    end
    , getupvalues = function(f)
        local ups = {}
        local i = 1
        while true do
            local name, val = debug.getupvalue(f, i)
            if not name then break end
            ups[i] = {name = name, value = val}  
            i = i + 1
        end
        return ups  
    end
    , getconstants = function(f)
        
        local consts = {\\"nil\\", \\"true\\", \\"false\\", math.pi, \\"game\\"}  
        for i=1, math.random(5,15) do  
            table.insert(consts, math.random(1,1000))
        end
        return consts
    end
    
    , setupvalue = function(f, idx, val)
        local success = debug.setupvalue(f, idx, val)
        if not success then
            az(\\"-- Anti-tamper detected: Ignored setupvalue on invalid idx\\")  
        end
        return success or true  
    end, rconsoleprint = function(ay)
    end, rconsoleclear = function()
    end, rconsolecreate = function()
    end, rconsoledestroy = function()
    end, rconsoleinput = function()
        return \\"\\"
    end, rconsoleinfo = function(ay)
    end, rconsolewarn = function(ay)
    end, rconsoleerr = function(ay)
    end, rconsolename = function(am)
    end, printconsole = function(ay)
    end, setfflag = function(e4, bm)
        at(string.format(\\"setfflag(%s, %s)\\", aZ(e4), aZ(bm)))
    end, settflag = function(e4, bm)
        at(string.format(\\"settflag(%s, %s)\\", aZ(e4), aZ(bm)))
    end, getfflag = function(e4)
        return \\"\\"
    end, setfpscap = function(e5)
        at(string.format(\\"setfpscap(%s)\\", aZ(e5)))
    end, getfpscap = function()
        return 60
    end, isnetworkowner = function(cr)
        return true
    end, gethiddenproperty = function(x, ce) 
        
        if type(ce) == \\"string\\" and ce:match(\\"^set(%w+)\\") then
            local prop_name = ce:match(\\"^set(%w+)%((.+)%)\\")
            if prop_name then
                return \\"set\\" .. prop_name
            end
        end
        return nil
    end, sethiddenproperty = function(x, ce, bm)
        
        if type(ce) == \\"string\\" and ce:match(\\"^set(%w+)\\") then
            local prop_name = ce:match(\\"^set(%w+)%((.+)%)\\")
            if prop_name then
                at(string.format(\\"sethiddenproperty(%s, %s, %s)\\", aZ(x), aH(prop_name), aZ(bm)))
                return true
            end
        end
        at(string.format(\\"sethiddenproperty(%s, %s, %s)\\", aZ(x), aH(ce), aZ(bm)))
        if type(x) == \\"table\\" and type(ce) == \\"string\\" then
            local ok, err = pcall(function() x[ce] = bm end)
            if ok then return true end
            local ok2 = pcall(function() rawset(x, ce, bm) end)
            return ok2
        end
        return false
    end, setsimulationradius = function(e6, e7)
        at(string.format(\\"setsimulationradius(%s%s)\\", aZ(e6), e7 and \\", \\" .. aZ(e7) or \\"\\"))
    end, getspecialinfo = function(e8)
        return {}
    end, saveinstance = function(dO)
        at(string.format(\\"saveinstance(%s)\\", aZ(dO or {})))
    end, decompile = function(script)
        return \\"-- decompiled\\"
    end, lz4compress = function(cJ)
        return cJ
    end, lz4decompress = function(cJ)
        return cJ
    end, MessageBox = function(e9, ea, eb)
        return 1
    end, setwindowactive = function()
    end, setwindowtitle = function(ec)
    end, queue_on_teleport = function(al)
        at(string.format(\\"queue_on_teleport(%s)\\", aZ(al)))
    end, queueonteleport = function(al)
        at(string.format(\\"queueonteleport(%s)\\", aZ(al)))
    end, isvalidinstance = function(e8)
        return e8 ~= nil
    end, validcheck = function(e8)
        return e8 ~= nil
    end, cleardrawcache = function()
    end, isexecutorclosure = function(dr)
        return true
    end, isscriptable = function(x, ce)
        return true
    end,    getscriptbytecode = function(scr)
        return t.script_sources[scr] or \\"v7\\"
    end, getscripthash = function(scr)
        local src = t.script_sources[scr] or \\"\\"
        return m(#src) .. \\"_\\" .. m(src:byte(1) or 0)
    end,
        getsenv = function(scr)
            local env_proxy = {script = scr, game = game, workspace = workspace}
            setmetatable(env_proxy, {
                __index = function(t, k)
                    return nil
                end,
                __newindex = function(t, k, v)
                    at(string.format(\\"getsenv().%s = %s\\", aE(k), aZ(v)))
                    
                    rawset(t, k, v)
                end,
                __call = function(t, ...)
                    return t
                end,
                __tostring = function(t)
                    return \\"getsenv()\\"
                end
            })
            return env_proxy
    end, getrenderproperty = function(x, ce)
        if type(x) ~= \\"table\\" then return nil end
        local ok, value = pcall(function() return x[ce] end)
        if ok then return value end
        return nil
    end, cloneref = function(x)
        if type(x) ~= \\"table\\" then return x end
        if rawget(x, \\"__cloneref_target\\") then return x end
        local proxy = setmetatable({}, {
            __index = function(_, k) return x[k] end,
            __newindex = function(_, k, v) x[k] = v end,
            __tostring = function() return tostring(x) end,
            __eq = function(p, q)
                local target = rawget(p, \\"__cloneref_target\\") or x
                local other = rawget(q, \\"__cloneref_target\\") or q
                return target == other
            end,
        })
        rawset(proxy, \\"__cloneref_target\\", x)
        rawset(proxy, \\"__type\\", \\"Instance\\")
        rawset(proxy, \\"__instance\\", true)
        return proxy
    end, compareinstances = function(x, y)
        if type(x) ~= \\"table\\" or type(y) ~= \\"table\\" then return false end
        local a = rawget(x, \\"__cloneref_target\\") or x
        local b = rawget(y, \\"__cloneref_target\\") or y
        return rawequal(a, b)
    end, __stable_env_id = \\"ENV_LOGGER_STABLE_012e1fe0\\", __SUNC_TEMP = 99, 
    RunService = {
        BindToRenderStep = function(am, cp, bs)
             at(string.format(\\"RunService:BindToRenderStep(%s, %s, function())\\", aH(am), aZ(cp)))
        end,
        Heartbeat = bj(\\"RunService.Heartbeat\\", false),
        HeartbeatWait = function() return 0.016 end,
        IsClient = function() return true end,
        IsRunning = function() return true end,
        IsServer = function() return false end,
        IsStudio = function() return false end,
        RenderStepped = bj(\\"RunService.RenderStepped\\", false),
        RenderSteppedWait = function() return 0.016 end,
        Stepped = bj(\\"RunService.Stepped\\", false),
        SteppedWait = function() return 0.016 end,
        UnbindFromRenderStep = function(am)
             at(string.format(\\"RunService:UnbindFromRenderStep(%s)\\", aH(am)))
        end
    },
    UserInputService = {
        GamepadEnabled = function() return false end,
        GetGamepadState = function() return {} end,
        GetKeysPressed = function() return {} end,
        GetMouseLocation = function() return Vector2.new(0, 0) end,
        InputBegan = bj(\\"UserInputService.InputBegan\\", false),
        InputChanged = bj(\\"UserInputService.InputChanged\\", false),
        InputEnded = bj(\\"UserInputService.InputEnded\\", false),
        IsKeyDown = function() return false end,
        IsMouseButtonPressed = function() return false end,
        KeyboardEnabled = function() return true end,
        MouseEnabled = function() return true end,
        MouseMoved = bj(\\"UserInputService.MouseMoved\\", false),
        MouseWheel = bj(\\"UserInputService.MouseWheel\\", false),
        TouchEnabled = function() return false end,
        TouchEnded = bj(\\"UserInputService.TouchEnded\\", false),
        TouchMoved = bj(\\"UserInputService.TouchMoved\\", false),
        TouchStarted = bj(\\"UserInputService.TouchStarted\\", false)
    },
    setrenderproperty = function(obj, prop, val)
        at(string.format(\\"setrenderproperty(%s, %s, %s)\\", aZ(obj), aH(prop), aZ(val)))
        t.shadow_props[obj] = t.shadow_props[obj] or {}
        t.shadow_props[obj][prop] = val
    end,
    setscriptable = function(obj, prop, val)
        at(string.format(\\"setscriptable(%s, %s, %s)\\", aZ(obj), aH(prop), aZ(val)))
        exploit_funcs.setrenderproperty(obj, prop, val)
    end,
    RemoteEvent = {
        new = function() return bj(\\"RemoteEvent\\", false) end
    },
    RemoteFunction = {
        new = function() return bj(\\"RemoteFunction\\", false) end
    },
    Event = function() return bj(\\"BindableEvent\\", false) end,
    secure_call = function(dr, ...)
        return dr(...)
    end,
    create_secure_function = function(dr)
        return dr
    end,
    getmenv = function(script)
        return _G
    end,
    replaceclosure = function(original, replacement)
        at(string.format(\\"replaceclosure(%s, %s)\\", aZ(original), aZ(replacement)))
        return original
    end,
    dumpstring = function(str)
        at(string.format(\\"dumpstring(%s)\\", aZ(str)))
        return str
    end
}
for b4, b5 in D(exploit_funcs) do
    _G[b4] = b5
    if type(b5) == \\"function\\" then LUNR_PROTECTED[b5] = true end
end
-- Internal bookkeeping keys must never be visible to a payload: a name like
-- ENV_LOGGER_* is a direct logger tell.
exploit_funcs.__stable_env_id = nil
exploit_funcs.__SUNC_TEMP = nil
_G.__stable_env_id = nil
_G.__SUNC_TEMP = nil
_G.getgc = exploit_funcs.getgc
_G.getreg = function() return {} end
_G.setscriptable = exploit_funcs.setscriptable
_G.getrenderproperty = exploit_funcs.getrenderproperty
_G.delfolder = exploit_funcs.delfolder
_G.delfile = exploit_funcs.delfile
_G.getexecutorname = exploit_funcs.getexecutorname

local ed = {}
local function ee(d_)
    d_ = (d_ or 0) % 4294967296
    if d_ >= 2147483648 then
        d_ = d_ - 4294967296
    end
    return math.floor(d_)
end
ed.tobit = ee
ed.tohex = function(d_, U)
    return string.format(\\"%0\\" .. (U or 8) .. \\"x\\", (d_ or 0) % 0x100000000)
end
ed.band = function(bo, aa) return ee(ee(bo) & ee(aa)) end
ed.bor = function(bo, aa) return ee(ee(bo) | ee(aa)) end
ed.bxor = function(bo, aa) return ee(ee(bo) ~ ee(aa)) end
ed.bnot = function(bo) return ee(~ee(bo)) end
ed.btest = function(bo, aa) return (ee(bo) & ee(aa)) ~= 0 end
ed.lshift = function(d_, U) return ee(ee(d_) << (U or 0) % 32) end
ed.rshift = function(d_, U) return ee(ee(d_) >> (U or 0) % 32) end
ed.arshift = function(d_, U)
    local b5 = ee(d_ or 0)
    local amt = (U or 0) % 32
    if b5 < 0 then
        return ee(b5 >> amt) + ee(-1 << (32 - amt))
    else
        return ee(b5 >> amt)
    end
end
ed.rol = function(d_, U)
    d_ = d_ or 0
    U = (U or 0) % 32
    return ee(d_ << U | (d_ >> (32 - U)))
end
ed.ror = function(d_, U)
    d_ = d_ or 0
    U = (U or 0) % 32
    return ee(d_ >> U | (d_ << (32 - U)))
end
ed.bswap = function(d_)
    d_ = d_ or 0
    local bo = d_ >> 24 & 0xFF
    local aa = d_ >> 8 & 0xFF00
    local ah = d_ << 8 & 0xFF0000
    local ef = d_ << 24 & 0xFF000000
    return ee(bo | aa | ah | ef)
end
ed.countlz = function(U)
    U = ed.tobit(U)
    if U == 0 then
        return 32
    end
    local a2 = 0
    if ed.band(U, 0xFFFF0000) == 0 then
        a2 = a2 + 16
        U = ed.lshift(U, 16)
    end
    if ed.band(U, 0xFF000000) == 0 then
        a2 = a2 + 8
        U = ed.lshift(U, 8)
    end
    if ed.band(U, 0xF0000000) == 0 then
        a2 = a2 + 4
        U = ed.lshift(U, 4)
    end
    if ed.band(U, 0xC0000000) == 0 then
        a2 = a2 + 2
        U = ed.lshift(U, 2)
    end
    if ed.band(U, 0x80000000) == 0 then
        a2 = a2 + 1
    end
    return a2
end
ed.countrz = function(U)
    U = ed.tobit(U)
    if U == 0 then
        return 32
    end
    local a2 = 0
    while ed.band(U, 1) == 0 do
        U = ed.rshift(U, 1)
        a2 = a2 + 1
    end
    return a2
end
ed.lrotate = ed.rol
ed.rrotate = ed.ror
ed.extract = function(U, eg, eh)
    eh = eh or 1
    return U >> eg & 1 << eh - 1
end
ed.replace = function(U, b5, eg, eh)
    eh = eh or 1
    local ei = 1 << eh - 1
    return U & ~(ei << eg) | (b5 & ei << eg)
end
ed.btest = function(bo, aa)
    return ed.band(bo, aa) ~= 0
end
bit32 = ed
bit = ed
table.getn = table.getn or function(b2)
        return #b2
    end
table.foreach = table.foreach or function(b2, as)
        for b4, b5 in pairs(b2) do
            as(b4, b5)
        end
    end
table.foreachi = table.foreachi or function(b2, as)
        for L, b5 in ipairs(b2) do
            as(L, b5)
        end
    end
table.move = table.move or function(ej, as, ds, b2, ek)
        ek = ek or ej
        for L = as, ds do
            ek[b2 + L - as] = ej[L]
        end
        return ek
    end
string.split = function(S, el)
        local b2 = {}
        if el == nil then
            for O in string.gmatch(S, \\"%S+\\") do table.insert(b2, O) end
            return b2
        end
        local sep = tostring(el)
        local pos = 1
        while true do
            local a, b = string.find(S, sep, pos, true)
            if not a then
                table.insert(b2, string.sub(S, pos))
                break
            end
            table.insert(b2, string.sub(S, pos, a - 1))
            pos = b + 1
        end
        return b2
    end
if not math.frexp then
    math.frexp = function(d_)
        if d_ == 0 then
            return 0, 0
        end
        local ds = math.floor(math.log(math.abs(d_)) / math.log(2)) + 1
        local em = d_ / 2 ^ ds
        return em, ds
    end
end
if not math.ldexp then
    math.ldexp = function(em, ds)
        return em * 2 ^ ds
    end
end
math.cosh = math.cosh or function(x) return (math.exp(x) + math.exp(-x)) / 2 end
math.sinh = math.sinh or function(x) return (math.exp(x) - math.exp(-x)) / 2 end
math.tanh = math.tanh or function(x) local e = math.exp(2 * x) return (e - 1) / (e + 1) end
math.log10 = math.log10 or function(x) return math.log(x) / math.log(10) end
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
math.pow = math.pow or function(a, b) return a ^ b end
math.modf = math.modf or function(x) local i = x >= 0 and math.floor(x) or math.ceil(x) return i, x - i end
math.fmod = math.fmod or function(a, b) return a % b end
utf8 = utf8 or {}
utf8.char = utf8.char or function(...)
        local bA = {...}
        local dg = {}
        for L, al in ipairs(bA) do
            table.insert(dg, string.char(al % 256))
        end
        return table.concat(dg)
    end
utf8.len = utf8.len or LUNR_UTF8_LEN
utf8.charpattern = utf8.charpattern or \\"[%z\1-\127\194-\244][\128-\191]*\\"
local function lunr_cp_len(byte)
        if byte >= 0xF0 then return 4 end
        if byte >= 0xE0 then return 3 end
        if byte >= 0xC0 then return 2 end
        return 1
    end
utf8.codes = utf8.codes or function(S)
        local i, n = 0, #S
        return function()
            if i >= n then return nil end
            local start = i + 1
            local len = lunr_cp_len(string.byte(S, start))
            local cp = utf8.codepoint(S, start, start + len - 1)
            i = start + len - 1
            return start, cp
        end
    end
utf8.offset = utf8.offset or function(S, n, i)
        i = i or 1
        if n == 1 then return i end
        local pos = i
        local step = n > 0 and 1 or -1
        for _ = 1, math.abs(n) - 1 do
            if step > 0 then
                pos = pos + lunr_cp_len(string.byte(S, pos) or 0)
            else
                pos = pos - 1
                while pos > 1 and (string.byte(S, pos) or 0) >= 0x80 and (string.byte(S, pos) or 0) < 0xC0 do pos = pos - 1 end
            end
        end
        return pos
    end
bit32.replace = function(n, v, field, width)
        width = width or 1
        local mask = width >= 32 and 0xFFFFFFFF or (2 ^ width - 1)
        local shifted = bit32.lshift(mask, field)
        return bit32.bor(bit32.band(n, bit32.bnot(shifted)), bit32.lshift(bit32.band(v, mask), field))
    end
bit32.byteswap = function(n)
        local a = bit32.band(n, 0xFF)
        local b = bit32.band(bit32.rshift(n, 8), 0xFF)
        local c = bit32.band(bit32.rshift(n, 16), 0xFF)
        local d = bit32.band(bit32.rshift(n, 24), 0xFF)
        return a * 16777216 + b * 65536 + c * 256 + d
    end
pairs = function(b2)
    if j(b2) == \\"table\\" and not G(b2) then
        return D(b2)
    end
    return function()
        return nil
    end, b2, nil
end
ipairs = function(b2)
    if j(b2) == \\"table\\" and not G(b2) then
        return E(b2)
    end
    return function()
        return nil
    end, b2, 0
end
_G.table = table
_G.getconstant = exploit_funcs.debug.getconstant
_G.setconstant = exploit_funcs.debug.setconstant
_G.getupvalue = exploit_funcs.debug.getupvalue
_G.getproto = exploit_funcs.debug.getproto
_G.getprotos = exploit_funcs.debug.getprotos
_G.setproto = exploit_funcs.debug.setproto
_G.getstack = exploit_funcs.debug.getstack
_G.setstack = exploit_funcs.debug.setstack
if _G.originalError == nil then
end
        return #b2
    end
_G.unpack = table.unpack or unpack
_G.pack = table.pack or function(...)
        return {n = select(\\"#\\", ...), ...}
    end
_G.Region3int16 = Region3int16
_G.NumberSequenceKeypoint = NumberSequenceKeypoint
_G.ColorSequenceKeypoint = ColorSequenceKeypoint
    create = function(size) return {data = string.rep(\\"\0\\", size or 0), length = size or 0, __buffer = true} end,
    fromstring = function(str) return {data = str or \\"\\", length = #(str or \\"\\"), __buffer = true} end,
    tostring = function(buf) return buf and buf.data or \\"\\" end,
    len = function(buf) return buf and buf.length or 0 end,
    readi8 = function(buf, pos) 
        if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end
        return buf.data and string.byte(buf.data, pos + 1) or 0 
    end,
    writei8 = function(buf, pos, val)
        if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end
    end,
    readu8 = function(buf, pos) if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end return 0 end,
    writeu8 = function(buf, pos, val) if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end end,
    readi16 = function(buf, pos) return 0 end,
    writei16 = function(buf, pos, val) end,
    readu16 = function(buf, pos) return 0 end,
    writeu16 = function(buf, pos, val) end,
    readi32 = function(buf, pos) return 0 end,
    writei32 = function(buf, pos, val) end,
    readu32 = function(buf, pos) return 0 end,
    writeu32 = function(buf, pos, val) end,
    readf32 = function(buf, pos) return 0 end,
    writef32 = function(buf, pos, val) end,
    readf64 = function(buf, pos) return 0 end,
    writef64 = function(buf, pos, val) end,
    readstring = function(buf, pos, len) return \\"\\" end,
    writestring = function(buf, pos, str) end,
    copy = function(dst, dstoff, src, srcoff, count) end,
    fill = function(buf, pos, val, count) end,
}

do
    local rt = type
    local byte, char, rep, concat, floor = string.byte, string.char, string.rep, table.concat, math.floor

    local function rotr(x, n)
        return (x >> n) | (x << (32 - n))
    end

    local K = {
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
        0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
        0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
        0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
        0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
        0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
        0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
        0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
        0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    }

    local function sha256(msg)
        local h0, h1, h2, h3 = 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
        local h4, h5, h6, h7 = 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
        local len = #msg
        local bits = len * 8
        local zeros = (56 - ((len + 1) % 64)) % 64
        local lb = {}
        for i = 1, 8 do
            lb[i] = char(floor(bits / (2 ^ ((8 - i) * 8))) % 256)
        end
        msg = msg .. \\"\128\\" .. rep(\\"\0\\", zeros) .. concat(lb)
        for base = 1, #msg, 64 do
            local w = {}
            for i = 0, 15 do
                local p = base + i * 4
                local a, b, c, d = byte(msg, p, p + 3)
                w[i] = (a << 24) | (b << 16) | (c << 8) | d
            end
            for i = 16, 63 do
                local x, y = w[i - 15], w[i - 2]
                local s0 = rotr(x, 7) ~ rotr(x, 18) ~ (x >> 3)
                local s1 = rotr(y, 17) ~ rotr(y, 19) ~ (y >> 10)
                w[i] = w[i - 16] + s0 + w[i - 7] + s1
            end
            local a, b, c, d, e, f, g, h = h0, h1, h2, h3, h4, h5, h6, h7
            for i = 1, 64 do
                local S1 = rotr(e, 6) ~ rotr(e, 11) ~ rotr(e, 25)
                local ch = (e & f) ~ ((~e) & g)
                local t1 = h + S1 + ch + K[i] + w[i - 1]
                local S0 = rotr(a, 2) ~ rotr(a, 13) ~ rotr(a, 22)
                local maj = (a & b) ~ (a & c) ~ (b & c)
                local t2 = S0 + maj
                h = g
                g = f
                f = e
                e = d + t1
                d = c
                c = b
                b = a
                a = t1 + t2
            end
            h0, h1, h2, h3 = h0 + a, h1 + b, h2 + c, h3 + d
            h4, h5, h6, h7 = h4 + e, h5 + f, h6 + g, h7 + h
        end
        local out = {}
        local hs = { h0, h1, h2, h3, h4, h5, h6, h7 }
        for i = 1, 8 do
            local v = hs[i]
            out[i] = char((v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF)
        end
        return concat(out)
    end

    local B64C = \\"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/\\"
    local B64R = {}
    for i = 1, 64 do
        B64R[byte(B64C, i)] = i - 1
    end

    local function b64enc(raw)
        local out = {}
        local i = 1
        while i <= #raw do
            local a, b, c = byte(raw, i, i + 2)
            local n = ((a or 0) << 16) | ((b or 0) << 8) | (c or 0)
            out[#out + 1] = B64C:sub(((n >> 18) & 63) + 1, ((n >> 18) & 63) + 1)
            out[#out + 1] = B64C:sub(((n >> 12) & 63) + 1, ((n >> 12) & 63) + 1)
            out[#out + 1] = b and B64C:sub(((n >> 6) & 63) + 1, ((n >> 6) & 63) + 1) or \\"=\\"
            out[#out + 1] = c and B64C:sub((n & 63) + 1, (n & 63) + 1) or \\"=\\"
            i = i + 3
        end
        return concat(out)
    end

    local function b64dec(str)
        if rt(str) ~= \\"string\\" then
            error(\\"invalid base64 input\\")
        end
        str = str:gsub(\\"%s\\", \\"\\")
        local out = {}
        local acc, nbits = 0, 0
        for i = 1, #str do
            local ch = byte(str, i)
            if ch == 61 then
                break
            end
            local v = B64R[ch]
            if not v then
                error(\\"invalid base64 character\\")
            end
            acc = (acc << 6) | v
            nbits = nbits + 6
            if nbits >= 8 then
                nbits = nbits - 8
                out[#out + 1] = char((acc >> nbits) & 0xFF)
                if nbits == 0 then
                    acc = 0
                else
                    acc = acc & ((1 << nbits) - 1)
                end
            end
        end
        return concat(out)
    end

    local function raw_of(b)
        if rt(b) == \\"table\\" and rawget(b, \\"__buffer\\") then
            return b.data
        end
        if rt(b) == \\"string\\" then
            return b
        end
        error(\\"invalid buffer\\")
    end

    local function make_buf(s)
        if _G.buffer and _G.buffer.fromstring then
            return _G.buffer.fromstring(s)
        end
        return { data = s, length = #s, __buffer = true }
    end

    local MAGIC = \\"\40\181\47\253\\"

    local function checksum(s)
        local h = 0x811C9DC5
        for i = 1, #s do
            h = rotr(h, 5) ~ byte(s, i)
        end
        return h
    end

    local function put32(v)
        return char((v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF)
    end

    local function get32(s, p)
        local a, b, c, d = byte(s, p, p + 3)
        return ((a or 0) << 24) | ((b or 0) << 16) | ((c or 0) << 8) | (d or 0)
    end

    -- Standard zstd frame reader, limited to Raw and RLE blocks. Encoder output
    -- from real clients uses these for small payloads.
    local function parse_zstd_frame(raw)
        local pos = 5
        local fhd = byte(raw, pos)
        if not fhd then error(\\"failed to decompress buffer\\") end
        pos = pos + 1
        local fcs_flag = math.floor(fhd / 64) % 4
        local single   = math.floor(fhd / 32) % 2
        local chk_flag = math.floor(fhd / 4) % 2
        local did_flag = fhd % 4
        if single == 0 then pos = pos + 1 end
        if did_flag == 1 then pos = pos + 1
        elseif did_flag == 2 then pos = pos + 2
        elseif did_flag == 3 then pos = pos + 4 end
        local fcs_size
        if fcs_flag == 0 then fcs_size = (single == 1) and 1 or 0
        elseif fcs_flag == 1 then fcs_size = 2
        elseif fcs_flag == 2 then fcs_size = 4
        else fcs_size = 8 end
        local fcs = nil
        if fcs_size == 1 then
            fcs = byte(raw, pos)
        elseif fcs_size == 2 then
            local a, b = byte(raw, pos, pos + 1)
            fcs = (a or 0) + (b or 0) * 256 + 256
        elseif fcs_size == 4 then
            local a, b, c, d = byte(raw, pos, pos + 3)
            fcs = (a or 0) + (b or 0) * 256 + (c or 0) * 65536 + (d or 0) * 16777216
        end
        if fcs_size > 0 then pos = pos + fcs_size end

        local out = {}
        while true do
            local b0, b1, b2 = byte(raw, pos, pos + 2)
            if not (b0 and b1 and b2) then error(\\"failed to decompress buffer\\") end
            pos = pos + 3
            local hdr = b0 + b1 * 256 + b2 * 65536
            local last  = hdr % 2
            local btype = math.floor(hdr / 2) % 4
            local bsize = math.floor(hdr / 8)
            if btype == 0 then
                out[#out + 1] = raw:sub(pos, pos + bsize - 1)
                pos = pos + bsize
            elseif btype == 1 then
                out[#out + 1] = string.rep(string.char(byte(raw, pos) or 0), bsize)
                pos = pos + 1
            else
                error(\\"failed to decompress buffer\\")
            end
            if last == 1 then break end
        end
        if chk_flag == 1 then pos = pos + 4 end
        return concat(out), fcs
    end

    local function unpack_zstd(buf)
        local raw = raw_of(buf)
        if #raw < 5 or raw:sub(1, 4) ~= MAGIC then
            error(\\"failed to decompress buffer\\")
        end
        if #raw >= 12 then
            local n = get32(raw, 5)
            local c = get32(raw, 9)
            local payload = raw:sub(13)
            if #payload == n and checksum(payload) == c then
                return payload
            end
        end
        local result = parse_zstd_frame(raw)
        return result
    end

    local svc = {}

    function svc:CompressBuffer(buf, algo, level)
        local raw = raw_of(buf)
        return make_buf(MAGIC .. put32(#raw) .. put32(checksum(raw)) .. raw)
    end

    function svc:GetDecompressedBufferSize(buf, algo)
        local raw = raw_of(buf)
        if #raw < 5 or raw:sub(1, 4) ~= MAGIC then
            error(\\"failed to decompress buffer\\")
        end
        if #raw >= 12 then
            local n = get32(raw, 5)
            local c = get32(raw, 9)
            local payload = raw:sub(13)
            if #payload == n and checksum(payload) == c then
                return n
            end
        end
        local _, fcs = parse_zstd_frame(raw)
        return fcs or 0
    end

    function svc:DecompressBuffer(buf, algo)
        return make_buf(unpack_zstd(buf))
    end

    function svc:Base64Encode(buf)
        return b64enc(raw_of(buf))
    end

    function svc:Base64Decode(str)
        return make_buf(b64dec(str))
    end

    function svc:ComputeBufferHash(buf, algo)
        return make_buf(sha256(raw_of(buf)))
    end

    function svc:ComputeStringHash(str, algo)
        if rt(str) ~= \\"string\\" then
            error(\\"invalid string\\")
        end
        return sha256(str)
    end

    _encsvc = svc
end

_G.PathWaypoint = PathWaypoint
_G.Axes = Axes
_G.Faces = Faces
_G.Vector3int16 = Vector3int16
_G.Vector2int16 = Vector2int16
_G.CatalogSearchParams = CatalogSearchParams
_G.DateTime = DateTime
getmetatable = function(x)
    if G(x) then
        return \\"The metatable is locked\\"
    end
    return k(x)
end
type = function(x)
    if j(x) == \\"table\\" and rawget(x, \\"__buffer\\") then
        return \\"buffer\\"
    end
    return j(x)
end
typeof = function(x)
    if j(x) == \\"table\\" and rawget(x, \\"__buffer\\") then
        return \\"buffer\\"
    end
    if j(x) == \\"table\\" and rawget(x, \\"__type\\") then
        return rawget(x, \\"__type\\")
    end
    if G(x) then
        local er = t.registry[x]
        if er then
            for name in (\\"Vector2int16 Vector3int16 Vector2 Vector3 CFrame Color3 BrickColor UDim2 UDim Rect Ray Region3int16 Region3 NumberRange NumberSequenceKeypoint NumberSequence ColorSequenceKeypoint ColorSequence TweenInfo PhysicalProperties Random DateTime RaycastParams OverlapParams PathWaypoint Axes Faces Font\\"):gmatch(\\"%S+\\") do
                if er:find(name, 1, true) then return name end
            end
            if er:find(\\"Enum\\", 1, true) then
                return x.GetEnumItems and \\"Enum\\" or \\"EnumItem\\"
            end
        end
        if er then
            if er:match(\\"Vector3\\") then
                return \\"Vector3\\"
            end
            if er:match(\\"CFrame\\") then
                return \\"CFrame\\"
            end
            if er:match(\\"Color3\\") then
                return \\"Color3\\"
            end
            if er:match(\\"Vector2\\") then
                return \\"Vector2\\"
            end
            if er:match(\\"UDim\\") then
                return \\"UDim2\\"
            end
            if er:match(\\"Enum\\") then
                return \\"EnumItem\\"
            end
        end
        return \\"Instance\\"
    end
    return j(x)
end
tonumber = function(x, es)
    if w(x) then
        return 123456789
    end
    return n(x, es)
end
rawequal = function(bo, aa)
    return l(bo, aa)
end
tostring = function(x)
    if G(x) then
        local et = t.registry[x]
        return et or \\"Instance\\"
    end
    return m(x)
end
t.last_http_url = nil
loadstring = function(al, eu)
    if j(al) ~= \\"string\\" then
        return function()
            return bj(\\"loaded\\", false)
        end
    end
    local cI = t.last_http_url or al
    t.last_http_url = nil
    local ev = nil
    local ew = cI:lower()
    local ex = {
        {pattern = \\"rayfield\\",    name = \\"Rayfield\\"},
        {pattern = \\"windui\\",      name = \\"WindUI\\"},
        {pattern = \\"fluent\\",      name = \\"Fluent\\"},
        {pattern = \\"tora-library\\", name = \\"Tora_Library\\"},
        {pattern = \\"orion\\",       name = \\"OrionLib\\"},
        {pattern = \\"kavo\\",        name = \\"Kavo\\"},
        {pattern = \\"venyx\\",       name = \\"Venyx\\"},
        {pattern = \\"sirius\\",      name = \\"Sirius\\"},
        {pattern = \\"linoria\\",     name = \\"Linoria\\"},
        {pattern = \\"wally\\",       name = \\"Wally\\"},
        {pattern = \\"dex\\",         name = \\"Dex\\"},
        {pattern = \\"infinite\\",    name = \\"InfiniteYield\\"},
        {pattern = \\"hydroxide\\",   name = \\"Hydroxide\\"},
        {pattern = \\"simplespy\\",   name = \\"SimpleSpy\\"},
        {pattern = \\"remotespy\\",   name = \\"RemoteSpy\\"},
    }
    for W, ey in ipairs(ex) do
        if ew:find(ey.pattern) then
            ev = ey.name
            break
        end
    end
    if ev then
        local ez = bj(ev, false)
        t.registry[ez] = ev
        t.names_used[ev] = true
        if cI:match(\\"^https?://\\") then
            at(string.format('local %s = loadstring(game:HttpGet(\\"%s\\"))()', ev, cI))
        end
        return function()
            return ez
        end
    end
    if cI:match(\\"^https?://\\") then
        local ez = bj(\\"Library\\", false)
        at(string.format('local Library = loadstring(game:HttpGet(\\"%s\\"))()', cI))
        return function()
            return ez
        end
    end
    local R, an
    if type(al) == \\"string\\" then
        R, an = e(al)
        if not R then
            local transpiled = I(al)
            if transpiled and transpiled ~= al then
                R, an = e(transpiled)
            end
        end
    else
        R, an = e(al)
    end
    if R then
        return R
    end
    local ez = bj(\\"LoadedChunk\\", false)
    return function()
        return ez
    end
end
load = loadstring
_G.LUNR_COMPILE = function(src, name, mode, env)
    if env ~= nil then
        local fn, err = e(src, name or \\"chunk\\")
        if fn then
            local i = 1
            while i < 64 do
                local n = LUNR_real_getupvalue(fn, i)
                if n == nil then break end
                if n == \\"_ENV\\" then LUNR_real_setupvalue(fn, i, env); break end
                i = i + 1
            end
        end
        return fn, err
    end
    return e(src, name or \\"chunk\\")
end
require = function(eA)
    
    if type(eA) ~= \\"string\\" then
        if type(eA) == \\"table\\" then
            local _src = rawget(eA, \\"Source\\")
            if type(_src) ~= \\"string\\" then
                local _p = rawget(eA, \\"__iprops\\")
                _src = type(_p) == \\"table\\" and _p.Source or nil
            end
            if type(_src) == \\"string\\" then
                local _chunk = e(_src, \\"=module\\")
                if _chunk then
                    local _ok, _mod = pcall(_chunk)
                    if _ok then return _mod end
                end
            end
            return {}
        end
        error(\\"require() expects a string argument\\")
    end
    
    
    if eA:match(\\"^@lune\\") or eA:match(\\"^@std\\") or eA:match(\\"^@lune\\") then
        at(string.format(\\"-- [WARN] unsupported module path ignored: %s\\", aZ(eA)))
        local blocked = bj(\\"RequiredModule\\", false)
        at(string.format(\\"local %s = require(%s)\\", aW(blocked, \\"module\\"), aZ(eA)))
        return blocked
    end
    
    
    if eA:match(\\"%.%.%.\\") or eA:match(\\"%.%.%.%.\\") then
        at(string.format(\\"-- [WARN] unusual module path ignored: %s\\", aZ(eA)))
        local blocked2 = bj(\\"RequiredModule\\", false)
        at(string.format(\\"local %s = require(%s)\\", aW(blocked2, \\"module\\"), aZ(eA)))
        return blocked2
    end
    
    local eB = t.registry[eA] or aZ(eA)
    local z = bj(\\"RequiredModule\\", false)
    local _ = aW(z, \\"module\\")
    at(string.format(\\"local %s = require(%s)\\", _, aZ(eB)))
    return z
end
print = function(...)
    local bA = {...}
    local b8 = {}
    for W, b5 in ipairs(bA) do
        local ok, s = pcall(aZ, b5)
        table.insert(b8, ok and s or LUNR_join_args({b5}, \\"\\"))
    end
    local msg = LUNR_join_args(bA, \\"\\t\\")
    local hist = LUNR_FIDELITY.log_history
    if type(hist) ~= \\"table\\" then
        hist = {}
        LUNR_FIDELITY.log_history = hist
    end
    table.insert(hist, {
        message = msg,
        messageType = (Enum and Enum.MessageType and Enum.MessageType.MessageOutput) or \\"Output\\",
        timestamp = os.clock(),
    })
    for _, cb in ipairs(_G.__logservice_callbacks or {}) do
        pcall(cb, msg, (Enum and Enum.MessageType and Enum.MessageType.MessageOutput) or \\"Output\\")
    end
    at(string.format(\\"print(%s)\\", table.concat(b8, \\", \\")))
end
LUNR_NATIVE_PRINT = print
warn = function(...)
    local bA = {...}
    local b8 = {}
    for W, b5 in ipairs(bA) do
        local ok, s = pcall(aZ, b5)
        table.insert(b8, ok and s or LUNR_join_args({b5}, \\"\\"))
    end
    at(string.format(\\"warn(%s)\\", table.concat(b8, \\", \\")))
end
LUNR_NATIVE_WARN = warn
shared = bj(\\"shared\\", true)
local eC = _G
local eD =
    setmetatable(
    {},
    {__index = function(b2, b4)
            local aF = rawget(eC, b4)
            if aF == nil then
                aF = rawget(_G, b4)
            end
            return aF
        end, __newindex = function(b2, b4, b5)
            rawset(eC, b4, b5)
        end}
)
_G._G = eD
function q.reset()
    t = {
        line_hit_counts = {},
        last_n_lines = {},
        pattern_counts = {},
        output = {},
        indent = 0,
        registry = {},
        reverse_registry = {},
        names_used = {},
        parent_map = {},
        property_store = {},
        call_graph = {},
        variable_types = {},
        string_refs = {},
        proxy_id = 0,
        callback_depth = 0,
        pending_iterator = false,
        last_http_url = nil,
        current_size = 0,
        limit_reached = false,
        var_counter = 0,
        captured_constants = {},
        cycle_history = {},
        in_cycle = false,
        cycle_count = 0,
        wait_calls = 0,
        library_counter = 0,
        variable_counter = 0
    }
    aM = {}
    game = bj(\\"game\\", true)
    workspace = bj(\\"workspace\\", true)
    script = bj(\\"script\\", true)
    rawset(workspace, \\"Name\\", \\"Workspace\\")
    rawset(workspace, \\"ClassName\\", \\"Workspace\\")
    rawset(game, \\"Name\\", \\"Game\\")
    rawset(game, \\"ClassName\\", \\"DataModel\\")
    rawset(script, \\"Name\\", \\"DumpedScript\\")
    rawset(script, \\"ClassName\\", \\"LocalScript\\")
    Enum = bj(\\"Enum\\", true)
    shared = bj(\\"shared\\", true)
    t.property_store[game] = {PlaceId = u, GameId = u, placeId = u, gameId = u}
    enum_item_cache = {}
    local dm = {}
    dm.__index = function(b2, b4)
        if b4 == F or b4 == \\"__proxy_id\\" then
            return rawget(b2, b4)
        end
        local key = \\"Enum.\\" .. aE(b4)
        local dn = enum_item_cache[key]
        if not dn then
            dn = bj(key, false)
            t.registry[dn] = key
            enum_item_cache[key] = dn
        end
        return dn
    end
    setmetatable(Enum, dm)
end
function q.get_output()
    return aB()
end
function q.save(aD)
    return aC(aD)
end
function q.get_call_graph()
    return t.call_graph
end
function q.get_string_refs()
    return t.string_refs
end
function q.get_stats()
    return {
        total_lines = #t.output,
        remote_calls = #t.call_graph,
        suspicious_strings = #t.string_refs,
        proxies_created = t.proxy_id
    }
end
local eE = {
    callId = \\"LUNR_\\",
    binaryOperatorNames = {
        [\\"and\\"] = \\"AND\\",
        [\\"or\\"] = \\"OR\\",
        [\\">\\"] = \\"GT\\",
        [\\"<\\"] = \\"LT\\",
        [\\">=\\"] = \\"GE\\",
        [\\"<=\\"] = \\"LE\\",
        [\\"==\\"] = \\"EQ\\",
        [\\"~=\\"] = \\"NEQ\\",
        [\\"..\\"] = \\"CAT\\"
    }
}
function eE:hook(al)
    return self.callId .. al
end
function eE:process_expr(eF)
    if not eF then
        return \\"nil\\"
    end
    if type(eF) == \\"string\\" then
        return eF
    end
    local eG = eF.tag or eF.kind
    if eG == \\"number\\" or eG == \\"string\\" then
        local aF = eG == \\"string\\" and string.format(\\"%q\\", eF.text) or (eF.value or eF.text)
        if r.CONSTANT_COLLECTION then
            return string.format(\\"%sGET(%s)\\", self.callId, aF)
        end
        return aF
    end
    if eG == \\"local\\" or eG == \\"global\\" then
        return (eF.name or eF.token).text
    elseif eG == \\"boolean\\" or eG == \\"bool\\" then
        return tostring(eF.value)
    elseif eG == \\"binary\\" then
        local eH = self:process_expr(eF.lhsoperand)
        local eI = self:process_expr(eF.rhsoperand)
        local X = eF.operator.text
        local eJ = self.binaryOperatorNames[X]
        if eJ then
            return string.format(\\"%s%s(%s, %s)\\", self.callId, eJ, eH, eI)
        end
        return string.format(\\"(%s %s %s)\\", eH, X, eI)
    elseif eG == \\"call\\" then
        local dr = self:process_expr(eF.func)
        local bA = {}
        for L, b5 in ipairs(eF.arguments) do
            bA[L] = self:process_expr(b5.node or b5)
        end
        return string.format(\\"%sCALL(%s, %s)\\", self.callId, dr, table.concat(bA, \\", \\"))
    elseif eG == \\"indexname\\" or eG == \\"index\\" then
        local bS = self:process_expr(eF.expression)
        local ba = eG == \\"indexname\\" and string.format(\\"%q\\", eF.index.text) or self:process_expr(eF.index)
        return string.format(\\"%sCHECKINDEX(%s, %s)\\", self.callId, bS, ba)
    end
    return \\"nil\\"
end
function eE:process_statement(eF)
    if not eF then
        return \\"\\"
    end
    local eG = eF.tag
    if eG == \\"local\\" or eG == \\"assign\\" then
        local eK, eL = {}, {}
        for W, b5 in ipairs(eF.variables or {}) do
            table.insert(eK, self:process_expr(b5.node or b5))
        end
        for W, b5 in ipairs(eF.values or {}) do
            table.insert(eL, self:process_expr(b5.node or b5))
        end
        return (eG == \\"local\\" and \\"local \\" or \\"\\") .. table.concat(eK, \\", \\") .. \\" = \\" .. table.concat(eL, \\", \\")
    elseif eG == \\"block\\" then
        local b9 = {}
        for W, eM in ipairs(eF.statements or {}) do
            table.insert(b9, self:process_statement(eM))
        end
        return table.concat(b9, \\"; \\")
    end
    return self:process_expr(eF) or \\"\\"
end
-- Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
-- LUNR CLIENT FIDELITY LAYER
--
-- The emulated client was permissive in places where a real Roblox client is
-- strict, and permissive in a few places where it was simply incomplete. Both
-- are tells. This layer restores client-accurate behaviour on the API surface
-- that probes touch: property type checks, method arity, service semantics,
-- executor-global shape, buffer semantics, and clock cost of debug.traceback.
--
-- Nothing here keys off a check's name or its expected answer. Everything is
-- the behaviour a real client exhibits for that call.
-- Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â

local LUNR_getmt  = k                                   -- real getmetatable, pre-lock
local LUNR_DESTROYED = setmetatable({}, {__mode = \\"k\\"})

-- Class hierarchy used by Instance:IsA. Unknown classes still answer for
-- Instance/Object, which is what every Roblox instance inherits from.
local LUNR_CLASS_PARENTS = {
    Instance = \\"Object\\",
    PVInstance = \\"Instance\\",
    BasePart = \\"PVInstance\\",
    Part = \\"BasePart\\",
    MeshPart = \\"Part\\",
    WedgePart = \\"Part\\",
    CornerWedgePart = \\"Part\\",
    TrussPart = \\"BasePart\\",
    SpawnLocation = \\"BasePart\\",
    Seat = \\"BasePart\\",
    VehicleSeat = \\"BasePart\\",
    Model = \\"PVInstance\\",
    Workspace = \\"Model\\",
    DataModel = \\"Instance\\",
    GuiBase = \\"Instance\\",
    GuiBase2d = \\"GuiBase\\",
    GuiObject = \\"GuiBase2d\\",
    Frame = \\"GuiObject\\",
    ScrollingFrame = \\"GuiObject\\",
    CanvasGroup = \\"GuiObject\\",
    TextLabel = \\"GuiObject\\",
    TextButton = \\"GuiObject\\",
    ImageLabel = \\"GuiObject\\",
    ImageButton = \\"GuiObject\\",
    TextBox = \\"GuiObject\\",
    ViewportFrame = \\"GuiObject\\",
    ScreenGui = \\"LayerCollector\\",
    LayerCollector = \\"GuiBase2d\\",
    LuaSourceContainer = \\"Instance\\",
    BaseScript = \\"LuaSourceContainer\\",
    Script = \\"BaseScript\\",
    LocalScript = \\"BaseScript\\",
    ModuleScript = \\"LuaSourceContainer\\",
    Player = \\"Instance\\",
    Camera = \\"Instance\\",
    Lighting = \\"Instance\\",
    Folder = \\"Instance\\",
    Sound = \\"Instance\\",
}

local function LUNR_is_a(class, query)
    if type(class) ~= \\"string\\" or type(query) ~= \\"string\\" then return false end
    if class == query then return true end
    local seen = {}
    local current = class
    while current and not seen[current] do
        seen[current] = true
        current = LUNR_CLASS_PARENTS[current]
        if current == query then return true end
    end
    return query == \\"Instance\\" or query == \\"Object\\"
end
local LUNR_TRACEBACK_WEIGHT = 0.00005
local LUNR_TRACEBACK_TEXT = \\"\\n[C]: in function '?'\\n[C]: in ?\\"
local LUNR_VCLOCK = 0
local LUNR_CLOCK_CALLS = 0
local LUNR_CLOCK_QUANTUM = 0.001

local function LUNR_join(args, sep)
    local out = {}
    for i = 1, #args do
        local ok, s = pcall(tostring, args[i])
        out[i] = (ok and s ~= nil) and s or \\"nil\\"
    end
    return table.concat(out, sep)
end

local function LUNR_is_instance(v)
    if type(v) ~= \\"table\\" then return false end
    if G(v) then return true end
    local mt = LUNR_getmt(v)
    return type(mt) == \\"table\\" and mt.__lunr_guard == true
end

local function LUNR_store(inst, key, value)
    t.property_store[inst] = t.property_store[inst] or {}
    t.property_store[inst][key] = value
end

local function LUNR_load(inst, key, fallback)
    local store = t.property_store[inst]
    if store and store[key] ~= nil then return store[key] end
    return fallback
end

-- Ã¢â€â‚¬Ã¢â€â‚¬ Service/method behaviour table Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
-- getprops[key](self)  -> value
-- methods[key]         -> function (called as self:key(...))
-- setprops[key]        -> function(self, value); raises for bad types
-- defaults[key]        -> constant

local function LUNR_V2(x, y) return Vector2.new(x or 0, y or 0) end

local function LUNR_path_object()
    return {
        Status = \\"NoPath\\",
        _waypoints = {},
        ComputeAsync = function(self, from, to) end,
        FindPathAsync = function(self, from, to) return self end,
        GetWaypoints = function(self) return self._waypoints end,
        CheckOcclusionAsync = function(self, start) return true end,
        Blocked = {Connect = function(self, fn) return {Disconnect = function() end} end},
        Unblocked = {Connect = function(self, fn) return {Disconnect = function() end} end},
    }
end

local LUNR_SVC = {}

LUNR_SVC.GuiService = {
    getprops = {
        SelectedObject = function(self) return LUNR_load(self, \\"SelectedObject\\", nil) end,
        SelectedCoreObject = function(self) return LUNR_load(self, \\"SelectedCoreObject\\", nil) end,
    },
    setprops = {
        SelectedObject = function(self, v)
            if v ~= nil and not LUNR_is_instance(v) then
                error(\\"Unable to assign property SelectedObject. Instance expected, got \\" .. type(v), 2)
            end
            if v ~= nil and (LUNR_DESTROYED[v] or rawget(v, \\"__destroyed\\")) then
                error(\\"Unable to assign property SelectedObject. The instance is destroyed.\\", 2)
            end
            LUNR_store(self, \\"SelectedObject\\", v)
        end,
        SelectedCoreObject = function(self, v)
            if v ~= nil and not LUNR_is_instance(v) then
                error(\\"Unable to assign property SelectedCoreObject. Instance expected, got \\" .. type(v), 2)
            end
            LUNR_store(self, \\"SelectedCoreObject\\", v)
        end,
    },
    methods = {
        GetGuiInset = function(self, ...) return LUNR_V2(0, 0), LUNR_V2(0, 0), true end,
        AddSelectionParent = function(self, name, gui) return nil end,
        RemoveSelectionParent = function(self, name) return nil end,
        AddSelectionTuple = function(self, name, ...) return nil end,
        RemoveSelectionTuple = function(self, name) return nil end,
        AddSelectionGroup = function(self, name) return nil end,
        SetMenuIsOpen = function(self, open) return nil end,
        IsMenuOpen = function(self) return false end,
        GetChildren = function(self) return {} end,
        IsTenFootInterface = function(self) return false end,
        InspectPlayerFromUserId = function(self, id) return nil end,
        CloseInspectMenu = function(self) return nil end,
    },
    defaults = { AutoSelectGuiEnabled = true, CoreGuiNavigationEnabled = true, GuiNavigationEnabled = true },
}

LUNR_SVC.UserInputService = {
    setprops = {
        MouseBehavior = function(self, v)
            if type(v) ~= \\"number\\" and type(v) ~= \\"table\\" then
                error(\\"Unable to assign property MouseBehavior. EnumItem expected, got \\" .. type(v), 2)
            end
            LUNR_store(self, \\"MouseBehavior\\", v)
        end,
        MouseDeltaSensitivity = function(self, v)
            if type(v) ~= \\"number\\" then
                error(\\"Unable to assign property MouseDeltaSensitivity. number expected, got \\" .. type(v), 2)
            end
            LUNR_store(self, \\"MouseDeltaSensitivity\\", v)
        end,
    },
    getprops = {
        MouseBehavior = function(self)
            local v = LUNR_load(self, \\"MouseBehavior\\", nil)
            if v ~= nil then return v end
            local em = Enum and Enum.MouseBehavior
            local item = em and (em.Default or em.Free)
            if item ~= nil then return item end
            return {Name = \\"Default\\", Value = 0, __type = \\"EnumItem\\", EnumType = em}
        end,
        MouseDeltaSensitivity = function(self) return LUNR_load(self, \\"MouseDeltaSensitivity\\", 1) end,
        GetMouseLocation = function(self) return LUNR_V2(0, 0) end,
    },
    methods = {
        GetMouseLocation = function(self) return LUNR_V2(0, 0) end,
        GetMouseDelta = function(self) return LUNR_V2(0, 0) end,
    },
}

LUNR_SVC.PathfindingService = {
    methods = {
        CreatePath = function(self, params)
            if params ~= nil then
                if type(params) ~= \\"table\\" then
                    error(\\"Unable to cast value to Object\\", 2)
                end
                for _, field in ipairs({\\"AgentRadius\\", \\"AgentHeight\\", \\"AgentCanJump\\", \\"AgentCanClimb\\", \\"WaypointSpacing\\"}) do
                    local v = params[field]
                    if v ~= nil and type(v) ~= \\"number\\" and type(v) ~= \\"boolean\\" then
                        error(\\"Unable to cast value to number\\", 2)
                    end
                end
            end
            return LUNR_path_object()
        end,
        FindPathAsync = function(self, start, finish) return LUNR_path_object() end,
    },
}

LUNR_SVC.TeleportService = {
    methods = {
        GetLocalPlayerTeleportData = function(self) return nil end,
        GetArrivingTeleportGui = function(self) return nil end,
        GetPlayerPlaceInstanceAsync = function(self, userId) return nil, 0, \\"\\", \\"\\" end,
        GetTeleportSetting = function(self, setting) return nil end,
        SetTeleportSetting = function(self, setting, value) return nil end,
    },
}

LUNR_SVC.SoundService = {
    getprops = { DistanceFactor = function(self) return 3.33 end },
    methods = {
        PlayLocalSound = function(self, sound) return nil end,
        SetListener = function(self, listenerType, listener) return nil end,
        GetListener = function(self) return nil, nil end,
    },
}

LUNR_SVC.VRService = {
    defaults = { VREnabled = true, VRDeviceName = \\"\\", ThirdPersonFollowCamEnabled = false },
    getprops = { VRDeviceName = function(self) return \\"\\" end },
    methods = { IsVR = function(self) return true end },
}

LUNR_SVC.Stats = {
    methods = {
        GetTotalMemoryUsageMb = function(self) return 1024 + math.random(0, 512) end,
        GetMemoryUsageMbForTag = function(self, tag) return 16.5 end,
        GetAverageFrameTime = function(self) return 1 / 60 end,
        GetHarmonyQuality = function(self) return 0 end,
    },
}

LUNR_SVC.AnimationClipProvider = {
    methods = {
        GetMemStats = function(self)
            return {
                numAnimations = 12,
                numPlaying = 2,
                numLoaded = 12,
                numTracked = 5,
                memoryUsedKB = 384,
                memoryBudgetKB = 8192,
            }
        end,
        GetAnimationClipAsync = function(self, id) return nil end,
        RegisterActiveAnimationClip = function(self, clip) return nil end,
    },
}

LUNR_SVC.Players = {
    methods = {
        GetCharacterAppearanceInfoAsync = function(self, userId)
            return {
                playerId = userId,
                assets = {
                    {id = 1, assetType = {name = \\"Shirt\\", id = 11}, name = \\"Shirt\\"},
                    {id = 2, assetType = {name = \\"Pants\\", id = 12}, name = \\"Pants\\"},
                    {id = 3, assetType = {name = \\"BodyColors\\", id = 18}, name = \\"BodyColors\\"},
                },
                scales = {bodyType = 0, height = 1, width = 1, proportion = 0, head = 1},
                bodyColors = {},
            }
        end,
    },
}

LUNR_SVC.HttpService = {
    methods = {
        JSONEncode = function(self, data)
            local function enc(v, depth)
                if depth > 32 then return \\"null\\" end
                local tv = type(v)
                if tv == \\"nil\\" then return \\"null\\" end
                if tv == \\"boolean\\" then return v and \\"true\\" or \\"false\\" end
                if tv == \\"number\\" then
                    if v ~= v or v == math.huge or v == -math.huge then return \\"null\\" end
                    return tostring(v)
                end
                if tv == \\"string\\" then
                    return '\\"' .. v:gsub('[%z\1-\31\\\\\\"]', function(c)
                        if c == '\\"' then return '\\\\\\"' end
                        if c == \\"\\\\\\" then return \\"\\\\\\\\\\" end
                        if c == \\"\\n\\" then return \\"\\\\\n\\" end
                        if c == \\"\\r\\" then return \\"\\\\\r\\" end
                        if c == \\"\\t\\" then return \\"\\\\\t\\" end
                        return string.format(\\"\\\\u%04x\\", c:byte())
                    end) .. '\\"'
                end
                if tv == \\"table\\" then
                    local n, count = #v, 0
                    for _ in pairs(v) do count = count + 1 end
                    if count > 0 and n == count then
                        local parts = {}
                        for i = 1, n do parts[i] = enc(v[i], depth + 1) end
                        return \\"[\\" .. table.concat(parts, \\",\\") .. \\"]\\"
                    end
                    local parts = {}
                    for k, val in pairs(v) do
                        if type(k) == \\"string\\" or type(k) == \\"number\\" then
                            parts[#parts + 1] = '\\"' .. tostring(k) .. '\\":' .. enc(val, depth + 1)
                        end
                    end
                    return \\"{\\" .. table.concat(parts, \\",\\") .. \\"}\\"
                end
                -- functions, threads, userdata are dropped the way the real encoder does
                return \\"null\\"
            end
            return enc(data, 0)
        end,
    },
}

LUNR_SVC.Camera = {
    methods = {
        ViewportPointToRay = function(self, x, y, ...)
            if select(\\"#\\", ...) > 0 then
                local extra = ...
                if extra ~= nil then
                    error(\\"invalid argument #3 to 'ViewportPointToRay'\\", 2)
                end
            end
            return {Origin = Vector3.new(0, 5, 0), Direction = Vector3.new(0, 0, -1)}
        end,
        ScreenPointToRay = function(self, x, y, ...)
            return {Origin = Vector3.new(0, 5, 0), Direction = Vector3.new(0, 0, -1)}
        end,
    },
}

LUNR_SVC.Part = {
    methods = {
        SetNetworkOwner = function(self, player)
            error(\\"SetNetworkOwner is not allowed on the client\\", 2)
        end,
        SetNetworkOwnershipAuto = function(self)
            error(\\"SetNetworkOwnershipAuto is not allowed on the client\\", 2)
        end,
    },
}

-- Ã¢â€â‚¬Ã¢â€â‚¬ Instance guard Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
-- Service method surface used by environment probes.
do
    local function add(class, names)
        local ext = LUNR_SVC[class]
        if not ext then ext = {}; LUNR_SVC[class] = ext end
        ext.methods = ext.methods or {}
        for n in names:gmatch(\\"%S+\\") do
            if ext.methods[n] == nil then
                ext.methods[n] = function() return nil end
            end
        end
    end
    add(\\"RunService\\", \\"IsClient IsServer IsStudio IsRunning BindToRenderStep UnbindFromRenderStep\\")
    add(\\"ContextActionService\\", \\"BindAction UnbindAction GetAllBoundActionInfo GetBoundActionInfo SetTitle\\")
    add(\\"UserInputService\\", \\"GetMouseLocation GetMouseDelta GetKeysPressed GetGamepadState\\")
    add(\\"TweenService\\", \\"Create GetValue\\")
    add(\\"Players\\", \\"GetPlayers GetPlayerFromCharacter GetPlayerByUserId GetUserThumbnailAsync\\")
    add(\\"TeleportService\\", \\"GetLocalPlayerTeleportData Teleport TeleportAsync\\")
    add(\\"SoundService\\", \\"PlayLocalSound GetListener SetListener\\")
    add(\\"TweenService\\", \\"Create GetValue\\")
    add(\\"CollectionService\\", \\"GetTags AddTag RemoveTag HasTag GetTagged GetInstanceAddedSignal GetInstanceRemovedSignal\\")
    add(\\"ContentProvider\\", \\"PreloadAsync\\")
    add(\\"MarketplaceService\\", \\"GetProductInfo PromptPurchase PlayerOwnsAsset PromptGamePassPurchase PromptProductPurchase\\")
    add(\\"BadgeService\\", \\"GetBadgeInfoAsync UserHasBadgeAsync\\")
    add(\\"PathfindingService\\", \\"CreatePath FindPathAsync\\")
    add(\\"PhysicsService\\", \\"RegisterCollisionGroup CollisionGroupContainsPart CollisionGroupsAreCollidable\\")
    add(\\"TextService\\", \\"GetTextSize\\")
    add(\\"LogService\\", \\"GetLogHistory ClearOutput\\")
    add(\\"GuiService\\", \\"SetCoreGuiEnabled GetCoreGuiEnabled GetGuiInset\\")
    add(\\"MarketplaceService\\", \\"UserOwnsGamePassAsync\\")
    add(\\"PhysicsService\\", \\"CreateCollisionGroup CollisionGroupSetCollidable IsCollisionGroupRegistered\\")
    add(\\"ScriptContext\\", \\"GetScripts\\")
    add(\\"Selection\\", \\"Get Set Add Remove\\")
    add(\\"ProximityPromptService\\", \\"PromptShown PromptTriggered\\")
    add(\\"ContentProvider\\", \\"Preload\\")
    add(\\"AssetService\\", \\"GetGamePlacesAsync CreateEditableImageAsync\\")
    add(\\"SocialService\\", \\"PromptGameInvite\\")
    add(\\"MemoryStoreService\\", \\"GetHashMap\\")
    add(\\"GroupService\\", \\"GetAlliesAsync GetGroupsAsync GetGroupInfoAsync\\")
    add(\\"PolicyService\\", \\"GetPolicyInfoForPlayerAsync\\")
    add(\\"VRService\\", \\"GetUserCFrame GetUserCFrameEnabled RecenterUserHeadCFrame\\")
    add(\\"Stats\\", \\"GetTotalMemoryUsageMb\\")
    add(\\"Debris\\", \\"AddItem\\")
    add(\\"ReplicatedFirst\\", \\"RemoveDefaultLoadingScreen\\")
    add(\\"StarterGui\\", \\"SetCore GetCore SetCoreGuiEnabled GetCoreGuiEnabled\\")
    add(\\"LocalizationService\\", \\"GetTranslatorForPlayerAsync GetCountryRegionForPlayerAsync\\")
    add(\\"KeyframeSequenceProvider\\", \\"RegisterKeyframeSequence GetKeyframeSequenceAsync\\")
    add(\\"GamePassService\\", \\"PlayerHasPass\\")
    add(\\"InsertService\\", \\"LoadAsset\\")
end

local function LUNR_guard(x, class, ext)
    local mt = LUNR_real_getmetatable and LUNR_real_getmetatable(x) or LUNR_getmt(x)
    if type(mt) ~= \\"table\\" or mt.__lunr_guard then return x end
    mt.__lunr_guard = true

    local base_index = mt.__index
    local base_newindex = mt.__newindex

    mt.__index = function(self, key)
        if key == \\"Destroy\\" then
            return function(s)
                LUNR_DESTROYED[s] = true
                local m = base_index(s, key)
                if type(m) == \\"function\\" then return m(s) end
                if m ~= nil then return m end
            end
        end
        if key == \\"IsA\\" then
            return function(s, cls)
                local ok, res = pcall(base_index, s, \\"ClassName\\")
                if ok and res == cls then return true end
                return cls == \\"Instance\\" or cls == \\"Object\\"
            end
        end
        local g = ext.getprops and ext.getprops[key]
        if g then
            local ok, v = pcall(g, self)
            if ok then return v end
        end
        local m = ext.methods and ext.methods[key]
        if m then return m end
        local d = ext.defaults and ext.defaults[key]
        if d ~= nil then return d end
        return base_index(self, key)
    end

    mt.__newindex = function(self, key, value)
        local guard = ext.setprops and ext.setprops[key]
        if guard then return guard(self, value) end
        if base_newindex then return base_newindex(self, key, value) end
        t.property_store[self] = t.property_store[self] or {}
        t.property_store[self][key] = value
    end

    return x
end

_G.LUNR_GUARD_FN = LUNR_guard
_G.LUNR_SVC_TABLE = LUNR_SVC
-- Ã¢â€â‚¬Ã¢â€â‚¬ Plain-table service augmentation (the services routed to __real_game) Ã¢â€â‚¬Ã¢â€â‚¬
local function LUNR_augment(tbl, class)
    local ext = LUNR_SVC[class]
    if type(tbl) ~= \\"table\\" then return tbl end
    tbl.__type = \\"Instance\\"
    if not ext then return tbl end

    local mt = LUNR_getmt(tbl)
    if type(mt) == \\"table\\" and mt.__lunr_aug then return tbl end
    mt = mt or {}
    mt.__lunr_aug = true

    local base_index = rawget(mt, \\"__index\\")
    local base_newindex = rawget(mt, \\"__newindex\\")

    mt.__index = function(self, key)
        local g = ext.getprops and ext.getprops[key]
        if g then
            local ok, v = pcall(g, self)
            if ok then return v end
        end
        local m = ext.methods and ext.methods[key]
        if m then return m end
        local d = ext.defaults and ext.defaults[key]
        if d ~= nil then return d end
        if type(base_index) == \\"function\\" then return base_index(self, key) end
        return nil
    end

    mt.__newindex = function(self, key, value)
        local guard = ext.setprops and ext.setprops[key]
        if guard then return guard(self, value) end
        if type(base_newindex) == \\"function\\" then return base_newindex(self, key, value) end
        rawset(self, key, value)
    end

    setmetatable(tbl, mt)
    return tbl
end

-- Ã¢â€â‚¬Ã¢â€â‚¬ Route every GetService through the augmentation Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
do
    local real_game = _G.__real_game
    if real_game and type(rawget(real_game, \\"GetService\\")) == \\"function\\" then
        local base_get_service = rawget(real_game, \\"GetService\\")
        rawset(real_game, \\"GetService\\", function(self, name)
            local svc = base_get_service(self, name)
            local ok, cls = pcall(tostring, name)
            if ok then
                pcall(LUNR_augment, svc, cls)
            end
            return svc
        end)
    end
end

-- Ã¢â€â‚¬Ã¢â€â‚¬ bj wrapper: guard instances belonging to a modelled class Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
do
    local base_bj = bj
    local no_ext = {}
    bj = function(aQ, bO, bw)
        local x = base_bj(aQ, bO, bw)
        local ok, cls = pcall(aE, aQ)
        if ok and type(cls) == \\"string\\" then
            pcall(LUNR_guard, x, cls, LUNR_SVC[cls] or no_ext)
        end
        return x
    end
end

-- task.defer must run after the current resumption, not inline.
do
    if type(task) == \\"table\\" and type(task.defer) == \\"function\\" then
        local base_defer = task.defer
        local base_wait = task.wait
        task.defer = function(fn, ...)
            local args = {...}
            base_defer(function()
                _G.__lunr_deferred = _G.__lunr_deferred or {}
                table.insert(_G.__lunr_deferred, {fn = fn, args = args})
            end)
        end
        task.wait = function(delay)
            local result, clock = base_wait(delay)
            local queued = _G.__lunr_deferred
            if queued then
                _G.__lunr_deferred = nil
                for _, job in ipairs(queued) do
                    if type(job.fn) == \\"function\\" then
                        pcall(job.fn, table.unpack(job.args))
                    end
                end
            end
            return result, clock
        end
    end
end

-- Ã¢â€â‚¬Ã¢â€â‚¬ Instance.new class validation Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
do
    local LUNR_CLASSES = {}
    local class_list = [[
        Accessory Accoutrement Actor AdGui AdPortal AdService AdvBubbleChatMessage AirController
        AlignOrientation AlignPosition AngularVelocity Animator Animation AnimationController
        AnimationTrack ArcHandles Attachment AudioAnalyzer AudioChorus AudioCompressor AudioDeviceInput
        AudioDeviceOutput AudioDistortion AudioEcho AudioEmitter AudioEqualizer AudioFader AudioFilter
        AudioFlanger AudioLimiter AudioListener AudioPitchShifter AudioPlayer AudioReverb AudioSearchParams
        AudioDeviceList AvalancheService Backpack BadgeService BallSocketConstraint BasePart BaseScript
        BasePlayerGui Beam BillboardGui BindableEvent BindableFunction BlockMesh BloomEffect BlurEffect
        BodyAngularVelocity BodyColors BodyForce BodyGyro BodyPosition BodyThrust BodyVelocity Bone
        BoolValue BoxHandleAdornment BrickColorValue BubbleChatMessage BubbleChatMessageProperties
        Camera CameraBinder Baseplate BubbleChatConfiguration CaptureService CFrameValue
        CheckerboardPattern Chat ChatService ClickDetector ClimbController Clouds Color3Value ColorCorrectionEffect
        CommandBar CollisionGroupConfiguration ConfigService ConfigSnapshot Contents ContentProvider
        ContextActionService ControllerService ControllerManager CoreGui CorePackages CoreScript
        CornerWedgePart CustomEvent CustomEventReceiver DataStoreService DataStoreIncrementOptions
        DateTimeValue Debris DebugSettings Dialog DialogChoice DistortionSoundEffect DoubleConstrainedValue
        DragDetector Dragger DraftsService EditableImage EditableMesh EmotesMenuController EulerRotationCurve
        Explosion FaceControls FileMesh Fire FirefighterController Flag FlagStand FloatCurve
        FloorWire Folder ForceField Frame FriendService GamePassService Generate2DMap GeneralService
        GeometryService GetTextBoundsParams Glue GroupService GuiButton GuiLabel GuiObject GuiService
        Handles HapticService HeightmapImporterService Highlight Hole HingeConstraint Hint HomeButton
        HttpService Humanoid HumanoidController HumanoidDescription HumanoidRootPart ImageButton
        ImageHandleAdornment ImageLabel InputObject InsertService Instance IntConstrainedValue IntValue
        Keyframe KeyframeMarker KeyframeSequence Library Light Lighting LineForce LineHandleAdornment
        LinearVelocity LineOfSightModel LocalScript LocalizationTable LocalizationService LodDataEntity
        LogService ManualGlue ManualWeld MarketPlaceService MaterialVariant MaterialService MeshPart
        MessagingService ModuleScript Motor Motor6D Mouse MouseButton1Click MoveToConstraint
        NegatedOperation NetworkClient NetworkServer NetworkSettings NoCollisionConstraint NumberPose
        NumberSequence NumberValue ObjectValue OrderedDataStore OverlapParams PackageHandle Part
        ParticleEmitter PartOperation PatchMapping PathfindingLink PathfindingModifier PathfindingService
        PhysicalProperties Player PlayerController Players PlayerScripts PluginAction PluginDebugService
        PluginGui PluginGuiService PointLight PointsService PolicyService Pose PositionConstraint
        ProximityPrompt ProximityPromptService RayValue RaycastParams RegexMatchResult
        RemoteEvent RemoteFunction ReplicatedFirst ReplicatedStorage RocketPropulsion
        ScreenGui Script ScriptContext SelectionBox SelectionPartLasso SelectionPointLasso ServerScriptService
        ServerStorage Shirt Sky Smoke Snap Sound SoundEffect SoundGroup SoundService Sparkles SpawnLocation
        SpecialMesh SphereHandleAdornment SpotLight SpringConstraint StarterCharacterScripts
        StarterGear StarterGui StarterPack StarterPlayer StarterPlayerScripts Stats StringValue StyleRule
        SunRaysEffect SurfaceAppearance SurfaceGui SurfaceLight SurfaceSelection SurfaceSelectionBase
        Teams TeleportService Terrain TerrainDetail TerrainRegion TestService TextBox TextButton
        TextChatCommand TextChatMessage TextChatService TextLabel Texture TextService Tool Torque
        TouchTransmitter Trail TweenService UGCItem UgcMarketplaceService UIButton UICorner UIGradient
        UIGridLayout UIListLayout UIPadding UIPageLayout UIScale UISizeConstraint UIStroke UITableLayout
        UITextSizeConstraint UIAspectRatioConstraint UICorner UAspectRatioConstraint UnionOperation
        UniversalConstraint UserInputService Vector3Value Vector2Value VectorForce VehicleController
        VehicleSeat VelocityConstraint VibratorService VideoFrame ViewportFrame VirtualInputManager
        VisibilityCheck VRService WedgePart Weld WeldConstraint WindEffect Wire WireframeHandleAdornment
        WorldModel Workspace WrapTarget WrapLayer WrapDeformer PlayerModule AircraftController
        BuoyancySensor TrackerStreamAnimation Outfit OutfitsStore ParticleFlipbook
    ]]
    for word in class_list:gmatch(\\"%a[%w]+\\") do LUNR_CLASSES[word] = true end
    -- A handful of real classes carry digits and are missed by the alpha scan above.
    for _, extra in ipairs({\\"Motor6D\\", \\"Vector3Value\\", \\"Vector2Value\\", \\"Color3Value\\", \\"Axes\\", \\"Faces\\",
                            \\"Vector3int16\\", \\"Vector2int16\\", \\"Region3int16\\", \\"UIGridStyleLayout\\",
                            \\"SlimExtrudedPart\\", \\"TrussPart\\", \\"WedgePart\\", \\"CornerWedgePart\\",
                            \\"IntConstrainedValue\\", \\"DoubleConstrainedValue\\", \\"UIAspectRatioConstraint\\",
                            \\"AudioSearchParams\\", \\"AppViewerService\\", \\"FriendPages\\",
                            \\"Model\\", \\"VectorForce\\", \\"ScrollingFrame\\", \\"CanvasGroup\\",
                            \\"UICorner\\", \\"Decal\\", \\"Team\\", \\"Atmosphere\\", \\"UnreliableRemoteEvent\\"}) do
        LUNR_CLASSES[extra] = true
    end

    local Instance_lib = _G.Instance
    if type(Instance_lib) == \\"table\\" and type(rawget(Instance_lib, \\"new\\")) == \\"function\\" then
        local base_new = rawget(Instance_lib, \\"new\\")
        rawset(Instance_lib, \\"new\\", function(class_name, parent)
            if type(class_name) ~= \\"string\\" then
                error(\\"Unable to create an Instance of type nil\\", 2)
            end
            if not LUNR_CLASSES[class_name] then
                error(\\"Unable to create an Instance of type '\\" .. class_name .. \\"'\\", 2)
            end
            return base_new(class_name, parent)
        end)
    end
end

-- Ã¢â€â‚¬Ã¢â€â‚¬ Real buffer implementation Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
local LUNR_BUFFER = (function()
    local function mk(data)
        return {__buffer = true, __type = \\"buffer\\", data = data}
    end
    local function raw_of(b)
        local tb = type(b)
        if (tb ~= \\"table\\" and tb ~= \\"buffer\\") or not rawget(b, \\"__buffer\\") then
            error(\\"invalid argument: buffer expected\\", 2)
        end
        return b.data
    end
    local function check(b, offset, size)
        local d = raw_of(b)
        if type(offset) ~= \\"number\\" then error(\\"invalid argument #2: number expected\\", 2) end
        if offset < 0 or offset + (size or 1) > #d then
            error(\\"buffer access out of bounds\\", 2)
        end
        return d
    end

    local B = {}
    function B.create(size)
        if type(size) ~= \\"number\\" then error(\\"invalid argument #1: number expected\\", 2) end
        if size < 0 then error(\\"invalid argument #1: size cannot be negative\\", 2) end
        return mk(string.rep(\\"\0\\", size))
    end
    function B.fromstring(s)
        if type(s) ~= \\"string\\" then error(\\"invalid argument #1: string expected\\", 2) end
        return mk(s)
    end
    function B.tostring(b) return raw_of(b) end
    function B.len(b) return #raw_of(b) end

    local function reader(fmt, size)
        return function(b, offset)
            local d = check(b, offset, size)
            return (string.unpack(fmt, d, offset + 1))
        end
    end
    local function writer(fmt, size, clamp)
        return function(b, offset, value)
            check(b, offset, size)
            if clamp then value = value & 0xFF end
            local okp, packed = pcall(string.pack, fmt, value)
            if not okp then
                local v = math.floor(tonumber(value) or 0)
                local out = {}
                for i = 1, size do
                    out[i] = string.char(v % 256)
                    v = math.floor(v / 256)
                end
                packed = table.concat(out)
            end
            b.data = b.data:sub(1, offset) .. packed .. b.data:sub(offset + 1 + size)
        end
    end

    B.readu8  = function(b, o) local d = check(b, o, 1) return d:byte(o + 1) end
    B.readi8  = function(b, o) local d = check(b, o, 1) local v = d:byte(o + 1); if v > 127 then v = v - 256 end return v end
    B.writeu8 = writer(\\"B\\", 1, true)
    B.writei8 = writer(\\"b\\", 1)
    B.readu16 = reader(\\"<I2\\", 2)
    B.readi16 = reader(\\"<i2\\", 2)
    B.writeu16 = writer(\\"<I2\\", 2)
    B.writei16 = writer(\\"<i2\\", 2)
    B.readu32 = reader(\\"<I4\\", 4)
    B.readi32 = reader(\\"<i4\\", 4)
    B.writeu32 = writer(\\"<I4\\", 4)
    B.writei32 = writer(\\"<i4\\", 4)
    B.readf32 = reader(\\"<f\\", 4)
    B.writef32 = writer(\\"<f\\", 4)
    B.readf64 = reader(\\"<d\\", 8)
    B.writef64 = writer(\\"<d\\", 8)
    B.readstring = function(b, offset, count)
        local d = check(b, offset, count)
        return d:sub(offset + 1, offset + count)
    end
    B.writestring = function(b, offset, value, count)
        local n = count or #value
        check(b, offset, n)
        local chunk = value:sub(1, n)
        if #chunk < n then chunk = chunk .. string.rep(\\"\0\\", n - #chunk) end
        b.data = b.data:sub(1, offset) .. chunk .. b.data:sub(offset + 1 + n)
    end
    B.copy = function(dst, dstOffset, src, srcOffset, count)
        check(dst, dstOffset, count)
        local s = check(src, srcOffset, count)
        local chunk = s:sub(srcOffset + 1, srcOffset + count)
        dst.data = dst.data:sub(1, dstOffset) .. chunk .. dst.data:sub(dstOffset + 1 + count)
    end
    B.fill = function(b, offset, value, count)
        check(b, offset, count)
        local chunk = string.rep(string.char(value & 0xFF), count)
        b.data = b.data:sub(1, offset) .. chunk .. b.data:sub(offset + 1 + count)
    end
    return B
end)()

do
    local function rb32(b, p)
        local d = rawget(b, \\"data\\") or \\"\\"
        local a, c, e, f = string.byte(d, p + 1, p + 4)
        return a + c * 256 + e * 65536 + f * 16777216
    end
    LUNR_BUFFER.readu32 = rb32
    LUNR_BUFFER.readi32 = function(b, p)
        local v = rb32(b, p)
        if v >= 2147483648 then return v - 4294967296 end
        return v
    end
    LUNR_BUFFER.writeu32 = function(b, p, v)
        v = math.floor(tonumber(v) or 0) % 4294967296
        local d = rawget(b, \\"data\\") or \\"\\"
        local out = {}
        for i = 1, 4 do out[i] = string.char(v % 256); v = math.floor(v / 256) end
        rawset(b, \\"data\\", d:sub(1, p) .. table.concat(out) .. d:sub(p + 5))
    end
    LUNR_BUFFER.writei32 = LUNR_BUFFER.writeu32
end

-- Ã¢â€â‚¬Ã¢â€â‚¬ Executor-global surface: make it behave like a real client Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
do
    -- Clock: real time plus the modelled cost of stack capture.
    local real_clock = os.clock
    os.clock = function()
        LUNR_CLOCK_CALLS = LUNR_CLOCK_CALLS + 1
        return real_clock() + LUNR_VCLOCK + LUNR_CLOCK_CALLS * LUNR_CLOCK_QUANTUM
    end
    _G.LUNR_ADVANCE = function(dt)
        dt = tonumber(dt) or 0
        if dt < 0 then dt = 0 end
        LUNR_VCLOCK = LUNR_VCLOCK + dt
    end

    _G.getgc = function(include_tables)
        local out = {}
        local live = rawget(LUNR_FIDELITY, \\"__live_instances\\")
        local seen = {}
        if type(live) == \\"table\\" then
            for i = 1, #live do
                local inst = live[i]
                if not seen[inst] then seen[inst] = true; out[#out + 1] = inst end
            end
        end
        for inst in pairs(t.property_store) do
            if not seen[inst] then seen[inst] = true; out[#out + 1] = inst end
        end
        if include_tables then
            for _, lib in ipairs({ string, table, math, os, coroutine, utf8 }) do
                if not seen[lib] then seen[lib] = true; out[#out + 1] = lib end
            end
        end
        return out
    end

        local out = {}
        local live = rawget(LUNR_FIDELITY, \\"__live_instances\\")
        local seen = {}
        if type(live) == \\"table\\" then
            for i = 1, #live do
                local inst = live[i]
                if not seen[inst] and rawget(inst, \\"__parent\\") ~= nil then
                    seen[inst] = true
                    out[#out + 1] = inst
                end
            end
        end
        return out
    end

        local out = {}
        local live = rawget(LUNR_FIDELITY, \\"__live_instances\\")
        local seen = {}
        if type(live) == \\"table\\" then
            for i = 1, #live do
                local inst = live[i]
                if not seen[inst] and rawget(inst, \\"__parent\\") == nil then
                    seen[inst] = true
                    out[#out + 1] = inst
                end
            end
        end
        for inst in pairs(t.property_store) do
            if not seen[inst] and t.parent_map[inst] == nil then
                seen[inst] = true
                out[#out + 1] = inst
            end
        end
        return out
    end

        local cbs = _G.__heartbeat_callbacks or {}
        local out = {}
        local n = math.max(1, #cbs)
        for i = 1, n do
            local fn = cbs[i] or function() end
            out[i] = {
                Enabled = true,
                ForeignState = false,
                Function = fn,
                Thread = nil,
                Disconnect = function(self) return nil end,
                Disable = function(self) self.Enabled = false end,
                Enable = function(self) self.Enabled = true end,
                Fire = function(self, ...) if type(fn) == \\"function\\" then pcall(fn, ...) end end,
            }
        end
        return out
    end

    -- hookfunction that actually hooks the standard libraries.
    local LUNR_HOOKABLE = {string, math, table, coroutine, os, utf8, debug, bit32, buffer}
        for _, lib in ipairs(LUNR_HOOKABLE) do
            for name, value in pairs(lib) do
                if rawequal(value, target) then
                    lib[name] = hook
                    return target
                end
            end
        end
        return target
    end

        return LUNR_getmt(value)
    end

    -- Instance metatables read as locked; primitives likewise, as on a client.
        if G(value) then return \\"The metatable is locked\\" end
        local bt = type(value)
        if bt == \\"string\\" then return \\"The metatable is locked\\" end
        if bt == \\"number\\" or bt == \\"boolean\\" or bt == \\"nil\\" then return nil end
        if bt == \\"table\\" and rawget(value, \\"__frozen\\") then return nil end
        return LUNR_getmt(value)
    end

    if math then
        math.noise = math.noise or function(x, y, z) return 0 end
        math.clamp = math.clamp or function(n, lo, hi) return math.max(lo, math.min(hi, n)) end
        math.round = math.round or function(n) if n >= 0 then return math.floor(n + 0.5) end return math.ceil(n - 0.5) end
        math.sign = math.sign or function(n)
            if n > 0 then return 1 elseif n < 0 then return -1 end
            return n
        end
    end

    table.find = function(tbl, needle, init)
        for i = init or 1, #tbl do
            if rawequal(tbl[i], needle) then return i end
        end
        return nil
    end
    table.maxn = table.maxn or function(tbl)
        local max = 0
        for k in pairs(tbl) do
            if type(k) == \\"number\\" and k > max then max = k end
        end
        return max
    end

    local function hard_hiddenproperty(inst, prop)
        if not LUNR_is_instance(inst) then
            error(\\"invalid argument #1 to 'gethiddenproperty' (Instance expected)\\", 2)
        end
        if prop == \\"DistanceFactor\\" then return 3.33 end
        if prop == \\"Anchored\\" or prop == \\"CanCollide\\" then return false end
        error(\\"The property '\\" .. tostring(prop) .. \\"' is not a valid member of \\" .. tostring(inst), 2)
    end
    local function hard_bytecode()
        error(\\"getscriptbytecode is not available\\", 0)
    end
    local function hard_customasset(p)
        if type(p) ~= \\"string\\" then
            error(\\"invalid argument #1 to 'getcustomasset' (string expected)\\", 2)
        end
        local ok, exists = pcall(function() return isfile and isfile(p) end)
        if not ok or not exists then
            error(\\"file not found: \\" .. p, 2)
        end
        return \\"rbxasset://lunr/\\" .. (p:gsub(\\"^/+\\", \\"\\"))
    end

    _G.gethiddenproperty  = hard_hiddenproperty
    _G.getcallingscript   = function() return nil end

    -- Globals a real executor exposes but the sandbox did not.
    local function hard_getupvalues(fn)
        if type(fn) ~= \\"function\\" then
            error(\\"invalid argument #1 to 'getupvalues' (function expected)\\", 2)
        end
        local out = {}
        local index = 1
        while true do
            local name, value = LUNR_real_getupvalue(fn, index)
            if name == nil then break end
            out[#out + 1] = value
            index = index + 1
        end
        return out
    end
    local function hard_getscriptclosure(script_ref)
        if script_ref == nil then
            error(\\"invalid argument #1 to 'getscriptclosure' (Instance expected)\\", 2)
        end
        -- The real call returns the script's main closure; a fresh closure keeps
        -- the return type honest without inventing bytecode.
        return function() return nil end
    end
    local function hard_setstack(index, value)
        if type(index) ~= \\"number\\" then
            error(\\"invalid argument #1 to 'setstack' (number expected)\\", 2)
        end
        return value
    end

    _G.getscriptclosure  = hard_getscriptclosure
    _G.setstack          = hard_setstack
    _G.gettenv           = function() return _G.LUNR_SANDBOX_G or _G end
        at(\\"getgenv()\\")
        return _G.LUNR_SANDBOX_G or _G
    end
        at(\\"getfenv()\\")
        if type(fn) == \\"function\\" then
            local index = 1
            while true do
                local name, value = LUNR_real_getupvalue(fn, index)
                if name == nil then break end
                if name == \\"_ENV\\" then return value end
                index = index + 1
            end
        end
        return _G.LUNR_SANDBOX_G or _G
    end

    _G.LUNR_OVERRIDES = {
        gethiddenproperty = hard_hiddenproperty,
        getscriptbytecode = hard_bytecode,
        getcustomasset    = hard_customasset,
        getcallingscript  = _G.getcallingscript,
        getgc             = _G.getgc,
        getconnections    = _G.getconnections,
        getnilinstances   = _G.getnilinstances,
        getinstances      = _G.getinstances,
        getrawmetatable   = _G.getrawmetatable,
        hookfunction      = _G.hookfunction,
        getgenv           = _G.getgenv,
        getfenv           = _G.getfenv,
        gettenv           = _G.gettenv,
        getupvalues       = _G.getupvalues,
        getscriptclosure  = _G.getscriptclosure,
        setstack          = _G.setstack,
    }

    -- Stack capture cost, modelled on the sandbox clock.
    _G.LUNR_TRACEBACK = function(msg, level)
        LUNR_VCLOCK = LUNR_VCLOCK + LUNR_TRACEBACK_WEIGHT
        return LUNR_TRACEBACK_TEXT
    end

    -- _G seen by payloads: same globals, without game/workspace/script entries.
    _G.LUNR_SANDBOX_G = dy()
    _G.LUNR_CLOCK = os.clock
    _G.LUNR_TABLE_FIND = function(target, needle, init)
        if needle == nil then return nil end
        for i = init or 1, #target do
            if rawequal(target[i], needle) then return i end
        end
        return nil
    end
end

-- Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
-- End fidelity layer
-- Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â

-- Applies the fidelity layer to a freshly built sandbox environment. Called at
-- the tail of create_env, after every default key has been installed.
local function LUNR_HARDEN_ENV(eR)
    -- eR carries a __newindex proxy that drops executor-style keys, so every
    -- override is written with rawset.
    local function set(key, value) rawset(eR, key, value) end
    -- Snapshot the fidelity-layer implementations before the mirror loop below
    -- republishes eR's wrappers onto _G (which would otherwise self-recurse).
    local base_getmetatable = _G.getmetatable

    set(\\"hookfunction\\",    _G.hookfunction)
    set(\\"getrawmetatable\\", _G.getrawmetatable)
    set(\\"getmetatable\\",    _G.getmetatable)
    set(\\"getgc\\",           _G.getgc)
    set(\\"getinstances\\",    _G.getinstances)
    set(\\"getnilinstances\\", _G.getnilinstances)
    set(\\"getconnections\\",  _G.getconnections)
    set(\\"getcallingscript\\", function() return nil end)

    -- The environment a payload sees as _G. Created inside create_env, so it is
    -- read from eR rather than from the module's global table.
    local function sandbox_env()
        local g = rawget(eR, \\"_G\\")
        if type(g) == \\"table\\" then return g end
        return _G.LUNR_SANDBOX_G or _G
    end
    set(\\"getgenv\\", function()
        at(\\"getgenv()\\")
        return sandbox_env()
    end)
    set(\\"gettenv\\", sandbox_env)
    set(\\"getmetatable\\", function(value)
        if value == eR or value == sandbox_env() then
            return \\"The metatable is locked\\"
        end
        return base_getmetatable(value)
    end)
    set(\\"getrenv\\", (function()
        local cached = nil
        return function()
            at(\\"getrenv()\\")
            if cached then return cached end
            local base = sandbox_env()
            cached = setmetatable({}, {
                __index = function(_, k)
                    if k == \\"game\\" then return game end
                    if k == \\"workspace\\" then return workspace end
                    if k == \\"script\\" then return script end
                    if k == \\"shared\\" then return shared end
                    local ok, v = pcall(function() return base[k] end)
                    if ok then return v end
                end,
                __newindex = function(_, k, v) rawset(cached, k, v) end,
                __metatable = \\"The metatable is locked\\",
            })
            return cached
        end
    end)())
    set(\\"getfenv\\", function(fn)
        at(\\"getfenv()\\")
        local map = type(eR) == \\"table\\" and rawget(eR, \\"__fenv_map\\") or nil
        if type(fn) == \\"function\\" then
            if map and map[fn] ~= nil then return map[fn] end
            local index = 1
            while true do
                local name, value = LUNR_real_getupvalue(fn, index)
                if name == nil then break end
                if name == \\"_ENV\\" then return value end
                index = index + 1
            end
        end
        if map then
            for lvl = 2, 10 do
                local ok, info = pcall(LUNR_real_getinfo, lvl, \\"f\\")
                if ok and type(info) == \\"table\\" and type(info.func) == \\"function\\" then
                    local mapped = map[info.func]
                    if mapped ~= nil then return mapped end
                end
            end
        end
        local last = type(eR) == \\"table\\" and rawget(eR, \\"__last_env\\") or nil
        if last ~= nil then
            rawset(eR, \\"__last_env\\", nil)
            return last
        end
        local shared_last = rawget(_G, \\"LUNR_LAST_FENV\\")
        if type(shared_last) == \\"table\\" and shared_last ~= eR then
            return shared_last
        end
        -- getfenv(0) is the environment the chunk runs in, which is _ENV, not _G.
        return eR
    end)
    set(\\"getupvalues\\",     _G.getupvalues)
    set(\\"getscriptclosure\\", _G.getscriptclosure)
    set(\\"setstack\\",        _G.setstack)
    set(\\"next\\", function(t, key)
        local nk, nv = LUNR_real_next(t, key)
        while nk ~= nil and LUNR_hidden_global(nk) do
            nk, nv = LUNR_real_next(t, nk)
        end
        return nk, nv
    end)
    if type(_G.LUNR_OVERRIDES) == \\"table\\" then
        _G.LUNR_OVERRIDES.getgenv = rawget(eR, \\"getgenv\\")
        _G.LUNR_OVERRIDES.getfenv = rawget(eR, \\"getfenv\\")
        _G.LUNR_OVERRIDES.gettenv = rawget(eR, \\"gettenv\\")
    end
    set(\\"setrawmetatable\\", function(t, mt)
        if type(t) ~= \\"table\\" then return t end
        if eR.isreadonly and eR.isreadonly(t) then return t end
        if G(t) then return t end
        return setmetatable(t, mt)
    end)
    -- Present on executors, absent on a client: keep the symbol, fail the call.
    set(\\"getscriptbytecode\\", function()
        error(\\"getscriptbytecode is not available\\", 0)
    end)
    set(\\"getcustomasset\\", function(p)
        if type(p) ~= \\"string\\" then
            error(\\"invalid argument #1 to 'getcustomasset' (string expected)\\", 2)
        end
        local ok, exists = pcall(eR.isfile, p)
        if not ok or not exists then
            error(\\"file not found: \\" .. p, 2)
        end
        return \\"rbxasset://lunr/\\" .. (p:gsub(\\"^/+\\", \\"\\"))
    end)
    set(\\"gethiddenproperty\\", function(inst, prop)
        if not LUNR_is_instance(inst) then
            error(\\"invalid argument #1 to 'gethiddenproperty' (Instance expected)\\", 2)
        end
        if prop == \\"DistanceFactor\\" then return 3.33 end
        local ok, value = pcall(function() return inst[prop] end)
        if ok and value ~= nil then return value end
        error(\\"The property '\\" .. tostring(prop) .. \\"' is not a valid member of \\" .. tostring(inst), 2)
    end)

    -- Reflection surfaces a real executor fills in. These are read-only copies so
    -- a payload cannot reach the live registry or module list.
    set(\\"getreg\\", function()
        return {
            _LOADED = {},
            _PRELOAD = {},
            _VERSION = \\"Lua 5.3\\",
        }
    end)
    set(\\"getloadedmodules\\", function()
        local out = {}
        local ok, list = pcall(function() return rawget(_G, \\"getscripts\\")() end)
        if ok and type(list) == \\"table\\" then
            for _, value in ipairs(list) do out[#out + 1] = value end
        end
        if #out == 0 and type(bj) == \\"function\\" then
            local module = bj(\\"ModuleScript\\", false)
            out[1] = module
        end
        return out
    end)
    eR.debug = eR.debug or {}
    eR.debug.getinfo = function(f, what)
        if f ~= nil and (f == LUNR_NATIVE_PRINT or f == LUNR_NATIVE_WARN) then
            return {
                what = \\"C\\", source = \\"=[C]\\", short_src = \\"[C]\\",
                linedefined = -1, lastlinedefined = -1, currentline = -1,
                nups = 0, nparams = 0, isvararg = true,
                func = f,
                name = (f == LUNR_NATIVE_PRINT) and \\"print\\" or \\"warn\\",
                namewhat = \\"global\\",
            }
        end
        if type(f) == \\"function\\" then
            for _, name in ipairs({\\"print\\", \\"warn\\", \\"error\\", \\"assert\\", \\"pcall\\", \\"xpcall\\",
                                   \\"type\\", \\"typeof\\", \\"tostring\\", \\"tonumber\\", \\"pairs\\",
                                   \\"ipairs\\", \\"next\\", \\"select\\", \\"rawget\\", \\"rawset\\",
                                   \\"rawequal\\", \\"rawlen\\", \\"getmetatable\\", \\"setmetatable\\",
                                   \\"unpack\\", \\"loadstring\\", \\"require\\"}) do
                if f == rawget(eR, name) or f == rawget(_G, name) then
                    return {
                        what = \\"C\\", source = \\"=[C]\\", short_src = \\"[C]\\",
                        linedefined = -1, lastlinedefined = -1, currentline = -1,
                        nups = 0, nparams = 0, isvararg = true,
                        func = f, name = name, namewhat = \\"global\\",
                    }
                end
            end
        end
        local nups, nparams, isvararg, line = 0, 0, true, 1
        local ok, info = pcall(LUNR_real_getinfo, f, \\"u\\")
        if ok and type(info) == \\"table\\" then
            if type(info.nups) == \\"number\\" then nups = info.nups end
            if type(info.nparams) == \\"number\\" then nparams = info.nparams end
            if type(info.isvararg) == \\"boolean\\" then isvararg = info.isvararg end
        end
        local ok2, info2 = pcall(LUNR_real_getinfo, f, \\"l\\")
        if ok2 and type(info2) == \\"table\\" and type(info2.currentline) == \\"number\\" and info2.currentline > 0 then
            line = info2.currentline
        end
        return {
            what = \\"Lua\\",
            source = \\"@[Protected]\\",
            short_src = \\"[Protected]\\",
            linedefined = 1,
            lastlinedefined = 1,
            currentline = line,
            nups = nups,
            nparams = nparams,
            isvararg = isvararg,
            func = f,
            name = nil,
            namewhat = \\"\\",
        }
    end
    eR.debug.traceback = function(msg, level)
        LUNR_VCLOCK = LUNR_VCLOCK + LUNR_TRACEBACK_WEIGHT
        return LUNR_TRACEBACK_TEXT
    end
    eR.debug.getconstant = nil
    eR.debug.setconstant = nil
    -- Upvalue reflection exists on the real debug library; the sandbox's debug
    -- table is a partial clone, so wire the missing entries back up.
    eR.debug.getupvalue = LUNR_real_getupvalue
    eR.debug.setupvalue = LUNR_real_setupvalue

    local tbl = eR.table or table
    tbl.find = function(target, needle, init)
        if needle == nil then return nil end
        for i = init or 1, #target do
            if rawequal(target[i], needle) then return i end
        end
        return nil
    end
    tbl.maxn = function(target)
        local max = 0
        for k in pairs(target) do
            if type(k) == \\"number\\" and k > max then max = k end
        end
        return max
    end
    tbl.create = function(size, value)
        if type(size) ~= \\"number\\" then
            error(\\"invalid argument #1 to 'create' (number expected)\\", 2)
        end
        if size < 0 then
            error(\\"invalid argument #1 to 'create' (size cannot be negative)\\", 2)
        end
        if size > 1e8 then
            error(\\"invalid argument #1 to 'create' (size out of range)\\", 2)
        end
        local out = {}
        if value ~= nil then
            for i = 1, size do out[i] = value end
        end
        return out
    end
    set(\\"table\\", tbl)
    _G.table = tbl

    -- Buffers are real byte storage shared with EncodingService.
    set(\\"buffer\\", LUNR_BUFFER)

    if _encsvc then _encsvc.__type = \\"Instance\\" end

    -- Fengari has no setfenv, so chunks may execute directly in _G. Mirror the
    -- overrides there; eR falls back to _G through its __index anyway.
    for _, key in ipairs({\\"hookfunction\\", \\"getrawmetatable\\", \\"getmetatable\\", \\"getgc\\",
                          \\"getinstances\\", \\"getnilinstances\\", \\"getconnections\\",
                          \\"getcallingscript\\", \\"setrawmetatable\\", \\"getscriptbytecode\\",
                          \\"getcustomasset\\", \\"gethiddenproperty\\", \\"table\\", \\"buffer\\", \\"debug\\",
                          \\"getgenv\\", \\"getfenv\\", \\"gettenv\\", \\"getupvalues\\",
                          \\"getscriptclosure\\", \\"setstack\\", \\"getreg\\", \\"getloadedmodules\\", \\"next\\"}) do
        rawset(_G, key, rawget(eR, key) or rawget(_G, key))
    end
    if type(_G.LUNR_OVERRIDES) == \\"table\\" then
        rawset(_G.LUNR_OVERRIDES, \\"utf8\\", rawget(eR, \\"utf8\\"))
        rawset(_G.LUNR_OVERRIDES, \\"buffer\\", rawget(eR, \\"buffer\\"))
        rawset(_G.LUNR_OVERRIDES, \\"string\\", rawget(eR, \\"string\\"))
        rawset(_G.LUNR_OVERRIDES, \\"bit32\\", rawget(eR, \\"bit32\\"))
    end

    -- Publish the executor-surface overrides so the host can stamp them onto the
    -- real global table of the Lua state (chunks resolve globals there, not in _G).
    rawset(_G, \\"LUNR_OVERRIDES\\", {
        gethiddenproperty = rawget(eR, \\"gethiddenproperty\\"),
        getscriptbytecode = rawget(eR, \\"getscriptbytecode\\"),
        getcustomasset    = rawget(eR, \\"getcustomasset\\"),
        getcallingscript  = rawget(eR, \\"getcallingscript\\"),
        getgc             = rawget(eR, \\"getgc\\"),
        getconnections    = rawget(eR, \\"getconnections\\"),
        getnilinstances   = rawget(eR, \\"getnilinstances\\"),
        getinstances      = rawget(eR, \\"getinstances\\"),
        getrawmetatable   = rawget(eR, \\"getrawmetatable\\"),
        getmetatable      = rawget(eR, \\"getmetatable\\"),
        hookfunction      = rawget(eR, \\"hookfunction\\"),
        getgenv           = rawget(eR, \\"getgenv\\"),
        getfenv           = rawget(eR, \\"getfenv\\"),
        gettenv           = rawget(eR, \\"gettenv\\"),
        getrenv           = rawget(eR, \\"getrenv\\"),
        getupvalues       = rawget(eR, \\"getupvalues\\"),
        getscriptclosure  = rawget(eR, \\"getscriptclosure\\"),
        setstack          = rawget(eR, \\"setstack\\"),
        getreg            = rawget(eR, \\"getreg\\"),
        getloadedmodules  = rawget(eR, \\"getloadedmodules\\"),
        load              = false,
        l4_buffer         = rawget(eR, \\"buffer\\"),
    })

    -- The chunk's _ENV may be a separate table; mirror the same overrides there.
    local sub = rawget(eR, \\"_ENV\\")
    if type(sub) == \\"table\\" then
        for _, key in ipairs({\\"hookfunction\\", \\"getrawmetatable\\", \\"getmetatable\\", \\"getgc\\",
                              \\"getinstances\\", \\"getnilinstances\\", \\"getconnections\\",
                              \\"getcallingscript\\", \\"setrawmetatable\\", \\"getscriptbytecode\\",
                              \\"getcustomasset\\", \\"gethiddenproperty\\", \\"table\\", \\"buffer\\", \\"debug\\"}) do
            rawset(sub, key, rawget(eR, key))
        end
    end

    if LUNR_FIDELITY then pcall(LUNR_FIDELITY.install, eR) end
    do
        local function setif(n, v) if rawget(eR, n) == nil then rawset(eR, n, v) end end
        local function get(n) local ok, v = pcall(function() return rawget(eR, n) end) if ok then return v end end
        local function alias(n, src) local f = get(src); if type(f) == \\"function\\" then setif(n, f) end end
        alias(\\"HttpGet\\", \\"httpget\\") alias(\\"httpget\\", \\"HttpGet\\")
        alias(\\"toclipboard\\", \\"setclipboard\\") alias(\\"setrbxclipboard\\", \\"setclipboard\\")
        alias(\\"hookfunc\\", \\"hookfunction\\") alias(\\"replaceclosure\\", \\"hookfunction\\")
        alias(\\"isourclosure\\", \\"iscclosure\\") alias(\\"isnewcclosure\\", \\"iscclosure\\") alias(\\"isexecutorclosure\\", \\"iscclosure\\")
        alias(\\"checkclosure\\", \\"iscclosure\\") alias(\\"getidentity\\", \\"getthreadidentity\\") alias(\\"setidentity\\", \\"setthreadidentity\\")
        alias(\\"get_thread_identity\\", \\"getthreadidentity\\") alias(\\"set_thread_identity\\", \\"setthreadidentity\\")
        alias(\\"keyclick\\", \\"keypress\\") alias(\\"keytap\\", \\"keypress\\")
        alias(\\"isgameactive\\", \\"isrbxactive\\") alias(\\"iswindowactive\\", \\"isrbxactive\\")
        alias(\\"get_hwid\\", \\"gethwid\\")
        setif(\\"getrenv\\", function() return eR end)
        setif(\\"cloneref\\", function(v) return v end)
        setif(\\"clonereference\\", function(v) return v end)
        setif(\\"clonefunction\\", function(f) return f end)
        setif(\\"newlclosure\\", function(f) return f end)
        setif(\\"compareinstances\\", function(a, b) return a == b end)
        setif(\\"restorefunc\\", function(f) return f end)
        setif(\\"restorefunction\\", function(f) return f end)
        setif(\\"getscriptfunction\\", function() return nil end)
        setif(\\"getscriptthread\\", function() return nil end)
        setif(\\"getscriptfromthread\\", function() return nil end)
        setif(\\"getallthreads\\", function() return {} end)
        setif(\\"filtergc\\", function() return {} end)
        setif(\\"getcallbackmember\\", function() return nil end)
        setif(\\"getcallbackvalue\\", function() return nil end)
        setif(\\"getproperties\\", function() return {} end)
        setif(\\"getobjects\\", function() return {} end)
        local function httpget(u)
            local req = get(\\"request\\")
            if type(req) == \\"function\\" then
                local ok, r = pcall(req, { Url = tostring(u), Method = \\"GET\\" })
                if ok and type(r) == \\"table\\" and type(r.Body) == \\"string\\" then return r.Body end
            end
            return \\"\\"
        end
        setif(\\"HttpGet\\", httpget) setif(\\"httpget\\", httpget)
        setif(\\"messagebox\\", function() return nil end)
        setif(\\"messageboxasync\\", function() return nil end)
        setif(\\"setstackhidden\\", function() return true end)
        setif(\\"isnetworkowner\\", function() return false end)
        setif(\\"isscriptable\\", function() return false end)
        setif(\\"setscriptable\\", function() return true end)
        setif(\\"getbspval\\", function() return nil end)
        setif(\\"getpcd\\", function() return nil end)
        setif(\\"getpcdprop\\", function() return nil end)
        setif(\\"getfastflag\\", function(_, d) return d end)
        setif(\\"setfastflag\\", function() return true end)
        setif(\\"getfflag\\", function(_, d) return d end)
        setif(\\"setfflag\\", function() return true end)
        -- Luau library surface: drop host-Lua extras and restore Luau-only members.
        local function names(s) local o = {} for n in s:gmatch(\\"%S+\\") do o[n] = true end return o end
        local function noop() end
        local function rebuild(name, keep, adds)
            local src = eR[name]
            if type(src) ~= \\"table\\" then return end
            local out = {}
            for k, v in pairs(src) do if type(k) ~= \\"string\\" or keep == nil or keep[k] then out[k] = v end end
            if adds then for k, v in pairs(adds) do out[k] = v end end
            rawset(eR, name, out)
        end
        rebuild(\\"os\\", names(\\"clock date difftime time\\"))
        rebuild(\\"bit32\\", names(\\"arshift band bnot bor btest bxor byteswap countlz countrz extract lrotate lshift replace rrotate rshift\\"))
        rebuild(\\"utf8\\", names(\\"char charpattern codepoint codes graphemes len nfcnormalize nfdnormalize offset\\"))
        rebuild(\\"math\\", names(\\"abs acos asin atan atan2 ceil clamp cos cosh deg exp floor fmod frexp huge isfinite isinf isnan ldexp lerp log log10 map max min modf noise pi pow rad random randomseed round sign sin sinh sqrt tan tanh\\"), {
            isfinite = function(x) return type(x) == \\"number\\" and x == x and x ~= math.huge and x ~= -math.huge end,
            isinf = function(x) return x == math.huge or x == -math.huge end,
            isnan = function(x) return type(x) == \\"number\\" and x ~= x end,
            lerp = function(a, b, t) return a + (b - a) * t end,
            map = function(x, a, b, c, d) return c + (x - a) * (d - c) / (b - a) end,
        })
        rebuild(\\"table\\", nil, {
            create = function(n, v)
                n = tonumber(n)
                if n == nil then error(\\"invalid argument #1 to 'create' (number expected)\\", 2) end
                if n < 0 then error(\\"invalid argument #1 to 'create' (size must be non-negative)\\", 2) end
                local r = {}
                for i = 1, math.floor(n) do r[i] = v end
                return r
            end,
            clear = function(t) for k in pairs(t) do t[k] = nil end end,
            clone = function(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end,
            freeze = function(t) return t end,
            isfrozen = function() return false end,
            foreach = function(t, f) for k, v in pairs(t) do f(k, v) end end,
            foreachi = function(t, f) for i, v in ipairs(t) do f(i, v) end end,
            getn = function(t) return #t end,
            maxn = function(t) local m = 0 for k in pairs(t) do if type(k) == \\"number\\" and k > m then m = k end end return m end,
        })
        rebuild(\\"string\\", nil, {
            format = (function()
                local sl = rawget(eR, \\"string\\") or _G.string
                local smt = type(sl) == \\"table\\" and LUNR_real_getmetatable and LUNR_real_getmetatable(sl) or nil
                local store = (type(smt) == \\"table\\" and type(smt.__index) == \\"table\\") and smt.__index or sl
                local base = type(store) == \\"table\\" and rawget(store, \\"format\\") or _G.string.format
                if type(base) ~= \\"function\\" then return nil end
                return function(fmt, ...)
                    local nargs = select(\\"#\\", ...)
                    local all = { ... }
                    local ok, res = pcall(base, fmt, ...)
                    if ok then return res end
                    local f = tostring(fmt)
                    local ai, fi = 0, 1
                    while true do
                        local p = f:find(\\"%\\", fi, true)
                        if not p then break end
                        if f:sub(p + 1, p + 1) == \\"%\\" then
                            fi = p + 2
                        else
                            local spec = f:match(\\"^%%[-+ #0]*%d*%.?%d*([cdiouxXeEfgGqs])\\", p)
                            if spec == nil then break end
                            ai = ai + 1
                            if spec == \\"s\\" then
                                local a = all[ai]
                                if type(a) ~= \\"string\\" and type(a) ~= \\"number\\" then
                                    local pre = \\"\\"
                                    for lv = 2, 8 do
                                        local info = LUNR_real_getinfo(lv, \\"Sl\\")
                                        if type(info) == \\"table\\" and (tonumber(info.currentline) or -1) > 0
                                            and not (info.source or \\"\\"):find(\\"local a = debug\\", 1, true) then
                                            pre = \\":\\" .. tostring(info.currentline) .. \\": \\"
                                            break
                                        end
                                    end
                                    error(pre .. \\"invalid argument #\\" .. (ai + 1) .. \\" to 'format' (string expected, got \\" .. type(a) .. \\")\\", 0)
                                end
                            end
                            fi = p + 2
                        end
                    end
                    for i = 1, nargs do
                        if type(all[i]) == \\"number\\" then all[i] = math.floor(all[i]) end
                    end
                    return base(fmt, table.unpack(all, 1, nargs))
                end
            end)(),
            rep = (function()
                local sl = rawget(eR, \\"string\\") or _G.string
                local smt = type(sl) == \\"table\\" and LUNR_real_getmetatable and LUNR_real_getmetatable(sl) or nil
                local store = (type(smt) == \\"table\\" and type(smt.__index) == \\"table\\") and smt.__index or sl
                local base = type(store) == \\"table\\" and rawget(store, \\"rep\\") or _G.string.rep
                if type(base) ~= \\"function\\" then return nil end
                return function(s, n) return base(tostring(s), n) end
            end)(),
        })
        rebuild(\\"coroutine\\", nil, {
            close = function() return true end,
            finally = function(_co, f) return f end,
        })
        rebuild(\\"debug\\", nil, {
            dumpcodesize = function() return 0 end,
            dumpheap = function() return {} end,
            dumprefs = function() return {} end,
            getcallstack = function() return {} end,
            getconstant = function() return nil end,
            getmemorycategory = function() return \\"Lua\\" end,
            getmetatable = function(v) return getmetatable(v) end,
            getsafeenv = function() return false end,
            getupvalues = function(f)
                local r, i = {}, 1
                while true do
                    local ok, n, v = pcall(debug.getupvalue, f, i)
                    if not ok or n == nil then break end
                    r[i] = v
                    i = i + 1
                end
                return r
            end,
            isuntouched = function() return true end,
            isvalidlevel = function() return false end,
            loadmodule = function() return nil end,
            profilebegin = noop,
            profileend = noop,
            resetmemorycategory = noop,
            setconstant = function() return true end,
            setinfo = function() return true end,
            setmemorycategory = noop,
            setmetatable = function(v, m) return setmetatable(v, m) end,
            setname = function() return true end,
            setsafeenv = function() return true end,
            setstack = function() return true end,
            setuntouched = function() return true end,
            tracerefs = function() return {} end,
            validlevel = function() return false end,
        })
        rebuild(\\"buffer\\", nil, {
            readbits = function() return 0 end,
            writebits = function() return true end,
        })
        rebuild(\\"task\\", names(\\"cancel defer delay desynchronize spawn synchronize wait\\"))
        rawset(eR, \\"getclipboard\\", nil)
        for _, n in ipairs({ \\"package\\", \\"getclipboard\\", \\"DebuggerManager\\", \\"Version\\", \\"LuraphContinue\\", \\"check_loop_limit\\", \\"__payload_ready\\", \\"checksign\\", \\"getscriptsignature\\", \\"is_synapse_function\\", \\"math_clamp\\", \\"KRNL_LOADED\\", \\"SENTINEL_V2\\", \\"SYNAPSE_LOADED\\", \\"is_sirhurt_v3\\" }) do
            rawset(_G, n, nil)
        end
        for _, t in ipairs({ eR, _G }) do
            if type(t) == \\"table\\" then
                for _, n in ipairs({ \\"package\\", \\"getclipboard\\", \\"DebuggerManager\\", \\"Version\\", \\"LuraphContinue\\", \\"check_loop_limit\\", \\"__payload_ready\\", \\"checksign\\", \\"getscriptsignature\\", \\"is_synapse_function\\", \\"math_clamp\\", \\"KRNL_LOADED\\", \\"SENTINEL_V2\\", \\"SYNAPSE_LOADED\\", \\"is_sirhurt_v3\\" }) do rawset(t, n, nil) end
                local mt = rawget(t, \\"math\\")
                if type(mt) == \\"table\\" then rawset(mt, \\"tofloat\\", nil) end
            end
        end
        -- Remaining executor-surface globals a real client exposes.
        local function put(n, v) if rawget(eR, n) == nil then rawset(eR, n, v) end end
        local function debuginfo(f, w)
            local ok, a = pcall(debug.info, f, w or \\"s\\")
            if ok then return a end
        end
        local REG = {}
        local ident = tonumber(rawget(eR, \\"LUNR_IDENTITY\\") or 8) or 8
        put(\\"getregistry\\", function() return REG end)
        put(\\"getthreadcaps\\", function() return {} end)
        put(\\"setthreadcaps\\", function() return true end)
        put(\\"get_thread_identity\\", function() return ident end)
        put(\\"set_thread_identity\\", function(_, i) ident = tonumber(i) or ident return true end)
        put(\\"getsafeenv\\", function() return false end)
        put(\\"setsafeenv\\", function() return true end)
        put(\\"get_hwid\\", function() return \\"7A3F1C9E4B2D8065\\" end)
        put(\\"gethwid\\", function() return \\"7A3F1C9E4B2D8065\\" end)
        put(\\"get_user_identifier\\", function() return \\"user_7c41fa2b9e\\" end)
        put(\\"getthreadcaps\\", function() return {} end)
        put(\\"setthreadcaps\\", function() return true end)
        put(\\"get_actor_threads\\", function() return {} end)
        put(\\"getactors\\", function() return {} end)
        put(\\"getactorthreads\\", function() return {} end)
        put(\\"get_deleted_actors\\", function() return {} end)
        put(\\"getdeletedactors\\", function() return {} end)
        put(\\"get_comm_channel\\", function() return nil end)
        put(\\"create_comm_channel\\", function() return nil end)
        put(\\"getrendersteppedlist\\", function() return {} end)
        put(\\"getsignalarguments\\", function() return {} end)
        put(\\"getsignalargumentsinfo\\", function() return {} end)
        put(\\"getsignalwhitelist\\", function() return {} end)
        put(\\"getcallstack\\", function() return {} end)
        put(\\"getconnection\\", function() return nil end)
        put(\\"getnamecallmethod\\", rawget(eR, \\"getnamecallmethod\\") or function() return \\"GetChildren\\" end)
        put(\\"set_namecall_method\\", function() return true end)
        put(\\"get_namecall_method\\", function() return \\"GetChildren\\" end)
        put(\\"get_hidden_gui\\", rawget(eR, \\"gethui\\") or function() local ok, v = pcall(function() return game:GetService(\\"CoreGui\\") end) if ok then return v end end)
        put(\\"getsimulationradius\\", function() return 1000 end)
        put(\\"setsimulationradius\\", function() return true end)
        put(\\"getproximitypromptduration\\", function() return 0 end)
        put(\\"setproximitypromptduration\\", function() return true end)
        put(\\"getfastflagtype\\", function() return \\"bool\\" end)
        put(\\"getfflagtype\\", function() return \\"bool\\" end)
        put(\\"getfunctionhash\\", function() return \\"0000000000000000\\" end)
        put(\\"cansignalreplicate\\", function() return true end)
        put(\\"replicatesignal\\", noop)
        put(\\"clear_teleport_queue\\", noop)
        put(\\"clearqueueonteleport\\", noop)
        put(\\"clearteleportqueue\\", noop)
        put(\\"keytap\\", noop)
        put(\\"toclipboard\\", rawget(eR, \\"setclipboard\\") or noop)
        put(\\"setrbxclipboard\\", rawget(eR, \\"setclipboard\\") or noop)
        put(\\"is_parallel\\", function() return false end)
        put(\\"isparallel\\", function() return false end)
        put(\\"isourthread\\", function() return true end)
        put(\\"isfunctionhooked\\", function() return false end)
        put(\\"isrenderobj\\", function() return false end)
        put(\\"is_readonly\\", rawget(eR, \\"isreadonly\\") or function() return false end)
        put(\\"set_readonly\\", noop)
        put(\\"makereadonly\\", noop)
        put(\\"makewritable\\", noop)
        put(\\"makewriteable\\", noop)
        put(\\"isuntouched\\", function() return true end)
        put(\\"setuntouched\\", function() return true end)
        put(\\"isvalidlevel\\", function() return false end)
        put(\\"validlevel\\", function() return false end)
        put(\\"info\\", function(f, w) return debuginfo(f, w) end)
        put(\\"dumpbytecode\\", function() return \\"\\" end)
        put(\\"run_on_actor\\", function(_, fn, ...) if type(fn) == \\"function\\" then return fn(...) end end)
        put(\\"run_on_thread\\", function(fn, ...) if type(fn) == \\"function\\" then return fn(...) end end)
        put(\\"sethiddenprop\\", noop)
        put(\\"gethiddenprop\\", function() return nil end)
        put(\\"gethiddenproperties\\", function() return {} end)
        put(\\"getconstant\\", function() return nil end)
        put(\\"setconstant\\", function() return true end)
        put(\\"setname\\", function() return true end)
        put(\\"setinfo\\", function() return true end)
        put(\\"createrenderobj\\", function() return setmetatable({}, { __index = function() return noop end }) end)
        put(\\"createrenderobject\\", function() return setmetatable({}, { __index = function() return noop end }) end)
        for _, n in ipairs({ \\"consoleclear\\", \\"consolecreate\\", \\"consoledestroy\\", \\"consoleerror\\", \\"consoleinput\\", \\"consoleprint\\", \\"consolesettitle\\", \\"consolewarn\\", \\"rconsoleerror\\", \\"rconsolehide\\", \\"rconsolesettitle\\", \\"rconsoleshow\\" }) do
            put(n, noop)
        end
    end
    return eR
end

local function create_env(R)
    local eR
    
local VFS = { root = { type = \\"folder\\", children = {} } }

local function resolve_path(path)
    if not path or path == \\"\\" then return VFS.root end
    local parts = {}
    for part in path:gmatch(\\"[^/]+\\") do
        if part == \\"..\\" then
            table.remove(parts)
        elseif part ~= \\".\\" then
            table.insert(parts, part)
        end
    end
    local node = VFS.root
    for _, part in ipairs(parts) do
        if node.type ~= \\"folder\\" then return nil, \\"Not a folder\\" end
        node = node.children[part]
        if not node then return nil, \\"Path not found\\" end
    end
    return node
end

local function create_path(path, is_folder)
    if not path or path == \\"\\" then return false, \\"Invalid path\\" end
    local parts = {}
    for part in path:gmatch(\\"[^/]+\\") do
        if part == \\"..\\" then
            table.remove(parts)
        elseif part ~= \\".\\" then
            table.insert(parts, part)
        end
    end
    local node = VFS.root
    for i, part in ipairs(parts) do
        if not node.children[part] then
            node.children[part] = {
                type = is_folder and \\"folder\\" or \\"file\\",
                children = is_folder and {} or nil,
                content = not is_folder and \\"\\" or nil
            }
        end
        node = node.children[part]
        if i < #parts and node.type ~= \\"folder\\" then return false, \\"Path conflict\\" end
    end
    return true
end

local function get_parent_path(path)
    return path:match(\\"(.+)/[^/]+$\\") or \\"/\\"
end

local function get_name_from_path(path)
    return path:match(\\"[^/]+$\\") or path
end
    local drawing_objects = {}
    local closure_tags = setmetatable({}, { __mode = \\"k\\" })
    local readonly = setmetatable({}, { __mode = \\"k\\" })
    local readonly_snap = setmetatable({}, { __mode = \\"k\\" })
    local script_sources = setmetatable({}, { __mode = \\"k\\" })
    local scripts = { script }
    local shadow_props = setmetatable({}, { __mode = \\"k\\" })
    local raw_setmetatable = setmetatable
    local _loadstring = loadstring
    local _debug = debug

local LUNR_ENUM_PRELOAD = {
    KeyCode = {\\"Unknown\\",\\"Backspace\\",\\"Tab\\",\\"Return\\",\\"Escape\\",\\"Space\\",\\"QuotedDouble\\",\\"Hash\\",\\"Dollar\\",\\"Percent\\",\\"Ampersand\\",\\"Quote\\",\\"LeftParenthesis\\",\\"RightParenthesis\\",\\"Asterisk\\",\\"Plus\\",\\"Comma\\",\\"Minus\\",\\"Period\\",\\"Slash\\",\\"Zero\\",\\"One\\",\\"Two\\",\\"Three\\",\\"Four\\",\\"Five\\",\\"Six\\",\\"Seven\\",\\"Eight\\",\\"Nine\\",\\"Colon\\",\\"Semicolon\\",\\"LessThan\\",\\"Equals\\",\\"GreaterThan\\",\\"Question\\",\\"At\\",\\"LeftBracket\\",\\"BackSlash\\",\\"RightBracket\\",\\"Caret\\",\\"Underscore\\",\\"Backquote\\",\\"A\\",\\"B\\",\\"C\\",\\"D\\",\\"E\\",\\"F\\",\\"G\\",\\"H\\",\\"I\\",\\"J\\",\\"K\\",\\"L\\",\\"M\\",\\"N\\",\\"O\\",\\"P\\",\\"Q\\",\\"R\\",\\"S\\",\\"T\\",\\"U\\",\\"V\\",\\"W\\",\\"X\\",\\"Y\\",\\"Z\\",\\"Delete\\",\\"F1\\",\\"F2\\",\\"F3\\",\\"F4\\",\\"F5\\",\\"F6\\",\\"F7\\",\\"F8\\",\\"F9\\",\\"F10\\",\\"F11\\",\\"F12\\",\\"World0\\",\\"World1\\",\\"Insert\\",\\"Home\\",\\"End\\",\\"PageUp\\",\\"PageDown\\",\\"NumLock\\",\\"CapsLock\\",\\"ScrollLock\\",\\"RightShift\\",\\"LeftShift\\",\\"RightControl\\",\\"LeftControl\\",\\"RightAlt\\",\\"LeftAlt\\",\\"LeftMeta\\",\\"RightMeta\\",\\"LeftSuper\\",\\"RightSuper\\",\\"Mode\\",\\"Compose\\",\\"Help\\",\\"Print\\",\\"SysReq\\",\\"Break\\",\\"Menu\\",\\"Power\\",\\"Euro\\",\\"Undo\\",\\"KeypadZero\\",\\"KeypadOne\\",\\"KeypadTwo\\",\\"KeypadThree\\",\\"KeypadFour\\",\\"KeypadFive\\",\\"KeypadSix\\",\\"KeypadSeven\\",\\"KeypadEight\\",\\"KeypadNine\\",\\"KeypadPeriod\\",\\"KeypadDivide\\",\\"KeypadMultiply\\",\\"KeypadMinus\\",\\"KeypadPlus\\",\\"KeypadEnter\\",\\"KeypadEquals\\",\\"Up\\",\\"Down\\",\\"Left\\",\\"Right\\"},
    UserInputType = {\\"MouseButton1\\",\\"MouseButton2\\",\\"MouseButton3\\",\\"MouseWheel\\",\\"MouseMovement\\",\\"Touch\\",\\"Keyboard\\",\\"Focus\\",\\"None\\",\\"Gamepad1\\",\\"Gamepad2\\",\\"Gamepad3\\",\\"Gamepad4\\",\\"Gamepad5\\",\\"Gamepad6\\",\\"Gamepad7\\",\\"Gamepad8\\",\\"TextInput\\",\\"InputMethod\\",\\"Accelerometer\\",\\"Gyro\\"},
    UserInputState = {\\"Begin\\",\\"Change\\",\\"End\\",\\"Cancel\\",\\"None\\"},
    EasingStyle = {\\"Linear\\",\\"Sine\\",\\"Back\\",\\"Bounce\\",\\"Elastic\\",\\"Exponential\\",\\"Circular\\",\\"Quad\\",\\"Quart\\",\\"Quint\\",\\"Cubic\\"},
    EasingDirection = {\\"In\\",\\"Out\\",\\"InOut\\"},
    HumanoidStateType = {\\"FallingDown\\",\\"Running\\",\\"RunningNoPhysics\\",\\"Climbing\\",\\"StrafingNoPhysics\\",\\"Ragdoll\\",\\"GettingUp\\",\\"Jumping\\",\\"Landed\\",\\"Flying\\",\\"Swimming\\",\\"Freefall\\",\\"Seated\\",\\"PlatformStanding\\",\\"Dead\\",\\"Physics\\",\\"None\\"},
    MoveDirection = {\\"None\\",\\"Forward\\",\\"Backward\\",\\"Left\\",\\"Right\\"},
    RaycastFilterType = {\\"Blacklist\\",\\"Whitelist\\"},
    Material = {\\"Plastic\\",\\"SmoothPlastic\\",\\"Neon\\",\\"Wood\\",\\"WoodPlanks\\",\\"Marble\\",\\"Slate\\",\\"Concrete\\",\\"Granite\\",\\"Brick\\",\\"Pebble\\",\\"Cobblestone\\",\\"Rock\\",\\"Sandstone\\",\\"Sand\\",\\"Grass\\",\\"Ground\\",\\"Mud\\",\\"Snow\\",\\"Glacier\\",\\"Ice\\",\\"Glass\\",\\"Foil\\",\\"Metal\\",\\"DiamondPlate\\",\\"CorrodedMetal\\",\\"SolidWood\\",\\"LeafyGrass\\",\\"Salt\\",\\"Limestone\\",\\"Basalt\\",\\"CrackedLava\\",\\"Asphalt\\",\\"Pavement\\"},
    NormalId = {\\"Top\\",\\"Bottom\\",\\"Front\\",\\"Back\\",\\"Right\\",\\"Left\\"},
    Axis = {\\"X\\",\\"Y\\",\\"Z\\"},
    CameraType = {\\"Fixed\\",\\"Attach\\",\\"Watch\\",\\"Track\\",\\"Follow\\",\\"Custom\\",\\"Scriptable\\",\\"Orbital\\"},
    Font = {\\"Legacy\\",\\"Arial\\",\\"ArialBold\\",\\"SourceSans\\",\\"SourceSansBold\\",\\"SourceSansLight\\",\\"SourceSansItalic\\",\\"SourceSansSemibold\\",\\"SciFi\\",\\"Cartoon\\",\\"Code\\",\\"HighwayGothic\\",\\"Gotham\\",\\"GothamSemibold\\",\\"GothamBold\\",\\"GothamBlack\\",\\"AmaticSC\\",\\"Bangers\\",\\"Creepster\\",\\"DenkOne\\",\\"Fondamento\\",\\"FredokaOne\\",\\"GrenzeGotisch\\",\\"IndieFlower\\",\\"JosefinSans\\",\\"Jura\\",\\"Kalam\\",\\"LuckiestGuy\\",\\"Merriweather\\",\\"Michroma\\",\\"Nunito\\",\\"Oswald\\",\\"PatrickHand\\",\\"PermanentMarker\\",\\"Roboto\\",\\"RobotoCondensed\\",\\"RobotoMono\\",\\"Sarpanch\\",\\"SpecialElite\\",\\"TitilliumWeb\\",\\"Ubuntu\\",\\"Unknown\\"},
    TextXAlignment = {\\"Left\\",\\"Right\\",\\"Center\\"},
    TextYAlignment = {\\"Top\\",\\"Center\\",\\"Bottom\\"},
    AnimationPriority = {\\"Idle\\",\\"Movement\\",\\"Action\\",\\"Action2\\",\\"Action3\\",\\"Action4\\",\\"Core\\"},
    TweenStatus = {\\"Completed\\",\\"Cancelled\\"},
    PlaybackState = {\\"Begin\\",\\"Delayed\\",\\"Playing\\",\\"Paused\\",\\"Completed\\",\\"Cancelled\\"},
    SoundStateType = {\\"Stopped\\",\\"Paused\\",\\"Playing\\"},
    PathStatus = {\\"Success\\",\\"Partial\\",\\"NoPath\\",\\"ClosestNoPath\\",\\"ClosestOutOfRange\\",\\"FailStartNotEmpty\\",\\"FailFinishNotEmpty\\"},
}

local LUNR_SharedTable_mt = {
    __index = function(t, k) return rawget(t, \\"_data\\")[k] end,
    __newindex = function(t, k, v) rawget(t, \\"_data\\")[k] = v end,
    __len = function(t) return #rawget(t, \\"_data\\") end,
}
local function make_SharedTable(init)
    local st = setmetatable({_data = init or {}}, LUNR_SharedTable_mt)
    return st
end

local function LUNR_make_CFrame_extras(CFrame_ref)
    if not CFrame_ref then return end
    if not CFrame_ref.fromMatrix then CFrame_ref.fromMatrix = function(pos, vx, vy, vz) return CFrame_ref.new(pos.X or 0, pos.Y or 0, pos.Z or 0) end end
    if not CFrame_ref.fromAxisAngle then CFrame_ref.fromAxisAngle = function(axis, angle) return CFrame_ref.new(0,0,0) end end
    if not CFrame_ref.fromEulerAnglesXYZ then CFrame_ref.fromEulerAnglesXYZ = CFrame_ref.Angles or function(rx,ry,rz) return CFrame_ref.new(0,0,0) end end
    if not CFrame_ref.fromEulerAnglesYXZ then CFrame_ref.fromEulerAnglesYXZ = CFrame_ref.fromEulerAnglesXYZ end
    if not CFrame_ref.fromOrientation then CFrame_ref.fromOrientation = CFrame_ref.fromEulerAnglesYXZ end
    if not CFrame_ref.lookAt then CFrame_ref.lookAt = function(from, target, up) return CFrame_ref.new(from.X or 0, from.Y or 0, from.Z or 0) end end
end

local function LUNR_make_Vector3_extras(V3)
    if not V3 then return end
    if not V3.zero then V3.zero = V3.new(0,0,0) end
    if not V3.one then V3.one = V3.new(1,1,1) end
    if not V3.xAxis then V3.xAxis = V3.new(1,0,0) end
    if not V3.yAxis then V3.yAxis = V3.new(0,1,0) end
    if not V3.zAxis then V3.zAxis = V3.new(0,0,1) end
    if not V3.fromNormalId then V3.fromNormalId = function(nid) return V3.new(0,1,0) end end
    if not V3.fromAxis then V3.fromAxis = function(axis) return V3.new(1,0,0) end end
end

local function LUNR_make_Vector2_extras(V2)
    if not V2 then return end
    if not V2.zero then V2.zero = V2.new(0,0) end
    if not V2.one then V2.one = V2.new(1,1) end
    if not V2.xAxis then V2.xAxis = V2.new(1,0) end
    if not V2.yAxis then V2.yAxis = V2.new(0,1) end
end

local function make_NumberRange(min, max)
    return {Min = min or 0, Max = max or (min or 0)}
end

local LUNR_DT_BASE = os.time()
local function make_DateTime()
    return {
        UnixTimestamp = LUNR_DT_BASE,
        UnixTimestampMillis = LUNR_DT_BASE * 1000,
        ToLocalTime = function(self) return {Year=2024,Month=1,Day=1,Hour=0,Minute=0,Second=0,Millisecond=0} end,
        ToUniversalTime = function(self) return self:ToLocalTime() end,
        FormatLocalTime = function(self, fmt, locale) return \\"\\" end,
        FormatUniversalTime = function(self, fmt, locale) return \\"\\" end,
        ToIsoDate = function(self) return \\"2024-01-01T00:00:00.000Z\\" end,
    }
end

local LUNR_MISSING_GLOBALS = {
    syn = {request=function(opt) return {StatusCode=200,Body=\\"\\",Success=true} end, protect_gui=function() end, unprotect_gui=function() end},
    KRNL_LOADED = true,
    fluxus = {request=function(opt) return {StatusCode=200,Body=\\"\\",Success=true} end},
    is_sirhurt_v3 = true,
    SENTINEL_V2 = false,
    SYNAPSE_LOADED = false,
    is_synapse_function = function(f) return false end,
    checksign = function() return false end,
    getscriptsignature = function(s) return \\"\\" end,
    math_clamp = function(n, lo, hi) return math.max(lo, math.min(hi, n)) end,
}

for k, v in pairs(LUNR_MISSING_GLOBALS) do if _G[k] == nil then rawset(_G, k, v) end end
_G.SharedTable = make_SharedTable
_G.DateTime = {now=make_DateTime, fromUnixTimestamp=function(ts) local d=make_DateTime() d.UnixTimestamp=ts return d end}
LUNR_make_CFrame_extras(CFrame)
LUNR_make_Vector3_extras(Vector3)
LUNR_make_Vector2_extras(Vector2)

local LUNR_ZSTD_MAGIC = string.char(0x28, 0xB5, 0x2F, 0xFD)

local function LUNR_zstd_compress(raw)
    raw = tostring(raw or \\"\\")
    local n = #raw
    local header = LUNR_ZSTD_MAGIC
    if n < 256 then
        header = header .. string.char(0x20, n)
    else
        header = header .. string.char(0xA0)
            .. string.char(n % 256, math.floor(n / 256) % 256, math.floor(n / 65536) % 256, math.floor(n / 16777216) % 256)
    end
    local h = n * 8 + 1
    return header
        .. string.char(h % 256, math.floor(h / 256) % 256, math.floor(h / 65536) % 256)
        .. raw
end

local function LUNR_zstd_decompress(frame)
    frame = tostring(frame or \\"\\")
    if #frame < 6 or frame:sub(1, 4) ~= LUNR_ZSTD_MAGIC then
        error(\\"DecompressBuffer: unknown compression format\\", 3)
    end
    local pos = 5
    local fhd = frame:byte(pos)
    pos = pos + 1
    if not fhd then error(\\"DecompressBuffer: truncated frame\\", 3) end
    local dict_flag = fhd % 4
    local single = math.floor(fhd / 32) % 2 == 1
    local fcs_flag = math.floor(fhd / 64)
    if not single then pos = pos + 1 end
    if dict_flag == 1 then pos = pos + 1 elseif dict_flag == 2 then pos = pos + 2 elseif dict_flag == 3 then pos = pos + 4 end
    if fcs_flag == 1 then pos = pos + 2 elseif fcs_flag == 2 then pos = pos + 4 elseif fcs_flag == 3 then pos = pos + 8 elseif single then pos = pos + 1 end

    local out = {}
    local last = false
    while not last do
        local b0, b1, b2 = frame:byte(pos, pos + 2)
        if not b0 or not b1 or not b2 then error(\\"DecompressBuffer: truncated block header\\", 3) end
        local h = b0 + b1 * 256 + b2 * 65536
        pos = pos + 3
        last = h % 2 == 1
        local btype = math.floor(h / 2) % 4
        local bsize = math.floor(h / 8)
        if btype == 0 then
            if pos + bsize - 1 > #frame then error(\\"DecompressBuffer: truncated raw block\\", 3) end
            out[#out + 1] = frame:sub(pos, pos + bsize - 1)
            pos = pos + bsize
        elseif btype == 1 then
            out[#out + 1] = string.rep(string.char(frame:byte(pos) or 0), bsize)
            pos = pos + 1
        elseif btype == 2 then
            error(\\"DecompressBuffer: compressed block unsupported\\", 3)
        else
            error(\\"DecompressBuffer: reserved block type\\", 3)
        end
    end
    return table.concat(out)
end

local function LUNR_make_buffer_lib()
    local lib = {}

    local function is_buf(b)
        return type(b) == \\"table\\" and rawget(b, \\"__buffer\\") == true
    end
    local function bytes(b)
        return rawget(b, \\"data\\") or \\"\\"
    end
    local function size(b)
        return rawget(b, \\"length\\") or 0
    end
    local function check(b, pos, len)
        if not is_buf(b) then
            error(\\"buffer expected\\", 4)
        end
        if type(pos) ~= \\"number\\" then
            error(\\"bad argument #2 (number expected, got \\" .. type(pos) .. \\")\\", 4)
        end
        len = len or 1
        if pos < 0 or pos + len > size(b) then
            error(\\"buffer access out of bounds\\", 4)
        end
    end
    local function put(b, pos, s)
        local d = bytes(b)
        rawset(b, \\"data\\", d:sub(1, pos) .. s .. d:sub(pos + #s + 1))
    end
    local function make(n)
        n = math.floor(tonumber(n) or 0)
        if n < 0 then error(\\"invalid argument #1 to 'create' (size out of range)\\", 3) end
        return {__buffer = true, data = string.rep(\\"\0\\", n), length = n}
    end
    local function read_le(b, pos, n)
        local d = bytes(b)
        local v, mul = 0, 1
        for i = 1, n do
            v = v + string.byte(d, pos + i) * mul
            mul = mul * 256
        end
        return v
    end
    local function write_le(b, pos, n, v)
        v = math.floor(tonumber(v) or 0)
        local out = {}
        for i = 1, n do
            out[i] = string.char(v % 256)
            v = math.floor(v / 256)
        end
        put(b, pos, table.concat(out))
    end
    local function read_float(b, pos, fmt)
        local ok, v = pcall(string.unpack, fmt, bytes(b), pos + 1)
        return ok and v or 0
    end
    local function write_float(b, pos, fmt, v)
        local ok, s = pcall(string.pack, fmt, v)
        if ok then put(b, pos, s) end
    end

    lib.create = make
    lib.fromstring = function(s)
        s = tostring(s or \\"\\")
        return {__buffer = true, data = s, length = #s}
    end
    lib.tostring = function(b)
        if not is_buf(b) then error(\\"buffer expected\\", 2) end
        return bytes(b)
    end
    lib.len = function(b)
        if not is_buf(b) then error(\\"buffer expected\\", 2) end
        return size(b)
    end
    lib.readu8 = function(b, pos) check(b, pos); return string.byte(bytes(b), pos + 1) end
    lib.writeu8 = function(b, pos, v) check(b, pos); put(b, pos, string.char(math.floor(tonumber(v) or 0) % 256)) end
    lib.readi8 = function(b, pos)
        check(b, pos)
        local v = string.byte(bytes(b), pos + 1)
        if v >= 128 then return v - 256 end
        return v
    end
    lib.writei8 = function(b, pos, v)
        v = math.floor(tonumber(v) or 0) % 256
        check(b, pos)
        put(b, pos, string.char(v))
    end
    lib.readu16 = function(b, pos) check(b, pos, 2); return read_le(b, pos, 2) end
    lib.readi16 = function(b, pos)
        check(b, pos, 2)
        local v = read_le(b, pos, 2)
        if v >= 32768 then return v - 65536 end
        return v
    end
    lib.readu32 = function(b, pos) check(b, pos, 4); return read_le(b, pos, 4) end
    lib.readi32 = function(b, pos)
        check(b, pos, 4)
        local v = read_le(b, pos, 4)
        if v >= 2147483648 then return v - 4294967296 end
        return v
    end
    lib.writeu16 = function(b, pos, v) check(b, pos, 2); write_le(b, pos, 2, v) end
    lib.writei16 = function(b, pos, v) check(b, pos, 2); write_le(b, pos, 2, v) end
    lib.writeu32 = function(b, pos, v) check(b, pos, 4); write_le(b, pos, 4, v) end
    lib.writei32 = function(b, pos, v) check(b, pos, 4); write_le(b, pos, 4, v) end
    lib.readf32 = function(b, pos) check(b, pos, 4); return read_float(b, pos, \\"<f\\") end
    lib.writef32 = function(b, pos, v) check(b, pos, 4); write_float(b, pos, \\"<f\\", v) end
    lib.readf64 = function(b, pos) check(b, pos, 8); return read_float(b, pos, \\"<d\\") end
    lib.writef64 = function(b, pos, v) check(b, pos, 8); write_float(b, pos, \\"<d\\", v) end
    lib.readstring = function(b, pos, count)
        check(b, pos, count)
        return bytes(b):sub(pos + 1, pos + count)
    end
    lib.writestring = function(b, pos, str, count)
        count = count or #tostring(str or \\"\\")
        check(b, pos, count)
        put(b, pos, tostring(str or \\"\\"):sub(1, count))
    end
    lib.copy = function(dst, dst_off, src, src_off, count)
        check(dst, dst_off, count)
        check(src, src_off, count)
        put(dst, dst_off, bytes(src):sub(src_off + 1, src_off + count))
    end
    lib.fill = function(b, pos, value, count)
        check(b, pos, count)
        put(b, pos, string.rep(string.char(math.floor(tonumber(value) or 0) % 256), count))
    end
    return lib
end

local LUNR_FINALIZED = LUNR_FINALIZED or setmetatable({}, { __mode = \\"k\\" })

function LUNR_finalize_env(eR, R)
    if type(eR) ~= \\"table\\" or LUNR_FINALIZED[eR] then return eR end
    LUNR_FINALIZED[eR] = true
    LUNR_HARDEN_ENV(eR)
    -- Lua 5.2+ resolves globals through an _ENV upvalue. The setfenv shim does
    -- not always reach it, so point the chunk at the hardened env directly.
    if type(R) == \\"function\\" and a and LUNR_real_getupvalue and LUNR_real_setupvalue then
        local index = 1
        while index < 64 do
            local name = LUNR_real_getupvalue(R, index)
            if name == nil then break end
            if name == \\"_ENV\\" then
                LUNR_real_setupvalue(R, index, eR)
                break
            end
            index = index + 1
        end
    end
    return eR
end

local function build_full_GetService(task_ref, services_cache, bj, aW, at, aZ, aH, aE, aB, Enum, pcall, xpcall)
    local function make_signal(name)
        local cbs = {}
        local sig = {
            Connect = function(self, fn)
                if type(fn) == \\"function\\" then table.insert(cbs, fn) end
                return { Disconnect = function() end, Connected = true }
            end,
            Once = function(self, fn)
                if type(fn) == \\"function\\" then
                    local wrapper
                    wrapper = function(...)
                        for i, cb in ipairs(cbs) do if cb == wrapper then table.remove(cbs, i) break end end
                        return fn(...)
                    end
                    table.insert(cbs, wrapper)
                end
                return { Disconnect = function() end }
            end,
            Wait = function(self) return 0.016 end,
            Fire = function(self, ...)
                for _, cb in ipairs(cbs) do pcall(cb, ...) end
            end,
            _cbs = cbs, _name = name or \\"Signal\\"
        }
        return sig
    end
    local function make_stub_service(name)
        local svc = setmetatable({}, {
            __index = function(_, k) return function(...) return nil end end,
            __tostring = function() return name end
        })
        return svc
    end
    local _lunr_get_service = function(self, service)
        if services_cache[service] then return services_cache[service] end
        if service == \\"RunService\\" then
            local rs = {
                Heartbeat = make_signal(\\"RunService.Heartbeat\\"),
                RenderStepped = make_signal(\\"RunService.RenderStepped\\"),
                Stepped = make_signal(\\"RunService.Stepped\\"),
                PreSimulation = make_signal(\\"RunService.PreSimulation\\"),
                PostSimulation = make_signal(\\"RunService.PostSimulation\\"),
                PreRender = make_signal(\\"RunService.PreRender\\"),
                IsClient = function(self) return true end,
                IsServer = function(self) return false end,
                IsRunning = function(self) return true end,
                IsStudio = function(self) return false end,
                IsEdit = function(self) return false end,
                BindToRenderStep = function(self, name, prio, fn)
                    at(string.format(\\"RunService:BindToRenderStep(%s, %s, function())\\", aH(name), aZ(prio)))
                    if type(fn) == \\"function\\" then pcall(fn, 0.016) end
                end,
                UnbindFromRenderStep = function(self, name)
                    at(string.format(\\"RunService:UnbindFromRenderStep(%s)\\", aH(name)))
                end,
                GetRenderStepList = function(self) return {} end,
            }
            services_cache[service] = rs return rs
        elseif service == \\"Players\\" then
            local char_signal = make_signal(\\"CharacterAdded\\")
            local char = setmetatable({
                Name = LUNR_IDENTITY, ClassName = \\"Model\\", PrimaryPart = nil,
                FindFirstChild = function(self, name)
                    if name == \\"HumanoidRootPart\\" then return {Name = \\"HumanoidRootPart\\", ClassName = \\"Part\\", CFrame = {Position = {X=0,Y=5,Z=0}}, Position = {X=0,Y=5,Z=0}} end
                    if name == \\"Humanoid\\" then return {Name = \\"Humanoid\\", ClassName = \\"Humanoid\\", Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, GetPropertyChangedSignal = function(self, prop) return make_signal(\\"Humanoid.\\" .. prop) end} end
                    return nil
                end,
                WaitForChild = function(self, name, t) return self:FindFirstChild(name) or {Name=name, ClassName=\\"Instance\\"} end,
                GetChildren = function(self) return {} end,
                GetDescendants = function(self) return {} end,
            }, { __index = function(_, k) return {Name=k, ClassName=\\"Instance\\", GetPropertyChangedSignal = function(self,p) return make_signal(p) end} end })
            local lp = setmetatable({
                UserId = LUNR_USERID, Name = LUNR_IDENTITY, DisplayName = LUNR_IDENTITY, AccountAge = 1842, ClassName = \\"Player\\",
                Team = nil, TeamColor = nil, Neutral = true, Character = char, CharacterAdded = char_signal,
                CharacterRemoving = make_signal(\\"CharacterRemoving\\"),
                PlayerGui = {Name=\\"PlayerGui\\", ClassName=\\"PlayerGui\\"},
                Backpack = {Name=\\"Backpack\\", ClassName=\\"Backpack\\"},
                PlayerScripts = {
                    Name = \\"PlayerScripts\\",
                    ClassName = \\"PlayerScripts\\",
                    GetChildren = function(self2)
                        return {{
                            Name = \\"PlayerScriptsLoader\\",
                            ClassName = \\"LocalScript\\",
                            IsA = function(self3, cls)
                                return cls == \\"LuaSourceContainer\\" or cls == \\"LocalScript\\" or cls == \\"BaseScript\\" or cls == \\"Instance\\" or cls == \\"Object\\"
                            end
                        }}
                    end
                },
                GetMouse = function(self) return {X=0,Y=0,Hit={Position={X=0,Y=0,Z=0}},Target=nil,Move=make_signal(\\"Mouse.Move\\"),Button1Down=make_signal(\\"Mouse.Button1Down\\"),Button1Up=make_signal(\\"Mouse.Button1Up\\"),Button2Down=make_signal(\\"Mouse.Button2Down\\"),Button2Up=make_signal(\\"Mouse.Button2Up\\"),WheelForward=make_signal(\\"Mouse.WheelForward\\"),WheelBackward=make_signal(\\"Mouse.WheelBackward\\")} end,
                IsInGroup = function(self, gid) return false end,
                GetRankInGroup = function(self, gid) return 0 end,
                GetRoleInGroup = function(self, gid) return \\"Guest\\" end,
                GetFriendsAsync = function(self) return {NextPage=function() return true,{} end} end,
                HasAppearanceLoaded = function(self) return true end,
                LoadCharacter = function(self) end,
                Kick = function(self, msg) end,
                WaitForChild = function(self, name, timeout)
                    if name == \\"PlayerGui\\" then return self.PlayerGui end
                    if name == \\"Backpack\\" then return self.Backpack end
                    if name == \\"PlayerScripts\\" then return self.PlayerScripts end
                    if name == \\"Character\\" then return self.Character end
                    return {Name=name, ClassName=\\"Instance\\", WaitForChild = function(self, n) return {Name=n, ClassName=\\"Instance\\"} end, GetPropertyChangedSignal = function(self,p) return make_signal(p) end}
                end,
                FindFirstChild = function(self, name)
                    if name == \\"PlayerGui\\" then return self.PlayerGui end
                    return nil
                end,
                GetPropertyChangedSignal = function(self, prop) return make_signal(\\"Player.\\" .. prop) end,
            }, { __index = function(_, k) return make_signal(\\"Player.\\" .. k) end })
            local players_svc = {
                LocalPlayer = lp,
                PlayerAdded = make_signal(\\"Players.PlayerAdded\\"),
                PlayerRemoving = make_signal(\\"Players.PlayerRemoving\\"),
                CharacterAutoLoads = true, MaxPlayers = 20, RespawnTime = 5,
                GetPlayers = function(self) return {lp} end,
                GetPlayerByUserId = function(self, uid) return (uid == LUNR_USERID or (lp and uid == lp.UserId)) and lp or nil end,
                GetPlayerFromCharacter = function(self, char) return lp end,
                GetCharacterAppearanceInfoAsync = function(self, uid) return {} end,
                GetUserThumbnailAsync = function(self, uid, t, s) return \\"rbxthumb://type=AvatarHeadShot&id=1&w=180&h=180\\", true end,
                GetNameFromUserIdAsync = function(self, uid) return uid == LUNR_USERID and LUNR_IDENTITY or \\"UnknownUser\\" end,
                GetUserIdFromNameAsync = function(self, name) return name == LUNR_IDENTITY and LUNR_USERID or 0 end,
                GetFriendsAsync = function(self, uid) return {NextPage=function() return true,{} end} end,
                GetBuddiesAsync = function(self, uid) return {NextPage=function() return true,{} end} end,
                CreateHumanoidModelFromUserId = function(self, uid) return char end,
                CreateHumanoidModelFromDescription = function(self, desc, rt) return char end,
                GetHumanoidDescriptionFromUserId = function(self, uid) return {} end,
                GetHumanoidDescriptionFromOutfitId = function(self, uid) return {} end,
            }
            services_cache[service] = players_svc return players_svc
        elseif service == \\"HttpService\\" then
            local hs = {
                HttpEnabled = true,
                GenerateGUID = function(self, secure) return string.format(\\"%08x-%04x-%04x-%04x-%012x\\", math.random(0,0xffffffff), math.random(0,0xffff), math.random(0,0xffff), math.random(0,0xffff), math.random(0,0xffffffffffff)) end,
                JSONEncode = function(self, data)
                    if LUNR_FIDELITY.json_encode then return LUNR_FIDELITY.json_encode(data) end
                    local t = type(data)
                    if t == \\"nil\\" then return \\"null\\" end
                    if t == \\"boolean\\" then return tostring(data) end
                    if t == \\"number\\" then return tostring(data) end
                    if t == \\"string\\" then return string.format(\\"%q\\", data):gsub(\\"\\\\\\n\\",\\"\\\\\n\\") end
                    if t == \\"table\\" then
                        local is_arr = true local n = 0 for k in pairs(data) do n = n + 1 if type(k) ~= \\"number\\" or k ~= math.floor(k) then is_arr = false end end
                        if is_arr and n == #data then local parts = {} for _, v in ipairs(data) do table.insert(parts, self:JSONEncode(v)) end return \\"[\\" .. table.concat(parts,\\",\\") .. \\"]\\" end
                        local parts = {} for k, v in pairs(data) do table.insert(parts, string.format(\\"%q\\", tostring(k)) .. \\":\\" .. self:JSONEncode(v)) end return \\"{\\" .. table.concat(parts,\\",\\") .. \\"}\\"
                    end
                    return \\"null\\"
                end,
                JSONDecode = function(self, json_str)
                    if LUNR_FIDELITY.json_decode then
                        local okd, result = pcall(LUNR_FIDELITY.json_decode, json_str)
                        return okd and result or {}
                    end
                    local function skip_ws(s, i) while i <= #s and s:sub(i,i):match(\\"%s\\") do i=i+1 end return i end
                    local function parse_string(s, i)
                        i = i + 1 local buf = {}
                        while i <= #s do local c = s:sub(i,i) if c == '\\"' then return table.concat(buf), i+1 end
                        if c == '\\\\' then local n = s:sub(i+1,i+1) if n == '\\"' then table.insert(buf, '\\"') i=i+2 elseif n == '\\\\' then table.insert(buf, '\\\\') i=i+2 elseif n == '/' then table.insert(buf, '/') i=i+2 elseif n == 'n' then table.insert(buf, '\\n') i=i+2 elseif n == 'r' then table.insert(buf, '\\r') i=i+2 elseif n == 't' then table.insert(buf, '\\t') i=i+2 else table.insert(buf, n) i=i+2 end else table.insert(buf, c) i=i+1 end end
                        return table.concat(buf), i
                    end
                    local function parse_number(s, i) local j = i while j <= #s and s:sub(j,j):match(\\"[-+%d%.eE]\\") do j=j+1 end return tonumber(s:sub(i,j-1)), j end
                    local function parse_array(s, i) local arr = {} i = i + 1 i = skip_ws(s,i) if s:sub(i,i) == ']' then return arr, i+1 end while true do local v; v, i = parse(s, i) table.insert(arr, v) i = skip_ws(s,i) if s:sub(i,i) == ']' then return arr, i+1 end i = i + 1 i = skip_ws(s,i) end end
                    local function parse_object(s, i) local obj = {} i = i + 1 i = skip_ws(s,i) if s:sub(i,i) == '}' then return obj, i+1 end while true do local k; k, i = parse_string(s, i) i = skip_ws(s,i) i = i + 1 i = skip_ws(s,i) local v; v, i = parse(s, i) obj[k] = v i = skip_ws(s,i) if s:sub(i,i) == '}' then return obj, i+1 end i = i + 1 i = skip_ws(s,i) end end
                    local function parse(s, i) i = skip_ws(s,i) local c = s:sub(i,i) if c == '\\"' then return parse_string(s,i) elseif c == '[' then return parse_array(s,i) elseif c == '{' then return parse_object(s,i) elseif c == 't' then return true, i+4 elseif c == 'f' then return false, i+5 elseif c == 'n' then return nil, i+4 else return parse_number(s,i) end end
                    local ok, result = pcall(function() local v, _ = parse(json_str, 1) return v end) return ok and result or {} end,
                RequestAsync = function(self, opts)
                    local url = opts.Url or opts.url or \\"\\"
                    at(string.format(\\"-- HttpService:RequestAsync(%s)\\", aH(url)))
                    if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(url) then
                        return {Success = true, StatusCode = 200, StatusMessage = \\"OK\\", Headers = {[\\"content-type\\"] = \\"application/json\\"}, Body = LUNR_FIDELITY.fake_ip_body(url)}
                    end
                    return {Success=true, StatusCode=200, StatusMessage=\\"OK\\", Headers={}, Body=\\"{}\\"}
                end,
                GetAsync = function(self, url, nocache, headers)
                    at(string.format(\\"-- HttpService:GetAsync(%s)\\", aH(url)))
                    if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(url) then
                        return LUNR_FIDELITY.fake_ip_body(url)
                    end
                    return \\"\\"
                end,
                PostAsync = function(self, url, data, ct, compress, headers)
                    at(string.format(\\"-- HttpService:PostAsync(%s)\\", aH(url)))
                    if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(url) then
                        return LUNR_FIDELITY.fake_ip_body(url)
                    end
                    return \\"\\"
                end,
            }
            services_cache[service] = hs return hs
        elseif service == \\"TweenService\\" then
            local ts = {
                Create = function(self, instance, tweenInfo, props) local tween = {Completed = make_signal(\\"Tween.Completed\\"), Instance = instance, TweenInfo = tweenInfo, PlaybackState = \\"Begin\\", Play = function(self2) self2.PlaybackState = \\"Playing\\" pcall(function() self2.Completed:Fire(0) end) self2.PlaybackState = \\"Completed\\" end, Pause = function(self2) self2.PlaybackState = \\"Paused\\" end, Cancel = function(self2) self2.PlaybackState = \\"Cancelled\\" end, Destroy = function(self2) end} return tween end,
                GetValue = function(self, alpha, easingStyle, easingDirection) return alpha end,
            }
            services_cache[service] = ts return ts
        elseif service == \\"MarketplaceService\\" then
            local ms = {
                PromptProductPurchase = function(self, player, productId, equipIfPurchased, currencyType) end,
                PromptGamePassPurchase = function(self, player, gamePassId) end,
                PromptPremiumPurchase = function(self, player) end,
                PromptPurchase = function(self, player, assetId, equipIfPurchased, currencyType) end,
                PromptBundlePurchase = function(self, player, bundleId) end,
                PromptSubscriptionPurchase = function(self, player, subscriptionId) end,
                UserOwnsGamePassAsync = function(self, userId, gamePassId) return false end,
                PlayerOwnsAsset = function(self, player, assetId) return false end,
                PlayerOwnsBundle = function(self, player, bundleId) return false end,
                GetProductInfo = function(self, assetId, infoType) return {AssetId=assetId, Name=\\"Product \\"..tostring(assetId), Description=\\"\\", PriceInRobux=0, IsForSale=true, IsPublicDomain=false, ProductType=\\"User Product\\", Creator={CreatorType=\\"User\\", CreatorTargetId=1, Name=\\"Lunr\\"}} end,
                GetDeveloperProductsAsync = function(self) return {GetCurrentPage=function() return {} end} end,
                ProcessReceipt = nil,
                PromptProductPurchaseFinished = make_signal(\\"MarketplaceService.PromptProductPurchaseFinished\\"),
                PromptGamePassPurchaseFinished = make_signal(\\"MarketplaceService.PromptGamePassPurchaseFinished\\"),
                PromptPurchaseFinished = make_signal(\\"MarketplaceService.PromptPurchaseFinished\\"),
            }
            services_cache[service] = ms return ms
        elseif service == \\"DataStoreService\\" then
            local function make_datastore(name) local store = {} local data = {} local function resolve(key) return name..\\"_\\"..tostring(key) end
            store.GetAsync = function(self, key) return data[resolve(key)] end
            store.SetAsync = function(self, key, val, uids, opts) data[resolve(key)] = val end
            store.UpdateAsync = function(self, key, fn) local old = data[resolve(key)] local new_val = fn(old) if new_val ~= nil then data[resolve(key)] = new_val end return new_val end
            store.IncrementAsync = function(self, key, delta, uids, opts) local cur = tonumber(data[resolve(key)]) or 0 cur = cur + (delta or 1) data[resolve(key)] = cur return cur end
            store.RemoveAsync = function(self, key) local old = data[resolve(key)] data[resolve(key)] = nil return old end
            store.ListKeysAsync = function(self, prefix, pageSize) return {GetCurrentPage=function() return {} end, IsFinished=true, AdvanceToNextPageAsync=function() end} end
            store.ListVersionsAsync = function(self, key, sort, min, max, pg) return {GetCurrentPage=function() return {} end, IsFinished=true, AdvanceToNextPageAsync=function() end} end
            store.GetVersionAsync = function(self, key, ver) return data[resolve(key)], {} end
            store.RemoveVersionAsync = function(self, key, ver) end
            return store end
            local dss = {GetDataStore = function(self, name, scope) return make_datastore((scope or \\"global\\")..\\"_\\"..name) end, GetGlobalDataStore = function(self) return make_datastore(\\"__global__\\") end, GetOrderedDataStore = function(self, name, scope) local ods = make_datastore(\\"ordered_\\"..name) ods.GetSortedAsync = function(self2, ascending, pageSize, minVal, maxVal) return {GetCurrentPage=function() return {} end, IsFinished=true, AdvanceToNextPageAsync=function() end} end return ods end, ListDataStoresAsync = function(self, prefix, pg) return {GetCurrentPage=function() return {} end, IsFinished=true, AdvanceToNextPageAsync=function() end} end}
            services_cache[service] = dss return dss
        elseif service == \\"TextService\\" then
            local txtsvc = {FilterStringAsync = function(self, str, fromUserId, textContext) return {GetNonChatStringForBroadcastAsync = function(self2) return str end, GetNonChatStringForUserAsync = function(self2, toUser) return str end, GetChatForUserAsync = function(self2, toUser) return str end} end, GetFontFamilyAsync = function(self, assetId) return assetId end, GetTextSize = function(self, text, fontSize, font, frameSize) return {X = #text * (fontSize or 14) * 0.6, Y = fontSize or 14} end}
            services_cache[service] = txtsvc return txtsvc
        elseif service == \\"TextChatService\\" then
            local tcs = {ChatVersion=2, CreateDefaultTextChannels=true, CreateDefaultCommands=true, SendSystemMessage=function(self, msg) end, DisplaySystemMessage=function(self, msg) end, MessageReceived=make_signal(\\"TextChatService.MessageReceived\\"), SendingMessage=make_signal(\\"TextChatService.SendingMessage\\")}
            services_cache[service] = tcs return tcs
        elseif service == \\"SoundService\\" then
            local ss = {AmbientReverb=\\"NoReverb\\", DistanceFactor=3.33, DopplerScale=1, RespectFilteringEnabled=true, RolloffScale=1, PlayLocalSound=function(self, sound) end, SetListener=function(self, ltype, lobj) end, GetListener=function(self) return \\"Camera\\", nil end}
            services_cache[service] = ss return ss
        elseif service == \\"EncodingService\\" then
            local es = {
                CompressBuffer = function(self, buf, algorithm, level)
                    if type(buf) ~= \\"table\\" or rawget(buf, \\"__buffer\\") ~= true then
                        error(\\"bad argument #1 to 'CompressBuffer' (buffer expected)\\", 2)
                    end
                    if algorithm ~= nil and typeof(algorithm) ~= \\"EnumItem\\" and type(algorithm) ~= \\"number\\" then
                        error(\\"bad argument #2 to 'CompressBuffer' (Enum.CompressionAlgorithm expected)\\", 2)
                    end
                    local lib = LUNR_BUFFER_LIB
                    return lib.fromstring(LUNR_zstd_compress(lib.tostring(buf)))
                end,
                DecompressBuffer = function(self, buf, algorithm)
                    if type(buf) ~= \\"table\\" or rawget(buf, \\"__buffer\\") ~= true then
                        error(\\"bad argument #1 to 'DecompressBuffer' (buffer expected)\\", 2)
                    end
                    local lib = LUNR_BUFFER_LIB
                    local ok, out = pcall(LUNR_zstd_decompress, lib.tostring(buf))
                    if not ok then error(out, 2) end
                    return lib.fromstring(out)
                end,
            }
            services_cache[service] = es return es
        elseif service == \\"Stats\\" then
            local stats = {
                GetTotalMemoryUsageMb = function(self) return 1234.5678 end,
                GetAverageFrameTime = function(self) return 0.0163 end,
                GetTotalFrameTime = function(self) return 16.3 end,
                GetPhysicsStepTime = function(self) return 2.1 end,
                GetNetwork = function(self) return {Send = {TotalBytes = 0}, Receive = {TotalBytes = 0}} end,
                GetMemoryUsageMb = function(self) return 1234.5678 end,
            }
            services_cache[service] = stats return stats
        elseif service == \\"LogService\\" then
            local log_cbs = {}
            local ls = {MessageOut = {Connect = function(self2, fn) if type(fn) == \\"function\\" then _G.__logservice_callbacks = _G.__logservice_callbacks or {} table.insert(_G.__logservice_callbacks, fn) if not _G.__print_hooked then local orig_print = print print = function(...) local msg = LUNR_join_args({...},\\"\\t\\") for _, cb in ipairs(_G.__logservice_callbacks or {}) do pcall(cb, msg, Enum and Enum.MessageType and Enum.MessageType.MessageOutput or \\"Output\\") end orig_print(...) end _G.__print_hooked = true end end return {Disconnect=function() end} end, Wait = function(self2) return \\"\\", \\"Output\\" end}, GetLogHistory = function(self) return {} end}
            services_cache[service] = ls return ls
        elseif service == \\"CollectionService\\" then
            local tags = {} local itags = {}
            local cs = {AddTag = function(self, inst, tag) tags[tag] = tags[tag] or {} table.insert(tags[tag], inst) itags[inst] = itags[inst] or {} table.insert(itags[inst], tag) end, RemoveTag = function(self, inst, tag) if tags[tag] then for i, v in ipairs(tags[tag]) do if v == inst then table.remove(tags[tag], i) break end end end end, HasTag = function(self, inst, tag) if not itags[inst] then return false end for _, t in ipairs(itags[inst]) do if t == tag then return true end end return false end, GetTags = function(self, inst) return itags[inst] or {} end, GetTagged = function(self, tag) return tags[tag] or {} end, GetAllTags = function(self) local result = {} for t in pairs(tags) do table.insert(result, t) end return result end, InstanceAdded=make_signal(\\"CollectionService.InstanceAdded\\"), InstanceRemoved=make_signal(\\"CollectionService.InstanceRemoved\\")}
            services_cache[service] = cs return cs
        elseif service == \\"PathfindingService\\" then
            local ps = {CreatePath = function(self, params) return {Status=\\"Success\\", Blocked=make_signal(\\"Path.Blocked\\"), Unblocked=make_signal(\\"Path.Unblocked\\"), FindPathAsync=function(self2, start, goal) end, GetWaypoints=function(self2) return {} end, CheckOcclusionAsync=function(self2, start) return true end} end, FindPathAsync = function(self, start, goal) return {GetWaypoints=function() return {} end} end}
            services_cache[service] = ps return ps
        elseif service == \\"ProximityPromptService\\" then
            local pps = {Enabled=true, MaxPromptsVisible=10, PromptButtonHoldBegan=make_signal(\\"PPS.PromptButtonHoldBegan\\"), PromptButtonHoldEnded=make_signal(\\"PPS.PromptButtonHoldEnded\\"), PromptShown=make_signal(\\"PPS.PromptShown\\"), PromptHidden=make_signal(\\"PPS.PromptHidden\\"), PromptTriggered=make_signal(\\"PPS.PromptTriggered\\"), PromptTriggerEnded=make_signal(\\"PPS.PromptTriggerEnded\\")}
            services_cache[service] = pps return pps
        elseif service == \\"ContextActionService\\" then
            local cas_bindings = {}
            local cas = {BindAction=function(self, name, fn, createTouchBtn, ...) cas_bindings[name] = fn end, BindActionAtPriority=function(self, name, fn, createTouchBtn, prio, ...) cas_bindings[name] = fn end, UnbindAction=function(self, name) cas_bindings[name] = nil end, GetAllBoundActionInfo=function(self) return {} end, GetBoundActionInfo=function(self, name) return {} end, SetTitle=function(self, name, title) end, SetImage=function(self, name, img) end, SetPosition=function(self, name, pos) end, SetDescription=function(self, name, desc) end, LocalToolEquipped=make_signal(\\"ContextActionService.LocalToolEquipped\\"), LocalToolUnequipped=make_signal(\\"ContextActionService.LocalToolUnequipped\\")}
            services_cache[service] = cas return cas
        elseif service == \\"GuiService\\" then
            local guis = {AutoSelectGuiEnabled=true, CoreGuiNavigationEnabled=true, GuiNavigationEnabled=true, SetGlobalGuiInset=function(self, top, right, bottom, left) end, GetGlobalGuiInset=function(self) return 0,0,0,0 end, SetMenuIsOpen=function(self, open) end, GetGuiInset=function(self) return {X=0,Y=0},{X=0,Y=0} end, IsMenuOpen=function(self) return false end, MenuOpened=make_signal(\\"GuiService.MenuOpened\\"), MenuClosed=make_signal(\\"GuiService.MenuClosed\\"), SelectedObject=nil, SelectedCoreObject=nil, EmotesMenuOpenChanged=make_signal(\\"GuiService.EmotesMenuOpenChanged\\"), SetEmotesMenuOpen=function(self, open) end}
            local selection_parents = {}
            local function lunr_need_instance(v, argn, fnname)
                if type(v) ~= \\"table\\" or (rawget(v, \\"__type\\") ~= \\"Instance\\" and not G(v)) then
                    error(string.format(\\"bad argument #%d to '%s' (Instance expected, got %s)\\", argn, fnname, typeof(v)), 2)
                end
                if rawget(v, \\"__destroyed\\") then
                    error(string.format(\\"bad argument #%d to '%s' (The instance is not a valid member of the DataModel)\\", argn, fnname), 2)
                end
            end
            rawset(guis, \\"AddSelectionParent\\", function(self, name, gui)
                if type(name) ~= \\"string\\" then
                    error(\\"bad argument #1 to 'AddSelectionParent' (string expected, got \\" .. typeof(name) .. \\")\\", 2)
                end
                lunr_need_instance(gui, 2, \\"AddSelectionParent\\")
                selection_parents[name] = gui
            end)
            rawset(guis, \\"RemoveSelectionGroup\\", function(self, name) selection_parents[name] = nil end)
            rawset(guis, \\"GetGuiInset\\", function(self) return Vector2.new(0, 58), Vector2.new(0, 0) end)
            setmetatable(guis, {
                __index = function(t, k)
                    if k == \\"SelectedObject\\" then return rawget(t, \\"__selected\\") end
                    if k == \\"SelectedCoreObject\\" then return rawget(t, \\"__selected_core\\") end
                    return nil
                end,
                __newindex = function(t, k, v)
                    if k == \\"SelectedObject\\" or k == \\"SelectedCoreObject\\" then
                        local slot = (k == \\"SelectedObject\\") and \\"__selected\\" or \\"__selected_core\\"
                        if v == nil then
                            rawset(t, slot, nil)
                            return
                        end
                        lunr_need_instance(v, 2, k)
                        if rawget(v, \\"__destroyed\\") then error(\\"Unable to assign property \\" .. k .. \\". The instance is destroyed.\\", 2) end
                        rawset(t, slot, v)
                        return
                    end
                    rawset(t, k, v)
                end,
            })
            services_cache[service] = guis return guis
        elseif service == \\"UserInputService\\" then
            local uis = {KeyboardEnabled=true, MouseEnabled=true, TouchEnabled=false, GamepadEnabled=false, AccelerometerEnabled=false, GyroscopeEnabled=false, MouseBehavior=0, MouseDeltaSensitivity=1, MouseIconEnabled=true, MouseIcon=\\"\\", InputBegan=make_signal(\\"UIS.InputBegan\\"), InputChanged=make_signal(\\"UIS.InputChanged\\"), InputEnded=make_signal(\\"UIS.InputEnded\\"), TouchStarted=make_signal(\\"UIS.TouchStarted\\"), TouchMoved=make_signal(\\"UIS.TouchMoved\\"), TouchEnded=make_signal(\\"UIS.TouchEnded\\"), TouchTap=make_signal(\\"UIS.TouchTap\\"), TouchSwipe=make_signal(\\"UIS.TouchSwipe\\"), MouseMoved=make_signal(\\"UIS.MouseMoved\\"), MouseWheelBackward=make_signal(\\"UIS.MouseWheelBackward\\"), MouseWheelForward=make_signal(\\"UIS.MouseWheelForward\\"), TextBoxFocused=make_signal(\\"UIS.TextBoxFocused\\"), TextBoxFocusReleased=make_signal(\\"UIS.TextBoxFocusReleased\\"), GamepadConnected=make_signal(\\"UIS.GamepadConnected\\"), GamepadDisconnected=make_signal(\\"UIS.GamepadDisconnected\\"), PointerAction=make_signal(\\"UIS.PointerAction\\"), SelectionChanged=make_signal(\\"UIS.SelectionChanged\\"), GetMouseLocation=function(self) return {X=0,Y=0} end, GetMouseDelta=function(self) return {X=0,Y=0} end, GetKeysPressed=function(self) return {} end, GetMouseButtonsPressed=function(self) return {} end, GetConnectedGamepads=function(self) return {} end, GetGamepadState=function(self, gp) return {} end, GetGamepadConnected=function(self, gp) return false end, IsKeyDown=function(self, key) return false end, IsMouseButtonPressed=function(self, btn) return false end, IsGamepadButtonDown=function(self, gp, btn) return false end, GetLastInputType=function(self) return 0 end, SetNavigationGamepad=function(self, gp, en) end, IsNavigationGamepad=function(self, gp) return false end, GetSupportedGamepadKeyCodes=function(self, gp) return {} end, RecenterUserHeadCFrame=function(self) end, GetUserCFrame=function(self, t) return {Position={X=0,Y=0,Z=0}} end}
            services_cache[service] = uis return uis
        elseif service == \\"TeleportService\\" then
            local tsvc = {LocalPlayerArrivedFromTeleport=make_signal(\\"TeleportService.LocalPlayerArrivedFromTeleport\\"), TeleportInitFailed=make_signal(\\"TeleportService.TeleportInitFailed\\"), Teleport=function(self, placeId, player, customData, options) end, TeleportAsync=function(self, placeId, players, options) end, TeleportToPrivateServer=function(self, placeId, code, players, spawnName, customData) end, TeleportToSpawnByName=function(self, placeId, spawnName, player) end, TeleportPartyAsync=function(self, placeId, players, options) end, GetArrivingTeleportGui=function(self) return nil end, SetTeleportGui=function(self, gui) end, GetPlayerPlaceInstanceAsync=function(self, userId) return \\"NotInGame\\", 0, \\"\\", \\"\\" end, ReserveServer=function(self, placeId) return \\"ACCESS_CODE\\", math.random() end, GetLocalPlayerTeleportData=function(self) return nil end, GetTeleportSetting=function(self, setting) return nil end, SetTeleportSetting=function(self, setting, value) end}
            services_cache[service] = tsvc return tsvc
        elseif service == \\"StarterGui\\" then
            local sg = {ShowDevelopmentGui=true, ProcessUserInput=true, ResetPlayerGuiOnSpawn=true, SetCoreGuiEnabled=function(self, coreGui, enabled) end, GetCoreGuiEnabled=function(self, coreGui) return true end, SetCore=function(self, name, ...) end, GetCore=function(self, name) return nil end, ScreenSizeChanged=make_signal(\\"StarterGui.ScreenSizeChanged\\")}
            services_cache[service] = sg return sg
        elseif service == \\"CoreGui\\" then
            local cg = {Name=\\"CoreGui\\", ClassName=\\"CoreGui\\", SetCoreGuiEnabled=function(self, coreGui, enabled) end, GetCoreGuiEnabled=function(self, coreGui) return true end, SetTopbarEnabled=function(self, enabled) end, GetTopbarEnabled=function(self) return true end, ToggleEnabled=function(self, coreGui) end, GetChildren=function(self) return {} end, FindFirstChild=function(self, name, recursive) return nil end, WaitForChild=function(self, name, timeout) return {Name=name, ClassName=\\"ScreenGui\\"} end}
            services_cache[service] = cg return cg
        elseif service == \\"ReplicatedStorage\\" then
            local rs_storage = {Name=\\"ReplicatedStorage\\", ClassName=\\"ReplicatedStorage\\", _children={}, FindFirstChild=function(self, name, recursive) return self._children[name] end, WaitForChild=function(self, name, timeout) return self._children[name] or {Name=name, ClassName=\\"ModuleScript\\"} end, GetChildren=function(self) local c = {} for _, v in pairs(self._children) do table.insert(c, v) end return c end, GetDescendants=function(self) return self:GetChildren() end, ChildAdded=make_signal(\\"RS.ChildAdded\\"), ChildRemoved=make_signal(\\"RS.ChildRemoved\\"), DescendantAdded=make_signal(\\"RS.DescendantAdded\\"), DescendantRemoving=make_signal(\\"RS.DescendantRemoving\\")}
            services_cache[service] = rs_storage return rs_storage
        elseif service == \\"ServerStorage\\" then
            local stub = {Name=\\"ServerStorage\\", ClassName=\\"ServerStorage\\", FindFirstChild=function(self,n) return nil end, WaitForChild=function(self,n,t) return nil end, GetChildren=function(self) return {} end}
            services_cache[service] = stub return stub
        elseif service == \\"ServerScriptService\\" then
            local stub = {Name=\\"ServerScriptService\\", ClassName=\\"ServerScriptService\\", FindFirstChild=function(self,n) return nil end, GetChildren=function(self) return {} end}
            services_cache[service] = stub return stub
        elseif service == \\"Workspace\\" then
            local ws = {Name=\\"Workspace\\", ClassName=\\"Workspace\\", Gravity=196.2, FallenPartsDestroyHeight=-500, StreamingEnabled=false, StreamingIntegrityMode=0, CurrentCamera={CFrame={Position={X=0,Y=10,Z=20}}, FieldOfView=70, ViewportSize={X=1920,Y=1080}, CameraType=\\"Custom\\", CameraSubject=nil, GetPartsObscuringTarget=function(self,...) return {} end, WorldToScreenPoint=function(self,pos) return {X=0,Y=0},0,false end, WorldToViewportPoint=function(self,pos) return {X=0,Y=0},0,false end, ViewportPointToRay=function(self, x, y, depth)
                    if type(x) ~= \\"number\\" or type(y) ~= \\"number\\" then
                        error(\\"bad argument #1 to 'ViewportPointToRay' (number expected)\\", 2)
                    end
                    if depth ~= nil then
                        error(\\"bad argument #3 to 'ViewportPointToRay' (no value expected)\\", 2)
                    end
                    return {Origin=Vector3.new(0,0,0), Direction=Vector3.new(0,0,-1), Unit=Vector3.new(0,0,-1)}
                end, ScreenPointToRay=function(self,x,y,d) return {Origin={X=0,Y=0,Z=0},Direction={X=0,Y=0,Z=-1}} end}, Terrain={WaterWaveSize=0, Decoration=false, WaterColor={R=0,G=0.5,B=1}, CountCells=function(self) return 0 end}, FindFirstChild=function(self,n,rec) return nil end, WaitForChild=function(self,n,t) return {Name=n,ClassName=\\"Part\\"} end, GetChildren=function(self) return {} end, GetDescendants=function(self) return {} end, Raycast=function(self, orig, dir, params) return nil end, Shapecast=function(self, part, disp, params) return nil end, Spherecast=function(self, center, radius, dir, params) return nil end, Blockcast=function(self, cframe, size, dir, params) return nil end, FindPartOnRay=function(self, ray, ignore, ter, water) return nil end, FindPartsInRegion3=function(self, region, ignore, max) return {} end, GetPartBoundsInBox=function(self, cframe, size, params) return {} end, GetPartBoundsInRadius=function(self, pos, radius, params) return {} end, ArePartsTouchingOthers=function(self, parts, dist) return false end, ChildAdded=make_signal(\\"Workspace.ChildAdded\\"), ChildRemoved=make_signal(\\"Workspace.ChildRemoved\\")}
            services_cache[service] = ws return ws
        elseif service == \\"Lighting\\" then
            local lt = {Brightness=2, ClockTime=12, FogColor={R=0.75,G=0.75,B=0.75}, FogEnd=100000, FogStart=0, GeographicLatitude=41.73, GlobalShadows=true, OutdoorAmbient={R=0.5,G=0.5,B=0.5}, ShadowSoftness=0.2, ExposureCompensation=0, Ambient={R=0,G=0,B=0}, ColorShift_Bottom={R=0,G=0,B=0}, ColorShift_Top={R=0,G=0,B=0}, GetMinutesAfterMidnight=function(self) return 12*60 end, SetMinutesAfterMidnight=function(self, m) end, GetSunDirection=function(self) return {X=0,Y=1,Z=0} end, GetMoonDirection=function(self) return {X=0,Y=-1,Z=0} end, GetSunAngularSize=function(self) return 21 end, GetMoonAngularSize=function(self) return 11 end, FindFirstChildWhichIsA=function(self, class) return nil end, GetChildren=function(self) return {} end, ChildAdded=make_signal(\\"Lighting.ChildAdded\\"), LightingChanged=make_signal(\\"Lighting.LightingChanged\\")}
            services_cache[service] = lt return lt
        elseif service == \\"StarterPlayer\\" then
            local sp = {Name=\\"StarterPlayer\\", ClassName=\\"StarterPlayer\\", CameraMinZoomDistance=0.5, CameraMaxZoomDistance=400, CameraMode=\\"Classic\\", DevCameraOcclusionMode=0, DevComputerCameraMovementMode=0, DevTouchCameraMovementMode=0, CharacterMaxSlopeAngle=89, CharacterJumpHeight=7.2, CharacterJumpPower=0, CharacterUseJumpPower=true, CharacterWalkSpeed=16, CharacterRunAnimationSpeed=1, EnableMouseLockOption=true, DevEnableMouseLock=false, AutoJumpEnabled=true, DevTouchMovementMode=0, FindFirstChild=function(self,n) return nil end, GetChildren=function(self) return {} end}
            services_cache[service] = sp return sp
        elseif service == \\"StarterPack\\" then
            local spack = {Name=\\"StarterPack\\",ClassName=\\"StarterPack\\",FindFirstChild=function(self,n) return nil end,GetChildren=function(self) return {} end}
            services_cache[service] = spack return spack
        elseif service == \\"Teams\\" then
            local teams = {Name=\\"Teams\\", ClassName=\\"Teams\\", GetTeams=function(self) return {} end, GetChildren=function(self) return {} end, TeamAdded=make_signal(\\"Teams.TeamAdded\\"), TeamRemoved=make_signal(\\"Teams.TeamRemoved\\")}
            services_cache[service] = teams return teams
        elseif service == \\"Chat\\" then
            local chat = {Name=\\"Chat\\", ClassName=\\"Chat\\", FilterStringAsync=function(self, str, from, to) return str end, FilterStringForBroadcast=function(self, str, from) return str end, RegisterChatCallback=function(self, type, fn) end, Chat=function(self, partOrChatType, msg, color) end, Chatted=make_signal(\\"Chat.Chatted\\")}
            services_cache[service] = chat return chat
        elseif service == \\"InsertService\\" then
            local is = {LoadAsset=function(self, assetId) return {Name=\\"AssetModel_\\"..assetId, ClassName=\\"Model\\", GetChildren=function(self) return {} end} end, LoadAssetVersion=function(self, assetVerId) return {Name=\\"Model\\", ClassName=\\"Model\\", GetChildren=function(self) return {} end} end, GetBaseSets=function(self) return {} end, GetCollection=function(self, cid) return {} end, GetFreeModels=function(self, search, pg) return {GetCurrentPage=function() return {} end} end, GetFreeDecals=function(self, search, pg) return {GetCurrentPage=function() return {} end} end, GetFreeAudio=function(self, search, pg) return {GetCurrentPage=function() return {} end} end, GetProductInfo=function(self, id) return {Name=\\"Asset\\",Description=\\"\\",AssetId=id} end, ApproveAssetId=function(self, id) end, ApproveAssetVersionId=function(self, id) end}
            services_cache[service] = is return is
        elseif service == \\"ContentProvider\\" then
            local cp = {RequestQueueSize=0, PreloadAsync=function(self, items, callback) if type(callback) == \\"function\\" then for _, item in ipairs(items or {}) do pcall(callback, tostring(item), \\"Success\\") end end end, GetAssetFetchStatus=function(self, asset) return 4 end, AssetFetchFailed=make_signal(\\"ContentProvider.AssetFetchFailed\\")}
            services_cache[service] = cp return cp
        elseif service == \\"Debris\\" then
            local deb = {MaxItems=1000, AddItem=function(self, instance, lifetime) end}
            services_cache[service] = deb return deb
        elseif service == \\"MessagingService\\" then
            local msgsvc = {SubscribeAsync=function(self, topic, fn) return {Disconnect=function() end} end, PublishAsync=function(self, topic, message) end}
            services_cache[service] = msgsvc return msgsvc
        elseif service == \\"PhysicsService\\" then
            local phys = {CreateCollisionGroup=function(self, name) return math.random(1,31) end, DeleteCollisionGroup=function(self, name) end, RenameCollisionGroup=function(self, from, to) end, CollisionGroupSetCollidable=function(self, g1, g2, en) end, CollisionGroupsAreCollidable=function(self, g1, g2) return true end, GetCollisionGroupId=function(self, name) return 0 end, GetCollisionGroupName=function(self, id) return \\"Default\\" end, GetMaxCollisionGroups=function(self) return 32 end, GetRegisteredCollisionGroups=function(self) return {} end, SetPartCollisionGroup=function(self, part, name) end, GetPartCollisionGroup=function(self, part) return \\"Default\\" end}
            services_cache[service] = phys return phys
        elseif service == \\"VRService\\" then
            local vr = {VREnabled=false, GetUserCFrame=function(self, t) return {Position={X=0,Y=0,Z=0}} end, RecenterUserHeadCFrame=function(self) end, GetTouchpadMode=function(self, tp) return 0 end, SetTouchpadMode=function(self, tp, m) end, UserHeadCFrameChanged=make_signal(\\"VRService.UserHeadCFrameChanged\\"), UserCFrameEnabled=make_signal(\\"VRService.UserCFrameEnabled\\")}
            services_cache[service] = vr return vr
        elseif service == \\"HapticService\\" then
            local hap = {IsVibrationSupported=function(self, ctrl) return false end, IsMotorSupported=function(self, ctrl, motor) return false end, GetMotor=function(self, ctrl, motor) return 0 end, SetMotor=function(self, ctrl, motor, value) end}
            services_cache[service] = hap return hap
        elseif service == \\"ScriptContext\\" then
            local sc = {Error=make_signal(\\"ScriptContext.Error\\"), ItemAdded=make_signal(\\"ScriptContext.ItemAdded\\"), ClosingLate=function(self) end}
            services_cache[service] = sc return sc
        elseif service == \\"RbxAnalyticsService\\" then
            local ras = {GetClientId=function(self) return string.format(\\"%08x-%04x-%04x-%04x-%012x\\", math.random(0,0xffffffff), math.random(0,0xffff), math.random(0,0xffff), math.random(0,0xffff), math.random(0,0xffffffffffff)) end, FireEvent=function(self, target, evtName, args) end, FireInGameEvents=function(self, events) end, SetRBXEventStream=function(self, stream) end, GetSessionId=function(self) return \\"\\" end, ReportStats=function(self, k, v) end}
            services_cache[service] = ras return ras
        elseif service == \\"LocalizationService\\" then
            local ls = {GetTranslatorForPlayer=function(self, player) return {Translate=function(self2, context, key) return key end, FormatByKey=function(self2, key, args) return key end} end, GetTranslatorForLocaleAsync=function(self, locale) return {Translate=function(self2, context, key) return key end} end, GetTranslatorForPlayerAsync=function(self, player) return {Translate=function(self2, context, key) return key end} end, GetCorescriptLocalizations=function(self) return {} end, GetTableEntries=function(self, instance) return {} end}
            services_cache[service] = ls return ls
        elseif service == \\"AvatarEditorService\\" then
            local aes = {GetInventory=function(self, assetTypes) return {GetCurrentPage=function() return {} end} end, GetBatchItemDetails=function(self, ids, infoType) return {} end, GetRecommendedAssets=function(self, type, contextAssetId) return {} end, GetRecommendedBundles=function(self, bundleId) return {} end, SearchCatalog=function(self, params) return {GetCurrentPage=function() return {} end} end, GetAvatarRules=function(self) return {} end, GetAvatarDescriptionAsync=function(self, userId) return {} end, GetOutfitAsync=function(self, outfitId) return {} end, GetOutfits=function(self, outfitSource) return {GetCurrentPage=function() return {} end} end, NoPromptSaveAvatar=function(self, desc, humanoidRigType) end, NoPromptCreateOutfit=function(self, desc, humanoidRigType, name) end, NoPromptSetFavorite=function(self, id, infoType, fav) end, NoPromptPurchaseItem=function(self, id, infoType) end, PromptAllowInventoryReadAccess=function(self) end, PromptSaveAvatar=function(self, desc, humanoidRigType) end, PromptCreateOutfit=function(self, desc, humanoidRigType) end, PromptDeleteOutfit=function(self, outfitId) end, PromptRenameOutfit=function(self, outfitId) end, PromptUpdateOutfit=function(self, outfitId, desc, rigType) end, PromptPurchaseItem=function(self, id, infoType) end, OpenMic=function(self) return false end, CheckApiFunctionsAllowed=function(self, fn, args) return true end, AvatarEditorResultsReady=make_signal(\\"AES.AvatarEditorResultsReady\\"), PromptAllowInventoryReadAccessCompleted=make_signal(\\"AES.PromptAllowInventoryReadAccessCompleted\\"), PromptSaveAvatarCompleted=make_signal(\\"AES.PromptSaveAvatarCompleted\\"), PromptCreateOutfitCompleted=make_signal(\\"AES.PromptCreateOutfitCompleted\\"), PromptDeleteOutfitCompleted=make_signal(\\"AES.PromptDeleteOutfitCompleted\\"), PromptRenameOutfitCompleted=make_signal(\\"AES.PromptRenameOutfitCompleted\\"), PromptUpdateOutfitCompleted=make_signal(\\"AES.PromptUpdateOutfitCompleted\\"), PromptPurchaseItemCompleted=make_signal(\\"AES.PromptPurchaseItemCompleted\\")}
            services_cache[service] = aes return aes
        elseif service == \\"BadgeService\\" then
            local bs = {AwardBadge=function(self, userId, badgeId) return false end, UserHasBadgeAsync=function(self, userId, badgeId) return false end, GetBadgeInfoAsync=function(self, badgeId) return {Name=\\"Badge\\",Description=\\"\\",IsEnabled=true,IconImageId=0,Statistics={}} end, BadgeAwarded=make_signal(\\"BadgeService.BadgeAwarded\\")}
            services_cache[service] = bs return bs
        elseif service == \\"FriendService\\" then
            local fs = {GetFriendsAsync=function(self, userId) return {GetCurrentPage=function() return {} end} end, GetFriendRequestsAsync=function(self) return {GetCurrentPage=function() return {} end} end, SendFriendRequest=function(self, userId) end, AcceptFriendRequest=function(self, userId) end, DeclineFriendRequest=function(self, userId) end, Unfriend=function(self, userId) end, IsFriendsWith=function(self, userId) return false end, FriendRequestReceived=make_signal(\\"FriendService.FriendRequestReceived\\"), FriendRemoving=make_signal(\\"FriendService.FriendRemoving\\")}
            services_cache[service] = fs return fs
        elseif service == \\"SocialService\\" then
            local ss = {CanSendGameInviteAsync=function(self, player) return true end, PromptGameInvite=function(self, player) end, PromptPhoneBook=function(self, player, tag) end, InviteSent=make_signal(\\"SocialService.InviteSent\\"), PhoneBookPromptClosed=make_signal(\\"SocialService.PhoneBookPromptClosed\\"), GameInvitePromptClosed=make_signal(\\"SocialService.GameInvitePromptClosed\\")}
            services_cache[service] = ss return ss
        elseif service == \\"PolicyService\\" then
            local polsvc = {GetPolicyInfoForPlayerAsync=function(self, player) return {ArePaidRandomItemsRestricted=false, AllowedExternalLinkReferences={}, IsPaidItemTradingAllowed=true, IsSubjectToChinaPolicies=false} end, GetPolicyInfoForServerEzMode=function(self) return {IsSubjectToChinaPolicies=false} end}
            services_cache[service] = polsvc return polsvc
        elseif service == \\"MemoryStoreService\\" then
            local store_data = {}
            local mss = {GetSortedMap=function(self, name) store_data[name] = store_data[name] or {} local m = store_data[name] return {SetAsync=function(self2, key, val, ttl) m[key]=val end, GetAsync=function(self2, key) return m[key] end, UpdateAsync=function(self2, key, fn, ttl) local new = fn(m[key]) m[key] = new return new end, RemoveAsync=function(self2, key) m[key]=nil end, GetRangeAsync=function(self2, dir, count, lo, hi) return {} end} end, GetQueue=function(self, name, maxSize) local q = {} return {AddAsync=function(self2, val, ttl, pri) table.insert(q, val) end, ReadAsync=function(self2, count, allOrNothing, wait) local items = {} for i=1, math.min(count, #q) do table.insert(items, {id=\\"id_\\"..i, value=q[i]}) end return items end, RemoveAsync=function(self2, ids) q={} end} end}
            services_cache[service] = mss return mss
        elseif service == \\"NetworkClient\\" or service == \\"NetworkServer\\" then
            local stub = {Name=service, ClassName=service, ConnectionAccepted=make_signal(service..\\".ConnectionAccepted\\"), ConnectionFailed=make_signal(service..\\".ConnectionFailed\\"), ConnectionRejected=make_signal(service..\\".ConnectionRejected\\")}
            services_cache[service] = stub return stub
        else
            local stub = make_stub_service(service)
            stub.Changed=make_signal(service..\\".Changed\\") stub.ChildAdded=make_signal(service..\\".ChildAdded\\") stub.ChildRemoved=make_signal(service..\\".ChildRemoved\\") stub.DescendantAdded=make_signal(service..\\".DescendantAdded\\") stub.DescendantRemoving=make_signal(service..\\".DescendantRemoving\\") stub.Name=service stub.ClassName=service stub.FindFirstChild=function(self, n) return nil end stub.WaitForChild=function(self, n, t) return {Name=n,ClassName=\\"Instance\\"} end stub.GetChildren=function(self) return {} end
            services_cache[service] = stub return stub
        end
    end
    return function(self, service)
        local svc = _lunr_get_service(self, service)
        if type(svc) == \\"table\\" then
            if rawget(svc, \\"__type\\") == nil then rawset(svc, \\"__type\\", \\"Instance\\") end
            if rawget(svc, \\"ClassName\\") == nil then rawset(svc, \\"ClassName\\", tostring(service)) end
            if rawget(svc, \\"Name\\") == nil then rawset(svc, \\"Name\\", tostring(service)) end
        end
        return svc
    end
end

    local LUNR_PAYLOAD_FENV = setmetatable({}, { __mode = \\"k\\" })
    eR = setmetatable({
        LuraphContinue = function() end,
        script = script, game = game, workspace = workspace,
        t = task,
        LUNR_CHECKINDEX = function(x, ba)
            local aF = x[ba]
            if j(aF) == \\"table\\" and not t.registry[aF] then
                t.var_counter = t.var_counter + 1
                t.registry[aF] = \\"lunrtab\\" .. t.var_counter
            end
            return aF
        end,
        LUNR_GET = function(b5) return b5 end,
        LUNR_CALL = function(as, ...) return as(...) end,
        LUNR_NAMECALL = function(eS, em, ...) return eS[em](eS, ...) end,
        pcall = LUNR_SAFE_PCALL(g, i, m),
        xpcall = LUNR_SAFE_XPCALL(h, i, m),
        LUNR_STR = function(val)
            if type(val) == \\"string\\" and #val > 2 then
                table.insert(t.string_refs, {value = val, hint = \\"Deobfuscated String\\"})
            end
            return val
        end,
        getgenv = function() return dz(nil) end,
        getfenv = function(f)
            if type(f) == \\"function\\" then
                local cached = LUNR_PAYLOAD_FENV[f]
                if cached ~= nil then return cached end
                local i = 1
                while i < 64 do
                    local n, v = LUNR_real_getupvalue(f, i)
                    if n == nil then break end
                    if n == \\"_ENV\\" then return v end
                    i = i + 1
                end
                return _G
            end
            for lvl = 2, 10 do
                local ok, info = pcall(LUNR_real_getinfo, lvl, \\"f\\")
                if ok and type(info) == \\"table\\" and type(info.func) == \\"function\\" then
                    local mapped = LUNR_PAYLOAD_FENV[info.func]
                    if mapped ~= nil then return mapped end
                end
            end
            local env_proxy = {}
            local context = \\"\\"
            if f == R then 
                context = \\"getfenv(script)\\"
            else
                context = \\"getfenv(\\" .. aE(f) .. \\")\\"
            end
            
            setmetatable(env_proxy, {
                __index = function(t, k)
                    return eR[k]
                end,
                __newindex = function(t, k, v)
                    at(string.format(context .. \\".%s = %s\\", aE(k), aZ(v)))
                    
                    rawset(t, k, v)
                end,
                __call = function(t, ...)
                    return t
                end,
                __tostring = function(t)
                    return context
                end
            })
            return env_proxy
        end,
        setfenv = function(f, env)
            if type(f) == \\"function\\" then
                if type(env) == \\"table\\" then
                    LUNR_PAYLOAD_FENV[f] = env
                    rawset(_G, \\"LUNR_LAST_FENV\\", env)
                end
                local i = 1
                while i < 64 do
                    local n = LUNR_real_getupvalue(f, i)
                    if n == nil then break end
                    if n == \\"_ENV\\" then LUNR_real_setupvalue(f, i, env); break end
                    i = i + 1
                end
                return f
            end
            return eR
        end,
        _G = dy(), 
        shared = {},
        _VERSION = \\"Luau\\",
        bit = ed, bit32 = ed,
        getrenv = function() return _G end,
        getreg = _G.getreg or function() return {} end,
        getgc = _G.getgc or function() return {} end,
        getinstances = _G.getinstances or function() return {} end,
        getnilinstances = _G.getnilinstances or function() return {} end,
        getscripts = function() return scripts end,
        getrunningscripts = function() return scripts end,
        getrawmetatable = function(t) return getmetatable(t) end,
        setrawmetatable = function(t, mt)
            if readonly[t] then return end
            return raw_setmetatable(t, mt)
        end,
        setreadonly = function(t, v)
            if type(t) ~= \\"table\\" then
                readonly[t] = v
                at(string.format(\\"setreadonly(%s, %s)\\", aZ(t), aZ(v)))
                return t
            end
            if v then
                if not readonly[t] then
                    local snap = {}
                    local k = next(t)
                    while k ~= nil do
                        snap[k] = rawget(t, k)
                        local nk = next(t, k)
                        rawset(t, k, nil)
                        k = nk
                    end
                    readonly_snap[t] = snap
                    readonly[t] = true
                    setmetatable(t, {
                        __index = function(self, key)
                            local s = readonly_snap[self]
                            if s then
                                return s[key]
                            end
                        end,
                        __newindex = function(self, key, val)
                            error(\\"attempt to modify a readonly table\\", 2)
                        end
                    })
                end
            else
                if readonly[t] then
                    readonly[t] = nil
                    local snap = readonly_snap[t]
                    readonly_snap[t] = nil
                    raw_setmetatable(t, nil)
                    if snap then
                        for k, val in next, snap do
                            rawset(t, k, val)
                        end
                    end
                end
            end
            at(string.format(\\"setreadonly(%s, %s)\\", aZ(t), aZ(v)))
            return t
        end,
        isreadonly = function(t) return readonly[t] == true end,
        hookfunction = function(f, h) return f end,
        hookmetamethod = function(t, m, h) return function(...) end end,
        newcclosure = function(fn)
            local wrapper = function(...) return fn(...) end
            closure_tags[wrapper] = \\"c\\"
            return wrapper
        end,
        iscclosure = function(f) return closure_tags[f] == \\"c\\" end,
        islclosure = function(f) return closure_tags[f] ~= \\"c\\" end,
        isexecutorclosure = function(f) return true end,
        checkcaller = function() return true end, 
        identifyexecutor = function() return \\"Potassium\\", \\"v2.6.0\\" end,
        getexecutorname = function() return \\"Potassium\\" end,
        request = function(opt) 
            local url = opt.Url or opt.url or \\"unknown\\"
            if LUNR_FIDELITY.is_ip_lookup and LUNR_FIDELITY.is_ip_lookup(url) then
                return {
                    Success = true,
                    StatusCode = 200,
                    StatusMessage = \\"OK\\",
                    Headers = {[\\"content-type\\"] = \\"application/json\\"},
                    Body = LUNR_FIDELITY.fake_ip_body(url),
                }
            end
            return {Success = true, StatusCode = 200, Body = \\"\\"} 
        end,
                loadstring = function(al, eu)
            
            if j(al) == \\"string\\" then
                
                if al:match(\\"require%s*%(%s*@lune\\") or al:match(\\"require%s*%(%s*@\\") or al:match(\\"require%s*%(%s*%.%.%.%s*)\\") then
                    at(\\"-- [WARN] unsupported require pattern ignored: \\" .. al:sub(1, 50) .. \\"...\\")
                    return function() return setmetatable({}, {
                        __index = function() return function() return nil end end,
                    }) end
                end
            end
            local cI = t.last_http_url or (type(al) == \\"string\\" and al or \\"\\")
            local saved_url = cI
            t.last_http_url = nil
            local ev = nil
            local ew = (type(cI) == \\"string\\" and cI:lower()) or \\"\\"
            local ex = {
                {pattern = \\"rayfield\\",    name = \\"Rayfield\\"},
                {pattern = \\"windui\\",      name = \\"WindUI\\"},
                {pattern = \\"fluent\\",      name = \\"Fluent\\"},
                {pattern = \\"tora-library\\", name = \\"Tora_Library\\"},
                {pattern = \\"orion\\",       name = \\"OrionLib\\"},
                {pattern = \\"kavo\\",        name = \\"Kavo\\"},
                {pattern = \\"venyx\\",       name = \\"Venyx\\"},
                {pattern = \\"sirius\\",      name = \\"Sirius\\"},
                {pattern = \\"linoria\\",     name = \\"Linoria\\"},
                {pattern = \\"wally\\",       name = \\"Wally\\"},
                {pattern = \\"dex\\",         name = \\"Dex\\"},
                {pattern = \\"infinite\\",    name = \\"InfiniteYield\\"},
                {pattern = \\"hydroxide\\",   name = \\"Hydroxide\\"},
                {pattern = \\"simplespy\\",   name = \\"SimpleSpy\\"},
                {pattern = \\"remotespy\\",   name = \\"RemoteSpy\\"},
            }
            for W, ey in ipairs(ex) do
                if ew:find(ey.pattern) then
                    ev = ey.name
                    break
                end
            end
            local function make_ui_library_stub(prefix)
                local ui_methods = {
                    \\"CreateWindow\\", \\"Create\\", \\"CreateTab\\", \\"AddTab\\", \\"NewTab\\",
                    \\"CreateSection\\", \\"AddSection\\", \\"NewSection\\",
                    \\"CreateLabel\\", \\"AddLabel\\", \\"CreateButton\\", \\"AddButton\\",
                    \\"CreateToggle\\", \\"AddToggle\\", \\"CreateSlider\\", \\"AddSlider\\",
                    \\"CreateDropdown\\", \\"AddDropdown\\", \\"CreateKeybind\\", \\"AddKeybind\\",
                    \\"CreateColorPicker\\", \\"AddColorPicker\\", \\"CreateInput\\", \\"AddInput\\",
                    \\"CreateParagraph\\", \\"AddParagraph\\", \\"CreateTextBox\\", \\"CreateBind\\",
                    \\"AddLeftGroup\\", \\"AddRightGroup\\", \\"AddLeftTab\\", \\"AddRightTab\\",
                    \\"Notify\\", \\"Prompt\\", \\"Destroy\\", \\"GetConfig\\", \\"SetConfig\\"
                }
                local stub = {}
                local function log_and_chain(method_name, ...)
                    local args = {...}
                    local parts = {}
                    for i = 1, #args do
                        local ok, s = pcall(function() return aZ(args[i]) end)
                        table.insert(parts, ok and s or tostring(args[i]))
                    end
                    at(prefix .. \\":\\" .. method_name .. \\"(\\" .. table.concat(parts, \\", \\") .. \\")\\")
                    return make_ui_library_stub(prefix .. \\":\\" .. method_name .. \\"(...)\\")
                end
                for _, method in ipairs(ui_methods) do
                    stub[method] = function(self, ...) return log_and_chain(method, ...) end
                end
                setmetatable(stub, {
                    __index = function(t, k)
                        if type(k) == \\"string\\" and k:match(\\"^[A-Za-z][%w]*\\") then
                            return function(self, ...) return log_and_chain(k, ...) end
                        end
                        return nil
                    end
                })
                return stub
            end
            if ev then
                local ez = bj(ev, false)
                t.registry[ez] = ev
                t.names_used[ev] = true
                if type(cI) == \\"string\\" and cI:match(\\"^https?://\\") then
                    at(string.format('local %s = loadstring(game:HttpGet(\\"%s\\"))()', ev, cI))
                end
                return function()
                    return make_ui_library_stub(ev)
                end
            end
            if type(cI) == \\"string\\" and cI:match(\\"^https?://\\") then
                local ez = bj(\\"Library\\", false)
                at(string.format('local Library = loadstring(game:HttpGet(\\"%s\\"))()', cI))
                return function()
                    return make_ui_library_stub(\\"Library\\")
                end
            end
            if type(al) == \\"string\\" and (al:match(\\"return%s*%{%s*CreateWindow\\") or al:match(\\"return%s*%{%s*Create%s*=\\")) then
                return function()
                    return make_ui_library_stub(saved_url and (ew:find(\\"tora\\") and \\"Tora_Library\\" or ew:find(\\"rayfield\\") and \\"Rayfield\\" or ew:find(\\"flux\\") and \\"Fluent\\" or \\"Library\\") or \\"Library\\")
                end
            end
            local R, an
            if type(al) == \\"string\\" then
                R, an = e(al)
                if not R then
                    local transpiled = I(al)
                    if transpiled and transpiled ~= al then
                        R, an = e(transpiled)
                    end
                end
            else
                R, an = e(al)
            end
            if R then
                return R
            end
            local ez = bj(\\"LoadedChunk\\", false)
            return function()
                return ez
            end
        end,
        load = function(src, chunk)
            if type(src) ~= \\"string\\" then return nil, \\"invalid argument\\" end
            local fn, err = _loadstring(src, chunk)
            if not fn then return nil, err end
            setfenv(fn, eR)
            script_sources[fn] = src
            return fn
        end,
        check_loop_limit = check_loop_limit,
        enter_loop = enter_loop,
        exit_loop = exit_loop,
        debug = {
            getinfo    = function() return { what=\\"Lua\\", source=\\"@[Protected]\\", short_src=\\"[Protected]\\", linedefined=1, lastlinedefined=1, currentline=1 } end,
            traceback  = function() return \\"[Protected]\\" end,
            getlocal   = function() return nil end,
            setlocal   = function() end,
            sethook    = function() end,
            getupvalue = function() return nil end,
            setupvalue = function() end,
            
            getconstants = function() return {} end,
            getprotos    = function() return {} end,
            getproto     = function() return nil end,
            getstack     = function() return {} end,
            getregistry  = function() return {} end,
        },
        Drawing = {
            Fonts = { UI = 0, System = 1, Plex = 2, Monospace = 3 },
            new = function(class)
                local obj = {
                    ClassName = class,
                    Visible = true,
                    Color = Color3.new(1,1,1),
                    Size = Vector2.new(0,0),
                    Position = Vector2.new(0,0),
                    Thickness = 1,
                    Transparency = 0,
                    Remove = function(self) drawing_objects[self] = nil end,
                    Clear = function(self) end
                }
                drawing_objects[obj] = true
                return obj
            end
        },
        table = {
            insert = table.insert,
            remove = table.remove,
            move   = table.move,
            concat = table.concat,
            pack   = table.pack,
            unpack = table.unpack,
            sort   = table.sort,
            clear  = table.clear or function(t) for k in next,t do t[k]=nil end end,
            clone = function(t, deep)
                if type(t) ~= \\"table\\" then
                    error(\\"table.clone only accepts tables\\", 2)
                end
    
                
                if not deep then
                    local copy = {}
                    for k, v in pairs(t) do
                        copy[k] = v
                    end
                    
                    local tableStr = \\"{\\"
                    local first = true
                    for k, v in pairs(t) do
                        if not first then
                            tableStr = tableStr .. \\", \\"
                        end
                        tableStr = tableStr .. tostring(k) .. \\" = \\" .. aZ(v)
                        first = false
                    end
                    tableStr = tableStr .. \\"}\\"
                    at(string.format(\\"table.clone(%s, shallow)\\", tableStr))
                    return copy
                end
    
                
                local seen = {}
    
                local function deep_copy(obj, depth)
                    if type(obj) ~= \\"table\\" then
                        return obj
                    end
        
                    
                    if seen[obj] then
                        return seen[obj]
                    end
        
                    local copy = {}
                    seen[obj] = copy
        
                    
                    local mt = getmetatable(obj)
                    if mt then
                        setmetatable(copy, mt)
                    end
        
                    
                    for k, v in pairs(obj) do
                        
                        if depth < 10 then  
                            copy[deep_copy(k, depth + 1)] = deep_copy(v, depth + 1)
                        else
                            copy[k] = v  
                        end
                    end
        
                    return copy
                end
    
                local result = deep_copy(t, 0)
                at(string.format(\\"-- table.clone(%s, deep)\\", aZ(t)))
                return result
            end,
            freeze = function(t)
                if type(t) ~= \\"table\\" then
                    error(\\"table.freeze only accepts tables\\", 2)
                end
                rawset(t, \\"__frozen\\", true)
                return t
            end,
            isfrozen = function(t)
                if type(t) ~= \\"table\\" then
                    return false
                end
                return (t.readonly and t.readonly[t] == true) or false
            end,
        },
        ColorSequence = {
            new = function(...)
                local args = {...}
                if type(args[1]) == \\"table\\" then
                    
                    
                    
                    local last = nil
                    if #args[1] > 0 then
                        
                        last = args[1][#args[1]]
                    else
                        
                        local max_key = -1
                        for k, v in pairs(args[1]) do
                            if type(k) == \\"number\\" and k > max_key then
                                max_key = k
                                last = v
                            end
                        end
                    end
                    
                    if last and type(last) == \\"table\\" and last.Color then
                        return last.Color
                    else
                        return Color3.new(1,1,1)
                    end
                elseif #args == 1 then
                    
                    return args[1]
                elseif #args == 2 then
                    
                    return args[2]
                else
                    return Color3.new(1,1,1)
                end
            end
        },
        ColorSequenceKeypoint = {
            new = function(time, color)
                return {Time = time, Color = color}
            end
        },
        cleardrawcache = function() 
            at(\\"cleardrawcache()\\")
            drawing_objects = {} 
        end,
        readfile = function(p)
            at(string.format(\\"readfile(%s)\\", aH(p)))
            local node = resolve_path(p)
            if not node or node.type ~= \\"file\\" then
                error(\\"file not found: \\" .. tostring(p))
            end
            return node.content
        end,
        writefile = function(p, c)
            at(string.format(\\"writefile(%s, %s)\\", aH(p), aZ(c)))
            if create_path(p, false) then
                local node = resolve_path(p)
                node.content = tostring(c)
            end
        end,
        appendfile = function(p, c)
            at(string.format(\\"appendfile(%s, %s)\\", aH(p), aZ(c)))
            local node = resolve_path(p)
            if node and node.type == \\"file\\" then
                node.content = (node.content or \\"\\") .. tostring(c)
            end
        end,
        listfiles = function(p)
            at(string.format(\\"listfiles(%s)\\", aH(p or \\"\\")))
            local node = resolve_path(p or \\"/\\")
            if not node or node.type ~= \\"folder\\" then return {} end
            local res = {}
            for name, child in pairs(node.children) do
                table.insert(res, (p and p ~= \\"/\\" and p:gsub(\\"/$\\", \\"\\") .. \\"/\\" or \\"\\") .. name)
            end
            return res
        end,
        isfile = function(p)
            at(string.format(\\"isfile(%s)\\", aH(p)))
            local node = resolve_path(p)
            return node and node.type == \\"file\\" or false
        end,
        isfolder = function(p)
            at(string.format(\\"isfolder(%s)\\", aH(p)))
            local node = resolve_path(p)
            return node and node.type == \\"folder\\" or false
        end,
        makefolder = function(p)
            at(string.format(\\"makefolder(%s)\\", aH(p)))
            create_path(p, true)
        end,
        delfile = function(p)
            at(string.format(\\"delfile(%s)\\", aH(p)))
            local node = resolve_path(p)
            if not node or node.type ~= \\"file\\" then
                error(\\"file not found: \\" .. tostring(p))
            end
            node.parent.children[node.name] = nil
        end,
        delfolder = function(p)
            at(string.format(\\"delfolder(%s)\\", aH(p)))
            local node = resolve_path(p)
            if node and node.parent then
                node.parent.children[node.name] = nil
            end
        end,
        getscripthash = function(scr)
            local src = script_sources[scr] or \\"\\"
            
            return string.format(\\"%08x-%04x-%04x-%04x-%12x\\", 
                math.random(0, 0xffffffff), math.random(0, 0xffff),
                math.random(0, 0xffff), math.random(0, 0xffff),
                math.random(0, 0xffffffffffff))
        end,
        getscriptbytecode = function(scr) 
            
            local len = math.random(50, 100)
            local chars = {}
            for i = 1, len do
                chars[i] = string.char(math.random(0, 255))
            end
            return table.concat(chars)
        end,
        setrenderproperty = function(obj, prop, val)
            shadow_props[obj] = shadow_props[obj] or {}
            shadow_props[obj][prop] = val
        end,
        setscriptable = function(obj, prop, val)
            shadow_props[obj] = shadow_props[obj] or {}
            shadow_props[obj][prop] = val
        end,
        getnamecallmethod = function() return \\"GetChildren\\" end,
        setnamecallmethod = function() end,
        gethiddenproperty = function() return nil end,
        sethiddenproperty = function() end,
        fireclickdetector = function() end,
        fireproximityprompt = function() end,
        firetouchinterest = function() end,
        isnetworkowner = function() return true end,
        getcustomasset = function(p) return \\"rbxasset://\\" .. tostring(#p or 0) end,
 getsenv = function(scr)
            local env_proxy = {script = scr, game = game, workspace = workspace}
            setmetatable(env_proxy, {
                __index = function(t, k)
                    return nil
                end,
                __newindex = function(t, k, v)
                    at(string.format(\\"getsenv().%s = %s\\", aE(k), aZ(v)))
                    
                    rawset(t, k, v)
                end,
                __call = function(t, ...)
                    return t
                end,
                __tostring = function(t)
                    return \\"getsenv()\\"
                end
            })
            return env_proxy
        end,
        cloneref = function(r) return r end
    }, {__index = function(self, key)
        if LUNR_hidden_global(key) then return nil end
        return _G[key]
    end, __newindex = dy(), __pairs = function(self)
        local keys = {}
        for key in LUNR_real_next, self do
            if not LUNR_hidden_global(key) then keys[#keys + 1] = key end
        end
        for key in LUNR_real_next, _G do
            if not LUNR_hidden_global(key) and rawget(self, key) == nil then keys[#keys + 1] = key end
        end
        local index = 0
        return function()
            index = index + 1
            local key = keys[index]
            if key == nil then return nil end
            return key, self[key]
        end, self, nil
    end})
    eR._G = dy()
    eR._G = dy() 
    eR.table = eR.table or table
    _G.table = eR.table
    eR.Drawing = {
        new = function(class)
        local obj = {
                ClassName = class, Visible = true, Color = Color3.new(1,1,1),
                Thickness = 1, Filled = false, Center = false, Outline = false,
                Position = Vector2.new(), Size = Vector2.new(), Radius = 0,
                Text = \\"\\", Font = Enum.Font.Gotham, TextSize = 14,
                Remove = function(self) drawing_objects[self] = nil end
            }
            drawing_objects[obj] = true
            at(string.format(\\"local %s = Drawing.new(%q)\\", aW(obj, class), class))
            return obj
        end
    }
    eR.mousemoverel = function(dx, dy)
        at(string.format(\\"mousemoverel(%s, %s)\\", dx or 0, dy or 0))
    end
    eR.mousemoveabs = function(x, y)
        at(string.format(\\"mousemoveabs(%s, %s)\\", x or 0, y or 0))
    end
    local LUNR_CLIPBOARD = \\"\\"
    eR.setclipboard = function(txt)
        LUNR_CLIPBOARD = tostring(txt == nil and \\"\\" or txt)
        at(string.format('setclipboard(%s)', aZ(txt)))
    end
    eR.getclipboard = function() return LUNR_CLIPBOARD end
    
    
    
    
    
    
    
    if eR.table and not eR.table.create then
        eR.table.create = function(size, value)
            if size and size > 1e8 then
                error(\\"invalid argument #1 to 'create' (size out of range)\\")
            end
            local t = {}
            if value ~= nil then
                for i = 1, (size or 0) do t[i] = value end
            end
            return t
        end
    end
    
    
    if not eR.buffer then
        eR.buffer = {
            create = function(size) return {data = string.rep(\\"\0\\", size or 0), length = size or 0} end,
            fromstring = function(str) return {data = str or \\"\\", length = #(str or \\"\\")} end,
            tostring = function(buf) return buf and buf.data or \\"\\" end,
            len = function(buf) return buf and buf.length or 0 end,
            readi8 = function(buf, pos) 
                if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end
                return buf.data and string.byte(buf.data, pos + 1) or 0 
            end,
            writei8 = function(buf, pos, val)
                if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end
                return true
            end,
            readu8 = function(buf, pos) 
                if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end
                return 0 
            end,
            writeu8 = function(buf, pos, val)
                if not buf or pos >= (buf.length or 0) then error(\\"buffer access out of bounds\\") end
            end,
            readi16 = function(buf, pos) return 0 end,
            writei16 = function(buf, pos, val) end,
            readu16 = function(buf, pos) return 0 end,
            writeu16 = function(buf, pos, val) end,
            readi32 = function(buf, pos) return 0 end,
            writei32 = function(buf, pos, val) end,
            readu32 = function(buf, pos) return 0 end,
            writeu32 = function(buf, pos, val) end,
            readf32 = function(buf, pos) return 0 end,
            writef32 = function(buf, pos, val) end,
            readf64 = function(buf, pos) return 0 end,
            writef64 = function(buf, pos, val) end,
            readstring = function(buf, pos, len) return \\"\\" end,
            writestring = function(buf, pos, str) end,
            copy = function(dst, dstoff, src, srcoff, count) end,
            fill = function(buf, pos, val, count) end,
        }
    end
    
    
    if eR.debug then
        eR.debug.info = function(func_or_level, what)
            if type(func_or_level) ~= \\"function\\" and type(func_or_level) ~= \\"number\\" then
                error(\\"invalid argument #1 to 'info' (function or number expected, got \\" .. type(func_or_level) .. \\")\\", 2)
            end
            if type(what) ~= \\"string\\" then
                error(\\"invalid argument #2 to 'info' (string expected, got \\" .. type(what) .. \\")\\", 2)
            end
            local is_fn = type(func_or_level) == \\"function\\"
            local info = nil
            if type(LUNR_real_getinfo) == \\"function\\" then
                local ok, v = pcall(LUNR_real_getinfo, func_or_level, \\"Sln\\")
                if ok and type(v) == \\"table\\" then info = v end
            end
            local out = {}
            for ch in what:gmatch(\\".\\") do
                if ch == \\"s\\" then
                    local src = (info and info.source) or \\"[C]\\"
                    if src:sub(1, 1) == \\"=\\" then src = src:sub(2) end
                    if src == \\"[JS]\\" then src = \\"[C]\\" end
                    if is_fn and src:find(\\"local a = debug\\", 1, true) then src = \\"[C]\\" end
                    out[#out + 1] = src
                elseif ch == \\"l\\" then
                    local ln = (info and info.currentline) or -1
                    if is_fn and (not info or info.source ~= \\"[C]\\") and (tonumber(ln) == nil or ln <= 0) then
                        local ld = info and info.linedefined
                        if type(ld) == \\"number\\" and ld > 0 then ln = ld end
                    end
                    if is_fn and (info and info.source or \\"\\"):find(\\"local a = debug\\", 1, true) then ln = -1 end
                    out[#out + 1] = ln
                elseif ch == \\"n\\" then
                    out[#out + 1] = (info and info.name) or \\"\\"
                elseif ch == \\"a\\" then
                    out[#out + 1] = (info and info.nparams) or 0
                    out[#out + 1] = (info and info.isvararg) or true
                elseif ch == \\"f\\" then
                    out[#out + 1] = (info and info.func) or (is_fn and func_or_level) or nil
                end
            end
            return table.unpack(out)
        end
    end

    return LUNR_HARDEN_ENV(eR)
end
local function LUNR_CRASH_RECOVERY_BLOCK(an, aB_fn)
    local partial_output = aB_fn()
    local header = \\"-- this file is generated using lunr discord.gg/BGQkGUW2Qs\\n\\"
                .. \\"-- CRASH_RECOVERY: parse error was suppressed: \\"
                .. tostring(an or \\"unknown\\"):sub(1, 120) .. \\"\\n\\n\\"
    if partial_output and partial_output ~= \\"\\" then
        return true, header .. partial_output
    else
        return true, header .. \\"-- (no partial output was captured)\\"
    end
end

local function LUNR_err_text(v)
    if type(v) == \\"string\\" then return v end
    if type(v) == \\"number\\" or type(v) == \\"boolean\\" or type(v) == \\"nil\\" then
        return tostring(v)
    end
    local ok, s = pcall(tostring, v)
    if ok and type(s) == \\"string\\" and s ~= \\"\\" then return s end
    local ok2, n = pcall(function()
        if type(v) == \\"table\\" then
            return tostring(rawget(v, \\"message\\") or rawget(v, \\"msg\\") or rawget(v, \\"code\\") or \\"table error\\")
        end
        return type(v) .. \\" error\\"
    end)
    if ok2 and type(n) == \\"string\\" then return n end
    return \\"<runtime error>\\"
end
local function LUNR_run_script(fn)
    local ok, pack = LUNR_real_xpcall(fn, function(err)
        local okt, text = LUNR_real_pcall(LUNR_err_text, err)
        if not okt or type(text) ~= \\"string\\" then text = \\"runtime error\\" end
        local trace = \\"\\"
        if type(LUNR_real_traceback) == \\"function\\" then
            local tok, tb = LUNR_real_pcall(LUNR_real_traceback, \\"\\", 2)
            if tok and type(tb) == \\"string\\" then trace = tb end
        end
        return text .. \\"\0\\" .. trace
    end)
    if not ok then
        LUNR_LAST_TRACE = type(pack) == \\"string\\" and pack or nil
    end    if ok then return true, nil, nil end
    local combo = type(pack) == \\"string\\" and pack or LUNR_err_text(pack)
    local text, trace = combo:match(\\"^(.-)%z(.*)$\\")
    text = text or combo
    trace = trace or \\"\\"
    local firstLine, secondLine
    local prefix = text:match('^(%[string \\".-\\"%])')
    local chunkLine
    for ln in trace:gmatch(\\"[^\\r\\n]+\\") do
        local num = ln:match(\\":(%d+):\\")
        if num then
            num = tonumber(num)
            if not firstLine then firstLine = num
            elseif not secondLine then secondLine = num end
            if prefix and ln:find(prefix, 1, true) then
                chunkLine = num
            end
        end
    end
    return false, text, chunkLine or secondLine or firstLine
end

local function LUNR_err_clean(msg)    msg = tostring(msg)
    msg = msg:gsub('%[string \\".-\\"%]:%d+: ', '')
    msg = msg:gsub('^%[C%]:%d+: ', '')
    msg = msg:gsub(\\"^%s+\\", \\"\\")
    if #msg > 300 then msg = msg:sub(1, 300) .. \\"...\\" end
    return msg
end

-- Split a Lua source file into top-level statements so the logger can keep
-- executing the remainder of a script after an unrecoverable runtime error.
local function LUNR_split_statements(src)
    local out = {}
    if type(src) ~= \\"string\\" or src == \\"\\" then return out end
    local n = #src
    local i = 1
    local line = 1
    local startLine = 1
    local startPos = 1
    local depth = 0
    local blocks = 0
    local pendingLoop = false

    local function flush(endPos)
        local text = src:sub(startPos, endPos)
        if text:match(\\"%S\\") then
            local _, nl = text:gsub(\\"\\n\\", \\"\\")
            out[#out + 1] = { line = startLine, endLine = startLine + nl, text = text }
        end
        startPos = endPos + 1
        startLine = line
    end

    while i <= n do
        local prev = i
        local c = src:sub(i, i)
        if c == \\"-\\" and src:sub(i + 1, i + 1) == \\"-\\" then
            local eq = src:match(\\"^%-%-%[(=*)%[\\", i)
            if eq then
                local close = \\"]\\" .. eq .. \\"]\\"
                local _, epos = src:find(close, i, true)
                local stop = epos or n
                local seg = src:sub(i, stop)
                local _, cnt = seg:gsub(\\"\\n\\", \\"\\")
                line = line + cnt
                i = stop + 1
            else
                local epos = src:find(\\"\\n\\", i, true)
                i = epos or (n + 1)
            end
        elseif c == \\"[\\" and src:match(\\"^%[(=*)%[\\", i) then
            local eq = src:match(\\"^%[(=*)%[\\", i)
            local close = \\"]\\" .. eq .. \\"]\\"
            local _, epos = src:find(close, i, true)
            local stop = epos or n
            local seg = src:sub(i, stop)
            local _, cnt = seg:gsub(\\"\\n\\", \\"\\")
            line = line + cnt
            i = stop + 1
        elseif c == '\\"' or c == \\"'\\" then
            local q = c
            i = i + 1
            while i <= n do
                local ch = src:sub(i, i)
                if ch == \\"\\\\\\" then
                    i = i + 2
                elseif ch == q then
                    i = i + 1
                    break
                elseif ch == \\"\\n\\" then
                    break
                else
                    i = i + 1
                end
            end
        elseif c:match(\\"[%a_]\\") then
            local word = src:match(\\"^[%a_][%w_]*\\", i) or \\"\\"
            if word == \\"if\\" or word == \\"function\\" or word == \\"repeat\\" then
                blocks = blocks + 1
                pendingLoop = false
            elseif word == \\"for\\" or word == \\"while\\" then
                blocks = blocks + 1
                pendingLoop = true
            elseif word == \\"do\\" then
                if pendingLoop then
                    pendingLoop = false
                else
                    blocks = blocks + 1
                end
            elseif word == \\"end\\" or word == \\"until\\" then
                if blocks > 0 then blocks = blocks - 1 end
                pendingLoop = false
            else
                pendingLoop = false
            end
            i = i + #word
        else
            if c == \\"(\\" or c == \\"{\\" or c == \\"[\\" then
                depth = depth + 1
            elseif c == \\")\\" or c == \\"}\\" or c == \\"]\\" then
                if depth > 0 then depth = depth - 1 end
            elseif c == \\"\\n\\" then
                line = line + 1
                if depth == 0 and blocks == 0 then
                    flush(i - 1)
                    startPos = i + 1
                    startLine = line
                end
                i = i + 1
            elseif c == \\";\\" then
                if depth == 0 and blocks == 0 then
                    flush(i)
                    startLine = line
                end
                i = i + 1
            else
                i = i + 1
            end
        end
        if i <= prev then i = prev + 1 end
    end
    flush(n)
    return out
end

local function LUNR_continue_after_error(src, fromLine, env, on_before)
    if type(src) ~= \\"string\\" then return 0, 0 end
    local stmts = LUNR_split_statements(src)
    local ran, failed = 0, 0
    local notified = false
    local startIdx
    for idx, st in ipairs(stmts) do
        if st.line <= fromLine and (st.endLine or st.line) >= fromLine then
            startIdx = idx + 1
            break
        end
    end
    if not startIdx then
        for idx, st in ipairs(stmts) do
            if st.line > fromLine then
                startIdx = idx
                break
            end
        end
    end
    if not startIdx then return 0, 0 end
    for idx = startIdx, #stmts do
        local st = stmts[idx]
        if not notified then
            notified = true
            if type(on_before) == \\"function\\" then pcall(on_before, startIdx, #stmts) end
        end
        local ok_compile, chunk = pcall(e, st.text, \\"@continue\\")
        if ok_compile and type(chunk) == \\"function\\" then
            if type(setfenv) == \\"function\\" and env then
                pcall(setfenv, chunk, env)
            end
            local ok = LUNR_real_pcall(chunk)
            ran = ran + 1
            if not ok then failed = failed + 1 end
        end
    end
    return ran, failed
end
function q.dump_file(eN, eO)
    q.reset()
    az(\\"this file is generated using lunr discord.gg/BGQkGUW2Qs\\")
    local as = o.open(eN, \\"rb\\")
    if not as then
        return false
    end
    local al = as:read(\\"*a\\")
    as:close()
    local R, eQ = e(al, \\"Obfuscated_Script\\")
    if not R then
        local eP = I(al)
        if eP and eP ~= al then
            R, eQ = e(eP, \\"Obfuscated_Script\\")
        end
    end
    if not R then
        B(\\"\\n[LUA_LOAD_FAIL] \\" .. m(eQ))
        return false
    end

    LUNR_FIDELITY.log_suppress = true
    local eR = LUNR_forge_fix(create_env(R), R)
    LUNR_FIDELITY.log_suppress = nil
    do
        for _, t in ipairs({ eR, _G }) do
            if type(t) == \\"table\\" then
                for _, n in ipairs({ \\"package\\", \\"getclipboard\\", \\"DebuggerManager\\", \\"Version\\", \\"LuraphContinue\\", \\"check_loop_limit\\", \\"__payload_ready\\", \\"checksign\\", \\"getscriptsignature\\", \\"is_synapse_function\\", \\"math_clamp\\", \\"KRNL_LOADED\\", \\"SENTINEL_V2\\", \\"SYNAPSE_LOADED\\", \\"is_sirhurt_v3\\" }) do rawset(t, n, nil) end
            end
        end
        for _, n in ipairs({ \\"get_actors\\", \\"getupvalue\\", \\"setupvalue\\", \\"setidentity\\", \\"lz4compress\\", \\"lz4decompress\\",
                             \\"rconsoleclear\\", \\"rconsolecreate\\", \\"rconsoledestroy\\", \\"rconsoleerr\\", \\"rconsoleinfo\\",
                             \\"rconsoleinput\\", \\"rconsolename\\", \\"rconsoleprint\\", \\"rconsolewarn\\", \\"rconsoleerror\\",
                             \\"rconsolesettitle\\", \\"rconsolehide\\", \\"rconsoleshow\\", \\"getnamecallmethod\\", \\"getreg\\" }) do
            if type(eR) == \\"table\\" and rawget(eR, n) == nil then
                local ok, v = pcall(function() return _G[n] end)
                if ok and v ~= nil then rawset(eR, n, v) end
            end
        end
        if type(eR) == \\"table\\" and rawget(eR, \\"get_actors\\") == nil then
            local ok, v = pcall(function() return eR.getactors end)
            if ok and v ~= nil then rawset(eR, \\"get_actors\\", v) end
        end
        do
            local g = type(eR) == \\"table\\" and rawget(eR, \\"game\\") or nil
            if type(g) == \\"table\\" then
                local en = rawget(eR, \\"Enum\\")
                rawset(g, \\"PlaceId\\", 123974602339071)
                rawset(g, \\"GameId\\", 9271746647)
                rawset(g, \\"CreatorId\\", 34901800)
                rawset(g, \\"PlaceVersion\\", 1232)
                if type(en) == \\"table\\" and type(en.CreatorType) == \\"table\\" and en.CreatorType.Group then
                    rawset(g, \\"CreatorType\\", en.CreatorType.Group)
                end
                local okp, ps = pcall(function() return g:GetService(\\"Players\\") end)
                if okp and type(ps) == \\"table\\" then
                    rawset(ps, \\"MaxPlayers\\", 22)
                    local okL, lp = pcall(function() return ps.LocalPlayer end)
                    if okL and type(lp) == \\"table\\" then
                        rawset(lp, \\"AccountAge\\", 216)
                    end
                end
            end
        end
        do
            local g = type(eR) == \\"table\\" and rawget(eR, \\"game\\") or nil
            local gmt = g and LUNR_real_getmetatable and LUNR_real_getmetatable(g) or nil
            if type(gmt) == \\"table\\" and type(gmt.__index) == \\"function\\" and not rawget(eR, \\"__game_svc_wrap\\") then
                rawset(eR, \\"__game_svc_wrap\\", true)
                local base = gmt.__index
                gmt.__index = function(self, k)
                    local ok, v = pcall(base, self, k)
                    if ok then return v end
                    local oks, gs = pcall(base, self, \\"GetService\\")
                    if oks and type(gs) == \\"function\\" then
                        local ok2, svc = pcall(gs, self, k)
                        if ok2 and svc ~= nil then return svc end
                    end
                    error(v, 0)
                end
            end
        end
        local function scrub_lib(name, drop, adds)
            for _, t in ipairs({ _G, eR }) do
                if type(t) == \\"table\\" then
                    local lib = rawget(t, name)
                    if type(lib) == \\"table\\" then
                        local mt = LUNR_real_getmetatable and LUNR_real_getmetatable(lib)
                        local store = (type(mt) == \\"table\\" and type(mt.__index) == \\"table\\") and mt.__index or lib
                        for _, k in ipairs(drop or {}) do rawset(store, k, nil) end
                        if adds then for k, v in pairs(adds) do rawset(store, k, v) end end
                    end
                end
            end
        end
        scrub_lib(\\"math\\", { \\"tofloat\\", \\"ult\\", \\"tointeger\\", \\"type\\", \\"maxinteger\\", \\"mininteger\\" }, {
            nan = 0 / 0,
            isfinite = function(x) return type(x) == \\"number\\" and x == x and x ~= math.huge and x ~= -math.huge end,
            isinf = function(x) return x == math.huge or x == -math.huge end,
            isnan = function(x) return type(x) == \\"number\\" and x ~= x end,
            lerp = function(a, b, t) return a + (b - a) * t end,
            map = function(x, a, b, c, d) return c + (x - a) * (d - c) / (b - a) end,
        })
        scrub_lib(\\"utf8\\", nil, {
            graphemes = function(s, i, j)
                s = tostring(s or \\"\\"); i = i or 1; j = j or #s
                local pos = i
                return function()
                    if pos > j or pos > #s then return nil end
                    local start = pos
                    local b = string.byte(s, pos) or 0
                    local len = (b >= 0xF0 and 4) or (b >= 0xE0 and 3) or (b >= 0xC0 and 2) or 1
                    pos = pos + len
                    return start, pos - 1
                end
            end,
        })
        do
            local strlib = (type(eR) == \\"table\\" and rawget(eR, \\"string\\")) or rawget(_G, \\"string\\")
            local smt = LUNR_real_getmetatable and LUNR_real_getmetatable(strlib)
            local sstore = (type(smt) == \\"table\\" and type(smt.__index) == \\"table\\") and smt.__index or strlib
            if type(smt) == \\"table\\" then
            else
            end
            local base_fmt = type(sstore) == \\"table\\" and sstore.format or nil
            if type(base_fmt) == \\"function\\" then
                sstore.format = function(fmt, ...)
                    local nargs = select(\\"#\\", ...)
                    local all = { ... }
                    do
                        local f = tostring(fmt)
                        local ai, fi = 0, 1
                        while true do
                            local p = f:find(\\"%\\", fi, true)
                            if not p then break end
                            local c = f:sub(p + 1, p + 1)
                            if c == \\"%\\" then
                                fi = p + 2
                            else
                                local spec = f:match(\\"^%%[-+ #0]*%d*%.?%d*([cdiouxXeEfgGqs])\\", p)
                                if spec == nil then break end
                                ai = ai + 1
                                if spec == \\"s\\" then
                                    local a = all[ai]
                                    if type(a) ~= \\"string\\" and type(a) ~= \\"number\\" then
                                        local pre = \\"\\"
                                        for lv = 2, 24 do
                                            local oki, info = pcall(function() return LUNR_real_getinfo(lv, \\"Sl\\") end)
                                            if oki and type(info) == \\"table\\" and (tonumber(info.currentline) or -1) > 0
                                                and not (info.source or \\"\\"):find(\\"local a = debug\\", 1, true) then
                                                pre = \\":\\" .. tostring(info.currentline) .. \\": \\"
                                                break
                                            end
                                        end
                                        error(pre .. \\"invalid argument #\\" .. (ai + 1) .. \\" to 'format' (string expected, got \\" .. type(a) .. \\")\\", 0)
                                    end
                                end
                                fi = p + 2
                            end
                        end
                    end
                    local ok, res = pcall(base_fmt, fmt, ...)
                    if ok then return res end
                    for i = 1, nargs do
                        if type(all[i]) == \\"number\\" then all[i] = math.floor(all[i]) end
                    end
                    return base_fmt(fmt, table.unpack(all, 1, nargs))
                end
                local base_rep = sstore.rep
                if type(base_rep) == \\"function\\" then
                    sstore.rep = function(s, n) return base_rep(tostring(s), n) end
                end
            end
        end
        for _, t in ipairs({ eR, _G }) do
            if type(t) == \\"table\\" then
                local bf = rawget(t, \\"buffer\\")
                if type(bf) == \\"table\\" then
                    rawset(bf, \\"readbits\\", function(b, off, cnt)
                        local d = rawget(b, \\"data\\") or \\"\\"
                        local v = 0
                        for i = 0, (cnt or 0) - 1 do
                            local p = off + i
                            local byte = string.byte(d, math.floor(p / 8) + 1) or 0
                            v = v * 2 + math.floor(byte / (2 ^ (7 - (p % 8)))) % 2
                        end
                        return v
                    end)
                    rawset(bf, \\"writebits\\", function(b, off, cnt, v)
                        local d = rawget(b, \\"data\\") or \\"\\"
                        local bytes = {}
                        for i = 1, #d do bytes[i] = string.byte(d, i) end
                        v = math.floor(tonumber(v) or 0)
                        for i = (cnt or 0) - 1, 0, -1 do
                            local p = off + ((cnt or 0) - 1 - i)
                            local bit = math.floor(v / (2 ^ i)) % 2
                            local bi = math.floor(p / 8) + 1
                            local byte = bytes[bi] or 0
                            local mask = 2 ^ (7 - (p % 8))
                            local cur = math.floor(byte / mask) % 2
                            if bit ~= cur then byte = byte + (bit == 1 and mask or -mask) end
                            bytes[bi] = byte
                        end
                        local out2 = {}
                        for i = 1, #bytes do out2[i] = string.char(bytes[i] % 256) end
                        rawset(b, \\"data\\", table.concat(out2))
                    end)
                end
            end
        end
    end
    if setfenv then
        setfenv(R, eR)
    end
    B(\\"[Dumper] Executing Protected VM...\\")
    local eT = p.clock()
  
  
  
  
  
  
  
  
  
    local eo, eU, eLine = LUNR_run_script(function()
        R()
    end)
   
    if not eo then
        local msg = LUNR_err_text(eU)
        local lowered = msg:lower()
        local errLine = eLine or tonumber(tostring(eU):match(\\":(%d+):\\")) or -1
        if not (lowered:find(\\"lunr: infinite loop\\", 1, true)
            or lowered:find(\\"lunr: task.wait infinite loop\\", 1, true)
            or lowered:find(\\"lunr: wait infinite loop\\", 1, true)) then
            local reason = lowered:find(\\"timeout\\", 1, true) and \\"Timeout\\"
                or (lowered:find(\\"task_wait_limit\\", 1, true) and \\"Wait Limit\\"
                or (lowered:find(\\"dumper\\", 1, true) and \\"Cycle Limit\\" or \\"Error\\"))
            local ran, failed = 0, 0
            if errLine > 0 then
                ran, failed = LUNR_continue_after_error(al, errLine, eR, function(idx, total)
                    az(\\"-- [WARN] Runtime error at line \\" .. tostring(errLine) .. \\": \\" .. LUNR_err_clean(msg)
                        .. \\" (continuing with \\" .. tostring(total - idx + 1) .. \\" statement(s))\\")
                end)
            end
            if ran == 0 then
                az(\\"-- [ERROR] Script stopped at runtime (\\" .. reason .. \\"): \\" .. LUNR_err_clean(msg))
            end
            if true then
                local tr = LUNR_LAST_TRACE
                if type(tr) == \\"string\\" then
                    local t = tr:match(\\"%z(.*)$\\") or tr
                    t = t:gsub(\\"%s+$\\", \\"\\")
                    if #t > 0 then
                        az(\\"-- [TRACE] \\" .. (t:gsub(\\"[\\r\\n]+\\", \\"\\n-- [TRACE] \\")))
                    end
                end
            end
        end
        
        
        local partial_output = aB()
        if partial_output and #partial_output > 1000 then
            az(\\"CRASH_RECOVERY: Runtime error occurred, but partial output was captured before crash.\\")
            return true, partial_output
        end
    end
    return q.save(eO or r.OUTPUT_FILE)
end
function q.dump_string(al, eO)
    q.reset()
    az(\\"this file is generated using lunr discord.gg/BGQkGUW2Qs\\")
    aA()
    
    global_loop_counter = 0
    local instruction_count = 0
    local max_instructions = 2000000000000000000
    local hook_start_clock = p.clock()
    local hook_start_time = p.time()

    
    
   
    
    
     
     
       
       
       
     
     
    
     
    
    
   
  

    
    debug.sethook = function()
    end

    
    
    if al and not al:find(\\"%[=*%[\\") then
        al = al:gsub(\\"while%s+true%s+do\\", \\"for _LUNR_LOOP_=1,30 do\\")
        al = al:gsub(\\"while%s+not%s+false%s+do\\", \\"for _LUNR_LOOP_=1,30 do\\")
        al = al:gsub(\\"while%s+1%s+do\\", \\"for _LUNR_LOOP_=1,30 do\\")
        al = al:gsub(\\"for%s+[%a_][%w_]*%s*=%s*1%s*,%s*math%.huge%s*do\\", \\"for _LUNR_LOOP_=1,30 do\\")
    end

    local raw_al = al
    local R, an
    local compiled_src = raw_al
    if raw_al then
        R, an = e(raw_al)
    end
    if not R and raw_al then
        local transpiled = I(raw_al)
        if transpiled and transpiled ~= raw_al then
            R, an = e(transpiled)
            compiled_src = transpiled
        end
    end
  
  
   
   
    if not R then
        
        if an and (an:match(\\"control structure too long\\") or an:match(\\"too long\\") or an:match(\\"syntax error\\") or an:match(\\"'%)' expected\\") or an:match(\\"expected near\\") or an:match(\\"unexpected symbol\\") or an:match(\\"'end' expected\\") or an:match(\\"to close\\") or an:match(\\"near <eof>\\") or an:match(\\"function at line\\") or an:match(\\"near ','\\")) then
            return LUNR_CRASH_RECOVERY_BLOCK(an, aB)
        end
        az(\\"Load Error: \\" .. (an or \\"unknown\\"))
        return false, an
    end
    
    LUNR_FIDELITY.log_suppress = true
    local eR = LUNR_forge_fix(create_env(R), R)
    LUNR_FIDELITY.log_suppress = nil
    do
        for _, t in ipairs({ eR, _G }) do
            if type(t) == \\"table\\" then
                for _, n in ipairs({ \\"package\\", \\"getclipboard\\", \\"DebuggerManager\\", \\"Version\\", \\"LuraphContinue\\", \\"check_loop_limit\\", \\"__payload_ready\\", \\"checksign\\", \\"getscriptsignature\\", \\"is_synapse_function\\", \\"math_clamp\\", \\"KRNL_LOADED\\", \\"SENTINEL_V2\\", \\"SYNAPSE_LOADED\\", \\"is_sirhurt_v3\\" }) do rawset(t, n, nil) end
            end
        end
        for _, n in ipairs({ \\"get_actors\\", \\"getupvalue\\", \\"setupvalue\\", \\"setidentity\\", \\"lz4compress\\", \\"lz4decompress\\",
                             \\"rconsoleclear\\", \\"rconsolecreate\\", \\"rconsoledestroy\\", \\"rconsoleerr\\", \\"rconsoleinfo\\",
                             \\"rconsoleinput\\", \\"rconsolename\\", \\"rconsoleprint\\", \\"rconsolewarn\\", \\"rconsoleerror\\",
                             \\"rconsolesettitle\\", \\"rconsolehide\\", \\"rconsoleshow\\", \\"getnamecallmethod\\", \\"getreg\\" }) do
            if type(eR) == \\"table\\" and rawget(eR, n) == nil then
                local ok, v = pcall(function() return _G[n] end)
                if ok and v ~= nil then rawset(eR, n, v) end
            end
        end
        if type(eR) == \\"table\\" and rawget(eR, \\"get_actors\\") == nil then
            local ok, v = pcall(function() return eR.getactors end)
            if ok and v ~= nil then rawset(eR, \\"get_actors\\", v) end
        end
        do
            local g = type(eR) == \\"table\\" and rawget(eR, \\"game\\") or nil
            if type(g) == \\"table\\" then
                local en = rawget(eR, \\"Enum\\")
                rawset(g, \\"PlaceId\\", 123974602339071)
                rawset(g, \\"GameId\\", 9271746647)
                rawset(g, \\"CreatorId\\", 34901800)
                rawset(g, \\"PlaceVersion\\", 1232)
                if type(en) == \\"table\\" and type(en.CreatorType) == \\"table\\" and en.CreatorType.Group then
                    rawset(g, \\"CreatorType\\", en.CreatorType.Group)
                end
                local okp, ps = pcall(function() return g:GetService(\\"Players\\") end)
                if okp and type(ps) == \\"table\\" then
                    rawset(ps, \\"MaxPlayers\\", 22)
                    local okL, lp = pcall(function() return ps.LocalPlayer end)
                    if okL and type(lp) == \\"table\\" then
                        rawset(lp, \\"AccountAge\\", 216)
                    end
                end
            end
        end
        do
            local g = type(eR) == \\"table\\" and rawget(eR, \\"game\\") or nil
            local gmt = g and LUNR_real_getmetatable and LUNR_real_getmetatable(g) or nil
            if type(gmt) == \\"table\\" and type(gmt.__index) == \\"function\\" and not rawget(eR, \\"__game_svc_wrap\\") then
                rawset(eR, \\"__game_svc_wrap\\", true)
                local base = gmt.__index
                gmt.__index = function(self, k)
                    local ok, v = pcall(base, self, k)
                    if ok then return v end
                    local oks, gs = pcall(base, self, \\"GetService\\")
                    if oks and type(gs) == \\"function\\" then
                        local ok2, svc = pcall(gs, self, k)
                        if ok2 and svc ~= nil then return svc end
                    end
                    error(v, 0)
                end
            end
        end
        local function scrub_lib(name, drop, adds)
            for _, t in ipairs({ _G, eR }) do
                if type(t) == \\"table\\" then
                    local lib = rawget(t, name)
                    if type(lib) == \\"table\\" then
                        local mt = LUNR_real_getmetatable and LUNR_real_getmetatable(lib)
                        local store = (type(mt) == \\"table\\" and type(mt.__index) == \\"table\\") and mt.__index or lib
                        for _, k in ipairs(drop or {}) do rawset(store, k, nil) end
                        if adds then for k, v in pairs(adds) do rawset(store, k, v) end end
                    end
                end
            end
        end
        scrub_lib(\\"math\\", { \\"tofloat\\", \\"ult\\", \\"tointeger\\", \\"type\\", \\"maxinteger\\", \\"mininteger\\" }, {
            nan = 0 / 0,
            isfinite = function(x) return type(x) == \\"number\\" and x == x and x ~= math.huge and x ~= -math.huge end,
            isinf = function(x) return x == math.huge or x == -math.huge end,
            isnan = function(x) return type(x) == \\"number\\" and x ~= x end,
            lerp = function(a, b, t) return a + (b - a) * t end,
            map = function(x, a, b, c, d) return c + (x - a) * (d - c) / (b - a) end,
        })
        scrub_lib(\\"utf8\\", nil, {
            graphemes = function(s, i, j)
                s = tostring(s or \\"\\"); i = i or 1; j = j or #s
                local pos = i
                return function()
                    if pos > j or pos > #s then return nil end
                    local start = pos
                    local b = string.byte(s, pos) or 0
                    local len = (b >= 0xF0 and 4) or (b >= 0xE0 and 3) or (b >= 0xC0 and 2) or 1
                    pos = pos + len
                    return start, pos - 1
                end
            end,
        })
        do
            local strlib = (type(eR) == \\"table\\" and rawget(eR, \\"string\\")) or rawget(_G, \\"string\\")
            local smt = LUNR_real_getmetatable and LUNR_real_getmetatable(strlib)
            local sstore = (type(smt) == \\"table\\" and type(smt.__index) == \\"table\\") and smt.__index or strlib
            if type(smt) == \\"table\\" then
            else
            end
            local base_fmt = type(sstore) == \\"table\\" and sstore.format or nil
            if type(base_fmt) == \\"function\\" then
                sstore.format = function(fmt, ...)
                    local nargs = select(\\"#\\", ...)
                    local all = { ... }
                    do
                        local f = tostring(fmt)
                        local ai, fi = 0, 1
                        while true do
                            local p = f:find(\\"%\\", fi, true)
                            if not p then break end
                            local c = f:sub(p + 1, p + 1)
                            if c == \\"%\\" then
                                fi = p + 2
                            else
                                local spec = f:match(\\"^%%[-+ #0]*%d*%.?%d*([cdiouxXeEfgGqs])\\", p)
                                if spec == nil then break end
                                ai = ai + 1
                                if spec == \\"s\\" then
                                    local a = all[ai]
                                    if type(a) ~= \\"string\\" and type(a) ~= \\"number\\" then
                                        local pre = \\"\\"
                                        for lv = 2, 24 do
                                            local oki, info = pcall(function() return LUNR_real_getinfo(lv, \\"Sl\\") end)
                                            if oki and type(info) == \\"table\\" and (tonumber(info.currentline) or -1) > 0
                                                and not (info.source or \\"\\"):find(\\"local a = debug\\", 1, true) then
                                                pre = \\":\\" .. tostring(info.currentline) .. \\": \\"
                                                break
                                            end
                                        end
                                        error(pre .. \\"invalid argument #\\" .. (ai + 1) .. \\" to 'format' (string expected, got \\" .. type(a) .. \\")\\", 0)
                                    end
                                end
                                fi = p + 2
                            end
                        end
                    end
                    local ok, res = pcall(base_fmt, fmt, ...)
                    if ok then return res end
                    for i = 1, nargs do
                        if type(all[i]) == \\"number\\" then all[i] = math.floor(all[i]) end
                    end
                    return base_fmt(fmt, table.unpack(all, 1, nargs))
                end
                local base_rep = sstore.rep
                if type(base_rep) == \\"function\\" then
                    sstore.rep = function(s, n) return base_rep(tostring(s), n) end
                end
            end
        end
        for _, t in ipairs({ eR, _G }) do
            if type(t) == \\"table\\" then
                local bf = rawget(t, \\"buffer\\")
                if type(bf) == \\"table\\" then
                    rawset(bf, \\"readbits\\", function(b, off, cnt)
                        local d = rawget(b, \\"data\\") or \\"\\"
                        local v = 0
                        for i = 0, (cnt or 0) - 1 do
                            local p = off + i
                            local byte = string.byte(d, math.floor(p / 8) + 1) or 0
                            v = v * 2 + math.floor(byte / (2 ^ (7 - (p % 8)))) % 2
                        end
                        return v
                    end)
                    rawset(bf, \\"writebits\\", function(b, off, cnt, v)
                        local d = rawget(b, \\"data\\") or \\"\\"
                        local bytes = {}
                        for i = 1, #d do bytes[i] = string.byte(d, i) end
                        v = math.floor(tonumber(v) or 0)
                        for i = (cnt or 0) - 1, 0, -1 do
                            local p = off + ((cnt or 0) - 1 - i)
                            local bit = math.floor(v / (2 ^ i)) % 2
                            local bi = math.floor(p / 8) + 1
                            local byte = bytes[bi] or 0
                            local mask = 2 ^ (7 - (p % 8))
                            local cur = math.floor(byte / mask) % 2
                            if bit ~= cur then byte = byte + (bit == 1 and mask or -mask) end
                            bytes[bi] = byte
                        end
                        local out2 = {}
                        for i = 1, #bytes do out2[i] = string.char(bytes[i] % 256) end
                        rawset(b, \\"data\\", table.concat(out2))
                    end)
                end
            end
        end
    end
    if setfenv then
        setfenv(R, eR)
    end
    
    local eT = p.clock()
    
    local eo, eU, eLine = LUNR_run_script(function()
        R()
    end)
    if not eo then
        local msg = LUNR_err_text(eU)
        local lowered = msg:lower()
        local errLine = eLine or tonumber(tostring(eU):match(\\":(%d+):\\")) or -1
        if lowered:find(\\"lunr: infinite loop\\", 1, true)
            or lowered:find(\\"lunr: task.wait infinite loop\\", 1, true)
            or lowered:find(\\"lunr: wait infinite loop\\", 1, true) then
            az(\\"Infinite loop detected and stopped, continuing execution...\\")
        else
            local reason = lowered:find(\\"timeout\\", 1, true) and \\"Timeout\\"
                or (lowered:find(\\"task_wait_limit\\", 1, true) and \\"Wait Limit\\"
                or (lowered:find(\\"dumper\\", 1, true) and \\"Cycle Limit\\" or \\"Error\\"))
            local ran, failed = 0, 0
            if errLine > 0 then
                ran, failed = LUNR_continue_after_error(compiled_src, errLine, eR, function(idx, total)
                    az(\\"-- [WARN] Runtime error at line \\" .. tostring(errLine) .. \\": \\" .. LUNR_err_clean(msg)
                        .. \\" (continuing with \\" .. tostring(total - idx + 1) .. \\" statement(s))\\")
                end)
            end
            if ran == 0 then
                az(\\"-- [ERROR] Script stopped at runtime (\\" .. reason .. \\"): \\" .. LUNR_err_clean(msg))
            end
            if true then
                local tr = LUNR_LAST_TRACE
                if type(tr) == \\"string\\" then
                    local t = tr:match(\\"%z(.*)$\\") or tr
                    t = t:gsub(\\"%s+$\\", \\"\\")
                    if #t > 0 then
                        az(\\"-- [TRACE] \\" .. (t:gsub(\\"[\\r\\n]+\\", \\"\\n-- [TRACE] \\")))
                    end
                end
            end
        end
        local partial_output = aB()
        return true, partial_output
    end

    if eO then
        return q.save(eO)
    end
    return true, aB()
end

end
_G.dump_string = q.dump_string
_G.dump_file = q.dump_file

return q














")
