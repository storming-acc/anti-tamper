local ok, err = pcall(function()
    return game.__INVALID_PROPERTY_CHECK_999__
end)

if not ok and string.find(tostring(err), "is not a valid member of DataModel") ~= nil then
    print("[PASS] Instance Index Error Signature")
else
    warn(string.format("[DTC] Instance Index Error Signature (%s)", tostring(err)))
end