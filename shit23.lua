
local b = Instance.new("BoolValue")
b.Value = true
local changed = false
b.Changed:Connect(function()
    changed = true
end)
task.defer(function()
    if changed then
        error("env logger detected", 0)
    end
    b:Destroy()
    print("pass")
end)