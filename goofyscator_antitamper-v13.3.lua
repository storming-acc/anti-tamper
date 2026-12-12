local integrity_pending = true
local environment_token = nil
local tamper_detected = false

local function tamper_failure()
    tamper_detected = true
    error("runtime error-1010", 0)
end

local function verify_native_environment()
    if not integrity_pending then
        error("runtime error-1501", 0)
    end
    integrity_pending = false

    local native_type, native_pcall, native_error = type, pcall, error
    local native_rawequal, native_rawget, native_getmetatable = rawequal, rawget, getmetatable
    local native_functions = {
        native_type, native_pcall, native_error, tostring, tonumber,
        native_rawequal, native_rawget, native_getmetatable,
        xpcall, select, math.floor
    }
    local debug_library = debug
    local debug_info = debug_library and debug_library.info
    local debug_getinfo = debug_library and debug_library.getinfo

    for index = 1, #native_functions do
        local native_function = native_functions[index]
        if native_type(native_function) ~= "function" then
            native_error("runtime error-1501", 0)
        end
        if debug_info then
            local success, source = native_pcall(debug_info, native_function, "s")
            if not success or source ~= "[C]" then
                native_error("runtime error-1501", 0)
            end
        elseif debug_getinfo then
            local success, info = native_pcall(debug_getinfo, native_function, "S")
            if not success or native_type(info) ~= "table" or info.what ~= "C" then
                native_error("runtime error-1501", 0)
            end
        end
    end

    local first_table, second_table = {}, {}
    local metatable_test = setmetatable({[first_table] = second_table}, {
        __index = function()
            return first_table
        end
    })

    if native_type(first_table) ~= "table"
        or native_type(false) ~= "boolean"
        or native_type(0) ~= "number"
        or not native_rawequal(first_table, first_table)
        or native_rawequal(first_table, second_table)
        or native_rawget(metatable_test, first_table) ~= second_table
        or native_rawget(metatable_test, 1) ~= nil
        or metatable_test[1] ~= first_table
        or native_type(native_getmetatable(metatable_test)) ~= "table"
        or tonumber(" -23 ") ~= -23
        or tonumber("not-a-number") ~= nil
        or math.floor(-1.25) ~= -2
        or select("#", nil, false, nil) ~= 3 then
        native_error("runtime error-1501", 0)
    end

    local success, result, trailing_value = native_pcall(function()
        return first_table, nil
    end)
    if not success or not native_rawequal(result, first_table) or trailing_value ~= nil then
        native_error("runtime error-1501", 0)
    end

    success, result = native_pcall(function()
        native_error(first_table, 0)
    end)
    if success or not native_rawequal(result, first_table) then
        native_error("runtime error-1501", 0)
    end

    local table_freeze, table_isfrozen = table.freeze, table.isfrozen
    if table_freeze ~= nil or table_isfrozen ~= nil then
        if native_type(table_freeze) ~= "function" or native_type(table_isfrozen) ~= "function" then
            native_error("runtime error-1501", 0)
        end
        local frozen_table = {1}
        if table_freeze(frozen_table) ~= frozen_table or not table_isfrozen(frozen_table) then
            native_error("runtime error-1501", 0)
        end
        success = native_pcall(function()
            frozen_table[1] = 2
        end)
        if success or frozen_table[1] ~= 1 then
            native_error("runtime error-1501", 0)
        end
    end

    return 13907906
end

local function verify_roblox_environment()
    local native_token = verify_native_environment()
    local base_environment = _ENV or (getfenv and getfenv()) or _G
    local environment = setmetatable({}, {
        __index = function(_, key)
            if key == "limitedstack" then
                return true
            end
            return base_environment[key]
        end,
        __newindex = base_environment
    })

    environment.task.defer(environment.coroutine.yield)

    local material_service = environment.game:GetService("MaterialService")
    local text_service = environment.game:GetService("TextService")
    local brick_color = environment.BrickColor

    if environment._VERSION ~= "Luau"
        and environment.version() == environment.Version()
        and environment.Version():find("0.") then
        tamper_failure()
    end

    if environment.elapsedTime == environment.ElapsedTime
        or brick_color.Random == brick_color.random
        or environment.workspace ~= environment.Workspace
        or environment.gcinfo == environment.collectgarbage then
        tamper_failure()
    end

    local success = environment.pcall(function()
        local first_folder = environment.Instance.new("Folder")
        local second_folder = environment.Instance.new("Folder")
        local attribute_folder = environment.Instance.new("Folder")

        local first_handle = environment.InstanceHandle.new(first_folder)
        local matching_handle = environment.InstanceHandle.new(first_folder)
        local different_handle = environment.InstanceHandle.new(second_folder)

        if environment.typeof(first_handle) ~= "InstanceHandle" then
            tamper_failure()
        end
        if first_handle:Get() ~= first_folder then
            tamper_failure()
        end
        if first_handle ~= matching_handle or first_handle == different_handle then
            tamper_failure()
        end

        attribute_folder:SetAttribute("x", first_handle)
        if attribute_folder:GetAttribute("x") ~= first_handle then
            tamper_failure()
        end

        attribute_folder:Destroy()
        first_folder:Destroy()
        second_folder:Destroy()
    end)

    if tamper_detected or not success then
        tamper_failure()
    end

    material_service:SetBaseMaterialOverride(environment.Enum.Material.SmoothPlastic, "g2s")
    local font = environment.Enum.Font.TitilliumWeb
    material_service:SetBaseMaterialOverride(environment.Enum.Material.SmoothPlastic, "g1xzxc")

    if material_service:GetBaseMaterialOverride(environment.Enum.Material.SmoothPlastic) ~= "g1xzxc" then
        tamper_failure()
    end
    if material_service:GetBaseMaterialOverride(environment.Enum.Material.SmoothPlastic) == "g1xzasda" then
        tamper_failure()
    end
    material_service:SetBaseMaterialOverride(environment.Enum.Material.SmoothPlastic, "")

    local first_measurement = text_service:GetTextSize("hi", 67, font, environment.Vector2.new(1, 10000)).X
    if first_measurement ~= 24 then
        error("runtime error-1301", 0)
    end

    local second_measurement = text_service:GetTextSize("hi from xayd fuck u", 34, font, environment.Vector2.new(19, 1067)).Y
    if second_measurement ~= 442 then
        error("runtime error-1301", 0)
    end

    environment_token = native_token
end

verify_roblox_environment()

if environment_token ~= 13907906 then
    error("runtime error-1501", 0)
end
environment_token = nil
