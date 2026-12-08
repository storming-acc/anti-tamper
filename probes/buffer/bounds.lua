local bad=false;
local function T(f)if not pcall(f)then bad=true end end;
T(function()local m=1.7976931348623157e308;
    local p=9007199254740992;
    if
        m*2~=math.huge or p+1~=p or p+2==p or math.ldexp(1,53)~=p or math.ldexp(1,1024)~=math.huge or
        math.round(2.5)~=3 or math.round(-2.5)~=-3 or math.clamp(m,-1e100,1e100)~=1e100
    then error()end;
    local i,r=math.modf(-123456789.75);
    if i~=-123456789 or r~=-.75 then error()end;
    local s=math.sqrt(1e300);
    if math.abs(s/1e150-1)>1e-15 then error()end end);
T(function()local b=buffer.create(64);
    local m=1.7976931348623157e308;
    buffer.writei8(b,0,-128);
    buffer.writeu8(b,1,255);
    buffer.writei16(b,2,-32768);
    buffer.writeu16(b,4,65535);
    buffer.writei32(b,8,-2147483648);
    buffer.writeu32(b,12,4294967295);
    buffer.writef32(b,16,1/3);
    buffer.writef64(b,24,m);
    buffer.writef64(b,32,9007199254740992);
    buffer.writebits(b,400,27,123456789);
    if
        buffer.readi8(b,0)~=-128 or buffer.readu8(b,1)~=255 or buffer.readi16(b,2)~=-32768 or
        buffer.readu16(b,4)~=65535 or buffer.readi32(b,8)~=-2147483648 or buffer.readu32(b,12)~=4294967295
        or math.abs(buffer.readf32(b,16)-1/3)>1e-7 or buffer.readf64(b,24)~=m or
        buffer.readf64(b,32)~=9007199254740992 or buffer.readbits(b,400,27)~=123456789
    then error()end;
    local s=string.char(0,255).."Luau"..string.char(0).."Runtime";
    local x=buffer.fromstring(s);
    local y=buffer.create(#s);
    buffer.fill(y,0,165,#s);
    buffer.copy(y,0,x,0,#s);
    if buffer.len(x)~=#s or buffer.tostring(y)~=s or buffer.readstring(y,0,#s)~=s then error()end;
    buffer.fill(y,0,165,3);
    if buffer.readu8(y,0)~=165 or buffer.readu8(y,1)~=165 or buffer.readu8(y,2)~=165 then error()end end);
T(function()local s=utf8.char(0,65,233,127757);
    if
        utf8.len(s)~=4 or utf8.offset(s,4)~=5 or utf8.codepoint(s,5)~=127757 or
        utf8.char(0,65,233,127757)~=s
    then error()end;
    local x,n=string.gsub("a(12)b(34)","%b()",function(v)return"["..v.."]"end);
    if x~="a[(12)]b[(34)]"or n~=2 then error()end end);
T(function()local a=Random.new(9007199254740991);
    local b=Random.new(9007199254740991);
    for i=1,64 do if a:NextInteger(-1000000000,1000000000)~=b:NextInteger(-1000000000,1000000000)then error()end end;
    local r=Random.new(123456789);
    local c=r:Clone();
    if r:NextNumber()~=c:NextNumber()then error()end;
    local u=Random.new(91):NextUnitVector();
    if math.abs(u.Magnitude-1)>1e-5 then error()end;
    local x,y={1,2,3,4,5,6,7,8},{1,2,3,4,5,6,7,8};
    Random.new(555):Shuffle(x);
    Random.new(555):Shuffle(y);
    for i=1,8 do if x[i]~=y[i]then error()end end end);
T(function()local t={a=1,n=9007199254740992};
    table.freeze(t);
    if not table.isfrozen(t)or pcall(function()t.a=2 end)then error()end;
    local c=table.clone(t);
    if table.isfrozen(c)or c.a~=1 then error()end;
    c.a=2;
    if c.a~=2 or t.a~=1 then error()end;
    local a={1,2,3,4,5};
    table.move(a,2,5,1);
    if a[1]~=2 or a[4]~=5 then error()end;
    local z=table.create(257,7);
    if #z~=257 or z[257]~=7 then error()end;
    table.clear(z);
    if next(z)~=nil or #z~=0 then error()end end);
T(function()local co=coroutine.create(function(x)local y=coroutine.yield(x*3);
        return y^2 end);
    local s,v=coroutine.resume(co,7);
    if not s or v~=21 then error()end;
    local q,w=coroutine.resume(co,9);
    if not q or w~=81 or coroutine.status(co)~="dead"then error()end;
    local ok,msg=xpcall(function()error("runtime-probe")end,function(e)return tostring(e)end);
    if ok or not string.find(msg,"runtime-probe",1,true)then error()end;
    local o=
    setmetatable({x=4},{__index=function(_,k)if k=="y"then return 9 end end,__call=function(self,n)return self.x*n end,__add=function(a,b)return a.x+b.x end});
    if o.y~=9 or o(7)~=28 or o+o~=8 then error()end end);
T(function()local a,b=Vector3.new(3,4,5),Vector3.new(6,7,8);
    local c=a:Cross(b);
    if
        a:Dot(b)~=86 or c.X~=-3 or c.Y~=6 or c.Z~=-3 or math.abs(Vector3.new(3,4,12).Magnitude-13)>1e-8 or
        math.abs(a.Unit.Magnitude-1)>1e-6
    then error()end;
    local cf=CFrame.new(1234,-5678,9012)*CFrame.Angles(.31,-.72,1.13);
    local v=Vector3.new(123,-456,789);
    local q=cf:PointToObjectSpace(cf:PointToWorldSpace(v));
    if(q-v).Magnitude>.1 then error()end;
    local id=cf:Inverse()*cf;
    if id.Position.Magnitude>.1 or(id.RightVector-Vector3.new(1,0,0)).Magnitude>1e-4 then error()end;
    local color=Color3.fromHSV(.37,.8,.6);
    local h,s,z=color:ToHSV();
    if math.abs(h-.37)>1e-4 or math.abs(s-.8)>1e-4 or math.abs(z-.6)>1e-4 then error()end;
    local e=Enum.Material.Plastic;
    if e.Name~="Plastic"or e.EnumType~=Enum.Material then error()end;
    local found=false;
    for _,v in ipairs(Enum.Material:GetEnumItems())do if v==e then found=true end end;
    if not found then error()end end);
T(function()local a=Instance.new("Folder");
    a.Name="root";
    local b=Instance.new("Folder");
    b.Name="sub";
    b.Parent=a;
    local c=Instance.new("StringValue");
    c.Name="value";
    c.Value="runtime";
    c.Parent=b;
    a:SetAttribute("n",9007199254740992);
    local d=a:Clone();
    if d.Parent~=nil or d:GetAttribute("n")~=9007199254740992 or #d:GetDescendants()~=2 then error()end;
    local v=d:FindFirstChild("sub"):FindFirstChild("value");
    if v.Value~="runtime"or not v:IsDescendantOf(d)then error()end;
    a:Destroy();
    d:Destroy()end);
print(bad and"dtc"or"ud");
