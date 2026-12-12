
local sv = Instance.new("StringValue")
sv.Name = "__canary"
sv.Value = "safe"
local snap = sv.Value
task.defer(function()
    if sv.Value ~= snap then
        error("env logger detected", 0)
    end
    sv:Destroy()
    print("pass")
end)