local standard_library_checked = false
local environment_integrity_marker = nil

local function fail_standard_library()
    error("runtime error-1501", 0)
end

local function fail_environment()
    error("runtime error-1010", 0)
end

local function fail_runtime_value()
    error("runtime error-1301", 0)
end

local function check_runtime_number(value, expected)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        error("runtime error-1012", 0)
    end
    if value ~= expected then
        fail_runtime_value()
    end
end

local function check_standard_library()
    if standard_library_checked then
        fail_standard_library()
    end
    standard_library_checked = true

    local native_functions = {
        error,
        pcall,
        math.floor,
        getmetatable,
        select,
        rawget,
        xpcall,
        tostring,
        rawequal,
        tonumber,
        type
    }

    local debug_info = debug and debug.info
    local debug_getinfo = debug and debug.getinfo

    for index = 1, #native_functions do
        local native_function = native_functions[index]
        if type(native_function) ~= "function" then
            fail_standard_library()
        end

        if debug_info then
            local success, source = pcall(debug_info, native_function, "s")
            if not success or source ~= "[C]" then
                fail_standard_library()
            end
        elseif debug_getinfo then
            local success, information = pcall(debug_getinfo, native_function, "S")
            if not success or type(information) ~= "table" or information.what ~= "C" then
                fail_standard_library()
            end
        end
    end

    local first_object = {}
    local second_object = {}
    local test_table = setmetatable({[first_object] = second_object}, {
        __index = function()
            return first_object
        end
    })

    if type(first_object) ~= "table"
        or type(false) ~= "boolean"
        or type(0) ~= "number"
        or not rawequal(first_object, first_object)
        or rawequal(first_object, second_object)
        or rawget(test_table, first_object) ~= second_object
        or rawget(test_table, 1) ~= nil
        or test_table[1] ~= first_object
        or type(getmetatable(test_table)) ~= "table"
        or tonumber(" -23 ") ~= -23
        or tonumber("not-a-number") ~= nil
        or math.floor(-1.25) ~= -2
        or select("#", nil, false, nil) ~= 3 then
        fail_standard_library()
    end

    local success, first_result, second_result = pcall(function()
        return first_object, nil
    end)
    if not success or not rawequal(first_result, first_object) or second_result ~= nil then
        fail_standard_library()
    end

    local error_success, error_result = pcall(function()
        error(first_object, 0)
    end)
    if error_success or not rawequal(error_result, first_object) then
        fail_standard_library()
    end

    local freeze_table = table.freeze
    local is_frozen = table.isfrozen
    if freeze_table ~= nil or is_frozen ~= nil then
        if type(freeze_table) ~= "function" or type(is_frozen) ~= "function" then
            fail_standard_library()
        end

        local frozen_table = {1}
        if freeze_table(frozen_table) ~= frozen_table or not is_frozen(frozen_table) then
            fail_standard_library()
        end

        local write_success = pcall(function()
            frozen_table[1] = 2
        end)
        if write_success or frozen_table[1] ~= 1 then
            fail_standard_library()
        end
    end

    return 10437774
end

local function make_environment_proxy(environment)
    return setmetatable({}, {
        __index = function(_, key)
            if key == "limitedstack" then
                return true
            end
            return environment[key]
        end,
        __newindex = environment
    })
end

local function check_instance_handle(environment)
    local first_folder = environment.Instance.new("Folder")
    local second_folder = environment.Instance.new("Folder")
    local attribute_folder = environment.Instance.new("Folder")
    local first_handle = environment.InstanceHandle.new(first_folder)
    local repeated_handle = environment.InstanceHandle.new(first_folder)
    local second_handle = environment.InstanceHandle.new(second_folder)

    if environment.typeof(first_handle) ~= "InstanceHandle" then
        fail_environment()
    end
    if first_handle:Get() ~= first_folder then
        fail_environment()
    end
    if first_handle ~= repeated_handle or first_handle == second_handle then
        fail_environment()
    end

    attribute_folder:SetAttribute("x", first_handle)
    if attribute_folder:GetAttribute("x") ~= first_handle then
        fail_environment()
    end

    attribute_folder:Destroy()
    first_folder:Destroy()
    second_folder:Destroy()
end

local function check_roblox_environment()
    local integrity_marker = check_standard_library()
    local environment = make_environment_proxy(_ENV or (getfenv and getfenv()) or _G)

    environment.task.defer(environment.coroutine.yield)

    local material_service = environment.game:GetService("MaterialService")
    local text_service = environment.game:GetService("TextService")
    local brick_color = environment.BrickColor

    if environment._VERSION ~= "Luau"
        and environment.version() == environment.Version()
        and environment.Version():find("0.") then
        fail_environment()
    end

    if environment.elapsedTime == environment.ElapsedTime
        or brick_color.Random == brick_color.random
        or environment.workspace ~= environment.Workspace
        or environment.gcinfo == environment.collectgarbage then
        fail_environment()
    end

    local handle_success = environment.pcall(function()
        check_instance_handle(environment)
    end)
    if not handle_success then
        fail_environment()
    end

    local material = environment.Enum.Material.SmoothPlastic
    material_service:SetBaseMaterialOverride(material, "g2s")
    local font = environment.Enum.Font.TitilliumWeb
    material_service:SetBaseMaterialOverride(material, "g1xzxc")

    if material_service:GetBaseMaterialOverride(material) ~= "g1xzxc" then
        fail_environment()
    end
    if material_service:GetBaseMaterialOverride(material) == "g1xzasda" then
        fail_environment()
    end
    material_service:SetBaseMaterialOverride(material, "")

    local first_text_size = text_service:GetTextSize("hi", 67, font, environment.Vector2.new(1, 10000)).X
    check_runtime_number(first_text_size, 24)

    local second_text_size = text_service:GetTextSize("hi from xayd fuck u", 34, font, environment.Vector2.new(19, 1067)).Y
    check_runtime_number(second_text_size, 442)

    environment_integrity_marker = integrity_marker
end

local function get_environment_integrity_marker()
    return environment_integrity_marker
end

return {
    get_environment_integrity_marker = get_environment_integrity_marker,
    check_standard_library = check_standard_library,
    check_roblox_environment = check_roblox_environment
}
