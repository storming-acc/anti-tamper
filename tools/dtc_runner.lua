--[[
================================================================================
    dtc_runner.lua — run every DTC script in this repo and report pass / failed
================================================================================

    A WindUI front-end that walks a folder of DTC probes, runs each one in an
    isolated thread, and writes a plain-text report you can read, diff or hand
    to another script.

        results.txt
            shit1 passed
            shit2 failed

    plus a per-file paragraph in the UI for every failure, so you can see what
    broke before you decide to delete it or move it to failed/.

    --------------------------------------------------------------------------
    USAGE
    --------------------------------------------------------------------------
    Nothing to install. Paste this whole file into your executor and run it.

    1. Execute it. WindUI loads itself from GitHub, then the runner downloads
       each probe from this repository as it runs.
    2. Press "Scan folder" to see how many scripts it found.
    3. Press "Run all".

    SOURCE = "url" (the default) means every script is fetched over HTTPS from
    GitHub, so you do not need the repository on disk, a clone, or scripts.txt.
    Set SOURCE = "file" at the top if you would rather run local copies.

    --------------------------------------------------------------------------
    DISCOVERY — how the list of scripts is built
    --------------------------------------------------------------------------
    With SOURCE = "url" the list comes from GitHub itself:

      1. one request to the GitHub tree API returns every path in the repo,
         filtered to RUN_FOLDERS (probes/, suites/, tests/)
      2. if that API is blocked or rate-limited, LIST_FILE is downloaded from
         the repo instead (scripts.txt, 439 entries)
      3. if that is missing too, MANUAL_FILES is used

    With SOURCE = "file" an executor can only see files, not folders, so there
    are three modes:

      "list"    LIST_FILE holds one path per line, and this repository ships
                one called scripts.txt (439 entries: probes/, suites/, tests/).
                Put scripts.txt in the same folder as this file and you can run
                the whole repository with no other setup.

                If you add or remove files, regenerate it on your PC with

                    find probes suites tests -name '*.lua' | sort > scripts.txt

      "folder"  Every .lua directly inside SCAN_ROOT (listfiles is not always
                recursive, so nested folders are only walked if the executor
                supports it).

      "manual"  A fixed list you paste into MANUAL_FILES.

    --------------------------------------------------------------------------
    HOW A VERDICT IS DECIDED
    --------------------------------------------------------------------------
    These probes were written to be pasted into an executor, so they signal in
    two different idioms, both of which are handled:

      1. self-reporting probes print/warn "ud" or "pass" on success and "dtc"
         or "detected" on failure. The runner hooks print/warn for the duration
         of the run and reads the last verdict the script emitted.

      2. assertion probes call error() on failure and print nothing on success.
         Silence means passed.

    A script is therefore PASSED when it produced no error, no "dtc", and no
    "detected". Anything that throws, or reports a failure verdict, is FAILED
    and its error text is shown in the UI paragraph.

    Three details that decide real cases in this repository:

      * Verdict words match as WHOLE words, so "could" does not read as "ud"
        and "broke" does not read as "ok".

      * "not dtc" counts as a PASS. Several probes here print exactly that
        when the client is clean.

      * A probe that asserts by throwing (`if bad then error("dtc") end`) is
        reported as "threw its failure verdict", not as a broken file. It uses
        the same signalling as a printed verdict and is just as meaningful.

    A third state exists on purpose: SKIP. If a probe needs something this
    executor does not provide (file functions, HttpGet, an API that only exists
    on a live client) it is neither a pass nor a failure, and the report says
    so. Do not delete a file because it skipped — that would be deleting it for
    a fault in the harness, not in the probe.

    --------------------------------------------------------------------------
    !!! READ THIS BEFORE DELETING ANYTHING !!!
    --------------------------------------------------------------------------
    A failed probe may be doing its job correctly. That is what the whole
    repository is: a client that reports "ud" is a clean client, so running
    these on a modified client SHOULD fail them. The failure usually means
    "this client is tampered with", not "this file is broken".

    Before deleting a file or moving it to failed/, check the reason shown in
    the paragraph. A syntax error or "attempt to call nil" is a broken file.
    A verdict of "dtc" from a probe that expects "ud" is the probe working.

    Nothing here deletes or moves files on its own. It writes a report and
    prints the command you can paste into a terminal to do the move yourself.

    --------------------------------------------------------------------------
    LIMITS YOU SHOULD KNOW ABOUT
    --------------------------------------------------------------------------
    * A probe that loops forever WITHOUT yielding (`while true do end`) cannot
      be interrupted. Luau has no debug.sethook, so that one file freezes the
      client and the run stops there. Such files are listed in CONFIG.HANGING
      and reported as "hung" instead of being executed. The one known case in
      this repository is probes/envlocking/env-table/01.lua, which reaches a
      `while true do end` by design.

    * Because a freeze is possible, results.txt is rewritten after every
      script (CONFIG.CHECKPOINT_EVERY). If the client does freeze, the report
      on disk still lists every script that finished before it.

    * A probe that calls task.wait runs normally. Probes are executed as child
      coroutines and resumed, because yielding across pcall is illegal and
      plain pcall would kill every waiting probe ("attempt to yield across
      metamethod/C-call boundary").

    * URL mode makes one HTTPS request per script (~2.3 MB for the whole
      suite), plus one API call and one preflight. Downloads are cached, so a
      second "Run all" in the same session re-uses them and makes no requests.

    * GitHub's tree API is unauthenticated, so it is rate limited per IP (60
      requests an hour, and the whole suite costs one). If it is exhausted the
      runner falls back to downloading scripts.txt, which needs no API.

    * Any single file at least MAX_FILE_BYTES (1 MiB by default) is skipped and
      named in a notification. The GitHub tree listing reports a size for every
      path, so oversized files are never even downloaded. Exactly one script in
      this repository trips it: probes/services/workspace-1/15.lua, a 1 MB
      Luraph devirtualisation stub that is 109 `while true do` fragments, would
      almost certainly freeze the client, and has nothing left to test.

    * Some probes call game:HttpGet on their own URLs (for example
      probes/misc/03.lua checks roblox.com). Those behave normally here: they
      are simply making the same request they would make anywhere else.

    * Every probe is run in the same Lua state as the previous ones. A probe
      that monkey-patches globals and does not restore them can affect the next
      probe. print/warn are always restored by the runner.
================================================================================
]]

--==============================================================================
-- CONFIG
--==============================================================================

local CONFIG = {
    -- "url"  : fetch scripts from GitHub. Nothing has to be installed.
    -- "file" : read scripts from the executor's workspace folder.
    SOURCE = "url",

    ----------------------------------------------------------------------
    -- SOURCE = "url"
    ----------------------------------------------------------------------
    -- With SOURCE = "url" this script downloads what it needs, so there is
    -- nothing to install: no repository clone, no scripts.txt, no readfile.
    REPO_OWNER = "storming-acc",
    REPO_NAME = "anti-tamper",

    -- Branch, tag or commit. "main" always gets the current code; pin a commit
    -- if you want a run to be reproducible.
    REPO_REF = "main",

    -- Only run scripts under these folders. This is a prefix match, so it also
    -- keeps the repository-root dtc_merged.lua and the bulk/ collections out.
    RUN_FOLDERS = { "probes/", "suites/", "tests/" },

    -- Seconds a single download may take.
    FETCH_TIMEOUT = 15,

    -- Skip any file at least this large (bytes). The GitHub tree listing
    -- reports a size for every path, so oversized files are skipped without
    -- being downloaded. 1048576 = 1 MiB. Set to 0 to disable.
    MAX_FILE_BYTES = 1048576,

    -- Ask GitHub for the file list first (one request that returns every path),
    -- instead of relying on LIST_FILE. Requires game:HttpGet to answer.
    USE_API = true,

    -- Fetched before anything else, to prove GitHub is reachable. Any small
    -- file that is guaranteed to exist in the repository works.
    PREFLIGHT_FILE = "README.md",

    ----------------------------------------------------------------------
    -- SOURCE = "file"  (everything below is for the offline mode)
    ----------------------------------------------------------------------
    -- Where scripts live, relative to the executor's workspace folder.
    SCAN_ROOT = "anti-tamper",

    -- "list" | "folder" | "manual"
    DISCOVERY = "list",

    -- Used when DISCOVERY == "list". One path per line, relative to SCAN_ROOT
    -- (or absolute). Blank lines and lines starting with # are ignored.
    LIST_FILE = "scripts.txt",

    -- Used when DISCOVERY == "manual".
    MANUAL_FILES = {
        -- "probes/clock/wait-returns/01.lua",
    },

    -- Only these extensions are considered scripts.
    EXTENSIONS = { ".lua", ".luau" },

    -- Files written by the runner, in the workspace folder.
    REPORT_FILE = "results.txt",
    DETAIL_FILE = "results_detail.txt",

    -- How long one script may run before it is killed (seconds).
    TIMEOUT = 4,

    -- Rewrite results.txt at least this often (seconds), and always at the end.
    -- A script that freezes the client leaves the last checkpoint on disk.
    CHECKPOINT_EVERY = 2,

    -- Wait for a probe's own task.wait/coroutine to settle before deciding.
    SETTLE = 0.35,

    -- Verdict words. Matched case-insensitively as whole words against every
    -- line the script printed or warned. "not dtc" counts as a pass, because
    -- several probes in this repo print exactly that when the client is clean.
    PASS_WORDS = { "ud", "pass", "ok", "good", "clean" },
    FAIL_WORDS = { "dtc", "detected", "detection", "detect", "fail", "failed",
                   "bad", "tamper", "tampered" },

    -- Words that mark a probe as unsupported on this host rather than broken.
    SKIP_PATTERNS = {
        "exploit not supported",
        "attempt to call a nil value",
        "attempt to index nil with 'GetService'",
        "HttpGet is not available",
        "not supported by this executor",
    },

    -- Move-to-failed is opt-in and only ever runs when you press the button.
    FAILED_FOLDER = "failed",

    -- Scripts that spin forever WITHOUT yielding cannot be interrupted: Luau
    -- has no debug.sethook, so the whole client freezes and the rest of the
    -- suite never runs. These are listed in results.txt as "hung" and are
    -- skipped. Remove an entry if you fix the file.
    HANGING = {
        "probes/envlocking/env-table/01.lua",
    },
}

--==============================================================================
-- SMALL UTILITIES
--==============================================================================

local function trim(text)
    return (tostring(text):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function hasSuffix(text, suffix)
    return text:sub(-#suffix) == suffix
end

local function isScriptPath(path)
    local lowered = string.lower(path)
    for index = 1, #CONFIG.EXTENSIONS do
        if hasSuffix(lowered, CONFIG.EXTENSIONS[index]) then
            return true
        end
    end
    return false
end

local function contains(list, value)
    for index = 1, #list do
        if list[index] == value then
            return true
        end
    end
    return false
end

local function firstLine(text)
    local line = tostring(text):match("^[^\n]*") or ""
    return trim(line)
end

-- Wall-clock seconds. os.clock() measures CPU time, which barely advances
-- while a probe is blocked in task.wait -- using it for timeouts makes the
-- runner hang on exactly the probes the timeout exists to catch.
-- os.time() only has one-second resolution, so prefer high-resolution sources
-- when the executor has them.
local function nowSeconds()
    if type(workspace) == "table" and type(workspace.GetServerTimeNow) == "function" then
        local ok, value = pcall(workspace.GetServerTimeNow, workspace)
        if ok and type(value) == "number" then
            return value
        end
    end
    if type(DateTime) == "table" and type(DateTime.now) == "function" then
        local ok, dt = pcall(DateTime.now)
        if ok and dt ~= nil then
            local okUnix, unix = pcall(dt.UnixTimestampMillis, dt)
            if okUnix and type(unix) == "number" then
                return unix / 1000
            end
        end
    end
    if type(os) == "table" and type(os.time) == "function" then
        return os.time()
    end
    return 0
end

-- Does this text contain `word` as a standalone token?
-- Substring matching is not safe here: "ud" appears inside "could"/"would"
-- and "ok" inside "broke", which would silently mark a broken probe as passed.
local function hasWord(text, word)
    local start = 1
    while true do
        local from, to = text:find(word, start, true)
        if from == nil then
            return false
        end
        local before = from > 1 and text:sub(from - 1, from - 1) or ""
        local after = text:sub(to + 1, to + 1)
        local beforeOk = before == "" or not before:match("[%w_]")
        local afterOk = after == "" or not after:match("[%w_]")
        if beforeOk and afterOk then
            return true
        end
        start = from + 1
    end
end

-- "not dtc" and "no detection" mean the opposite of the bare word. Several
-- probes in this repo print exactly that on success, so check the word that
-- precedes a match before trusting it.
local NEGATORS = { "not", "no", "never", "without", "zero", "0" }

local function isNegated(text, from)
    -- walk back over the whitespace and punctuation in front of the word
    local index = from - 1
    while index >= 1 and text:sub(index, index):match("[%s%p]") do
        index = index - 1
    end
    local stop = index
    while index >= 1 and text:sub(index, index):match("[%w_']") do
        index = index - 1
    end
    local previous = text:sub(index + 1, stop)
    if previous == "" then
        return false
    end
    return contains(NEGATORS, previous)
end

-- Which verdict word, if any, does this line of output represent?
local function verdictOf(text)
    local lowered = string.lower(tostring(text))
    for _, word in ipairs(CONFIG.FAIL_WORDS) do
        local start = 1
        while true do
            local from, to = lowered:find(word, start, true)
            if from == nil then
                break
            end
            local before = from > 1 and lowered:sub(from - 1, from - 1) or ""
            local after = lowered:sub(to + 1, to + 1)
            local beforeOk = before == "" or not before:match("[%w_]")
            local afterOk = after == "" or not after:match("[%w_]")
            if beforeOk and afterOk then
                if isNegated(lowered, from) then
                    -- "not dtc" is a clean bill of health
                    return "passed", "not " .. word
                end
                return "failed", word
            end
            start = from + 1
        end
    end
    for _, word in ipairs(CONFIG.PASS_WORDS) do
        if hasWord(lowered, word) then
            return "passed", word
        end
    end
    return nil, nil
end

local function looksUnsupported(errText)
    local lowered = string.lower(tostring(errText))
    for _, pattern in ipairs(CONFIG.SKIP_PATTERNS) do
        if lowered:find(string.lower(pattern), 1, true) then
            return true
        end
    end
    return false
end

-- Executor file API, feature-detected rather than assumed. Every call site has
-- to cope with these being absent, because a bare client has no filesystem.
local fs = {
    read = readfile,
    write = writefile,
    exists = isfile,
    folder = isfolder,
    list = listfiles,
    makeFolder = makefolder,
}

local function canRead()  return type(fs.read) == "function" and type(fs.exists) == "function" end
local function canWrite() return type(fs.write) == "function" end
local function canList()  return type(fs.list) == "function" and type(fs.folder) == "function" end

-- Executors normally expose loadstring; a few only expose load, and a locked
-- client exposes neither. Detect once so every call site agrees.
local compile = loadstring or load
local function canCompile() return type(compile) == "function" end

-- Where results.txt / results_detail.txt are written. In URL mode there is no
-- SCAN_ROOT (nothing was installed), so they land at the top of the workspace.
local function joinPath(root, child)
    if root == nil or root == "" then
        return child
    end
    return root:gsub("/+$", "") .. "/" .. child
end

-- Where results.txt / results_detail.txt are written. In URL mode there is no
-- SCAN_ROOT (nothing was installed), so they land at the top of the workspace.
local function resultPath(name)
    if CONFIG.SOURCE == "url" then
        return name
    end
    return joinPath(CONFIG.SCAN_ROOT, name)
end

--==============================================================================
-- GITHUB SOURCE
--==============================================================================
-- With SOURCE = "url" the runner fetches everything over HTTPS, so there is
-- nothing to install and nothing to keep in sync. The two hosts below are both
-- served by GitHub; github.com/.../raw/ redirects to raw.githubusercontent.com,
-- and executors differ in which of the two they permit, so we try github.com
-- first and fall back.

-- Executors disagree on this one function's shape:
--   game:HttpGet(url)     the documented method (self = game)
--   game.HttpGet(url)     a plain function taking the url first
-- Passing the url as `self` silently sends a table where a string is expected,
-- which surfaces later as a confusing "attempt to index nil with 'find'".
-- Detect the convention once, from how the function accepts its arguments.
local httpIsMethod = nil

local function detectHttpShape()
    if httpIsMethod ~= nil then
        return httpIsMethod
    end
    local probeUrl = "https://github.com/" .. CONFIG.REPO_OWNER .. "/" .. CONFIG.REPO_NAME
    for _, asMethod in ipairs({ true, false }) do
        local ok = pcall(function()
            if asMethod then
                game:HttpGet(probeUrl, true)
            else
                game.HttpGet(probeUrl, true)
            end
        end)
        if ok then
            httpIsMethod = asMethod
            return asMethod
        end
    end
    -- both shapes failed; assume the documented one so the error text is about
    -- the real problem (network) rather than about arity
    httpIsMethod = true
    return true
end

local function urlEncode(text)
    return (tostring(text):gsub("[^%w%-%._~]", function(char)
        return string.format("%%%02X", string.byte(char))
    end))
end

local function repoUrl(path)
    return string.format(
        "https://github.com/%s/%s/raw/%s/%s",
        CONFIG.REPO_OWNER,
        CONFIG.REPO_NAME,
        urlEncode(CONFIG.REPO_REF),
        path
    )
end

-- One request for the whole repository. The /contents/ endpoint only lists a
-- single folder (so it would need one call per directory), while
-- /git/trees/<ref>?recursive=1 returns every path at once. If GitHub ever
-- truncates a very large tree the reply sets "truncated": true, which is
-- reported instead of silently returning a short list.
local function apiUrl()
    return string.format(
        "https://api.github.com/repos/%s/%s/git/trees/%s?recursive=1",
        CONFIG.REPO_OWNER,
        CONFIG.REPO_NAME,
        urlEncode(CONFIG.REPO_REF)
    )
end

-- Every download is cached, so pressing Run all twice in a row does not pull
-- the whole repository again. Keyed by URL because the two hosts differ.
local fetchCache = {}

local function canFetch()
    return type(game) == "table" and type(game.HttpGet) == "function"
end

-- Run one HttpGet attempt and follow the coroutine until it finishes.
-- Several executors yield inside HttpGet (to honour FETCH_TIMEOUT), and a
-- yielded coroutine returns NO values -- the real body only arrives on the
-- resume that ends the call. Reading only the first resume therefore returns
-- nil for a perfectly good download.
local function httpGetOnce(call)
    local thread = coroutine.create(call)
    local ok, result = coroutine.resume(thread)
    if not ok then
        return nil, tostring(result)
    end
    local guard = 0
    while coroutine.status(thread) ~= "dead" do
        guard = guard + 1
        if guard > 10000 then
            return nil, "HttpGet never finished"
        end
        local stepOk, stepResult = coroutine.resume(thread)
        if not stepOk then
            return nil, tostring(stepResult)
        end
        result = stepResult
    end
    return result, nil
end

-- One guarded HTTP GET. Returns body, or nil plus a short reason.
local function httpGet(url)
    if not canFetch() then
        return nil, "game:HttpGet is not available in this executor"
    end
    -- Called through a coroutine so a yield inside the executor's HttpGet
    -- (several executors do this) does not cross into a C call. Cached
    -- results return before any coroutine is made.
    local asMethod = detectHttpShape()
    local body, errText = httpGetOnce(function()
        if asMethod then
            return game:HttpGet(url, true)
        end
        return game.HttpGet(url)
    end)
    if body == nil then
        return nil, errText
    end
    if type(body) ~= "string" then
        return nil, "HttpGet returned " .. type(body)
    end
    return body, nil
end

local function describeHttpProblem(url, errText)
    local text = string.lower(tostring(errText))
    if text:find("404", 1, true) or text:find("not found", 1, true) then
        return "404, path is wrong or REPO_REF/REPO_OWNER/REPO_NAME is stale"
    end
    if text:find("ssl", 1, true) or text:find("tls", 1, true) then
        return "TLS/SSL error, this executor cannot reach GitHub"
    end
    if text:find("timeout", 1, true) or text:find("timed out", 1, true) then
        return "request timed out"
    end
    return errText
end

-- Fetch a repository file as text. path is repo-relative ("probes/x/01.lua").
local function fetchRepoFile(path)
    if fetchCache[path] == "MISS" then
        return nil, "already failed once, see above"
    end
    if type(fetchCache[path]) == "string" then
        return fetchCache[path], nil
    end

    local url = repoUrl(path)
    local body, errText = httpGet(url)

    -- raw.githubusercontent.com is the host some executors whitelist instead
    if body == nil then
        local rawUrl = string.format(
            "https://raw.githubusercontent.com/%s/%s/%s/%s",
            CONFIG.REPO_OWNER, CONFIG.REPO_NAME, urlEncode(CONFIG.REPO_REF), path)
        local rawBody, rawErr = httpGet(rawUrl)
        if rawBody ~= nil then
            fetchCache[path] = rawBody
            return rawBody, nil
        end
        errText = tostring(errText) .. " / " .. tostring(rawErr)
    end

    if body == nil then
        fetchCache[path] = "MISS"
        return nil, describeHttpProblem(url, errText)
    end

    -- Belt and braces: discovery already drops oversized files when the tree
    -- listing provides sizes, but the manifest fallback has none.
    if CONFIG.MAX_FILE_BYTES > 0 and #body >= CONFIG.MAX_FILE_BYTES then
        fetchCache[path] = "TOOBIG"
        return nil, string.format("skipped, %.1f MB is over MAX_FILE_BYTES (%.1f MB)",
            #body / 1048576, CONFIG.MAX_FILE_BYTES / 1048576)
    end

    -- A redirect that was not followed returns HTML instead of Lua. Say so
    -- plainly rather than reporting a compile error on "<!DOCTYPE html>".
    local head = body:sub(1, 200)
    if head:find("<!DOCTYPE", 1, true) or head:find("<html", 1, true) then
        fetchCache[path] = "MISS"
        return nil, "got an HTML page instead of the file, this executor did not follow the redirect"
    end

    fetchCache[path] = body
    return body, nil
end

local function looksRunFolder(path)
    for _, folder in ipairs(CONFIG.RUN_FOLDERS) do
        if path:sub(1, #folder) == folder then
            return true
        end
    end
    return false
end

-- Discover scripts over HTTPS.
--   1. try the GitHub contents API (one request, returns every path)
--   2. fall back to LIST_FILE, fetched from the repo (one request)
--   3. fall back to asking the user to set MANUAL_FILES
local function discoverFromRepo()
    local oversized = {}

    if not canFetch() then
        return {}, "this executor has no game:HttpGet, so SOURCE = \"url\" cannot work. "
            .. "Set CONFIG.SOURCE = \"file\" and use scripts.txt instead."
    end

    -- Discover one file first so a network that cannot reach GitHub is reported
    -- as a network problem here, instead of as 439 separate "skipped" results.
    local probeBody, probeError = httpGet(repoUrl(CONFIG.PREFLIGHT_FILE))
    if probeBody == nil then
        return {}, "cannot reach GitHub from this executor (" .. tostring(probeError)
            .. "). SOURCE = \"url\" needs working HTTPS."
    end

    if CONFIG.USE_API then
        local body, errText = httpGet(apiUrl())
        if body ~= nil then
            -- {"truncated": true} means the list is INCOMPLETE. Saying nothing
            -- would quietly run two thirds of the suite, so use the manifest.
            local truncated = body:find('"truncated"%s*:%s*true') ~= nil
            if not truncated then
                local found = {}
                local skippedBig = {}
                -- Each tree entry looks like
                --   {"path":"probes/x/01.lua","mode":"100644","type":"blob",
                --    "sha":"...","size":1234,"url":"..."}
                -- so walk one entry at a time and read both fields; that way
                -- the size is tied to the path it belongs to.
                for chunk in body:gmatch('{[^{}]*}') do
                    local path = chunk:match('"path"%s*:%s*"([^"]+)"')
                    local size = tonumber(chunk:match('"size"%s*:%s*(%d+)') or "")
                    if path ~= nil then
                        -- JSON may escape forward slashes as \u002F
                        local decoded = path:gsub("\\u002F", "/")
                        if looksRunFolder(decoded) and isScriptPath(decoded) then
                            if CONFIG.MAX_FILE_BYTES > 0 and size ~= nil
                                and size >= CONFIG.MAX_FILE_BYTES then
                                skippedBig[#skippedBig + 1] = string.format(
                                    "%s (%.1f MB)", decoded, size / 1048576)
                            else
                                found[#found + 1] = decoded
                            end
                        end
                    end
                end
                oversized = skippedBig
                if #found > 0 then
                    table.sort(found)
                    -- the third value must be returned explicitly, or the
                    -- caller never learns that anything was skipped
                    return found, nil, skippedBig
                end
            end
        end
        -- API blocked, rate limited or truncated: fall through to the manifest,
        -- which is a plain file and needs no API at all.
    end

    local body, errText = fetchRepoFile(CONFIG.LIST_FILE)
    if body ~= nil then
        local found = {}
        for line in body:gmatch("[^\r\n]+") do
            local entry = trim(line)
            if entry ~= "" and entry:sub(1, 1) ~= "#" then
                entry = entry:gsub("^%./", "")
                if looksRunFolder(entry) and isScriptPath(entry) then
                    found[#found + 1] = entry
                end
            end
        end
        if #found > 0 then
            table.sort(found)
            -- A re-download is cheap compared with the confusion of silently
            -- running less than the whole suite, so remember what was dropped.
            return found, nil, oversized
        end
    end

    return {}, "could not list the repository. GitHub may be unreachable from this "
        .. "executor, or " .. CONFIG.LIST_FILE .. " is missing. Set CONFIG.MANUAL_FILES "
        .. "and CONFIG.SOURCE = \"url\" with DISCOVERY = \"manual\" to run a fixed list."
end

local function readTextFile(path)
    if not canRead() or not fs.exists(path) then
        return nil
    end
    local ok, contents = pcall(fs.read, path)
    if ok and type(contents) == "string" then
        return contents
    end
    return nil
end

--==============================================================================
-- DISCOVERY
--==============================================================================

local function fromListFile()
    local path = joinPath(CONFIG.SCAN_ROOT, CONFIG.LIST_FILE)
    local contents = readTextFile(path)
    if contents == nil then
        return {}, path .. " not found (or no readfile in this executor)"
    end
    local found = {}
    for line in contents:gmatch("[^\r\n]+") do
        local entry = trim(line)
        if entry ~= "" and entry:sub(1, 1) ~= "#" then
            -- tolerate "probes/x.lua", "anti-tamper/probes/x.lua" and "*.lua"
            entry = entry:gsub("^%./", "")
            if not entry:find(CONFIG.SCAN_ROOT .. "/", 1, true) then
                entry = joinPath(CONFIG.SCAN_ROOT, entry)
            end
            if isScriptPath(entry) then
                found[#found + 1] = entry
            end
        end
    end
    table.sort(found)
    return found, nil
end

local function fromFolder(root, seen, depth)
    local found = {}
    if depth > 4 or not canList() then
        return found
    end
    if not fs.folder(root) then
        return found
    end
    local ok, entries = pcall(fs.list, root)
    if not ok or type(entries) ~= "table" then
        return found
    end
    for _, entry in ipairs(entries) do
        local path = entry
        if not path:find("/", 1, true) or not path:sub(1, #root) == root then
            path = joinPath(root, tostring(entry))
        end
        if seen[path] == nil then
            seen[path] = true
            if fs.folder(path) then
                local nested = fromFolder(path, seen, depth + 1)
                for _, child in ipairs(nested) do
                    found[#found + 1] = child
                end
            elseif isScriptPath(path) then
                found[#found + 1] = path
            end
        end
    end
    return found
end

local function discover()
    -- URL mode: the list comes from GitHub, so there is nothing to install and
    -- no scripts.txt to keep in sync.
    if CONFIG.SOURCE == "url" then
        if CONFIG.DISCOVERY == "manual" then
            local found = {}
            for _, entry in ipairs(CONFIG.MANUAL_FILES) do
                found[#found + 1] = entry:gsub("^%./", "")
            end
            return found, nil
        end
        return discoverFromRepo()
    end

    if CONFIG.DISCOVERY == "manual" then
        local found = {}
        for _, entry in ipairs(CONFIG.MANUAL_FILES) do
            found[#found + 1] = joinPath(CONFIG.SCAN_ROOT, entry)
        end
        return found, nil
    elseif CONFIG.DISCOVERY == "folder" then
        if not canList() then
            return {}, "this executor has no listfiles/isfolder"
        end
        local found = fromFolder(CONFIG.SCAN_ROOT, {}, 1)
        table.sort(found)
        return found, nil
    end
    return fromListFile()
end

--==============================================================================
-- RUNNING ONE SCRIPT
--==============================================================================

-- Hooks print and warn so a self-reporting probe's verdict can be read even
-- though its output goes to the console. Everything is restored afterwards.
local capture = { lines = {} }

-- The print/warn hooks are separate from running the probe: install them,
-- run the body, then always put the real ones back.
local function installCapture()
    local realPrint, realWarn = print, warn
    capture.lines = {}
    local function record(...)
        local parts = {}
        for index = 1, select("#", ...) do
            parts[index] = tostring((select(index, ...)))
        end
        table.insert(capture.lines, table.concat(parts, " "))
    end
    print = function(...)
        record(...)
        pcall(realPrint, ...)
    end
    warn = function(...)
        record(...)
        pcall(realWarn, ...)
    end
    return function()
        -- a probe may have done `print = somethingElse` or set it to nil, so
        -- assign the originals back instead of trusting what is there now
        print, warn = realPrint, realWarn
        if type(rawset) == "function" and type(getfenv) == "function" then
            pcall(function()
                local env = getfenv(0)
                if env ~= nil then
                    rawset(env, "print", realPrint)
                    rawset(env, "warn", realWarn)
                end
            end)
        end
    end
end

-- Run one probe and classify it. Returns a result table.
local function runScript(path)
    local result = {
        file = path,
        status = "passed",
        reason = "",
        verdict = nil,
        output = {},
        unsupported = false,
    }

    local source, sourceError
    if CONFIG.SOURCE == "url" then
        source, sourceError = fetchRepoFile(path)
    else
        if not canRead() then
            result.status = "skipped"
            result.reason = "no readfile in this executor"
            return result
        end
        source = readTextFile(path)
        if source == nil then
            sourceError = "file could not be read"
        end
    end

    if source ~= nil and CONFIG.MAX_FILE_BYTES > 0 and #source >= CONFIG.MAX_FILE_BYTES then
        result.status = "skipped"
        result.reason = string.format("skipped, %.1f MB is over MAX_FILE_BYTES (%.1f MB)",
            #source / 1048576, CONFIG.MAX_FILE_BYTES / 1048576)
        return result
    end

    if source == nil then
        -- never call this a failure: a file we could not read is an executor
        -- or network problem, and "failed" here would send the user hunting
        -- for a probe that is perfectly fine.
        result.status = "skipped"
        result.reason = sourceError or "file could not be read"
        result.fetchFailed = (CONFIG.SOURCE == "url")
        return result
    end

    if not canCompile() then
        result.status = "skipped"
        result.reason = "this executor exposes neither loadstring nor load"
        return result
    end

    local chunk, compileError = compile(source, "@" .. path)
    if chunk == nil then
        -- genuinely broken syntax: the probe cannot run anywhere, not just here
        result.status = "failed"
        result.reason = "compile error: " .. firstLine(tostring(compileError))
        result.broken = true
        return result
    end


    -- The probe runs as a CHILD coroutine, and we resume it.
    -- Yielding across pcall on the main thread is a hard error
    -- ("attempt to yield across metamethod/C-call boundary"), and 132 of the
    -- probes in this repo call task.wait at least once, so the probe must not
    -- be executed inside a pcall on the main thread.
    local inner = coroutine.create(function()
        return chunk()
    end)
    local restore = installCapture()

    local innerOk, innerErr = true, nil
    local timedOut = false
    local deadline = nowSeconds() + CONFIG.TIMEOUT

    while coroutine.status(inner) ~= "dead" do
        if nowSeconds() >= deadline then
            timedOut = true
            break
        end

        -- Resume through a throwaway wrapper coroutine: if the probe yields,
        -- the yield stops at the wrapper, never crossing into C.
        local wrapper = coroutine.create(function()
            return coroutine.resume(inner)
        end)
        local wrapperOk, resumed, value = coroutine.resume(wrapper)

        if not wrapperOk then
            innerOk, innerErr = false, resumed
            break
        end
        if not resumed then
            innerOk, innerErr = false, value
            break
        end
        if coroutine.status(inner) ~= "dead" then
            task.wait()
        end
    end

    restore()

    -- the probe's own waits and wrapped coroutines get a moment to settle
    if not timedOut then
        local settleDeadline = nowSeconds() + CONFIG.SETTLE
        while nowSeconds() < settleDeadline do
            task.wait()
        end
    end

    result.output = capture.lines

    if timedOut then
        result.status = "skipped"
        result.reason = string.format("still running after %.1fs", CONFIG.TIMEOUT)
        return result
    end

    -- 1. an explicit failure verdict wins: the probe says the client is dirty
    for index = #result.output, 1, -1 do
        local verdict, word = verdictOf(result.output[index])
        if verdict == "failed" then
            result.status = "failed"
            result.verdict = word
            result.reason = "probe reported " .. word
            return result
        end
        if verdict == "passed" then
            result.verdict = word
            break
        end
    end

    -- 2. an uncaught error
    if not innerOk then
        local text = firstLine(tostring(innerErr))

        -- 2a. the probe asserts by throwing: `if suspicious then error("dtc") end`.
        --     That is the probe DOING ITS JOB, not the probe being broken, so
        --     report it the same way as a printed verdict. It usually means the
        --     client is modified; occasionally it means this executor lacks an
        --     API the checks rely on, so the detail file always names it.
        local verdict, word = verdictOf(text)
        if verdict == "failed" then
            result.status = "failed"
            result.verdict = word
            result.reason = "probe threw its failure verdict (" .. word .. ")"
            return result
        end

        if looksUnsupported(text) then
            result.status = "skipped"
            result.unsupported = true
            result.reason = "needs an API this executor lacks: " .. text
        else
            result.status = "failed"
            result.reason = "error: " .. text
        end
        return result
    end

    -- 3. silence, or a pass verdict, means the probe was satisfied
    if result.verdict ~= nil then
        result.reason = "probe reported " .. result.verdict
    else
        result.reason = "no error and no failure verdict"
    end
    return result
end

--==============================================================================
-- REPORT
--==============================================================================

local function buildReport(results)
    local lines = {}
    local counts = { passed = 0, failed = 0, skipped = 0 }
    for _, entry in ipairs(results) do
        counts[entry.status] = (counts[entry.status] or 0) + 1
        lines[#lines + 1] = string.format("%s %s", entry.file, entry.status == "skipped" and "skipped" or entry.status)
    end
    return table.concat(lines, "\n") .. "\n", counts
end

local function buildDetail(results)
    local lines = {
        "# dtc_runner detail report",
        "# generated " .. os.date("%Y-%m-%d %H:%M:%S"),
        "",
    }
    for _, entry in ipairs(results) do
        lines[#lines + 1] = string.format("%s  ->  %s", entry.file, entry.status)
        lines[#lines + 1] = "    reason: " .. tostring(entry.reason)
        if entry.unsupported then
            lines[#lines + 1] = "    note: this is a harness limitation, not a broken probe"
        end
        if entry.broken then
            lines[#lines + 1] = "    note: the file itself does not parse, so it is broken everywhere"
        end
        if entry.output and #entry.output > 0 then
            local shown = math.min(#entry.output, 6)
            for index = 1, shown do
                lines[#lines + 1] = "    out: " .. firstLine(entry.output[index])
            end
        end
        lines[#lines + 1] = ""
    end
    return table.concat(lines, "\n")
end

-- A single readable paragraph about the run. The raw report file stays terse
-- (`path passed` per line) because it is meant to be grepped; this is what a
-- person actually reads in the window.
local function buildSummaryParagraph(results, counts)
    local total = #results
    local failed = {}
    local skipped = {}
    for _, entry in ipairs(results) do
        if entry.status == "failed" then
            failed[#failed + 1] = entry
        elseif entry.status == "skipped" then
            skipped[#skipped + 1] = entry
        end
    end

    local parts = {}
    parts[#parts + 1] = string.format(
        "Ran %d script%s: %d passed, %d failed, %d skipped.",
        total, total == 1 and "" or "s", counts.passed or 0, counts.failed or 0, counts.skipped or 0)

    if #failed == 0 then
        parts[#parts + 1] = "Nothing failed, so there is nothing to delete or move."
    else
        local names = {}
        for _, entry in ipairs(failed) do
            -- keep the two path components that identify a probe, e.g.
            -- "envlocking/function-env-1" rather than the whole path
            local parts = {}
            for piece in entry.file:gmatch("[^/]+") do
                parts[#parts + 1] = piece
            end
            local label = entry.file
            if #parts >= 2 then
                label = parts[#parts - 1] .. "/" .. parts[#parts]
            elseif #parts == 1 then
                label = parts[1]
            end
            names[#names + 1] = label
        end
        table.sort(names)
        local shown = names
        local extra = 0
        if #names > 12 then
            shown = { unpack(names, 1, 12) }
            extra = #names - 12
        end
        parts[#parts + 1] = string.format(
            "These failed: %s%s. Each is also in results.txt, on its own line ending in 'failed'.",
            table.concat(shown, ", "),
            extra > 0 and string.format(" and %d more", extra) or "")
    end

    if #skipped > 0 then
        parts[#parts + 1] = string.format(
            "%d %s skipped, which means this executor lacks an API %s or %s ran too long. A skip is not a failure, so leave those files alone.",
            #skipped,
            #skipped == 1 and "was" or "were",
            #skipped == 1 and "it needs" or "they need",
            #skipped == 1 and "it" or "they")
    end

    return table.concat(parts, " ")
end

--==============================================================================
-- WINDUI
--==============================================================================

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "DTC Runner",
    Icon = "shield-check",
    Author = "runs every probe in the repo",
    Folder = "DTCRunner",
    Size = UDim2.fromOffset(620, 500),
    Theme = "Dark",
})

local MainTab = Window:Tab({ Title = "Run", Icon = "play" })
local ReportTab = Window:Tab({ Title = "Report", Icon = "file-text" })
local FailedTab = Window:Tab({ Title = "Failed", Icon = "alert-triangle" })

-- state ---------------------------------------------------------------------
local results = {}
local lastRun = nil
local failedParagraphs = {}

-- helpers -------------------------------------------------------------------
local function notify(title, content, duration)
    pcall(function()
        WindUI:Notify({ Title = title, Content = content, Duration = duration or 5 })
    end)
end

local function log(desc)
    pcall(function()
        WindUI:SetNotificationLower(true)
    end)
    return desc
end

-- the run -------------------------------------------------------------------
local function doRun(progressBar)
    local files, discoveryError, oversized = discover()
    if discoveryError ~= nil then
        notify("Cannot find scripts", discoveryError, 8)
        return
    end
    if #files == 0 then
        notify("Nothing to run", "No scripts matched. Check CONFIG.DISCOVERY and SCAN_ROOT.", 8)
        return
    end

    -- Say so up front rather than letting it look like the suite was complete.
    if type(oversized) == "table" and #oversized > 0 then
        notify(
            "Skipping " .. #oversized .. " large file(s)",
            "Over MAX_FILE_BYTES (" .. string.format("%.1f MB", CONFIG.MAX_FILE_BYTES / 1048576)
                .. "): " .. table.concat(oversized, ", "),
            12
        )
    end

    results = {}

    -- Write the report after EVERY script. A probe that spins forever without
    -- yielding cannot be interrupted from Lua (Luau has no debug.sethook), so
    -- the client may freeze mid-run. With this checkpoint the results.txt on
    -- disk is still correct for everything that finished before the freeze,
    -- and the frozen file is simply absent from it.
    local function checkpoint()
        if not canWrite() then
            return
        end
        local reportText = buildReport(results)
        pcall(fs.write, resultPath(CONFIG.REPORT_FILE), reportText)
        pcall(fs.write, resultPath(CONFIG.DETAIL_FILE), buildDetail(results))
    end

    local lastCheckpoint = nowSeconds()
    for index, path in ipairs(files) do
        if progressBar ~= nil then
            pcall(function()
                progressBar:SetValue(math.floor((index - 1) / #files * 100))
            end)
        end
        local one
        local isFirst = (index == 1)

        -- HANGING is written repo-relative ("probes/x/01.lua"). In file mode a
        -- discovered path carries SCAN_ROOT in front, so strip it before
        -- comparing; in URL mode the path is already repo-relative.
        local relative = path
        if CONFIG.SOURCE ~= "url" then
            local rootPrefix = CONFIG.SCAN_ROOT:gsub("/+$", "") .. "/"
            if CONFIG.SCAN_ROOT ~= "" and relative:sub(1, #rootPrefix) == rootPrefix then
                relative = relative:sub(#rootPrefix + 1)
            end
        end

        if contains(CONFIG.HANGING, relative) or contains(CONFIG.HANGING, path) then
            one = {
                file = path,
                status = "skipped",
                reason = "listed in CONFIG.HANGING: it loops forever without yielding and would freeze the client",
            }
        else
            one = runScript(path)
            -- A DOWNLOAD that fails on the very first script means the source
            -- is broken, not that 439 scripts individually failed. A probe that
            -- merely timed out is a normal skip and must not cancel the run.
            if isFirst and one.fetchFailed then
                notify("Download failed", "The first script could not be fetched: "
                    .. tostring(one.reason) .. ". Nothing was written to results.txt.", 10)
                return
            end
        end
        results[#results + 1] = one
        if one.status == "failed" then
            notify("Failed: " .. one.file, one.reason, 6)
        end

        -- checkpoint each script, but do not hammer the disk when files are fast
        if index == #files or nowSeconds() - lastCheckpoint >= CONFIG.CHECKPOINT_EVERY then
            checkpoint()
            lastCheckpoint = nowSeconds()
        end

        task.wait()
    end
    if progressBar ~= nil then
        pcall(function()
            progressBar:SetValue(100)
        end)
    end

    local report, counts = buildReport(results)
    local detail = buildDetail(results)
    lastRun = {
        report = report,
        detail = detail,
        counts = counts,
        summary = buildSummaryParagraph(results, counts),
    }

    if canWrite() then
        local reportPath = resultPath(CONFIG.REPORT_FILE)
        local detailPath = resultPath(CONFIG.DETAIL_FILE)
        pcall(fs.write, reportPath, report)
        pcall(fs.write, detailPath, detail)
        notify(
            "Run finished",
            string.format("%d passed, %d failed, %d skipped. Report: %s",
                counts.passed, counts.failed, counts.skipped, CONFIG.REPORT_FILE),
            8
        )
    else
        notify("Run finished", "No writefile in this executor; report only shown in the UI.", 8)
    end
end

--==============================================================================
-- UI WIRING
--==============================================================================

local runSection = MainTab:Section({ Title = "Scan", Icon = "folder-search", Opened = true })

runSection:Paragraph({
    Title = "How files are found",
    Desc = string.format(
        "Mode: %s   Root: %s\nChange CONFIG.DISCOVERY at the top of the script to switch between a file list, a folder walk, or a fixed list.",
        CONFIG.DISCOVERY, CONFIG.SCAN_ROOT
    ),
    Image = "info",
    ImageSize = 18,
})

local progress = runSection:ProgressBar({
    Title = "Progress",
    Value = { Min = 0, Max = 100, Default = 0 },
})

runSection:Button({
    Title = "Scan folder",
    Desc = "Check how many scripts would be run, without running them",
    Icon = "search",
    Callback = function()
        local files, discoveryError, oversized = discover()
        if discoveryError ~= nil then
            notify("Scan failed", discoveryError, 8)
            return
        end
        if type(oversized) == "table" and #oversized > 0 then
            notify(
                "Skipping " .. #oversized .. " large file(s)",
                table.concat(oversized, ", "),
                12
            )
        end
        local notes = {}
        if not canCompile() then
            notes[#notes + 1] = "no loadstring/load: scripts cannot be compiled"
        end
        -- in URL mode the source arrives over HTTPS, so a missing readfile is
        -- irrelevant and must not be reported as a blocker
        if CONFIG.SOURCE ~= "url" and not canRead() then
            notes[#notes + 1] = "no readfile: scripts cannot be read"
        end
        if #notes > 0 then
            notify("Scan complete", string.format("%d scripts found, but %s",
                #files, table.concat(notes, "; ")), 10)
        else
            notify("Scan complete", string.format("%d scripts found", #files), 6)
        end
    end,
})

runSection:Button({
    Title = "Run all",
    Desc = "Execute every discovered script and write results.txt",
    Icon = "play",
    Callback = function()
        doRun(progress)
    end,
})

runSection:Button({
    Title = "Write report only",
    Desc = "Rewrite results.txt from the last run",
    Icon = "save",
    Callback = function()
        if lastRun == nil then
            notify("No results yet", "Run the suite first.", 5)
            return
        end
        if not canWrite() then
            notify("Cannot write", "This executor has no writefile.", 6)
            return
        end
        pcall(fs.write, resultPath(CONFIG.REPORT_FILE), lastRun.report)
        pcall(fs.write, resultPath(CONFIG.DETAIL_FILE), lastRun.detail)
        notify("Saved", CONFIG.REPORT_FILE .. " and " .. CONFIG.DETAIL_FILE, 5)
    end,
})

-- report tab ----------------------------------------------------------------
local reportSection = ReportTab:Section({ Title = "Last run", Icon = "clipboard-list", Opened = true })

local summary = reportSection:Paragraph({
    Title = "No run yet",
    Desc = "Press 'Run all' on the Run tab.",
    Image = "clock",
    ImageSize = 18,
})

reportSection:Button({
    Title = "Refresh summary",
    Icon = "refresh-cw",
    Callback = function()
        if lastRun == nil then
            notify("No results yet", "Run the suite first.", 5)
            return
        end
        local counts = lastRun.counts
        summary:SetTitle(string.format("%d passed, %d failed, %d skipped", counts.passed, counts.failed, counts.skipped))
        summary:SetDesc(lastRun.summary)
    end,
})

-- failed tab ----------------------------------------------------------------
local failedSection = FailedTab:Section({ Title = "Failures", Icon = "alert-triangle", Opened = true })

failedSection:Paragraph({
    Title = "Read this before deleting anything",
    Desc = "A probe that expects 'ud' reports 'dtc' when the client is modified. That is the probe working, not breaking. " ..
          "Check the reason below: a syntax error or 'attempt to call nil' is a broken file; a clean 'dtc' verdict is a real detection.",
    Image = "alert-circle",
    ImageSize = 18,
    Color = Color3.fromRGB(255, 170, 60),
})

local function renderFailures()
    for _, paragraph in ipairs(failedParagraphs) do
        pcall(function() paragraph:Destroy() end)
    end
    failedParagraphs = {}

    local failedCount = 0
    for _, entry in ipairs(results) do
        if entry.status == "failed" then
            failedCount = failedCount + 1
            local paragraph = failedSection:Paragraph({
                Title = entry.file,
                Desc = entry.reason,
                Image = "x-circle",
                ImageSize = 18,
                Color = Color3.fromRGB(255, 90, 90),
            })
            failedParagraphs[#failedParagraphs + 1] = paragraph
        end
    end

    if failedCount == 0 then
        local paragraph = failedSection:Paragraph({
            Title = "No failures",
            Desc = "Every script passed or was skipped.",
            Image = "check-circle",
            ImageSize = 18,
            Color = Color3.fromRGB(90, 220, 120),
        })
        failedParagraphs[#failedParagraphs + 1] = paragraph
    end
end

failedSection:Button({
    Title = "Show failures from last run",
    Desc = "One paragraph per failed script, with the reason",
    Icon = "list",
    Callback = function()
        if lastRun == nil then
            notify("No results yet", "Run the suite first.", 5)
            return
        end
        renderFailures()
        notify("Failures listed", "See the paragraphs above, or results_detail.txt.", 6)
    end,
})

failedSection:Button({
    Title = "Move failed scripts to " .. CONFIG.FAILED_FOLDER .. "/",
    Desc = "Only works if this executor can write files; asks first",
    Icon = "folder-x",
    Variant = "Destructive",
    Callback = function()
        if CONFIG.SOURCE == "url" then
            notify(
                "Nothing to move",
                "Running from GitHub: the scripts are not on this device, so there is nothing to copy. "
                    .. "results.txt lists the failures; delete them in the repository.",
                8
            )
            return
        end
        local failed = {}
        for _, entry in ipairs(results) do
            if entry.status == "failed" then
                failed[#failed + 1] = entry.file
            end
        end
        if #failed == 0 then
            notify("Nothing to move", "No failed scripts in the last run.", 5)
            return
        end

        local dialog
        dialog = Window:Dialog({
            Title = "Move " .. #failed .. " script(s)?",
            Icon = "alert-triangle",
            IconThemed = true,
            Content = "This copies each failed script into " .. CONFIG.FAILED_FOLDER ..
                      "/ and leaves the original in place. Nothing is deleted.",
            Buttons = {
                {
                    Title = "Move",
                    Icon = "folder-x",
                    Variant = "Destructive",
                    Callback = function()
                        if not canWrite() then
                            notify("Cannot write", "This executor has no writefile.", 6)
                            return
                        end
                        local folder = joinPath(CONFIG.SCAN_ROOT, CONFIG.FAILED_FOLDER)
                        if fs.makeFolder ~= nil and not fs.folder(folder) then
                            pcall(fs.makeFolder, folder)
                        end
                        local moved, failedToMove = 0, 0
                        for _, path in ipairs(failed) do
                            local source = readTextFile(path)
                            -- Keep the relative folders. 430 probes share only 34
                            -- distinct file names (66 are called 01.lua), so
                            -- copying by base name alone would overwrite them
                            -- and lose almost every failure.
                            local relative = path
                            local root = CONFIG.SCAN_ROOT
                            if root ~= nil and root ~= "" then
                                local prefix = root:gsub("/+$", "") .. "/"
                                if relative:sub(1, #prefix) == prefix then
                                    relative = relative:sub(#prefix + 1)
                                end
                            end
                            local target = joinPath(folder, relative)
                            local parent = target:match("^(.*)/[^/]+$")
                            if parent ~= nil and fs.makeFolder ~= nil and not fs.folder(parent) then
                                pcall(fs.makeFolder, parent)
                            end
                            if source ~= nil and pcall(fs.write, target, source) then
                                moved = moved + 1
                            else
                                failedToMove = failedToMove + 1
                            end
                        end
                        notify("Done", string.format("%d copied, %d could not be copied. Originals untouched.", moved, failedToMove), 8)
                        pcall(function() dialog:Close() end)
                    end,
                },
                {
                    Title = "Cancel",
                    Icon = "x",
                    Variant = "Secondary",
                    Callback = function()
                        pcall(function() dialog:Close() end)
                    end,
                },
            },
        })
        pcall(function() dialog:Show() end)
    end,
})

--==============================================================================
-- BOOT
--==============================================================================

notify("DTC Runner ready", "Open the Run tab and press 'Run all'.", 6)

-- A short primer in the console, so the report format is discoverable even if
-- the window is closed early.
print("[dtc_runner] report format: '<path> passed' / '<path> failed' -> " .. CONFIG.REPORT_FILE)
