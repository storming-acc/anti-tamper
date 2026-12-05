local lp = game:GetService("Players").LocalPlayer
local rs = game:GetService("RunService")

local samples = {}
local elapsed = 0

repeat
    rs.Heartbeat:Wait()
    local ping = lp:GetNetworkPing() * 1000
    table.insert(samples, ping)
    elapsed += 1
until elapsed > 120

if #samples == 0 then error("dtc") end

for _, v in ipairs(samples) do
    if v < 0 then error("dtc") end
    if v > 10000 then error("dtc") end
end

local min = math.huge
local max = -math.huge
for _, v in ipairs(samples) do
    if v < min then min = v end
    if v > max then max = v end
end

if min <= 0 then error("dtc") end
if max <= 0 then error("dtc") end
if max > 10000 then error("dtc") end

local total = 0
for _, v in ipairs(samples) do total += v end
local avg = total / #samples
if avg <= 0 then error("dtc") end

print("ud")
