local sg = Instance.new("ScreenGui")

local tl = Instance.new("TextLabel") tl.Parent = sg
tl.Text = "canary_tl_777"
tl.TextSize = 24.5
tl.TextTransparency = 0.33
tl.LineHeight = 1.44
local tlc = tl:Clone()
tl.Text = ""
if tlc.Text == tl.Text then
    error("env logger detected", 0)
end
tl.TextSize = 1
if tlc.TextSize == tl.TextSize then
    error("env logger detected", 0)
end

local tb = Instance.new("TextBox") tb.Parent = sg
tb.PlaceholderText = "canary_tb_888"
tb.TextSize = 18.8
tb.LineHeight = 1.22
tb.TextTransparency = 0.55
local tbc = tb:Clone()
tb.PlaceholderText = ""
if tbc.PlaceholderText == tb.PlaceholderText then
    error("env logger detected", 0)
end
if math.abs(tbc.LineHeight - 1.22) > 0.0001 then
    error("env logger detected", 0)
end

local sf = Instance.new("ScrollingFrame") sf.Parent = sg
sf.ScrollBarThickness = 12
sf.ScrollBarImageTransparency = 0.77
local sfc = sf:Clone()
sf.ScrollBarThickness = 0
if sfc.ScrollBarThickness == sf.ScrollBarThickness then
    error("env logger detected", 0)
end
if math.abs(sfc.ScrollBarImageTransparency - 0.77) > 0.0001 then
    error("env logger detected", 0)
end

local il = Instance.new("ImageLabel") il.Parent = sg
il.ImageTransparency = 0.44
il.SliceScale = 2.22
local ilc = il:Clone()
il.SliceScale = 0
if ilc.SliceScale == il.SliceScale then
    error("env logger detected", 0)
end
if math.abs(ilc.ImageTransparency - 0.44) > 0.0001 then
    error("env logger detected", 0)
end

sg:Destroy()
print("pass")