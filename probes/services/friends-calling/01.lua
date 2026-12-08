local ok, passed = pcall(function()
    local FriendsCallingService = game:GetService("FriendsCallingService")
    if type(FriendsCallingService.ReceiveCall) ~= "function" then
        return false
    end
    pcall(function()
        FriendsCallingService:ReceiveCall()
    end)
    if type(FriendsCallingService.AnswerCall) ~= "function" then
        return false
    end
    pcall(function()
        FriendsCallingService:AnswerCall()
    end)
    if type(FriendsCallingService.EndCall) ~= "function" then
        return false
    end
    pcall(function()
        FriendsCallingService:EndCall()
    end)
    return true
end)
if ok and passed == true then
    print("pass")
else
    error("dtc")
end