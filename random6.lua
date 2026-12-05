
local Lighting = game:GetService('Lighting')
if not Lighting or typeof(Lighting.Technology) ~= 'EnumItem' or type(Lighting.Technology) ~= 'userdata' then return error('Detected 1', 0) end

local Identity = getthreadidentity()
setthreadidentity(0)

local Success, Output = pcall(function() return Lighting.Technology end)
if Success or typeof(Output) ~= 'string' or type(Output) ~= 'string' or not Output:find('RobloxScript') then return error('Detected 2', 0) end

setthreadidentity(Identity)
print('Passed.')