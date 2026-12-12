local FOLDER = "anti tamper"
local VALID_EXTS = {
	[".lua"] = true,
	[".luau"] = true,
	[".txt"] = true,
}

local function getExtension(path)
	return path:match("(%.[^%./\\]+)$")
end

local function getFileName(path)
	return path:match("([^/\\]+)$") or path
end

local files = listfiles(FOLDER)
local passed = 0
local failed = 0
local skipped = 0

for _, path in ipairs(files) do
	local ext = getExtension(path)
	if not ext or not VALID_EXTS[ext:lower()] then
		skipped += 1
		continue
	end

	local name = getFileName(path)
	local readOk, source = pcall(readfile, path)
	if not readOk then
		failed += 1
		warn(string.format("[FALSE POSITIVE (FAIL)] %s | readfile error: %s", name, tostring(source)))
		continue
	end

	local fn, loadErr = loadstring(source, "@" .. name)
	if not fn then
		failed += 1
		warn(string.format("[FALSE POSITIVE (FAIL)] %s | compile error: %s", name, tostring(loadErr)))
		continue
	end

	local ok, err = xpcall(fn, function(e)
		return tostring(e)
	end)

	if ok then
		passed += 1
		print(string.format("[PASS] %s", name))
	else
		failed += 1
		warn(string.format("[FALSE POSITIVE (FAIL)] %s | runtime error: %s", name, tostring(err)))
	end

	task.wait()
end

print(string.format(
	"\n[SUMMARY] Total: %d | Pass: %d | False Positive (Fail): %d | Skipped: %d",
	passed + failed,
	passed,
	failed,
	skipped
))
