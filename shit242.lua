local function b()
	if type(error) == "function" then
		error("dtc", 0)
	end
	local s = "x"
	s:dtc()
end
if type(elapsedTime) ~= "function" then b() end
local et = elapsedTime()
if typeof(et) ~= "number" then b() end
if et < 0 then b() end
local gt = time()
if typeof(gt) == "number" and et < gt - 1 then b() end
local okt, epoch = pcall(os.time)
if not okt or type(epoch) ~= "number" or epoch < 1.7e9 then b() end
print("ud")
