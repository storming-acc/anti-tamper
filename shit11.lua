local lp = game:GetService("Players").LocalPlayer
local char = lp.Character or lp.CharacterAdded:Wait()
local hum = char:WaitForChild("Humanoid")

local maxHealth = hum.MaxHealth
if maxHealth <= 0 then error("dtc") end
if type(maxHealth) ~= "number" then error("dtc") end

local currentHealth = hum.Health
if currentHealth <= 0 then error("dtc") end
if currentHealth > maxHealth then error("dtc") end
if type(currentHealth) ~= "number" then error("dtc") end

hum.Health = maxHealth
task.wait(0.1)

if hum.Health ~= maxHealth then error("dtc") end

hum.Health = maxHealth * 0.5
task.wait(0.1)

if hum.Health > maxHealth then error("dtc") end
if hum.Health < 0 then error("dtc") end

hum.Health = maxHealth
task.wait(0.1)

if hum.Health ~= maxHealth then error("dtc") end
if typeof(hum.Health) ~= "number" then error("dtc") end

print("ud")
