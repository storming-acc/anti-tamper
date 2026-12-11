-- ts file was created by opseckid
-- 15.1 luraph antitamper ( not 1 x 1 similiar )
local AntiTamper = {}
local SCHEMA = 1511
local MAX_ROWS = 128
local MAX_DEPTH = 8
local MAX_NODES = 4096
local PROFILES = {
    [1] = {
        sample = 1,
        version = "15.1",
        position = { 0, 0, 0, 0 },
        size = { 0, 252, 0, 232 },
        controlPoints = { { { 0, 4, 0.25, -1 }, { 0, -5, -0.125, 6 }, { 0, 0, 0, 0 } }, { { 0.125, -5, 0.5, 7 }, { 0, 0, 0, 0 }, { 0, 2, 0.125, -6 } }, { { 0, 0, 0, 4 }, { 0, -8, 0, -1 }, { 0, 0, 0, 0 } }, { { 0.5, 0, 0.25, -3 }, { -0.125, -6, 0, 5 }, { 0, -5, 0, 4 } }, { { 0, -10, 0.375, -4 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } }, { { 0, 6, 0.375, 4 }, { -0.125, -3, -0.0625, -6 }, { 0, -2, -0.0625, 3 } } },
        queries = { {
                method = "GetLength",
            }, {
                method = "GetPositionOnCurve",
                t = 0.0714285746216774,
            }, {
                method = "GetPositionOnCurve",
                t = 0.6000000238418579,
            }, {
                method = "GetPositionOnCurve",
                t = 0.5454545617103577,
            }, {
                method = "GetPositionOnCurve",
                t = 0.20000000298023224,
            }, {
                method = "GetTangentOnCurve",
                t = 0.75,
            }, {
                method = "GetTangentOnCurve",
                t = 0.6363636255264282,
            }, {
                method = "GetPositionOnCurveArcLength",
                t = 0.4000000059604645,
            }, {
                method = "GetPositionOnCurveArcLength",
                t = 0.375,
            }, {
                method = "GetTangentOnCurveArcLength",
                t = 0.6363636255264282,
            }, {
                method = "GetTangentOnCurveArcLength",
                t = 0.6875,
            }, {
                method = "GetTangentOnCurveArcLength",
                t = 0.8999999761581421,
            } },
        taskDelay = 960,
        signal = "Changed",
        folderName = "819209440",
        digest = "8854f9bd4cb783c458862944d1d2f0a91313931744d5cdf492d605b98e5c38d5",
    },
}

local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function runtime()
    return { Instance = Instance, UDim2 = UDim2, Path2DControlPoint = Path2DControlPoint,
        task = task, typeof = typeof, game = game, workspace = workspace }
end

local function serialise(value, engine, depth, budget)
    budget.count += 1
    assert(depth <= MAX_DEPTH and budget.count <= MAX_NODES, "result exceeds serialisation limits")
    local kind = engine.typeof(value)
    if kind == "nil" then return { kind = "nil" } end
    if kind == "number" then
        assert(finite(value), "non-finite engine result")
        return { kind = kind, value = value }
    end
    if kind == "boolean" or kind == "string" then
        assert(kind ~= "string" or #value <= 512, "oversized string result")
        return { kind = kind, value = value }
    end
    if kind == "UDim2" then
        local parts = { value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset }
        for _, part in ipairs(parts) do assert(finite(part), "invalid UDim2 result") end
        return { kind = kind, parts = parts }
    end
    if kind == "Vector2" then
        assert(finite(value.X) and finite(value.Y), "invalid Vector2 result")
        return { kind = kind, parts = { value.X, value.Y } }
    end
    assert(kind == "table" and getmetatable(value) == nil, "unsupported engine result type")
    local output = { kind = "table", entries = {} }
    for key, child in pairs(value) do
        assert(type(key) == "string" and #key <= 80, "invalid result key")
        output.entries[key] = serialise(child, engine, depth + 1, budget)
    end
    return output
end

local function failure(status, message)
    return { ok = false, status = status, message = message }
end

function AntiTamper.profiles()
    local output = {}
    for _, sample in ipairs({ 1 }) do
        local profile = PROFILES[sample]
        table.insert(output, { sample = sample, digest = profile.digest,
            controlPoints = #profile.controlPoints, queries = #profile.queries,
            version = "15.1", originalPredicatesRecovered = false })
    end
    return output
end

function AntiTamper.capture(sample, options, engine)
    if sample == nil then sample = 1 end
    if options == nil then options = {} end
    if type(sample) ~= "number" or not PROFILES[sample] then return failure("invalid-profile", "available profile: 1") end
    if type(options) ~= "table" or options.scheduler ~= nil and type(options.scheduler) ~= "boolean" then
        return failure("invalid-options", "scheduler must be a boolean")
    end
    if engine == nil then engine = runtime() end
    if type(engine) ~= "table" or type(engine.typeof) ~= "function" then return failure("invalid-runtime", "typeof is required") end
    local profile = PROFILES[sample]
    local report = { schema = SCHEMA, sample = sample, digest = profile.digest,
        scheduler = options.scheduler ~= false, ok = false, status = "baseline-required", usable = true,
        measurements = {}, diagnostics = {}, cleanupErrors = 0, reconstruction = true,
        version = "15.1", originalPredicatesRecovered = false, originalEquivalent = false }
    local objects, threads, connections = {}, {}, {}
    local function diagnostic(id, message)
        table.insert(report.diagnostics, { id = id, message = string.sub(tostring(message), 1, 512) })
    end
    local function record(id, callback)
        assert(#report.measurements < MAX_ROWS, "too many measurements")
        local success, value = pcall(function()
            return serialise(callback(), engine, 0, { count = 0 })
        end)
        local row = { id = id, success = success }
        if success then row.value = value else report.usable = false; diagnostic(id, value) end
        table.insert(report.measurements, row)
        return success
    end
    local function create(class)
        local object = engine.Instance.new(class)
        table.insert(objects, object)
        return object
    end
    local function makeUDim(parts)
        return engine.UDim2.new(parts[1], parts[2], parts[3], parts[4])
    end
    local function expectRejection(id, callback)
        local accepted, message = pcall(callback)
        if not accepted then diagnostic(id, message) end
        return accepted
    end
    local function signalProbe(object, label)
        return record("signal." .. label, function()
            local signal = object[profile.signal]
            local calls, returned = 0, false
            local connection = signal:Connect(function() calls += 1 end)
            table.insert(connections, connection)
            connection:Disconnect()
            local thread = coroutine.create(function()
                signal:Wait()
                returned = true
            end)
            table.insert(threads, thread)
            local resumed, message = coroutine.resume(thread)
            assert(resumed, message)
            local before = coroutine.status(thread)
            if before ~= "dead" then
                assert(type(engine.task) == "table" and type(engine.task.cancel) == "function", "task.cancel is unavailable")
                engine.task.cancel(thread)
            end
            assert(coroutine.status(thread) == "dead", "signal waiter survived task.cancel")
            return { callbackCalls = calls, waitReturned = returned, waitState = before }
        end)
    end
    record("lifecycle.destroy", function()
        local loose = create("Folder")
        local gui, frame, curve = create("ScreenGui"), create("Frame"), create("Path2D")
        frame.Parent = gui
        curve.Parent = frame
        gui:Destroy()
        loose:Destroy()
        return { frameDetached = frame.Parent == nil, curveDetached = curve.Parent == nil }
    end)
    if report.scheduler then
        record("scheduler.cancel", function()
            local taskApi = engine.task
            assert(type(taskApi) == "table" and type(taskApi.cancel) == "function", "task.cancel is unavailable")
            local function remember(thread)
                table.insert(threads, thread)
                return thread
            end
            local resumed = false
            local first = remember(taskApi.spawn(function() taskApi.wait(0); resumed = true end))
            local second = remember(taskApi.spawn(function() end))
            local deferred = remember(taskApi.defer(function() resumed = true end))
            local delayed = remember(taskApi.delay(profile.taskDelay, function() resumed = true end))
            local firstBefore, secondBefore = coroutine.status(first), coroutine.status(second)
            for _, thread in ipairs(threads) do
                if coroutine.status(thread) ~= "dead" then taskApi.cancel(thread) end
                assert(coroutine.status(thread) == "dead", "task cancellation did not stop the thread")
            end
            return { resumedAfterCancel = resumed, first = coroutine.status(first), second = coroutine.status(second),
                deferred = coroutine.status(deferred), delayed = coroutine.status(delayed),
                firstBeforeCancel = firstBefore, secondBeforeCancel = secondBefore }
        end)
    end
    local gui, curve
    local geometryReady = record("curve.setup", function()
        gui = create("ScreenGui")
        local frame = create("Frame")
        frame.Position = makeUDim(profile.position)
        frame.Size = makeUDim(profile.size)
        frame.Parent = gui
        curve = create("Path2D")
        curve.Parent = frame
        local points = {}
        for index, point in ipairs(profile.controlPoints) do
            points[index] = engine.Path2DControlPoint.new(makeUDim(point[1]), makeUDim(point[2]), makeUDim(point[3]))
        end
        curve:SetControlPoints(points)
        return { points = #points }
    end)
    if geometryReady then
        for index, query in ipairs(profile.queries) do
            record("curve." .. tostring(index) .. "." .. query.method, function()
                local value
                if query.t == nil then value = curve[query.method](curve)
                else value = curve[query.method](curve, query.t) end
                local expected = query.method == "GetLength" and "number"
                    or string.find(query.method, "Position", 1, true) and "UDim2" or "Vector2"
                assert(engine.typeof(value) == expected, "wrong Path2D result type")
                return value
            end)
        end
    end
    if gui then record("curve.destroy", function() gui:Destroy(); return true end) end
    signalProbe(engine.game, "game")
    signalProbe(engine.workspace, "workspace")
    local parent, child, accepted
    record("folder.create", function() parent = create("Folder"); return true end)
    signalProbe(parent, "folder")
    record("folder.destroy", function()
        local empty = #parent:GetChildren() == 0
        parent:Destroy()
        return empty
    end)
    record("folder.child", function()
        child = create("Folder")
        accepted = expectRejection("folder.reparent", function() child.Parent = parent end)
        return accepted
    end)
    signalProbe(child, "child")
    record("folder.wait", function()
        child.Name = profile.folderName
        local found = parent:WaitForChild(profile.folderName, 0)
        local result = { acceptedParenting = accepted, foundChild = found == child,
            foundNothing = found == nil, parentIsNil = child.Parent == nil }
        parent:Destroy()
        child:Destroy()
        return result
    end)
    for _, name in ipairs({ "HttpService", "RunService" }) do
        local service
        record("service." .. name, function() service = engine.game:GetService(name); return true end)
        signalProbe(service, name)
    end
    for index = #threads, 1, -1 do
        local success, message = pcall(function()
            if coroutine.status(threads[index]) ~= "dead" then engine.task.cancel(threads[index]) end
            assert(coroutine.status(threads[index]) == "dead", "thread survived task.cancel")
        end)
        if not success then
            report.cleanupErrors += 1
            diagnostic("cleanup.thread", message)
            local closed, closeError = pcall(coroutine.close, threads[index])
            if not closed then diagnostic("cleanup.thread.close", closeError) end
        end
    end
    for index = #connections, 1, -1 do
        local success, message = pcall(function() connections[index]:Disconnect() end)
        if not success then report.cleanupErrors += 1; diagnostic("cleanup.connection", message) end
    end
    for index = #objects, 1, -1 do
        local success, message = pcall(function() objects[index]:Destroy() end)
        if not success then report.cleanupErrors += 1; diagnostic("cleanup.instance", message) end
    end
    if report.cleanupErrors > 0 then report.usable = false end
    if not report.usable then report.status = "probe-error" end
    return report
end

local function validTree(root)
    local seen, pending, count = {}, { { root, 0 } }, 0
    while #pending > 0 do
        local item = table.remove(pending)
        local value, depth = item[1], item[2]
        count += 1
        if count > MAX_NODES or depth > MAX_DEPTH then return false end
        local kind = type(value)
        if kind == "number" then if not finite(value) then return false end
        elseif kind == "string" then if #value > 512 then return false end
        elseif kind == "table" then
            if seen[value] or getmetatable(value) ~= nil then return false end
            seen[value] = true
            for key, child in pairs(value) do
                if type(key) == "string" then if #key > 80 then return false end
                elseif not finite(key) or key % 1 ~= 0 then return false end
                if count + #pending >= MAX_NODES then return false end
                table.insert(pending, { child, depth + 1 })
            end
        elseif kind ~= "boolean" then return false end
    end
    return true
end

local function validSnapshot(snapshot)
    if not validTree(snapshot) or type(snapshot) ~= "table" or snapshot.schema ~= SCHEMA
        or snapshot.usable ~= true or snapshot.cleanupErrors ~= 0 or type(snapshot.scheduler) ~= "boolean"
        or type(snapshot.sample) ~= "number" or not PROFILES[snapshot.sample]
        or snapshot.digest ~= PROFILES[snapshot.sample].digest or type(snapshot.measurements) ~= "table" then return false end
    local profile = PROFILES[snapshot.sample]
    local expected = { "lifecycle.destroy" }
    if snapshot.scheduler then table.insert(expected, "scheduler.cancel") end
    table.insert(expected, "curve.setup")
    for index, query in ipairs(profile.queries) do table.insert(expected, "curve." .. tostring(index) .. "." .. query.method) end
    table.insert(expected, "curve.destroy")
    for _, id in ipairs({ "signal.game", "signal.workspace", "folder.create", "signal.folder", "folder.destroy",
        "folder.child", "signal.child", "folder.wait", "service.HttpService", "signal.HttpService",
        "service.RunService", "signal.RunService" }) do table.insert(expected, id) end
    if #snapshot.measurements ~= #expected then return false end
    for index, id in ipairs(expected) do
        local row = snapshot.measurements[index]
        if type(row) ~= "table" or row.id ~= id or row.success ~= true or type(row.value) ~= "table" then return false end
    end
    return true
end

function AntiTamper.compare(reference, observed, tolerance)
    if tolerance == nil then tolerance = { absolute = 0, relative = 0 } end
    if type(tolerance) ~= "table" then return failure("invalid-tolerance", "expected a tolerance table") end
    local absolute, relative = tolerance.absolute, tolerance.relative
    if absolute == nil then absolute = 0 end
    if relative == nil then relative = 0 end
    if not finite(absolute) or not finite(relative) or absolute < 0 or relative < 0 or absolute > 1 or relative > 1 then
        return failure("invalid-tolerance", "tolerances must be finite numbers between 0 and 1")
    end
    if not validSnapshot(reference) then return failure("invalid-reference", "reference is not a complete usable capture") end
    if not validSnapshot(observed) then return failure("invalid-observation", "observation is not a complete usable capture") end
    if reference.sample ~= observed.sample or reference.digest ~= observed.digest or reference.scheduler ~= observed.scheduler then
        return failure("incompatible-captures", "profile and scheduler settings must match")
    end
    local differences = {}
    local function compare(left, right, location)
        if #differences >= 64 then return end
        if type(left) ~= type(right) then table.insert(differences, location); return end
        if type(left) == "number" then
            if math.abs(left - right) > absolute + relative * math.max(math.abs(left), math.abs(right)) then
                table.insert(differences, location)
            end
        elseif type(left) == "table" then
            for key, child in pairs(left) do compare(child, right[key], location .. "." .. tostring(key)) end
            for key in pairs(right) do
                if left[key] == nil and #differences < 64 then table.insert(differences, location .. "." .. tostring(key)) end
            end
        elseif left ~= right then table.insert(differences, location) end
    end
    compare(reference.measurements, observed.measurements, "measurements")
    return { ok = #differences == 0, status = #differences == 0 and "reference-match" or "reference-mismatch",
        differences = differences, reconstruction = true, version = "15.1", originalEquivalent = false }
end

function AntiTamper.verify(reference, sample, options, engine, tolerance)
    local observation = AntiTamper.capture(sample, options, engine)
    if reference == nil then return { ok = false, status = observation.status, observation = observation } end
    local result = AntiTamper.compare(reference, observation, tolerance)
    result.observation = observation
    return result
end

return table.freeze(AntiTamper)
