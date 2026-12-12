local StarterGui = game:GetService("StarterGui")
local success, isOpen = pcall(function()
    return StarterGui:GetCore("DevConsoleVisible")
end)
if success and typeof(isOpen) == "boolean" then
    print("PASS")
else
    warn("DTC")
end