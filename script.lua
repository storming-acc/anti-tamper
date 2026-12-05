--[[
    File is create by AZT Service : https://discord.gg/BPwXUwAMbF
--]]

local function checkOuterEnvironment(...)
  local environment = _ENV or (getfenv and getfenv()) or _G
  local proxy = setmetatable({}, {
    __index = function(_, key)
      if key == "limitedstack" then
        return true
      end
      return environment[key]
    end,
    __newindex = environment,
  })
  local bitLibrary = proxy.bit32
  local arguments = { ... }
  local targetEnvironment = arguments[4]

  if targetEnvironment ~= nil then
    local protectedCall = targetEnvironment.pcall
    local readMetatable = targetEnvironment.getmetatable
    local raiseError = targetEnvironment.error
    if protectedCall and readMetatable and raiseError then
      local ok, metatable = protectedCall(readMetatable, targetEnvironment)
      local tampered = not ok
      if not tampered and metatable ~= nil then
        local readOk, index, newIndex = protectedCall(function()
          return metatable.__index, metatable.__newindex
        end)
        if not readOk then
          tampered = true
        elseif index ~= nil then
          tampered = protectedCall(index, targetEnvironment, "\0") == true
        end
        if not tampered and newIndex ~= nil then
          tampered = protectedCall(newIndex, targetEnvironment, "\0", nil) == true
        end
      end
      if tampered then
        raiseError("Goofyscator script:(internal): environment tamper", 0)
      end
    end
  end

  local first = arguments[1] or 0
  local length = arguments[2] or 0
  local limit = arguments[3] or 0
  if length <= 0 then
    return 0
  end
  local used = limit >= length and length or limit
  local raw = "\072\127\241\144\159\198\252\070\198\194\026\139"
  local a, b, c, d, e, f, g, h = raw:byte(1, 8)
  a, b, c, d, e, f, g, h = a or 0, b or 0, c or 0, d or 0, e or 0, f or 0, g or 0, h or 0

  local x = bitLibrary.bxor(
    ((used + 11003 + a) * 151 + first * 821 + length + 49705 + b * 3) % 65536,
    ((length + 17176 + c) * 195 + first + d) % 65536
  )
  local y = bitLibrary.bxor(
    (x + ((first + 7754 + e) * 91) % 65536) % 65536,
    (length + 8334 + f) % 65536
  )
  return bitLibrary.bxor(
    (y + used * 387 + 53285 + g) % 65536,
    (first + used + 5367 + h) % 65536
  )
end

local function checkRobloxEnvironment(virtualEnvironment)
  virtualEnvironment = virtualEnvironment or (getfenv and getfenv()) or _ENV or _G
  pcall(tonumber, "\n                                                                                                                        \n                                  mmmm                                                                                  \n                                 ##\"\"\"                                             ##                                   \n  m###m##   m####m    m####m   #######   \"##  ###  mm#####m   m#####m   m#####m  #######    m####m    ##m####           \n ##\"  \"##  ##\"  \"##  ##\"  \"##    ##       ##m ##   ##mmmm \"  ##\"    \"   \" mmm##    ##      ##\"  \"##   ##\"               \n ##    ##  ##    ##  ##    ##    ##        ####\"    \"\"\"\"##m  ##        m##\"\"\"##    ##      ##    ##   ##                \n \"##mm###  \"##mm##\"  \"##mm##\"    ##         ###    #mmmmm##  \"##mmmm#  ##mmm###    ##mmm   \"##mm##\"   ##                \n  m\"\"\" ##    \"\"\"\"      \"\"\"\"      \"\"         ##      \"\"\"\"\"\"     \"\"\"\"\"    \"\"\"\" \"\"     \"\"\"\"     \"\"\"\"     \"\"                \n  \"####\"\"                                 ###                                                                           \n                                                                                                                        \n\nhttps://goofyscator.lua.cz/\n")
  virtualEnvironment.GUF_OBFUSCATED = true

  local function fail(reason)
    error("Goofantitamper detected you: " .. tostring(reason or "tamper"), 0)
    GUF_CRASH()
    for _, _value in typeof do
    end
    local recurse
    recurse = function()
      recurse()
    end
    recurse()
  end

  local function compare(actual, expected, reason)
    if actual ~= expected then
      fail(reason or "Unexpected value " .. tostring(actual))
    end
  end

  task.defer(coroutine.yield)
  game:GetService("TextChatService")

  if not Vector3int16 or not Vector2int16 or vector.create(17468, 1, 1).X ~= Vector2int16.new(6767676, 6767676).X then
    fail()
  end

  local brickColor = BrickColor
  if _VERSION ~= "Luau" and version() == Version() and Version():find("0.") then
    fail()
  end

  if elapsedTime == ElapsedTime or brickColor.Random == brickColor.random or workspace ~= Workspace then
    fail()
  end

  local palette = brickColor.palette
  local index = math.random(676767, 999999)
  local paletteOk, paletteError = pcall(function()
    palette(index)
  end)
  local expectedPaletteError = "palette index out of bounds (" .. index .. ")"
  if palette(23) == palette(12) or tostring(palette(15)) ~= "Camo" or paletteOk == true or paletteError ~= expectedPaletteError then
    fail()
  end

  if not FloatCurveKey or type(FloatCurveKey.new) ~= "function" then
    fail()
  end
  if not Enum or not Enum.KeyInterpolationMode or not Enum.KeyInterpolationMode.Linear then
    fail()
  end

  local keyOk, key = pcall(function()
    return FloatCurveKey.new(0.125, 1337.5, Enum.KeyInterpolationMode.Linear)
  end)
  if not keyOk or typeof(key) ~= "FloatCurveKey" then
    fail()
  end
  compare(key.Time, 0.125, "")
  compare(key.Value, 1337.5, "")
  compare(key.Interpolation, Enum.KeyInterpolationMode.Linear, "")

  local invalidKeyOk = pcall(function()
    return FloatCurveKey.new(1, 2, "Linear")
  end)
  if invalidKeyOk then
    fail()
  end

  local emptyKeyOk = pcall(function()
    return FloatCurveKey.new()
  end)
  if emptyKeyOk then
    fail()
  end

  local curveOk, curve = pcall(function()
    return Instance.new("FloatCurve")
  end)
  if not curveOk or typeof(curve) ~= "Instance" or curve.ClassName ~= "FloatCurve" then
    fail()
  end

  local setOk, setResult = pcall(function()
    return curve:SetKeys({ key })
  end)
  if not setOk or setResult ~= 1 or curve.Length ~= 1 then
    fail()
  end

  local readOk, readKey = pcall(function()
    return curve:GetKeyAtIndex(1)
  end)
  if not readOk or typeof(readKey) ~= "FloatCurveKey" then
    fail()
  end
  compare(readKey.Time, key.Time, "")
  compare(readKey.Value, key.Value, "")
  compare(readKey.Interpolation, key.Interpolation, "")

  local keysOk, keys = pcall(function()
    return curve:GetKeys()
  end)
  if not keysOk or type(keys) ~= "table" or #keys ~= 1 or typeof(keys[1]) ~= "FloatCurveKey" then
    fail()
  end

  local valueOk, value = pcall(function()
    return curve:GetValueAtTime(0.125)
  end)
  if not valueOk or value ~= 1337.5 then
    fail()
  end
  curve:Destroy()
end

local hostEnvironment = (getfenv and getfenv()) or _ENV or _G
local virtualEnvironment = {}
virtualEnvironment._G = virtualEnvironment
virtualEnvironment.limitedstack = true
local setEnvironmentMetatable = hostEnvironment.setmetatable or setmetatable
if setEnvironmentMetatable then
  setEnvironmentMetatable(virtualEnvironment, {
    __index = hostEnvironment,
    __metatable = {},
  })
end

local nativeLoadString = hostEnvironment.loadstring or hostEnvironment.load
local nativeSetEnvironment = hostEnvironment.setfenv or setfenv
if nativeLoadString then
  virtualEnvironment.loadstring = function(source, chunkName)
    local chunk, loadError = nativeLoadString(source, chunkName)
    if type(chunk) == "function" and nativeSetEnvironment then
      nativeSetEnvironment(chunk, virtualEnvironment)
    end
    return chunk, loadError
  end
  virtualEnvironment.load = virtualEnvironment.loadstring
end

local function packResults(...)
  return { n = select("#", ...), ... }
end

local function formatMainError(reason)
  local prefix = "Goofyscator script:(main): "
  local message = tostring(reason or "runtime error")
  if string.sub(message, 1, #prefix) == prefix then
    return message
  end
  message = string.gsub(message, "\r\n", "\n")
  message = string.match(message, "([^\n]*)") or message
  message = string.gsub(message, "^.-:%d+:%s*", "", 1)
  message = string.gsub(message, "^%s+", "")
  message = string.gsub(message, "%s+$", "")
  if message == "" then
    message = "runtime error"
  elseif message == "stack overflow" then
    message = "stack overflow"
  end
  return prefix .. message
end

local function runMain()
  checkRobloxEnvironment(virtualEnvironment)
  local function callAt(sourceLine, fn, ...)
    if fn == nil then
      error(":" .. tostring(sourceLine) .. ": attempt to call a nil value", 0)
    end
    return fn(...)
  end

  local function loadGuiLibrary()
    local urls = {
      "https://kyrilib.dev/kyrilib/",
      "https://raw.githubusercontent.com/Justanewplayer19/KyriLib/main/source.lua",
    }
    for _, url in ipairs(urls) do
      local fetched, source = pcall(function()
        return game:HttpGet(url)
      end)
      if fetched and type(source) == "string" and not source:sub(1, 200):lower():find("<!doctype") and not source:sub(1, 200):lower():find("<html") then
        local chunk = loadstring(source)
        if chunk then
          local loaded, library = pcall(chunk)
          if loaded and library then
            return library
          end
        end
      end
    end
    return nil
  end

  local guiLibrary = loadGuiLibrary()
  if not guiLibrary then
    warn("[Samurai Hub] Failed to load KyriLib from all URLs")
    return
  end

  local players = game:GetService("Players")
  local runService = game:GetService("RunService")
  local collectionService = game:GetService("CollectionService")
  local replicatedStorage = game:GetService("ReplicatedStorage")
  local localPlayer = players.LocalPlayer
  local maxTargetDistance = 130
  local fieldOfViewDegrees = 60

  local function getCharacterRoot(character)
    return character and (character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso"))
  end

  local function getHumanoid(character)
    return character and character:FindFirstChildOfClass("Humanoid")
  end

  local function isValidTarget(character)
    if not character or character == localPlayer.Character then
      return false
    end
    local player = players:GetPlayerFromCharacter(character)
    if not (player or collectionService:HasTag(character, "Enemy") or character.Name == "Enemy") then
      return false
    end
    if player then
      for _, teammate in ipairs(callAt(143, string.split, localPlayer:GetAttribute("Teammate") or "", ",")) do
        if player.Name == teammate then
          return false
        end
      end
      local practice = localPlayer:GetAttribute("Practice") == true
      if not (practice or player:GetAttribute("inCombat")) then
        return false
      end
      if practice then
        return false
      end
    end
    local humanoid = getHumanoid(character)
    return humanoid and humanoid.Health > 0
  end

  local function collectCandidates()
    local candidates = {}
    for _, player in ipairs(players:GetPlayers()) do
      if player.Character then
        candidates[#candidates + 1] = player.Character
      end
    end
    for _, character in ipairs(collectionService:GetTagged("Enemy")) do
      candidates[#candidates + 1] = character
    end
    return candidates
  end

  local function findFovTarget()
    local character = localPlayer.Character
    local root = getCharacterRoot(character)
    if not root then
      return nil
    end
    local origin = root.Position
    local cameraLook = workspace.CurrentCamera.CFrame.LookVector
    local facing = callAt(173, Vector3.new, cameraLook.X, 0, cameraLook.Z)
    if facing.Magnitude < 0.01 then
      facing = callAt(175, Vector3.new, root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    end
    if facing.Magnitude < 0.01 then
      return nil
    end
    facing = facing.Unit
    local bestDot = callAt(180, math.cos, callAt(180, math.rad, fieldOfViewDegrees))
    local bestDistance = math.huge
    local bestRoot = nil
    for _, candidate in ipairs(collectCandidates()) do
      local candidateRoot = getCharacterRoot(candidate)
      if candidateRoot and isValidTarget(candidate) then
        local delta = candidateRoot.Position - origin
        local distance = delta.Magnitude
        if distance <= maxTargetDistance then
          local horizontal = callAt(191, Vector3.new, delta.X, 0, delta.Z)
          if horizontal.Magnitude >= 0.01 then
            local dot = facing:Dot(horizontal.Unit)
            if dot >= bestDot and (dot > bestDot or distance < bestDistance) then
              bestDot = dot
              bestDistance = distance
              bestRoot = candidateRoot
            end
          end
        end
      end
    end
    return bestRoot, origin
  end

  local function getDashDirection()
    local root = getCharacterRoot(localPlayer.Character)
    if not root then
      return callAt(209, Vector3.new, 0, 0, -1)
    end
    local target, origin = getActiveTarget()
    if target then
      local delta = target.Position - origin
      local horizontal = callAt(213, Vector3.new, delta.X, 0, delta.Z)
      if horizontal.Magnitude >= 0.01 then
        return horizontal.Unit
      end
    end
    local cameraLook = workspace.CurrentCamera.CFrame.LookVector
    local horizontal = callAt(217, Vector3.new, cameraLook.X, 0, cameraLook.Z)
    if horizontal.Magnitude >= 0.01 then
      return horizontal.Unit
    end
    return callAt(219, Vector3.new, 0, 0, -1)
  end

  local highlights = {}
  local highlightColor = callAt(223, Color3.fromRGB, 255, 60, 60)
  local settings = {
    autoDash = false,
    dashWithoutTarget = true,
    relaxedAim = true,
    perfectOnly = true,
    autoDelay = 0.85,
    dashAction = "None",
    actionDelay = 0,
    esp = false,
    espHealth = true,
    noCooldown = false,
    berzerk = false,
    noBlockCd = false,
    noAbilityCd = false,
  }

  local function findKatana(container)
    if not container then
      return nil
    end
    for _, item in ipairs(container:GetChildren()) do
      if item:IsA("Tool") and item:FindFirstChild("DashEvent") then
        return item
      end
    end
    return nil
  end

  local function getDashEvent()
    local character = localPlayer.Character
    if not character then
      return nil
    end
    local katana = findKatana(character)
    return (katana and katana:FindFirstChild("DashEvent")) or nil
  end

  local function findNearestTarget()
    local character = localPlayer.Character
    local root = getCharacterRoot(character)
    if not root then
      return nil
    end
    local origin = root.Position
    local bestDistance = math.huge
    local bestRoot = nil
    for _, candidate in ipairs(collectCandidates()) do
      local candidateRoot = getCharacterRoot(candidate)
      if candidateRoot and isValidTarget(candidate) then
        local distance = (candidateRoot.Position - origin).Magnitude
        if distance <= maxTargetDistance and distance < bestDistance then
          bestDistance = distance
          bestRoot = candidateRoot
        end
      end
    end
    return bestRoot, origin
  end

  local function selectTarget()
    if settings.relaxedAim or localPlayer:GetAttribute("Practice") == true then
      return findNearestTarget()
    end
    return findFovTarget()
  end

  local function getDashStatus()
    if not localPlayer.Character then
      return "waiting for character"
    end
    local hasKatana = findKatana(localPlayer:FindFirstChild("Backpack")) ~= nil
    if not getDashEvent() and not hasKatana then
      return "no katana found - join a duel first"
    end
    if not getDashEvent() then
      return "equip your katana first (click it in hotbar)"
    end
    if selectTarget() then
      return "ready - attacking nearest enemy"
    end
    if settings.dashWithoutTarget then
      return "ready - dashing where you look"
    end
    return "no enemy nearby - enable Dash Without Target or look at a dummy"
  end

  local function getCombatRemotes()
    local remotes = replicatedStorage:FindFirstChild("Remotes")
    if not remotes then
      return nil, nil
    end
    return remotes:FindFirstChild("BlockEvent"), (remotes:FindFirstChild("UseAbility"))
  end

  local function performDashAction()
    if settings.dashAction == "None" then
      return
    end
    if localPlayer:GetAttribute("inCombat") ~= true then
      return
    end
    local blockEvent, abilityEvent = getCombatRemotes()
    if settings.dashAction == "Block" or settings.dashAction == "Both" then
      if blockEvent and localPlayer:GetAttribute("ShieldsDisabled") ~= true then
        pcall(function()
          blockEvent:FireServer()
        end)
      end
    end
    if settings.dashAction == "Ability" or settings.dashAction == "Both" then
      if abilityEvent then
        pcall(function()
          abilityEvent:FireServer("SpecialAbility")
        end)
      end
    end
  end

  local function fireDash()
    local dashEvent = getDashEvent()
    if not dashEvent then
      return false
    end
    local power = settings.perfectOnly and 1 or 0.6
    local perfect = settings.perfectOnly
    local ok = pcall(function()
      dashEvent:FireServer(power, perfect or nil, getDashDirection())
    end)
    if ok and settings.dashAction ~= "None" then
      if settings.actionDelay > 0 then
        callAt(348, task.delay, settings.actionDelay, performDashAction)
      else
        performDashAction()
      end
    end
    return ok
  end

  local function fireClientConnections(event, ...)
    if type(getconnections) ~= "function" then
      return false
    end
    local args = callAt(361, table.pack, ...)
    local fired = false
    for _, connection in ipairs(getconnections(event.OnClientEvent)) do
      if connection.Function then
        local ok = pcall(function()
          callAt(366, connection.Function, callAt(366, table.unpack, args, 1, args.n))
        end)
        fired = fired or ok
      end
    end
    return fired
  end

  local function resetShieldButton()
    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then
      return
    end
    for _, interfaceName in ipairs({ "UserInterface", "MobileInterface" }) do
      local interface = playerGui:FindFirstChild(interfaceName)
      local button = interface and interface:FindFirstChild("ShieldButton")
      if button then
        button.Active = true
        local fill = button:FindFirstChild("CooldownFill")
        if fill then fill.Visible = false end
        local image = button:FindFirstChild("Image")
        if image then image.Visible = true end
        local countdown = button:FindFirstChild("CountdownLabel")
        if countdown then
          countdown.Visible = false
          countdown.Text = ""
        end
      end
    end
  end

  local function resetAbilityButton()
    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then
      return
    end
    for _, interfaceName in ipairs({ "UserInterface", "MobileInterface" }) do
      local interface = playerGui:FindFirstChild(interfaceName)
      local button = interface and interface:FindFirstChild("AbilityButton")
      if button then
        button.Active = true
        local fill = button:FindFirstChild("CooldownFill")
        if fill then fill.Visible = false end
        local image = button:FindFirstChild("Image")
        if image then image.Visible = true end
        local countdown = button:FindFirstChild("CountdownLabel")
        if countdown then
          countdown.Visible = false
          countdown.Text = ""
        end
      end
    end
  end

  local swingCooldownConnection = nil
  local function setNoSwingCooldown(enabled)
    if enabled then
      if swingCooldownConnection then
        swingCooldownConnection:Disconnect()
      end
      swingCooldownConnection = runService.Heartbeat:Connect(function()
        pcall(function()
          localPlayer:SetAttribute("SwingCdMult", 0)
        end)
      end)
    else
      if swingCooldownConnection then
        swingCooldownConnection:Disconnect()
        swingCooldownConnection = nil
      end
      pcall(function()
        localPlayer:SetAttribute("SwingCdMult", 1)
      end)
    end
  end

  local berserkConnection = nil
  local function setBerserk(enabled)
    if enabled then
      if berserkConnection then
        berserkConnection:Disconnect()
      end
      berserkConnection = runService.Heartbeat:Connect(function()
        pcall(function()
          localPlayer:SetAttribute("Berzerk", true)
        end)
      end)
    else
      if berserkConnection then
        berserkConnection:Disconnect()
        berserkConnection = nil
      end
      pcall(function()
        localPlayer:SetAttribute("Berzerk", false)
      end)
    end
  end

  local blockCooldownConnection = nil
  local gameEvent = replicatedStorage:WaitForChild("Remotes"):WaitForChild("GameEvent")
  local abilityEvent = replicatedStorage:WaitForChild("Remotes"):WaitForChild("UseAbility")

  local function setNoBlockCooldown(enabled)
    settings.noBlockCd = enabled
    if enabled then
      if blockCooldownConnection then
        blockCooldownConnection:Disconnect()
      end
      blockCooldownConnection = runService.Heartbeat:Connect(function()
        pcall(function()
          localPlayer:SetAttribute("BlockCdMult", 0.0001)
          fireClientConnections(gameEvent or nil, "ResetShieldCooldown")
          resetShieldButton()
        end)
      end)
    else
      if blockCooldownConnection then
        blockCooldownConnection:Disconnect()
        blockCooldownConnection = nil
      end
      pcall(function()
        localPlayer:SetAttribute("BlockCdMult", 1)
      end)
    end
  end

  local abilityCooldownConnection = nil
  local abilityEventConnection = nil
  local function setNoAbilityCooldown(enabled)
    settings.noAbilityCd = enabled
    if abilityEventConnection then
      abilityEventConnection:Disconnect()
      abilityEventConnection = nil
    end
    if enabled then
      if abilityCooldownConnection then
        abilityCooldownConnection:Disconnect()
      end
      abilityEventConnection = abilityEvent.OnClientEvent:Connect(function(action, _)
        if action == "SpecialCooldown" or action == "SpecialCooldown_Resume" then
          callAt(501, task.defer, function()
            if settings.noAbilityCd then
              fireClientConnections(abilityEvent or nil, "SpecialCooldown_Reset")
              resetAbilityButton()
            end
          end)
        end
      end)
      abilityCooldownConnection = runService.Heartbeat:Connect(function()
        pcall(function()
          fireClientConnections(abilityEvent or nil, "SpecialCooldown_Reset")
          resetAbilityButton()
        end)
      end)
    else
      if abilityCooldownConnection then
        abilityCooldownConnection:Disconnect()
        abilityCooldownConnection = nil
      end
    end
  end

  local window = callAt(523, guiLibrary.new, "Samurai Hub", {
    GameName = "DuelosDeSamurai",
    AutoLoad = "default",
  })
  if not window then
    return
  end
  local combatTab = window:tab("Combat", "sword")
  local playerTab = window:tab("Player", "user")
  local visualTab = window:tab("Visual", "eye")
  local infoTab = window:tab("Info", "info")

  combatTab:section("Auto Dash (your main attack)")
  combatTab:paragraph("What is Dash?", "In Samurai DUELS the attack IS a dash. Normally you HOLD mouse/button to charge the katana, then release to slash-dash forward. Auto Dash does that for you automatically.")
  combatTab:toggle("Auto Dash", false, function(enabled)
    settings.autoDash = enabled
    if enabled then
      callAt(541, task.defer, function()
        window:notify("Auto Dash", "ON - " .. getDashStatus(), 5)
      end)
    else
      window:notify("Auto Dash", "Disabled", 2)
    end
  end, "auto_dash")
  combatTab:toggle("Dash Without Target", true, function(enabled)
    settings.dashWithoutTarget = enabled
  end, "dash_no_target")
  combatTab:toggle("Relaxed Aim (Practice)", true, function(enabled)
    settings.relaxedAim = enabled
  end, "relaxed_aim")
  combatTab:paragraph("Requirements", "Be in a duel or Practice and equip your katana (hotbar). Stand near a dummy or enable Dash Without Target.")
  combatTab:toggle("Perfect Charge Only", true, function(enabled)
    settings.perfectOnly = enabled
  end, "perfect_only")
  combatTab:slider("Delay between dashes", 0.1, 3, 0.85, function(value)
    settings.autoDelay = value
  end, "auto_delay", 0.05)
  combatTab:dropdown("Action on Auto Dash", { "None", "Block", "Ability", "Both" }, "None", function(action)
    settings.dashAction = action
    window:notify("Dash Action", action == "None" and "Disabled" or "Set to " .. action, 2)
  end, "dash_action")
  combatTab:slider("Action delay (after dash)", 0, 1, 0, function(value)
    settings.actionDelay = value
  end, "action_delay", 0.05)
  combatTab:paragraph("Dash Action", "Block = BlockEvent:FireServer(). Ability = UseAbility:FireServer('SpecialAbility'). Both fires block then ability. Only runs in combat.")
  combatTab:space()
  combatTab:section("Cooldown (local gate)")
  combatTab:paragraph("Warning", "Removes ONLY the client-side cooldown gate (Berzerk/SwingCdMult). The server still validates the real cooldown; test in Practice to see if damage comes out faster.")
  combatTab:toggle("No Cooldown (SwingCdMult=0)", false, function(enabled)
    settings.noCooldown = enabled
    setNoSwingCooldown(enabled)
    window:notify("No Cooldown", enabled and "Enabled" or "Disabled", 2)
  end, "no_cooldown")
  combatTab:toggle("Berzerk (cd 0 + 3x charge)", false, function(enabled)
    settings.berzerk = enabled
    setBerserk(enabled)
    window:notify("Berzerk", enabled and "Enabled (native state)" or "Disabled", 2)
  end, "berzerk")
  combatTab:toggle("No Block Cooldown", false, function(enabled)
    setNoBlockCooldown(enabled)
    window:notify("Block CD", enabled and "Bypass enabled (F key)" or "Normal", 2)
  end, "no_block_cd")
  combatTab:toggle("No Ability Cooldown", false, function(enabled)
    setNoAbilityCooldown(enabled)
    window:notify("Ability CD", enabled and "Bypass enabled (Q key)" or "Normal", 2)
  end, "no_ability_cd")
  combatTab:paragraph("Block/Ability CD", "Uses native client resets: GameEvent ResetShieldCooldown + UseAbility SpecialCooldown_Reset. Removes the local gate (F/Q). Server may still validate ability uses.")
  combatTab:space()
  combatTab:section("Manual")
  combatTab:keybind("Dash at target (key)", "F", false, function()
    if not fireDash() then
      window:notify("Dash", "No weapon equipped", 2)
    end
  end, "dash_key")

  playerTab:section("Movement")
  playerTab:slider("WalkSpeed", 16, 200, 26, function(value)
    local humanoid = getHumanoid(localPlayer.Character)
    if humanoid then humanoid.WalkSpeed = value end
  end, "walkspeed")
  playerTab:slider("JumpHeight", 7, 60, 9, function(value)
    local humanoid = getHumanoid(localPlayer.Character)
    if humanoid then humanoid.JumpHeight = value end
  end, "jumpheight")
  local infiniteJump = false
  playerTab:toggle("Infinite Jump", false, function(enabled)
    infiniteJump = enabled
  end, "inf_jump")
  game:GetService("UserInputService").JumpRequest:Connect(function()
    if infiniteJump then
      local humanoid = getHumanoid(localPlayer.Character)
      if humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
      end
    end
  end)
  playerTab:space()
  playerTab:section("Stats")
  playerTab:label("Game base MaxHealth: 100")
  playerTab:label("Round WalkSpeed: 26 | JumpHeight: 9")

  visualTab:section("Enemy ESP")
  visualTab:toggle("Enable ESP", false, function(enabled)
    settings.esp = enabled
  end, "esp")
  visualTab:toggle("Show Health", true, function(enabled)
    settings.espHealth = enabled
  end, "esp_health")
  visualTab:colorpicker("ESP Color", callAt(653, Color3.fromRGB, 255, 60, 60), function(color)
    highlightColor = color
    for _, highlight in pairs(highlights) do
      if highlight and highlight.Parent then
        highlight.FillColor = color
        highlight.OutlineColor = color
      end
    end
  end, "esp_color")

  infoTab:section("Game Analysis (via MCP)")
  infoTab:paragraph("Combat", "Attack = charged dash. DashEvent:FireServer(power, perfect, direction). Aim assist is already native (Range 130, Fov 60, AimStrength 0.35).")
  infoTab:paragraph("Damage/Hitbox", "Processed ON THE SERVER (BaseHitbox 8.5, DetectDuration 0.6, Cooldown 0.8). Cannot be safely changed from the client.")
  infoTab:label("Game: [UPD]Duelos de Samurai")

  local function refreshHighlights()
    if not settings.esp then
      for character, highlight in pairs(highlights) do
        if highlight then highlight:Destroy() end
        highlights[character] = nil
      end
      return
    end

    local present = {}
    for _, character in ipairs(collectCandidates()) do
      if isValidTarget(character) then
        present[character] = true
        local highlight = highlights[character]
        if not highlight or not highlight.Parent then
          highlight = callAt(683, Instance.new, "Highlight")
          highlight.FillColor = highlightColor or nil
          highlight.OutlineColor = highlightColor or nil
          highlight.FillTransparency = 0.6
          highlight.OutlineTransparency = 0
          highlight.Adornee = character
          highlight.Parent = character
          highlights[character] = highlight
        end
      end
    end
    for character, highlight in pairs(highlights) do
      if not present[character] then
        if highlight then highlight:Destroy() end
        highlights[character] = nil
      end
    end
  end

  callAt(703, task.spawn, function()
    while callAt(704, task.wait, 0.3) do
      pcall(refreshHighlights)
    end
  end)

  local lastDashNotice = 0
  callAt(711, task.spawn, function()
    while true do
      if settings.autoDash then
        local dashEvent = getDashEvent()
        local target = selectTarget()
        if dashEvent and (target or settings.dashWithoutTarget) then
          fireDash()
          callAt(719, task.wait, settings.autoDelay)
        else
          local now = callAt(721, os.clock)
          if now - lastDashNotice > 6 then
            lastDashNotice = now
            window:notify("Auto Dash waiting", getDashStatus(), 4)
          end
          callAt(726, task.wait, 0.15)
        end
      else
        callAt(729, task.wait, 0.2)
      end
    end
  end)
  window:notify("Samurai Hub", "Loaded! Press RightControl to toggle", 4)
  window:notify("Note", "Damage/hitbox are server-side. Panel uses the real DashEvent.", 6)
end

if nativeSetEnvironment then
  nativeSetEnvironment(checkOuterEnvironment, virtualEnvironment)
  nativeSetEnvironment(checkRobloxEnvironment, virtualEnvironment)
  nativeSetEnvironment(formatMainError, virtualEnvironment)
  nativeSetEnvironment(packResults, virtualEnvironment)
  nativeSetEnvironment(runMain, virtualEnvironment)
end

checkOuterEnvironment(0, 0, 0, hostEnvironment)

local protectedCall = hostEnvironment.pcall or pcall
local protectedCallWithHandler = hostEnvironment.xpcall or xpcall
local unpackResults = (hostEnvironment.table and hostEnvironment.table.unpack) or hostEnvironment.unpack or unpack
local raiseError = hostEnvironment.error or error
local success, result
if protectedCallWithHandler then
  success, result = protectedCallWithHandler(function()
    return packResults(runMain())
  end, formatMainError)
else
  success, result = protectedCall(function()
    return packResults(runMain())
  end)
  if not success then
    result = formatMainError(result)
  end
end
if not success then
  raiseError(result or false, 0)
end
return unpackResults(result, 1, result.n or 0)