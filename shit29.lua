
local fl = Instance.new("FlangeSoundEffect")
fl.Rate = 2.22
local sb = Instance.new("SelectionBox")
sb.LineThickness = 0.08

local fc = fl:Clone()
local sc = sb:Clone()


if math.abs(fc.Rate - fl.Rate) > 0.0001 then
    error("env logger detected [FlangeSoundEffect.Rate]", 0)
end

sb.LineThickness = 999
if sc.LineThickness == sb.LineThickness then
    error("env logger detected [SelectionBox.LineThickness]", 0)
end

fl:Destroy() fc:Destroy()
sb:Destroy() sc:Destroy()
print("pass")