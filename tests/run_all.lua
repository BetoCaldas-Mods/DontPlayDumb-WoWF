dofile(PROJECT_ROOT .. "/tests/bootstrap.lua")

local suites = { "test_snitch", "test_commands", "test_history", "test_weight", "test_localtime" }
for _, name in ipairs(suites) do
	local chunk, err = loadfile(PROJECT_ROOT .. "/tests/" .. name .. ".lua")
	local ok = chunk ~= nil
	if chunk then ok, err = pcall(chunk) end
	if not ok then
		T.failed = T.failed + 1
		T.print("FAIL  " .. name .. " (load)\n      " .. tostring(err))
	end
end

T.print(string.format("%d passed, %d failed", T.passed, T.failed))
return T.failed == 0 and 0 or 1
