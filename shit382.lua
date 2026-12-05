local PROTECTED_BUILTINS = {
    getmetatable, setmetatable, tonumber, tostring, rawset, rawget, select,
    xpcall, assert, error, pcall, type, next, getfenv, setfenv, typeof,

    string.gmatch, string.format, string.match, string.find,
    string.char, string.byte, string.gsub, string.sub, string.rep,
    string.unpack, string.pack,

    table.concat, table.insert,

    coroutine.isyieldable, coroutine.running, coroutine.create,
    coroutine.status, coroutine.yield, coroutine.close,

    debug.info, debug.traceback, load,
}

local function punish_vm(vm)
    -- Recovered exact bound.
    local limit = 1610625064

    -- Simplified representation of the VM's CPU/time bomb. The real worker
    -- repeatedly performs byte/word transforms and nested VM operations.
    local state = 0
    for i = 0, limit do
        state = bit32.bxor(state, i)
    end

    -- The real chain then corrupts a VM opcode/dispatch slot so a later
    -- dispatcher comparison attempts number < table.
    vm.dispatch[vm.poison_slot] = {}
end

local function expect_native_setfenv_failure(target)
    local ok, message = pcall(setfenv, target, {})
    if ok then
        return false
    end

    return message == "'setfenv' cannot change environment of given object"
end

local function validate_native_metadata(target, expected)
    -- Luau contract used by the protection.
    local source, line, name, arity, is_vararg, identity =
        debug.info(target, "slnaf")

    if type(target) ~= "function" then
        return false
    end
    if source ~= expected.source then
        return false
    end
    if line ~= -1 then
        return false
    end
    if name ~= expected.name then
        return false
    end
    if arity ~= expected.arity then
        return false
    end
    if is_vararg ~= expected.is_vararg then
        return false
    end
    if identity ~= target then
        return false
    end

    return true
end

local function validate_invalid_stack_levels()
    local function handler(err)
        return err
    end

    local ok_getfenv = xpcall(getfenv, handler, -7106)
    if ok_getfenv then
        return false
    end

    local ok_setfenv = xpcall(setfenv, handler, -15302)
    if ok_setfenv then
        return false
    end

    return true
end

local function validate_malformed_error_semantics(test_cases)
    for _, case in ipairs(test_cases) do
        -- Each case intentionally causes both the target call and/or the
        -- error handler to fail, then compares exact Luau propagation,
        -- argument reporting, error type/equality, and nested-handler behavior.
        local observed = case.run()
        if not case.matches_luau_contract(observed) then
            return false
        end
    end

    return true
end

local function run_outer_antitamper(vm, metadata_contracts, error_cases)
    if type(debug) ~= "table" or type(debug.info) ~= "function" then
        error("The debug library is required on Luau platforms. Please open a support ticket.")
    end

    for index, target in ipairs(PROTECTED_BUILTINS) do
        if not expect_native_setfenv_failure(target) then
            punish_vm(vm)
            return false
        end

        if not validate_native_metadata(target, metadata_contracts[index]) then
            punish_vm(vm)
            return false
        end
    end

    if not validate_invalid_stack_levels() then
        punish_vm(vm)
        return false
    end

    if not validate_malformed_error_semantics(error_cases) then
        punish_vm(vm)
        return false
    end

    return true
end

-- Recovered second-stage entry. This is a one-run guard, not anti-tamper.
local function inner_payload_entry()
    local genv = getgenv()

    if genv.moonlighthub_egg_v8 then
        return
    end

    -- Exact mismatch recovered from the VM.
    genv.moonlighthub_egg_v1 = true

    -- Normal Roblox Moonlight Hub payload follows:
    -- UI construction, egg farming, ESP/noclip, inventory polling,
    -- CollectVirtualEgg remote calls, and optional public-server hopping.
end

return {
    run_outer_antitamper = run_outer_antitamper,
    inner_payload_entry = inner_payload_entry,
}
