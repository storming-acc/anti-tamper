--!nonstrict
local v1 = "Get your ass out of here"
local v2 = true
local v3 = false

local function v4()
	error(v1, 0)
end

local function v5(v)
	if v3 then
		warn("[guard] soft check failed: " .. tostring(v))
	end
	return false
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local v6 = game:GetService("Players")
local v7 = v6.LocalPlayer
while not v7 do
	task.wait()
	v7 = v6.LocalPlayer
end

local v8 = type(game) == "userdata" and typeof(game) == "Instance"
local v9 = getmetatable(game) == "The metatable is locked"
if not (v8 and v9) then v4() end

if pcall(function()
	Instance.new("Part"):__NonExistentMethodCallName123()
end) then v4() end

do
	local v10 = false
	game:GetChildren(function() v10 = true end)
	if v10 then v4() end
end

if #game:GetChildren() <= 5 then v4() end

do
	local v11 = 0
	local v12 = game:GetService("RunService").Heartbeat:Connect(function()
		v11 += 1
	end)
	local v13 = os.clock()
	task.wait(0.12)
	local v14 = os.clock() - v13
	if v12 then v12:Disconnect() end
	if v11 == 0 or v14 < 0.05 then v4() end
end

do
	local v15 = false
	pcall(function()
		local v16 = game:GetService("LocalizationService"):GetTranslatorForLocaleAsync("tv-tv")
		if typeof(v16) == "Instance" and v16:IsA("Translator")
			and type(v16.LocaleId) == "string" and #v16.LocaleId > 0 then
			v15 = true
		end
	end)
	if not v15 then v4() end
end

if not pcall(function()
	local v17 = game:GetService("CaptureService")
	if typeof(v17.CaptureBegan) ~= "RBXScriptSignal" then v4() end
	local v18 = v17.CaptureBegan:Connect(function() end)
	if typeof(v18) ~= "RBXScriptConnection" then v4() end
	v18:Disconnect()
	if v18.Connected ~= false then v4() end
end) then v4() end

if not pcall(function()
	local v19 = game:GetService("ContextActionService")
	if type(v19:GetAllBoundActionInfo()) ~= "table" then v4() end
	v19:BindAction("KenCheckAction", function() end, false, Enum.KeyCode.F)
	local v20 = v19:GetAllBoundActionInfo()
	if v20["KenCheckAction"] == nil then v4() end
	if type(v20["KenCheckAction"].inputTypes) ~= "table" then v4() end
	v19:UnbindAction("KenCheckAction")
end) then v4() end

if not (pcall(function() return game:IsA("DataModel") end)
	and pcall(function() return workspace:IsA("Workspace") end)) then v4() end

if type(coroutine.running()) ~= "thread" then v4() end

do
	local v21 = rawget(getfenv(), "require") or rawget(_G, "require") or _G.require
	if type(v21) == "function" then
		for _, v22 in ipairs({
			"@lune/net", "@lune/fs", "@lune/process", "@lune/task",
			"@lune/roblox", "@lune/stdio", "@lune/luau", "@lune/serde",
		}) do
			local v23, v24 = pcall(v21, v22)
			if v23 and type(v24) == "table" then v4() end
		end
	end
end

do
	local v25, v26 = pcall(function() return v7.HasVerifiedBadge end)
	local v27, v28 = pcall(function() return v7.AccountAge end)
	if not (v25 and typeof(v26) == "boolean") then v4() end
	if not (v27 and typeof(v28) == "number") then v4() end
end

do
	local v29, v30 = pcall(function()
		return game:GetService("HttpService"):JSONDecode("[1, null, 3]")
	end)
	if not (v29 and type(v30) == "table" and v30[2] == nil) then v4() end
end

if v2 then
	local v31, v32 = pcall(function()
		return game:GetService("CoreGui"):FindFirstChild("RobloxGui")
	end)
	if not v31 or v32 == nil then v4() end
end

do
	local v33, v34 = pcall(function() return (game :: any)() end)
	if not v33 and v34 ~= nil then
		local v35 = tostring(v34)
		if not (string.find(v35, "attempt to call a userdata value")
			or string.find(v35, "attempt to call a Instance value")) then
			v4()
		end
	end
end

do
	local v36 = "ken_" .. tostring(math.random())
	_G[v36] = true
	if getfenv()[v36] ~= nil then v4() end
	_G[v36] = nil
end

do
	local v37, v38 = pcall(function() return v6:GetPlayerFromCharacter(workspace) end)
	if not (v37 and v38 == nil) then v4() end
end

do
	local v39 = game:GetService("GuiService")
	local v40 = v39.SelectedObject
	v39.SelectedObject = nil
	task.wait()
	if v39.SelectedObject ~= nil then v4() end
	local v41 = Instance.new("Part")
	if pcall(function() v39.SelectedObject = v41 :: any end) then v4() end
	v39.SelectedObject = v40
end

local function v42(v43, v44)
	local v45, v46 = pcall(v44)
	if not v45 or v46 ~= true then v5(v43) end
end

local function v47()
	local v48, v49 = 0, false
	local v50 = os.clock()
	local v51 = coroutine.create(function()
		for v52 = 1, 20001 do v48 = v52 end
		v49 = true
	end)
	if not coroutine.resume(v51) then return true end
	if os.clock() - v50 > 0.25 then return true end
	if coroutine.status(v51) == "dead" and v48 == 19999 then return true end
	return false
end
if v47() then v5("scheduler probe") end

local function v53(v54)
	local v55, v56, v57 = v54.game, v54.workspace, v54.typeof
	if type(v55) ~= "userdata" or type(v56) ~= "userdata" or type(v57) ~= "function" then
		return false
	end
	for _, v58 in ipairs({ "Players", "RunService", "Lighting", "TweenService",
		"HttpService", "ReplicatedStorage", "SoundService" }) do
		local v59, v60 = pcall(function() return v55:GetService(v58) end)
		if not v59 or v60 == nil or v57(v60) ~= "Instance" then return false end
	end
	local v61 = pcall(function()
		local v62, v63 = v55:GetService("HttpService"), v55:GetService("TweenService")
		local v64 = v62:GenerateGUID(false)
		local v65 = v62:JSONDecode(v62:JSONEncode({ lumora = 1 }))
		local v66 = v63:GetValue(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
		assert(v56:FindFirstAncestorOfClass("DataModel") == v55)
		assert(type(v64) == "string" and #v64 == 36)
		assert(v65.lumora == 1)
		assert(type(v66) == "number" and v66 >= 0 and v66 <= 1)
	end)
	if not v61 then return false end
	if type(v54.newproxy) == "function" then
		local v67, v68 = pcall(v54.newproxy, false)
		if not v67 or type(v68) ~= "userdata" then return false end
	end
	return true
end

local v69 = (function()
	local v70, v71 = pcall(getfenv, 0)
	if v70 and type(v71) == "table" then return v71 end
	return _G or {}
end)()

if v69.game and v69.task and v69.typeof and v69.workspace then
	local v72 = game:GetService("RunService")
	v42("DataModel", function() return typeof(game) == "Instance" and game.ClassName == "DataModel" end)
	v42("Workspace", function() return typeof(workspace) == "Instance" and workspace:IsA("Workspace") end)
	v42("library", function()
		return type(string.byte) == "function" and type(string.char) == "function"
			and type(string.sub) == "function" and type(table.concat) == "function"
			and type(math.floor) == "function"
	end)
	v42("RunService state", function()
		if v72 == nil then return false end
		local v73, v74 = pcall(function() return v72:IsClient(), v72:IsServer() end)
		return v73 and v74 ~= nil
	end)
	v42("runtime integrity", function() return v53(v69) end)
	v42("datatypes", function()
		return typeof(Vector3.new(1, 2, 3)) == "Vector3" and typeof(CFrame.new()) == "CFrame"
			and typeof(UDim2.new()) == "UDim2" and typeof(Color3.new(1, 1, 1)) == "Color3"
	end)
	v42("Players", function() return v6 ~= nil and v6.ClassName == "Players" end)
	v42("LocalPlayer", function()
		if not v72:IsClient() then return true end
		local v75 = v6.LocalPlayer
		return v75 ~= nil and typeof(v75) == "Instance" and v75:IsA("Player")
	end)
	v42("stdlib", function()
		return string.sub("lumora", 1, 3) == "lum" and math.abs(-1) == 1
			and math.floor(1.9) == 1 and table.concat({ "lu", "mo", "ra" }) == "lumora"
	end)
	v42("coroutine", function()
		local v76, v77 = coroutine.resume(coroutine.create(function() return "ok" end))
		return v76 and v77 == "ok"
	end)
	v42("Workspace IsA", function() return workspace:IsA("Workspace") == true end)
	v42("RunService IsClient", function() return type(v72:IsClient()) == "boolean" end)
	v42("RunService IsServer", function() return type(v72:IsServer()) == "boolean" end)
	v42("RunService mode", function() return v72:IsClient() ~= v72:IsServer() end)
	v42("RunService IsRunning", function() return v72:IsRunning() end)
	v42("os.clock", function() return type(os.clock()) == "number" and os.clock() >= 0 end)
	v42("os.time", function() return type(os.time()) == "number" and os.time() > 0 end)
	v42("math.huge", function() return math.huge > 0 and math.huge == math.huge * 2 end)
	v42("TweenService GetValue", function()
		local v78 = game:GetService("TweenService"):GetValue(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
		return type(v78) == "number" and v78 >= 0 and v78 <= 1
	end)
	v42("Heartbeat", function()
		local v79 = 0
		local v80 = v72.Heartbeat:Connect(function() v79 += 1 end)
		if v80 then v80:Disconnect() end
		return true
	end)
end

local function v81()
	local v82 = function(v83) return v83 end
	local v84 = function(v85) return game:GetService(v85) end
	local v86 = v84("Lighting")
	local v87 = {
		v82(function() return type(game.JobId) == "string" and #game.JobId > 0 end),
		v82(function() return game.PlaceId > 0 end),
		v82(function() return game.ClassName == "DataModel" end),
		v82(function() return workspace.ClassName == "Workspace" end),
		v82(function() return not pcall(function() game:GetService("EnvCheckFakeService00000") end) end),
		v82(function() return v6.LocalPlayer.UserId > 0 end),
		v82(function() return type(tick()) == "number" and tick() > 0 end),
		v82(function() return typeof(CFrame.new()) == "CFrame" end),
		v82(function() return typeof(Vector3.new()) == "Vector3" end),
		v82(function() return typeof(UDim2.new()) == "UDim2" end),
		v82(function() return not pcall(function() Instance.new("FakeEnvCheckClass00000") end) end),
		v82(function() return type(newproxy()) == "userdata" end),
		v82(function() return workspace:IsA("Workspace") == true end),
		v82(function() return v84("RunService"):IsClient() == true end),
		v82(function() return v84("RunService"):IsServer() == false end),
		v82(function() return v84("RunService"):IsRunning() == true end),
		v82(function() return type(os.clock()) == "number" and os.clock() >= 0 end),
		v82(function() return type(os.time()) == "number" and os.time() > 0 end),
		v82(function() return typeof(Vector2.new()) == "Vector2" end),
		v82(function() return typeof(BrickColor.new()) == "BrickColor" end),
		v82(function() return workspace.Gravity ~= nil and workspace.Gravity > 0 end),
		v82(function() return workspace.CurrentCamera == nil or workspace.CurrentCamera.ClassName == "Camera" end),
		v82(function() return typeof(workspace.CurrentCamera.CFrame) == "CFrame" end),
		v82(function() return type(workspace.StreamingEnabled) == "boolean" end),
		v82(function() return workspace:FindFirstAncestorOfClass("DataModel") == game end),
		v82(function() return v6.LocalPlayer:FindFirstChildOfClass("PlayerGui") ~= nil end),
		v82(function() return v6.LocalPlayer:FindFirstChildOfClass("Backpack") ~= nil end),
		v82(function() return #game:GetChildren() > 4 end),
		v82(function()
			local v88 = v84("TextService"):GetTextSize("Test", 14, Enum.Font.Arial, Vector2.new(500, 500))
			return typeof(v88) == "Vector2" and v88.X > 0
		end),
		v82(function()
			local v89, v90 = v84("GuiService"):GetGuiInset()
			return typeof(v89) == "Vector2" and typeof(v90) == "Vector2"
		end),
		v82(function()
			local v91 = v84("TweenService"):GetValue(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
			return type(v91) == "number" and v91 >= 0 and v91 <= 1
		end),
		v82(function() return type(v84("SoundService").RolloffScale) == "number" and v84("SoundService").RolloffScale > 0 end),
		v82(function() return type(v86.ClockTime) == "number" and v86.ClockTime >= 0 and v86.ClockTime <= 24 end),
		v82(function() return type(v84("ContextActionService"):GetAllBoundActionInfo()) == "table" end),
		v82(function() return typeof(NumberSequence.new(0)) == "NumberSequence" end),
		v82(function() return typeof(NumberRange.new(0, 1)) == "NumberRange" end),
		v82(function() return typeof(TweenInfo.new()) == "TweenInfo" end),
		v82(function() return typeof(Ray.new(Vector3.new(), Vector3.new(0, 1, 0))) == "Ray" end),
		v82(function() return typeof(Rect.new()) == "Rect" end),
		v82(function() return typeof(Color3.fromRGB(255, 0, 0)) == "Color3" and math.abs(Color3.fromRGB(255, 0, 0).R - 1) < 0.01 end),
		v82(function() return type(workspace.DistributedGameTime) == "number" and workspace.DistributedGameTime >= 0 end),
		v82(function() return v6:GetPlayerByUserId(v6.LocalPlayer.UserId) == v6.LocalPlayer end),
		v82(function() return v6:GetPlayerByUserId(-999) == nil end),
		v82(function() return type(v6.LocalPlayer.DisplayName) == "string" and #v6.LocalPlayer.DisplayName > 0 end),
		v82(function() return v84("ScriptContext") ~= nil end),
		v82(function() return type(v84("HttpService").HttpEnabled) == "boolean" end),
		v82(function() return typeof(v84("ReplicatedStorage")) == "Instance" end),
		v82(function() return v84("StarterGui") ~= nil end),
		v82(function() return v84("PhysicsService") ~= nil end),
		v82(function() return type(v84("UserInputService"):IsKeyDown(Enum.KeyCode.W)) == "boolean" end),
		v82(function()
			local v92 = workspace:FindFirstChildOfClass("Camera")
			return v92 == nil or v92.ClassName == "Camera"
		end),
		v82(function() return v6.LocalPlayer.CharacterAdded ~= nil end),
		v82(function() return type(v86.Brightness) == "number" and v86.Brightness > 0 end),
		v82(function() return getmetatable(game) ~= nil end),
		v82(function()
			local v93, v94 = coroutine.resume(coroutine.create(function() return true end))
			return v93 and v94 == true
		end),
		v82(function() return type(string.byte) == "function" end),
		v82(function() return type(string.char) == "function" end),
		v82(function() return type(string.sub) == "function" end),
		v82(function() return type(string.find) == "function" end),
		v82(function() return type(string.format) == "function" end),
		v82(function() return math.abs(-1) == 1 end),
		v82(function() return math.floor(1.9) == 1 end),
		v82(function() return math.ceil(1.1) == 2 end),
		v82(function() return math.sqrt(4) == 2 end),
		v82(function() return type(table.insert) == "function" end),
		v82(function() return type(table.remove) == "function" end),
		v82(function() return type(table.concat) == "function" end),
		v82(function()
			local v95 = os.clock()
			for _ = 1, 1000 do end
			return os.clock() - v95 < 1
		end),
		v82(function()
			local v96, v97 = pcall(function() return true end)
			return v96 and v97 == true
		end),
		v82(function() return typeof(Enum.KeyCode.W) == "EnumItem" end),
		v82(function() return typeof(Enum.EasingStyle.Linear) == "EnumItem" end),
		v82(function()
			local v98 = Instance.new("Part")
			local v99 = v98.ClassName == "Part"
			v98:Destroy()
			return v99
		end),
	}
	for v100, v101 in ipairs(v87) do
		local v102, v103 = pcall(v101)
		if not v102 or not v103 then v5("battery #" .. v100) end
	end

	local v104 = 0
	local v105 = game:GetService("RunService").Heartbeat:Connect(function() v104 += 1 end)
	while v104 < 2 do task.wait() end
	v105:Disconnect()
end

if game:GetService("RunService"):IsClient() then
	pcall(v81)
end

local function v106()
end

pcall(v106)
