-- HttpService JSON nested roundtrip
local success, valid = pcall(function()
    local http = game:GetService("HttpService")
    local source = {active = true, id = 42,
        nested = {name = "line1\nline2"}, numbers = {2, 4, 8}}
    local decoded = http:JSONDecode(http:JSONEncode(source))
    return decoded.active == true and decoded.id == 42
        and decoded.nested.name == "line1\nline2"
        and #decoded.numbers == 3 and decoded.numbers[2] == 4
end)
print(success and valid and "ud" or "dtc")
