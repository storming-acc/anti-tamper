-->> catboy hq deobfuscated this <<--

local function a()
  do
    local vv, vj = pcall(function()
      if (((type(typeof) ~= "function") or (type(getgenv) ~= "function")) or (type(Instance) ~= "table")) or (type(Instance.new) ~= "function") then
        return false
      end
      if (typeof(game) ~= "Instance") or (typeof(workspace) ~= "Instance") then
        return false
      end
      if ((game.ClassName ~= "DataModel") or (workspace.ClassName ~= "Workspace")) or (workspace.Parent ~= game) then
        return false
      end
      if game:GetService("Workspace") ~= workspace then
        return false
      end
      return type(getgenv()) == "table"
    end)
    if not vv or not vj then
      error("Voltfuscator: C092", 0)
    end
  end
  do
    local vy = debug
    local vM = function()
      local vi = 1
      return vi
    end
    local vT = function()
      local vH = 2
      return vH
    end
    local function vw(vk)
      return ((type(vk) == "number") and (vk > 0)) and ((vk % 1) == 0)
    end
    local function vt(vc)
      if type(vy) ~= "table" then
        return
      end
      if type(vy.getinfo) == "function" then
        local vZ, vU = pcall(vy.getinfo, vc, "S")
        if ((vZ and (type(vU) == "table")) and vw(vU.linedefined)) and vw(vU.lastlinedefined) then
          return vU.linedefined, vU.lastlinedefined ~= vU.linedefined
        end
      end
      if type(vy.info) == "function" then
        local vz, vx = pcall(vy.info, vc, "l")
        if vz and vw(vx) then
          return vx, false
        end
      end
    end
    local vf, vF = vt(vM)
    local vm, vd = vt(vT)
    if (vF or vd) or ((vf and vm) and (vf ~= vm)) then
      error("Voltfuscator: C091", 0)
    end
    if not vf or not vm then
      error("Voltfuscator: C090", 0)
    end
  end
  return true
end

local function b()
  return (function()
  local f = getfenv
  if type(f) == "function" then
    local ok, e = pcall(function()
      return f()
    end)
    if ok and (type(e) == "table") then
      return e
    end
  end
  if type(_ENV) == "table" then
    return _ENV
  end
  if type(_G) == "table" then
    return _G
  end
  error("Voltfuscator: C014", 0)
end)()
end

return {check = a, environment = b}
