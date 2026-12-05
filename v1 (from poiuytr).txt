local function anti_tamper()
    local function expect(value)
        if not value then
            error("invariant", 0)
        end
    end

    local function run()
        expect(type(pcall) == "function")
        expect(type(xpcall) == "function")
        expect(type(coroutine) == "table")
        expect(type(coroutine.create) == "function")
        expect(type(coroutine.resume) == "function")
        expect(type(coroutine.status) == "function")

        local pcall_ok, pcall_error = pcall(function()
            error("probe", 0)
        end)
        expect(pcall_ok == false)
        expect(pcall_error == "probe")

        local xpcall_ok, xpcall_error = xpcall(function()
            error("probe", 0)
        end, function(value)
            return tostring(value)
        end)
        expect(xpcall_ok == false)
        expect(tostring(xpcall_error):find("probe", 1, true) ~= nil)

        local thread = coroutine.create(function()
            coroutine.yield("yielded")
            return "finished"
        end)
        local resume_ok, yielded = coroutine.resume(thread)
        expect(resume_ok == true and yielded == "yielded")
        expect(coroutine.status(thread) == "suspended")
        local finish_ok, finished = coroutine.resume(thread)
        expect(finish_ok == true and finished == "finished")
        expect(coroutine.status(thread) == "dead")

        expect(type(getfenv) == "function")
        expect(type(setfenv) == "function")
        expect(type(getgenv) == "function")
        local env_a = getfenv(0)
        local env_b = getfenv(0)
        local shared_a = getgenv()
        local shared_b = getgenv()
        expect(type(env_a) == "table" and env_a == env_b)
        expect(type(shared_a) == "table" and shared_a == shared_b)
        local environment_probe = function()
            return true
        end
        local environment = getfenv(environment_probe)
        expect(type(environment) == "table")
        expect(setfenv(environment_probe, environment) == environment_probe)
        expect(getfenv(environment_probe) == environment)
        expect(type(newproxy) == "function")
        local proxy = newproxy(true)
        expect(typeof(proxy) == "userdata")
        expect(type(getmetatable(proxy)) == "table")

        expect(type(typeof) == "function")
        expect(type(game) == "userdata" or type(game) == "table")
        expect(typeof(game) == "Instance")
        expect(typeof(workspace) == "Instance")
        expect(typeof({}) == "table")
        expect(typeof(1) == "number")
        expect(typeof("x") == "string")
        expect(typeof(true) == "boolean")
        expect(typeof(function() end) == "function")

        expect(type(iscclosure) == "function")
        expect(type(islclosure) == "function")
        expect(iscclosure(pcall) == true)
        expect(islclosure(function() end) == true)
        expect(iscclosure(function() end) == false)
        expect(islclosure(pcall) == false)

        expect(type(getrawmetatable) == "function")
        expect(type(isreadonly) == "function")
        local raw_meta = getrawmetatable(game)
        expect(type(raw_meta) == "table")
        expect(type(isreadonly(raw_meta)) == "boolean")

        expect(type(buffer) == "table")
        expect(type(buffer.create) == "function")
        expect(type(buffer.writeu32) == "function")
        expect(type(buffer.readu32) == "function")
        expect(type(buffer.writef32) == "function")
        expect(type(buffer.readf32) == "function")
        local data = buffer.create(8)
        buffer.writeu32(data, 0, 305419896)
        expect(buffer.readu32(data, 0) == 305419896)
        buffer.writef32(data, 4, 1.25)
        expect(math.abs(buffer.readf32(data, 4) - 1.25) <= 0.0001)

        expect(type(Instance) == "table")
        expect(type(Instance.new) == "function")
        local original = Instance.new("Folder")
        original.Name = "AT_DIAG"
        local clone = original:Clone()
        expect(typeof(original) == "Instance")
        expect(typeof(clone) == "Instance")
        expect(original ~= clone)
        expect(clone.ClassName == "Folder")
        expect(clone.Name == "AT_DIAG")
        local children = original:GetChildren()
        expect(type(children) == "table")
        original:Destroy()
        clone:Destroy()

        expect(type(game.GetService) == "function")
        local run_service = game:GetService("RunService")
        expect(typeof(run_service) == "Instance")
        expect(type(run_service.IsServer) == "function")
        expect(type(run_service.IsClient) == "function")
        expect(type(run_service.IsStudio) == "function")
        expect(type(run_service:IsServer()) == "boolean")
        expect(type(run_service:IsClient()) == "boolean")
        expect(type(run_service:IsStudio()) == "boolean")
        expect(type(run_service.Heartbeat) == "userdata" or type(run_service.Heartbeat) == "table")
        local heartbeat_fired = false
        local connection = run_service.Heartbeat:Connect(function()
            heartbeat_fired = true
        end)
        expect(connection.Connected == true)
        task.wait(0)
        expect(heartbeat_fired == true)
        connection:Disconnect()
        expect(connection.Connected == false)

        expect(type(task) == "table")
        expect(type(task.wait) == "function")
        expect(type(task.spawn) == "function")
        expect(type(task.defer) == "function")
        expect(type(task.delay) == "function")
        expect(type(task.cancel) == "function")
        local spawned = false
        local deferred = false
        local delayed = false
        task.spawn(function()
            spawned = true
        end)
        task.defer(function()
            deferred = true
        end)
        local delayed_thread = task.delay(0, function()
            delayed = true
        end)
        local elapsed = task.wait(0)
        expect(type(elapsed) == "number")
        expect(spawned == true)
        expect(deferred == true)
        expect(delayed == true)
        local cancelled_thread = task.delay(5, function() end)
        task.cancel(cancelled_thread)
        if delayed_thread then
            expect(type(delayed_thread) == "thread" or typeof(delayed_thread) == "thread")
        end

        expect(type(Random) == "table")
        expect(type(Random.new) == "function")
        local random = Random.new(12345)
        expect(typeof(random) == "Random")
        local integer = random:NextInteger(1, 7)
        expect(integer >= 1 and integer <= 7 and integer % 1 == 0)
        local number = random:NextNumber(0, 1)
        expect(number >= 0 and number <= 1)
        expect(typeof(random:NextUnitVector()) == "Vector3")

        expect(typeof(CFrame.new()) == "CFrame")
        expect(typeof(CFrame.Angles(0, 0, 0)) == "CFrame")
        expect(typeof(Vector3.new(1, 2, 3)) == "Vector3")
        expect(typeof(Vector2.new(1, 2)) == "Vector2")
        expect(typeof(UDim2.new(0, 1, 0, 1)) == "UDim2")
        expect(typeof(Color3.new(1, 0, 0)) == "Color3")
        expect(typeof(BrickColor.new("Really red")) == "BrickColor")
        expect(typeof(NumberRange.new(0, 1)) == "NumberRange")
        expect(typeof(RaycastParams.new()) == "RaycastParams")
        expect(typeof(DateTime.now()) == "DateTime")
        expect(type(DateTime.now().UnixTimestampMillis) == "number")
        expect(typeof(Enum.RaycastFilterType.Include) == "EnumItem")

        local frame = CFrame.new(1, 2, 3)
        local components = { frame:GetComponents() }
        expect(#components == 12)
        expect(typeof(frame:PointToWorldSpace(Vector3.new(1, 0, 0))) == "Vector3")
        expect(type(Vector3.new(3, 4, 0).Magnitude) == "number")

        local http = game:GetService("HttpService")
        local encoded = http:JSONEncode({ value = 17, enabled = true })
        local decoded = http:JSONDecode(encoded)
        expect(decoded.value == 17 and decoded.enabled == true)

        expect(type(os.clock()) == "number")
        expect(type(workspace:GetChildren()) == "table")
    end

    local ok = pcall(run)
    return ok and "pass" or "dtc"
end

local result = anti_tamper()
print(result)
return result
