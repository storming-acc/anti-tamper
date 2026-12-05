local m = Instance.new("Model")
local a = Instance.new("Part", m)
local b = Instance.new("Part", m)
a.Name = "A"
a:SetAttribute("X", true)
assert(#m:QueryDescendants("Part") == 2)
assert(#m:QueryDescendants("#A") == 1)
assert(#m:QueryDescendants(":not(#A)") == 1)
assert(m:QueryDescendants(":not(#A)")[1] == b)
m:Destroy()
print'ud'
