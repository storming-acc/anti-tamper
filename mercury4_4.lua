-- Mercury v4.4 antitamper (vibecoded shit)
-- Kindly leaked by ESA ;) (If you read this devex: Kill yourself and stop vibecoding)

-- ALSO his vibecoded antitamper so shit doesnt even run on 80% of executor probably, liek only verified working was Potassium
-- and it runs in studio but thats useless information because its so damn shit
local function v1()
    local v2 = table.pack(pcall(tostring))
    local v3 = table.pack(pcall(bit32.bxor, {}))
    local v4 = pcall(table.unpack, table.create(7860, 1), 1, 7860)
    local v5 = table.pack(coroutine.resume(coroutine.create(pcall), debug.info, 1, "s"))
    local v6 = table.pack(coroutine.resume(coroutine.create(debug.info), 1, "s"))
    local v7 = table.pack(coroutine.wrap(pcall)(debug.info, 2, "s"))
    local v8, v9 = pcall(utf8.nfdnormalize, utf8.char(48912, 46087, 45122))
    local v10 = table.pack(debug.info(buffer.create, "sln"))
    local v11 = table.concat({
        tostring(v2[2]),
        tostring(v3[2]),
        coroutine.status(coroutine.create(string.byte)),
        tostring(v4),
        tostring(v5[3]),
        tostring(v6[2]),
        tostring(v7[2]),
        v8 and tostring(v9) or "",
        tostring(v10[1]),
    })
    local v12 = 38027177961
    local v13 = 16098415434
    for v14 = 1, #v11 do
        local v15 = string.byte(v11, v14)
        v12 = (v12 * 7971 + v15) % 67108864
        v13 = (v13 * 1233 + v15) % 67108864
    end
    return v12, v13
end

local function v16()
    local v17 = Random.new(1708803932)
    local v18 = v17:NextInteger(737, 705160159) % 67108864
    local v19 = v17:NextInteger(244, 568473) % 67108864

    local v20 = Instance.new("IntValue")
    v20.Value = 71.6
    v20:SetAttribute("a_cfdq", 414)
    local v21 = math.floor((v20.Value + v20:GetAttribute("a_cfdq") + 2) * 1024) % 67108864
    v20:Destroy()

    local v22 = SharedTable.new({})
    local v23 = SharedTable.size(v22) % 67108864

    local v24 = Vector2.new(-4.75, 3.75)
    local v25 = Vector2.new(1.5, 2.5)
    local v26 = math.floor((v24:Angle(v25, true) + 4) * 512) % 67108864

    local v27 = CFrame.lookAlong(
        Vector3.new(3.25, 7.5, -4),
        Vector3.new(-3.25, 1.5, -5.75),
        Vector3.new(-1.75, -1.5, 2)
    ):Orthonormalize():Inverse()

    local v28 = math.floor((v27.X + 256) * 256) % 67108864
    local v29 = math.floor((v27.Y + 256) * 256) % 67108864
    local v30 = math.floor((v27.Z + 256) * 256) % 67108864
    local v31 = math.floor((v27.UpVector.X + 2) * 512) % 67108864

    local v32 = Instance.new("EulerRotationCurve")
    v32.RotationOrder = Enum.RotationOrder.ZXY
    local v33 = Enum.KeyInterpolationMode.Cubic

    local v34 = FloatCurveKey.new(0, 0.375, v33)
    v34.RightTangent = 0
    local v35 = FloatCurveKey.new(4, -0.25, v33)
    v35.LeftTangent = -0.75
    v32:X():SetKeys({ v34, v35 })

    local v36 = FloatCurveKey.new(0, -0.375, v33)
    v36.RightTangent = 0
    local v37 = FloatCurveKey.new(4, 0.875, v33)
    v37.LeftTangent = -0.125
    v32:Y():SetKeys({ v36, v37 })

    local v38 = FloatCurveKey.new(0, 0.625, v33)
    v38.RightTangent = -0.375
    local v39 = FloatCurveKey.new(4, 0, v33)
    v39.LeftTangent = -0.375
    v32:Z():SetKeys({ v38, v39 })

    local v40, v41, v42 = v32:GetRotationAtTime(1):GetComponents()
    local v43 = math.floor((v40 + 256) * 256) % 67108864
    local v44 = math.floor((v41 + 256) * 256) % 67108864
    local v45 = math.floor((v42 + 256) * 256) % 67108864

    local v46 = game:GetService("TweenService")
    local v47, v48 = v46:SmoothDamp(3.75, 10.75, 2.5, 0.625, 31, 0.0625)
    local v49 = v46:SmoothDamp(v47, -8, v48, 0.375, 31, 0.0625)
    local v50 = Vector3.new(-1, 2, -0.5)
    local v51 = Vector3.new(12.5, -12.25, 7.5)
    local v52 = Vector3.new(-1.75, -1.5, 2)
    local v53, v54 = v46:SmoothDamp(v50, v51, v52, 0.625, 31, 0.0625)

    return {
        v18,
        v19,
        v21,
        v23,
        v26,
        v28,
        v29,
        v30,
        v31,
        v43,
        v44,
        v45,
        math.floor((v47 + 2) * 1024) % 67108864,
        math.floor((v49 + 2) * 1024) % 67108864,
        math.floor((v53.X + 64) * 512) % 67108864,
        math.floor((v53.Y + 64) * 512) % 67108864,
        math.floor((v53.Z + 64) * 512) % 67108864,
        math.floor((v54.X + 2) * 1024) % 67108864,
    }
end

local function v55(v56)
    local v57 = 217902183
    v57 = (v57 + v56[1]) % 67108864
    v57 = (v57 * 633 + v56[3]) % 67108864
    v57 = (v57 * 993 + v56[4]) % 67108864
    v57 = (v57 * 395 + v56[8]) % 67108864
    v57 = (v57 * 379 + v56[9]) % 67108864
    v57 = (v57 * 417 + v56[10]) % 67108864

    local v58 = (218141 + v56[2] * 889 + bit32.bxor(v56[5], 13785) * 727) % 67108864
    local v59 = (bit32.bxor(v56[6], 31355) * 783 + v56[11] * 263 + v56[11] * 263) % 67108864
    local v60 = ((v59 + v56[12]) % 67108864 + v58) % 67108864
    local v61 = (
        v56[13] * 751
        + v56[14] * 777
        + v56[7] * 965
        + v56[8] * 463
        + v56[13] * 649
        + v56[14] * 939
        + v56[15] * 961
        + v56[16] * 827
        + v56[17] * 585
        + v56[18] * 657
    ) % 67108864

    return v57, (v60 + v61) % 67108864
end

local function v62()
    local v63 = table.pack(pcall(v1))
    local v64, v65
    if v63[1] then
        v64, v65 = v63[2], v63[3]
    else
        v64, v65 = 48005278, 49529132
    end

    local v66 = table.pack(pcall(v16))
    local v67, v68
    if v66[1] then
        v67, v68 = v55(v66[2])
    else
        v67, v68 = 52775969, 62585430
    end

    return (v64 + v67 + 4770691) % 67108864, (v65 + v68 + 13056298) % 67108864
end

local v69, v70 = v62()

local function v71()
    return {
        Instance.new,
        Vector3.new,
        Vector2.new,
        CFrame.lookAlong,
        Random.new,
        SharedTable.new,
        SharedTable.size,
        FloatCurveKey.new,
        pcall,
        tostring,
        bit32.bxor,
        debug.info,
        utf8.nfdnormalize,
        utf8.char,
        table.pack,
        table.unpack,
        table.concat,
        table.create,
        string.byte,
        math.floor,
        buffer.create,
    }
end

local v72 = v71()

local function v73()
    local v74 = v71()

    for v75 = 1, #v72 do
        if v74[v75] ~= v72[v75] then
            return false, v75
        end
    end

    local v76, v77 = v62()
    if v76 ~= v69 or v77 ~= v70 then
        return false, 0
    end

    return true, v76, v77
end

return v73, v69, v70
