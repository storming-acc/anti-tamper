if hookmetamethod then
    local orig
    orig = hookmetamethod(game, "__namecall", function(self, ...)
        if self == game and getnamecallmethod() == "GetService" then
            local args = {...}
            if args[1] == "__canary_svc" then
                return 9999
            end
        end
        return orig(self, ...)
    end)
    local result = game:GetService("__canary_svc")
    if result ~= 9999 then
        error("env logger detected", 0)
    end
    hookmetamethod(game, "__namecall", orig)
end
print("pass")