local a = pcall
local function b(c)
	if not c then
		error("detect")
	end
end
local function d(e)
	b(not a(function() return #e end))
	b(not a(function() return e[1] end))
	b(not a(function() return e._k91 end))
	b(not a(function() for _ in e do break end end))
	b(not a(next, e))
	b(not a(rawget, e, "X"))
	b(not a(rawset, e, "_k91", 1))
	b(not a(rawlen, e))
	b(not a(table.clone, e))
	b(not a(setmetatable, e, {}))
end
local function f(g)
	b(not a(g))
end

local h = Vector3.new(1, 2, 3)
local i = Vector3.new(0, 0, 0)
local j = Vector2.new(0, 0)
local k = {}
k[h] = 77
b(k[Vector3.new(1, 2, 3)] == 77)
b(type(h) == "vector" and typeof(h) == "Vector3")
b(i.Unit.X ~= i.Unit.X)
b(j.Unit.X ~= j.Unit.X)
if type(vector) == "table" and type(vector.create) == "function" then
	local l = vector.create(1, 2, 3)
	b(k[l] == 77)
	b(l == h and rawequal(l, h))
	b(type(l) == "vector" and typeof(l) == "Vector3")
	if type(vector.normalize) == "function" and vector.zero then
		local m = vector.normalize(vector.zero)
		b(m.X ~= m.X)
	end
end

f(function() local v = Vector3.new(1, 2, 3); v.X = 9 end)
b(h.X == 1)
f(function() local v = Vector2.new(1, 2); v.X = 9 end)
f(function() local v = CFrame.new(); v.X = 9 end)
f(function() local v = Color3.new(); v.R = 9 end)
f(function() local v = UDim.new(); v.Scale = 9 end)
f(function() local v = UDim2.new(); v.X = UDim.new() end)
f(function() local v = Rect.new(0, 0, 1, 1); v.Min = Vector2.zero end)
f(function() local v = Ray.new(i, Vector3.yAxis); v.Origin = h end)
f(function() local v = NumberRange.new(1, 2); v.Min = 9 end)
f(function() local v = Vector2int16.new(1, 2); v.X = 9 end)
f(function() local v = Vector3int16.new(1, 2, 3); v.X = 9 end)
f(function() local v = BrickColor.new("Bright red"); v.Name = "Black" end)
f(function() local v = TweenInfo.new(1); v.Time = 9 end)
f(function() local v = OverlapParams.new(); v._k91 = 1 end)
f(function() local v = RaycastParams.new(); v._k91 = 1 end)
f(function() Enum._k91 = 1 end)
f(function() Enum.EasingStyle._k91 = 1 end)

local n, o = a(function() return CFrame.new() + 5 end)
b(not n and not tostring(o):find("attempt to index number with 'X'", 1, true))
local q, r = a(function() return CFrame.new() + h end)
b(q and typeof(r) == "CFrame" and r.X == 1)

f(function() return Enum._NoSuchEnum_9182 end)
f(function() return Enum.EasingStyle._NoSuchItem_9182 end)
local s, t = a(function() return Enum:GetEnums() end)
b(s and type(t) == "table" and #t > 50)
b(Enum.EasingStyle:FromValue(999999) == nil)
b(Enum.EasingStyle:FromName("_NoSuchItem_9182") == nil)
b(Enum.EasingStyle.Linear.EnumType == Enum.EasingStyle)

local u, w = a(function() return ColorSequence.new(Color3.new(1, 0, 0)) end)
b(u and typeof(w) == "ColorSequence" and #w.Keypoints == 2)

local x = Instance.new("Part")
f(function() x:SetAttribute("_a1", function() end) end)
f(function() x:SetAttribute("_a2", {}) end)
f(function() x:SetAttribute("_a3", coroutine.create(function() end)) end)
f(function() x.Name = {} end)
f(function() x.Anchored = "yes" end)
f(function() x.Parent = x end)
f(function() return Instance.new("_NoSuchClass_9182") end)
f(function() return game:GetService("_NoSuchSvc_9182") end)

local y = {
	h,
	Vector2.new(1, 2),
	CFrame.new(),
	Color3.new(),
	UDim.new(),
	UDim2.new(),
	TweenInfo.new(),
	OverlapParams.new(),
	RaycastParams.new(),
	BrickColor.new(),
	Rect.new(0, 0, 1, 1),
	Region3.new(i, h),
	NumberRange.new(1, 2),
	NumberSequence.new(1),
	w,
	Ray.new(i, Vector3.new(0, 1, 0)),
	Random.new(),
	DateTime.now(),
	Faces.new(Enum.NormalId.Top),
	Axes.new(Enum.Axis.X),
	Vector2int16.new(1, 2),
	Vector3int16.new(1, 2, 3),
	PhysicalProperties.new(1, 0.5, 0.5),
	ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
	NumberSequenceKeypoint.new(0, 1),
	Enum.EasingStyle.Linear,
	x,
}
if Font and type(Font.fromEnum) == "function" then
	table.insert(y, Font.fromEnum(Enum.Font.SourceSans))
end
for _, v in ipairs(y) do
	d(v)
end

local z = "The metatable is locked"
b(getmetatable(game) == z)
b(getmetatable(workspace) == z)
b(getmetatable(h) == z)
b(getmetatable(CFrame.new()) == z)
b(getmetatable(Enum) == z)
b(getmetatable(x) == z)
b(not rawequal(_G, shared) and _G ~= shared)
b(type(game) == "userdata" and typeof(game) == "Instance")
b(game == workspace.Parent)
b(not a(setfenv, Instance.new, {}))
x:Destroy()
-- your script here!
print("ud")