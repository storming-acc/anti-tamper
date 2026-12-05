local p1 = Instance.new("Part")
p1.Anchored = false
p1.Size = Vector3.new(2, 2, 2)
p1.Parent = workspace

task.wait(0.1)

local mass1 = p1.AssemblyMass
if type(mass1) ~= "number" then error("dtc") end
if mass1 <= 0 then error("dtc") end

local p2 = Instance.new("Part")
p2.Anchored = false
p2.Size = Vector3.new(4, 4, 4)
p2.Parent = workspace

task.wait(0.1)

local mass2 = p2.AssemblyMass
if type(mass2) ~= "number" then error("dtc") end
if mass2 <= 0 then error("dtc") end
if mass2 <= mass1 then error("dtc") end

local ratio = mass2 / mass1
if ratio < 3 then error("dtc") end
if ratio > 9 then error("dtc") end

local p3 = Instance.new("Part")
p3.Anchored = false
p3.Size = Vector3.new(2, 2, 2)
p3.Material = Enum.Material.SmoothPlastic
p3.Parent = workspace

task.wait(0.1)

local mass3 = p3.AssemblyMass
if type(mass3) ~= "number" then error("dtc") end
if mass3 <= 0 then error("dtc") end
if math.abs(mass3 - mass1) > 0.01 then error("dtc") end

p1:Destroy()
p2:Destroy()
p3:Destroy()
print("ud")
