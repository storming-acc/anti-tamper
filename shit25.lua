
local nv = Instance.new("NumberValue")
nv.Value = math.pi
task.defer(function()
    if nv.Value ~= math.pi then
        error("env logger detected", 0)
    end
    nv:Destroy()
    print("pass")
end)