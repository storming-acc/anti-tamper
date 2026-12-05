if hookmetamethod then
    local orig
    orig = hookmetamethod(game, "__index", function(self, key)
        if self == game and key == "__canary_key" then
            return 0xBEEF
        end
        return orig(self, key)
    end)
    local result = game["__canary_key"]
    if result ~= 0xBEEF then
        error("env logger detected", 0)
    end
    hookmetamethod(game, "__index", orig)
end
print("pass")