return (function(pu1, pu2, pu3, pu4, pu5, pu6, pu7)
	return function()
		-- upvalues: (ref) pu7, (ref) pu2, (ref) pu3, (ref) pu4, (ref) pu1, (ref) pu5, (ref) pu6
		setmetatable({
			["function"] = 1,
			["nil"] = 1
		}, {
			["__index"] = function()
				return 0
			end
		})
		local vu8 = setmetatable({
			[true] = 1
		}, {
			["__index"] = function()
				return 0
			end
		})
		local vu9 = {}
		local function vu14(p10, p11)
			local v12 = {}
			for v13 = 1, #p10 do
				p11 = (97 * p11 + 33) % 256
				v12[v13] = string.char(bit32.bxor(p10[v13], p11))
			end
			return table.concat(v12)
		end
		local function vu21(p15)
			local v16 = 2166136261
			for v17 = 1, #p15 do
				local v18 = bit32.bxor(v16, string.byte(p15, v17))
				local v19 = (v18 - v18 % 65536) / 65536
				local v20 = v18 % 65536
				v16 = (v19 * 16777619 % 65536 * 65536 + v20 * 16777619 % 4294967296) % 4294967296
			end
			return v16
		end
		local function vu25(p22, ...)
			if type(p22) ~= "function" then
				return false, nil
			end
			local v23, v24 = pcall(p22, ...)
			return v23 and true or false, v23 and v24 and v24 or nil
		end
		local function vu33(p26, p27)
			-- upvalues: (ref) vu21
			if type(p26) ~= "table" then
				return 0
			end
			local v28 = nil
			local v29 = {}
			local v30 = 0
			while true do
				local v31
				v28, v31 = next(p26, v28)
				if v28 == nil then
					break
				end
				if type(v28) == "string" then
					local v32 = vu21(v28)
					if p27[v32] and not v29[v32] then
						v29[v32] = true
						v30 = v30 + 1
					end
				end
			end
			return v30
		end
		local function vu35(p34)
			-- upvalues: (ref) vu8
			if type(p34) == "table" then
				return vu8[p34.what == "C"] + vu8[p34.source == "=[C]"] == 2
			else
				return false
			end
		end
		local function vu38()
			-- upvalues: (ref) vu21, (ref) pu7
			if type(identifyexecutor) == "function" then
				local v36, v37 = pcall(identifyexecutor)
				if v36 and (type(v37) == "string" and #v37 ~= 0) then
					return not pu7[vu21(string.lower(v37))]
				else
					return false
				end
			else
				return true
			end
		end
		local function vu41(p39)
			-- upvalues: (ref) vu9
			local v40 = {
				["__index"] = p39,
				["__newindex"] = p39,
				["__eq"] = p39,
				["__call"] = p39,
				["__tostring"] = p39,
				["__metatable"] = false
			}
			vu9[#vu9 + 1] = v40
			return v40
		end
		local function vu43(p42)
			-- upvalues: (ref) vu41
			return setmetatable({}, setmetatable(vu41(p42), vu41(p42)))
		end
		local function vu54(pu44)
			local function v45(...)
				return ...
			end
			local v46 = {
				["__tostring"] = pu44,
				["__call"] = v45,
				["__add"] = v45,
				["__sub"] = v45,
				["__mul"] = v45,
				["__div"] = v45,
				["__mod"] = v45,
				["__pow"] = v45,
				["__eq"] = v45,
				["__lt"] = v45,
				["__le"] = v45,
				["__concat"] = v45,
				["__index"] = v45,
				["__newindex"] = v45,
				["__metatable"] = false
			}
			local function vu49(p47, p48)
				return ({
					[p47] = false,
					[p48] = true
				})[p47]
			end
			local vu50 = setmetatable({}, v46)
			local function v52(p51)
				-- upvalues: (ref) vu49, (ref) vu50, (ref) pu44
				if vu49(vu50, p51) ~= true then
					pu44()
				end
			end
			v52(vu50(vu50, vu50, vu50(vu50), vu50()))
			v52(vu50(vu50 .. vu50, vu50 .. "", "" .. vu50))
			v52(vu50 + vu50 - vu50 * vu50 / vu50 % vu50 ^ vu50)
			local v53 = vu50
			v52(vu50(v53, vu50, vu50(), vu50(vu50), vu50(vu50, vu50)))
			vu50[vu50] = vu50
			v52(vu50[vu50])
			v52((function(...)
				-- upvalues: (ref) vu50
				return ..., vu50
			end)(v53, vu50))
			v46.__tostring = nil
		end
		local function vu78()
			-- upvalues: (ref) vu14, (ref) pu2, (ref) pu3, (ref) vu33, (ref) pu4, (ref) pu1, (ref) vu25, (ref) pu5, (ref) pu6, (ref) vu35, (ref) vu38, (ref) vu43, (ref) vu54
			local vu55 = false
			local function v56()
				-- upvalues: (ref) vu55
				vu55 = true
				error("::antitamper_crash::", 0)
			end
			local v57 = debug
			if ({
				[true] = false,
				[false] = true
			})[type(v57) == "table"] then
				return false, vu14(pu2, pu3)
			end
			if vu33(v57, pu4) < 8 then
				return false, vu14(pu1, pu3)
			end
			local v58, v59 = vu25(getfenv, 0)
			if not v58 or type(v59) ~= "table" then
				return false, vu14(pu1, pu3)
			end
			if vu33(v59, pu5) ~= 0 then
				return false, vu14(pu1, pu3)
			end
			if vu33(v59, pu6) ~= 0 then
				return false, vu14(pu1, pu3)
			end
			if string.dump ~= nil and type(string.dump) ~= "function" then
				return false, vu14(pu1, pu3)
			end
			local v60, v61 = vu25(v57.getinfo, v57.getinfo, "S")
			if not (v60 and vu35(v61)) then
				return false, vu14(pu1, pu3)
			end
			if type(v57.gethook) == "function" then
				local v62, v63 = vu25(v57.gethook)
				if v62 and v63 ~= nil then
					return false, vu14(pu1, pu3)
				end
			end
			local v64
			if type(iscclosure) ~= "function" then
				v64 = vu55
			else
				local v65, v66, v67 = ipairs({
					pcall,
					print,
					type,
					v57.getinfo,
					v57.traceback,
					setmetatable
				})
				v64 = vu55
				while true do
					local v68
					v67, v68 = v65(v66, v67)
					if v67 == nil then
						break
					end
					local v69, v70 = vu25(iscclosure, v68)
					if v69 and v70 == false then
						return false, vu14(pu1, pu3)
					end
				end
			end
			if type(game) == "userdata" or type(game) == "table" then
				local v71, v72 = vu25(function()
					return game:GetService("RunService")
				end)
				local v73, v74 = vu25(function()
					return game:GetService("RunService")
				end)
				if v71 and (v73 and (v72 and (v74 and not rawequal(v72, v74)))) then
					return false, vu14(pu1, pu3)
				end
			end
			if not vu38() then
				return false, vu14(pu1, pu3)
			end
			local v75, v76 = vu25(getfenv, 1)
			if v75 then
				pcall(setfenv, 1, vu43(v56))
			end
			local v77 = pcall(vu54, v56)
			if v75 then
				pcall(setfenv, 1, v76)
			end
			if not v77 or v64 then
				return false, vu14(pu1, pu3)
			end
			if type(loadstring) == "function" then
				pcall(loadstring, "-- " .. vu14(pu1, pu3))
			end
			return true, nil
		end
		local function vu85()
			-- upvalues: (ref) vu78, (ref) vu14, (ref) pu1, (ref) pu3
			if type(coroutine) ~= "table" or type(coroutine.create) ~= "function" then
				local v79, v80, v81 = pcall(vu78)
				return v79 and (v80 and true) or false, not v79 and vu14(pu1, pu3) or (v81 or vu14(pu1, pu3))
			else
				local v82, v83, v84 = coroutine.resume(coroutine.create(vu78))
				return v82 and (v83 and true) or false, not v82 and vu14(pu1, pu3) or (v84 or vu14(pu1, pu3))
			end
		end
		local v86 = vu85
		if type(setfenv) == "function" and (type(getfenv) == "function" and type(loadstring) == "function") then
			local v87 = "kf" .. tostring(math.random(1000, 9999))
			local v88 = string.format(" return function(...) local env = setmetatable({ [\"%s\"] = ... }, { __index = getfenv() }) return setfenv(function(...) return %s(...) end, env)(...) end ", v87, v87)
			local v89, v90 = pcall(loadstring, v88, "antitamper")
			if v89 and type(v90) == "function" then
				local v91, vu92 = pcall(v90)
				v86 = v91 and type(vu92) == "function" and function(...)
					-- upvalues: (ref) vu92, (ref) vu85
					return vu92(vu85, ...)
				end or v86
			end
		end
		local v93, v94 = v86()
		if not v93 then
			error(v94 or vu14(pu1, pu3), 0)
		end
		hi()
	end
end)({
	251,
	47,
	151,
	190,
	38,
	115,
	208,
	112,
	98,
	210,
	27,
	45,
	219,
	251,
	116,
	216,
	214,
	97,
	204,
	33,
	201,
	17,
	221,
	53,
	46,
	135,
	41,
	229,
	125,
	138,
	85,
	190,
	238,
	96,
	158,
	49,
	198,
	28,
	196,
	121,
	118,
	226,
	11,
	240,
	116,
	156,
	28,
	150,
	172,
	70,
	112,
	73,
	130,
	205,
	171,
	18,
	71,
	231,
	224,
	221,
	94,
	123,
	63,
	215,
	193,
	96,
	116,
	88,
	193,
	240,
	187,
	7,
	18,
	249,
	255,
	222,
	21,
	75,
	38,
	138,
	187,
	55,
	25,
	38,
	160,
	240
}, {
	250,
	103,
	181,
	209,
	22,
	54,
	246,
	64,
	81,
	183,
	52,
	16,
	152,
	169,
	125,
	207,
	199,
	63,
	137,
	114,
	162,
	17,
	193,
	52,
	51,
	206,
	26,
	236,
	110,
	203,
	88,
	162,
	238,
	93,
	133,
	127,
	178,
	7,
	220,
	60,
	37,
	151,
	11,
	250,
	104,
	146,
	76,
	169,
	240
}, 173, {
	[1483009432] = true,
	[1650094854] = true,
	[2413427264] = true,
	[900455091] = true,
	[2289340918] = true,
	[1014151086] = true,
	[1434093488] = true,
	[1844229899] = true,
	[3903896770] = true,
	[3963967276] = true,
	[1472053714] = true,
	[756319218] = true,
	[1812446903] = true,
	[3385188109] = true,
	[263456517] = true,
	[2510377811] = true,
	[1619794027] = true,
	[1069389032] = true,
	[190929972] = true,
	[2486430791] = true
}, {
	[1848096617] = true,
	[1175243680] = true,
	[1472924768] = true,
	[2208616936] = true,
	[3515544308] = true,
	[89508243] = true,
	[2176450131] = true
}, {
	[1822430918] = true,
	[3178035647] = true,
	[1087809794] = true,
	[584255902] = true,
	[1393642958] = true,
	[2055642252] = true,
	[751023380] = true
}, {
	[16987963] = true,
	[113193788] = true,
	[3761227558] = true,
	[3659520292] = true,
	[3867977558] = true,
	[2608177081] = true
})()
