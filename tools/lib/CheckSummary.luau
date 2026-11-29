--!strict
-- Pure helpers of tools/check.luau: the four check commands, the test-count parser and the
-- one-line summary. No process or file access here, so tests/tools/check.luau can feed fake results.
local CheckSummary = {}

export type Result = { ok: boolean, code: number, stdout: string, stderr: string }

-- The four checks in run order. `quiet` drops [PASS] lines from a failing check's output.
function CheckSummary.commands(fix: boolean): { { key: string, program: string, args: { string }, quiet: boolean? } }
	local list = {}
	if fix then
		table.insert(list, { key = "fix", program = "stylua", args = { "src", "tests" } })
	end
	table.insert(list, { key = "stylua", program = "stylua", args = { "--check", "src", "tests" } })
	table.insert(list, { key = "selene", program = "selene", args = { "src", "tests" } })
	table.insert(list, { key = "tests", program = "lune", args = { "run", "tests/headless/run.luau" }, quiet = true })
	table.insert(list, {
		key = "rojo",
		program = "rojo",
		args = { "build", "default.project.json", "--output", "build.rbxlx" },
	})
	return list
end

-- "<passed>/<run>" from the runner's `[SUMMARY] N run, P passed, F failed` line, or "?/?".
function CheckSummary.testCount(output: string): string
	local run, passed = string.match(output, "%[SUMMARY%]%s*(%d+) run, (%d+) passed")
	if run == nil or passed == nil then
		return "?/?"
	end
	return passed .. "/" .. run
end

-- `results` maps stylua, selene, tests and rojo to a Result (a missing key counts as a failure).
-- Returns the one line and whether every check passed.
function CheckSummary.summary(results: { [string]: Result? }): (string, boolean)
	local function state(key: string): string
		local result = results[key]
		return if result ~= nil and result.ok then "ok" else "fail"
	end
	local allOk = true
	for _, key in { "stylua", "selene", "tests", "rojo" } do
		if state(key) ~= "ok" then
			allOk = false
		end
	end
	local testsResult = results.tests
	local count = if testsResult ~= nil
		then CheckSummary.testCount(testsResult.stdout .. "\n" .. testsResult.stderr)
		else "?/?"
	local line = string.format(
		"CHECK %s stylua=%s selene=%s tests=%s rojo=%s",
		if allOk then "PASS" else "FAIL",
		state("stylua"),
		state("selene"),
		count,
		state("rojo")
	)
	return line, allOk
end

-- The text of a failing check worth printing: its output, without [PASS] lines when `quiet`.
function CheckSummary.failureText(result: Result, quiet: boolean?): string
	local lines = {}
	for _, text in { result.stdout, result.stderr } do
		for line in string.gmatch(text, "[^\r\n]+") do
			if not (quiet and string.sub(line, 1, 6) == "[PASS]") then
				table.insert(lines, line)
			end
		end
	end
	return table.concat(lines, "\n")
end

return CheckSummary
