local failures = {};
local observations = {};

local function check(name, condition)
    if not condition then
        failures[#failures + 1] = name;
    end;
end;

local function probe(name, callback)
    local result = table.pack(pcall(callback));
    if result[1] then
        observations[name] = table.pack(table.unpack(result, 2, result.n));
    else
        failures[#failures + 1] = name;
    end;
end;

probe("vector2", function()
    local first = Vector2.new(3, 4);
    local second = Vector2.new(3, 4);
    local sum = first + Vector2.new(1, 2);
    return math.floor(first.Magnitude + 0.5) * 257
        + ((first == second and not rawequal(first, second)) and 65537 or 0)
        + math.floor(sum.X + 0.5) * 7
        + math.floor(sum.Y + 0.5) * 13,
        type(first), typeof(first), getmetatable(first);
end);

probe("vector3", function()
    local first = Vector3.new(2, 3, 6);
    local second = Vector3.new(2, 3, 6);
    local third = Vector3.new(3, 4, 0);
    local meta = getmetatable(first);
    local identity_flags = (rawequal(first, second) and 1 or 0)
        + ((meta == nil or meta == "The metatable is locked") and 2 or 0)
        + (rawequal(third, Vector3.new(1, 2, 0) + Vector3.new(2, 2, 0)) and 4 or 0);
    return math.floor(first.Magnitude + 0.5) * 19
        + math.floor(third:Dot(Vector3.new(3, -2, 0)) + 0.5) * 97
        + math.floor(third:Cross(Vector3.new(0, 1, 0)).Z + 0.5) * 7
        + identity_flags * 1021,
        type(first), typeof(first), identity_flags;
end);

probe("color3", function()
    local color = Color3.fromRGB(255, 0, 0);
    local hue, saturation, value = color:ToHSV();
    return (math.floor(hue * 360 + 0.5) % 360)
        + math.floor(saturation + 0.5) * 17
        + math.floor(value + 0.5) * 31
        + math.floor(color.R * 8 + 0.5) * 257,
        type(color), typeof(color), getmetatable(color);
end);

probe("udim2", function()
    local sum = UDim2.new(0, 3, 0, 7) + UDim2.new(0, 7, 0, 13);
    return math.floor(sum.X.Offset + 0.5) * 37 + math.floor(sum.Y.Offset + 0.5),
        type(sum), typeof(sum), getmetatable(sum);
end);

probe("cframe", function()
    local frame = CFrame.new(2, 3, 4);
    local inverse = frame:Inverse();
    local product = frame * inverse;
    return inverse.Position, product.Position, type(frame), typeof(frame), getmetatable(frame);
end);

probe("floating_point", function()
    local negative_zero = -0.0;
    local infinity = 1 / 0;
    check("floating_point", negative_zero == 0 and 1 / negative_zero == -infinity and 0 / 0 ~= 0 / 0);
    check("select_nil_count", select("#", nil, nil) == 2);
end);

probe("error_and_varargs", function()
    local error_object = {[1] = 0x7d0a654c};
    local success, returned_error = pcall(error, error_object, 0);
    check("error_object_identity", not success and returned_error == error_object and rawget(returned_error, 1) == 0x7d0a654c);
    local function return_values()
        return nil, 0xF843CF15, nil, 0xDF48B836, nil;
    end;
    local values = table.pack(pcall(return_values));
    check("protected_call_varargs", values.n == 6 and values[1] == true and values[2] == nil and values[3] == 0xF843CF15 and values[4] == nil and values[5] == 0xDF48B836 and values[6] == nil);
    local invalid_success, invalid_error = pcall(function()
        local number = 1;
        return number();
    end);
    check("invalid_call_error", not invalid_success and type(invalid_error) == "string");
    return invalid_error;
end);

probe("string_byte", function()
    local value = string.char(111, 0, 158, 255, 189, 74);
    local first, second, third, fourth = string.byte(value, 1, 4);
    local fifth, sixth = string.byte(string.sub(value, -2, -1), 1, 2);
    check("string_byte_values", first == 111 and second == 0 and third == 158 and fourth == 255 and fifth == 189 and sixth == 74 and #value == 6);
    check("string_byte_empty_range", select("#", string.byte(value, 9, 12)) == 0);
end);

probe("raw_access", function()
    local value = {};
    check("rawget_missing_argument", not pcall(rawget, value));
    check("rawget_nil_key", pcall(rawget, value, nil));
    check("rawset_missing_argument", not pcall(rawset, value, 1));
    check("rawset_explicit_nil", pcall(rawset, value, 1, nil));
    check("setmetatable_missing_argument", not pcall(setmetatable, value));
    check("setmetatable_explicit_nil", pcall(setmetatable, value, nil));
    local success, result = pcall(bit32.bxor);
    check("bxor_empty", success and result == 0);
    check("bxor_nil", not pcall(bit32.bxor, nil));
end);

probe("frozen_tables", function()
    check("table_freeze_available", type(table.freeze) == "function");
    check("table_isfrozen_available", type(table.isfrozen) == "function");
    if type(table.freeze) ~= "function" then
        return;
    end;
    local target = {};
    local success, frozen = pcall(table.freeze, target);
    local failed = not success or not rawequal(target, frozen);
    if type(table.isfrozen) == "function" and not failed then
        local frozen_ok, frozen_result = pcall(table.isfrozen, target);
        local mutable_ok, mutable_result = pcall(table.isfrozen, {});
        failed = not frozen_ok or frozen_result ~= true or not mutable_ok or mutable_result ~= false;
    end;
    if not failed then
        failed = pcall(function()
            target[1] = 1;
        end) or pcall(rawset, target, 1, 1);
    end;
    check("freeze_behavior", not failed);
    if not failed and type(table.isfrozen) == "function" then
        local libraries = {string, table, os, coroutine, buffer, math, bit32};
        for index = 1, 7 do
            local library = libraries[index];
            if type(library) == "table" then
                check("library_frozen_" .. index, table.isfrozen(library));
            end;
        end;
    end;
    check("os_metatable", type(os) ~= "table" or getmetatable(os) == nil);
end);

probe("debug_info", function()
    check("debug_metatable", getmetatable(debug) == nil);
    local info = debug.info;
    local function empty()
    end;
    local source = info(empty, "s");
    check("debug_native_source", info(info, "s") == "[C]");
    check("debug_native_line", info(info, "l") == -1);
    check("debug_lua_source", type(source) == "string" and source ~= "[C]");
    local line = info(empty, "l");
    check("debug_lua_line", type(line) == "number" and line > 0);
    local count, variadic = info(empty, "a");
    check("debug_lua_arguments", count == 0 and variadic == false);
    local function stack_probe()
        return info(1, "f");
    end;
    check("debug_stack_identity", rawequal(stack_probe(), stack_probe));
    local native_count, native_variadic = info(info, "a");
    check("debug_native_arguments", native_count == 0 and native_variadic == true);
    check("pcall_native_source", info(pcall, "s") == "[C]");
    check("pcall_native_line", info(pcall, "l") == -1);
    local functions = {rawequal, xpcall, getmetatable, error, table.freeze, bit32.band, rawset, string.sub, table.isfrozen, pcall, rawget, string.byte, bit32.lshift, bit32.rshift, math.floor, next, setmetatable, string.char, bit32.lrotate, bit32.bxor, select, tonumber, type};
    for index, callback in pairs(functions) do
        check("native_source_" .. index, info(callback, "s") == "[C]");
        check("native_line_" .. index, info(callback, "l") == -1);
    end;
end);

probe("executor_hook_detection", function()
    if type(isfunctionhooked) ~= "function" then
        return;
    end;
    local function original()
        return 202;
    end;
    local function replacement()
        return 645;
    end;
    local success, hooked = pcall(isfunctionhooked, original);
    check("unhooked_lua_function", success and hooked == false);
    if type(hookfunction) == "function" then
        local hook_success = pcall(hookfunction, original, replacement);
        if hook_success then
            local status_success, status = pcall(isfunctionhooked, original);
            if type(restorefunction) == "function" then
                pcall(restorefunction, original);
            end;
            check("hook_detection_behavior", status_success and status == true);
        else
            check("hookfunction_behavior", false);
        end;
    end;
end);

return {
    passed = #failures == 0,
    failures = failures,
    observations = observations,
};
