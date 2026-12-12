local records = {}
local hash_1, hash_2 = 4143575290, 3149099162
local modulus = 4294967296

local function add_record(data)
    records[#records + 1] = data
    for index = 1, #data do
        hash_1 = (hash_1 * 65599 + string.byte(data, index)) % modulus
        hash_2 = (hash_2 * 65521 + hash_1) % modulus
    end
end

local function record_string(value, mask)
    if mask ~= nil and #value ~= 0 then
        value = string.char(bit32.bxor(string.byte(value, 1), mask)) .. string.sub(value, 2)
    end
    add_record(string.char(3) .. string.pack(">I4", #value) .. value)
end

local function record_boolean(value, mask)
    local byte = value and 1 or 0
    if mask ~= nil then byte = bit32.bxor(byte, mask) end
    add_record(string.char(4, byte))
end

local function record_number(value, mask)
    local negative = value < 0
    if negative then value = -value end
    if value < 4503599627370496 then value = math.floor(value + 0.5) end
    local low = value % modulus
    if mask ~= nil then low = bit32.bxor(low, mask) end
    add_record(string.pack(">BBI4I4", 2, negative and 1 or 0, math.floor(value / modulus), low))
end

local function collect_environment()
    record_boolean(workspace.Parent ~= game)
    local ok, result = pcall(function() return game[8] end)
    record_boolean(ok)
    record_string(type(result))

    local rng = Random.new(1961185056763816)
    local low, high = string.unpack("<I4I4", string.pack("<d", rng:NextNumber(-5750, 5038)))
    record_number(rng:NextInteger(-3228070226665390, -3228070225677651), 29)
    record_number(rng:NextInteger(3853901737229939, 3853901737834669), 240)
    record_number(low, 28)
    record_number(high)

    local part = Instance.new("Part")
    local _, join_error = pcall(workspace.JoinToOutsiders, workspace, {}, {})
    local _, unjoin_error = pcall(workspace.UnjoinFromOutsiders, workspace, "zqqzd")
    local frame = Instance.new("Frame")
    local _, physics_error = pcall(workspace.GetRealPhysicsFPS)
    local _, pgs_error = pcall(workspace.PGSIsEnabled)
    local ran = false
    local thread = task.defer(function() ran = true end)
    local before = coroutine.status(thread)
    task.cancel(thread)
    local after = coroutine.status(thread)
    record_string(before)
    record_boolean(ran)
    record_string(after, 248)
    frame.Archivable = false
    part.Size = Vector3.new(28, 26, 34)
    local _, server_error = pcall(workspace.GetServerTimeNow)
    frame.Visible = true
    record_string(join_error, 203)
    record_string(unjoin_error)
    record_string(physics_error)
    ok, result = pcall(function() return Enum[59] end)
    record_boolean(ok)
    record_string(type(result))
    record_string(pgs_error, 202)
    part:SetAttribute("itazn", -7178851930551460)
    record_string(server_error)
    part.Transparency = 215 / 1024
    ok, result = pcall(function() return Enum[""] end)
    record_boolean(ok)
    record_string(type(result))
    part.Name = "ubozj"
    part.Anchored = false
    record_string(part.Name, 56)
    record_number(part:GetAttributes().itazn, 222)
    record_boolean(frame.Archivable, 175)
    record_boolean(frame.Visible)
    record_number(part.Transparency * 1024)
    record_boolean(part.Anchored)
    record_number(part.Size.X, 122)
    part:Destroy()
    frame:Destroy()

    local gui = Instance.new("ScreenGui")
    local function chained(value, key) return value[key][key][key][key] end; local function direct() local value, key = nil, nil; return value[key] end
    local host_ok, host_error = pcall(chained, {})
    local direct_ok, direct_error = pcall(direct)
    record_boolean(not host_ok and not direct_ok and host_error ~= direct_error or host_ok or direct_ok)

    local camera = Instance.new("Camera")
    camera.CameraType = Enum.CameraType.Scriptable
    local components = {(CFrame.new(-25, 36, -48) * CFrame.new(-4, -12, -26)):GetComponents()}
    local masks = {[4] = 151, [5] = 80, [7] = 126, [8] = 158, [11] = 201}
    for index = 1, 12 do record_number(components[index], masks[index]) end
    local path = Instance.new("Path2D")
    path.Parent = gui
    path:SetControlPoints({Path2DControlPoint.new(UDim2.fromOffset(93, 0)), Path2DControlPoint.new(UDim2.fromOffset(250, 0))})
    local _, obscuring_error = pcall(camera.GetPartsObscuringTarget, camera, 0, {})
    path:InsertControlPoint(1, Path2DControlPoint.new(UDim2.fromOffset(190, 0)))
    record_boolean(game.Workspace ~= workspace)
    local _, viewport_error = pcall(camera.ViewportPointToRay, camera, 0, {}, 0)
    local _, pan_error = pcall(camera.PanUnits, camera, {})
    record_string(obscuring_error, 217)
    record_string(viewport_error, 62)
    record_string(pan_error, 160)
    camera:Destroy()
    local points = path:GetControlPoints()
    record_number(#points, 94)
    record_number(points[1].Position.X.Offset)
    record_number(points[2].Position.X.Offset)
    ok, result = pcall(function() Vector2.new = Vector2.new end)
    record_boolean(ok)
    record_string(type(result))
    record_number(points[3].Position.X.Offset, 240)
    ok, result = pcall(function() return Enum[""] end)
    record_boolean(ok)
    record_string(type(result))
    gui:Destroy()
end

collect_environment()
local transcript = table.concat(records) .. string.pack(">I4I4", hash_1, hash_2)
local compiler_ok, compiled = pcall(loadstring, string.format("return '%s'", "txgdr"))
local compiler_supported = compiler_ok and type(compiled) == "function" and compiled() == "txgdr"

return {
    records = records,
    record_count = #records,
    transcript = transcript,
    compiler_supported = compiler_supported,
}
