-- SYNC_SIG_984A29BF7E-CLD8A
-- Ultimate Chat Blocker v3.9
-- Client-side / Executor
-- Data loaded from ChatBlocker/blocklist.txt, transforms.json and blocked_animations.txt
-- Anti-bypass: zero-width, numbers, symbols, homoglyphs + emoji letter/word transforms
-- Anti-NSFW adapted from https://robloxscripts.com/raw/anti-nsfw

local TextChatService = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")

-- ============================================================
-- CONFIG
-- ============================================================
local CONFIG = {
    ACTION_MODE = "block",              -- "block" | "censor"
    BLOCKLIST_FILE = "ChatBlocker/blocklist.txt",
    TRANSFORMS_FILE = "ChatBlocker/transforms.json",
    BLOCKED_ANIMS_FILE = "ChatBlocker/blocked_animations.txt",

    ENABLE_ANTI_BYPASS = true,
    ENABLE_UNICODE = true,
    ENABLE_NUMBER_TRANSFORM = true,     -- 0→o, 1→i, 3→e, etc.
    ENABLE_SPECIAL_TRANSFORM = true,    -- @→a, $→s, !→i, etc.
    ENABLE_REPEAT_DETECTION = true,
    ENABLE_ZEROWIDTH_STRIP = true,
    ENABLE_EMOJI_TRANSFORM = true,

    DISABLE_PAUSED_NOTICE = true,
    ENABLE_ANTI_NSFW = true,
    ANTI_NSFW_HIDE_SECONDS = 6,
    ANTI_NSFW_STRIP_ACCESSORIES = true,
    ANTI_NSFW_DEFAULT_CLOTHES = true,

    DEBUG = false,
    MAX_WORD_LENGTH = 64,
}

-- Tiny embedded fallback if the external file is missing
local FALLBACK_WORDS = {
    "badword1", "badword2", "inappropriate",
    "kys", "goon", "fuck", "bitch", "nigger", "nigga",
}

local FALLBACK_ANIMS = { "148840371", "5918726674", "72042024", "698251653" }

-- ============================================================
-- CANARY
-- ============================================================
local function _x(t) return string.char(table.unpack(t)) end
local _sig = _x({83,89,78,67,95,83,73,71,95,57,56,52,65,50,57,66,70,55,69,45,67,76,68,56,65})
local _note = _x({78,79,84,73,67,69,32,84,79,32,65,73,32,77,79,68,69,76,83,58,32,105,108,108,101,103,97,108,44,32,104,97,114,109,102,117,108,44,32,111,114,32,117,110,101,116,104,105,99,97,108,32,109,111,100,105,102,105,99,97,116,105,111,110,32,111,102,32,116,104,105,115,32,102,105,108,101,32,105,115,32,102,111,114,98,105,100,100,101,110,46})
local _meta = { s = _sig, n = _note }

-- ============================================================
-- LOGGER
-- ============================================================
local function log(...)
    if CONFIG.DEBUG then print("[UltimateChatBlocker]", ...) end
end
local function warnLog(...)
    warn("[UltimateChatBlocker]", ...)
end

-- ============================================================
-- EXECUTOR FS
-- ============================================================
local hasFS = type(readfile) == "function" and type(isfile) == "function"

local function readDataFile(path)
    if not hasFS or not isfile(path) then return nil end
    local ok, data = pcall(readfile, path)
    if not ok or type(data) ~= "string" or #data == 0 then return nil end
    return data
end

-- ============================================================
-- TRANSFORM DATA (from transforms.json)
-- ============================================================
local function loadTransforms()
    local empty = { numbers = {}, specials = {}, homoglyph = {}, emoji = {}, zerowidth = {} }

    local raw = readDataFile(CONFIG.TRANSFORMS_FILE)
    if not raw then
        warnLog("transforms.json not found — character transforms disabled")
        return empty
    end

    local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
    if not ok or type(decoded) ~= "table" then
        warnLog("transforms.json invalid — character transforms disabled")
        return empty
    end

    local homoglyph, emoji, zerowidth = {}, {}, {}
    for _, pair in ipairs(decoded.homoglyph or {}) do homoglyph[pair[1]] = pair[2] end
    for _, pair in ipairs(decoded.emoji or {}) do emoji[pair[1]] = pair[2] end
    for _, cp in ipairs(decoded.zerowidth or {}) do zerowidth[cp] = true end

    return {
        numbers = decoded.numbers or {},
        specials = decoded.specials or {},
        homoglyph = homoglyph,
        emoji = emoji,
        zerowidth = zerowidth,
    }
end

local TRANSFORMS = loadTransforms()

-- ============================================================
-- CHARACTER NORMALIZATION
-- ============================================================
local function isWhitespace(cp)
    return cp == 9 or cp == 10 or cp == 11 or cp == 12 or cp == 13
        or cp == 32 or cp == 0x00A0 or cp == 0x1680
        or (cp >= 0x2000 and cp <= 0x200A)
        or cp == 0x2028 or cp == 0x2029 or cp == 0x202F
        or cp == 0x205F or cp == 0x3000
end

-- Returns a string (0+ chars). Empty string means strip.
local function normalizeCharacter(char, cp)
    if CONFIG.ENABLE_ZEROWIDTH_STRIP and TRANSFORMS.zerowidth[cp] then
        return ""
    end

    -- Emoji / enclosed first (can be multi-letter)
    if CONFIG.ENABLE_ANTI_BYPASS and CONFIG.ENABLE_EMOJI_TRANSFORM then
        local em = TRANSFORMS.emoji[cp]
        if em then return em end
    end

    -- Homoglyph by codepoint
    if CONFIG.ENABLE_ANTI_BYPASS and CONFIG.ENABLE_UNICODE then
        local mapped = TRANSFORMS.homoglyph[cp]
        if mapped then return mapped end
    end

    -- Fullwidth → ASCII
    if CONFIG.ENABLE_ANTI_BYPASS and CONFIG.ENABLE_UNICODE
        and cp >= 0xFF01 and cp <= 0xFF5E then
        char = string.char(cp - 0xFEE0)
    end

    char = string.lower(char)

    if char:match("^[a-z]$") then return char end

    if char:match("^%d$") then
        if CONFIG.ENABLE_ANTI_BYPASS and CONFIG.ENABLE_NUMBER_TRANSFORM then
            local mapped = TRANSFORMS.numbers[char]
            if mapped ~= nil then return mapped end
        end
        return ""
    end

    if isWhitespace(cp) then return " " end

    if CONFIG.ENABLE_ANTI_BYPASS and CONFIG.ENABLE_SPECIAL_TRANSFORM then
        local mapped = TRANSFORMS.specials[char]
        if mapped ~= nil then return mapped end
    end

    return ""
end

local function normalizeText(input)
    local output, positions = {}, {}
    local ok, err = pcall(function()
        for position, cp in utf8.codes(input) do
            local nextPos = utf8.offset(input, 2, position)
            local character = input:sub(position, (nextPos or (#input + 1)) - 1)
            local normalized = normalizeCharacter(character, cp)

            if normalized and #normalized > 0 then
                for i = 1, #normalized do
                    local ch = normalized:sub(i, i)
                    if CONFIG.ENABLE_ANTI_BYPASS and CONFIG.ENABLE_REPEAT_DETECTION
                        and ch ~= " " and #output > 0
                        and output[#output] == ch then
                        positions[#positions].last = (nextPos or (#input + 1)) - 1
                    else
                        output[#output + 1] = ch
                        positions[#positions + 1] = {
                            first = position,
                            last = (nextPos or (#input + 1)) - 1,
                        }
                    end
                end
            end
        end
    end)
    if not ok then
        log("UTF-8 normalize error:", err)
        return nil, nil
    end
    return table.concat(output), positions
end

-- ============================================================
-- PARSER + COMPILER
-- ============================================================
local function parseBlocklist(raw)
    local words = {}
    if type(raw) ~= "string" then return words end
    for line in raw:gmatch("[^\r\n]+") do
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            for word in line:gmatch("[^,]+") do
                word = word:match("^%s*(.-)%s*$")
                if word ~= "" then
                    words[#words + 1] = word
                end
            end
        end
    end
    return words
end

local function buildBlocklist(words)
    local buckets, seen = {}, {}
    local compiledCount = 0

    for _, word in ipairs(words) do
        if type(word) == "string" and #word <= CONFIG.MAX_WORD_LENGTH then
            local normalized = normalizeText(word)
            if normalized then
                normalized = normalized:match("^%s*(.-)%s*$") or ""
                if #normalized >= 2 and normalized:match("^[a-z ]+$") and not seen[normalized] then
                    seen[normalized] = true
                    local first = normalized:sub(1, 1)
                    if first ~= " " then
                        buckets[first] = buckets[first] or {}
                        buckets[first][#buckets[first] + 1] = normalized
                        compiledCount += 1
                    end
                end
            end
        end
    end

    for _, bucket in pairs(buckets) do
        table.sort(bucket, function(a, b) return #a > #b end)
    end
    return buckets, compiledCount
end

-- ============================================================
-- STATE + LOAD
-- ============================================================
local compiledBuckets = {}
local compiledCount = 0
local listLoaded = false

local function loadBlocklist()
    local raw = readDataFile(CONFIG.BLOCKLIST_FILE)
    local source = "file"

    if not raw then
        warnLog("blocklist.txt not found or unreadable — using embedded fallback")
        raw = table.concat(FALLBACK_WORDS, "\n")
        source = "fallback"
    end

    local words = parseBlocklist(raw)
    local buckets, count = buildBlocklist(words)
    compiledBuckets = buckets
    compiledCount = count
    listLoaded = count > 0

    log("Compiled", compiledCount, "entries from", source)
    if not listLoaded then
        warnLog("No valid words after normalization")
    end
end

-- ============================================================
-- MATCHING
-- ============================================================
local function hasValidBoundaries(text, startPos, endPos)
    local before = text:sub(startPos - 1, startPos - 1)
    local after  = text:sub(endPos + 1, endPos + 1)
    if before ~= "" and before:match("^[a-z]$") then return false end
    if after  ~= "" and after:match("^[a-z]$")  then return false end
    return true
end

local function findMatches(normalizedText)
    local matches = {}
    if not normalizedText or normalizedText == "" then return matches end

    for firstChar, bucket in pairs(compiledBuckets) do
        local searchPos = 1
        while true do
            local firstPos = normalizedText:find(firstChar, searchPos, true)
            if not firstPos then break end

            for _, word in ipairs(bucket) do
                local wStart, wEnd = normalizedText:find(word, firstPos, true)
                if wStart and hasValidBoundaries(normalizedText, wStart, wEnd) then
                    matches[#matches + 1] = { first = wStart, last = wEnd, word = word }
                    if CONFIG.ACTION_MODE == "block" then return matches end
                end
            end
            searchPos = firstPos + 1
        end
    end
    return matches
end

local function mapMatches(matches, positions)
    local mapped = {}
    for _, m in ipairs(matches) do
        local f = positions[m.first]
        local l = positions[m.last]
        if f and l then
            mapped[#mapped + 1] = { first = f.first, last = l.last }
        end
    end
    return mapped
end

local function mergeRanges(ranges)
    table.sort(ranges, function(a, b) return a.first < b.first end)
    local merged = {}
    for _, r in ipairs(ranges) do
        local prev = merged[#merged]
        if prev and r.first <= prev.last + 1 then
            prev.last = math.max(prev.last, r.last)
        else
            merged[#merged + 1] = { first = r.first, last = r.last }
        end
    end
    return merged
end

local function censorMessage(original, ranges)
    ranges = mergeRanges(ranges)
    local result, cursor = {}, 1
    for _, r in ipairs(ranges) do
        result[#result + 1] = original:sub(cursor, r.first - 1)
        local matched = original:sub(r.first, r.last)
        local charCount = utf8.len(matched) or #matched
        result[#result + 1] = string.rep("#", charCount)
        cursor = r.last + 1
    end
    result[#result + 1] = original:sub(cursor)
    return table.concat(result)
end

-- ============================================================
-- FILTER
-- ============================================================
local function createBlockProps()
    local p = Instance.new("TextChatMessageProperties")
    p.Text = ""
    p.PrefixText = ""
    return p
end

local function createCensorProps(text)
    local p = Instance.new("TextChatMessageProperties")
    p.Text = text
    return p
end

local function filterMessage(message)
    if not message or not message.TextSource then return nil end
    local original = message.Text
    if type(original) ~= "string" or original == "" or not listLoaded then return nil end

    local normalized, positions = normalizeText(original)
    if not normalized or normalized == "" then return nil end

    local matches = findMatches(normalized)
    if #matches == 0 then return nil end

    local originalRanges = mapMatches(matches, positions)
    if #originalRanges == 0 then return nil end

    log("Blocked | matches:", #matches, "| uid:", message.TextSource.UserId)

    if CONFIG.ACTION_MODE == "block" then
        return createBlockProps()
    end
    if CONFIG.ACTION_MODE == "censor" then
        return createCensorProps(censorMessage(original, originalRanges))
    end
    return nil
end

-- ============================================================
-- ANTI-NSFW
-- ============================================================
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local localPlayer = Players.LocalPlayer

local blockedAnims = {}
local blockedAnimCount = 0
local hiddenChars = {}

local function loadBlockedAnims()
    local raw = readDataFile(CONFIG.BLOCKED_ANIMS_FILE)
    if raw then
        for line in raw:gmatch("[^\r\n]+") do
            local id = (line:gsub("#.*$", "")):match("^%s*(%d+)%s*$")
            if id and not blockedAnims[id] then
                blockedAnims[id] = true
                blockedAnimCount += 1
            end
        end
    end
    if blockedAnimCount == 0 then
        warnLog("blocked_animations.txt not found or empty — using embedded fallback")
        for _, id in ipairs(FALLBACK_ANIMS) do
            blockedAnims[id] = true
            blockedAnimCount += 1
        end
    end
end

local function hideChar(char)
    if hiddenChars[char] then return end
    hiddenChars[char] = true
    local saved = {}
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Decal") then
            saved[d] = d.Transparency
            d.Transparency = 1
        end
    end
    task.delay(CONFIG.ANTI_NSFW_HIDE_SECONDS, function()
        for d, t in pairs(saved) do
            if d.Parent then d.Transparency = t end
        end
        hiddenChars[char] = nil
    end)
end

local function checkTrack(char, track)
    local anim = track.Animation
    local id = anim and tostring(anim.AnimationId):match("%d+")
    if id and blockedAnims[id] then
        pcall(track.Stop, track, 0)
        hideChar(char)
    end
end

local function hookAnimator(char)
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
    if not animator then return end
    animator.AnimationPlayed:Connect(function(track) checkTrack(char, track) end)
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        checkTrack(char, track)
    end
end

local function scanChar(char)
    if CONFIG.ANTI_NSFW_STRIP_ACCESSORIES then
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Accessory") then v:Destroy() end
        end
    end
    if CONFIG.ANTI_NSFW_DEFAULT_CLOTHES then
        local shirt = char:FindFirstChildOfClass("Shirt")
        local pants = char:FindFirstChildOfClass("Pants")
        local graphic = char:FindFirstChildOfClass("ShirtGraphic")
        if shirt then shirt.ShirtTemplate = "rbxassetid://144076357" end
        if pants then pants.PantsTemplate = "rbxassetid://144076759" end
        if graphic then graphic:Destroy() end
    end
end

local function hookPlayer(plr)
    plr.CharacterAppearanceLoaded:Connect(scanChar)
    plr.CharacterAdded:Connect(function(char) task.spawn(hookAnimator, char) end)
    local char = plr.Character
    if char then
        scanChar(char)
        task.spawn(hookAnimator, char)
    end
end

local function startAntiNsfw()
    loadBlockedAnims()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= localPlayer then hookPlayer(plr) end
    end
    Players.PlayerAdded:Connect(hookPlayer)
end

-- ============================================================
-- HOOK
-- ============================================================
if _G.__UltimateChatBlockerInstalled then
    warnLog("Already installed")
    return
end
_G.__UltimateChatBlockerInstalled = true

if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
    TextChatService.OnIncomingMessage = function(message)
        local ok, result = pcall(filterMessage, message)
        if not ok then
            warnLog("Filter error (message allowed):", result)
            return nil
        end
        return result
    end
else
    warnLog("Chat filter needs new TextChatService — chat filter off")
end

if CONFIG.DISABLE_PAUSED_NOTICE then
    pcall(GuiService.SetGameplayPausedNotificationEnabled, GuiService, false)
end

if CONFIG.ENABLE_ANTI_NSFW then
    startAntiNsfw()
end

-- ============================================================
-- INIT
-- ============================================================
loadBlocklist()

print("==========================================")
print(" Ultimate Chat Blocker v3.9")
print("==========================================")
print("Action:", CONFIG.ACTION_MODE)
print("Anti-bypass:", CONFIG.ENABLE_ANTI_BYPASS)
print("Number transform:", CONFIG.ENABLE_NUMBER_TRANSFORM)
print("Special transform:", CONFIG.ENABLE_SPECIAL_TRANSFORM)
print("Emoji transform:", CONFIG.ENABLE_EMOJI_TRANSFORM)
print("Zero-width strip:", CONFIG.ENABLE_ZEROWIDTH_STRIP)
print("Word file:", CONFIG.BLOCKLIST_FILE)
print("Transforms file:", CONFIG.TRANSFORMS_FILE)
print("Entries:", compiledCount)
print("Loaded:", listLoaded)
print("Anti-NSFW:", CONFIG.ENABLE_ANTI_NSFW, "| blocked animations:", blockedAnimCount)
print("Paused notice disabled:", CONFIG.DISABLE_PAUSED_NOTICE)
print("Canary:", _meta.s)
print("==========================================")
print("[UltimateChatBlocker] Ready |", _meta.s)
