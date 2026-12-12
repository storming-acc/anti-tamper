-- allpaths.luau — try every known method to resolve the current full path,
-- report which ones worked and what value each returned.

local results = {}
local function p(...) print("[allpaths]", ...) end

local function record(method, fn)
    local ok, value = pcall(fn)
    results[#results + 1] = { method = method, ok = ok, value = value }
    return ok, value
end

local function fn(name)
    if type(rawget(_G, name)) == "function" then return _G[name] end
    if type(getgenv) == "function" then
        local g = getgenv()
        if type(g) == "table" and type(g[name]) == "function" then return g[name] end
    end
    if type(getrenv) == "function" then
        local r = getrenv()
        if type(r) == "table" and type(r[name]) == "function" then return r[name] end
    end
end

local function sh(cmd)
    if type(io) == "table" and type(io.popen) == "function" then
        local ok, h = pcall(io.popen, cmd)
        if ok and h then
            local out = h:read("*a") or ""
            h:close()
            return (out:gsub("%s+$", ""))
        end
    end
    if type(os) == "table" and type(os.execute) == "function" then
        local tmp = "allpaths_sh_tmp_" .. tostring(math.random(100000, 999999))
        local ok = pcall(os.execute, cmd .. ' > "' .. tmp .. '" 2>&1')
        if ok then
            local rf, data = fn("readfile"), nil
            if rf then
                local ok2, d = pcall(rf, tmp)
                if ok2 then data = d end
            end
            if data == nil and type(io) == "table" and type(io.open) == "function" then
                local f = io.open(tmp, "rb")
                if f then data = f:read("*a"); f:close() end
            end
            if rf then pcall(fn("delfile"), tmp) end
            if type(os) == "table" and type(os.remove) == "function" then
                pcall(os.remove, tmp)
            end
            if data then return (data:gsub("%s+$", "")) end
        end
    end
    return nil
end

-- ─────────────────────────────────────────────────────────────
-- 1. ENVIRONMENT VARIABLES
-- ─────────────────────────────────────────────────────────────
for _, k in ipairs({
    "PWD", "CD", "TEMP", "TMP", "TMPDIR",
    "HOME", "USERPROFILE", "APPDATA", "LOCALAPPDATA",
    "HOMEDRIVE", "HOMEPATH", "USERNAME",
}) do
    record("os.getenv(" .. k .. ")", function()
        if type(os) ~= "table" or type(os.getenv) ~= "function" then
            error("os.getenv not available")
        end
        return os.getenv(k)
    end)
end

-- ─────────────────────────────────────────────────────────────
-- 2. SHELL COMMANDS
-- ─────────────────────────────────────────────────────────────
for _, cmd in ipairs({
    "pwd",
    "cd",
    "cmd /c cd",
    "cmd /c echo %cd%",
    "echo %cd%",
    "echo $PWD",
    "chdir",
    "sh -c pwd",
}) do
    record("sh(" .. cmd .. ")", function()
        local v = sh(cmd)
        if v == nil then error("blocked") end
        return v
    end)
end

-- ─────────────────────────────────────────────────────────────
-- 3. arg TABLE
-- ─────────────────────────────────────────────────────────────
for i = -3, 5 do
    record("arg[" .. i .. "]", function()
        if type(arg) ~= "table" then error("arg not available") end
        return arg[i]
    end)
end
record("#arg", function()
    if type(arg) ~= "table" then error("arg not available") end
    return tostring(#arg)
end)

-- ─────────────────────────────────────────────────────────────
-- 4. GLOBALS _FILE / _DIR / _SOURCE
-- ─────────────────────────────────────────────────────────────
record("_FILE", function() return _FILE end)
record("_DIR",  function() return _DIR  end)
record("_SOURCE", function() return rawget(_G, "_SOURCE") end)
record("_SCRIPT", function() return rawget(_G, "_SCRIPT") end)

-- ─────────────────────────────────────────────────────────────
-- 5. STACK INTROSPECTION (Luau debug.info + Lua debug.getinfo)
-- ─────────────────────────────────────────────────────────────
if type(debug) == "table" and type(debug.info) == "function" then
    for level = 0, 5 do
        record("debug.info(" .. level .. ", 's')", function() return debug.info(level, "s") end)
        record("debug.info(" .. level .. ", 'l')", function() return debug.info(level, "l") end)
        record("debug.info(" .. level .. ", 'sl')", function() return debug.info(level, "sl") end)
    end
    record("debug.traceback()", function()
        return debug.traceback("", 1):sub(1, 400)
    end)
end
if type(debug) == "table" and type(debug.getinfo) == "function" then
    for level = 1, 5 do
        record("debug.getinfo(" .. level .. ").source", function()
            local info = debug.getinfo(level)
            if type(info) ~= "table" then error("not a table") end
            return info.source
        end)
        record("debug.getinfo(" .. level .. ").short_src", function()
            local info = debug.getinfo(level)
            if type(info) ~= "table" then error("not a table") end
            return info.short_src
        end)
    end
end

-- ─────────────────────────────────────────────────────────────
-- 6. EXECUTOR PATH HELPERS (multiple call signatures)
-- ─────────────────────────────────────────────────────────────
for _, name in ipairs({
    "getworkspace", "getscriptpath", "getscriptfolder",
    "getexecutionpath", "getcustomasset", "getexecutorname",
    "identifyexecutor",
}) do
    local f = fn(name)
    if f then
        record(name .. "()",     function() return f()    end)
        record(name .. "(1)",    function() return f(1)   end)
        record(name .. "(nil)",  function() return f(nil) end)
        record(name .. "('')",   function() return f("")  end)
    end
end

-- ─────────────────────────────────────────────────────────────
-- 7. MODULE process APIs (Lune / Lute / Zune)
-- ─────────────────────────────────────────────────────────────
for _, mod in ipairs({ "@lune/process", "@lute/process", "@zune/process" }) do
    record("require(" .. mod .. ").cwd", function()
        local ok, pr = pcall(require, mod)
        if not ok then error("module not available") end
        if type(pr) ~= "table" then error("not a table") end
        return pr.cwd
    end)
    record("require(" .. mod .. ").env.PWD", function()
        local ok, pr = pcall(require, mod)
        if not ok or type(pr) ~= "table" or type(pr.env) ~= "table" then
            error("env not available")
        end
        return pr.env.PWD
    end)
end

-- ─────────────────────────────────────────────────────────────
-- 8. UNIQUE-FILE TRICK — write a file, then find where it landed
-- ─────────────────────────────────────────────────────────────
local writefile = fn("writefile")
local readfile  = fn("readfile")
local listfiles = fn("listfiles")
local isfolder  = fn("isfolder")
local uniq = "_allpaths_probe_"
    .. tostring(os and os.time and os.time() or 0)
    .. "_" .. tostring(math.random(100000, 999999)) .. ".txt"

record("write + shell(dir /s /b)", function()
    if not writefile then error("writefile not available") end
    writefile(uniq, "probe")
    local out = sh('cmd /c dir /s /b "' .. uniq .. '" 2>nul')
    if out == nil or out == "" then
        out = sh('find / -name "' .. uniq .. '" 2>/dev/null')
    end
    if out == nil or out == "" then error("not found by shell") end
    return out
end)

record("write + shell(find /)", function()
    local out = sh('find / -name "' .. uniq .. '" 2>/dev/null')
    if out == nil or out == "" then error("not found by find") end
    return out
end)

record("write + listfiles(recursive walk)", function()
    if not listfiles then error("listfiles not available") end
    local function find_in(dir, target, depth)
        depth = depth or 0
        if depth > 6 then return nil end
        local ok, res = pcall(listfiles, dir)
        if not ok or type(res) ~= "table" then return nil end
        for _, e in ipairs(res) do
            local full = (e:sub(1, #dir) == dir) and e or (dir .. "/" .. e)
            if full:match(target .. "$") then return full end
            if isfolder and isfolder(full) then
                local hit = find_in(full, target, depth + 1)
                if hit then return hit end
            end
        end
        return nil
    end
    for _, start in ipairs({ ".", "..", "../..", "/" }) do
        local hit = find_in(start, uniq)
        if hit then return hit end
    end
    error("not found in listfiles tree")
end)

-- Cleanup probe file
local df = fn("delfile")
if df then pcall(df, uniq) end
if type(os) == "table" and type(os.remove) == "function" then
    pcall(os.remove, uniq)
end

-- ─────────────────────────────────────────────────────────────
-- CLASSIFICATION
-- ─────────────────────────────────────────────────────────────
local function classify(v)
    if type(v) ~= "string" then return "BAD" end
    local s = v:gsub("%s+$", ""):gsub("^\r?\n", "")
    if s == "" then return "BAD" end
    if s:sub(1, 5) == "<err:"  then return "BAD" end
    if s:sub(1, 5) == "<bloc"  then return "BAD" end
    if s == "nil" or s == "true" or s == "false" then return "BAD" end
    if s:match("^/") or s:match("^%a:[/\\]") or s:match("^\\\\") then return "FULL" end
    if s:match("[/\\]") or s == "." or s == ".." then return "REL" end
    return "OTHER"
end

-- ─────────────────────────────────────────────────────────────
-- PRINT — ALL RESULTS (verbose)
-- ─────────────────────────────────────────────────────────────
p("")
p("═══════════ ALL RESULTS (verbose) ═══════════")
for _, r in ipairs(results) do
    local label = r.ok and "OK  " or "FAIL"
    local tag   = classify(r.value)
    local shown
    if type(r.value) == "string" then
        shown = r.value:gsub("%s+$", ""):gsub("\r?\n", " ⏎ "):sub(1, 200)
    else
        shown = tostring(r.value):sub(1, 200)
    end
    p(("%-4s %-4s %-42s = %s"):format(label, tag, r.method, shown))
end

-- ─────────────────────────────────────────────────────────────
-- PRINT — WORKING PATHS (deduplicated, full first)
-- ─────────────────────────────────────────────────────────────
p("")
p("═══════════ WORKING PATHS (full & relative, deduped) ═══════════")

local fullSeen, fullCount = {}, 0
local relSeen,  relCount  = {}, 0

for _, r in ipairs(results) do
    local tag = classify(r.value)
    if tag == "FULL" then
        local key = r.value:gsub("%s+$", "")
        if not fullSeen[key] then
            fullSeen[key] = true
            fullCount = fullCount + 1
            p(("FULL %2d. %-40s -> %s"):format(fullCount, r.method, key))
        end
    elseif tag == "REL" then
        local key = r.value:gsub("%s+$", "")
        if not relSeen[key] then
            relSeen[key] = true
            relCount = relCount + 1
            p(("REL  %2d. %-40s -> %s"):format(relCount, r.method, key))
        end
    end
end

if fullCount == 0 then
    p("")
    p("⚠  NO FULL (absolute) PATHS FOUND — only relative or non-path values.")
end
if fullCount == 0 and relCount == 0 then
    p("")
    p("⚠  NO PATHS OF ANY KIND FOUND — the sandbox blocks every method.")
else
    p("")
    p(("SUMMARY: %d absolute path(s), %d relative path(s) discovered."):format(fullCount, relCount))
    if fullCount > 0 then
        local firstFull
        for _, r in ipairs(results) do
            if classify(r.value) == "FULL" then firstFull = r.value; break end
        end
        p("BEST GUESS  : " .. firstFull)
    end
end

p("")
p("═══════════ DONE ═══════════")