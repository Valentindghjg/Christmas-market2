--!nonstrict
-- Headless test of tools/check.luau's summary logic with fake process results (CM2-CHECK).
-- Run: lune run tests/tools/check.luau
local process = require("@lune/process")

local CheckSummary = require("../../tools/lib/CheckSummary")

local failures = 0
local function expect(name: string, actual: any, expected: any)
	if actual == expected then
		print("[PASS] " .. name)
	else
		failures += 1
		warn(string.format("[FAIL] %s | expected %s, got %s", name, tostring(expected), tostring(actual)))
	end
end

local function result(ok: boolean, stdout: string?, stderr: string?)
	return { ok = ok, code = if ok then 0 else 1, stdout = stdout or "", stderr = stderr or "" }
end

local summaryText = "[PASS] a\n[SUMMARY] 940 run, 939 passed, 1 failed\n"

local line, allOk = CheckSummary.summary({
	stylua = result(true),
	selene = result(true),
	tests = result(true, "[SUMMARY] 936 run, 936 passed, 0 failed\n"),
	rojo = result(true),
})
expect("PASS line", line, "CHECK PASS stylua=ok selene=ok tests=936/936 rojo=ok")
expect("PASS flag", allOk, true)

line, allOk = CheckSummary.summary({
	stylua = result(false, "Diff in src/a.lua"),
	selene = result(true),
	tests = result(false, "", summaryText),
	rojo = result(true),
})
expect("FAIL line", line, "CHECK FAIL stylua=fail selene=ok tests=939/940 rojo=ok")
expect("FAIL flag", allOk, false)

line, allOk = CheckSummary.summary({ stylua = result(true), selene = result(true) })
expect("missing results fail", line, "CHECK FAIL stylua=ok selene=ok tests=?/? rojo=fail")
expect("missing flag", allOk, false)

expect("count without summary", CheckSummary.testCount("boom"), "?/?")
expect("quiet drops PASS", CheckSummary.failureText(result(false, "[PASS] a\n[FAIL] b\n"), true), "[FAIL] b")
expect("loud keeps PASS", CheckSummary.failureText(result(false, "[PASS] a\n"), false), "[PASS] a")

local plain, fixed = CheckSummary.commands(false), CheckSummary.commands(true)
expect("four checks", #plain, 4)
expect("fix adds a first command", #fixed == 5 and fixed[1].args[1] == "src", true)

if failures > 0 then
	process.exit(1)
end
print("[SUMMARY] check tests passed")
