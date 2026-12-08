
local debug_info = debug.info;
local bxor = bit32.bxor;
local lshift = bit32.lshift;
local rshift = bit32.rshift;
local band = bit32.band;
local lrotate = bit32.lrotate;

local function native_api_fingerprint()
    local native_functions = {
        table.insert;
        buffer.readf64;
        string.upper;
        math.floor;
        buffer.tostring;
    };
    local parts = {};
    for index, native_function in ipairs(native_functions) do
        local source, line, name = debug_info(native_function, "sln");
        local _, call_error = pcall(native_function);
        parts[index] = tostring(source) .. tostring(name) .. tostring(line)
            .. tostring((pcall(setfenv, native_function, {}))) .. tostring(call_error);
    end;
    local sample = "\214\160\1\147\107\190\123\11\239\129\203\177\25\69\233";
    local created, sample_buffer = pcall(buffer.fromstring, sample);
    local converted, converted_sample = pcall(buffer.tostring, sample_buffer);
    local read_ok, read_value = pcall(buffer.readf64, sample_buffer, 0);
    parts[6] = tostring(created) .. tostring(converted and converted_sample == sample)
        .. tostring(read_ok and read_value == string.unpack("<d", sample));
    local fingerprint_input = table.concat(parts);
    local fingerprint = 1758982442;
    for index = 1, #fingerprint_input do
        fingerprint = (fingerprint * 33 + string.byte(fingerprint_input, index)) % 4294967291;
    end;
    return fingerprint;
end;

local function protected_true(predicate, argument)
    local success, result = pcall(predicate, argument);
    return success and result == true;
end;

local function is_native_function(native_function)
    local source, line = debug_info(native_function, "sl");
    return source == "[C]" and line == -1 and not pcall(setfenv, native_function, {});
end;

local function any_hooked(hook_detector, function_list, function_count)
    if type(hook_detector) ~= "function" then
        return false;
    end;
    for index = 1, function_count do
        local native_function = function_list[index];
        if native_function ~= nil and native_function ~= print and native_function ~= warn
            and protected_true(hook_detector, native_function) then
            return true;
        end;
    end;
    return false;
end;

local function check_library(library, first_name, second_name)
    return getmetatable(library) == nil
        and rawequal(rawget(library, first_name), library[first_name])
        and rawequal(rawget(library, second_name), library[second_name])
        and rawget(library, first_name) ~= nil;
end;

local function check_utf8()
    return is_native_function(utf8.graphemes)
        and is_native_function(utf8.nfcnormalize)
        and is_native_function(utf8.nfdnormalize)
        and utf8.nfdnormalize(utf8.char(233)) == utf8.char(101, 769)
        and utf8.nfcnormalize(utf8.char(101, 769)) == utf8.char(233);
end;

local function check_debug_functions()
    return is_native_function(debug.profilebegin)
        and is_native_function(debug.profileend)
        and is_native_function(debug.setmemorycategory)
        and is_native_function(debug.getmemorycategory)
        and is_native_function(debug.resetmemorycategory);
end;

local function check_native_vector()
    local vector_create = vector.create;
    local sample_vector = vector_create(3, 0, 0);
    return sample_vector.Magnitude == 3
        and sample_vector.Unit == vector_create(1, 0, 0)
        and is_native_function(sample_vector.Dot)
        and sample_vector.Dot(sample_vector, sample_vector) == 9;
end;

local function check_error_identity()
    local error_object = {};
    local success, result = pcall(error, error_object);
    return success == false and rawequal(result, error_object);
end;

local function check_vector_representation()
    local sample_vector = vector.create(1, 2, 3);
    return typeof(sample_vector) == "Vector3"
        and type(getmetatable(sample_vector)) == "string";
end;

local function get_core_functions()
    return {
        bit32.lshift; bit32.lrotate; string.gsub; bit32.bxor;
        table.concat; buffer.readstring; bit32.rshift; string.byte;
        string.pack; buffer.writeu32; buffer.tostring; bit32.band;
        string.match; getmetatable; select; tostring; rawget;
        buffer.create; pcall; type; buffer.readu32; buffer.readf64;
        string.sub; debug.info; rawequal; error; string.unpack; string.char;
    }, {
        "lshift"; "lrotate"; "gsub"; "bxor"; "concat"; "readstring";
        "rshift"; "byte"; "pack"; "writeu32"; "tostring"; "band";
        "match"; "getmetatable"; "select"; "tostring"; "rawget";
        "create"; "pcall"; "type"; "readu32"; "readf64";
        "sub"; "info"; "rawequal"; "error"; "unpack"; "char";
    };
end;

local function get_extended_functions()
    return {
        typeof; Color3.fromRGB; pairs; task.spawn; string.find;
        coroutine.running; table.clone; warn; xpcall; buffer.len;
        coroutine.yield; Vector3.new; unpack; table.unpack; string.format;
        table.sort; table.create; setmetatable; string.rep; task.defer;
        math.ceil; CFrame.Angles; tick; coroutine.resume; Color3.new;
        os.clock; assert; table.pack; UDim2.new; math.cos; string.reverse;
        math.clamp; Vector2.new; Instance.new; coroutine.wrap; math.sin;
        string.gmatch; os.date; utf8.char; spawn; math.max; task.delay;
        ipairs; game.GetChildren; string.len; coroutine.create; string.upper;
        string.split; math.abs; table.insert; game.FindFirstChild;
        game.GetService; next; game.WaitForChild; os.time; rawset; wait;
        print; CFrame.new; table.find; string.lower; table.remove; math.fmod;
        math.floor; buffer.fromstring; tonumber; math.min; math.random;
        task.wait; game.IsA; math.sqrt;
    }, {
        "typeof"; false; "pairs"; false; "find"; "running"; "clone";
        "warn"; "xpcall"; "len"; "yield"; "new"; "unpack"; "unpack";
        "format"; "sort"; "create"; "setmetatable"; "rep"; false;
        "ceil"; false; "tick"; "resume"; false; "clock"; "assert";
        "pack"; false; "cos"; "reverse"; "clamp"; false; "new";
        "wrap"; "sin"; "gmatch"; "date"; "char"; "spawn"; "max";
        false; "ipairs"; false; "len"; "create"; "upper"; "split";
        "abs"; "insert"; false; "GetService"; "next"; false; "time";
        "rawset"; "wait"; "print"; false; "find"; "lower"; "remove";
        "fmod"; "floor"; "fromstring"; "tonumber"; "min"; "random";
        "wait"; false; "sqrt";
    };
end;

local function run_anti_tamper(context)
    local digest = 3914134211;
    local digest_reads = 0;
    local check_results = {};
    local loader_function = context and context.loader_function or loadstring or load;
    local has_loader_context = context ~= nil;

    local function mix_marker(marker)
        digest = bxor(digest, marker);
        digest = bxor(digest, lshift(digest, 10));
        digest = bxor(digest, rshift(digest, 12));
        digest = band(digest + 2944304605, 4294967295);
        digest = lrotate(digest, 7);
    end;

    local function record_check(check_name, passed, success_marker, failure_marker)
        check_results[#check_results + 1] = { name = check_name, passed = not not passed };
        mix_marker(passed and success_marker or failure_marker);
    end;

    local core_functions, core_names = get_core_functions();

    local restore_function = restorefunction;
    if type(restore_function) == "function" then
        for index = 1, 28 do
            if protected_true(isfunctionhooked, core_functions[index]) then
                pcall(restore_function, core_functions[index]);
            end;
        end;
        if protected_true(isfunctionhooked, loader_function) then
            pcall(restore_function, loader_function);
        end;
    end;

    for index = 1, 28 do
        local native_function = core_functions[index];
        record_check("core_native_" .. core_names[index],
            is_native_function(native_function) and debug_info(native_function, "n") == core_names[index],
            index * 8098133 + 1711935797, index * 3814213 + 1936300872);
    end;

    local extended_functions, extended_names = get_extended_functions();
    for index = 1, 71 do
        local native_function = extended_functions[index];
        local expected_name = extended_names[index];
        local passed = native_function == nil or (is_native_function(native_function)
            and (expected_name == false or debug_info(native_function, "n") == expected_name));
        record_check("extended_native_" .. index, passed,
            index * 3268635 + 1482579430, index * 9148281 + 339482687);
    end;

    record_check("loader_native_name", is_native_function(loader_function)
        and debug_info(loader_function, "n") ~= "", 1192690616, 2995391504);
    record_check("buffer_library", check_library(buffer, "readu32", "create"), 43199165, 835688765);
    record_check("table_library", check_library(table, "concat", "insert"), 3238772027, 1960011058);
    record_check("math_library", check_library(math, "floor", "random"), 2442417333, 387323193);
    record_check("string_library", check_library(string, "byte", "format"), 2801094511, 37731268);
    record_check("bit32_library", check_library(bit32, "bxor", "band"), 3216406982, 3397007931);

    if has_loader_context then
        record_check("loader_arguments", type(loader_function) == "function"
            and type(context.encoded_segments) == "table" and #context.encoded_segments == 6,
            89157090, 844457948);
    end;

    record_check("roblox_services", rawequal(game:GetService("Workspace"), workspace)
        and typeof(game:GetService("RunService")) == "Instance" and game:IsA("DataModel"),
        1571392384, 281421758);

    record_check("missing_instance_members", not pcall(function()
        return game.QHg2DyFWY6le;
    end) and game:FindFirstChild("QjKcFQikslh") == nil and not pcall(function()
        return workspace.QjlQEKGFdR5v;
    end), 3150774613, 3580952523);

    record_check("hook_detector_integrity", not protected_true(isfunctionhooked, isfunctionhooked)
        and not protected_true(isfunctionhooked, restorefunction), 2419966983, 3383623525);

    local utf8_success, utf8_result = pcall(check_utf8);
    record_check("utf8_normalization", utf8_success and utf8_result == true, 1567027700, 901516906);

    record_check("string_method_identity", rawequal(("").byte, string.byte)
        and rawequal(("").gsub, string.gsub) and rawequal(("").format, string.format),
        2521546598, 3405752358);

    if has_loader_context then
        record_check("loader_source_identity", debug_info(context.decode_function, "s")
            == debug_info(context.transform_function, "s")
            and debug_info(context.decode_function, "s") ~= "[C]", 90890470, 2765476000);
    end;

    local debug_success, debug_result = pcall(check_debug_functions);
    record_check("debug_profiling", debug_success and debug_result == true, 1255579806, 2964145249);

    record_check("primitive_types", type(string) == "table" and type(buffer) == "table"
        and type(debug) == "table" and type("") == "string"
        and type(is_native_function) == "function" and tostring(1 / 3) == "0.3333333333333333",
        4211307470, 3338205789);

    record_check("instance_constructor_and_enum", typeof(Instance.new) == "function"
        and not pcall(Instance.new) and typeof(Enum) == "Enums", 1126215832, 3050399141);

    record_check("loader_hook", not protected_true(isfunctionhooked, loader_function),
        521773035, 3482324977);

    record_check("debug_info_behavior", select("#", debug_info(pcall, "sl")) == 2
        and not pcall(debug_info) and select("#", debug_info(1000000, "s")) == 0
        and not pcall(debug_info, pcall, "?"), 3610400926, 1858179568);

    record_check("loader_identity", rawequal(loader_function, loadstring or load),
        2740483380, 1308952090);

    record_check("bitwise_and_string_behavior", bxor(4042322160, 252645135) == 4294967295
        and lrotate(2147483649, 1) == 3 and string.char(string.byte("\127")) == "\127",
        3187107116, 2224343220);

    local vector_success, vector_result = pcall(check_native_vector);
    record_check("native_vector_math", vector_success and vector_result == true,
        4263685735, 3826477801);

    record_check("roblox_data_model", typeof(game) == "Instance" and typeof(workspace) == "Instance"
        and game.ClassName == "DataModel" and game.Parent == nil, 2286934458, 1881556516);

    record_check("native_hook_scan", not any_hooked(isfunctionhooked, core_functions, 28)
        and not any_hooked(isfunctionhooked, extended_functions, 71), 4075744596, 4067506682);

    record_check("error_object_identity", check_error_identity(), 1930232000, 2498912754);

    record_check("roblox_vector_and_cframe", typeof(Vector3.new(3, 4, 0)) == "Vector3"
        and Vector3.new(3, 4, 0).Magnitude == 5
        and typeof(CFrame.new(1, 2, 3)) == "CFrame" and CFrame.new(1, 2, 3).X == 1,
        1430431488, 713709755);

    local representation_success, representation_result = pcall(check_vector_representation);
    record_check("vector_representation", representation_success and representation_result == true,
        995380527, 2486878098);

    record_check("missing_environment_members", QkEbhbksq9U == nil and QeZr24dloXdf == nil
        and string.QTYfXLPZie55 == nil and rawget(math, "QUU6n574Fb") == nil
        and rawget(table, "QT56iwMbzp2gr") == nil, 4289128242, 124349992);

    if has_loader_context then
        mix_marker(context.argument_count * 63197);
        local segment_length = 0;
        for index = 1, #context.encoded_segments do
            segment_length += #context.encoded_segments[index];
        end;
        mix_marker(((context.decoder_line - context.start_line) * 1728
            + (context.transform_line - context.start_line) * 12715
            + (debug_info(context.decode_function, "l") - context.start_line) * 35834
            + (debug_info(context.transform_function, "l") - context.start_line) * 36794
            + (context.call_line - context.start_line) * 27122
            + 3936879688 + segment_length) % 4294967296);
    end;

    mix_marker(bxor(2383695129, digest_reads));
    digest_reads += 1;

    return {
        checks = check_results;
        digest = digest;
        loader_context_included = has_loader_context;
        digest_matches_original = has_loader_context and digest == 1768491820 or false;
        native_fingerprint = native_api_fingerprint();
    };
end;

return {
    run = run_anti_tamper;
    native_api_fingerprint = native_api_fingerprint;
};
