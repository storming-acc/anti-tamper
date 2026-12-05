local camera = workspace.CurrentCamera
local origin = camera.CFrame.Position
local direction = Vector3.new(0, -1000, 0)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = {game:GetService("Players").LocalPlayer.Character}

local result = workspace:Raycast(origin, direction, params)

if result == nil then error("dtc") end
if typeof(result.Position) ~= "Vector3" then error("dtc") end
if typeof(result.Normal) ~= "Vector3" then error("dtc") end
if typeof(result.Material) ~= "EnumItem" then error("dtc") end
if not Enum.Material[result.Material.Name] then error("dtc") end
if result.Normal.Y <= 0 then error("dtc") end
if result.Distance <= 0 then error("dtc") end
if result.Instance == nil then error("dtc") end
if not result.Instance:IsDescendantOf(workspace) then error("dtc") end

print("ud")
