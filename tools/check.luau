--!nonstrict
-- One check command: stylua --check, selene, the headless tests and the Rojo build.
-- Prints only the output of failing checks plus one line
--   CHECK PASS|FAIL stylua=<ok|fail> selene=<ok|fail> tests=<passed>/<run> rojo=<ok|fail>
-- and exits non-zero on any failure. `--fix` runs `stylua src tests` first.
-- Run: lune run tools/check.luau [--fix]   (with ~/.rokit/bin on PATH)
local process = require("@lune/process")

local CheckSummary = require("./lib/CheckSummary")

local fix = false
for _, argument in process.args do
	if argument == "--fix" then
		fix = true
	end
end

local results = {}
for _, command in CheckSummary.commands(fix) do
	local ok, result = pcall(process.exec, command.program, command.args)
	if not ok then
		result = { ok = false, code = -1, stdout = "", stderr = command.program .. ": " .. tostring(result) }
	end
	if command.key ~= "fix" then
		results[command.key] = result
	end
	if not result.ok and command.key ~= "fix" then
		print("--- " .. command.key .. " failed ---")
		print(CheckSummary.failureText(result, command.quiet))
	end
end

local line, allOk = CheckSummary.summary(results)
print(line)
if not allOk then
	process.exit(1)
end
