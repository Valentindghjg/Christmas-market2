# CM2-NET3 — Netter employee

Written by: `planner-high` (Opus 5.5, medium), 2026-12-03. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The player can hire a Netter at the lot computer; it carries each sold, un-netted tree to the manual netting machine, nets it and puts it back on its pickup spot, and the Lot Worker then loads only netted trees.

## Source of truth
PRODUCT_SPEC top bullet "Tree netting machine"; DECISION_LOG 2026-11-30 "tree netting machine" (ruling 3, PROVISIONAL Netter hire $1,500, energy as the Lot Worker, counts toward the HQ employee capacity); backlog CM2-NET3 (a)-(e); `docs/plans/CM2-NET1.md` (lock, `staffNetBegin/Finish`, Amendments 1-2); GameConfig comment "No wages: staff cost only the one-time hire" (CM2-25/26) stays.

## Implementer tier
Tier: L. Reason: persisted staff role (optional save field), money debit on hire, atomic order claims shared with players and the Lot Worker.

## Skill checks
- data: no schema bump; `staff.Netter`/`staffEnergy.Netter` are optional (nil = 0 hired / full energy); older and newer builds both load the save; validate rejects bad values when present.
- networking/security: `Employee.Hire` payload stays exactly `{ employeeId }`; the server checks unknown id, `AlreadyHired`, capacity, cash; one debit; replayed `requestId` returns the recorded reply (existing envelope).
- concurrency: claims run inside the company critical section (`CustomerOrderService.carry`); a carried order is never claimed twice; no yield inside `withLive` callbacks.
- npc-ai: every Netter state times out; a claimed order is released on despawn, give-up or tiredness before the machine; the machine lock is cleared with it.
- luau: `--!strict`; new public params are optional and trailing, so NET1 callers stay valid.
- gui/localization: label ≤ 3 words, hint ≤ 6; en + de keys; no new image asset.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | step 1 |
| `src/shared/Staff.lua` | Change | step 2 (`carrierOf`, appended at the end) |
| `src/shared/BusinessState.lua` | Change | step 3 (`validStaff` only) |
| `src/shared/Protocol.lua` | Change | step 4 |
| `src/shared/Localization.lua`, `src/shared/UiTheme.lua` | Change | step 9 |
| `src/server/Services/EmployeeService.lua` | Change | step 5 |
| `src/server/Services/CompanyStaff.lua`, `CompanyNetting.lua` | Change | step 6 |
| `src/server/Services/StaffNpcService.lua` | Change | step 7 |
| `src/client/LotManagerTabs/EmployeesTab.lua` | Change | step 9 |
| `tests/studio/Cases/{StaffNpcService,CompanyStateService,BusinessState,Protocol,GameConfig,Staff}_Test.lua` | Change | Tests |
| `tests/studio/Playtest/Steps/Netting.lua`, `Steps/Staff.lua` | Change | step 93, step 48 |
| `docs/GAME_DESIGN.md` §6, `docs/TEST_PLAN.md` STF-03 + step 93 row, `docs/DECISION_LOG.md` | Change | step 10 |

**Shared with earlier plans** (ONB4 in test, ONB5, ONB7, DECO1, DECO3): `GameConfig`, `Localization`, `Protocol`, `BusinessState`, `Staff.lua` (DECO3 changes `checkBreakArea`), `UiTheme` (ONB4), `GameConfig_Test`, `Protocol_Test`, `BusinessState_Test`, `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md`. Not disjoint: **run after DECO3 lands on `main`** (pull first). Keep every addition in its own block marked `-- CM2-NET3` (new entries appended after the NET1 or DECO3 lines, never edits inside their blocks). `RunPlaytest.lua` and `StudioTestService.lua` need no change.

## Data and config
1. **GameConfig** (all PROVISIONAL, DECISION_LOG 2026-11-30):
   - `GameConfig.Employees.Netter = { hireCost = 1500, role = "NettingTrees", maxCount = 1, evidence = GameConfig.Evidence.Provisional }` (after `LotWorker`; no `requiredHqTier`).
   - `GameConfig.Staff.Roles = { "Cashier", "LotWorker", "LotManager", "Netter" }` (index = rest seat; Netter = 4); `WorkingRoles = { "Cashier", "LotWorker", "Netter" }`; `OptionalRoles = { Netter = true }` (comment: saved only once hired or refilled; nil = 0 hired, full energy; no schema bump, CM2-NET3).
   - `NetterCarrierUserId = -999998` (below `CarrierUserId` 0; comment: never a live UserId, Studio player -1..-8, `CompanyNetting.TEST_HOLDER` -999999 or the playtest shadows).
   - `MaxPerPlot = 4`, `MaxPerServer = 24` (6 plots × 4; the existing consistency test asserts both formulas).
   - `BreakArea.Logs` append `{ x = 0, z = -2.4 }`; `BreakArea.RestPoints` append `{ x = 0, z = -3.6 }`.
   - `Uniform.Beanie.Netter = { 72, 112, 168 }` (winter blue, distinct from the other three).
   - The Netter's post is `Staff.NettingApproach` (no new key).
   - Save: `staff.Netter` integer 0..1 or nil; `staffEnergy.Netter` integer 0..`Energy.Max` or nil. `BusinessState.new()` and every migration stay unchanged (`Staff.newEnergy()` already fills Netter energy from `Roles`).

## Steps
2. **Staff.lua**: `Staff.carrierOf(role: string?): number` = `Config.NetterCarrierUserId` when `role == "Netter"`, else `Config.CarrierUserId`. `restPoint` needs no change (index 4).
3. **BusinessState.validStaff**: inside the role loop, when `GameConfig.Staff.OptionalRoles[role]` and the value is nil, treat count as 0 and energy as `Energy.Max`; all other checks unchanged (a present value must be a whole number in range).
4. **Protocol** `EmployeeHire` validation: also accept `employeeId == "Netter"`.
5. **EmployeeService.hire**: `AlreadyHired` check reads `(state.staff[employeeId] or 0) >= 1`; rest unchanged (capacity counts the Netter through `hiredCount`; debit, `staff.Netter = 1`, energy Max, `EmployeeHired` record).
6. **CompanyStaff / CompanyNetting** (optional trailing params; nil keeps NET1 behaviour):
   - `staffPeekOrder(companyId, filter: string?)`: `nil`/`"any"` as today; `"netted"` skips orders with `netStage ~= "netted"`; `"unnetted"` skips netted ones. Oldest uncarried order among the rest.
   - `staffClaimOrder(companyId, orderNumber, role: string?)`: carrier = `Staff.carrierOf(role)`; when `role == "Netter"` and the order exists with `netStage == "netted"` → `false, "AlreadyNetted"` before `carry`. `carry` keeps `AlreadyCarried`/`HandsFull`.
   - `staffReleaseOrder(companyId, orderNumber, role: string?)`: carrier `Staff.carrierOf(role)` for the release and `clearLockFor`.
   - `CompanyNetting.staffNetBegin(companyId, orderNumber, role: string?)`, `staffNetFinish(companyId, orderNumber, role: string?)`: holder/carrier `Staff.carrierOf(role)`; NET1 method `"manual"` unchanged. Header comment: "Lot Worker or Netter".
   - `staffLoadOrder` unchanged (Lot Worker only).
7. **StaffNpcService** (Lot Worker paths unchanged unless stated):
   - `Fsm.CarryingToPickup = { timeout = Npc.LegTimeoutSeconds, leg = true }`; `UI_STATUS.CarryingToPickup = "Working"`.
   - `postOf("Netter")` = `nettingApproach()`; `postFacing("Netter")` = `{ x = Machine.x, z = Machine.z }`.
   - Records get `netterHired: boolean`: set in `_spawn` from `view.hired.Netter == true` and refreshed in `tick` step 2 for every kept record.
   - `_nextJob`: role `"Netter"` → `_nextNetJob`. Lot Worker: `staffPeekOrder(companyId, if record.netterHired then "netted" else nil)`; restock unchanged.
   - `_nextNetJob(record, now): boolean`: tired → `_toBreak`, true; `staffPeekOrder(companyId, "unnetted")` → `record.job = { kind = "Net", orderNumber, space = parkingSpace, sizeId, speciesId, netted = false, claimed = false, netSince = nil }`, walk `WalkingToPickup` to `Staff.pickupApproach(space)`, true; else false (no restock).
   - `STEP.WalkingToPickup`: Netter tired on arrival → `_afterJob` (nothing claimed). Claim with `staffClaimOrder(companyId, n, record.role)`; on ok → `holdTree(..., false)`, walk `CarryingToMachine` (Netter always; Lot Worker as today).
   - `STEP.CarryingToMachine`: Netter tired (`Staff.isTired`) → `staffReleaseOrder(companyId, n, "Netter")`, `claimed = false`, `_afterJob`; else as today.
   - `STEP.Netting`: `staffNetBegin/staffNetFinish/staffReleaseOrder` pass `record.role`. After a successful finish: Netter → `holdTree(..., true)`, walk `CarryingToPickup` to `Staff.pickupApproach(job.space)`; Lot Worker → `CarryingToCar` as today.
   - `STEP.CarryingToPickup`: on `_legDone` → `staffReleaseOrder(companyId, n, "Netter")` (the tree reappears netted on its spot via the orders notify), `claimed = false`, `_afterJob`.
   - `_remove`: release when `(job.kind == "Load" or job.kind == "Net") and job.claimed`, passing `record.role`.
   - `spawnLoad` keeps cycling `WorkingRoles` (now 3 roles); module header comment names the Netter.
8. **No change** to `CompanyStateService`, `StudioTestService`, `main.server`, `StaffNpcWorld`; `NpcLook.forStaff` picks `Beanie.Netter`, `Seat_4` comes from `Logs`. If any of them turns out to need a change: stop and report.
9. **UI**:
   - `EmployeesTab` `ROLES = { "Cashier", "LotWorker", "Netter", "LotManager" }` (card order; summary rows stay in `Staff.Roles` order).
   - `UiTheme.StaffIcons.Netter = "staffworker"` (reuses the illustrated worker icon; no new asset, no owner step).
   - Localization en / de: `staffNetter` "Netter" / "Einnetzer"; `staffNetterRole` "Nets sold trees." / "Netzt verkaufte Bäume ein.".
10. **Docs**: GAME_DESIGN §6 one bullet (Netter: $1,500 PROVISIONAL one-time, no wages, counts toward capacity, seat 4, blue beanie, nets un-netted orders and puts them back; Lot Worker loads only netted orders while a Netter is hired). TEST_PLAN: STF-03 appends the Netter cases; a row for step `93 NET_NETTER`. DECISION_LOG: "2026-12-03 planner: CM2-NET3 rulings" = optional save fields instead of a schema number, carrier id -999998, release when tired before the machine, worker icon reused, Lot Worker filter while hired.

## Tests (headless)
Expected test delta: **+16 passed / +16 run** on the count after DECO3 lands. Allowed edits to existing tests: `StaffNpcService_Test` leg-state count 7 → **8** (`CarryingToPickup`); nothing else; any other failing existing test: stop and report.

| Test case file | Test name | Asserts |
|---|---|---|
| StaffNpcService_Test | netter nets a sold tree and puts it back | only Netter hired, `addOrder(h, …, false)`: states WalkingToPickup → CarryingToMachine → Netting → CarryingToPickup → Idle/WalkingToPost; order `netted`/`manual`, `carriedBy` nil, expiresAt +15 once, `staffNetFinish` once |
| StaffNpcService_Test | lot worker waits for the netter | Netter + Lot Worker: the Lot Worker never holds the order while un-netted, never enters CarryingToMachine; order loaded once after netting (one review) |
| StaffNpcService_Test | netter claim is atomic | after the Netter's claim: player `Order.Carry` → `AlreadyCarried`; `staffClaimOrder(A, n)` (Lot Worker) → `AlreadyCarried`; `carriedBy` = `NetterCarrierUserId` |
| StaffNpcService_Test | netter skips netted and carried orders | `staffPeekOrder(A, "unnetted")` skips netted and carried; `staffClaimOrder(A, n, "Netter")` on a netted order → `AlreadyNetted`, state unchanged |
| StaffNpcService_Test | netter releases on despawn | `setStaffForTest(A, "Netter", 0)` while carrying → `carriedBy` nil, `netLock` nil |
| StaffNpcService_Test | netter releases when tired before the machine | energy `TiredAt` in CarryingToMachine → released, state WalkingToBreak |
| StaffNpcService_Test | no double netting | player B `netHoldBegin` during the Netter's hold → `MachineBusy`; expiresAt +15 once; a second `staffNetFinish(A, n, "Netter")` → ok, no change |
| StaffNpcService_Test | netter rests at seat 4 | tired Netter rests at `Staff.restPoint(area, "Netter")` |
| StaffNpcService_Test | netter round trip of staff state | `getStaffView(A).hired.Netter` false without the key, true after hire; `setStaffEnergy` stores Netter energy as a whole number |
| CompanyStateService_Test | Employee.Hire Netter debits once | cash −1500, `staff.Netter` 1, energy 100, `EmployeeHired` record; same requestId → same reply, cash unchanged; new request → `AlreadyHired`; Cashier + Lot Worker hired at HQ 1 → `EmployeeCapacity` |
| CompanyStateService_Test | summary lists the Netter | `staff.roles` 4 rows in `Staff.Roles` order, Netter `hireCost` 1500, `locked` false |
| BusinessState_Test | optional netter fields | state without `Netter` keys valid; `staff.Netter` 2, 1.5, -1 or `staffEnergy.Netter` 101 → invalid |
| BusinessState_Test | netter survives a save round trip | `deepCopy` of a valid state with Netter 1 / energy 40 → `migrate` → same values, `validate` true |
| Protocol_Test | Employee.Hire accepts the Netter | `{ employeeId = "Netter" }` ok; `"netter"`, extra key → `UnknownEmployee` |
| GameConfig_Test | netter config | Employees.Netter 1500/1/no tier/Provisional; `NetterCarrierUserId` ≠ `CarrierUserId`, ≠ -999999, < -8; Netter in `WorkingRoles` and `OptionalRoles`; Beanie.Netter differs from the other three |
| Staff_Test | carrier and seat of the netter | `carrierOf("Netter")` = -999998, `carrierOf("LotWorker")`/`carrierOf(nil)` = 0; rest point 4 inside the break-area box and ≥ 2 studs from seats 1-3 |

## Playtest (Studio, via playtester)
**Studio now** (money, save field, staff AI on the core loop): the **full run** plus the steps below (core-loop change, as NET1).
1. `93 NET_NETTER` in `Steps/Netting.lua`, `addStep("93", "NET_NETTER", { "46" }, withNpcCleanup(netterStep))`, on the shadow S only:
   (a) fixtures: `setStaff` Netter/LotWorker/Cashier 0, `setProgression { cash = 5000 }`, `setStaff Cashier 1`, `setStaffEnergy Cashier 100`.
   (b) `act(S.userId, "Employee.Hire", { employeeId = "Netter" }, id)` with `id = "net3-" .. ctx.HttpService:GenerateGUID(false)` made once per run → ok, cash 3500; same requestId again → same reply, cash 3500; new requestId → `AlreadyHired`.
   (c) within 20 s `findStaff(S plot, "Netter")` exists with attribute `StaffRole` "Netter"; S's `BreakArea` has `Seat_4`; `Company.GetSummary` for S lists Netter hired.
   (d) `setStaff LotWorker 1`, `setStaffEnergy LotWorker 100`, `setStaffEnergy Netter 100`; `npcVisit { userId = S.userId, profile = 8 }`; sale within `90 + BrowseMaxSeconds` s (as step 46).
   (e) poll every 0.25 s until loaded: the Netter's snapshot entry has `job == "Net"` and `orderNumber == N` at least once; while order N is un-netted no LotWorker entry has `orderNumber == N`; order N becomes `netted` within 60 s of the sale.
   (f) order N loaded within 90 s of the sale (`loadedOrders` +1, `reviews.count` +1, `missedPickups` unchanged).
   (g) cleanup: `setStaff` Netter, LotWorker, Cashier 0; no `Staff_*` left within 3 s.
2. Step `48 EMPLOYEES_TAB`: `ROLE_ORDER = { "Cashier", "LotWorker", "LotManager", "Netter" }`, message "expected 4"; client check by the playtester: four cards in the order Cashier, Lot Worker, Netter, Lot Manager; the Netter card shows the worker icon, "Netter", "$1,500" and Hire; phone-size `probe` 0 problems.
3. Report PASS/FAIL per step; full run count = previous full count + 1.

## Acceptance
- Checks: `lune run tools/check.luau` PASS, tests = count after DECO3 **+16 passed / +16 run**; `lune run tests/tools/ui_scan.luau` 0 hits.
- Backlog (a)-(e): Netter hire $1,500 through `Employee.Hire`, capacity, energy, beanie, seat 4, Employees card; atomic claim (`AlreadyCarried`), net, put back; Lot Worker loads only netted orders while a Netter is hired; headless claim/release/no double netting/round trip; Studio step 93 and 48 PASS, full run PASS.
- On `main` only if done and green before the freeze (Sun 2026-12-06 ~12:00 CET), else `wip/CM2-NET3`.

## Out of scope
Electric machine, input rack and "Drop tree" (NET4 adds the Netter's electric branch), wages, own Netter icon art, firing staff from the UI, Lot Manager AI.

## Amendment 1 (2026-12-03, implementer report at 1227/1230)
1. **Allowed value edits** (caused by this plan): `StaffNpcService_Test` "the server budget caps staff" `MaxPerPlot` 3 → 4; `CompanySummaryProtocol_Test` `#staff.roles` 3 → 4; `UiTheme_Test` "batch 3 icon maps" `staffCount` 3 → 4. No other existing test edits.
2. **Step 47 risk, server-side fix**: in `BusinessState.migrate`, current-version block, right after `BusinessState.clearCarried(state)` add (marked `-- CM2-NET3`): when `state.staffEnergy` is a table, every role in `GameConfig.Staff.OptionalRoles` whose `staffEnergy[role]` is nil gets `GameConfig.Staff.Energy.Max`. `staff.Netter` stays nil (count stays optional). It runs on every load, needs no revision or dirty flag, and is idempotent. Step 47 stays unchanged. The BusinessState_Test "optional netter fields" test also asserts this: a state without `staffEnergy.Netter` → `migrate` → energy 100, `staff.Netter` nil, a second `migrate` returns the same values. No new test, so the delta stays at **+16**: `check.luau` expected **1230/1230**.
3. **Implementer decisions accepted**: a replayed hire returns the existing `DuplicateRequest` reply with `previousResult` "Success" and the cash is unchanged (step 93(b) expects exactly that); finish counter 2 in "no double netting"; EmployeesTab summary lines follow the card order; step 93 measures the netted time from the first poll that sees `netted`.
4. **DECISION_LOG text** (the reviewer adds it as one entry): "2026-12-03 — planner: CM2-NET3 Netter rulings. (1) No schema number: `staff.Netter` and `staffEnergy.Netter` are optional (nil = not hired / full energy); every load fills a missing optional energy with Max, so older saves and older builds keep loading. (2) The Netter carries with its own carrier id -999998 (Lot Worker 0, test holder -999999), so claims stay atomic against players and the Lot Worker (`AlreadyCarried`); it refuses netted orders (`AlreadyNetted`). (3) It releases its order on despawn, on give-up at the machine and when tired before reaching the machine. (4) While a Netter is hired the Lot Worker loads only netted orders. (5) Hire $1,500 PROVISIONAL, one-time, no wages; counts toward the HQ capacity; seat 4, blue beanie; the Employees card reuses the worker icon (no new asset). (6) A replayed hire returns `DuplicateRequest` with the earlier result and debits nothing."

## Amendment 2 (2026-12-03, Studio smoke 16/17, full 92/97)
**Causes** (found in the implementer's tree):
- `93` hires the Netter in (b) **before** the `Seat_4` check in (c). The check fails because CM2-BREAKART clones `Props/BreakCampfire` (attribute `BreakArt` true: benches and a stool, no `Seat_N` parts; only the procedural fallback builds `Seat_1..N` from `Logs`). The failed step skips cleanup (g), so S's save keeps `staff.Netter = 1`, and that save persists across Play sessions.
- In the next full run that leaked Netter claims and nets S's orders (carrier -999998, `expiresAt` +15). That breaks 15 ISOLATION_LOAD (shadow order changed) and 16/52 (orders still open after the clock advance). 47 only zeroes Cashier and Lot Worker, so `Staff_Netter` stays. Nothing claims orders on a save without a hired Netter: `getStaffView.hired.Netter` is false there.
- 48 is a real PASS: "0 / 3 hired" is `hiredCount / capacity`, not the role count (4 roles checked).

**Fixes** (test code only; no `src/` change):
1. `Steps/Netting.lua` `netterStep`: split into `netterBody()` and `netterCleanup()` (today's (g)). The step runs `local ok, err = pcall(netterBody)`, then always `netterCleanup()`, then `if not ok then error(err, 0) end`.
2. (c) seat: `Seat_4` is checked only when `BreakArea:GetAttribute("BreakArt") ~= true` (same rule as step 45). Both cases add (c2): `setStaffEnergy Netter 21` → within 30 s the snapshot's Netter state is `Resting` and its root is within 2 studs of `Staff.restPoint(snap(S.userId).breakArea, "Netter")`; then (d) sets energy 100 as planned.
3. `Support/Fixtures.lua`: `shadowJoin` also calls `setStaff { employeeId = "Netter", count = 0 }` after the Lot Worker line (this clears the already leaked save on the next run, so no owner step is needed). `resetPlayerStaff` loops `{ "LotWorker", "Cashier", "Netter" }` and updates its comment.
4. `Steps/Staff.lua` step 47: also `setStaff Netter 0` before the `Staff_*` check (beside lines 404-405). Step 48 detail appends `", %d roles"` with `#staff.roles`.
5. Update the header comments of the three files. Headless count is unchanged: **1230/1230**.

**Rerun**: `check.luau` 1230/1230; Studio smoke **17/17**; then steps 47, 48, 93, 15, 16, 52 PASS; then the full run **97/97** (same step count as before). If 15, 16 or 52 still fail after S's Netter is 0, stop and report the snapshot's `staff` and S's staff records: that would be a real leak in `StaffNpcService`.
