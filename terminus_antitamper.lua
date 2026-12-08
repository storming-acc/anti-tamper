-- deobfuscated by 2hbj
-- method: deobfuscation
-- tools used: 2hbj's private deobfuscator, AI renaming
-- time: 18min 39sec

local byteRef, charRef, concatRef, tonumberRef = string.byte, string.char, table.concat, tonumber
local packRef, unpackRef = table.pack, table.unpack
local getfenvRef, environment = getfenv, getfenv()
local debugRef, gethookRef = debug, debug and debug.gethook

local MODULUS = 4294967291
local MULTIPLIER = 65599
local BOOTSTRAP_SEED = 1298494561
local EXPECTED_BLOB_HASH = 3361502944
local KEY_A, KEY_B = 180, 188

local decoyLines = {
    "结束処理_中断・完成",
    "ＲＥＡＤＹ□｛保守｝　更新-待機::（検査）",
    "【検査】ー接続＝切断・復旧",
    "（初期化／「修復」：：ｖｍ）",
    "１２３中断／『変換』／整理＝確認ｉｎｉｔ",
    "（記録）_再開::集計",
    "＜待機＞、圧縮：：生成",
    "「【初期化】＝復旧・＜選択＞」",
    "計算ー初期化◆中断::ｓｔａｃｋ",
    "ｖｍー復号・判定::取得"
}

local function abort()
    return (nil)(decoyLines, "ＲＥＡＤＹ＝判定・抽出::復旧隱ｭ●ｼ損壊：：保守")
end

local primitivesReplaced = byteRef ~= string.byte
    or getfenvRef ~= getfenv
    or packRef ~= table.pack
    or unpackRef ~= table.unpack
    or debugRef ~= debug

if primitivesReplaced then
    abort()
end

if gethookRef ~= nil then
    local ok, hook = pcall(gethookRef)
    if ok and hook ~= nil then
        abort()
    end
end

local function rollingHash(seed, value)
    return (seed * MULTIPLIER + value) % MODULUS
end

local function hashBytes(seed, blob)
    for index = 1, #blob do
        seed = rollingHash(seed, byteRef(blob, index))
    end
    return seed
end

local function guardBlob(blob)
    local digest = hashBytes(0, blob)
    local mixed = (digest + KEY_A * 7 + KEY_B * 13 + 59) % MODULUS
    if mixed ~= EXPECTED_BLOB_HASH then
        abort()
    end
    return mixed == EXPECTED_BLOB_HASH and 0 or 1 + (mixed - EXPECTED_BLOB_HASH) % 255
end

local function guardFrame(frame, blob, byteOffset, argCount, captured, instructionTable, expectedBytes)
    if not frame.firstRun then
        local digest = BOOTSTRAP_SEED
        digest = rollingHash(digest, byteOffset)
        digest = rollingHash(digest, argCount)
        digest = rollingHash(digest, frame.value)
        digest = rollingHash(digest, #instructionTable)
        for index = 1, #instructionTable do
            local entry = instructionTable[index]
            digest = rollingHash(digest, entry.offset)
            digest = rollingHash(digest, entry.count)
        end
        digest = rollingHash(digest, #captured)
        for index = 1, #captured do
            digest = rollingHash(digest, captured[index])
        end
        local claimed = byteRef(expectedBytes, 1)
            + byteRef(expectedBytes, 2) * 256
            + byteRef(expectedBytes, 3) * 65536
            + byteRef(expectedBytes, 4) * 16777216
        if digest ~= claimed then
            abort()
        end
        if byteOffset < 1 or argCount < 0 or byteOffset + argCount - 1 > #blob then
            abort()
        end
        frame.firstRun = true
    end
end

local function guardInstruction(frame, blob, byteOffset, argCount, registerLists, expectedBytes, counter)
    if gethookRef ~= nil and gethookRef() ~= nil then
        abort()
    end
    if string.byte ~= byteRef then
        abort()
    end
    if byteOffset + argCount - 1 > #blob then
        abort()
    end
    local digest = BOOTSTRAP_SEED
    digest = rollingHash(digest, byteOffset)
    digest = rollingHash(digest, argCount)
    digest = rollingHash(digest, #counter)
    for index = 1, #counter do
        local list = counter[index]
        digest = rollingHash(digest, #list)
        for inner = 1, #list do
            digest = rollingHash(digest, byteRef(list, inner))
        end
    end
    digest = rollingHash(digest, #counter)
    local claimed = byteRef(expectedBytes, 1)
        + byteRef(expectedBytes, 2) * 256
        + byteRef(expectedBytes, 3) * 65536
        + byteRef(expectedBytes, 4) * 16777216
    if digest ~= claimed then
        abort()
    end
    return digest == claimed and 0 or 1 + (digest - claimed) % 255
end

local function decodeString(blob, salt)
    local last, secondLast = byteRef(blob, -2, -1)
    local body = {}
    local leading = (byteRef(blob, 1) - (last + secondLast + salt)) % 256
    for index = 2, #blob - 2 do
        body[index - 1] = charRef((byteRef(blob, index) - (last + index * secondLast + salt)) % 256)
    end
    local text = concatRef(body)
    if leading == 1 then
        return tonumberRef(text)
    end
    return text
end

return {
    abort = abort,
    primitivesReplaced = primitivesReplaced,
    guardBlob = guardBlob,
    guardFrame = guardFrame,
    guardInstruction = guardInstruction,
    decodeString = decodeString,
    constants = {
        modulus = MODULUS,
        multiplier = MULTIPLIER,
        bootstrapSeed = BOOTSTRAP_SEED,
        expectedBlobHash = EXPECTED_BLOB_HASH,
        keyA = KEY_A,
        keyB = KEY_B
    }
}
