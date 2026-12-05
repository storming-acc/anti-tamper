local a = Instance.new("Folder")
local b, c = pcall(function() return a:FindFirstChild(nil, "yes") end)
local d, e = pcall(function() return a:FindFirstChild(42, "yes") end)
a:Destroy()
if b or d or c ~= e then error("dtc") end
print("ud")
