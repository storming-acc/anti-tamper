local tweenService = game:GetService("TweenService")
local val = true

do
  local frame = Instance.new("Frame")
  local count = 0
  frame:GetPropertyChangedSignal("Position"):Connect(function() count = count + 1 end)

  local create = tweenService:Create(frame, TweenInfo.new(0.01), {
    Position = UDim2.new(1, 0, 1, 0), })

  create:Play()
  create.Completed:Wait()

  if count == 0 or getfenv ~= getfenv or _VERSION ~= "Luau" then
    val = false
  end
end

local function helper(val2)
  error("\n[!] SECURITY_ERR: " .. (val2 or "ENV_TAMPERED") .. "\n", 0)
end

local object = debug.traceback()

if object:find("input_") or object:find("Rayl") or object:find("dump") then
  helper("DUMPER_DETECTED")
end

if not val then
  helper("EMULATOR_DETECTED")
end

do
  local val3 = {}

  if math.nan == math.nan then
    return (nil)()
  end

  if tostring({}):sub(8, 15) == tostring(val3):sub(8, 15) then
    return (nil)()
  end
end

do
  local val4 = {}

  if math.nan == math.nan then
    return (nil)()
  end

  if tostring({}):sub(8, 15) == tostring(val4):sub(8, 15) then
    return (nil)()
  end

  local val5, val6, val7, val8, val9, val10 = rawset, rawget, rawequal, typeof, tostring, pcall

  local function waitLoop()
    task.wait(9000000000)
    return (nil)()
  end

  if not (val10(function()
    local element = task

    if val8(element) ~= "table" or val8(element.spawn) ~= "function" or val8(element.wait) ~= "function" then
      return false
    end

    return true
  end)) then
    waitLoop()
  end

  local val11 = true
  local gmatch = string.gmatch

  local val12 = string.split(
    "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789", ""
  )

  local function helper2(val13)
    local text = ""

    for i = 1, val13 or 7 do
      text = text .. val12[math.random(1, #val12)]
    end

    return text
  end

  if not val10(function() end) then
    waitLoop()
  end

  local val14 = {
    val10(function()
      local randomVal = math.random(1, 16777216) - helper2(16) ^ math.random(1, 16777216)
      return helper2(math.random(6, 13)) / randomVal
    end), }

  local object2 = val14[2]
  local numVal = tonumber(gmatch(val9(object2), ":(%d*):")())

  for j = 1, 10 do
    local randomVal2 = math.random(1, 50)
    local randomVal3 = math.random(0, 255)
    local randomVal4 = math.random(1, randomVal2)
    local gsub = object2:gsub(":(%d*):", ":" .. val9(math.random(0, 10000)) .. ":")

    if not (val10(function()

      if numVal ~= (tonumber(gmatch(val9(({
        val10(function()

          return "ERR" / (math.random(1, 16777216) - "RANDOM" ^ math.random(1, 16777216))
        end), })[2]), ":(%d*):")())) then
        val11 = false
      end

      local val15 = {}

      for k = 1, randomVal2 do
        val15[k] = math.random(0, 255)
      end

      val15[randomVal4] = randomVal3
      return unpack(val15)
    end)) then
      val11 = false
    end
  end

  local v22 = setmetatable({}, { __tostring = waitLoop })

  if val10(function() end) then
    val11 = false
  end

  if getfenv ~= getfenv or getfenv() ~= getfenv() then
    waitLoop()
  end

  if _VERSION ~= "Luau" then
    val11 = false
  end

  local frame2 = Instance.new("Frame")
  frame2.Position = UDim2.new(0, 0, 0, 0)

  local count2 = 0
  frame2:GetPropertyChangedSignal("Position"):Connect(function() count2 = count2 + 1 end)

  local create2 = tweenService:Create(frame2, TweenInfo.new(0.01), {
    Position = UDim2.fromScale(1, 1), })

  create2:Play()
  create2.Completed:Wait()

  if count2 == 0 then
    val11 = false
  end

  local function helper3()
    local val16, val17 = {}, {}
    val5(val16, "sentinel", val17)

    if not val7(val6(val16, "sentinel"), val17) then
      return false
    end

    local val18, val19 = val10(function() return getrawmetatable(game) end)

    if val18 and val19 then
      if val6(val19, "__index") == nil or val6(val19, "__namecall") == nil then
        return false
      end
    end

    return true
  end

  local function helper4()
    local val20, environment = val10(function() return getfenv(0) end)

    if val20 and environment then

      for index, value in ipairs({ "hookfunction", "hookmetamethod", "luasive", "dumper" }) do
        if val6(environment, value) ~= nil then
          waitLoop()
        end
      end
    end
  end

  if not val11 or not helper3() then
    waitLoop()
  end

  helper4()

  task.spawn(function()
    while true do
      task.wait(15)

      if not helper3() then
        waitLoop()
      end

      helper4()
    end
  end)
end

local element2 = game

local element3 = element2.GetService(element2, "Players")

local tweenService2 = game:GetService("TweenService")

local replicatedStorage = game:GetService("ReplicatedStorage")

local userInputService = game:GetService("UserInputService")
local localPlayer = element3.LocalPlayer
local val21 = ipairs

local val22 = gethui and gethui()
local val23 = val22 or nil
local object3 = game

for v78, v79 in val21({ val23, (object3:GetService("CoreGui")), localPlayer:FindFirstChild("PlayerGui") }) do

  local exePetSpawner = v79 and v79:FindFirstChild("ExePetSpawner")

  if exePetSpawner then
    pcall(function()
      exePetSpawner:Destroy()
      return
    end)
  end
end

local function safeCall(val24)
  task.spawn(function()
    local val25, success = pcall(val24)

    if not val25 then
      warn("[Exe] " .. (tostring(success)))
    end

    return
  end)

  return
end

local val26 = true
local val27 = true

local function safeCall2(val28)
  local val29, success2 = pcall(require, val28)

  if not val29 then
    val27 = false
  end

  return success2
end

local val30 = safeCall2(replicatedStorage.Data.Assets)
local val31 = safeCall2(replicatedStorage.Shared.Save)
local val32 = safeCall2(replicatedStorage.Shared.Util.AssetItems)
local val33 = safeCall2(replicatedStorage.Shared.Modules.ItemDisplay)
local val34 = safeCall2(replicatedStorage.Client.AssetRoster)

local exeFakePets, helper5, helper6, createFolder, helper7, safeCall3, helper8, iterate, val35, val36, val37, val38, val39, val40, val41, val42, val43, exePetOriginals, assetModels, val44, val45, val46, val47, mult, val48, val49, numVal2, val50, createElement, helper9, currentCamera, helper10, val51, val52, val53, val54, val55, val56, helper11, val57, vector, udim, format, val58, helper12, safeCall4, val59, val60, val61, value2, helper13, helper14, val62, vector2, position, val63, val64, val65, val66, val67, val68, val69

if not val27 then
  warn("[Exe] Could not load game modules")
  return
else
  pcall(function()
    val40 = require(localPlayer.PlayerScripts.Game.Plots.ActiveAssetsController.AssetComponent)
    val36 = require(replicatedStorage.Shared.Util.EggRecords)
    val37 = require(replicatedStorage.Shared.Util.AssetGender)
    val38 = require(replicatedStorage.Shared.Util.AssetEarnings)
    val39 = require(replicatedStorage.Client.PlotState)
    return
  end)

  val41 = nil
  val42 = nil

  if val40 then
    pcall(function()
      local activeAssetsController = localPlayer.PlayerScripts.Game.Plots.ActiveAssetsController
      local val70 = require(activeAssetsController.AssetMovementBatch)
      local val71 = require(activeAssetsController.AssetBillboardController)

      if not getgc then
        return
      else
        for index2, value3 in ipairs(getgc(false)) do
          local val72 = (type(value3)) == "function"
          local val73 = val72

          if val72 then

            val73 = not (iscclosure and iscclosure(value3))
          end

          if val73 then
            local val74, success3
            val74, success3 = pcall(debug.getinfo, value3)

            local strVal = val74

            if val74 then

              strVal = success3 and tostring(success3.source)
            end

            local object4 = strVal or ""
            local find = object4:find("ActiveAssetsController", 1, true)
            local val75 = find

            if find then
              local val76 = not (object4:find("%.Asset"))

              val75 = val76 and not (object4:find("PerformanceTest"))
            end

            if val75 then
              for m = 1, success3.nups or 0 do
                local success4, val77
                val77, success4 = pcall(debug.getupvalue, value3, m)

                if val77 and (type(success4)) == "table" then
                  local success5 = { pcall(getmetatable, success4) }
                  local val78 = success5[2]

                  if success5[1] then

                    if val78 == val70 and not val41 then
                      val41 = success4
                    end

                    if val78 == val71 and not val42 then
                      val42 = success4
                    end
                  end
                end
              end
            end
          end

          if val41 and val42 then
            break
          end
        end

        return
      end
    end)
  end

  local val79 = val40 ~= nil
  local val80 = val79

  if val79 then

    val80 = val41 ~= nil and val42 ~= nil
  end

  val43 = val80

  exeFakePets = _G.__ExeFakePets or {}
  _G.__ExeFakePets = exeFakePets

  if _G.__ExePetHookVersion ~= 6 then
    _G.__ExePetHookVersion = 6
    local g = _G

    g.__ExePetOriginals = _G.__ExePetOriginals
      or { WearAsset = val34.WearAsset, DoffAsset = val34.DoffAsset }

    exePetOriginals = _G.__ExePetOriginals

    function val34.WearAsset(p5, ...)
      if exeFakePets[p5] then
        return true, nil, nil
      else
        return exePetOriginals.WearAsset(p5, ...)
      end
    end

    function val34.DoffAsset(p6, ...)

      if p6 == nil or exeFakePets[p6] then
        return true, nil
      else
        return exePetOriginals.DoffAsset(p6, ...)
      end
    end
  end

  if getgc then
    for index3, value4 in ipairs(getgc(false)) do
      local val81 = (type(value4)) == "function"
      local val82 = val81

      if val81 then

        val82 = not (iscclosure and iscclosure(value4))
      end

      if val82 then
        local success6, val83
        val83, success6 = pcall(debug.getinfo, value4)
        local val84 = val83

        if val83 then

          val84 = success6 and success6.name == "syncAssetsFromSave"
        end

        if val84 then
          break
        else
        end
      else
      end
    end
  end

  assetModels = replicatedStorage:FindFirstChild("AssetModels")

  local function iterate2()
    local val85 = {}

    for key, value5 in pairs(val30.Directory) do
      local val86 = not assetModels
      local findFirstChild = val86

      if not val86 then
        findFirstChild = assetModels:FindFirstChild(key)
      end

      if findFirstChild then

        local displayName = value5.DisplayName or key
        local rate = (tonumber(value5.EarningRate)) or 0

        local name = (type(value5.Rarity)) == "table" and value5.Rarity.Name or "?"

        local icon = value5.Icon or ""

        table.insert(val85, {
          id = key, display = displayName, rate = rate, rarity = name, icon = icon, baseScale = (tonumber(value5.BaseModelScale)) or 1, })
      end
    end

    table.sort(val85, function(p7, p8)
      if p7.rate == p8.rate then
        return p7.display < p8.display
      else
        return p7.rate > p8.rate
      end
    end)

    return val85
  end

  local val87 = iterate2()
  local val88 = { "None", "Golden", "Rainbow", "Silver", "Sakura", "GreatBloom" }

  local val89 = {
    { label = "1x", mult = 1 }, { label = "2x", mult = 2 }, { label = "5x", mult = 5 }, { label = "10x", mult = 10 }, { label = "25x", mult = 25 }, }

  val44 = {}
  val45 = {}
  val46 = 0
  val47 = "None"
  mult = 1
  val48 = true
  val49 = {}
  numVal2 = 0

  val50 = {
    bg = (Color3.fromRGB(12, 8, 22)), bg2 = (Color3.fromRGB(26, 16, 48)), panel = (Color3.fromRGB(26, 18, 44)), card = (Color3.fromRGB(34, 24, 56)), cardHover = (Color3.fromRGB(48, 34, 80)), border = (Color3.fromRGB(96, 64, 168)), text = (Color3.fromRGB(244, 240, 255)), sub = (Color3.fromRGB(158, 142, 200)), accent = (Color3.fromRGB(139, 92, 246)), accent2 = (Color3.fromRGB(180, 150, 255)), accentDark = (Color3.fromRGB(64, 32, 140)), money = (Color3.fromRGB(200, 172, 255)), warn = (Color3.fromRGB(255, 130, 200)), bar = (Color3.fromRGB(120, 82, 200)), pulseLo = (Color3.fromRGB(64, 32, 140)), pulseHi = (Color3.fromRGB(180, 140, 255)), black = (Color3.fromRGB(0, 0, 0)), }

  local val90 = {
    Common = (Color3.fromRGB(170, 170, 185)), Uncommon = (Color3.fromRGB(120, 220, 140)), Rare = (Color3.fromRGB(100, 170, 255)), Epic = (Color3.fromRGB(200, 120, 255)), Legendary = (Color3.fromRGB(255, 200, 80)), Mythic = (Color3.fromRGB(255, 100, 130)), Cosmic = (Color3.fromRGB(120, 240, 240)), Divine = (Color3.fromRGB(255, 240, 200)), Eternal = (Color3.fromRGB(200, 150, 255)), Secret = (Color3.fromRGB(255, 90, 90)), }

  function createElement(val91, val92, val93)
    local instance = Instance.new(val91)

    for key2, value6 in pairs(val92) do
      local val94 = key2
      local val95 = value6

      pcall(function()
        instance[val94] = val95
        return
      end)
    end

    if val93 then
      instance.Parent = val93
    end

    return instance
  end

  function helper9(val96, val97, val98, val99)
    return createElement(
      "UIGradient", { Color = (ColorSequence.new(val97, val98)), Rotation = val99 or 0 }, val96
    )
  end

  function helper5(val100)
    if val100 >= 1000000000000 then
      return ("%.2fT"):format(val100 / 1000000000000)
    else
      if val100 >= 1000000000 then
        return ("%.2fB"):format(val100 / 1000000000)
      else
        if val100 >= 1000000 then
          return ("%.2fM"):format(val100 / 1000000)
        else
          if val100 >= 1000 then
            return ("%.1fK"):format(val100 / 1000)
          else
            return tostring(math.floor(val100))
          end
        end
      end
    end
  end

  local 

  local function helper15(val103, val101, val102, val104)
    local border = val101 or val50.border

    return createElement("UIStroke", {
      Color = border, Thickness = val102 or 1, Transparency = val104 or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, }, val103)
  end

  local 

  local function helper16(val105, val106)
    return createElement("UICorner", { CornerRadius = (UDim.new(0, val106 or 8)) }, val105)
  end

  currentCamera = workspace.CurrentCamera
  local viewportSize = currentCamera and currentCamera.ViewportSize

  local vector3 = viewportSize
  vector3 = viewportSize or Vector2.new(800, 600)

  function helper10(val107)

    local touchEnabled = userInputService.TouchEnabled and not userInputService.KeyboardEnabled

    return (math.clamp(
      math.floor(val107.X * (touchEnabled and 0.76 or 0.8599999999999999)), touchEnabled and 250 or 280, touchEnabled and 300 or 320
    )), (math.clamp(
      math.floor(val107.Y * (touchEnabled and 0.6800000000000002 or 0.8)), touchEnabled and 400 or 440, touchEnabled and 500 or 560
    ))
  end

  local val108, val109
  val108, val109 = helper10(vector3)

  val51 = createElement("ScreenGui", {
    Name = "ExePetSpawner", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, }, localPlayer:WaitForChild("PlayerGui"))

  val52 = createElement("ImageButton", {
    Name = "OpenExe", Size = (UDim2.new(0, 52, 0, 52)), Position = (UDim2.new(0.5, -26, 0, 100)), BackgroundColor3 = val50.black, BorderSizePixel = 0, AutoButtonColor = false, Image = "rbxassetid://94583016479637", ImageColor3 = (Color3.fromRGB(255, 255, 255)), ImageTransparency = 0, ScaleType = Enum.ScaleType.Fit, Visible = false, ZIndex = 50, Active = true, }, val51)

  helper16(val52, 26)
  helper15(val52, val50.accent, 2, 0.1499999999999999)

  val53 = createElement("Frame", {
    Name = "Main", Size = (UDim2.new(0, val108, 0, val109)), Position = (UDim2.new(0.5, -val108 / 2, 0.5, -val109 / 2)), BackgroundColor3 = val50.bg, BorderSizePixel = 0, ClipsDescendants = true, Active = true, }, val51)

  helper16(val53, 12)
  helper9(val53, val50.bg, val50.bg2, 135)
  val54 = helper15(val53, val50.border, 1.5, 0)
  local 

  local function helper17()
    local viewportSize2 = currentCamera and currentCamera.ViewportSize

    local val110, vector2 = helper10(viewportSize2 or Vector2.new(800, 600))

    val53.Size = UDim2.new(0, val110, 0, vector2)
    val53.Position = UDim2.new(0.5, -val110 / 2, 0.5, -vector2 / 2)

    return
  end

  if currentCamera then

    currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(helper17)
  end

  val55 = createElement("Frame", {
    Size = (UDim2.new(1, 0, 0, 52)), BackgroundColor3 = val50.accentDark, BorderSizePixel = 0, Active = true, }, val53)

  helper16(val55, 12)

  helper9(val55, val50.accentDark, val50.accent, 0)

  helper9(createElement("Frame", {
    Size = (UDim2.new(1, 0, 0, 14)), Position = (UDim2.new(0, 0, 1, -14)), BackgroundColor3 = val50.accentDark, BorderSizePixel = 0, ZIndex = 2, Active = false, }, val55), val50.accent, val50.accent, 0)

  createElement("TextLabel", {
    Size = (UDim2.new(1, -80, 0, 18)), Position = (UDim2.new(0, 14, 0, 6)), BackgroundTransparency = 1, Text = "YANTO HUB", TextColor3 = (Color3.fromRGB(255, 255, 255)), Font = Enum.Font.GothamBlack, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Active = false, }, val55)

  createElement("TextLabel", {
    Size = (UDim2.new(1, -80, 0, 13)), Position = (UDim2.new(0, 14, 0, 25)), BackgroundTransparency = 1, Text = "Pet Spawner  â¢  @" .. localPlayer.Name, TextColor3 = (Color3.fromRGB(226, 214, 255)), Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Active = false, }, val55)

  createElement("TextLabel", {
    Size = (UDim2.new(1, -80, 0, 12)), Position = (UDim2.new(0, 14, 0, 37)), BackgroundTransparency = 1, Text = "guns.lol/yantohub", TextColor3 = (Color3.fromRGB(200, 178, 255)), Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Active = false, }, val55)

  val56 = createElement("TextButton", {
    Size = (UDim2.new(0, 26, 0, 26)), Position = (UDim2.new(1, -34, 0.5, -13)), BackgroundColor3 = (Color3.fromRGB(255, 255, 255)), BackgroundTransparency = 0.8500000000000001, Text = "â", TextColor3 = (Color3.fromRGB(255, 255, 255)), Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 4, Active = true, }, val55)

  helper16(val56, 13)

  function helper11(val111, val112, val113, val114, val115, val116)
    local val117 = val111 >= val113
    local val118 = val117

    if val117 then
      local val119 = val111 <= val113 + val115
      local val120 = val119

      if val119 then

        val120 = val112 >= val114 and val112 <= val114 + val116
      end

      val118 = val120
    end

    return val118
  end

  val57 = false
  vector = Vector2.new(0, 0)
  udim = UDim2.new()
  local 

  local 

  local 

  userInputService.InputBegan:Connect(function(input)

    if not val53.Visible then
      return
    else
      local userInputType = input.UserInputType

      if userInputType ~= Enum.UserInputType.MouseButton1
        and userInputType ~= Enum.UserInputType.Touch then
        return
      else
        local y = input.Position.Y
        local x = input.Position.X
        local absolutePosition = val55.AbsolutePosition
        local absoluteSize = val55.AbsoluteSize

        if not (helper11(x, y, absolutePosition.X, absolutePosition.Y, absoluteSize.X, absoluteSize.Y)) then
          return
        else
          local absolutePosition2 = val56.AbsolutePosition
          local absoluteSize2 = val56.AbsoluteSize

          if (helper11(
            x, y, absolutePosition2.X, absolutePosition2.Y, absoluteSize2.X, absoluteSize2.Y
          )) then
            return
          else
            val57 = true
            vector = Vector2.new(x, y)
            udim = val53.Position
            return
          end
        end
      end
    end
  end)

  userInputService.InputChanged:Connect(function(input2)

    if not val57 then
      return
    else
      local userInputType2 = input2.UserInputType

      if userInputType2 ~= Enum.UserInputType.MouseMovement
        and userInputType2 ~= Enum.UserInputType.Touch then
        return
      else
        local vector22 = (Vector2.new(input2.Position.X, input2.Position.Y)) - vector

        val53.Position = UDim2.new(
          udim.X.Scale, udim.X.Offset + vector22.X, udim.Y.Scale, udim.Y.Offset + vector22.Y
        )

        return
      end
    end
  end)

  userInputService.InputEnded:Connect(function(input3)
    local userInputType3 = input3.UserInputType

    if userInputType3 == Enum.UserInputType.MouseButton1
      or userInputType3 == Enum.UserInputType.Touch then
      val57 = false
    end

    return
  end)

  local val121 = createElement("Frame", {
    Size = (UDim2.new(1, -16, 0, 24)), Position = (UDim2.new(0, 8, 0, 60)), BackgroundColor3 = val50.panel, BackgroundTransparency = 0.3500000000000001, BorderSizePixel = 0, Active = false, }, val53)

  helper16(val121, 8)
  helper15(val121, val50.border, 1, 0.75)

  createElement("Frame", {
    Size = (UDim2.new(0, 3, 1, -12)), Position = (UDim2.new(0, 5, 0.5, -6)), BackgroundColor3 = val50.accent, BorderSizePixel = 0, Active = false, }, val121)

  format = ("%d pets available"):format(#val87)
  local udim2 = UDim2.new(1, -20, 1, 0)

  val35 = createElement("TextLabel", {
    Size = udim2, Position = (UDim2.new(0, 14, 0, 0)), BackgroundTransparency = 1, Text = format, TextColor3 = val50.sub, Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Active = false, }, val121)

  function helper6(val122, val123)
    local element4 = val123.Size * 0.5

    local pointToObjectSpace = val123.CFrame:PointToObjectSpace(val122)
    local val124 = math.clamp(pointToObjectSpace.X, -element4.X + 2, element4.X - 2)
    local val125 = math.clamp(pointToObjectSpace.Z, -element4.Z + 2, element4.Z - 2)
    return (val123.CFrame * (CFrame.new(val124, 0, val125))).Position
  end

  function createFolder()

    local exePets = workspace:FindFirstChild("ExePets")

    if not exePets then
      exePets = Instance.new("Folder")
      exePets.Name = "ExePets"
      exePets.Parent = workspace
    end

    return exePets
  end

  local 

  function helper7(val126, val127)
    local val128 = val58 + 1
    val58 = val128
    local val129 = val58
    val35.Text = val126

    val35.TextColor3 = val127 or val50.sub

    task.delay(3, function()
      if val58 == val129 then
        val35.Text = format
        val35.TextColor3 = val50.sub
      end

      return
    end)

    return
  end

  val58 = 0

  function safeCall3()
    local character = localPlayer.Character

    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if humanoid then
      pcall(function()
        humanoid:UnequipTools()
        return
      end)
    end

    local val130 = #val44

    for index4, value7 in ipairs(val44) do
    end

    val44 = {}

    for key3 in pairs(val45) do
      exeFakePets[key3] = nil
      pcall(val31.ApplyLocalFieldEntry, "Inventory", key3, nil)
    end

    val45 = {}

    for index5, value8 in ipairs(val49) do
      local object5 = value8

      pcall(function()
        local getModel = object5:GetModel()

        if val42 then

          val42:Remove(getModel)
        end

        if val41 then

          val41:Remove(getModel)
        end

        return
      end)

      pcall(function()
        object5:Destroy()
        return
      end)

      val130 = val130 + 1
    end

    val49 = {}
    numVal2 = 0

    local exePets2 = workspace:FindFirstChild("ExePets")

    if exePets2 then
      pcall(function()
        exePets2:Destroy()
        return
      end)
    end

    return val130
  end

  function helper12(val131)
    local character2 = localPlayer.Character

    local humanoid2 = character2 and character2:FindFirstChildOfClass("Humanoid")
    local parent = humanoid2

    if humanoid2 then

      parent = val131 and val131.Parent
    end

    if not parent then
      return false
    else

      return (pcall(function()
        humanoid2:EquipTool(val131)
        return
      end))
    end
  end

  function safeCall4()
    local val132, success7 = pcall(val39.ResolveLocalSlot)

    local val133 = not val132 or success7 == nil

    if val133 then
      return nil
    else
      local object6 = val39.ResolveFolder()

      local findFirstChild2 = object6 and object6:FindFirstChild(tostring(success7))

      local toUpdate = findFirstChild2 and findFirstChild2:FindFirstChild("ToUpdate")

      local petArea = toUpdate and toUpdate:FindFirstChild("PetArea")

      return petArea and petArea:IsA("BasePart") and petArea or nil
    end
  end

  function helper8(val134, val135, val136)
    local val137 = safeCall4()

    if not val137 then
      helper7("Could not find pet area", val50.warn)
      return false
    else
      val46 = val46 + 1

      local format2 = ("exepet_%s_%d_%d"):format(
        val134.id:lower():gsub("[^%a%d]", "_"), val46, math.random(1000, 9999)
      )

      local object7, val138
      val138, object7 = val59(val134)

      if val136 then
        val138 = val136
      end

      local val139 = {
        OwnerUserId = localPlayer.UserId, UID = format2, ItemData = val138, MoneyPerSecond = (val38.LiveRatePerSecond(val138)), Seed = (object7:NextInteger(1, 2147483647)), }

      local success8 = { pcall(val40.new, val139, localPlayer, val137, createFolder(), val42, val41, val135) }
      local object8 = success8[2]

      if not success8[1] or not object8 then
        helper7("Could not place " .. val134.display, val50.warn)
        return false
      else
        getModel2 = object8:GetModel()

        task.spawn(function()
          task.wait(0.10000000000000009)

          pcall(function()
            local v287, element5 = getModel2:GetBoundingBox()
            local findFirstChild3 = getModel2:FindFirstChild("CENTER", true)
            local val140 = element5.Y * 0.5 + 2.5

            if findFirstChild3 then
              val140 = getModel2:GetBoundingBox().Position.Y + element5.Y * 0.5
                  - findFirstChild3.Position.Y
                + 2.5
            end

            for index6, value9 in ipairs(getModel2:GetDescendants()) do
              if (value9:IsA("BillboardGui")) then
                value9.StudsOffsetWorldSpace = Vector3.new(0, val140, 0)
                value9.AlwaysOnTop = true
                value9.Enabled = true
              end
            end

            return
          end)

          return
        end)

        table.insert(val49, object8)
        numVal2 = numVal2 + ((tonumber(val139.MoneyPerSecond)) or 0)

        helper7(("Placed %s (+$%s/s)"):format((val138.BaseMutation and val138.BaseMutation .. " " or "")
          .. val134.display, helper5(val139.MoneyPerSecond)), val50.money)

        return true
      end
    end
  end

  val59 = function(p38)
    local random = Random.new()
    local element6 = val36.NewEgg(p38.id, random)
    element6.AssetGender = val37.Settle(p38.id, nil, random)

    local element7 = val36.ToAssetItemData(element6)
    element7.HasBeenFirstPlaced = true

    element7.Scale = (element7.Scale or p38.baseScale) * mult

    if val47 ~= "None" then
      element7.Mutations = { val47 }
      element7.BaseMutation = val47
    else
      element7.Mutations = {}
      element7.BaseMutation = nil
    end

    return element7, random
  end

  val60 = 0
  val61 = 0
  value2 = 0

  pcall(function()
    val31.WatchFields("Money", function()
      local element8 = val31.Get()
      local money = element8 and element8.Money

      if (typeof(money)) ~= "number" then
        return
      else
        val61 = money
        return
      end
    end)

    return
  end)

  pcall(function()
    local waitForChild = localPlayer:WaitForChild("leaderstats", 5)

    local moneyS = waitForChild and waitForChild:FindFirstChild("Money/s")

    if not moneyS then
      return
    else
      value2 = moneyS.Value

      moneyS.Changed:Connect(function(p39)
        value2 = p39
        return
      end)

      return
    end
  end)

  task.spawn(function()
    local val141 = 0

    while val26 do
      local val142 = task.wait(0.25)

      if numVal2 > 0 then
        val141 = val141 + numVal2 * (val142 or 0.25)

        if val141 >= 1 then
          val60 = val60 + val141
          val141 = 0
        end

        pcall(function()
          local leaderstats = localPlayer:FindFirstChild("leaderstats")

          local moneyS2 = leaderstats and leaderstats:FindFirstChild("Money/s")

          if moneyS2 then
            moneyS2.Value = value2 + numVal2
          end

          val31.ApplyLocalField("Money", val61 + val60)
          return
        end)
      end
    end

    return
  end)

  function iterate(val143, val144, val145, val146)
    if not val43 then
      helper7("Placement unavailable", val50.warn)
      return
    else
      local val147 = safeCall4()

      if not val147 then
        helper7("Could not find pet area", val50.warn)
        return
      else
        local val148 = helper13(val147)

        if not val148 then
          helper7("Aim at the ground", val50.warn)
          return
        else
          if (helper8(val143, val148, val146)) then
            exeFakePets[val145] = nil
            val45[val145] = nil
            pcall(val31.ApplyLocalFieldEntry, "Inventory", val145, nil)

            for index7, value10 in ipairs(val44) do
              if value10 == val144 then
                table.remove(val44, index7)
                break
              end
            end

            pcall(function()
              val144:Destroy()
              return
            end)
          end

          return
        end
      end
    end
  end

  function helper13(val149)
    local currentCamera2 = workspace.CurrentCamera

    if not currentCamera2 then
      return nil
    else
      local getMouseLocation = userInputService:GetMouseLocation()

      local viewportPointToRay = currentCamera2:ViewportPointToRay(
        getMouseLocation.X, getMouseLocation.Y
      )

      local raycastParams = RaycastParams.new()
      raycastParams.FilterType = Enum.RaycastFilterType.Exclude
      raycastParams.FilterDescendantsInstances = { localPlayer.Character, createFolder() }

      local raycast = workspace:Raycast(
        viewportPointToRay.Origin, viewportPointToRay.Direction * 3000, raycastParams
      )

      if not raycast then
        return nil
      else
        local element9 = helper6(raycast.Position, val149)
        return CFrame.new(Vector3.new(element9.X, raycast.Position.Y, element9.Z))
      end
    end
  end

  function helper14(val150)
    val46 = val46 + 1

    local format3 = ("exepet_%s_%d_%d"):format(
      val150.id:lower():gsub("[^%a%d]", "_"), val46, math.random(1000, 9999)
    )

    local mutations = {}
    local val151

    if val47 ~= "None" then
      val151 = val47
      mutations = { val47 }
    end

    local val152 = {
      HasBeenFirstPlaced = false, Category = val150.id, Scale = val150.baseScale * mult, EyeColor = "ffffff", ColorSeed = (math.random(0, 2147483647)), ColorIndex = 1, Mutations = mutations, BaseMutation = val151, }

    local success9 = { pcall(val32.Encode, val152) }
    local success10

    if not success9[1] then
      helper7("Could not encode " .. val150.display, val50.warn)
      return
    else
      pcall(val31.ApplyLocalFieldEntry, "Inventory", format3, success9[2])
      val45[format3] = true
      exeFakePets[format3] = true

      local val153
      val153, success10 = pcall(val33.CreateTool, val152, format3, localPlayer)

      if val153 and (typeof(success10)) == "Instance" then
        table.insert(val44, success10)

        local val154 = (val151 and val151 .. " " or "") .. val150.display

        if val43 then

          success10.Activated:Connect(function()
            safeCall(function()
              iterate(val150, success10, format3, val152)
              return
            end)

            return
          end)
        end

        if val48 then
          task.wait(0.1499999999999999)

          if (helper12(success10)) then
            helper7(("Holding %s (%dx)"):format(val154, mult), val50.money)
            return
          else
            ::L10491846::
            helper7(("Added %s (%dx)"):format(val154, mult), val50.money)
            ::L8507129::
            return
          end
        else
          goto L10491846
        end
      else
        helper7("Spawn failed for " .. val150.display, val50.warn)
        goto L8507129
      end
    end
  end

  val56.MouseButton1Click:Connect(function()
    val53.Visible = false
    val52.Visible = true
    return
  end)

  val56.MouseEnter:Connect(function()

    tweenService2:Create(val56, TweenInfo.new(0.1499999999999999), {
      BackgroundTransparency = 0.6000000000000001, }):Play()

    return
  end)

  val56.MouseLeave:Connect(function()

    tweenService2:Create(val56, TweenInfo.new(0.1499999999999999), {
      BackgroundTransparency = 0.8500000000000001, }):Play()

    return
  end)

  val52.MouseButton1Click:Connect(function()
    val53.Visible = true
    val52.Visible = false
    return
  end)

  val62 = false
  vector2 = Vector2.new(0, 0)
  local udim3 = UDim2.new()
  local 

  local function helper18(val155)
    local userInputType4 = val155.UserInputType

    if userInputType4 == Enum.UserInputType.MouseButton1
      or userInputType4 == Enum.UserInputType.Touch then
      val62 = false
    end

    return
  end

  position = udim3
  local 

  local 

  val52.InputBegan:Connect(function(input4)
    local userInputType5 = input4.UserInputType

    if userInputType5 == Enum.UserInputType.MouseButton1
      or userInputType5 == Enum.UserInputType.Touch then
      val62 = true
      vector2 = Vector2.new(input4.Position.X, input4.Position.Y)
      position = val52.Position
    end

    return
  end)

  val52.InputEnded:Connect(helper18)

  userInputService.InputChanged:Connect(function(input5)

    if not val62 then
      return
    else
      local userInputType6 = input5.UserInputType

      if userInputType6 ~= Enum.UserInputType.MouseMovement
        and userInputType6 ~= Enum.UserInputType.Touch then
        return
      else
        local vector23 = (Vector2.new(input5.Position.X, input5.Position.Y)) - vector2

        val52.Position = UDim2.new(
          position.X.Scale, position.X.Offset + vector23.X, position.Y.Scale, position.Y.Offset + vector23.Y
        )

        return
      end
    end
  end)

  userInputService.InputEnded:Connect(helper18)

  local val156 = createElement("Frame", {
    Size = (UDim2.new(1, -16, 0, 28)), Position = (UDim2.new(0, 8, 0, 88)), BackgroundTransparency = 1, Active = false, }, val53)

  local val157 = createElement("Frame", {
    Size = (UDim2.new(1, -70, 1, 0)), BackgroundColor3 = val50.panel, BorderSizePixel = 0, Active = true, }, val156)

  helper16(val157, 8)
  helper15(val157, val50.border, 1, 0.6499999999999999)

  createElement("TextLabel", {
    Size = (UDim2.new(0, 18, 1, 0)), Position = (UDim2.new(0, 6, 0, 0)), BackgroundTransparency = 1, Text = "â", TextColor3 = val50.accent2, Font = Enum.Font.GothamBlack, TextSize = 15, Active = false, }, val157)

  val63 = createElement("TextBox", {
    Size = (UDim2.new(1, -30, 1, 0)), Position = (UDim2.new(0, 26, 0, 0)), BackgroundTransparency = 1, TextColor3 = val50.text, PlaceholderText = "Search pets...", PlaceholderColor3 = val50.sub, Text = "", Font = Enum.Font.GothamMedium, TextSize = 11, ClearTextOnFocus = false, }, val157)

  val64 = createElement("TextButton", {
    Size = (UDim2.new(0, 64, 1, 0)), Position = (UDim2.new(1, -64, 0, 0)), BackgroundColor3 = val50.accent, Text = "CLEAR", TextColor3 = (Color3.fromRGB(255, 255, 255)), Font = Enum.Font.GothamBlack, TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false, }, val156)

  helper16(val64, 8)
  helper9(val64, val50.accentDark, val50.accent, 90)

  val64.MouseEnter:Connect(function()

    tweenService2:Create(val64, TweenInfo.new(0.1499999999999999), {
      BackgroundColor3 = val50.accent2, }):Play()

    return
  end)

  val64.MouseLeave:Connect(function()

    tweenService2:Create(val64, TweenInfo.new(0.1499999999999999), {
      BackgroundColor3 = val50.accent, }):Play()

    return
  end)

  val64.MouseButton1Click:Connect(function()
    safeCall(function()
      local val158 = safeCall3()

      local val159 = val158 > 0 and "Removed " .. val158 .. " pet(s)" or "Nothing to clear"
      helper7(val159, val50.sub)
      return
    end)

    return
  end)

  local val160 = createElement("Frame", {
    Size = (UDim2.new(1, -16, 0, 76)), Position = (UDim2.new(0, 8, 0, 122)), BackgroundTransparency = 1, Active = false, }, val53)

  createElement("TextLabel", {
    Size = (UDim2.new(1, 0, 0, 14)), BackgroundTransparency = 1, Text = "MUTATION", TextColor3 = val50.sub, Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Active = false, }, val160)

  local val161 = createElement("Frame", {
    Size = (UDim2.new(1, 0, 0, 54)), Position = (UDim2.new(0, 0, 0, 18)), BackgroundTransparency = 1, Active = false, }, val160)

  createElement("UIGridLayout", {
    CellSize = (UDim2.new(0.33299999999999996, -4, 0, 24)), CellPadding = (UDim2.new(0.004999999999999893, 0, 0, 4)), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 3, }, val161)

  val65 = {}

  for index8, value11 in ipairs(val88) do
    local object9 = value11

    local val162 = object9 == "GreatBloom" and "BLOOM"
    local upper = val162

    if not val162 then
      upper = object9:upper()
    end

    local val163 = upper
    local val164 = object9 == "None"

    local accent = val164 and val50.accent or val50.card

    local element10 = createElement("TextButton", {
      BackgroundColor3 = accent, Text = val163, TextColor3 = val164 and Color3.fromRGB(255, 255, 255) or val50.text, Font = Enum.Font.GothamBlack, TextSize = 9, BorderSizePixel = 0, AutoButtonColor = false, LayoutOrder = index8, }, val161)

    helper16(element10, 7)
    helper15(element10, val50.border, 1, val164 and 1 or 0.5)

    if val164 then
      helper9(element10, val50.accentDark, val50.accent, 90)
    end

    val65[object9] = element10

    element10.MouseButton1Click:Connect(function()
      safeCall(function()
        val47 = object9

        for key4, value12 in pairs(val65) do
          local val165 = key4 == object9

          value12.BackgroundColor3 = val165 and val50.accent or val50.card

          value12.TextColor3 = val165 and Color3.fromRGB(255, 255, 255) or val50.text
          local uiStroke = value12:FindFirstChildOfClass("UIStroke")

          if uiStroke then
            uiStroke.Transparency = val165 and 1 or 0.5
          end

          local uiGradient = value12:FindFirstChildOfClass("UIGradient")

          if val165 and not uiGradient then
            helper9(value12, val50.accentDark, val50.accent, 90)
          else

            if not val165 and uiGradient then
              uiGradient:Destroy()
            end
          end
        end

        helper7("Mutation: " .. val163, val50.sub)
        return
      end)

      return
    end)
  end

  local val166 = createElement("Frame", {
    Size = (UDim2.new(1, -16, 0, 42)), Position = (UDim2.new(0, 8, 0, 206)), BackgroundTransparency = 1, Active = false, }, val53)

  createElement("TextLabel", {
    Size = (UDim2.new(1, 0, 0, 14)), BackgroundTransparency = 1, Text = "SIZE", TextColor3 = val50.sub, Font = Enum.Font.GothamBlack, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, Active = false, }, val166)

  local val167 = createElement("Frame", {
    Size = (UDim2.new(1, 0, 0, 24)), Position = (UDim2.new(0, 0, 0, 18)), BackgroundTransparency = 1, Active = false, }, val166)

  createElement("UIGridLayout", {
    CellSize = (UDim2.new(0.19999999999999996, -4, 1, 0)), CellPadding = (UDim2.new(0.004999999999999893, 0, 0, 0)), SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = 5, }, val167)

  val66 = {}

  for index9, value13 in ipairs(val89) do
    local element11 = value13
    local val168 = element11.mult == 1

    local accent2 = val168 and val50.accent or val50.card
    local label = element11.label

    local element12 = createElement("TextButton", {
      BackgroundColor3 = accent2, Text = label, TextColor3 = val168 and Color3.fromRGB(255, 255, 255) or val50.text, Font = Enum.Font.GothamBlack, TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false, LayoutOrder = index9, }, val167)

    helper16(element12, 7)
    helper15(element12, val50.border, 1, val168 and 1 or 0.5)

    if val168 then
      helper9(element12, val50.accentDark, val50.accent, 90)
    end

    val66[element11.mult] = element12

    element12.MouseButton1Click:Connect(function()
      safeCall(function()
        mult = element11.mult

        for key5, value14 in pairs(val66) do
          local val169 = key5 == element11.mult

          value14.BackgroundColor3 = val169 and val50.accent or val50.card

          value14.TextColor3 = val169 and Color3.fromRGB(255, 255, 255) or val50.text
          local uiStroke2 = value14:FindFirstChildOfClass("UIStroke")

          if uiStroke2 then
            uiStroke2.Transparency = val169 and 1 or 0.5
          end

          local uiGradient2 = value14:FindFirstChildOfClass("UIGradient")

          if val169 and not uiGradient2 then
            helper9(value14, val50.accentDark, val50.accent, 90)
          else

            if not val169 and uiGradient2 then
              uiGradient2:Destroy()
            end
          end
        end

        helper7("Size: " .. element11.label, val50.sub)
        return
      end)

      return
    end)
  end

  local val170 = createElement("Frame", {
    Size = (UDim2.new(1, -16, 0, 26)), Position = (UDim2.new(0, 8, 0, 256)), BackgroundTransparency = 1, Active = false, }, val53)

  val67 = createElement("TextButton", {
    Size = (UDim2.new(0, 122, 1, 0)), BackgroundColor3 = val50.accent, Text = "AUTO-EQUIP: ON", TextColor3 = (Color3.fromRGB(255, 255, 255)), Font = Enum.Font.GothamBlack, TextSize = 9, BorderSizePixel = 0, AutoButtonColor = false, }, val170)

  helper16(val67, 8)
  helper9(val67, val50.accentDark, val50.accent, 90)

  createElement("TextLabel", {
    Size = (UDim2.new(1, -130, 1, 0)), Position = (UDim2.new(0, 130, 0, 0)), BackgroundTransparency = 1, Text = "hold â¢ click to place", TextColor3 = val50.sub, Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, Active = false, }, val170)

  val67.MouseButton1Click:Connect(function()
    safeCall(function()
      val48 = not val48

      val67.Text = "AUTO-EQUIP: " .. (val48 and "ON" or "OFF")

      if val48 then
        val67.BackgroundColor3 = val50.accent

        if not (val67:FindFirstChildOfClass("UIGradient")) then
          helper9(val67, val50.accentDark, val50.accent, 90)
        end
      else
        val67.BackgroundColor3 = val50.card
        local uiGradient3 = val67:FindFirstChildOfClass("UIGradient")

        if uiGradient3 then
          uiGradient3:Destroy()
        end
      end

      return
    end)

    return
  end)

  val68 = createElement("ScrollingFrame", {
    Size = (UDim2.new(1, -16, 1, -308)), Position = (UDim2.new(0, 8, 0, 288)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = val50.bar, CanvasSize = (UDim2.new(0, 0, 0, 0)), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarImageTransparency = 0.19999999999999996, Active = true, ElastoHapticEnabled = true, }, val53)

  createElement(
    "UIListLayout", { Padding = (UDim.new(0, 8)), SortOrder = Enum.SortOrder.LayoutOrder }, val68
  )

  createElement("UIPadding", {
    PaddingTop = (UDim.new(0, 4)), PaddingBottom = (UDim.new(0, 8)), PaddingLeft = (UDim.new(0, 4)), PaddingRight = (UDim.new(0, 8)), }, val68)

  for index10, value15 in ipairs(val87) do
    local element13 = value15

    local sub = val90[element13.rarity] or val50.sub

    local object10 = createElement("Frame", {
      Name = "Row_" .. index10, Size = (UDim2.new(1, -4, 0, 58)), BackgroundColor3 = val50.card, BorderSizePixel = 0, LayoutOrder = index10, Active = false, }, val68)

    helper16(object10, 10)
    local val171 = helper15(object10, val50.border, 1, 0.8)

    object10:SetAttribute("Search", (element13.display .. " " .. element13.id .. " " .. element13.rarity):lower())

    helper16(createElement("Frame", {
      Size = (UDim2.new(0, 4, 1, -18)), Position = (UDim2.new(0, 8, 0.5, -9)), BackgroundColor3 = sub, BorderSizePixel = 0, Active = false, }, object10), 2)

    if element13.icon ~= "" then
      local val172 = createElement("Frame", {
        Size = (UDim2.new(0, 40, 0, 40)), Position = (UDim2.new(0, 18, 0.5, -20)), BackgroundColor3 = val50.panel, BorderSizePixel = 0, Active = false, }, object10)

      helper16(val172, 9)
      helper15(val172, val50.border, 1, 0.6000000000000001)

      createElement("ImageLabel", {
        Size = (UDim2.new(1, -6, 1, -6)), Position = (UDim2.new(0, 3, 0, 3)), BackgroundTransparency = 1, Image = element13.icon, Active = false, }, val172)
    end

    createElement("TextLabel", {
      Size = (UDim2.new(0, 140, 0, 18)), Position = (UDim2.new(0, 66, 0, 10)), BackgroundTransparency = 1, Text = element13.display, TextColor3 = val50.text, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Active = false, }, object10)

    createElement("TextLabel", {
      Size = (UDim2.new(0, 140, 0, 16)), Position = (UDim2.new(0, 66, 0, 30)), BackgroundTransparency = 1, Text = "$" .. (helper5(element13.rate)) .. "/s  â¢  " .. element13.rarity, TextColor3 = sub, Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Active = false, }, object10)

    local element14 = createElement("TextButton", {
      Size = (UDim2.new(0, 68, 0, 34)), Position = (UDim2.new(1, -76, 0.5, -17)), BackgroundColor3 = val50.accent, Text = "SPAWN", TextColor3 = (Color3.fromRGB(255, 255, 255)), Font = Enum.Font.GothamBlack, TextSize = 11, BorderSizePixel = 0, AutoButtonColor = false, }, object10)

    helper16(element14, 8)
    helper9(element14, val50.accentDark, val50.accent, 90)

    element14.MouseEnter:Connect(function()

      tweenService2:Create(object10, TweenInfo.new(0.1499999999999999), {
        BackgroundColor3 = val50.cardHover, }):Play()

      val171.Transparency = 0.3999999999999999
      return
    end)

    element14.MouseLeave:Connect(function()

      tweenService2:Create(object10, TweenInfo.new(0.1499999999999999), {
        BackgroundColor3 = val50.card, }):Play()

      val171.Transparency = 0.8
      return
    end)

    element14.MouseButton1Click:Connect(function()
      safeCall(function()
        helper14(element13)
        return
      end)

      return
    end)
  end

  val63:GetPropertyChangedSignal("Text"):Connect(function()

    local lower = val63.Text:lower()

    safeCall(function()
      for index11, value16 in ipairs(val68:GetChildren()) do
        if (value16:IsA("Frame")) then
          local search = value16:GetAttribute("Search")
          local val173 = lower == ""
          local visible = val173

          if not val173 then
            local val174 = search ~= nil

            visible = val174 and (search:find(lower, 1, true)) ~= nil
          end

          value16.Visible = visible
        end
      end

      return
    end)

    return
  end)

  val69 = createElement("TextButton", {
    Size = (UDim2.new(1, 0, 0, 16)), Position = (UDim2.new(0, 0, 1, -18)), BackgroundTransparency = 1, Text = "â  guns.lol/yantohub  â", TextColor3 = val50.sub, Font = Enum.Font.Fantasy, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5, AutoButtonColor = false, }, val53)

  val69.MouseEnter:Connect(function()
    val69.TextColor3 = val50.accent2
    return
  end)

  val69.MouseLeave:Connect(function()
    val69.TextColor3 = val50.sub
    return
  end)

  val69.MouseButton1Click:Connect(function()
    safeCall(function()
      if setclipboard then
        setclipboard("https://guns.lol/yantohub")
        helper7("Copied: guns.lol/yantohub", val50.accent2)
      else
        helper7("guns.lol/yantohub", val50.accent2)
      end

      return
    end)

    return
  end)

  task.spawn(function()
    local tweenInfo = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

    while true do

      if val26 and val51.Parent then

        tweenService2:Create(val54, tweenInfo, { Color = val50.pulseHi }):Play()
        task.wait(2.2)

        tweenService2:Create(val54, tweenInfo, { Color = val50.pulseLo }):Play()
        task.wait(2.2)
      else
        break
      end
    end

    return
  end)

  function _G.ExePetCleanup()
    val26 = false
    safeCall3()

    pcall(function()
      val51:Destroy()
      return
    end)

    return
  end

  return
end