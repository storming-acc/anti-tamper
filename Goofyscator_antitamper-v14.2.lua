local standard_library_pending = true
local environment_integrity_marker

local function check_standard_library(environment)
    environment = environment or getfenv()
    local fail = environment.error
    if not standard_library_pending then
        fail("runtime error-1501", 0)
    end
    standard_library_pending = false
    local native_type = environment.type
    local protected_call = environment.pcall
    local raw_equal = environment.rawequal
    local raw_get = environment.rawget
    local get_metatable = environment.getmetatable
    local native_functions = {
        native_type,
        environment.xpcall,
        environment.tostring,
        environment.select,
        environment.tonumber,
        raw_get,
        environment.math.floor,
        get_metatable,
        raw_equal,
        fail,
        protected_call
    }
    local debug_library = environment.debug
    local debug_info = debug_library and debug_library.info
    local debug_getinfo = debug_library and debug_library.getinfo
    for index = 1, #native_functions do
        local native_function = native_functions[index]
        if native_type(native_function) ~= "function" then
            fail("runtime error-1501", 0)
        end
        if debug_info then
            local success, source = protected_call(debug_info, native_function, "s")
            if not success or source ~= "[C]" then
                fail("runtime error-1501", 0)
            end
        elseif debug_getinfo then
            local success, information = protected_call(debug_getinfo, native_function, "S")
            if not success or native_type(information) ~= "table" or information.what ~= "C" then
                fail("runtime error-1501", 0)
            end
        end
    end
    local first_object = {}
    local second_object = {}
    local test_table = environment.setmetatable({[first_object] = second_object}, {
        __index = function()
            return first_object
        end
    })
    if native_type(first_object) ~= "table"
        or native_type(false) ~= "boolean"
        or native_type(0) ~= "number"
        or not raw_equal(first_object, first_object)
        or raw_equal(first_object, second_object)
        or raw_get(test_table, first_object) ~= second_object
        or raw_get(test_table, 1) ~= nil
        or test_table[1] ~= first_object
        or native_type(get_metatable(test_table)) ~= "table"
        or environment.tonumber(" -23 ") ~= -23
        or environment.tonumber("not-a-number") ~= nil
        or environment.math.floor(-1.25) ~= -2
        or environment.select("#", nil, false, nil) ~= 3 then
        fail("runtime error-1501", 0)
    end
    local success, first_result, second_result = protected_call(function()
        return first_object, nil
    end)
    if not success or not raw_equal(first_result, first_object) or second_result ~= nil then
        fail("runtime error-1501", 0)
    end
    success, first_result = protected_call(function()
        fail(first_object, 0)
    end)
    if success or not raw_equal(first_result, first_object) then
        fail("runtime error-1501", 0)
    end
    local freeze_table = environment.table.freeze
    local is_frozen = environment.table.isfrozen
    if freeze_table ~= nil or is_frozen ~= nil then
        if native_type(freeze_table) ~= "function" or native_type(is_frozen) ~= "function" then
            fail("runtime error-1501", 0)
        end
        local frozen_table = {1}
        if freeze_table(frozen_table) ~= frozen_table or not is_frozen(frozen_table) then
            fail("runtime error-1501", 0)
        end
        success = protected_call(function()
            frozen_table[1] = 2
        end)
        if success or frozen_table[1] ~= 1 then
            fail("runtime error-1501", 0)
        end
    end
    return 3775827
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

local function make_tracked_constructor(environment, objects)
    local function track_object(object)
        objects[#objects + 1] = object
        return object
    end
    local function create_object(class_name, parent)
        local object = track_object(environment.Instance.new(class_name))
        object.Parent = parent
        return object
    end
    return create_object, track_object
end

local function destroy_tracked_objects(environment, objects)
    local success = true
    for index = #objects, 1, -1 do
        local destroyed = environment.pcall(function()
            objects[index]:Destroy()
        end)
        if not destroyed then
            success = false
        end
    end
    return success
end

local function check_terrain_region(environment)
    local objects = {}
    local create_object, track_object = make_tracked_constructor(environment, objects)
    local probe_success = environment.pcall(function()
        local region = create_object("TerrainRegion")
        environment.assert(environment.typeof(region) == "Instance")
        environment.assert(region.ClassName == "TerrainRegion")
        environment.assert(region:IsA("TerrainRegion") == true)
        environment.assert(region:IsA("Instance") == true)
        local terrain = environment.workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            local copied_region = track_object(terrain:CopyRegion(environment.Region3int16.new(
                environment.Vector3int16.new(0, 0, 0),
                environment.Vector3int16.new(1, 1, 1)
            )))
            environment.assert(environment.typeof(copied_region) == "Instance")
            environment.assert(copied_region.ClassName == "TerrainRegion")
            environment.assert(copied_region:IsA("TerrainRegion") == true)
            local size = copied_region.SizeInCells
            environment.assert(environment.typeof(size) == "Vector3")
            environment.assert(environment.type(size.X) == "number")
            environment.assert(environment.type(size.Y) == "number")
            environment.assert(environment.type(size.Z) == "number")
        end
        local part = create_object("Part")
        environment.assert(environment.typeof(part.Position) == "Vector3")
    end)
    local cleanup_success = destroy_tracked_objects(environment, objects)
    return probe_success, cleanup_success
end

local function check_collection_query(environment)
    local objects = {}
    local create_object, track_object = make_tracked_constructor(environment, objects)
    local probe_success = environment.pcall(function()
        local collection_service = environment.game:GetService("CollectionService")
        local model = create_object("Model")
        local first_part = create_object("Part", model)
        local second_part = create_object("Part", model)
        first_part.Name = "A"
        second_part.Name = "B"
        first_part:SetAttribute("X", true)
        local collection = track_object(collection_service:CreateCollection("Part#A", model))
        environment.task.wait()
        if collection.Root ~= model then
            environment.error("", 0)
        end
        if collection.Query ~= "Part#A" then
            environment.error("", 0)
        end
        if collection:GetCount() ~= 1 then
            environment.error("", 0)
        end
        if not environment.table.find(collection_service:GetCollections(first_part), collection) then
            environment.error("", 0)
        end
        if environment.table.find(collection_service:GetCollections(second_part), collection) then
            environment.error("", 0)
        end
        local count = 0
        local visited_object
        collection:ForEach(function(object)
            count += 1
            visited_object = object
        end)
        if count ~= 1 or visited_object ~= first_part then
            environment.error("", 0)
        end
        first_part.Name = "B"
        second_part.Name = "A"
        environment.task.wait()
        if collection:GetCount() ~= 1 then
            environment.error("", 0)
        end
        if environment.table.find(collection_service:GetCollections(first_part), collection) then
            environment.error("", 0)
        end
        if not environment.table.find(collection_service:GetCollections(second_part), collection) then
            environment.error("", 0)
        end
    end)
    local cleanup_success = destroy_tracked_objects(environment, objects)
    return probe_success, cleanup_success
end

local function check_roblox_environment(environment)
    environment = environment or getfenv()
    local integrity_marker = check_standard_library(environment)
    local proxy = make_environment_proxy(environment)
    proxy.task.defer(proxy.coroutine.yield)
    local terrain_success, terrain_cleanup = check_terrain_region(proxy)
    if terrain_success ~= true or terrain_cleanup ~= true then
        error("runtime error-1010", 0)
    end
    local collection_success, collection_cleanup = check_collection_query(proxy)
    if collection_success ~= true or collection_cleanup ~= true then
        error("runtime error-1010", 0)
    end
    environment_integrity_marker = integrity_marker
    return integrity_marker
end

local function get_environment_integrity_marker()
    return environment_integrity_marker
end

return {
    check_standard_library = check_standard_library,
    make_environment_proxy = make_environment_proxy,
    check_terrain_region = check_terrain_region,
    check_collection_query = check_collection_query,
    check_roblox_environment = check_roblox_environment,
    get_environment_integrity_marker = get_environment_integrity_marker
}
