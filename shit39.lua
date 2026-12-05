local cv = Instance.new("CFrameValue")
cv.Value = CFrame.new(1.11, 2.22, 3.33)
local cvc = cv:Clone()
cv.Value = CFrame.new(0, 0, 0)
if cvc.Value == cv.Value then
    error("env logger detected", 0)
end
if cvc.Value ~= CFrame.new(1.11, 2.22, 3.33) then
    error("env logger detected", 0)
end

local v3 = Instance.new("Vector3Value")
v3.Value = Vector3.new(9.99, 8.88, 7.77)
local v3c = v3:Clone()
if v3c.Value ~= Vector3.new(9.99, 8.88, 7.77) then
    error("env logger detected", 0)
end
v3.Value = Vector3.new(0, 0, 0)
if v3c.Value == v3.Value then
    error("env logger detected", 0)
end

local c3 = Instance.new("Color3Value")
c3.Value = Color3.fromRGB(123, 45, 67)
local c3c = c3:Clone()
c3.Value = Color3.fromRGB(0, 0, 0)
if c3c.Value == c3.Value then
    error("env logger detected", 0)
end
if c3c.Value ~= Color3.fromRGB(123, 45, 67) then
    error("env logger detected", 0)
end

local sv = Instance.new("StringValue")
sv.Value = "sentinel_xyz_987"
local svc = sv:Clone()
sv.Value = ""
if svc.Value == sv.Value then
    error("env logger detected", 0)
end
if svc.Value ~= "sentinel_xyz_987" then
    error("env logger detected", 0)
end

cv:Destroy() cvc:Destroy()
v3:Destroy() v3c:Destroy()
c3:Destroy() c3c:Destroy()
sv:Destroy() svc:Destroy()
print("pass")