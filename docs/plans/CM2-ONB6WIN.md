# CM2-ONB6WIN — Welcome-gift window follows the moved ad

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

**Run order:** start only after CM2-NET1 has landed on `main` (NET1 also edits `src/shared/GameConfig.lua`). In `GameConfig.lua` change only the two `WelcomeGift` lines named below; never touch NET1's blocks or anything else in that file.

## Goal
The welcome gift (`AdventSnowman`, once per player) goes to players whose first join falls in the moved ad window, Sun 2026-12-06 20:00 UTC (inclusive) to Thu 2026-12-10 08:00 UTC (exclusive), instead of the dropped Fri 12-04 to Sun 12-06 window.

## Source of truth
- DECISION_LOG 2026-12-02 "one release before the ad (Sun 2026-12-06), ad moved to 12-06 to 12-10", point (2); the note "Window moved the same day" under "welcome-gift trigger".
- PRODUCT_SPEC top bullet "Welcome gift trigger" (already names the new window).
- `docs/plans/CM2-ONB6.md` Amendment 1 (window semantics, once guard, eligibility, step 87). Backlog entry CM2-ONB6WIN (a)/(b).

## Implementer tier
Tier: L. Reason: owner-set tier; the values gate a grant into the save's decor crate (inventory), so a wrong edge grants or refuses items.

## Skill checks
- roblox-server-data / roblox-security: the grant stays server-only, once-guarded by `welcomeGiftAt`; no new remote, no client-supplied time; eligibility logic is not touched.
- roblox-luau-core: times stay integer Unix seconds compared with server `os.time()`; never `os.date`/`os.time(table)` (Roblox and Lune time zones differ).
- roblox-tooling: `stylua --check`, `selene` and headless tests run through `lune run tools/check.luau`; the gate is the parsed pass count, not the exit code.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `WelcomeGift.StartUtc`, `WelcomeGift.EndUtc` and their comments only |
| `tests/studio/Cases/WelcomeGift_Test.lua` | Change | expected window constants, test name, guard sample |
| `tests/studio/Cases/SaveProfile_Test.lua` | Change | `welcomeGiftAt` sample value |
| `tests/studio/Playtest/Steps/WelcomeGift.lua` | Change | `WINDOW_START`, `WINDOW_END`, header and inline comments |
| `docs/plans/CM2-ONB6.md` | Change | dated note under Amendment 1 |
| `docs/CLAUDE_BACKLOG.md` | Change | CM2-ONB6 "Studio-Test ausstehend" trigger; tick CM2-ONB6WIN after Studio PASS |
| `docs/BACKLOG_INDEX.md` | Change | remove row 1 when ticked (index rule) |
| `docs/PROGRESS.md` | Change | entry with check and Studio results |

Not changed: `src/shared/WelcomeGift.lua`, `WelcomeGiftService.lua`, `SaveSlotService.lua`, `SaveProfile.lua`, `StudioTestService.lua`, `RunPlaytest.lua`, `WelcomeGiftService_Test.lua` (it reads the window from `GameConfig`), save schema, Localization.

## Data and config
| Key | Old | New | Tag |
|---|---|---|---|
| `GameConfig.WelcomeGift.StartUtc` | 1796414400 | **1796587200** (2026-12-06 20:00 UTC = Sun 21:00 CET, inclusive) | OWNER DECIDED |
| `GameConfig.WelcomeGift.EndUtc` | 1796587200 | **1796889600** (2026-12-10 08:00 UTC = Thu 09:00 CET, exclusive) | OWNER DECIDED |

Check: 1796889600 − 1796587200 = 302400 s = 84 h = Sun 20:00 → Thu 08:00 UTC. CET = UTC+1 in December. The ad ends Thu 08:59 CET; the window runs to 09:00 CET (owner value, keep it).

Exact new lines (indentation: one tab, as today):
```lua
	StartUtc = 1796587200, -- OWNER DECIDED (CM2-ONB6WIN, "one release before the ad" 2026-12-02): Sun 2026-12-06 21:00 CET = 20:00 UTC, inclusive
	EndUtc = 1796889600, -- OWNER DECIDED (CM2-ONB6WIN, "one release before the ad" 2026-12-02): Thu 2026-12-10 09:00 CET = 08:00 UTC, exclusive
```
`DecorId` and `NoticeKey` stay. If StyLua's column limit wraps these, run `stylua` and keep its output.

No save schema change, no migration (schema numbers reserved for NET1/DECO3/COCOA1 are untouched).

## Steps
1. Confirm CM2-NET1 is on `main` (`git log --oneline -5` shows its commit) and the tree is clean apart from your own work; then pull.
2. `src/shared/GameConfig.lua`: replace the two lines `StartUtc = 1796414400, …` and `EndUtc = 1796587200, …` in `GameConfig.WelcomeGift` with the lines above. Nothing else in the file.
3. `tests/studio/Cases/WelcomeGift_Test.lua`, test "window constants…":
   - rename to `"window constants are Dec 6 20:00 and Dec 10 08:00 UTC"`;
   - `expect.equal(START, AdventCalendar.utcTime(2026, 12, 6, 20))`, `expect.equal(END, AdventCalendar.utcTime(2026, 12, 10, 8))`;
   - `expect.equal(START, 1796587200)`, `expect.equal(END, 1796889600)`; the `DecorItems` line stays.
   - test "isGuard accepts…": sample list `{ 0, 1796587200 }`.
   All other tests in the file are relative to START/END; leave them.
4. `tests/studio/Cases/SaveProfile_Test.lua` (test "a v2 profile without welcomeGiftAt validates"): `{ 0, 1796414400 }` → `{ 0, 1796587200 }`.
5. `tests/studio/Playtest/Steps/WelcomeGift.lua`:
   - `local WINDOW_START = 1796587200`, `local WINDOW_END = 1796889600`;
   - comment above them: `-- GameConfig.WelcomeGift.StartUtc / EndUtc (2026-12-06 20:00 and 2026-12-10 08:00 UTC; CM2-ONB6WIN).`;
   - header: "window start 1796414400" → "window start 1796587200"; "window end 1796587200 and at the start - 1 (1796414399)" → "window end 1796889600 and at the start - 1 (1796587199)". Step ID 87, sub-steps and logic unchanged.
6. `grep -rn "1796414400\|1796414399" src tests` must print nothing.
7. `docs/plans/CM2-ONB6.md`: append at the end of the "Amendment 1" section (before the next `##` heading) one line: `- **2026-12-02 (CM2-ONB6WIN):** the window moved with the ad to [1796587200, 1796889600) = [2026-12-06 20:00 UTC, 2026-12-10 08:00 UTC); values in this plan that name 1796414400/1796587200 are historical. Trigger, gift, once guard and eligibility unchanged.`
8. `docs/CLAUDE_BACKLOG.md` line of **CM2-ONB6** in "Studio-Test ausstehend": `welcomeGiftFirstJoin {at=1796414400}` → `welcomeGiftFirstJoin {at=1796587200}`. Update the index queue line if it quotes the trigger.
9. Run checks (below). Hand to the playtester for the Studio run (below). After PASS: tick CM2-ONB6WIN in the backlog, remove its row from `docs/BACKLOG_INDEX.md` (renumber), add a `docs/PROGRESS.md` entry with the check count and Studio result.

## Tests (headless)
No new and no removed tests: **test count delta 0** (the run count after this task equals the count on `main` after NET1).
| Test case file | Test name | Asserts |
|---|---|---|
| `WelcomeGift_Test.lua` | window constants are Dec 6 20:00 and Dec 10 08:00 UTC | START/END equal `utcTime` values and the literals 1796587200 / 1796889600; DecorId in Advent decor |
| `WelcomeGift_Test.lua` | start inclusive / end exclusive / start − 1 / legacy / guard / override | unchanged, now on the new edges |
| `WelcomeGift_Test.lua` | isGuard accepts nil and whole numbers >= 0 only | sample 1796587200 |
| `SaveProfile_Test.lua` | a v2 profile without welcomeGiftAt validates | sample 1796587200; VERSION still 2 |
| `WelcomeGiftService_Test.lua` | all | unchanged file, PASS on the new config |

If any test outside these files fails because of the new window, stop and report (do not edit it).

## Playtest (Studio, via playtester) — now (gift grant)
Run with the smoke run on the build with this change synced through Rojo.
1. Setup: Studio play session, Rojo synced; `runPlaytest {mode="smoke"}` PASS.
2. `runPlaytest {mode="full", only={"87"}}` (with its need 03) → PASS: (1) first join `at=1796587200` → within 10 s `decorInventory.AdventSnowman` +1, cash and reputation unchanged; (2) `welcomeGiftTry` → `AlreadyGranted`, count unchanged; (3) `flush` + `rejoin` → count unchanged after 5 s; (4) `at=1796889600` and `at=1796587199` → `NotEligible`, count unchanged; (5) override and guard cleared.
3. Record both results in PROGRESS (BLOCKED with the precise cause if Studio cannot run; then the task stays open and goes to "Studio-Test ausstehend").

## Acceptance
- Checks: `lune run tools/check.luau` PASS (stylua --check, selene, headless tests, rojo build); expected count `<N>/<N>` with N = the count on `main` after NET1 (delta 0).
- (a) `GameConfig.WelcomeGift.StartUtc == 1796587200`, `EndUtc == 1796889600`, comments name the owner decision; `grep -rn "1796414400\|1796414399" src tests` finds nothing; only these two lines changed in `GameConfig.lua`.
- (b) Studio step 87 rerun PASS plus smoke PASS, recorded in PROGRESS.
- Docs: ONB6 plan note, backlog trigger, index row, PROGRESS updated in the same commit series.

## Out of scope
Eligibility rules, once guard, legacy rule, gift item, toast, save schema, Studio test hooks; EventConfig Advent windows; any NET1 change; the RC10 run itself.
