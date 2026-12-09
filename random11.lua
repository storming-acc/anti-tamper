
-->> catboy hq deobfuscated this <<--
task.defer(coroutine.yield)
local random = Random.new()
random:NextNumber(0.5, 10)
local cameraCheckOk = pcall(function()
    workspace.CurrentCamera.CFrame:Inverse()
end)
if not cameraCheckOk then
    return true
end
local vectorCheckOk = pcall(function()
    local vector3_16 = Vector3.new(1, 2, 3)
    local vector3_23 = Vector3.new(1.0001, 2.0001, 3.0001)
    vector3_16:FuzzyEq(vector3_23)
end)
if not vectorCheckOk then
    return true
end
local traceback2 = (debug.traceback or nil)()
local find_34 = string.find(traceback2, "EpDZQySBZuYEl")
local value_49
if find_34 then
    local sub_37 = string.sub(traceback2, find_34)
    local gmatch_40 = string.gmatch(sub_37, ":(%d*)\010")
    local values_41 = {}
    for match_42 in gmatch_40 do
        local tonumber_43 = tonumber(match_42)
        values_41[(#values_41 + 1)] = tonumber_43
    end
    local info_46 = (debug.info or nil)(2, "l")
    value_49 = (values_41[1] == info_46)
else
    value_49 = false
end
if value_49 then
    error("AI deobfuscation is not allowed :angry emoji: against anthropic and openai ToS", 0)
end