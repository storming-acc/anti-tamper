-- Readable bodies reconstructed from exact handlers and verified control paths.
-- The original names were not preserved. Numeric keys are constant-pool prototype IDs.
-- Capture cells use the original { [4]=storage, [6]=index } representation.
-- Decoder bookkeeping is omitted. Independent instruction evidence is in sample.instructions.luau.
-- This is a partial set of complete logical bodies, not the entire protected program.
local m = {}
local function g(a, i)
    local c = a[i]
    return c[4][c[6]]
end
local function s(a, i, v)
    local c = a[i]
    c[4][c[6]] = v
end
local function u(a, i, k, n)
    s(a, i, (k * g(a, i) + n) % 268435456)
end
local function o(a, i)
    local v = g(a, i)
    local w = g(a, i)
    s(a, i, v - w % 2 + 1)
end

-- K146: append one byte and return the second argument XORed with a fixed value.
m[146] = function(a)
    return function(x, y)
        s(a, 1, g(a, 1) + 1)
        g(a, 2)[g(a, 1)] = x % 256
        return bit32.bxor(y, 163765964)
    end
end

-- K331: the variadic argument pack is unused.
m[331] = function()
    return function(...) return end
end

-- K459: constant return, independently present in the snapshot constant cache.
m[459] = function()
    return function(x, y) return 155143485 end
end

-- K522: mark the first captured cell and conditionally modify the second.
m[522] = function(a)
    return function()
        s(a, 1, true)
        local v = g(a, 2)
        if v + 323120469 == 236037933 then s(a, 2, bit32.bxor(g(a, 2), 3163096961)) end
    end
end

-- K541: force the first state to an odd integer and advance the second state.
m[541] = function(a)
    return function()
        local v = g(a, 1)
        local w = g(a, 1)
        s(a, 1, v - w % 2 + 1)
        s(a, 2, (889171 * g(a, 2) + 255014989) % 268435456)
    end
end

-- K546: update the guard cell if required, then assign the captured parent.
m[546] = function(a)
    return function()
        local p = g(a, 1)
        local v = g(a, 3)
        if v + 500263579 == 206367200 then s(a, 3, bit32.bxor(g(a, 3), 3418716783)) end
        p.Parent = g(a, 2)
    end
end

-- K576: append the requested number of little-endian bytes. The counter is not reset.
m[576] = function(a)
    return function(v, n)
        n = n + 0
        for i = 1, n do
            local b = v % 256
            v = (v - b) / 256
            s(a, 1, g(a, 1) + 1)
            local k = g(a, 1)
            g(a, 2)[k] = b
        end
    end
end

-- K587: save one argument, advance a counter and conditionally change a guard.
m[587] = function(a)
    return function(x)
        s(a, 1, x)
        local n = g(a, 2)
        local v = g(a, 3)
        if v + 160255281 ~= 366051105 then s(a, 3, bit32.bxor(g(a, 3), 3850011347)) end
        s(a, 2, n + 1)
    end
end

-- K600: update two independent captured state values.
m[600] = function(a)
    return function()
        s(a, 1, (760575 * g(a, 1) + 159478897) % 268435456)
        s(a, 2, (1 * g(a, 2) + 20555584) % 268435456)
    end
end

-- K670: cache a metatable whose __index callback is the exact K385 decoder factory.
-- f receives the capture list and the two original decoder seeds.
m[670] = function(a, f)
    return function(p)
        local t = p[7]
        local c = a[10]
        local k = c[4][c[6]]
        if k == 77541469 then s(a, 10, bit32.bxor(g(a, 10), 2903864805)) end
        if t then return t end
        local b = {p[6], p, a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9]}
        t = {__index = f(b, 762988471, 380859781)}
        p[7] = t
        return t
    end
end

-- K688: the body is seed-independent. Descriptor596 is confirmed by K518 PC1105.
m[688] = function(a)
    return function()
        local f = g(a, 1)
        local v = g(a, 3)
        if v ~= 171643390 then s(a, 3, bit32.bxor(g(a, 3), 1375864145)) end
        local r = f(g(a, 2))
        return r
    end
end
-- K178: exact FNV-1a with split multiplication for Lua double precision.
m[178] = function()
    return function(k, s)
        local h = 2166136261
        for i = 1, #s do
            h = bit32.bxor(h, string.byte(s, i))
            local a = h % 65536
            local b = (h - a) / 65536
            h = (a * 403 + (b * 403 + a * 256) * 65536) % 4294967296
        end
        return bit32.bxor(k, 262438352), bit32.bxor(h, 413017625)
    end
end
-- K159: count callback entries and update both captured state values.
m[159] = function(a)
    return function()
        s(a, 1, g(a, 1) + 1)
        if g(a, 1) == 2499 then
            g(a, 2)()
            u(a, 3, 1, 247844274)
            u(a, 4, 120213, 245298005)
            return
        end
        if g(a, 1) == 2498 then g(a, 5)() end
        u(a, 3, 1, 201606498)
        u(a, 4, 58735, 206944035)
        g(a, 6)()
    end
end

-- K440: preserve the complete argument-specific recursion and protected-call branches.
-- Its stack tests still depend on the host runtime and the supplied callbacks.
m[440] = function(a)
    return function(n)
        if n == 19998 then
            g(a, 1)()
            u(a, 2, 1, 150146342)
            u(a, 3, 580013, 171255869)
            return
        end
        if n == 19997 or n == 1998 then g(a, 4)(n) end
        g(a, 5)(n + 1)
        if n ~= 19997 then
            u(a, 3, 90875, 22602239)
            u(a, 2, 1, 124912228)
            return
        end

        if not g(a, 6)(g(a, 1), g(a, 7)) then
            o(a, 2)
            u(a, 3, 569543, 19215121)
            return
        end
        g(a, 8)()
        if not g(a, 9)(g(a, 1)) then
            o(a, 2)
            u(a, 3, 284425, 252766877)
            u(a, 3, 728141, 9360717)
            return
        end
        if g(a, 6)(g(a, 10), g(a, 11)) then
            o(a, 2)
            u(a, 3, 694947, 143431179)
            return
        end
        g(a, 12)()
        if g(a, 13) then
            o(a, 2)
            u(a, 3, 305649, 248418797)
            return
        end
        u(a, 3, 297779, 6344929)
        u(a, 2, 1, 138400294)
        u(a, 3, 90875, 22602239)
        u(a, 2, 1, 124912228)
    end
end

-- K629: read each live capture immediately before its coroutine yield.
m[629] = function(a)
    return function()
        coroutine.yield(g(a, 1))
        coroutine.yield(g(a, 2))
        g(a, 3)(359035596, 4)
        s(a, 4, 31681090)
        g(a, 5)()
    end
end

-- K457: preserve table-key identity, nil handling and scratch-table cleanup.
m[457] = function(a)
    return function(x, y)
        if not g(a, 2)[not x] and x == nil then
            if g(a, 2)[not y] then return false end
            return y == nil
        end
        g(a, 1)[x] = true
        local r = g(a, 1)[y]
        local v = g(a, 3)
        if bit32.bxor(v, 520102008) == 35352 then s(a, 3, bit32.bxor(v, 3403719523)) end
        g(a, 1)[x] = nil
        return r
    end
end

-- K701: remove observed library-name hashes and report each missing name.
m[701] = function(a)
    return function(x, y, n)
        for k in x do
            local v, h = g(a, 1)(bit32.bxor(n, 282182523), k)
            if bit32.bxor(v, 156652647) ~= 113254472 then v = bit32.bxor(v, 1513228865) end
            y[h] = nil
        end
        for _ in y do
            g(a, 2)(359035596, 4)
            s(a, 3, 31681090)
            g(a, 4)()
        end
    end
end

-- K328: validate a plain table and retain the guarded type-check branch.
m[328] = function(a)
    local function fail()
        g(a, 2)(359035596, 4)
        s(a, 3, 31681090)
        g(a, 4)()
    end
    return function(x, n)
        if not g(a, 1)[not x] then fail() end
        local t = type(x)
        local f = g(a, 5)
        local check = true
        if bit32.bxor(g(a, 6), 350143122) ~= 439087870 then
            s(a, 6, bit32.bxor(g(a, 6), 3519820133))
            check = n + 513408518 ~= 466702056
        end
        if check and not f("table", t) then fail() end
        local v = getmetatable(x)
        if not g(a, 5)(nil, v) then fail() end
        pcall(setmetatable, x, nil)
        s(a, 7, bit32.bxor(n, 518516866))
    end
end

-- K528: suspend once, then enter the captured failure path if resumed.
m[528] = function(a)
    return function()
        coroutine.yield()
        g(a, 1)(359035596, 4)
        s(a, 2, 31681090)
        g(a, 3)()
    end
end

-- K533: record the running thread and preserve watchdog callback ordering.
m[533] = function(a)
    return function()
        s(a, 1, coroutine.running())
        g(a, 2)(0)
        s(a, 3, true)
        g(a, 4)(359035596, 4)
        if bit32.bxor(g(a, 7), 196095953) == 150330718 then s(a, 7, bit32.bxor(g(a, 7), 1470976249)) end
        s(a, 5, 31681090)
        g(a, 6)()
    end
end

-- K351: preserve the nested protected calls and native52/native6/native3 order.
-- Native closures are inlined, so the original physical host stack layout is not preserved.
m[351] = function(a)
    local function fail()
        g(a, 8)(359035596, 4)
        s(a, 9, 31681090)
        g(a, 10)()
    end
    return function()
        s(a, 1, g(a, 1) + 1)
        if g(a, 1) == 198 then
            local t = setmetatable({}, {__index = g(a, 2)})
            local first = false
            local function check()
                first = true
                local v = t[nil]
                fail()
            end
            local ok = g(a, 3)(check)
            if not first then fail(); return end
            if g(a, 11)[not ok] then fail() end

            local second = false
            local function mark()
                second = true
                local x = g(a, 4)
                local y = g(a, 4)
                s(a, 4, x - y % 2 + 1)
                u(a, 5, 1006039, 212430385)
                u(a, 5, 744579, 32062771)
            end
            local function call() g(a, 3)(mark) end
            g(a, 3)(call)
            if second then fail(); return end
            u(a, 4, 1, 240399874)
            u(a, 5, 374219, 188591049)
        end
        if g(a, 1) == 199 then
            g(a, 6)()
        else
            local v = g(a, 7)[nil]
        end
        u(a, 4, 1, 68329138)
        u(a, 5, 539629, 29149123)
    end
end

-- K238 performs a fixed API exercise and then updates two captured states.
-- API errors propagate. API results do not select a success or failure branch.
-- Captures: debug.info, Random, CFrame, Vector3, UDim.new, UDim2.new,
-- Path2DControlPoint.new, state1, state2.
-- VM lane mutation, string unmasking and lazy constant-cache writes are omitted.
-- Optional c supplies the original immutable vector constants by constant index.
-- Otherwise those values are constructed once when this factory is called.
-- The original physical VM call stack is not reproduced.
m[238] = function(a,c)
    local env=getfenv()
    local f={assert=assert,getfenv=getfenv,select=select,tonumber=tonumber,tostring=tostring,next=next,pairs=pairs,ipairs=ipairs,rawget=rawget,rawset=rawset,getmetatable=getmetatable,setmetatable=setmetatable}
    local b,d={},{}
    for k,v in pairs(bit32) do b[k]=v end
    for k,v in pairs(buffer) do d[k]=v end
    c=c or {
        [467]=Vector3.new(0.5413569808006287,0.1302642524242401,0.9668884873390198),
        [237]=Vector3.new(0.5948069095611572,0.43271762132644653,0.5836626291275024),
        [224]=Vector3.new(1,0,0),[543]=Vector3.new(0,1,0),[519]=Vector3.new(0,0,1),
        [243]=Vector3.new(0.5681481957435608,0.2949490249156952,0.6788108348846436),
        [341]=Vector3.new(0.7486757636070251,0.39181166887283325,0.14593341946601868),
        [434]=Vector2.new(0.7176447510719299,0.1284634917974472),
        [640]=Vector2.new(0.6697709560394287,0.5282120704650879),
    }
    return function(n)
        local z=n==1998
        f.assert(0.38618539304465305)
        f.getfenv(0)
        f.select('#',0.6387964348584849,0.3409273700492679,0.2519690480737603)
        f.tonumber(0.12348807557526809)
        f.tostring(0.3555880265025313)
        env.rawequal(env.scratch,env.scratch)
        local t={}
        f.next(t)
        local it=f.pairs(t)
        it(t)
        it=f.ipairs(t)
        it(t,1)
        env.rawlen(t)
        f.rawget(t,0.46880444425497847)
        f.rawset(t,0.3900495366378174,0.9655798954434544)
        f.getmetatable(t)
        f.setmetatable(t,t)
        f.setmetatable(t,nil)
        g(a,1)(9552,'slnaf')

        b.bor(19,86)
        b.bxor(82,37)
        b.band(239,179)
        b.bnot(216)
        b.lshift(105,3)
        b.rshift(232,28)
        b.lrotate(123,21)
        b.rrotate(34,23)
        b.countlz(245)
        b.countrz(212)
        local buf=d.create(235)
        d.len(buf)
        d.fromstring('')
        d.tostring(buf)
        d.readi8(buf,0)
        d.readu8(buf,16)
        d.readi16(buf,26)
        d.readu16(buf,1)
        d.readi32(buf,2)
        d.readu32(buf,16)
        d.readf32(buf,31)
        d.readf64(buf,19)
        d.writei8(buf,23,-17)
        d.writeu8(buf,6,85)
        d.writei16(buf,25,-18468)
        d.writeu16(buf,12,8421)
        d.writei32(buf,24,-1738606775)
        d.writeu32(buf,21,2111312239)
        d.writef32(buf,17,31017)
        d.writef64(buf,23,19378)
        d.readstring(buf,24,13)
        d.writestring(buf,30,'Luraph',2)
        d.readbits(buf,197,2)
        d.writebits(buf,87,18,300623572)
        d.copy(buf,32,buf,0,16)
        d.fill(buf,4,131,0)

        local r=g(a,2).new()
        r:NextInteger(61,302)
        r:NextNumber(51,848)
        r:NextUnitVector()
        r:NextNumber()
        r:Shuffle({})
        r:Clone()
        local v,w=c[467],c[237]
        local sum=v+w
        local x,y,u=c[224],c[543],c[519]
        local p=g(a,3).new()
        local q=g(a,3).new(v)
        g(a,3).Angles(0.841650012893998,0.0897637965178596,0.5482675896981829)
        local order=env.Enum.RotationOrder.XYZ
        g(a,3).new(v,sum)
        g(a,3).new(v.X,v.Y,v.Z)
        g(a,3).new(v.X,v.Y,v.Z,0,0,0,1)
        g(a,3).new(v.X,v.Y,v.Z,1,0,0,0,1,0,0,0,1)
        g(a,3).lookAt(v,sum,y)
        g(a,3).lookAlong(v,w,y)
        g(a,3).fromEulerAnglesXYZ(0.841650012893998,0.0897637965178596,0.5482675896981829)
        g(a,3).fromEulerAnglesYXZ(0.841650012893998,0.0897637965178596,0.5482675896981829)
        g(a,3).fromOrientation(0.841650012893998,0.0897637965178596,0.5482675896981829)
        g(a,3).fromAxisAngle(w.Unit,0.841650012893998)
        g(a,3).fromRotationBetweenVectors(x,y)
        g(a,3).fromMatrix(v,x,y,u)
        g(a,3).fromEulerAngles(0.841650012893998,0.0897637965178596,0.5482675896981829,order)
        p:Inverse()
        p:Orthonormalize()
        p:Lerp(q,0.352797927132801)
        p:ToWorldSpace(q)
        p:ToObjectSpace(q)
        p:ToEulerAnglesXYZ()
        p:ToEulerAnglesYXZ()
        p:PointToWorldSpace(v)
        p:PointToObjectSpace(v)
        p:VectorToWorldSpace(w)
        p:VectorToObjectSpace(w)
        p:ToEulerAngles(order)
        p:GetComponents()
        p:ToOrientation()
        p:ToAxisAngle()
        p:FuzzyEq(q)
        p:AngleBetween(q)
        z=p.Position
        z=p.Rotation
        z=p.X
        z=p.Y
        z=p.Z
        z=p.LookVector
        z=p.RightVector
        z=p.UpVector
        z=p*q
        z=p+x
        z=p-x
        g(a,4).FromAxis(env.Enum.Axis.X)
        v,w=c[243],c[341]
        local cls=g(a,4)
        cls.FromNormalId(env.Enum.NormalId.Top)
        v:Abs()
        v:Ceil()
        v:Floor()
        v:Sign()
        v:Dot(w)
        v:Cross(w)
        v:Angle(w)
        v:FuzzyEq(w)
        v:Lerp(w,0.26599131387354613)
        v:Max(w)
        v:Min(w)
        z=v.X
        z=v.Y
        z=v.Z
        z=v.Unit
        z=v.Magnitude
        z=v+w
        z=v-w
        z=v*w
        z=v/w
        z=v//w
        z=-v
        c[434]:Abs()
        v,w=c[434],c[640]
        v:Ceil()
        v:Floor()
        v:Sign()
        v:Dot(w)
        v:Cross(w)
        v:Angle(w)
        v:FuzzyEq(w)
        v:Lerp(w,0.6027520221802634)
        v:Max(w)
        v:Min(w)
        z=v.X
        z=v.Y
        z=v.Unit
        z=v.Magnitude
        z=v+w
        z=v-w
        z=v*w
        z=v/w
        z=v//w
        z=-v

        p=g(a,5)(0.7268128808086018,-68)
        q=g(a,5)(0.04641514076819009,81)
        z=p.Scale
        z=p.Offset
        z=p+q
        z=p-q
        p=g(a,6)(-0.19636318534407193,-24,0.4983379314038705,81)
        q=g(a,6)(-0.5756921355830731,-69,-0.9493928578750206,124)
        p:Lerp(q,0.987081186357764)
        z=p.X
        z=p.Y
        z=p.Width
        z=p.Height
        z=p+q
        z=p-q
        local item=env.Enum.AccessModifierType.Allow
        local kind=item.EnumType
        item=kind.Deny
        kind=item.EnumType
        kind:GetEnumItems()
        kind:FromName(item.Name)
        kind:FromValue(item.Value)
        z=item.EnumType
        p=g(a,6)(0.15098422855705224,43,0.2420671005585437,54)
        q=g(a,6)(0.006657796710569125,29,0.022164701981710416,17)
        u=g(a,6)(0.8147009881496965,160,0.7420651034337049,141)
        local first=g(a,7)(p,q,q)
        local new=g(a,7)
        new(p:Lerp(u,0.7399673607053809))
        local list={}
        local last=g(a,7)(u)
        list[1]=first
        list[2]=last

        local h=env.utf8.char(36,155,1054995)
        env.utf8.codepoint(h,1,#h)
        env.utf8.len(h)
        env.utf8.offset(h,2)
        env.utf8.offset(h,-1)
        local step,state,index=env.utf8.codes(h)
        step(state,index)
        step(state,env.utf8.offset(h,2))
        local text=env.utf8.char(97,801)
        env.utf8.nfcnormalize(text)
        env.utf8.nfdnormalize(h)
        local next=env.utf8.graphemes(text,1,#text)
        next()
        s(a,8,(1*g(a,8)+135634424)%268435456)
        s(a,9,(917271*g(a,9)+29455401)%268435456)
    end
end


-- K564 extracts an error line through five string operations and compares them.
-- K166 is its gsub callback and checks the callback's three stack functions.
-- Failure callbacks, live capture reads and zero-result callback returns are retained.
-- VM row mutation, constant-cache writes and physical VM stack layout are omitted.
-- K166 assumes a valid private VM guard. Deliberate row-corruption paths for guard
-- values 474145437 after the first failed comparison and 267353760 are not emulated.
local function cell(v) local c={[5]=v,[6]=5};c[4]=c;return c end
-- Captures: info, self, parent, last match, count, equal, logger, guard, failure, VM guard.
m[166]=function(a,sub)
    local sub=sub or string.gsub
    local xor=bit32.bxor
    return function(value)
        local function fail()
            g(a,7)(359035596,4)
            s(a,8,31681090)
            g(a,9)()
        end
        local x=g(a,1)(1,'f')
        local equal=g(a,6)
        if not equal(x,g(a,2)) then
            fail()
            local valid=g(a,10)~=474145437
        end
        x=g(a,1)(2,'f')
        equal=g(a,6)
        if not equal(x,sub) then fail() end
        local info=g(a,1)
        if g(a,10)+337135143==52156667 then s(a,10,xor(g(a,10),767130535)) end
        x=info(3,'f')
        local parent=g(a,3)
        local valid=g(a,10)~=267353760
        equal=g(a,6)
        if not equal(x,parent) then fail() end
        s(a,4,value)
        s(a,5,g(a,5)+1)
    end
end

-- Captures: info, self, equal, logger, failure guard, failure handler.
m[564]=function(a)
    local match,gmatch,find,sub,char,byte,gsub=string.match,string.gmatch,string.find,string.sub,string.char,string.byte,string.gsub
    return function(text)
        local function fail()
            g(a,4)(359035596,4)
            s(a,5,31681090)
            g(a,6)()
        end
        local x=match(text,'[%:][^%c%C]*([%d]%d*)[\r\n:]')
        local it=gmatch(text,'[:][^%x%X]*([0-9][0-9]*)[^%u%U]?[:\n\r]')
        local y=it()
        local first,last=find(text,'[:](%d%d*)[\r\n:][^%u%U]-')
        if not first or not last then fail() end
        local z=sub(text,first+1,last-1)
        local w=char(byte(text,first+1,last-1))
        local c={a[1],cell(nil),a[2],cell(nil),cell(0),a[3],a[4],a[5],a[6],cell(86536559)}
        c[2][5]=m[166](c,gsub)
        c[10][5]=516868645
        local unused,count=gsub(text,'[:][^%s%S]-(%d%d*)[^%c%C]?[\n%:\r]',c[2][5],1)
        local calls=g(c,5)
        if not g(a,3)(calls,1) then fail() end
        if not g(a,3)(count,1) then fail() end
        if not x or not y or not z or not w or not g(c,4) then fail() end
        local p=x+0
        local q=y+0
        local r=z+0
        local h=w+0
        local t=g(c,4)+0
        if not g(a,3)(x,y) then fail() end
        if not g(a,3)(y,z) then fail() end
        if not g(a,3)(z,w) then fail() end
        local value=g(c,4)
        if not g(a,3)(w,value) then fail() end
        if not g(a,3)(p,q) then fail() end
        if not g(a,3)(q,r) then fail() end
        if not g(a,3)(r,h) then fail() end
        if not g(a,3)(h,t) then fail() end
        return p
    end
end


-- K273 records error-string parsing results through captured append callbacks.
-- Captures: append-N, K146 append-byte, failure guard, failure handler, equal.
-- The source call sites pass key109078187 and the verified K146 byte callback.
-- Private VM row decoding and constant unmasking are omitted. Corrupt decoding
-- keys or incompatible append-byte return values are outside this logical body.
m[273] = function(a,build)
    local find,match,gmatch,sub,char,byte,gsub=string.find,string.match,string.gmatch,string.sub,string.char,string.byte,string.gsub
    local xor=bit32.bxor
    local build=build or m[587]
    return function(text,letter,key)
        local function fail()
            g(a,1)(359035596,4)
            s(a,3,31681090)
            g(a,4)()
        end
        local first,last,value=find(text,':[^%s%S]?(%d+)[^%d%D]*[\n%:\r]')
        if not first or not last then fail() end
        g(a,1)(first,2)
        g(a,1)(last,2)
        local x=match(text,'[:][^%s%S]-(%d%d*)[^%a%A]-[\r%:\n][^%l%L]*')
        local append=g(a,1)
        append(value+0,2)
        append=g(a,1)
        append((x or 0)+0,2)
        local it=gmatch(text,'[%:][^%c%C]?(%d+)[^%c%C]*[%:\r\n][^%w%W]?')
        local y=it()
        local extra=it()
        if not g(a,5)(extra,nil) then fail() end
        append=g(a,1)
        append((y or 0)+0,2)
        local z=sub(text,first+1,last-1)
        local w=char(byte(text,first+1,last-1))
        local digit=byte(text,first+1,first+1)
        append=g(a,1)
        append(z+0,2)
        append=g(a,1)
        append(w+0,2)
        local write=g(a,2)
        local seed=write(digit,104699705)

        local number=0
        for i=first+1,last-1 do number=(number*10+byte(text,i,i))-48 end
        g(a,1)(number,2)
        local c={cell(nil),cell(0),cell(xor(key,292564901))}
        local callback=build(c)
        c[3][5]=xor(c[3][5],464812286)
        local unused,count=gsub(text,':([%d]+)[^%s%S]-[\n\r:]',callback,1)
        local calls=g(c,2)
        local saved=g(a,5)
        local equal=g(a,5)
        if not equal(calls,1) then fail() end
        if not g(a,5)(count,1) then fail() end
        append=g(a,1)
        value=g(c,1)
        append((value or 0)+0,2)
        local found=sub(text,2,2)
        if not g(a,5)(found,letter) then fail() end
        write=g(a,2)
        local b=byte(text,2,2)
        write(b,104699705)
    end
end


-- K369 invokes its captured failure path after a conditional private-guard update.
-- The logger is captured before reading the guard. The handler is read after writing it.
-- VM lane mutation and constant-cache writes are omitted.
-- Captures: logger, failure guard, failure handler, private guard.
m[369] = function(a)
    local xor=bit32.bxor
    return function()
        local f=g(a,1)
        if xor(g(a,4),269648085)~=300759702 then s(a,4,xor(g(a,4),2356877683)) end
        f(359035596,4)
        s(a,2,31681090)
        g(a,3)()
    end
end

-- K518 checks the supplied object and its signal/coroutine contract.
-- Source scope: key282038107, private guard256890419 and the captured K459 contract.
-- build supplies the recovered K522 and K688 factories. The original capture format is used.
-- Live capture reads and callback order are retained. VM rows/cache writes are omitted.
-- Physical VM stack layout is not retained. Tests use local objects, not a live engine.
m[518] = function(a,build)
    local build=build or m
    local type,typeof,tostring,getmetatable=type,typeof,tostring,getmetatable
    local create,resume,status,close=coroutine.create,coroutine.resume,coroutine.status,coroutine.close
    local pcall=pcall
    local xor,band=bit32.bxor,bit32.band
    return function(key,obj,class)
        local function fail(read)
            local append=g(a,4)
            if read then local guard=g(a,8) end
            append(359035596,4)
            s(a,5,31681090)
            g(a,6)()
        end
        local kind=type(obj)
        if not g(a,3)('userdata',kind) then fail() end
        kind=typeof(obj)
        if not g(a,3)('Instance',kind) then fail() end
        local parent=obj.Parent
        local other=obj.Parent
        if g(a,7)[not parent] and not g(a,3)(parent,other) then fail() end
        local name=obj.Name
        local second=obj.Name
        kind=type(name)
        if not g(a,3)('string',kind) then fail() end
        if not g(a,3)(name,second) then fail() end
        local n,m=#name,#second
        if not g(a,3)(n,m) then fail(true) end
        local text=tostring(obj)
        if not g(a,3)(text,name) then fail() end
        local actual=obj.ClassName
        local same=g(a,3)(class,actual)
        key=xor(key,3464190393)
        if not same then fail() end
        local signal=obj.ChildRemoved
        local other=obj.ChildRemoved
        if g(a,3)(signal,other) then fail() end
        local same=signal==other
        if not g(a,7)[not same] then fail() end
        local first=signal.Connect
        local state=band(3464190393,key)
        local second=signal.Connect
        local x=g(a,1)(first,'Connect')
        local y=g(a,1)(second,'Connect')
        if g(a,3)(first,second) then fail() end
        local c={cell(false),cell(xor(key,3705733664))}
        local event=obj.DescendantAdded
        local connect=event.Connect
        local callback=build[522](c)
        c[2][5]=xor(c[2][5],xor(y,463920505))
        local connection=connect(event,callback)
        if g(a,7)[not g(c,1)] then fail() end
        local connected=connection.Connected
        if not g(a,7)[not connected] then fail() end
        local disconnect=connection.Disconnect
        local d=g(a,1)(disconnect,'Disconnect')
        if d+165228401~=320371886 then fail() end
        g(a,2)(disconnect,nil)
        disconnect(connection)
        connected=connection.Connected
        if g(a,7)[not connected] then fail() end

        local wait=signal.Wait
        local check=g(a,1)
        local guard=g(a,8)
        local w=check(wait,'Wait')
        local c={cell(wait),cell(signal),cell(state-3404656174)}
        local callback=build[688](c)
        c[3][5]=xor(c[3][5],xor(w,4538033))
        local thread=create(callback)
        local ok,value=resume(thread)
        if not g(a,7)[not ok] then fail()
        elseif g(a,7)[not value] then fail()
        else
            local state=status(thread)
            local same=g(a,3)('suspended',state)
            if x+339026752~=494170237 then fail() end
            if not same then fail() end
        end
        local ok,value=pcall(close,thread)
        if not g(a,7)[not ok] then fail()
        elseif not g(a,7)[not value] then fail()
        else
            local state=status(thread)
            if not g(a,3)('dead',state) then fail() end
        end
        local meta=getmetatable(obj)
        if not g(a,3)('The metatable is locked',meta) then fail(true) end
    end
end

-- Exact source-native factories. These keep the original factory argument positions.
m.native = (function()
    -- Recovered from the nine source-native factories in sample.luau.
    -- Factory numbers and capture argument positions match the original source.
    local n = {}
    local function read(h, b, p)
        local a = h[90](b, p)
        if a < 128 then return a, p + 1 end
        local c = h[90](b, p + 1)
        if c < 128 then return a - 128 + c * 128, p + 2 end
        local d = h[90](b, p + 2)
        if d < 128 then return (a - 128) * 128 + c - 128 + d * 16384, p + 3 end
        return a - 128 + (c - 128) * 128 + (d - 128) * 16384 + h[90](b, p + 3) * 2097152, p + 4
    end
    n[0] = function(h, b, c, d, e)
        return function(a)
            local x, y, z = a[1], a[2], a[3]
            return function()
                x[4][x[6]] = true
                y[4][y[6]] = y[4][y[6]] - y[4][y[6]] % 2 + 1
                z[4][z[6]] = (577049 * z[4][z[6]] + 241243583) % 268435456
            end
        end
    end
    n[3] = function(h, b, c)
        return function(b, a, c, d)
            local x, y, z = a[1], a[2], a[3]
            return function()
                x[4][x[6]] = true
                y[4][y[6]] = y[4][y[6]] - y[4][y[6]] % 2 + 1
                z[4][z[6]] = (1006039 * z[4][z[6]] + 212430385) % 268435456
                z[4][z[6]] = (744579 * z[4][z[6]] + 32062771) % 268435456
            end
        end
    end
    n[6] = function(h, b, c, d, e, f)
        return function(a, b)
            local x, y = a[1], a[2]
            return function()
                x[4][x[6]](y[4][y[6]])
            end
        end
    end
    n[45] = function(h, b, c, d)
        return function(b, a, c)
            local x, y, z = a[1], a[2], a[3]
            return function()
                local b, p, s = x[4][x[6]], y[4][y[6]], z[4][z[6]]
                local out = h[36](h[115](b) - p)
                local i, j = 0, 0
                for k = 0, h[115](b) - p - 1 do
                    i = (i + 1) % 256
                    j = (j + s[i]) % 256
                    s[i], s[j] = s[j], s[i]
                    h[55](out, k, h[8](h[90](b, p + k), s[(s[i] + s[j]) % 256]))
                end
                return out
            end
        end
    end
    n[50] = function(h, b, c, d, e)
        return function(b, a)
            local x, y = a[1], a[2]
            return function()
                x[4][x[6]] = x[4][x[6]] - x[4][x[6]] % 2 + 1
                y[4][y[6]] = (450929 * y[4][y[6]] + 45066095) % 268435456
                y[4][y[6]] = (876745 * y[4][y[6]] + 202368335) % 268435456
            end
        end
    end
    n[52] = function(h, b, c, d, e)
        return function(a)
            local x, y, z, u, v = a[1], a[2], a[3], a[4], a[5]
            return function()
                x[4][x[6]] = true
                local a = y[4][y[6]][nil]
                z[4][z[6]](359035596, 4)
                u[4][u[6]] = 31681090
                v[4][v[6]]()
            end
        end
    end
    n[95] = function(h, b, c)
        return function(b, c, d, a, e, f, g)
            local x, y = a[1], a[2]
            return function()
                x[4][x[6]](y[4][y[6]])
            end
        end
    end
    n[101] = function(h, b, c, d, e, f)
        return function(b, a)
            local x, y = a[1], a[2]
            return function()
                x[4][x[6]] = (59493 * x[4][x[6]] + 9803481) % 268435456
                x[4][x[6]] = (1029811 * x[4][x[6]] + 17017523) % 268435456
                x[4][x[6]] = (59693 * x[4][x[6]] + 174592967) % 268435456
                y[4][y[6]] = (1 * y[4][y[6]] + 236642076) % 268435456
                x[4][x[6]] = (983755 * x[4][x[6]] + 253780767) % 268435456
                x[4][x[6]] = (44061 * x[4][x[6]] + 51848037) % 268435456
                x[4][x[6]] = (144101 * x[4][x[6]] + 245390531) % 268435456
                x[4][x[6]] = (384485 * x[4][x[6]] + 147565221) % 268435456
                x[4][x[6]] = (859101 * x[4][x[6]] + 162122441) % 268435456
                x[4][x[6]] = (704495 * x[4][x[6]] + 209532761) % 268435456
            end
        end
    end
    n[105] = function(h, b, c, d, e)
        return function(a, b, c)
            local x, y = a[1], a[2]
            return function(heap, index, key)
                local b = heap[5]
                local size, pos = read(h, b, heap[6][index] + 1)
                local out = h[36](size)
                local state = (key + index) % 256
                local end4 = size - size % 4
                for p = 0, end4 - 1, 4 do
                    h[1](out, p, h[8](h[12](b, pos + p), x[4][x[6]][state], key * 16843009))
                    state = y[4][y[6]][state]
                end
                for p = end4, size - 1 do
                    state = (149 * state + 105) % 256
                    h[55](out, p, h[8](h[90](b, pos + p), key, state))
                end
                heap[7] = h[96](heap)
                local value, data, p = h:bS(heap, out)
                local offset, count
                offset, p = read(h, out, p)
                count, p = read(h, out, p)
                h[54](b, pos + offset, h[90](out, p), count)
                return value, data
            end
        end
    end
    return n
end)()

-- Validated pure crypto operations. Capture erasure and VM guard updates are excluded.
m.crypto = (function()
    -- Pure extraction of K632 and K387 under their validated guard state.
    -- The original functions also erase captured key arrays after use.
    local function ksa(k)
        local s, j = {}, 0
        assert(#k > 0, "K632 requires nonempty checksum bytes")
        for i = 0, 255 do s[i] = i end
        for p = 0, math.max(256, #k) - 1 do
            local i = bit32.band(p, 255)
            j = bit32.band(j + s[i] + k[p % #k + 1], 255)
            s[i], s[j] = s[j], s[i]
        end
        return s
    end
    local function bytes(s, n)
        local a, i, j = {}, 0, 0
        for p = 1, n do
            i = bit32.band(i + 1, 255)
            j = bit32.band(j + s[i], 255)
            s[i], s[j] = s[j], s[i]
            a[p] = s[bit32.band(s[i] + s[j], 255)]
        end
        return a
    end
    local function keys(b, a, c, k)
        local x = bytes(ksa(b), 32)
        local d = table.clone(b)
        d[#d + 1] = 183
        local y = bytes(ksa(d), 32)
        for i = 1, #a do x[#x + 1] = a[i] end
        for i = 1, #c do y[#y + 1] = c[i] end
        return (k + 99201315) % 4294967296, ksa(x), ksa(y)
    end
    local function crypt(b, p, n, s)
        local r = buffer.create(n)
        local a = bytes(s, n)
        for i = 0, n - 1 do buffer.writeu8(r, i, bit32.bxor(buffer.readu8(b, p + i), a[i + 1])) end
        return r
    end
    local function decode(b, p, d, a, c, k, n)
        local h, s, t = keys(d, a, c, bit32.bxor(k, 306102744))
        local r = crypt(b, p, buffer.len(b) - p, s)
        local m = math.min(n, buffer.len(r) - 123 - 110)
        local x = crypt(r, 123, m, t)
        buffer.copy(r, 123, x, 0, m)
        return r, bit32.bxor(h, 46014140)
    end
    return {ksa = ksa, bytes = bytes, keys = keys, crypt = crypt, decode = decode}
end)()

-- Validated container parsing. The original VM guards and capture updates are excluded.
m.container = (function()
    -- Pure K494 container parsing. VM guards and captured-state changes are omitted.
    local function num(b, p)
        local a = buffer.readu8(b, p)
        if a < 128 then return a, p + 1 end
        a = a - 128
        local c = buffer.readu8(b, p + 1)
        if c < 128 then return a + c * 128, p + 2 end
        c = c - 128
        local d = buffer.readu8(b, p + 2)
        if d < 128 then return a * 128 + c + d * 16384, p + 3 end
        local e = buffer.readu8(b, p + 3)
        return a + c * 128 + (d - 128) * 16384 + e * 2097152, p + 4
    end
    local function parse(b, p)
        local n, t, k
        n, p = num(b, p)
        n = n - 10746
        local y = {[4] = buffer.readu8(b, p) ~= 0, [6] = table.create(n)}
        p = p + 1
        for i = 1, n do y[6][i], p = num(b, p) end
        t, p = num(b, p)
        y[5] = buffer.create(t)
        buffer.copy(y[5], 0, b, p, t)
        p = p + t
        k, p = num(b, p)
        return y, k, p
    end
    local function read(b, p, f)
        local y, k = parse(b, p)
        local r = f(y, k, 68)
        return r
    end
    return {num = num, parse = parse, read = read}
end)()

-- Validated logical K385 decoder for the second constant heap.
m.decoder = (function()
    -- Logical K385 constant decoder for the second heap.
    -- Captures 1 and 2 are the index array and heap. Captures 3 through 11 are cells.
    -- This preserves decoded values, proxy caches, counted factory records and scratch writes.
    -- VM row mutations and first-heap constant unmasking are omitted.
    -- The pair counter uses algebraic counting with binary64 saturation at 2^53.
    return function(h, a)
        local function get(i)
            local c = a[i]
            return c[4][c[6]]
        end
        local function read(b, p)
            local x = h[90](b, p)
            if x < 128 then return x, p + 1 end
            local y = h[90](b, p + 1)
            if y < 128 then return x - 128 + y * 128, p + 2 end
            local z = h[90](b, p + 2)
            if z < 128 then return (x - 128) * 128 + y - 128 + z * 16384, p + 3 end
            return x - 128 + (y - 128) * 128 + (z - 128) * 16384 + h[90](b, p + 3) * 2097152, p + 4
        end
        local function crypt(b, p, n, index, key, out)
            out = out or h[36](n)
            local state, end4 = (index + key) % 256, n - n % 4
            for i = 0, end4 - 1, 4 do
                h[1](out, i, h[8](h[12](b, p + i), get(10)[state], key * 16843009))
                state = get(11)[state]
            end
            for i = end4, n - 1 do
                state = (149 * state + 105) % 256
                h[55](out, i, h[8](h[90](b, p + i), key, state))
            end
            return out
        end
        local function args(b)
            local n, p = read(b, 0)
            local out = h[20](n)
            for i = 1, n do
                local tag = h[90](b, p)
                p = p + 1
                if tag < 248 then
                    out[i], p = h[12](b, p), p + 4
                else
                    local count
                    count, p = read(b, p)
                    local captures = h.Q
                    if count > 0 then
                        captures = h[20](count * 3)
                        for j = 1, count do
                            local value, size
                            value, p = read(b, p)
                            local kind, reg = value % 4, h[41](value, 2)
                            size = 9579
                            if kind == 3 then size, p = read(b, p); size = size + 1 end
                            local at = (j - 1) * 3
                            captures[at + 1], captures[at + 2], captures[at + 3] = size, reg, kind
                        end
                    end
                    out[-1], out[-2] = i, captures
                end
            end
            out[0] = n
            return out
        end
        local function count(s, n)
            local size, groups = #s, {}
            if size == 0 and n > 0 then return h[66](s, 0 / 0, 0 / 0) end
            for i = 0, size - 1 do
                local part = h[66](s, i + 1, i + 2)
                local v = math.floor(n / size)
                if i > 0 and i <= n % size then v = v + 1 end
                groups[part] = (groups[part] or 0) + v
            end
            local total = 0
            for _, v in pairs(groups) do total = total + v * (v - 1) / 2 end
            return math.min(total, 9007199254740992)
        end
        return function(proxy, pc)
            local index = proxy[-1][pc]
            local offset = a[1][index]
            local heap, cache = a[2], proxy[-2]
            local b, p = heap[5], offset + 1
            local tag, value = h[90](b, offset)
            local function number(n, key, kind)
                local out = crypt(b, p, n, index, key, get(9))
                return h[kind](out, 0)
            end
            local function floats(n, key, fn, mixed)
                local out = crypt(b, p, n * 4, index, key, get(9))
                local values = {}
                for i = 1, n do values[i] = h[mixed and i % 2 == 0 and 39 or 34](out, (i - 1) * 4) end
                local fn = fn == 118 and h[118] or get(fn)
                return fn(h[31](values, 1, n))
            end
            if tag < 5 then
                value = floats(4, 206, 118)
            elseif tag < 40 then
                value = number(4, 135, 39)
            elseif tag == 40 then
                local out = crypt(b, p, 8, index, 150, get(9))
                local low, high = h[12](out, 0), h[12](out, 4)
                if high >= 2147483648 then high = high - 4294967296 end
                value = low + high * 4294967296
            elseif tag < 50 then
                if tag == 44 then
                    local n
                    n, p = read(b, p)
                    local byte = h[90](b, p)
                    value = h[36](n)
                    h[54](value, 0, byte)
                else
                    value = cache[index]
                    if not value then
                        local n
                        n, p = read(b, p)
                        value = h[29](crypt(b, p, n, index, 75))
                        cache[index] = value
                    end
                end
            elseif tag < 101 then
                local key, rows, cols
                key, p = h[90](b, p), p + 1
                rows, p = read(b, p)
                cols, p = read(b, p)
                value = h[20](rows)
                for i = 1, rows do
                    local row = h[20](cols)
                    for j = 1, cols do row[j] = h[8](i * j, key) end
                    value[i] = row
                end
            elseif tag == 101 then
                value = cache[index]
                if not value then
                    local n
                    n, p = read(b, p)
                    value = h[87](b, p, n)
                    cache[index] = value
                end
            elseif tag < 105 then
                value = number(4, 56, 34)
            elseif tag == 105 then
                value = -number(1, 106, 90)
            elseif tag == 106 then
                local n
                n, p = read(b, p)
                value = args(crypt(b, p, n, index, 132))
            elseif tag < 111 then
                value = floats(4, 225, 3)
            elseif tag < 120 then
                local n, id
                n, p = read(b, p)
                id = read(b, p + n)
                local entry = h[id]
                if not entry then
                    local fn, uses = h[51](heap, index, 138)
                    entry = {[2] = fn, [3] = uses}
                    h[id] = entry
                end
                local uses = entry[3] - 1
                entry[3] = uses
                if uses == 0 then h[id] = nil end
                value = entry[2]
            elseif tag == 120 then
                value = h[51](heap, index, 68)
            elseif tag < 130 then
                local n
                n, p = read(b, p)
                value = h[36](n)
                h[75](value, 0, b, p, n)
            elseif tag == 130 then
                local n
                n, p = read(b, p)
                value = crypt(b, p, n, index, 38)
            elseif tag == 131 then
                value = number(2, 85, 113)
            elseif tag < 139 then
                local n, repeats
                n, p = read(b, p)
                local s = h[29](crypt(b, p, n, index, 75))
                repeats = read(b, p + n)
                value = count(s, repeats)
            elseif tag == 139 then
                value = floats(3, 229, 4)
            elseif tag < 155 then
                value = number(8, 127, 25)
            elseif tag == 155 then
                local n
                n, p = read(b, p)
                value = h[20](n, h[90](b, p))
            elseif tag < 178 then
                value = number(4, 178, 12)
            elseif tag == 178 then
                value = number(1, 5, 90)
            elseif tag < 193 then
                value = number(2, 190, 28)
            elseif tag == 193 then
                local n, repeats
                n, p = read(b, p)
                local s = h[29](crypt(b, p, n, index, 75))
                repeats = read(b, p + n)
                value = h[57](s, repeats, 4)
            elseif tag < 220 then
                value = floats(4, 53, 7, true)
            elseif tag == 220 then
                value = floats(2, 79, 8)
            elseif tag < 239 then
                value = number(1, 1, 90) ~= 146
            elseif tag == 239 then
                value = floats(3, 35, 6)
            elseif tag == 245 then
                value = floats(2, 143, 5, true)
            else
                value = floats(3, 14, 118)
            end
            proxy[pc] = value
            return value
        end
    end
end)()
return m
