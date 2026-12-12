do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local handlerCalls = 0
        local probeOk = xpcall(function()
            error("probe", 0)
        end, function(message)
            handlerCalls = handlerCalls + (1)
            return tostring(message)
        end)
        expect(probeOk == false and handlerCalls == 1, "error/xpcall probe mismatch")
        expect(select(1, pcall(error)) == false, "pcall(error) did not fail")
        local yields = 0
        local probeThread = coroutine.create(function()
            yields = yields + (1)
            coroutine.yield()
            yields = yields + (10)
        end)
        coroutine.resume(probeThread)
        expect(yields == 1 and coroutine.status(probeThread) == "suspended", "coroutine suspend mismatch")
        coroutine.resume(probeThread)
        expect(yields == 11 and coroutine.status(probeThread) == "dead", "coroutine resume mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local DIAGNOSTIC = false
    local _warn = warn
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function runSemanticChallenge(diagnostic)
        local owned = {}
        local stats = { rounds = 0, checks = 0, cleaned = true }
        local function requireFact(condition, label)
            stats.checks = stats.checks + 1
            if not condition then
                if diagnostic then error(label, 0) else error("", 0) end
            end
        end
        local function own(object)
            if object ~= nil then owned[#owned + 1] = object end
            return object
        end
        local function create(className, name, parent)
            local object = own(_testOwn(Instance.new(className)))
            object.Name = name
            if parent ~= nil then object.Parent = parent end
            return object
        end
        local function frameEqual(actual, expected, label)
            requireFact(typeof(actual) == "CFrame", label .. " type")
            requireFact((actual.Position - expected.Position).Magnitude < 0.003, label .. " position")
            requireFact((actual.RightVector - expected.RightVector).Magnitude < 0.003, label .. " right")
            requireFact((actual.UpVector - expected.UpVector).Magnitude < 0.003, label .. " up")
            requireFact((actual.LookVector - expected.LookVector).Magnitude < 0.003, label .. " look")
        end
        local completed, failure = pcall(function()
            local rng = Random.new()
            local nonce = rng:NextInteger(1000, 900000)
            local suffix = tostring(nonce)
            local names = { group = "g" .. suffix, a = "a" .. suffix, b = "b" .. suffix,
                aa = "u" .. suffix, ab = "v" .. suffix, skipped = "s" .. suffix }
            local external = create("Folder", "e" .. suffix)
            local root = create("Model", "m" .. suffix)
            root:SetAttribute("nonce", nonce)
            root:SetAttribute("state", nonce % 97)
            local group = create("Folder", names.group, root)
            local a = create("Part", names.a, group)
            local b = create("Part", names.b, group)
            for _, part in ipairs({ a, b }) do
                part.Anchored = true
                part.Transparency = 1
                part.CanCollide = false
                part.CanTouch = false
                part.CastShadow = false
                part.PivotOffset = CFrame.new()
            end
            local initial = CFrame.new(rng:NextInteger(-20, 20), rng:NextInteger(-20, 20), rng:NextInteger(-20, 20))
                * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0)
            local relative = CFrame.new(rng:NextInteger(4, 9), rng:NextInteger(-3, 3), rng:NextInteger(4, 9))
                * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0)
            a.CFrame = initial
            b.CFrame = initial * relative
            local aa = create("Attachment", names.aa, a)
            local ab = create("Attachment", names.ab, b)
            aa.CFrame = CFrame.new(0.5, 0.25, -0.75)
            ab.CFrame = CFrame.new(-0.25, 0.5, 0.75)
            local skipped = create("Folder", names.skipped, root)
            skipped.Archivable = false
            local links = {}
            for i = 1, 9 do links[i] = create("ObjectValue", "l" .. i .. "_" .. suffix, root) end
            local current = { root = root, group = group, a = a, b = b, aa = aa, ab = ab, links = links,
                primary = a, state = nonce % 97 }
            current.edges = { a, a, b, external, links[6], links[5], root, skipped, external }
            root.PrimaryPart = a
            for i = 1, 9 do links[i].Value = current.edges[i] end
            frameEqual(a.CFrame, initial, "initial A")
            frameEqual(b.CFrame, initial * relative, "initial B")
            local function resolve(cloned)
                local view = { root = cloned, links = {} }
                view.group = cloned:FindFirstChild(names.group)
                requireFact(view.group ~= nil, "clone group missing")
                view.a = view.group:FindFirstChild(names.a)
                view.b = view.group:FindFirstChild(names.b)
                requireFact(view.a ~= nil and view.b ~= nil and view.a ~= view.b, "clone part identity")
                view.aa = view.a:FindFirstChild(names.aa)
                view.ab = view.b:FindFirstChild(names.ab)
                requireFact(view.aa ~= nil and view.ab ~= nil, "clone attachments missing")
                for i = 1, 9 do
                    view.links[i] = cloned:FindFirstChild("l" .. i .. "_" .. suffix)
                    requireFact(view.links[i] ~= nil, "clone link missing " .. i)
                end
                return view
            end
            local function checkGraph(view)
                requireFact(view.root:GetAttribute("nonce") == nonce, "nonce snapshot changed")
                requireFact(view.root:GetAttribute("state") == view.state, "state snapshot changed")
                requireFact(view.root.PrimaryPart == view.primary, "PrimaryPart remap changed")
                for i = 1, 9 do
                    requireFact(view.links[i].Value == view.edges[i], "reference edge " .. i)
                end
            end
            for generation = 1, 4 do
                stats.generation = generation
                checkGraph(current)
                local oldA, oldB = current.a.CFrame, current.b.CFrame
                local oldLocalA, oldLocalB = current.aa.CFrame, current.ab.CFrame
                local sourcePrimary = current.primary.CFrame
                local clone = own(_testOwn(current.root:Clone()))
                requireFact(clone ~= nil and clone ~= current.root, "clone identity")
                local nextView = resolve(clone)
                requireFact(clone:FindFirstChild(names.skipped) == nil, "non-archivable child copied")
                local remap = { [current.root] = clone, [current.group] = nextView.group,
                    [current.a] = nextView.a, [current.b] = nextView.b,
                    [current.aa] = nextView.aa, [current.ab] = nextView.ab }
                for i = 1, 9 do remap[current.links[i]] = nextView.links[i] end
                nextView.edges = {}
                for i = 1, 9 do
                    local original = current.edges[i]
                    nextView.edges[i] = remap[original] or original
                end
                nextView.primary = remap[current.primary]
                nextView.state = current.state
                checkGraph(nextView)
                current.root:SetAttribute("state", current.state + 1)
                requireFact(clone:GetAttribute("state") == nextView.state, "clone attributes alias source")
                frameEqual(nextView.a.CFrame, oldA, "cloned A pose")
                frameEqual(nextView.b.CFrame, oldB, "cloned B pose")
                frameEqual(nextView.aa.CFrame, oldLocalA, "cloned attachment A local")
                frameEqual(nextView.ab.CFrame, oldLocalB, "cloned attachment B local")
                local target = CFrame.new(rng:NextInteger(-30, 30), rng:NextInteger(-30, 30), rng:NextInteger(-30, 30))
                    * CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0)
                local delta = target * sourcePrimary:Inverse()
                clone:PivotTo(target)
                frameEqual(clone:GetPivot(), target, "model pivot")
                frameEqual(nextView.a.CFrame, delta * oldA, "moved A")
                frameEqual(nextView.b.CFrame, delta * oldB, "moved B")
                frameEqual(current.a.CFrame, oldA, "source A mutated")
                frameEqual(current.b.CFrame, oldB, "source B mutated")
                frameEqual(nextView.aa.WorldCFrame, nextView.a.CFrame * oldLocalA, "attachment A world")
                frameEqual(nextView.ab.WorldCFrame, nextView.b.CFrame * oldLocalB, "attachment B world")
                frameEqual(nextView.a.CFrame:Inverse() * nextView.b.CFrame, oldA:Inverse() * oldB, "relative pose")
                checkGraph(nextView)
                local point = nextView.a.Position
                local branch = math.abs(math.floor(point.X * 8 + 0.5) + math.floor(point.Z * 8 + 0.5) + nonce + generation) % 2
                if branch == 0 then
                    nextView.primary = nextView.a
                    nextView.edges[1], nextView.edges[2], nextView.edges[3] = nextView.a, nextView.a, nextView.b
                    nextView.edges[5], nextView.edges[6] = nextView.links[6], nextView.links[5]
                else
                    nextView.primary = nextView.b
                    nextView.edges[1], nextView.edges[2], nextView.edges[3] = nextView.b, nextView.b, nextView.a
                    nextView.edges[5], nextView.edges[6] = nextView.links[5], nextView.links[5]
                end
                nextView.edges[4] = external
                nextView.edges[7] = clone
                nextView.edges[8] = skipped
                nextView.edges[9] = current.a
                clone.PrimaryPart = nextView.primary
                nextView.state = nextView.state + generation + nonce % 31
                clone:SetAttribute("state", nextView.state)
                requireFact(current.root:GetAttribute("state") == current.state + 1, "source attributes alias clone")
                for i = 1, 9 do nextView.links[i].Value = nextView.edges[i] end
                checkGraph(nextView)
                current = nextView
                stats.rounds = generation
            end
            return true
        end)
        local retry = {}
        for i = #owned, 1, -1 do
            local object = owned[i]
            if not pcall(function() object:Destroy() end) then retry[#retry + 1] = object end
        end
        for _, object in ipairs(retry) do
            if not pcall(function() object:Destroy() end) then stats.cleaned = false end
        end
        if not (completed == true and failure == true and stats.rounds == 4) then
            if diagnostic then return false, tostring(failure), stats end
            return false, "", stats
        end
        if not stats.cleaned then return false, "cleanup failed", stats end
        return true, "", stats
    end
    local function _testRun()
        local ok, detail, stats = runSemanticChallenge(DIAGNOSTIC)
        if DIAGNOSTIC then
            _warn("[ENV-DIAG][SEMANTIC] generations=" .. stats.rounds .. "/4 checks=" .. stats.checks .. " cleaned=" .. tostring(stats.cleaned) .. " mode=guard")
        end
        expect(ok == true, "semantic graph: " .. tostring(detail))
        expect(stats.rounds == 4 and stats.checks == 506 and stats.cleaned == true, "semantic completion seal mismatch")
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local wrap = coroutine.wrap(function()
            local ok, value = pcall(coroutine.yield, 19)
            return ok, value
        end)
        expect(wrap() == 19, "pcall did not yield through")
        local okResult, value = wrap(23)
        expect(okResult == true and value == 23, "pcall yield result mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local payload = { marker = 8128 }
        local ok, returned = pcall(function()
            error(payload)
        end)
        expect(ok == false and rawequal(returned, payload), "error table identity changed")
        local ok2, returned2 = xpcall(function()
            error({ code = 77 })
        end, function(value)
            return value
        end)
        expect(ok2 == false and type(returned2) == "table" and returned2.code == 77, "error table through handler changed")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local arity = -1
        local okA = xpcall(function()
            error("arity", 0)
        end, function(...)
            arity = select("#", ...)
            return "handled"
        end)
        expect(okA == false and arity == 1, "handler arity mismatch")
        local outerCalls, innerCalls = 0, 0
        local okB = xpcall(function()
            local okInner, innerMessage = xpcall(function()
                error("inner", 0)
            end, function(e)
                innerCalls = innerCalls + (1)
                return "handled-inner"
            end)
            expect(okInner == false and innerMessage == "handled-inner", "inner handler routing failed")
            error("outer", 0)
        end, function(e)
            outerCalls = outerCalls + (1)
            return tostring(e)
        end)
        expect(okB == false and outerCalls == 1 and innerCalls == 1, "handler routing mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local failedThread = coroutine.create(function()
            error("coErr", 0)
        end)
        local ok, message = coroutine.resume(failedThread)
        expect(ok == false and message == "coErr", "coroutine error message changed")
        expect(coroutine.status(failedThread) == "dead", "coroutine did not die on error")
        local ok2, message2 = coroutine.resume(failedThread)
        expect(ok2 == false and type(message2) == "string", "dead coroutine resume mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local probe = _testOwn(Instance.new("Part"))
        local okInvalid = pcall(function()
            return probe:InvalidMethodNameXYZ("a")
        end)
        probe:Destroy()
        expect(not okInvalid, "unknown method was accepted")
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function failRisky(message)
        _testFailed = true
        error("", 0)
    end
    local function _testRun()
        local children = game:GetChildren()
        expect(type(children) == "table" and #children >= 90, "service tree too small: " .. #children)
        if #children < 145 then
            failRisky("service tree sparse: " .. #children)
        end
        expect(pcall(function()
            return game.HttpService
        end), "service property indexing failed")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local okJson, decoded = pcall(function()
            return game:GetService("HttpService"):JSONDecode('[68,"x",true,123,false,[321,null,"y"],null,["a"]]')
        end)
        expect(okJson == true and type(decoded) == "table", "JSON with null was rejected")
        expect(decoded[1] == 68 and decoded[6][1] == 321 and decoded[6][3] == "y", "JSON array mapping mismatch")
        expect(decoded[6][2] == nil and decoded[7] == nil, "JSON null was not mapped to nil")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local t = game:GetService("HttpService"):JSONDecode('[1,null,"end"]')
        expect(#t == 3, "json border count: " .. #t)
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local okCall, message = pcall(function()
            return game()
        end)
        expect(not okCall, "calling DataModel did not raise")
        expect(type(message) == "string" and #message > 0, "DataModel call returned no error message")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local _, errText = pcall(function()
            local part = _testOwn(Instance.new("Part"))
            return part:TotallyBogusMethod123()
        end)
        local text = tostring(errText)
        expect(string.find(text, "is not a valid member", 1, true) ~= nil, "member error wording changed")
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function failRisky(message)
        _testFailed = true
        error("", 0)
    end
    local function _testRun()
        local forbidden = { "ServerScriptService", "ServerStorage", "VirtualUser", "Script",
            "DataStoreService", "MessagingService", "MemoryStoreService", "EncodingService" }
        local foundNames = {}
        for _, name in ipairs(forbidden) do
            if game:FindFirstChild(name) ~= nil then
                table.insert(foundNames, name)
            end
        end
        if #foundNames > 4 then
            local detail = #foundNames .. " [" .. table.concat(foundNames, ",") .. "]"
            if #foundNames >= 7 then
                expect(false, "too many server-side services present: " .. detail)
            else
                failRisky("suspicious server-side services: " .. detail)
            end
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local minor = string.match(version(), "^0%.(%d+)%.")
        expect(tonumber(minor) ~= nil and tonumber(minor) >= 740, "engine version implausible: " .. version())
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        expect(getmetatable(game) == "The metatable is locked", "datamodel metatable not locked")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local _pcall = pcall
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local okUs, us = _pcall(UserSettings)
        expect(okUs and us ~= nil, "UserSettings unavailable")
        local okGs, gs = _pcall(function()
            return us.GameSettings
        end)
        expect(okGs and gs ~= nil, "GameSettings missing")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local heap = gcinfo()
        expect(type(heap) == "number" and heap > 0 and heap < 1048576, "gcinfo implausible: " .. tostring(heap))
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local envTable = nil
        if type(getgenv) == "function" then
            envTable = getgenv()
        elseif type(getfenv) == "function" then
            envTable = getfenv()
        end
        if envTable ~= nil then
            local flags = { "_DUMP_HOOK", "vdeobf", "deobfuscate", "Unluac", "25ms" }
            for _, flag in ipairs(flags) do
                expect(rawget(envTable, flag) == nil, "analysis flag present: " .. flag)
            end
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local info = debug and debug.getinfo and debug.getinfo(loadstring)
        if info ~= nil then
            expect(info.what == "C", "loadstring kind: " .. tostring(info.what))
            expect(info.source == "=[C]", "loadstring source: " .. tostring(info.source))
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local _pcall = pcall
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function failRisky(message)
        _testFailed = true
        error("", 0)
    end
    local function _testRun()
        if type(getrawmetatable) == "function" and type(isreadonly) == "function" then
            local okMt, mt = _pcall(getrawmetatable, game)
            expect(okMt and mt ~= nil, "raw metatable unavailable")
            if not isreadonly(mt) then
                failRisky("game metatable writable")
            end
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local statsService = game:GetService("Stats")
        local memory = statsService:GetTotalMemoryUsageMb()
        expect(type(memory) == "number" and memory > 0 and memory < 65536, "stats memory implausible")
        local heartbeatMs = statsService.HeartbeatTimeMs
        expect(type(heartbeatMs) == "number" and heartbeatMs >= 0 and heartbeatMs < 10000, "heartbeat ms implausible")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local inputService = game:GetService("UserInputService")
        local anyModality = inputService.KeyboardEnabled or inputService.TouchEnabled or inputService.GamepadEnabled
        expect(anyModality == true, "no input modality enabled")
        local mouseLocation = inputService:GetMouseLocation()
        expect(typeof(mouseLocation) == "Vector2", "mouse location type mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local history = game:GetService("LogService"):GetLogHistory()
        expect(type(history) == "table", "log history not a table")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances = {}
        params.IgnoreWater = true
        local hit = workspace:Raycast(Vector3.new(0, 100000, 0), Vector3.new(0, 1, 0), params)
        expect(hit == nil, "empty raycast inclusion hit phantom: " .. tostring(hit))
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        expect(type(game) == "userdata", "game is not userdata")
        expect(type(workspace) == "userdata", "workspace is not userdata")
        expect(rawequal(game:GetService("Workspace"), workspace), "Workspace identity split")
        expect(type(Instance) == "table" and type(Instance.new) == "function", "Instance.new missing")
        expect(type(task) == "table", "task missing")
        expect(type(buffer) == "table", "buffer missing")
        expect(type(debug) == "table" and type(debug.info) == "function", "debug.info missing")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        for _, callback in ipairs({
            assert, error, getmetatable, ipairs, next, pairs, pcall, rawequal, rawget, rawset, select, setmetatable,
            tonumber, tostring, type, typeof, xpcall,
        }) do
            expect(type(callback) == "function", "core callback missing")
        end
        for _, name in ipairs({ "create", "pack", "unpack", "move", "freeze", "isfrozen", "clear", "clone" }) do
            expect(type(table[name]) == "function", "table." .. name .. " missing")
        end
        for _, name in ipairs({ "byte", "char", "find", "format", "gmatch", "gsub", "len", "lower", "match", "rep", "reverse", "sub", "upper" }) do
            expect(type(string[name]) == "function", "string." .. name .. " missing")
        end
        for _, name in ipairs({ "band", "bnot", "bor", "bxor", "lshift", "rshift", "arshift", "extract", "replace" }) do
            expect(type(bit32[name]) == "function", "bit32." .. name .. " missing")
        end
        local protected, first, second, third = pcall(function()
            return 17, nil, 29
        end)
        expect(protected and first == 17 and second == nil and third == 29, "pcall return pack mismatch")
        local xprotected, transformed = xpcall(function()
            error("s1", 0)
        end, function(message)
            return "caught:" .. tostring(message)
        end)
        expect(not xprotected and transformed == "caught:s1", "xpcall handler mismatch")
        local packed = table.pack("a", nil, "c")
        expect(packed.n == 3 and packed[1] == "a" and packed[2] == nil and packed[3] == "c", "table.pack mismatch")
        local created = table.create(3, 7)
        expect(#created == 3 and created[1] == 7 and created[3] == 7, "table.create mismatch")
        expect(not pcall(table.create, -1), "negative table.create did not fail")
        local frozen = table.freeze({ marker = true })
        expect(table.isfrozen(frozen), "table.freeze did not freeze")
        expect(not pcall(function()
            frozen.marker = false
        end), "frozen table accepted a write")
        local substituted, replacements = string.gsub("u-v-w", "[uvw]", { u = "1", v = "2", w = "3" })
        expect(substituted == "1-2-3" and replacements == 3, "string.gsub table replacement mismatch")
        expect(bit32.bxor(0x12345678, 0xFFFFFFFF) == 0xEDCBA987, "bit32 operation mismatch")
        expect(rawequal(string.byte, ("A").byte), "primitive string method identity split")
        expect(tostring({}) ~= tostring({}), "distinct tables share a tostring identity")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local notANumber = 0 / 0
        expect(notANumber ~= notANumber, "NaN comparison mismatch")
        expect(1 / 0 == math.huge and -1 / 0 == -math.huge, "infinity semantics mismatch")
        expect(tonumber("ff", 16) == 255, "base conversion mismatch")
        expect(math.clamp(17, -4, 9) == 9, "math.clamp mismatch")
        expect(math.round(2.5) == 3 and math.round(-2.5) == -3, "math.round mismatch")
        expect(math.sign(-17) == -1 and math.sign(0) == 0 and math.sign(17) == 1, "math.sign mismatch")
        expect(bit32.extract(0xF0, 4, 4) == 15, "bit32.extract mismatch")
        expect(bit32.replace(0, 15, 4, 4) == 0xF0, "bit32.replace mismatch")
        local packed = string.pack("<i2I2", -1234, 0xBEEF)
        local signed, unsigned, nextOffset = string.unpack("<i2I2", packed)
        expect(signed == -1234 and unsigned == 0xBEEF and nextOffset == 5, "string pack/unpack mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local binary = string.char(65, 0, 66, 255)
        expect(#binary == 4, "binary string length mismatch")
        expect(string.byte(binary, 1) == 65 and string.byte(binary, 2) == 0, "binary string prefix mismatch")
        expect(string.byte(binary, 4) == 255, "binary string high byte mismatch")
        expect(string.sub(binary, 2, 3) == string.char(0, 66), "binary string slice mismatch")
        local calls = 0
        local transformed, replacements = string.gsub("a1b2c3", "%d", function(digit)
            calls = calls + (1)
            return tostring(10 - tonumber(digit))
        end)
        expect(transformed == "a9b8c7", "string.gsub callback result mismatch")
        expect(replacements == 3 and calls == 3, "string.gsub callback count mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        expect(type(utf8) == "table", "utf8 library missing")
        local value = utf8.char(65, 0xE9, 0x1F642)
        expect(utf8.len(value) == 3, "utf8.len mismatch")
        expect(utf8.codepoint(value, 1) == 65, "first UTF-8 codepoint mismatch")
        expect(utf8.codepoint(value, 2) == 0xE9, "second UTF-8 codepoint mismatch")
        expect(utf8.offset(value, 3) == 4, "UTF-8 offset mismatch")
        local length, invalidByte = utf8.len(string.char(255))
        expect(length == nil and invalidByte == 1, "invalid UTF-8 boundary mismatch")
        local composed = utf8.char(0xE9)
        local decomposed = "e" .. utf8.char(0x301)
        expect(type(utf8.nfcnormalize) == "function", "utf8.nfcnormalize missing")
        expect(type(utf8.nfdnormalize) == "function", "utf8.nfdnormalize missing")
        expect(utf8.nfcnormalize(decomposed) == composed, "NFC normalization mismatch")
        expect(utf8.nfdnormalize(composed) == decomposed, "NFD normalization mismatch")
        expect(
            utf8.nfcnormalize("봅잤īẲ턓쫌녓") == "봅잤īẲ턓쫌녓",
            "extended NFC normalization mismatch"
        )
        expect(
            utf8.nfdnormalize("뱞뽈뢄휠쩋") == "뱞뽈뢄휠쩋",
            "extended NFD normalization mismatch"
        )
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local fallback = { inherited = 91 }
        local metatable = { __index = fallback }
        local marker = {}
        local source = setmetatable({ 3, 1, 2, marker = marker }, metatable)
        local clone = table.clone(source)
        expect(clone ~= source, "table.clone reused table identity")
        expect(clone.marker == marker, "table.clone was not shallow")
        expect(getmetatable(clone) == metatable and clone.inherited == 91, "table.clone lost metatable")
        table.sort(clone)
        expect(clone[1] == 1 and clone[2] == 2 and clone[3] == 3, "table.sort mismatch")
        local moved = { 1, 2, 3, 4 }
        table.move(moved, 1, 3, 2, moved)
        expect(moved[1] == 1 and moved[2] == 1 and moved[3] == 2 and moved[4] == 3, "overlapping table.move mismatch")
        table.clear(clone)
        expect(next(clone) == nil and getmetatable(clone) == metatable, "table.clear changed table identity")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local reads = 0
        local writes = 0
        local backing = { inherited = 31 }
        local proxy = setmetatable({}, {
            __index = function(_, key)
                reads = reads + (1)
                return backing[key]
            end,
            __newindex = function(_, key, value)
                writes = writes + (1)
                backing[key] = value
            end,
        })
        expect(rawget(proxy, "inherited") == nil and reads == 0, "rawget invoked __index")
        expect(proxy.inherited == 31 and reads == 1, "normal read skipped __index")
        rawset(proxy, "direct", 17)
        expect(rawget(proxy, "direct") == 17 and writes == 0, "rawset invoked __newindex")
        proxy.forwarded = 23
        expect(backing.forwarded == 23 and writes == 1, "normal write skipped __newindex")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local order = {}
        local storage = {}
        local proxy = setmetatable({}, {
            __index = function(_, key)
                table.insert(order, "read:" .. tostring(key))
                return storage[key]
            end,
            __newindex = function(_, key, value)
                table.insert(order, "write:" .. tostring(key))
                storage[key] = value
            end,
            __len = function()
                table.insert(order, "length")
                return 19
            end,
            __call = function(_, left, right)
                table.insert(order, "call")
                return left, nil, right
            end,
        })
        proxy.marker = 23
        expect(proxy.marker == 23, "metatable read/write mismatch")
        expect(#proxy == 19, "__len result mismatch")
        local first, middle, last = proxy("left", "right")
        expect(first == "left" and middle == nil and last == "right", "__call return pack mismatch")
        expect(
            table.concat(order, ",") == "write:marker,read:marker,length,call",
            "metamethod evaluation order mismatch"
        )
        local equalCalls = 0
        local equalityMetatable = {
            __eq = function(left, right)
                equalCalls = equalCalls + (1)
                return rawget(left, "value") == rawget(right, "value")
            end,
        }
        expect(
            setmetatable({ value = 7 }, equalityMetatable) == setmetatable({ value = 7 }, equalityMetatable),
            "__eq result mismatch"
        )
        expect(equalCalls == 1, "__eq call count mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local thread = coroutine.create(function(initial)
            local resumed = coroutine.yield("yielded", nil, initial + 1)
            return "finished", resumed
        end)
        expect(coroutine.status(thread) == "suspended", "new coroutine status mismatch")
        local ok, first, middle, last = coroutine.resume(thread, 40)
        expect(ok and first == "yielded" and middle == nil and last == 41, "coroutine yield pack mismatch")
        expect(coroutine.status(thread) == "suspended", "yielded coroutine status mismatch")
        local finished, label, value = coroutine.resume(thread, 99)
        expect(finished and label == "finished" and value == 99, "coroutine resume result mismatch")
        expect(coroutine.status(thread) == "dead", "finished coroutine status mismatch")
        expect(not coroutine.resume(thread), "dead coroutine resumed")
        local function count(...)
            return select("#", ...), table.pack(...)
        end
        local amount, values = count(1, nil, 3, nil)
        expect(amount == 4 and values.n == 4 and values[1] == 1 and values[3] == 3, "vararg nil preservation mismatch")
        local wrapped = coroutine.wrap(function(left, right)
            local resumedValue = coroutine.yield(left + right, nil)
            return resumedValue * 2
        end)
        local wrappedValue, wrappedNil = wrapped(7, 8)
        expect(wrappedValue == 15 and wrappedNil == nil, "coroutine.wrap yield pack mismatch")
        expect(wrapped(21) == 42, "coroutine.wrap completion mismatch")
        local closing = coroutine.create(function()
            coroutine.yield("paused")
        end)
        local closeSetup, paused = coroutine.resume(closing)
        expect(closeSetup and paused == "paused", "coroutine.close setup mismatch")
        expect(coroutine.status(closing) == "suspended", "coroutine.close setup status mismatch")
        local closeResults = table.pack(coroutine.close(closing))
        expect(closeResults[1] == true, "coroutine.close rejected a suspended thread")
        expect(coroutine.status(closing) == "dead", "closed coroutine did not become dead")
        expect(not coroutine.resume(closing), "closed coroutine resumed")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function expectError(label, callback)
        local ok = pcall(callback)
        expect(not ok, label .. " did not raise")
    end
    local function _testRun()
        expectError("negative table.create", function()
            table.create(-1)
        end)
        expectError("buffer read past end", function()
            buffer.readu8(buffer.create(0), 0)
        end)
        expectError("buffer write past end", function()
            buffer.writeu32(buffer.create(3), 0, 1)
        end)
        expectError("string.sub invalid receiver", function()
            string.sub({}, 1)
        end)
        expectError("rawget invalid table", function()
            rawget(1, "x")
        end)
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        for name, value in pairs({
            coroutine = coroutine,
            buffer = buffer,
            bit32 = bit32,
            string = string,
            table = table,
        }) do
            local ok, message = pcall(setmetatable, value, {})
            expect(not ok, name .. " library accepted a new metatable")
            expect(
                string.find(tostring(message), "readonly table", 1, true) ~= nil,
                name .. " library returned the wrong readonly error"
            )
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function _testRun()
        checkNativeIntegrity("Path2DControlPoint.new", Path2DControlPoint.new, "new")
        checkNativeIntegrity("UDim.new", UDim.new, "new")
        checkNativeIntegrity("UDim2.new", UDim2.new, "new")
        checkNativeIntegrity("Vector2.new", Vector2.new, "new")
        checkNativeIntegrity("Vector3.new", Vector3.new, "new")
        checkNativeIntegrity("Instance.new", Instance.new, "new")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function _testRun()
        local catalog = {
            { "getmetatable", getmetatable }, { "setmetatable", setmetatable }, { "tonumber", tonumber },
            { "tostring", tostring }, { "rawset", rawset }, { "rawget", rawget }, { "select", select },
            { "xpcall", xpcall }, { "assert", assert }, { "error", error }, { "pcall", pcall },
            { "type", type }, { "next", next },
            { "typeof", typeof }, { "gmatch", string.gmatch }, { "format", string.format },
            { "match", string.match }, { "find", string.find }, { "char", string.char },
            { "byte", string.byte }, { "gsub", string.gsub }, { "sub", string.sub }, { "rep", string.rep },
            { "unpack", string.unpack }, { "pack", string.pack }, { "concat", table.concat },
            { "insert", table.insert }, { "isyieldable", coroutine.isyieldable }, { "running", coroutine.running },
            { "create", coroutine.create }, { "status", coroutine.status }, { "yield", coroutine.yield },
            { "close", coroutine.close }, { "resume", coroutine.resume }, { "wrap", coroutine.wrap },
            { "cancel", task.cancel }, { "spawn", task.spawn }, { "defer", task.defer },
            { "delay", task.delay }, { "wait", task.wait }, { "unpack", table.unpack },
            { "info", debug.info }, { "traceback", debug.traceback },
        }
        if type(loadstring) == "function" then
            table.insert(catalog, { "loadstring", loadstring })
        end
        local baseEnvironment = getfenv(0)
        local executorEnvironment = (function() if type(getgenv) == "function" then return (getgenv()) else return (baseEnvironment) end end)()
        local isCClosure = rawget(executorEnvironment, "iscclosure")
        local isLClosure = rawget(executorEnvironment, "islclosure")
        local identities = {}
        for _, item in ipairs(catalog) do
            local expectedName, callback = item[1], item[2]
            checkCMetadata(expectedName, callback, expectedName)
            local identityText = tostring(callback)
            expect(type(identityText) == "string" and #identityText > 0, expectedName .. " tostring missing")
            expect(identityText == tostring(callback), expectedName .. " tostring was unstable")
            expect(identities[identityText] == nil, expectedName .. " reused another native identity")
            identities[identityText] = expectedName
            if type(isCClosure) == "function" then
                expect(isCClosure(callback), expectedName .. " iscclosure mismatch")
            end
            if type(isLClosure) == "function" then
                expect(not isLClosure(callback), expectedName .. " islclosure mismatch")
            end
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if isCClosure ~= nil then
            expect(type(isCClosure) == "function", "iscclosure is not callable")
            expect(isCClosure(UDim2.new), "native iscclosure classification mismatch")
        end
        if isLClosure ~= nil then
            expect(type(isLClosure) == "function", "islclosure is not callable")
            expect(not isLClosure(UDim2.new), "native islclosure classification mismatch")
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local legacyWait = rawget(environment, "wait")
        local legacySpawn = rawget(environment, "spawn")
        local legacyDelay = rawget(environment, "delay")
        local legacyDefer = rawget(environment, "defer")
        for name, value in pairs({
            wait = legacyWait,
            spawn = legacySpawn,
            delay = legacyDelay,
            defer = legacyDefer,
        }) do
            if value ~= nil then
                expect(type(value) == "function", "legacy " .. name .. " is not callable")
            end
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function _testRun()
        checkCMetadata("task.spawn", task.spawn, "spawn")
        checkCMetadata("task.defer", task.defer, "defer")
        checkCMetadata("task.delay", task.delay, "delay")
        checkCMetadata("task.wait", task.wait, "wait")
        checkCMetadata("task.cancel", task.cancel, "cancel")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local ran = false
        local completedThread = task.spawn(function(left, middle, right)
            ran = left == 17 and middle == nil and right == 29
        end, 17, nil, 29)
        expect(ran, "task.spawn did not run immediately")
        expect(coroutine.status(completedThread) == "dead", "completed task.spawn thread was not dead")
        local suspendedThread = task.spawn(function()
            coroutine.yield()
        end)
        expect(coroutine.status(suspendedThread) == "suspended", "yielding task.spawn thread was not suspended")
        task.cancel(suspendedThread)
        expect(coroutine.status(suspendedThread) == "dead", "task.cancel did not close a spawned thread")
        local delayedRan = false
        local delayedThread = task.delay(517, function()
            delayedRan = true
        end)
        expect(not delayedRan, "task.delay callback ran immediately")
        expect(coroutine.status(delayedThread) == "suspended", "task.delay thread was not suspended")
        task.cancel(delayedThread)
        expect(coroutine.status(delayedThread) == "dead", "task.cancel did not close a delayed thread")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function exact(label, actual, expected)
        if actual ~= expected then
            fail(string.format("%s: expected %.17g, got %.17g", label, expected, actual))
        end
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        for _, name in ipairs({
            "create", "fromstring", "tostring", "len", "readu8", "readu16", "readi16", "readi32", "readu32",
            "readf32", "readf64", "readstring", "writeu8", "writeu16", "writei16", "writei32", "writeu32",
            "writef32", "writef64", "writestring", "fill", "copy",
        }) do
            expect(type(buffer[name]) == "function", "buffer." .. name .. " missing")
        end
        for _, name in ipairs({ "close", "isyieldable", "running", "status", "create", "resume", "yield" }) do
            expect(type(coroutine[name]) == "function", "coroutine." .. name .. " missing")
        end
        local bytes = buffer.create(40)
        buffer.writeu8(bytes, 0, 0xFE)
        buffer.writeu16(bytes, 1, 0xBEEF)
        buffer.writei16(bytes, 3, -1234)
        buffer.writei32(bytes, 5, -123456789)
        buffer.writeu32(bytes, 9, 0x89ABCDEF)
        buffer.writef32(bytes, 13, 1.5)
        buffer.writef64(bytes, 17, math.pi)
        buffer.writestring(bytes, 25, "LPH}")
        expect(buffer.len(bytes) == 40, "buffer.len mismatch")
        expect(buffer.readu8(bytes, 0) == 0xFE, "buffer u8 mismatch")
        expect(buffer.readu16(bytes, 1) == 0xBEEF, "buffer u16 mismatch")
        expect(buffer.readi16(bytes, 3) == -1234, "buffer i16 mismatch")
        expect(buffer.readi32(bytes, 5) == -123456789, "buffer i32 mismatch")
        expect(buffer.readu32(bytes, 9) == 0x89ABCDEF, "buffer u32 mismatch")
        exact("buffer f32", buffer.readf32(bytes, 13), 1.5)
        exact("buffer f64", buffer.readf64(bytes, 17), math.pi)
        expect(buffer.readstring(bytes, 25, 4) == "LPH}", "buffer string mismatch")
        local source = buffer.fromstring("LPH}")
        local destination = buffer.create(4)
        buffer.copy(destination, 0, source, 0, 4)
        expect(buffer.tostring(destination) == "LPH}", "buffer.copy mismatch")
        buffer.fill(destination, 0, string.byte("A"), 4)
        expect(buffer.tostring(destination) == "AAAA", "buffer.fill mismatch")
        local endian = buffer.create(4)
        buffer.writeu32(endian, 0, 0x78563412)
        expect(
            buffer.readu8(endian, 0) == 0x12
                and buffer.readu8(endian, 1) == 0x34
                and buffer.readu8(endian, 2) == 0x56
                and buffer.readu8(endian, 3) == 0x78,
            "buffer little-endian representation mismatch"
        )
        local overlap = buffer.fromstring("abcdef")
        buffer.copy(overlap, 1, overlap, 0, 5)
        expect(buffer.tostring(overlap) == "aabcde", "overlapping buffer.copy mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function exact(label, actual, expected)
        if actual ~= expected then
            fail(string.format("%s: expected %.17g, got %.17g", label, expected, actual))
        end
    end
    local function exactVector2(label, actual, x, y)
        exact(label .. ".X", actual.X, x)
        exact(label .. ".Y", actual.Y, y)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        expect(type(vector) == "table" and type(vector.create) == "function", "vector.create missing")
        local nativeVector = vector.create(1.25, -2.5, 3.75)
        expect(typeof(nativeVector) == "Vector3", "vector.create result type mismatch")
        exact("vector.x", nativeVector.x, 1.25)
        exact("vector.y", nativeVector.y, -2.5)
        exact("vector.z", nativeVector.z, 3.75)
        local vector2Value = Vector2.new(3, 4)
        local vector3Value = Vector3.new(1, 2, 3)
        exact("Vector2 magnitude", vector2Value.Magnitude, 5)
        exactVector2("Vector2 addition", vector2Value + Vector2.new(2, -1), 5, 3)
        expect(vector3Value.X == 1 and vector3Value.Y == 2 and vector3Value.Z == 3, "Vector3 components mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function _testRun()
        local transform = CFrame.new(1, 2, 3) * CFrame.Angles(0, math.pi / 2, 0)
        near("CFrame.Position.X", transform.Position.X, 1, 0.000001)
        near("CFrame.Position.Y", transform.Position.Y, 2, 0.000001)
        near("CFrame.Position.Z", transform.Position.Z, 3, 0.000001)
        local transformedPoint = transform:PointToWorldSpace(Vector3.new(1, 0, 0))
        near("CFrame point X", transformedPoint.X, 1, 0.000001)
        near("CFrame point Y", transformedPoint.Y, 2, 0.000001)
        near("CFrame point Z", transformedPoint.Z, 2, 0.000001)
        local color = Color3.fromRGB(255, 128, 0)
        near("Color3.R", color.R, 1, 0.000001)
        near("Color3.G", color.G, 128 / 255, 0.000001)
        near("Color3.B", color.B, 0, 0.000001)
        local cyan = Color3.fromHSV(0.5, 1, 1)
        near("Color3 HSV R", cyan.R, 0, 0.000001)
        near("Color3 HSV G", cyan.G, 1, 0.000001)
        near("Color3 HSV B", cyan.B, 1, 0.000001)
        local rectangle = Rect.new(Vector2.new(1, 2), Vector2.new(4, 6))
        expect(rectangle.Min == Vector2.new(1, 2) and rectangle.Max == Vector2.new(4, 6), "Rect endpoints mismatch")
        expect(rectangle.Width == 3 and rectangle.Height == 4, "Rect dimensions mismatch")
        local range = NumberRange.new(-2, 7)
        expect(range.Min == -2 and range.Max == 7, "NumberRange bounds mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local httpService = game:GetService("HttpService")
        local encoded = httpService:JSONEncode({
            number = 17,
            boolean = true,
            string = "abc",
            array = { "a", "b", "c" },
        })
        local decoded = httpService:JSONDecode(encoded)
        expect(decoded.number == 17 and decoded.boolean == true, "JSON scalar round-trip mismatch")
        expect(decoded.string == "abc", "JSON string round-trip mismatch")
        expect(#decoded.array == 3 and decoded.array[1] == "a" and decoded.array[3] == "c", "JSON array round-trip mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local timestamp = 1704164645123
        local dateTime = DateTime.fromUnixTimestampMillis(timestamp)
        expect(dateTime.UnixTimestampMillis == timestamp, "DateTime millisecond round-trip mismatch")
        local universal = dateTime:ToUniversalTime()
        expect(
            universal.Year == 2024
                and universal.Month == 1
                and universal.Day == 2
                and universal.Hour == 3
                and universal.Minute == 4
                and universal.Second == 5
                and universal.Millisecond == 123,
            "DateTime UTC component mismatch"
        )
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function exact(label, actual, expected)
        if actual ~= expected then
            fail(string.format("%s: expected %.17g, got %.17g", label, expected, actual))
        end
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function _testRun()
        local methodOwner = Random.new(1322166622)
        checkNativeIntegrity("Random.new", Random.new, "new")
        for _, item in ipairs({
            { "NextUnitVector", methodOwner.NextUnitVector },
            { "NextInteger", methodOwner.NextInteger },
            { "NextNumber", methodOwner.NextNumber },
            { "Shuffle", methodOwner.Shuffle },
            { "Clone", methodOwner.Clone },
        }) do
            checkNativeIntegrity("Random." .. item[1], item[2], item[1])
        end
        local random = Random.new(1515359100)
        local expected = {
            763,
            0.52705833430898807,
            0.44671507908619318,
            397,
            847,
            0.61786750792918488,
            788,
            81,
            0.37417195152223198,
            1008,
        }
        local actual = {
            random:NextInteger(532, 1117),
            random:NextNumber(),
            random:NextNumber(),
            random:NextInteger(299, 786),
            random:NextInteger(784, 1062),
            random:NextNumber(),
            random:NextInteger(695, 1094),
            random:NextInteger(30, 107),
            random:NextNumber(),
            random:NextInteger(999, 1013),
        }
        for index, expectedValue in ipairs(expected) do
            exact("Random[" .. index .. "]", actual[index], expectedValue)
        end
        local clone = _testOwn(random:Clone())
        exact("Random clone integer", clone:NextInteger(-1000000, 1000000), random:NextInteger(-1000000, 1000000))
        exact("Random clone number", clone:NextNumber(), random:NextNumber())
        local unit = methodOwner:NextUnitVector()
        near("Random unit vector magnitude", unit.Magnitude, 1, 0.000001)
        local shuffled = { 1, 2, 3, 4, 5, 6 }
        local shuffleResults = table.pack(methodOwner:Shuffle(shuffled))
        expect(shuffleResults.n == 0, "Random.Shuffle returned a value")
        local counts = {}
        for _, value in ipairs(shuffled) do
            counts[value] = (counts[value] or 0) + 1
        end
        for value = 1, 6 do
            expect(counts[value] == 1, "Random.Shuffle did not preserve a permutation")
        end
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function _testRun()
        local event = _testOwn(Instance.new("BindableEvent"))
        local first = event.Event
        local second = event.Event
        expect(first == second, "repeated signal lookup lost semantic identity")
        expect(not rawequal(first, second), "repeated signal lookup reused raw userdata identity")
        expect(typeof(first) == "RBXScriptSignal", "signal typeof mismatch")
        local firstConnect = first.Connect
        local secondConnect = second.Connect
        expect(not rawequal(firstConnect, secondConnect), "Connect lookup reused native closure identity")
        checkNativeIntegrity("RBXScriptSignal.Connect A", firstConnect, "Connect")
        checkNativeIntegrity("RBXScriptSignal.Connect B", secondConnect, "Connect")
        local connection = _testOwn(first:Connect(function() end))
        local disconnect = connection.Disconnect
        checkNativeIntegrity("RBXScriptConnection.Disconnect", disconnect, "Disconnect")
        expect(connection.Connected == true, "new connection is disconnected")
        local missingSelf = pcall(connection.Disconnect)
        expect(not missingSelf, "Disconnect accepted a missing receiver")
        expect(connection.Connected == true, "missing-receiver call changed connection state")
        connection:Disconnect()
        expect(connection.Connected == false, "Disconnect did not clear Connected")
        connection:Disconnect()
        event:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local bindable = _testOwn(Instance.new("BindableFunction"))
        bindable.OnInvoke = function(left, right)
            return left + right, nil, left * right
        end
        local sum, middle, product = bindable:Invoke(6, 7)
        expect(sum == 13 and middle == nil and product == 42, "BindableFunction return pack mismatch")
        bindable:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function _testRun()
        local runService = game:GetService("RunService")
        checkNativeIntegrity("RunService.IsStudio", runService.IsStudio, "IsStudio")
        checkNativeIntegrity("RunService.IsClient", runService.IsClient, "IsClient")
        checkNativeIntegrity("RunService.IsServer", runService.IsServer, "IsServer")
        local isStudio = runService:IsStudio()
        local isClient = runService:IsClient()
        local isServer = runService:IsServer()
        expect(type(isStudio) == "boolean", "IsStudio did not return boolean")
        expect(type(isClient) == "boolean", "IsClient did not return boolean")
        expect(type(isServer) == "boolean", "IsServer did not return boolean")
        expect(not (isClient and isServer) or isStudio, "non-Studio runtime reports both client and server")
        expect(not pcall(runService.IsStudio), "IsStudio accepted dot-call without receiver")
        expect(not pcall(runService.IsClient), "IsClient accepted dot-call without receiver")
        expect(not pcall(runService.IsServer), "IsServer accepted dot-call without receiver")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        expect(typeof(game) == "Instance" and game.ClassName == "DataModel", "game is not a DataModel Instance")
        expect(game.Parent == nil and workspace.Parent == game, "DataModel hierarchy mismatch")
        expect(type(game.Name) == "string" and #game.Name > 0, "DataModel Name missing")
        expect(tostring(game) == game.Name, "DataModel tostring identity mismatch")
        local dataModelChildren = game:GetChildren()
        expect(type(dataModelChildren) == "table", "DataModel:GetChildren did not return a table")
        expect(table.find(dataModelChildren, workspace) ~= nil, "Workspace missing from DataModel children")
        expect(not pcall(game.GetChildren), "GetChildren accepted a missing receiver")
        local serviceNames = { "Workspace", "RunService", "HttpService", "StarterGui" }
        for _, serviceName in ipairs(serviceNames) do
            local first = game:GetService(serviceName)
            local second = game:GetService(serviceName)
            expect(typeof(first) == "Instance", serviceName .. " is not an Instance")
            expect(rawequal(first, second), serviceName .. " identity changed between lookups")
            expect(first:IsA("Instance"), serviceName .. " failed IsA('Instance')")
        end
        local source = _testOwn(Instance.new("Folder"))
        source.Name = "Config"
        source:SetAttribute("number", 123)
        local child = _testOwn(Instance.new("StringValue"))
        child.Name = "Child"
        child.Value = "ok"
        child.Parent = source
        local clone = _testOwn(source:Clone())
        expect(clone ~= source and clone.Name == source.Name, "Instance clone identity mismatch")
        expect(clone:GetAttribute("number") == 123, "Instance clone lost attribute")
        local cloneChild = clone:FindFirstChild("Child")
        expect(cloneChild ~= nil and cloneChild.Value == "ok", "Instance clone lost child state")
        clone:Destroy()
        source:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function _testRun()
        local firstFolder = _testOwn(Instance.new("Folder"))
        local secondFolder = _testOwn(Instance.new("Folder"))
        local runServiceThroughWorkspace = workspace.Parent:GetService("RunService")
        local runServiceThroughGame = game:GetService("RunService")
        local objects = {
            game,
            workspace,
            firstFolder,
            secondFolder,
            runServiceThroughWorkspace,
            runServiceThroughGame,
        }
        for index, object in ipairs(objects) do
            local firstChanged = object.Changed
            local secondChanged = object.Changed
            expect(firstChanged == secondChanged, "signal group " .. index .. " lost semantic identity")
            expect(not rawequal(firstChanged, secondChanged), "signal group " .. index .. " reused raw wrapper identity")
            expect(typeof(firstChanged) == "RBXScriptSignal", "signal group " .. index .. " typeof mismatch")
            local firstConnect = firstChanged.Connect
            local secondConnect = secondChanged.Connect
            expect(not rawequal(firstConnect, secondConnect), "signal group " .. index .. " reused Connect identity")
            checkNativeIntegrity("signal group " .. index .. " Connect A", firstConnect, "Connect")
            checkNativeIntegrity("signal group " .. index .. " Connect B", secondConnect, "Connect")
            local descendantRemoving = object.DescendantRemoving
            local connection = firstConnect(descendantRemoving, function() end)
            expect(connection.Connected, "signal group " .. index .. " connection began disconnected")
            local disconnect = connection.Disconnect
            checkNativeIntegrity("signal group " .. index .. " Disconnect", disconnect, "Disconnect")
            local missingSelf = pcall(disconnect)
            expect(not missingSelf and connection.Connected, "signal group " .. index .. " missing-self Disconnect mismatch")
            disconnect(connection)
            expect(not connection.Connected, "signal group " .. index .. " Disconnect did not update state")
            if index == 4 then
                checkNativeIntegrity("Instance.WaitForChild", object.WaitForChild, "WaitForChild")
            end
        end
        firstFolder:Destroy()
        secondFolder:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local firstParent = _testOwn(Instance.new("Folder"))
        local secondParent = _testOwn(Instance.new("Folder"))
        local child = _testOwn(Instance.new("Folder"))
        child.Name = "Data"
        child:SetAttribute("label", "on")
        child:SetAttribute("revision", 100)
        local snapshot = child:GetAttributes()
        expect(snapshot.label == "on" and snapshot.revision == 100, "attribute snapshot mismatch")
        snapshot.label = "changed"
        expect(child:GetAttribute("label") == "on", "attribute snapshot aliased live state")
        child.Parent = firstParent
        expect(firstParent:FindFirstChild("Data") == child, "first parent lookup mismatch")
        child.Parent = secondParent
        expect(firstParent:FindFirstChild("Data") == nil, "old parent retained reparented child")
        expect(secondParent:FindFirstChild("Data") == child and child.Parent == secondParent, "new parent lookup mismatch")
        firstParent:Destroy()
        secondParent:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function _testRun()
        local enumType = Enum.HumanoidStateType
        checkNativeIntegrity("EnumType.FromName", enumType.FromName, "FromName")
        checkNativeIntegrity("EnumType.FromValue", enumType.FromValue, "FromValue")
        expect(not rawequal(enumType.FromName, enumType.FromName), "FromName lookup should produce a fresh closure")
        expect(not rawequal(enumType.FromValue, enumType.FromValue), "FromValue lookup should produce a fresh closure")
        expect(enumType:FromName("X") == nil, "unknown Enum name did not return nil")
        expect(enumType:FromValue(0) == Enum.HumanoidStateType.FallingDown, "Enum value 0 mismatch")
        expect(typeof(Enum.HumanoidStateType.FallingDown) == "EnumItem", "Enum item typeof mismatch")
        expect(not pcall(enumType.FromName), "FromName accepted a missing receiver")
        expect(not pcall(enumType.FromValue), "FromValue accepted a missing receiver")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function checkCMetadata(label, callback, expectedName)
        local source, line, name, argumentCount, isVariadic, identity = debug.info(callback, "slnaf")
        expect(source == "[C]", label .. " source was " .. tostring(source))
        expect(line == -1, label .. " line was " .. tostring(line))
        if name ~= nil then
            expect(name == expectedName, label .. " name was " .. tostring(name))
        end
        expect(argumentCount == 0, label .. " argument count was " .. tostring(argumentCount))
        expect(isVariadic == true, label .. " was not variadic")
        expect(rawequal(identity, callback), label .. " function identity changed")
    end
    local function checkNativeIntegrity(label, callback, expectedName)
        checkCMetadata(label, callback, expectedName)
        local environment = (function() if type(getgenv) == "function" then return (getgenv()) else return (getfenv(0)) end end)()
        local isCClosure = rawget(environment, "iscclosure")
        local isLClosure = rawget(environment, "islclosure")
        if type(isCClosure) == "function" then
            expect(isCClosure(callback), label .. " iscclosure mismatch")
        end
        if type(isLClosure) == "function" then
            expect(not isLClosure(callback), label .. " islclosure mismatch")
        end
    end
    local function _testRun()
        local folder = _testOwn(Instance.new("Folder"))
        checkNativeIntegrity("Instance.IsA", folder.IsA, "IsA")
        checkCMetadata("Instance.Destroy", folder.Destroy, "Destroy")
        checkCMetadata("Instance.GetChildren", folder.GetChildren, "GetChildren")
        checkCMetadata("DataModel.GetService", game.GetService, "GetService")
        folder.Name = "Settings"
        expect(folder:IsA("Folder"), "Folder:IsA('Folder') failed")
        expect(folder:IsA("Instance"), "Folder:IsA('Instance') failed")
        expect(not folder:IsA("Part"), "Folder:IsA('Part') succeeded")
        folder:SetAttribute("marker", 17)
        folder:Destroy()
        expect(folder.Parent == nil, "destroyed reference retained Parent")
        expect(folder.Name == "Settings", "destroyed reference lost Name")
        expect(folder:GetAttribute("marker") == 17, "destroyed reference lost attributes")
        expect(#folder:GetChildren() == 0, "destroyed reference returned children")
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local parent = _testOwn(Instance.new("Folder"))
        parent.Name = "DestroyedParent"
        parent:Destroy()
        local assignedChild = _testOwn(Instance.new("Folder"))
        assignedChild.Name = "AssignedChild"
        local assigned = pcall(function()
            assignedChild.Parent = parent
        end)
        local constructed, constructedChild = pcall(Instance.new, "Folder", parent)
        expect(assigned and assignedChild.Parent == parent, "assignment rejected a destroyed parent reference")
        expect(constructed and constructedChild.Parent == parent, "Instance.new rejected a destroyed parent reference")
        expect(parent:FindFirstChild("AssignedChild") == assignedChild, "destroyed parent lost assigned child")
        expect(#parent:GetChildren() == 2, "destroyed parent child registry mismatch")
        assignedChild:Destroy()
        constructedChild:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local axis = Enum.Axis.X
        expect(axis.Name == "X" and axis.Value == 0, "Enum.Axis.X fields mismatch")
        expect(axis.EnumType == Enum.Axis, "Enum.Axis.X EnumType mismatch")
        expect(typeof(axis) == "EnumItem" and tostring(axis) == "Enum.Axis.X", "Enum.Axis.X identity mismatch")
        expect(axis:IsA("Axis"), "Enum.Axis.X failed IsA('Axis')")
        expect(not axis:IsA("EnumItem") and not axis:IsA("X"), "Enum.Axis.X accepted an invalid IsA class")
        expect(Enum.Axis:FromName("X") == axis, "Enum.Axis FromName mismatch")
        expect(Enum.Axis:FromValue(0) == axis, "Enum.Axis FromValue mismatch")
        expect(Enum.Axis:FromName("__missing") == nil, "Enum.Axis accepted an unknown name")
        expect(Enum.Axis:FromValue(-999) == nil, "Enum.Axis accepted an unknown value")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function nearUDim2(label, actual, xScale, xOffset, yScale, yOffset, tolerance)
        near(label .. ".X.Scale", actual.X.Scale, xScale, tolerance)
        near(label .. ".X.Offset", actual.X.Offset, xOffset, tolerance)
        near(label .. ".Y.Scale", actual.Y.Scale, yScale, tolerance)
        near(label .. ".Y.Offset", actual.Y.Offset, yOffset, tolerance)
    end
    local function nearVector2(label, actual, x, y, tolerance)
        near(label .. ".X", actual.X, x, tolerance)
        near(label .. ".Y", actual.Y, y, tolerance)
    end
    local function _testRun()
        local holder = _testOwn(Instance.new("ScreenGui"))
        holder.Name = "MainGui"
        holder.Parent = game:GetService("StarterGui")
        local frame = _testOwn(Instance.new("Frame"))
        frame.Size = UDim2.fromOffset(100, 100)
        frame.Parent = holder
        local path = _testOwn(Instance.new("Path2D"))
        path.Parent = frame
        local zero = UDim2.new()
        local ok, result = pcall(function()
            path:SetControlPoints({
                Path2DControlPoint.new(UDim2.new(0.125, -5, 0, -2), UDim2.new(0, 4, 0, 7), zero),
                Path2DControlPoint.new(UDim2.new(0, -9, 0.1875, 1), zero, UDim2.new(0, 7, 0, 6)),
                Path2DControlPoint.new(UDim2.new(0, 3, 0.25, -8), UDim2.new(0, 4, 0, -2), zero),
                Path2DControlPoint.new(UDim2.new(0, 0, 0, -1), UDim2.new(0, 5, 0, -7), zero),
                Path2DControlPoint.new(UDim2.new(0, -3, 0.25, -6), zero, zero),
            })
            return {
                length = path:GetLength(),
                tangent = path:GetTangentOnCurve(0.699999988079071),
                arcPositionA = path:GetPositionOnCurveArcLength(0.7142857313156128),
                arcPositionB = path:GetPositionOnCurveArcLength(0.8888888955116272),
                arcTangentA = path:GetTangentOnCurveArcLength(0.8666666746139526),
                arcTangentB = path:GetTangentOnCurveArcLength(0.6153846383094788),
                endpoint = path:GetPositionOnCurveArcLength(1),
            }
        end)
        holder:Destroy()
        expect(ok, result)
        near("Path2D length", result.length, 86.37268829345703, 0.00001)
        nearVector2("Path2D tangent", result.tangent, -7.19999885559082, 1.1999969482421875, 0.0000001)
        nearUDim2("Path2D arc A", result.arcPositionA, 0.030102645978331566, 0, -0.01087619736790657, 0, 0.00000005)
        nearUDim2("Path2D arc B", result.arcPositionB, -0.015763826668262482, 0, 0.09509218484163284, 0, 0.00000005)
        nearVector2("Path2D arc tangent A", result.arcTangentA, -3, 20, 0.0000001)
        nearVector2("Path2D arc tangent B", result.arcTangentB, 0.8667373657226563, -35.676513671875, 0.0000001)
        nearUDim2("Path2D endpoint wrap", result.endpoint, 0.07500000298023224, 0, -0.019999999552965164, 0, 0.00000005)
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local folder = _testOwn(Instance.new("Folder"))
        local connection = _testOwn(folder.Changed:Connect(function() end))
        local samples = {
            { folder, "Instance" },
            { CFrame.new(), "CFrame" },
            { UDim2.new(), "UDim2" },
            { Color3.new(), "Color3" },
            { BrickColor.new("Bright red"), "BrickColor" },
            { Enum.Axis.X, "EnumItem" },
            { Enum.Axis, "Enum" },
            { Enum, "Enums" },
            { game.Changed, "RBXScriptSignal" },
            { connection, "RBXScriptConnection" },
        }
        for _, item in ipairs(samples) do
            expect(type(item[1]) == "userdata", item[2] .. " is not userdata")
            expect(typeof(item[1]) == item[2], item[2] .. " typeof mismatch")
        end
        connection:Disconnect()
        folder:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local folder = _testOwn(Instance.new("Folder"))
        expect(getmetatable(game) == "The metatable is locked", "DataModel metatable exposed")
        expect(getmetatable(folder) == "The metatable is locked", "Instance metatable exposed")
        expect(not pcall(setmetatable, folder, {}), "Instance accepted setmetatable")
        folder:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local players = game:GetService("Players")
        local localPlayer = players.LocalPlayer
        expect(typeof(localPlayer) == "Instance" and localPlayer:IsA("Player"), "LocalPlayer missing")
        expect(localPlayer.Parent == players, "LocalPlayer parent mismatch")
        expect(type(localPlayer.UserId) == "number" and localPlayer.UserId > 0, "LocalPlayer UserId invalid")
        expect(table.find(players:GetPlayers(), localPlayer) ~= nil, "LocalPlayer not in GetPlayers")
        expect(type(game.PlaceId) == "number" and game.PlaceId > 0, "PlaceId invalid")
        expect(type(game.JobId) == "string" and #game.JobId > 0, "JobId invalid")
        local camera = workspace.CurrentCamera
        expect(typeof(camera) == "Instance" and camera:IsA("Camera"), "CurrentCamera missing")
        expect(camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0, "ViewportSize invalid")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function failRisky(message)
        _testFailed = true
        error("", 0)
    end
    local function _testRun()
        local before = gcinfo()
        local stash = {}
        for i = 1, 8000 do
            stash[i] = { value = i, extra = { i, i * 2 } }
        end
        local during = gcinfo()
        if not (during > before + 50) then
            failRisky("gc blind to allocation: " .. before .. "->" .. during)
        end
        stash = nil
        local startAt = os.clock()
        local reclaimed = during
        while os.clock() - startAt < 2 do
            task.wait()
            reclaimed = gcinfo()
            if reclaimed < during - 100 then
                break
            end
        end
        if not (reclaimed < during - 100) then
            failRisky("gc did not reclaim: " .. during .. "->" .. reclaimed)
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local DIAGNOSTIC = false
    local _pcall = pcall
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function failRisky(message)
        _testFailed = true
        error("", 0)
    end
    local function _testRun()
        local endpoints = {
            { url = "https://www.cloudflare.com/cdn-cgi/trace", markers = { "h=www.cloudflare.com", "ip=" }, forbid = {} },
            { url = "https://httpbin.org/ip", markers = { "\"origin\"" }, forbid = { "\"ip\":" } },
            { url = "https://api.ipify.org/?format=json", markers = { "\"ip\"" }, forbid = { "origin" } },
        }
        local suspiciousEgress = { "104.16.", "104.17.", "108.162.", "162.158.", "172.64.", "188.114." }
        local latencies = {}
        local answered, accepted = 0, 0
        local networkRisk
        local function noteRisk(message)
            if networkRisk == nil then
                networkRisk = message
            end
        end
        for index, endpoint in ipairs(endpoints) do
            local fetchT0 = os.clock()
            local fetchOk, body = _pcall(function()
                return game:HttpGet(endpoint.url, true)
            end)
            local fetchMs = (os.clock() - fetchT0) * 1000
            if fetchOk then
                answered = answered + (1)
                local matched = type(body) == "string"
                if matched then
                    for _, marker in ipairs(endpoint.markers) do
                        if string.find(body, marker, 1, true) == nil then
                            matched = false
                            break
                        end
                    end
                end
                if matched then
                    for _, bad in ipairs(endpoint.forbid) do
                        if string.find(body, bad, 1, true) ~= nil then
                            matched = false
                            break
                        end
                    end
                end
                if matched then
                    accepted = accepted + (1)
                    latencies[#latencies + 1] = fetchMs
                    if fetchMs <= 6 then
                        noteRisk("http latency unusually low: " .. fetchMs .. " ms")
                    end
                    for _, prefix in ipairs(suspiciousEgress) do
                        if string.find(body, prefix, 1, true) ~= nil then
                            noteRisk("proxy-like egress: " .. prefix)
                            break
                        end
                    end
                    if index == 1 then
                        local tsText = string.match(body, "\nts=([%d%.]+)") or string.match(body, "^ts=([%d%.]+)")
                        local stamp = tsText and tonumber(tsText)
                        if stamp ~= nil then
                            local drift = math.abs(stamp - os.time())
                            if DIAGNOSTIC then
                                print("[ENV-DIAG][NET] trace drift=" .. math.floor(drift) .. "s")
                            end
                            if not (drift < 600) then
                                noteRisk("trace timestamp stale or local clock skew: " .. math.floor(drift) .. "s")
                            end
                        else
                            noteRisk("trace timestamp missing or invalid")
                        end
                    end
                elseif DIAGNOSTIC then
                    if type(body) == "string" then
                        print("[ENV-DIAG][NET] wrong body from " .. endpoint.url .. " : " .. string.sub(body, 1, 80))
                    else
                        print("[ENV-DIAG][NET] non-string body (" .. tostring(type(body)) .. ") from " .. endpoint.url)
                    end
                end
            end
        end
        if answered == 0 then
            return
        end
        expect(accepted > 0, "all endpoints returned foreign content")
        if #latencies >= 3 then
            local lo, hi = math.huge, -math.huge
            for _, value in ipairs(latencies) do
                lo = math.min(lo, value)
                hi = math.max(hi, value)
            end
            if hi - lo < 1 then
                noteRisk("network latencies frozen: " .. math.floor((hi - lo) * 10) / 10 .. "ms span")
            end
        end
        if networkRisk ~= nil then
            failRisky(networkRisk)
        end
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local event = _testOwn(Instance.new("BindableEvent"))
        local sent = setmetatable({ value = 5, list = { 1, 2, 3 } }, { __index = { hidden = true } })
        local received
        local connection = _testOwn(event.Event:Connect(function(argument)
            received = argument
        end))
        event:Fire(sent)
        for _ = 1, 10 do
            if received ~= nil then
                break
            end
            task.wait()
        end
        connection:Disconnect()
        event:Destroy()
        expect(type(received) == "table", "bindable argument not delivered")
        expect(not rawequal(received, sent), "bindable argument was not copied")
        expect(received.value == 5 and #received.list == 3, "bindable copy content mismatch")
        expect(getmetatable(received) == nil and received.hidden == nil, "bindable copy kept metatable")
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function _testRun()
        local root = _testOwn(Instance.new("Folder"))
        root.Name = "A"
        local child = _testOwn(Instance.new("Folder"))
        child.Name = "B"
        child.Parent = root
        expect(child:GetFullName() == "A.B", "GetFullName mismatch")
        root.Archivable = false
        expect(_testOwn(root:Clone()) == nil, "non-archivable instance was cloned")
        root.Archivable = true
        expect(_testOwn(root:Clone()) ~= nil, "archivable instance was not cloned")
        local doomed = _testOwn(Instance.new("Folder"))
        doomed:Destroy()
        expect(not pcall(function()
            doomed.Parent = root
        end), "destroyed instance Parent was not locked")
        expect(doomed.Parent == nil, "destroyed instance was reparented")
        root:Destroy()
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function _testRun()
        expect(Vector3.new(3, 4, 12).Magnitude == 13, "Vector3 magnitude mismatch")
        expect(Vector3.new(2, 3, 4):Dot(Vector3.new(5, 6, 7)) == 56, "Vector3 dot mismatch")
        expect(Vector3.xAxis:Cross(Vector3.yAxis) == Vector3.zAxis, "Vector3 cross mismatch")
        near("Vector3 lerp", (Vector3.zero:Lerp(Vector3.new(20, 40, 60), 0.5) - Vector3.new(10, 20, 30)).Magnitude, 0, 0.0001)
        near("Vector3 unit", (Vector3.new(3, 4, 0).Unit - Vector3.new(0.6, 0.8, 0)).Magnitude, 0, 0.0001)
        near("Vector3 angle", Vector3.xAxis:Angle(Vector3.yAxis), math.pi / 2, 0.0001)
        near("CFrame angles look", (CFrame.Angles(0, math.pi / 2, 0).LookVector - Vector3.new(-1, 0, 0)).Magnitude, 0, 0.0001)
        near("CFrame multiply", ((CFrame.new(10, 20, 30) * CFrame.new(2, 3, 4)).Position - Vector3.new(12, 23, 34)).Magnitude, 0, 0.0001)
        local rotated = CFrame.new(3, 4, 5) * CFrame.Angles(0.3, 0.5, 0.7)
        local restored = rotated * rotated:Inverse()
        near("CFrame inverse position", restored.Position.Magnitude, 0, 0.0001)
        near("CFrame inverse look", (restored.LookVector - Vector3.new(0, 0, -1)).Magnitude, 0, 0.0001)
        near("CFrame lerp", (CFrame.new():Lerp(CFrame.new(20, 40, 60), 0.5).Position - Vector3.new(10, 20, 30)).Magnitude, 0, 0.0001)
        local sample = Vector3.new(3, -7, 9)
        near("CFrame space roundtrip", (rotated:PointToObjectSpace(rotated:PointToWorldSpace(sample)) - sample).Magnitude, 0, 0.0001)
        local components = { rotated:GetComponents() }
        expect(#components == 12 and components[1] == 3 and components[2] == 4 and components[3] == 5, "CFrame components mismatch")
        expect(math.abs(rotated.RightVector:Dot(rotated.UpVector)) < 0.0001, "CFrame orthogonality mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function _testRun()
        local tweenService = game:GetService("TweenService")
        near("easing linear", tweenService:GetValue(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), 0.5, 0.0001)
        near("easing quad", tweenService:GetValue(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), 0.25, 0.0001)
        local tweenInfo = TweenInfo.new(2, Enum.EasingStyle.Quad)
        near("tweeninfo time", tweenInfo.Time, 2, 0.0001)
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function _testRun()
        local blended = Color3.new():Lerp(Color3.new(1, 0.5, 0.25), 0.5)
        near("color lerp r", blended.R, 0.5, 0.0001)
        near("color lerp g", blended.G, 0.25, 0.0001)
        near("color lerp b", blended.B, 0.125, 0.0001)
        local stretched = UDim2.new():Lerp(UDim2.new(1, 100, 1, 200), 0.5)
        near("udim2 lerp scale", stretched.X.Scale, 0.5, 0.0001)
        expect(stretched.X.Offset == 50 and stretched.Y.Offset == 100, "udim2 lerp offsets mismatch")
        local range = NumberRange.new(2, 9)
        expect(range.Min == 2 and range.Max == 9, "numberrange bounds mismatch")
        expect(Enum.Material.Plastic.EnumType == Enum.Material, "enum type link mismatch")
        local rayParams = RaycastParams.new()
        rayParams.IgnoreWater = true
        expect(rayParams.IgnoreWater == true, "raycastparams attribute mismatch")
        local partProbe = _testOwn(Instance.new("Part"))
        partProbe.Size = Vector3.new(3, 4, 5)
        partProbe.CFrame = CFrame.new(7, 8, 9)
        expect((partProbe.Position - Vector3.new(7, 8, 9)).Magnitude < 0.0001, "part position mismatch")
        partProbe:Destroy()
        local raycast = workspace:Raycast(Vector3.new(0, 100000, 0), Vector3.yAxis)
        expect(raycast == nil or typeof(raycast) == "RaycastResult", "raycast result type mismatch")
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function near(label, actual, expected, tolerance)
        if actual ~= actual or math.abs(actual - expected) > tolerance then
            fail(string.format("%s: expected %.17g +/- %.3g, got %.17g", label, expected, tolerance, actual))
        end
    end
    local function _testRun()
        local frozen = table.freeze({ x = 5 })
        local wrote = pcall(function()
            frozen.x = 9
        end)
        expect(not wrote and frozen.x == 5, "table.freeze not enforced")
        local block = buffer.create(8)
        buffer.writeu32(block, 0, 305419896)
        buffer.writef32(block, 4, 1.25)
        expect(buffer.readu32(block, 0) == 305419896, "buffer u32 mismatch")
        near("buffer f32", buffer.readf32(block, 4), 1.25, 0.0001)
        expect(bit32.bxor(0xAA, 0xFF) == 85 and bit32.lshift(1, 8) == 256, "bit32 mismatch")
        expect(math.noise(2.4, 7.3, 1.8) == math.noise(2.4, 7.3, 1.8), "math.noise not deterministic")
        local seeded = Random.new(10923)
        for _ = 1, 32 do
            local roll = seeded:NextInteger(-5, 5)
            expect(roll >= -5 and roll <= 5, "random bounds mismatch")
        end
        local flowThread = coroutine.create(function(x)
            coroutine.yield(x + 3)
            return x * 2
        end)
        local okA, first = coroutine.resume(flowThread, 7)
        local okB, second = coroutine.resume(flowThread)
        expect(okA and okB and first == 10 and second == 14, "coroutine argument flow mismatch")
    end
    _testRun()
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local function fail(message)
        _testFailed = true
        error("", 0)
    end
    local function expect(condition, message)
        if not condition then
            fail(message)
        end
    end
    local function failRisky(message)
        _testFailed = true
        error("", 0)
    end
    local function _testRun()
        local hs = game:GetService("RunService")
        local sawPre, sawHb, sawPost = false, false, false
        local connPre = _testOwn(hs.PreSimulation:Connect(function() sawPre = true end))
        local connHb = _testOwn(hs.Heartbeat:Connect(function() sawHb = true end))
        local connPost = _testOwn(hs.PostSimulation:Connect(function() sawPost = true end))
        local waitStart = os.clock()
        while os.clock() - waitStart < 0.5 and not (sawPre and sawHb and sawPost) do
            task.wait()
        end
        connPre:Disconnect()
        connHb:Disconnect()
        connPost:Disconnect()
        expect(sawHb, "heartbeat phase silent")
        if not (sawPre and sawPost) then
            failRisky("simulation phases missing: pre=" .. tostring(sawPre) .. " post=" .. tostring(sawPost))
        end
    end
    _testRun()
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local _cframe = CFrame
    local _game = game
    local _pcall = pcall
    local _players = _game:GetService("Players")
    local _rawequal = rawequal
    local _runService = _game:GetService("RunService")
    local _task = task
    local _taskWait = _task.wait
    local _type = type
    local _typeof = typeof
    local _vector3 = Vector3
    local function _testRun()
        if _typeof(_game) ~= "Instance" then
            return false
        end
        if not _rawequal(_game:GetService("Players"), _players) then
            return false
        end
        if not _rawequal(_game:GetService("RunService"), _runService) then
            return false
        end
        if _typeof(_vector3.new(1, 2, 3)) ~= "Vector3" then
            return false
        end
        if _typeof(_cframe.new()) ~= "CFrame" then
            return false
        end
        if _type(_pcall) ~= "function" or _type(_taskWait) ~= "function" then
            return false
        end
        return true
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local _pairs = pairs
    local _rawequal = rawequal
    local _rawget = rawget
    local _rawset = rawset
    local _type = type
    local function _testRun()
        local key = {}
        local value = {}
        local sample = {}
        _rawset(sample, key, value)
        return _rawequal(_rawget(sample, key), value)
            and _type(sample) == "table"
            and _type(_pairs(sample)) == "function"
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local _error = error
    local _pcall = pcall
    local function _testRun()
        local okValue, value = _pcall(function()
            return "v1"
        end)
        local okError = _pcall(function()
            _error("e1", 0)
        end)
        return okValue == true and value == "v1" and okError == false
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local _instance = Instance
    local _instanceNew = _instance.new
    local _pcall = pcall
    local function _testRun()
        local root, part, attachment, link, clone
        local ok, result = _pcall(function()
            root = _testOwn(_instanceNew("Model"))
            part = _testOwn(_instanceNew("Part"))
            part.Name = "Handle"
            part.Parent = root
            attachment = _testOwn(_instanceNew("Attachment"))
            attachment.Name = "GripAttachment"
            attachment.Parent = part
            link = _testOwn(_instanceNew("ObjectValue"))
            link.Name = "Target"
            link.Value = attachment
            link.Parent = root
            root:SetAttribute("Id", 31415)
            clone = _testOwn(root:Clone())
            if clone == nil or clone == root then
                return false
            end
            if clone:GetAttribute("Id") ~= 31415 then
                return false
            end
            root:SetAttribute("Id", 27182)
            if clone:GetAttribute("Id") ~= 31415 then
                return false
            end
            local clonedAttachment = clone:FindFirstChild("GripAttachment", true)
            local clonedLink = clone:FindFirstChild("Target")
            return clonedAttachment ~= nil
                and clonedLink ~= nil
                and clonedAttachment ~= attachment
                and clonedLink.Value == clonedAttachment
        end)
        if clone then _pcall(function() clone:Destroy() end) end
        if root then _pcall(function() root:Destroy() end) end
        return ok == true and result == true
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local _enum = Enum
    local _instance = Instance
    local _instanceNew = _instance.new
    local _pcall = pcall
    local function _testRun()
        local folder = nil
        local part = nil
        local ok, invalidPropertySucceeded, readonlyPropertySucceeded, enumWriteSucceeded = _pcall(function()
            folder = _testOwn(_instanceNew("Folder"))
            part = _testOwn(_instanceNew("Part"))
            local invalidOK = _pcall(function()
                folder.__AT_NoSuchProperty_819237 = true
            end)
            local classOK = _pcall(function()
                part.ClassName = "Tool"
            end)
            local enumOK = _pcall(function()
                _enum.Material.Plastic.Name = "Metal"
            end)
            return invalidOK, classOK, enumOK
        end)
        if part then _pcall(function() part:Destroy() end) end
        if folder then _pcall(function() folder:Destroy() end) end
        return ok == true and invalidPropertySucceeded == false
                        and readonlyPropertySucceeded == false and enumWriteSucceeded == false
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOk = _testPcall(function()
    local _game = game
    local _httpService = _game:GetService("HttpService")
    local function _testRun()
        local source = {
            active = true,
            id = 42,
            nested = { name = "line1\nline2" },
            numbers = { 2, 4, 8 },
        }
        local decoded = _httpService:JSONDecode(_httpService:JSONEncode(source))
        return decoded.active == true
            and decoded.id == 42
            and decoded.nested.name == "line1\nline2"
            and #decoded.numbers == 3
            and decoded.numbers[2] == 4
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local _instance = Instance
    local _instanceNew = _instance.new
    local _pcall = pcall
    local _task = task
    local _taskDefer = _task.defer
    local _taskSpawn = _task.spawn
    local _taskWait = _task.wait
    local function _testRun()
        local folder = nil
        local connection = nil
        local event = nil
        local eventConnection = nil
        local ok, result = _pcall(function()
            folder = _testOwn(_instanceNew("Folder"))
            local changes = 0
            connection = _testOwn(folder:GetPropertyChangedSignal("Name"):Connect(function()
                changes = changes + 1
            end))
            folder.Name = "Item1"
            folder.Name = "Item2"
            event = _testOwn(_instanceNew("BindableEvent"))
            local fired = 0
            eventConnection = _testOwn(event.Event:Connect(function()
                fired = fired + 1
            end))
            for _ = 1, 4 do
                event:Fire()
            end
            local scheduled = 0
            _taskDefer(function() scheduled = scheduled + 1 end)
            _taskSpawn(function()
                scheduled = scheduled + 10
                _taskDefer(function() scheduled = scheduled + 100 end)
            end)
            for _ = 1, 12 do
                if changes > 0 and fired == 4 and scheduled >= 111 then
                    break
                end
                _taskWait()
            end
            return changes > 0 and fired == 4 and scheduled >= 111
        end)
        if connection then _pcall(function() connection:Disconnect() end) end
        if eventConnection then _pcall(function() eventConnection:Disconnect() end) end
        if event then _pcall(function() event:Destroy() end) end
        if folder then _pcall(function() folder:Destroy() end) end
        return ok == true and result == true
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end


do
local function b()
    if type(error) == "function" then
        error("dtc", 0)
    end
    local s = "x"
    s:dtc()
end
local _testPcall = pcall
local _testFailed = false
local _testDone = false
local _testOwned = {}
local _testTypeof = typeof
local function _testOwn(value)
    if value ~= nil then
        local kind = _testTypeof(value)
        if kind == "Instance" or kind == "RBXScriptConnection" then
            _testOwned[#_testOwned + 1] = { value, kind }
        end
    end
    return value
end
local _testOk = _testPcall(function()
    local _pcall = pcall
    local _game = game
    local _runService = _game:GetService("RunService")
    local _task = task
    local _taskWait = _task.wait
    local function _testRun()
        local connection = nil
        local heartbeatSeen = false
        local ok, result = _pcall(function()
            connection = _testOwn(_runService.Heartbeat:Connect(function()
                heartbeatSeen = true
            end))
            for _ = 1, 12 do
                if heartbeatSeen then
                    break
                end
                _taskWait()
            end
            return heartbeatSeen
        end)
        if connection then _pcall(function() connection:Disconnect() end) end
        return ok == true and result == true
    end
    local result = _testRun()
    if result ~= true then
        _testFailed = true
    end
    _testDone = true
end)
for index = #_testOwned, 1, -1 do
    local entry = _testOwned[index]
    local function release()
        if entry[2] == "Instance" then
            entry[1]:Destroy()
        else
            entry[1]:Disconnect()
        end
    end
    local cleaned = _testPcall(release)
    if cleaned ~= true then
        cleaned = _testPcall(release)
    end
    if cleaned ~= true then
        _testFailed = true
    end
end
if _testOk ~= true or _testDone ~= true or _testFailed then
    b()
    return
end
print("ud")
end
