-- deobfuscated by 2hbj
-- obfuscator: HoneyLUA V1.103
-- method: deobfuscation
-- time: os.clock() failed to retrieve system time

local a = _G
if not a.bit32 then
    local b = 2 ^ 32
    local c = math.floor
    local function d(e)
        e = e % b
        if e < 0 then
            e = e + b
        end
        return e
    end
    local function f(g)
        return function(h, ...)
            local i = d(h)
            for j = 1, select("#", ...) do
                local k = d(select(j, ...))
                local l, m = 1, 0
                for n = 1, 32 do
                    local o, p = i % 2, k % 2
                    if g == 1 then
                        if o == 1 and p == 1 then
                            m = m + l
                        end
                    elseif g == 2 then
                        if o == 1 or p == 1 then
                            m = m + l
                        end
                    else
                        if o ~= p then
                            m = m + l
                        end
                    end
                    i = (i - o) / 2
                    k = (k - p) / 2
                    l = l * 2
                end
                i = m
            end
            return i
        end
    end
    a.bit32 = {band = f(1), bor = f(2), bxor = f(3), lshift = function(h, k)
            return d(h) * 2 ^ k % b
        end, rshift = function(h, k)
            return c(d(h) / 2 ^ k)
        end, bnot = function(h)
            return b - 1 - d(h)
        end, lrotate = function(h, k)
            k = k % 32
            return d(d(h) * 2 ^ k + c(d(h) / 2 ^ (32 - k)))
        end, rrotate = function(h, k)
            k = k % 32
            return d(c(d(h) / 2 ^ k) + d(h) * 2 ^ (32 - k))
        end}
    bit32 = a.bit32
end
do
    local q = string.char
    local r = q(108, 111, 97, 100)
    local s = q(108, 111, 97, 100)
    if not a[r] then
        a[r] = a[s]
    end
end
do
    local t = "get" .. "fenv"
    if not _G[t] then
        _G[t] = function()
            return _G
        end
    end
end
local u = a.table
if u and not u.unpack then
    u.unpack = rawget(a, "unpack")
end
if u and not u.pack then
    u.pack = function(...)
        return {n = select("#", ...), ...}
    end
end
if u and not u.create then
    u.create = function(v, w)
        local x = {}
        for j = 1, v or 0 do
            x[j] = w
        end
        return x
    end
end
pcall(
    function()
        local y = _G.error
        if _G.type(y) == "function" then
            local z = _G.pcall(y, "hny_probe")
            if z then
                while true do
                end
            end
        end
    end
)
pcall(
    function()
        local A = _G
        if type(A) == "table" then
            local B = "d130"
            local C = "1c50"
            local D = "5e56"
            local E = "45d0"
            local F = "_d1301c_" .. B .. C .. D .. E .. "_5e5645_"
            local G = 1424106881
            local H = 4132031265
            local I = 4047276240
            local J = 390478746
            local K = bit32.bxor(bit32.bxor(G, H), bit32.bxor(I, J))
            A[F] = K
            local L = _G.os
            local M = 0
            if L and L.clock then
                M = L.clock()
            end
            _G[F .. "_ts"] = M
        end
    end
)
if type(typeof) == "function" or type(game) == "table" then
    do
        if _G.type(_G.typeof) ~= "function" and _G.type(_G.game) == "table" then
            local N = _G.error
            N("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
            while true do
            end
        end
    end
    do
        local p_9eutj = pcall
        local r_9eutjg = rawget
        local r_9eutjs = rawset
        local r_9eutjm = getmetatable
        local O = setmetatable
        local t_9eutj = type
        local P = select
        local Q = tostring
        local _hnyErr = error
        local R = string.find
        local S = string.sub
        local _hnySgsub = string.gsub
        local T = string.lower
        local U = pairs
        local V = math.random
        local W = type(tick) == "function" and tick or os and os.clock or nil
        local c_9eutj = string.char
        local g_9eutj = _G
        do
            local X = r_9eutjg(_G, "getfenv")
            if t_9eutj(X) == "function" then
                local Y, Z = p_9eutj(X, 0)
                if Y and t_9eutj(Z) == "table" then
                    g_9eutj = Z
                end
            end
        end
        if t_9eutj(g_9eutj) ~= "table" then
            g_9eutj = _G
        end
        local _hnysnap_rawget = r_9eutjg(_G, "rawget")
        local _hnysnap_rawset = r_9eutjg(_G, "rawset")
        local _hnysnap_type = r_9eutjg(_G, "type")
        do
            local _ = r_9eutjg(g_9eutj, "debug")
            if t_9eutj(_) ~= "table" then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            else
                local a0 = r_9eutjg(_, "getinfo")
                local a1 = r_9eutjg(_, "info")
                if t_9eutj(a0) ~= "function" and t_9eutj(a1) ~= "function" then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                else
                    local a2 = r_9eutjg(r_9eutjg(g_9eutj, "string") or {}, "dump")
                    local a3 = r_9eutjg(g_9eutj, "pcall")
                    if t_9eutj(a2) == "function" and t_9eutj(a3) == "function" then
                        local a4, a5 =
                            0,
                            {"getinfo", "info", "gethook", "sethook", "getlocal", "setupvalue", "traceback"}
                        local a6 = {"error", "pcall", "tostring", "type", "print", "rawget", "rawset"}
                        for a7 = 1, #a5 do
                            local a8 = r_9eutjg(_, a5[a7])
                            if t_9eutj(a8) == "function" then
                                local Y, a9 = a3(a2, a8)
                                if Y and t_9eutj(a9) == "string" and #a9 > 0 then
                                    a4 = a4 + 1
                                end
                            end
                        end
                        for a7 = 1, #a6 do
                            local a8 = r_9eutjg(g_9eutj, a6[a7])
                            if t_9eutj(a8) == "function" then
                                local aa, ab = a3(a2, a8)
                                if aa and t_9eutj(ab) == "string" and #ab > 0 then
                                    a4 = a4 + 1
                                end
                            end
                        end
                        if a4 >= 1 then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                end
            end
        end
        do
            local w = r_9eutjg(g_9eutj, "_VERSION")
            if t_9eutj(w) ~= "string" then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
        end
        do
            local ac = r_9eutjg(g_9eutj, "string")
            if t_9eutj(ac) == "table" then
                local ad = r_9eutjm(ac)
                if t_9eutj(ad) == "table" then
                    local ae = r_9eutjg(ad, "__index")
                    if ae ~= nil and ae ~= ac then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                    if r_9eutjg(ad, "__newindex") ~= nil then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
        do
            local _ = r_9eutjg(g_9eutj, "debug")
            if t_9eutj(_) == "table" then
                local af = r_9eutjg(_, "gethook")
                if t_9eutj(af) == "function" then
                    local ag, ah = p_9eutj(af)
                    if ag and ah ~= nil and ah ~= false then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
        if W then
            local ai = W()
            for aj = 1, 300 do
                p_9eutj(
                    function()
                        return aj
                    end
                )
            end
            local ak = W()
            if ai > 0 and ak - ai > 0.08 then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
            do
                local al = r_9eutjg(g_9eutj, "tick")
                local am = r_9eutjg(r_9eutjg(g_9eutj, "os") or {}, "clock")
                if t_9eutj(al) == "function" then
                    local an, ao = p_9eutj(al)
                    if an and t_9eutj(ao) == "number" and ao >= 0 and ao < 100 then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
                if t_9eutj(am) == "function" then
                    local ap = r_9eutjg(g_9eutj, "string")
                    local aq = ap and r_9eutjg(ap, "dump")
                    if t_9eutj(aq) == "function" then
                        local aa, ab = p_9eutj(aq, am)
                        if aa and t_9eutj(ab) == "string" and #ab > 0 then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                end
            end
        end
        do
            local _ = r_9eutjg(g_9eutj, "debug")
            if t_9eutj(_) == "table" then
                local a1 = r_9eutjg(_, "info")
                if t_9eutj(a1) == "function" then
                    local ar = 0
                    for as = 1, 20 do
                        local ag, i = p_9eutj(a1, as, "l")
                        if not ag or i == nil then
                            break
                        end
                        ar = as
                    end
                    if ar > 12 then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
        do
            local at = r_9eutjg(r_9eutjg(g_9eutj, "string") or {}, "dump")
            if t_9eutj(at) == "function" then
                local au = {"print", "warn", "error", "pcall", "load"}
                for aj = 1, #au do
                    local av = r_9eutjg(g_9eutj, au[aj])
                    if t_9eutj(av) == "function" then
                        local ag, aw = p_9eutj(at, av)
                        if ag and t_9eutj(aw) == "string" and #aw > 0 then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                end
            end
        end
        do
            local ax = r_9eutjg(g_9eutj, "getfenv")
            if t_9eutj(ax) == "function" then
                for as = 0, 5 do
                    local ag, ay = p_9eutj(ax, as)
                    if ag and t_9eutj(ay) == "table" then
                        local ad = r_9eutjm(ay)
                        if t_9eutj(ad) == "table" then
                            local ae = r_9eutjg(ad, "__index")
                            if t_9eutj(ae) == "function" or t_9eutj(ae) == "table" then
                                p_9eutj(O, ay, nil)
                            end
                            if r_9eutjg(ad, "__metatable") ~= nil then
                                p_9eutj(O, ay, nil)
                            end
                        end
                    end
                end
            end
        end
        do
            local az = r_9eutjm(g_9eutj)
            if az == nil then
                local ag =
                    p_9eutj(
                    O,
                    g_9eutj,
                    {__metatable = "protected", __newindex = function(x, aA, w)
                            rawset(x, aA, w)
                        end}
                )
                if not ag then
                end
            end
        end
        do
            local aB = {
                "print",
                "warn",
                "game",
                "workspace",
                "script",
                "Instance",
                "Vector3",
                "CFrame",
                "task",
                "string",
                "table",
                "math",
                "load",
                "require",
                "tick",
                "pcall",
                "typeof",
                "os"
            }
            for n = 1, 3 do
                for j = 1, #aB do
                    local n = r_9eutjg(g_9eutj, aB[j])
                end
            end
        end
        do
            local aC = r_9eutjg(r_9eutjg(g_9eutj, "math") or {}, "log")
            if t_9eutj(aC) == "function" then
                local ag, aD = p_9eutj(aC)
                if ag then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                elseif t_9eutj(aD) == "string" then
                    if
                        not R(aD, "missing", 1, true) and not R(aD, "wrong number", 1, true) and
                            not R(aD, "bad argument", 1, true) and
                            not R(aD, "expected", 1, true)
                     then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
        do
            local aE = r_9eutjg(g_9eutj, "io")
            if t_9eutj(aE) == "table" and t_9eutj(r_9eutjg(aE, "open")) == "function" then
                local _ = r_9eutjg(g_9eutj, "debug")
                local aF = nil
                if t_9eutj(_) == "table" then
                    local aG = r_9eutjg(_, "getinfo")
                    if t_9eutj(aG) == "function" then
                        local ag, j = p_9eutj(aG, 1, "S")
                        if ag and t_9eutj(j) == "table" and t_9eutj(j.source) == "string" then
                            aF = j.source
                        end
                    end
                end
                if t_9eutj(aF) == "string" and S(aF, 1, 1) == "@" then
                    p_9eutj(
                        function()
                            local g = aE.open(S(aF, 2), "rb")
                            if not g then
                                return
                            end
                            local aH = g:read("*a")
                            g:close()
                            if t_9eutj(aH) == "string" and #aH > 0 then
                                if
                                    R(
                                        aH,
                                        c_9eutj(95, 95, 104, 110, 121, 95, 112, 97, 116, 99, 104, 101, 100, 95, 95),
                                        1,
                                        true
                                    )
                                 then
                                    do
                                        error(
                                            c_9eutj(
                                                84,
                                                104,
                                                101,
                                                32,
                                                66,
                                                101,
                                                101,
                                                32,
                                                67,
                                                97,
                                                117,
                                                103,
                                                104,
                                                116,
                                                32,
                                                89,
                                                111,
                                                117,
                                                32,
                                                83,
                                                116,
                                                101,
                                                97,
                                                108,
                                                105,
                                                110,
                                                103,
                                                32,
                                                73,
                                                116,
                                                39,
                                                115,
                                                32,
                                                72,
                                                111,
                                                110,
                                                101,
                                                121,
                                                33,
                                                32,
                                                240,
                                                159,
                                                152,
                                                161
                                            ),
                                            0
                                        )
                                        return
                                    end
                                end
                            end
                        end
                    )
                end
            end
        end
        do
            local aI = r_9eutjg(g_9eutj, "getgenv")
            if t_9eutj(aI) == "function" then
                local aJ, h = p_9eutj(aI)
                local aK, k = p_9eutj(aI)
                if aJ and aK and t_9eutj(h) == "table" and t_9eutj(k) == "table" and h ~= k then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
        end
        do
            local aL = r_9eutjg(g_9eutj, "Path2DControlPoint")
            if t_9eutj(aL) == "table" then
                local aM = r_9eutjg(aL, "new")
                if t_9eutj(aM) ~= "function" then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            elseif aL ~= nil then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
        end
        do
            local aN = r_9eutjg(g_9eutj, "newproxy")
            if t_9eutj(aN) == "function" then
                local ag, aO = p_9eutj(aN, true)
                if ag and aO ~= nil then
                    local ad = r_9eutjm(aO)
                    if t_9eutj(ad) == "table" then
                        local aP = false
                        p_9eutj(
                            r_9eutjs,
                            ad,
                            "__namecall",
                            function()
                                aP = true
                            end
                        )
                        p_9eutj(
                            function()
                                return aO:__hny_probe__()
                            end
                        )
                    end
                end
            end
        end
        do
            local aQ = g_9eutj
            for n = 1, 16 do
                local ad = r_9eutjm(aQ)
                if t_9eutj(ad) ~= "table" then
                    break
                end
                local aR = r_9eutjg(ad, "__index")
                if t_9eutj(aR) ~= "table" then
                    break
                end
                if aR == g_9eutj or aR == _G then
                    break
                end
                aQ = aR
            end
            if aQ ~= g_9eutj and aQ ~= _G and t_9eutj(aQ) == "table" then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
        end
        do
            local aS = "script_key"
            if r_9eutjg(g_9eutj, aS) ~= nil then
                p_9eutj(r_9eutjs, g_9eutj, aS, nil)
            end
            local aI = r_9eutjg(g_9eutj, "getgenv")
            if t_9eutj(aI) == "function" then
                local ag, aT = p_9eutj(aI)
                if ag and t_9eutj(aT) == "table" and aT ~= g_9eutj and r_9eutjg(aT, aS) ~= nil then
                    p_9eutj(r_9eutjs, aT, aS, nil)
                end
            end
        end
        do
            local aU = r_9eutjg(g_9eutj, "game")
            if t_9eutj(aU) == "table" then
                local aV = r_9eutjg(aU, "GetService") or r_9eutjg(aU, "FindService")
                if t_9eutj(aV) == "function" then
                    local function aW(v)
                        local ag, aX = p_9eutj(aV, aU, v)
                        return ag and aX or nil
                    end
                    local aY = aW("VoiceChatService")
                    if t_9eutj(aY) == "table" then
                        if
                            t_9eutj(r_9eutjg(aY, "joinVoice")) ~= "function" or
                                t_9eutj(r_9eutjg(aY, "rejoinVoice")) ~= "function" or
                                t_9eutj(r_9eutjg(aY, "leaveVoice")) ~= "function"
                         then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                    local aZ = aW("SoundService")
                    if t_9eutj(aZ) == "table" then
                        if
                            t_9eutj(r_9eutjg(aZ, "GetAudioInstances")) ~= "function" or
                                t_9eutj(r_9eutjg(aZ, "GetInputDevices")) ~= "function" or
                                t_9eutj(r_9eutjg(aZ, "GetOutputDevices")) ~= "function"
                         then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                    local a_ = aW("AssetService")
                    if t_9eutj(a_) == "table" and t_9eutj(r_9eutjg(a_, "CreateEditableMesh")) == "function" then
                        p_9eutj(
                            function()
                                local b0 = a_:CreateEditableMesh()
                                if not b0 then
                                    return
                                end
                                local b1, b2, b3 = V(5, 50) + V(), V(5, 50) + V(), V(5, 50) + V()
                                local w = b0:AddVertex(Vector3.new(b1, b2, b3))
                                local aO = b0:GetPosition(w)
                                b0:Destroy()
                                if
                                    not aO or math.abs(aO.X - b1) > 1e-4 or math.abs(aO.Y - b2) > 1e-4 or
                                        math.abs(aO.Z - b3) > 1e-4
                                 then
                                    do
                                        error(
                                            c_9eutj(
                                                84,
                                                104,
                                                101,
                                                32,
                                                66,
                                                101,
                                                101,
                                                32,
                                                67,
                                                97,
                                                117,
                                                103,
                                                104,
                                                116,
                                                32,
                                                89,
                                                111,
                                                117,
                                                32,
                                                83,
                                                116,
                                                101,
                                                97,
                                                108,
                                                105,
                                                110,
                                                103,
                                                32,
                                                73,
                                                116,
                                                39,
                                                115,
                                                32,
                                                72,
                                                111,
                                                110,
                                                101,
                                                121,
                                                33,
                                                32,
                                                240,
                                                159,
                                                152,
                                                161
                                            ),
                                            0
                                        )
                                        return
                                    end
                                end
                            end
                        )
                    end
                end
            end
        end
        do
            local at = r_9eutjg(r_9eutjg(g_9eutj, "string") or {}, "dump")
            if t_9eutj(at) == "function" then
                local g = function()
                    return 0
                end
                local ag = p_9eutj(at, g)
                if not ag then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
        end
        do
            local ad = r_9eutjm(g_9eutj)
            if t_9eutj(ad) == "table" then
                local b4 = r_9eutjg(ad, "__newindex")
                if t_9eutj(b4) == "function" then
                    local aS = "__hny_newindex_probe__"
                    local b5 = r_9eutjg(g_9eutj, aS)
                    p_9eutj(r_9eutjs, g_9eutj, aS, 1)
                    local b6 = r_9eutjg(g_9eutj, aS)
                    p_9eutj(r_9eutjs, g_9eutj, aS, nil)
                    if b6 ~= 1 and b5 == nil then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
        do
            local _ = r_9eutjg(g_9eutj, "debug")
            if t_9eutj(_) == "table" then
                local b7, aG = r_9eutjg(_, "info"), r_9eutjg(_, "getinfo")
                local b8, b9 = r_9eutjg(_, "getlocal"), r_9eutjg(_, "setlocal")
                local ba = nil
                if t_9eutj(aG) == "function" then
                    local ag, j = p_9eutj(aG, 1, "S")
                    if ag and t_9eutj(j) == "table" and t_9eutj(j.source) == "string" then
                        ba = j.source
                    end
                end
                if not ba and t_9eutj(b7) == "function" then
                    local ag, aX = p_9eutj(b7, 1, "s")
                    if ag and t_9eutj(aX) == "string" then
                        ba = aX
                    end
                end
                if ba then
                    local function bb(bc)
                        if t_9eutj(aG) == "function" then
                            local ag, j = p_9eutj(aG, bc, "S")
                            return ag and t_9eutj(j) == "table" and j.source == ba
                        end
                        if t_9eutj(b7) == "function" then
                            local ag, aX = p_9eutj(b7, bc, "s")
                            return ag and aX == ba
                        end
                        return false
                    end
                    if t_9eutj(b7) == "function" then
                        p_9eutj(
                            r_9eutjs,
                            _,
                            "info",
                            function(bc, bd)
                                if t_9eutj(bc) == "number" then
                                    if bb(bc + 1) then
                                        return nil
                                    end
                                    local ag, i = p_9eutj(b7, bc + 1, bd)
                                    if ag and t_9eutj(i) == "string" and i == ba then
                                        return nil
                                    end
                                    if ag and t_9eutj(i) == "table" and i.source == ba then
                                        return nil
                                    end
                                    return ag and i or b7(bc, bd)
                                end
                                return b7(bc, bd)
                            end
                        )
                    end
                    if t_9eutj(aG) == "function" then
                        p_9eutj(
                            r_9eutjs,
                            _,
                            "getinfo",
                            function(bc, bd)
                                if t_9eutj(bc) == "number" then
                                    if bb(bc + 1) then
                                        return nil
                                    end
                                    local ag, i = p_9eutj(aG, bc + 1, bd)
                                    if ag and t_9eutj(i) == "table" and i.source == ba then
                                        return nil
                                    end
                                    return ag and i or aG(bc, bd)
                                end
                                return aG(bc, bd)
                            end
                        )
                    end
                    if t_9eutj(b8) == "function" then
                        p_9eutj(
                            r_9eutjs,
                            _,
                            "getlocal",
                            function(bc, ...)
                                if t_9eutj(bc) == "number" and bb(bc + 1) then
                                    return nil
                                end
                                return t_9eutj(bc) == "number" and b8(bc + 1, ...) or b8(bc, ...)
                            end
                        )
                    end
                    if t_9eutj(b9) == "function" then
                        p_9eutj(
                            r_9eutjs,
                            _,
                            "setlocal",
                            function(bc, ...)
                                if t_9eutj(bc) == "number" and bb(bc + 1) then
                                    return nil
                                end
                                return t_9eutj(bc) == "number" and b9(bc + 1, ...) or b9(bc, ...)
                            end
                        )
                    end
                end
            end
        end
        do
            local w = r_9eutjg(g_9eutj, "_VERSION")
            if t_9eutj(w) == "string" and w ~= "Luau" and w ~= "Lua" and not R(w, "^Lua") then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
            local be = r_9eutjg(g_9eutj, "require")
            if t_9eutj(be) == "function" then
                local ag = p_9eutj(be, "@lune/fs")
                if ag then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
        end
        do
            local aU = r_9eutjg(g_9eutj, "getgc")
            if t_9eutj(aU) == "function" then
                local aJ, h = p_9eutj(aU, false)
                local aK, k = p_9eutj(aU, true)
                if aJ and aK and (t_9eutj(h) ~= "table" or t_9eutj(k) ~= "table") then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
            local bf = r_9eutjg(g_9eutj, "cache")
            if t_9eutj(bf) == "table" then
                local bg = r_9eutjg(bf, "iscached")
                local bh = r_9eutjg(bf, "invalidate")
                if t_9eutj(bg) == "function" and t_9eutj(bh) == "function" then
                    local bi = r_9eutjg(g_9eutj, "Instance")
                    if t_9eutj(bi) == "table" and t_9eutj(r_9eutjg(bi, "new")) == "function" then
                        p_9eutj(
                            function()
                                local bj = bi.new("Part")
                                local bk = bg(bj)
                                bh(bj)
                                local bl = bg(bj)
                                bj:Destroy()
                                if bk and bl then
                                    do
                                        error(
                                            c_9eutj(
                                                84,
                                                104,
                                                101,
                                                32,
                                                66,
                                                101,
                                                101,
                                                32,
                                                67,
                                                97,
                                                117,
                                                103,
                                                104,
                                                116,
                                                32,
                                                89,
                                                111,
                                                117,
                                                32,
                                                83,
                                                116,
                                                101,
                                                97,
                                                108,
                                                105,
                                                110,
                                                103,
                                                32,
                                                73,
                                                116,
                                                39,
                                                115,
                                                32,
                                                72,
                                                111,
                                                110,
                                                101,
                                                121,
                                                33,
                                                32,
                                                240,
                                                159,
                                                152,
                                                161
                                            ),
                                            0
                                        )
                                        return
                                    end
                                end
                            end
                        )
                    end
                end
            end
        end
        do
            local bm = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
            local bn = {}
            local bo = r_9eutjg(g_9eutj, "crypt")
            if t_9eutj(bo) == "table" and t_9eutj(r_9eutjg(bo, "hash")) == "function" then
                bn[#bn + 1] = r_9eutjg(bo, "hash")
            end
            local aX = r_9eutjg(g_9eutj, "syn")
            if t_9eutj(aX) == "table" then
                local bp = r_9eutjg(aX, "crypt")
                if t_9eutj(bp) == "table" and t_9eutj(r_9eutjg(bp, "hash")) == "function" then
                    bn[#bn + 1] = r_9eutjg(bp, "hash")
                end
                local bq = r_9eutjg(aX, "crypto")
                if t_9eutj(bq) == "table" and t_9eutj(r_9eutjg(bq, "hash")) == "function" then
                    bn[#bn + 1] = r_9eutjg(bq, "hash")
                end
            end
            for j = 1, #bn do
                local g = bn[j]
                local ag, i = p_9eutj(g, "abc", "sha256")
                if not ag then
                    ag, i = p_9eutj(g, "abc", "SHA256")
                end
                if ag and t_9eutj(i) == "string" and #i > 0 then
                    if T(i) ~= bm then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                    break
                end
            end
        end
        do
            local be = r_9eutjg(g_9eutj, "require")
            if t_9eutj(be) == "function" then
                if p_9eutj(be, "@lune/process") or p_9eutj(be, "@lune/fs") then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
            if r_9eutjg(g_9eutj, "game") == nil and r_9eutjg(g_9eutj, "_ROBLOX_LOADED_") == nil then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
            local br = r_9eutjg(g_9eutj, "package")
            if t_9eutj(br) == "table" then
                local bs = r_9eutjg(br, "loaded")
                if t_9eutj(bs) == "table" then
                    for aA, n in U(bs) do
                        if t_9eutj(aA) == "string" then
                            local bt = T(aA)
                            if
                                R(bt, "luadec", 1, true) or R(bt, "unluac", 1, true) or R(bt, "luau", 1, true) or
                                    R(bt, "decomp", 1, true)
                             then
                                do
                                    error(
                                        c_9eutj(
                                            84,
                                            104,
                                            101,
                                            32,
                                            66,
                                            101,
                                            101,
                                            32,
                                            67,
                                            97,
                                            117,
                                            103,
                                            104,
                                            116,
                                            32,
                                            89,
                                            111,
                                            117,
                                            32,
                                            83,
                                            116,
                                            101,
                                            97,
                                            108,
                                            105,
                                            110,
                                            103,
                                            32,
                                            73,
                                            116,
                                            39,
                                            115,
                                            32,
                                            72,
                                            111,
                                            110,
                                            101,
                                            121,
                                            33,
                                            32,
                                            240,
                                            159,
                                            152,
                                            161
                                        ),
                                        0
                                    )
                                    return
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    do
        local _ = r_9eutjg(g_9eutj, "debug")
        if t_9eutj(_) == "table" then
            local bu = r_9eutjg(_, "setupvalue")
            if t_9eutj(bu) == "function" then
                local bv = function()
                    return 42
                end
                local aJ, bw = p_9eutj(bu, bv, 1, "hny_sentinel")
                if aJ and bw ~= nil and bw ~= "hny_sentinel" then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
            local bx = r_9eutjg(_, "setlocal")
            if t_9eutj(bx) == "function" then
                local aK, by = p_9eutj(bx, 1, 1, 0)
                if aK and by ~= nil and t_9eutj(by) ~= "string" then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
        end
    end
    do
        local at = r_9eutjg(r_9eutjg(g_9eutj, "string") or {}, "dump")
        if t_9eutj(at) == "function" then
            local bv = function()
                return 1234
            end
            local ag, aw = p_9eutj(at, bv)
            if not ag or t_9eutj(aw) ~= "string" or #aw < 10 then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
        end
    end
    do
        local bz = r_9eutjg(g_9eutj, "coroutine")
        local ax = r_9eutjg(g_9eutj, "getfenv")
        if t_9eutj(bz) == "table" and t_9eutj(ax) == "function" then
            local bA = r_9eutjg(bz, "create")
            if t_9eutj(bA) == "function" then
                local ag, bB =
                    p_9eutj(
                    bA,
                    function()
                        return 1
                    end
                )
                if ag and bB then
                    local aK, ay = p_9eutj(ax, bB)
                    local bC, bD = p_9eutj(ax, 0)
                    if aK and bC and t_9eutj(ay) == "table" and t_9eutj(bD) == "table" then
                        if ay ~= bD then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                end
            end
        end
    end
    do
        local aU = r_9eutjg(g_9eutj, "game")
        if t_9eutj(aU) == "table" then
            local bE = r_9eutjg(aU, "FindService")
            if t_9eutj(bE) == "function" then
                local bF = {"__ExploitService", "__REPLACE_ME__", "ExploitService", "ScriptDumper"}
                for aj = 1, #bF do
                    local ag, aX = p_9eutj(bE, aU, bF[aj])
                    if ag and aX ~= nil then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
    end
    do
        local _ = r_9eutjg(g_9eutj, "debug")
        if t_9eutj(_) == "table" then
            local a1 = r_9eutjg(_, "info")
            local a0 = r_9eutjg(_, "getinfo")
            local bG = r_9eutjg(g_9eutj, "rawget")
            local bH = r_9eutjg(g_9eutj, "rawset")
            if t_9eutj(bG) == "function" then
                local bI = nil
                if t_9eutj(a1) == "function" then
                    local ag, aX = p_9eutj(a1, bG, "s")
                    if ag then
                        bI = aX
                    end
                end
                if bI == nil and t_9eutj(a0) == "function" then
                    local ag, bJ = p_9eutj(a0, bG)
                    if ag and t_9eutj(bJ) == "table" then
                        bI = bJ.what
                    end
                end
                if bI ~= nil and bI ~= "[C]" and bI ~= "C" then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
            if t_9eutj(bH) == "function" then
                local bK = nil
                if t_9eutj(a1) == "function" then
                    local ag, aX = p_9eutj(a1, bH, "s")
                    if ag then
                        bK = aX
                    end
                end
                if bK == nil and t_9eutj(a0) == "function" then
                    local ag, bJ = p_9eutj(a0, bH)
                    if ag and t_9eutj(bJ) == "table" then
                        bK = bJ.what
                    end
                end
                if bK ~= nil and bK ~= "[C]" and bK ~= "C" then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
        end
    end
    do
        local ad = r_9eutjm(g_9eutj)
        if t_9eutj(ad) == "table" then
            local ae = r_9eutjg(ad, "__index")
            if t_9eutj(ae) == "function" or t_9eutj(ae) == "table" then
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
            end
        end
    end
    do
        local _ = r_9eutjg(g_9eutj, "debug")
        if t_9eutj(_) == "table" then
            local bL = r_9eutjg(_, "getfenv")
            local ax = r_9eutjg(g_9eutj, "getfenv")
            if t_9eutj(bL) == "function" and t_9eutj(ax) == "function" then
                local bv = function()
                    return 1
                end
                local aJ, bM = p_9eutj(ax, bv)
                local aK, bN = p_9eutj(bL, bv)
                if aJ and aK and t_9eutj(bM) == "table" and t_9eutj(bN) == "table" and bM ~= bN then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
                local bC, bO = p_9eutj(ax, bv)
                if aJ and bC and t_9eutj(bM) == "table" and t_9eutj(bO) == "table" and bM ~= bO then
                    do
                        error(
                            c_9eutj(
                                84,
                                104,
                                101,
                                32,
                                66,
                                101,
                                101,
                                32,
                                67,
                                97,
                                117,
                                103,
                                104,
                                116,
                                32,
                                89,
                                111,
                                117,
                                32,
                                83,
                                116,
                                101,
                                97,
                                108,
                                105,
                                110,
                                103,
                                32,
                                73,
                                116,
                                39,
                                115,
                                32,
                                72,
                                111,
                                110,
                                101,
                                121,
                                33,
                                32,
                                240,
                                159,
                                152,
                                161
                            ),
                            0
                        )
                        return
                    end
                end
            end
        end
    end
    do
        local bP = r_9eutjg(g_9eutj, "getrawmetatable")
        local aU = r_9eutjg(g_9eutj, "game")
        if t_9eutj(bP) == "function" and aU ~= nil then
            local ag, ad = p_9eutj(bP, aU)
            if ag and t_9eutj(ad) == "table" then
                local bQ = r_9eutjg(ad, "__namecall")
                if t_9eutj(bQ) == "function" then
                    local bR = r_9eutjg(g_9eutj, "iscclosure")
                    if t_9eutj(bR) == "function" then
                        local aK, bS = p_9eutj(bR, bQ)
                        if aK and bS == false then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    else
                        local at = r_9eutjg(r_9eutjg(g_9eutj, "string") or {}, "dump")
                        if t_9eutj(at) == "function" then
                            local bT = p_9eutj(at, bQ)
                            if bT then
                                do
                                    error(
                                        c_9eutj(
                                            84,
                                            104,
                                            101,
                                            32,
                                            66,
                                            101,
                                            101,
                                            32,
                                            67,
                                            97,
                                            117,
                                            103,
                                            104,
                                            116,
                                            32,
                                            89,
                                            111,
                                            117,
                                            32,
                                            83,
                                            116,
                                            101,
                                            97,
                                            108,
                                            105,
                                            110,
                                            103,
                                            32,
                                            73,
                                            116,
                                            39,
                                            115,
                                            32,
                                            72,
                                            111,
                                            110,
                                            101,
                                            121,
                                            33,
                                            32,
                                            240,
                                            159,
                                            152,
                                            161
                                        ),
                                        0
                                    )
                                    return
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    do
        local aI = r_9eutjg(g_9eutj, "getgenv")
        if t_9eutj(aI) == "function" then
            local ag, aT = p_9eutj(aI)
            if ag and t_9eutj(aT) == "table" then
                local aS = "__hny_genv_probe_9f3a"
                local bU = p_9eutj(r_9eutjs, aT, aS, 1)
                if bU then
                    local bV = aT[aS]
                    if bV ~= 1 then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                    p_9eutj(r_9eutjs, aT, aS, nil)
                end
            end
        end
    end
    do
    end
    do
        local _ = r_9eutjg(g_9eutj, "debug")
        if t_9eutj(_) == "table" then
            local bW = r_9eutjg(_, "traceback")
            if t_9eutj(bW) == "function" then
                local ag, bX = p_9eutj(bW, "", 1)
                if ag and t_9eutj(bX) == "string" then
                    local n, bY = _hnySgsub(bX, "\n", "")
                    if bY and bY > 8 then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                end
            end
        end
    end
    do
        local bz = r_9eutjg(g_9eutj, "coroutine")
        if t_9eutj(bz) == "table" then
            local bA = r_9eutjg(bz, "create")
            if t_9eutj(bA) == "function" then
                local bR = r_9eutjg(g_9eutj, "iscclosure")
                if t_9eutj(bR) == "function" then
                    local ag, bS = p_9eutj(bR, bA)
                    if ag and bS == false then
                        do
                            error(
                                c_9eutj(
                                    84,
                                    104,
                                    101,
                                    32,
                                    66,
                                    101,
                                    101,
                                    32,
                                    67,
                                    97,
                                    117,
                                    103,
                                    104,
                                    116,
                                    32,
                                    89,
                                    111,
                                    117,
                                    32,
                                    83,
                                    116,
                                    101,
                                    97,
                                    108,
                                    105,
                                    110,
                                    103,
                                    32,
                                    73,
                                    116,
                                    39,
                                    115,
                                    32,
                                    72,
                                    111,
                                    110,
                                    101,
                                    121,
                                    33,
                                    32,
                                    240,
                                    159,
                                    152,
                                    161
                                ),
                                0
                            )
                            return
                        end
                    end
                else
                    local at = r_9eutjg(r_9eutjg(g_9eutj, "string") or {}, "dump")
                    if t_9eutj(at) == "function" then
                        if p_9eutj(at, bA) then
                            do
                                error(
                                    c_9eutj(
                                        84,
                                        104,
                                        101,
                                        32,
                                        66,
                                        101,
                                        101,
                                        32,
                                        67,
                                        97,
                                        117,
                                        103,
                                        104,
                                        116,
                                        32,
                                        89,
                                        111,
                                        117,
                                        32,
                                        83,
                                        116,
                                        101,
                                        97,
                                        108,
                                        105,
                                        110,
                                        103,
                                        32,
                                        73,
                                        116,
                                        39,
                                        115,
                                        32,
                                        72,
                                        111,
                                        110,
                                        101,
                                        121,
                                        33,
                                        32,
                                        240,
                                        159,
                                        152,
                                        161
                                    ),
                                    0
                                )
                                return
                            end
                        end
                    end
                end
            end
        end
    end
    do
        local bZ = {
            c_9eutj(95, 95, 80, 73, 68),
            c_9eutj(95, 95, 69, 78, 84),
            c_9eutj(95, 95, 80, 76, 65, 83, 84),
            c_9eutj(95, 95, 80, 70),
            c_9eutj(95, 95, 80, 65),
            c_9eutj(95, 95, 80, 75),
            c_9eutj(95, 95, 83, 75, 73, 80, 80),
            c_9eutj(95, 95, 83, 80, 73, 78),
            c_9eutj(95, 95, 118, 101, 110, 118),
            c_9eutj(95, 95, 76, 65, 83, 84, 82, 69, 84)
        }
        local b_ = false
        for aj = 1, #bZ do
            if r_9eutjg(g_9eutj, bZ[aj]) ~= nil then
                b_ = true
                do
                    error(
                        c_9eutj(
                            84,
                            104,
                            101,
                            32,
                            66,
                            101,
                            101,
                            32,
                            67,
                            97,
                            117,
                            103,
                            104,
                            116,
                            32,
                            89,
                            111,
                            117,
                            32,
                            83,
                            116,
                            101,
                            97,
                            108,
                            105,
                            110,
                            103,
                            32,
                            73,
                            116,
                            39,
                            115,
                            32,
                            72,
                            111,
                            110,
                            101,
                            121,
                            33,
                            32,
                            240,
                            159,
                            152,
                            161
                        ),
                        0
                    )
                    return
                end
                break
            end
        end
        if b_ then
            local c0 =
                r_9eutjg(g_9eutj, "bit32") or g_9eutj["bit32"] or
                t_9eutj(_G) == "table" and (r_9eutjg(_G, "bit32") or _G["bit32"]) or
                nil
            local c1 =
                r_9eutjg(g_9eutj, "string") or g_9eutj["string"] or
                t_9eutj(_G) == "table" and (r_9eutjg(_G, "string") or _G["string"]) or
                nil
            local c2 = t_9eutj(c0) == "table" and (r_9eutjg(c0, "bxor") or c0["bxor"]) or nil
            local c3 = t_9eutj(c1) == "table" and (r_9eutjg(c1, "char") or c1["char"]) or nil
            if t_9eutj(c2) == "function" then
                r_9eutjs(
                    c0,
                    "bxor",
                    function(h, k, ...)
                        local i = c2(h, k, ...)
                        if t_9eutj(i) == "number" then
                            return c2(i, 1)
                        end
                        return i
                    end
                )
            end
            if t_9eutj(c3) == "function" and t_9eutj(c2) == "function" then
                r_9eutjs(
                    c1,
                    "char",
                    function(v)
                        return c3(c2(v, 1))
                    end
                )
            end
        end
    end
    if
        r_9eutjg(_G, "rawget") ~= _hnysnap_rawget or r_9eutjg(_G, "rawset") ~= _hnysnap_rawset or
            r_9eutjg(_G, "type") ~= _hnysnap_type
     then
        do
            error(
                c_9eutj(
                    84,
                    104,
                    101,
                    32,
                    66,
                    101,
                    101,
                    32,
                    67,
                    97,
                    117,
                    103,
                    104,
                    116,
                    32,
                    89,
                    111,
                    117,
                    32,
                    83,
                    116,
                    101,
                    97,
                    108,
                    105,
                    110,
                    103,
                    32,
                    73,
                    116,
                    39,
                    115,
                    32,
                    72,
                    111,
                    110,
                    101,
                    121,
                    33,
                    32,
                    240,
                    159,
                    152,
                    161
                ),
                0
            )
            return
        end
    end
end
do
    if _G.type(_G.typeof) ~= "function" and _G.type(_G.game) == "table" then
        _hnyErr("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
        return
    end
end
do
    if _G.type(_G.Instance) == "table" and _G.type(_G.Instance.new) == "function" then
        local c4, c5 = _G.pcall(_G.Instance.new, "Folder")
        if c4 and c5 ~= nil then
            if _G.type(_G.typeof) == "function" then
                local c6, c7 = _G.pcall(_G.typeof, c5)
                if c6 and c7 ~= nil and c7 ~= "Instance" then
                    _hnyErr("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
                    return
                end
            end
            if _G.type(c5.AddTag) == "function" and _G.type(c5.HasTag) == "function" then
                local c8 =
                    _G.pcall(
                    function()
                        c5:AddTag("hny_v1084")
                    end
                )
                if c8 then
                    local c9, ca =
                        _G.pcall(
                        function()
                            return c5:HasTag("hny_v1084")
                        end
                    )
                    if not c9 or not ca then
                        _hnyErr("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
                        return
                    end
                    _G.pcall(
                        function()
                            c5:RemoveTag("hny_v1084")
                        end
                    )
                    local cb, cc =
                        _G.pcall(
                        function()
                            return c5:HasTag("hny_v1084")
                        end
                    )
                    if cb and cc then
                        _hnyErr("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
                        return
                    end
                end
            end
            if _G.type(c5.IsThreadParent) == "function" then
                local cd, ce =
                    _G.pcall(
                    function()
                        return c5:IsThreadParent()
                    end
                )
                if cd and ce ~= nil and _G.type(ce) ~= "boolean" then
                    _hnyErr("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
                    return
                end
            end
            _G.pcall(
                function()
                    c5:Destroy()
                end
            )
        end
    end
end
do
    if _G.type(_G.game) == "table" and _G.type(_G.game.GetService) == "function" then
        local c4, cf =
            _G.pcall(
            function()
                return _G.game:GetService("Players")
            end
        )
        if c4 and _G.type(cf) == "table" and cf.LocalPlayer then
            local cg = cf.LocalPlayer
            if _G.type(cg.GetJoinData) == "function" then
                local c6, ch =
                    _G.pcall(
                    function()
                        return cg:GetJoinData()
                    end
                )
                if c6 and ch ~= nil and _G.type(ch) ~= "table" then
                    _hnyErr("The Bee Caught You Stealing It's Honey! \240\159\152\161", 0)
                    return
                end
            end
        end
    end
end
local ci = (function()
    local cj = {}
    for ck = 33, 126 do
        if ck ~= 34 and ck ~= 39 and ck ~= 45 and ck ~= 92 and ck ~= 124 then
            cj[#cj + 1] = ck
            if #cj >= 80 then
                break
            end
        end
    end
    local cl = ""
    for ck = 1, 80 do
        cl = cl .. string.char(cj[ck])
    end
    return cl
end)()
