

local SAFE_MODE = true -- Set to false to enable original freeze/kick/writefile side effects

local env = getfenv and getfenv() or _ENV
local function checkPrintIntegrity()
    if not getfenv or not print then
        return true
    end
    local ok, fnEnv = pcall(getfenv, print)
    if ok and type(fnEnv) == "table" then
        if print ~= fnEnv.print then
            return false, "print ~= getfenv(print).print (print hooked/wrapped)"
        end
    end
    return true
end
local function checkGlobalMetatable()
    if getmetatable and _G ~= nil then
        if getmetatable(_G) ~= nil then
            return false, "getmetatable(_G) is non-nil (env-spy/metatable hook detected)"
        end
    end
    return true
end

local integritySentinel = 5342 -- Sent in F33 auth payload; mutated to 3123 on tamper
local flagged = false
local detections = {}

local function triggerTamper(tag, delaySeconds)
    flagged = true
    integritySentinel = 3123
    table.insert(detections, { tag = tag, delaySeconds = delaySeconds })

    if SAFE_MODE then
        return
    end

    -- F37 -> F38: Delayed infinite busy-loop client freeze
    if task and task.delay then
        task.delay(delaySeconds, function()
            while true do end
        end)
    end

    -- F37 -> F39: Write detection tag ("l1" / "l2" / "l4") to dbg.txt
    if writefile then
        pcall(function()
            writefile("dbg.txt", tag)
        end)
    end
end

local SKIP_TOSTRING_EXECUTORS = {
    Delta    = true,
    Velocity = true,
    Hydrogen = true,
    Xeno     = true,
    Solara   = true,
    Cryptic  = true,
    SkibX    = true,
    Pluto    = true,
    Real     = true,
    Basalt   = true,
}

local function checkLoadstringToStringTrap()
    local execName = identifyexecutor and identifyexecutor() or nil
    if execName and SKIP_TOSTRING_EXECUTORS[execName] then
        return true
    end
    local ls = loadstring or load
    if ls then
        pcall(function()
            ls(setmetatable({}, {
                __tostring = function()
                    triggerTamper("l1", 25)
                end,
            }))
        end)
    end
    return not flagged
end

local function checkLoadstringHooked()
    local ls = loadstring or load
    if isfunctionhooked and ls then
        if isfunctionhooked(ls) then
            triggerTamper("l2", 10)
            return false
        end
    end
    return true
end

local function checkLoadstringNewCClosure()
    local ls = loadstring or load
    if isnewcclosure and ls then
        if isnewcclosure(ls) then
            triggerTamper("l4", 10)
            return false
        end
    end
    return true
end

local function mixSessionTokenF32(token)
    local x = token * 173 + 91827364
    x = 181 * x + 192837465
    x = x * 191 + 564738291
    return x
end

local function buildPayloadSandbox(origEnv, nativeRequest, consts, sessionMeta)
    local httpClone = {}
    if type(origEnv.http) == "table" then
        for k, v in pairs(origEnv.http) do
            httpClone[k] = v
        end
    end
    httpClone.request = nativeRequest

    local sandbox = {
        request            = nativeRequest,
        http_request       = nativeRequest,
        http               = httpClone,
        nativeRequest      = nativeRequest,
        consts             = consts,
        ["78c2720d864f3b30"] = sessionMeta,
    }

    return setmetatable(sandbox, {
        __index = origEnv,
        __newindex = function(t, k, v)
            -- F34: Keep protected keys local to sandbox; forward other writes to origEnv
            if k == "78c2720d864f3b30" or k == "consts" then
                rawset(t, k, v)
            else
                origEnv[k] = v
            end
        end,
    })
end

local function enforceSessionEnd(reason)
    local msg = tostring(reason):sub(1, 200)
    if SAFE_MODE then
        return msg
    end

    pcall(function()
        if task and task.delay then
            task.delay(12, function()
                while true do end
            end)
        end
    end)

    pcall(function()
        if task and task.spawn then
            task.spawn(function()
                for _ = 1, 48 do
                    pcall(function()
                        local prompt = game:GetService("CoreGui").RobloxPromptGui.promptOverlay.ErrorPrompt
                        prompt.TitleFrame.ErrorTitle.Text = "Session ended"
                        prompt.MessageArea.ErrorFrame.ErrorMessage.Text = msg
                    end)
                    task.wait(0.25)
                end
            end)
        end
    end)

    pcall(function()
        game:GetService("Players").LocalPlayer:Kick(msg)
    end)

    while true do
        coroutine.yield()
    end
end

local function runAllChecks()
    local ok1, err1 = checkPrintIntegrity()
    if not ok1 then
        print("[FAIL] Check 1 (print integrity):", err1)
        return false
    end
    print("[PASS] Check 1 (print integrity)")

    local ok2, err2 = checkGlobalMetatable()
    if not ok2 then
        print("[FAIL] Check 2 (_G metatable):", err2)
        return false
    end
    print("[PASS] Check 2 (_G metatable)")

    checkLoadstringToStringTrap()
    checkLoadstringHooked()
    checkLoadstringNewCClosure()

    if flagged then
        for _, d in ipairs(detections) do
            print(string.format("[FAIL] Tamper triggered: tag=%s, delay=%ds, sentinel=%d",
                d.tag, d.delaySeconds, integritySentinel))
        end
        if not SAFE_MODE then
            -- F28 B145: Immediate infinite busy-loop freeze when flagged
            while true do end
        end
        return false
    end

    print(string.format("[PASS] Checks 3-5 (loadstring integrity) | sentinel=%d", integritySentinel))
    return true
end

runAllChecks()
