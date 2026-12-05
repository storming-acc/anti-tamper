-- Dexfuscator v5.8.5 BETA outer loader (recovered)
-- Final body:
-- loadstring(game:HttpGet("https://dexapi1.up.railway.app/raw/TOeTcC5lKVfhcZwY4aDWpE-1"))()
-- Remote is a second custom VM (~173KB), not plain Lua.

local type_ = type
local pcall_ = pcall
local xpcall_ = xpcall
local tostring_ = tostring
local error_ = error
local warn_ = warn
local string_ = string
local table_ = table
local math_ = math
local rawequal_ = rawequal

if type_(string_) ~= "table" or type_(table_) ~= "table" or type_(math_) ~= "table" then
	if warn_ then warn_("[DEX] Tamper Detected") end
	error_("[DEX] Tamper Detected")
end

do
	local ws = workspace
	if ws ~= nil and type_(ws) == "userdata" then
		local ok, g = pcall_(function() return ws.Gravity end)
		if ok and type_(g) == "number" and (g < 50 or g > 500) then return end
		if ok and g == nil then return end
	end
end

local game_ = game
local Instance_ = Instance
if not game_ or type_(game_) ~= "userdata" then
	if warn_ then warn_("[DEX] Tamper Detected No Source For You :D [.gg/dexfinder]") end
	return
end
if not Instance_ or type_(Instance_) ~= "table" then
	if warn_ then warn_("[DEX] Tamper Detected") end
	return
end

if _G and type_(_G) == "table" then
	if _G.pcall ~= nil and not rawequal_(_G.pcall, pcall_) then
		if warn_ then warn_("[DEX] Tamper Detected") end
		error_("[DEX] Tamper Detected")
	end
	if _G.type ~= nil and not rawequal_(_G.type, type_) then
		if warn_ then warn_("[DEX] Tamper Detected") end
		error_("[DEX] Tamper Detected")
	end
	if _G.error ~= nil and not rawequal_(_G.error, error_) then
		if warn_ then warn_("[DEX] Tamper Detected") end
		error_("[DEX] Tamper Detected")
	end
	if _G.tostring ~= nil and not rawequal_(_G.tostring, tostring_) then
		if warn_ then warn_("[DEX] Tamper Detected") end
		error_("[DEX] Tamper Detected")
	end
end

local genv, renv = nil, nil
if type_(getgenv) == "function" then
	local ok, v = pcall_(getgenv)
	if ok then genv = v end
end
if type_(getrenv) == "function" then
	local ok, v = pcall_(getrenv)
	if ok then renv = v end
end

if genv ~= nil and type_(genv) == "table" then
	if genv.type ~= nil and type_(genv.type) ~= "function" then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
	if genv.pcall ~= nil and type_(genv.pcall) ~= "function" then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
	if genv.error ~= nil and type_(genv.error) ~= "function" then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
end

do
	local ok, hs = pcall_(function() return game_:GetService("HttpService") end)
	-- HttpService probe present in v5.8.5 (value stored, used later by loader checks)
end

if type_(coroutine) ~= "table" then
	if warn_ then warn_("[DEX] Tamper Detected") end
	return
end

do
	local co = coroutine.create(function()
		coroutine.yield(1)
		return 2
	end)
	local ok1, v1 = coroutine.resume(co)
	if not ok1 or v1 ~= 1 then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
	local ok2, v2 = coroutine.resume(co)
	if not ok2 or v2 ~= 2 then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
	if coroutine.status(co) ~= "dead" then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
end

if type_(debug) == "table" then
	local info = debug.info
	local tb = debug.traceback
	if info ~= nil and type_(info) ~= "function" then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
	if tb ~= nil and type_(tb) ~= "function" then
		if warn_ then warn_("[DEX] Tamper Detected") end
		return
	end
	if type_(string.dump) == "function" then
		local ok = pcall_(string.dump, function() return 1 end)
		if not ok then
			if warn_ then warn_("[DEX] Tamper Detected") end
			return
		end
	end
end

-- layer1 decrypt (v5.8.5):
-- Hoe = 189 bxor 244 = 73
-- qOQ = 216 bxor 101 = 189
-- byte = bxor(hex, (qOQ + index*17) % 256)
-- byte = (byte - Hoe - index*31 % 256) % 256
-- extra rolling hashes on ciphertext (fail -> [DEX] Tamper Detected / Failed)
--
-- layer2 opcode table -> final:

loadstring(game:HttpGet("https://dexapi1.up.railway.app/raw/TOeTcC5lKVfhcZwY4aDWpE-1"))()
