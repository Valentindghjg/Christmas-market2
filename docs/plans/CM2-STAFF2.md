# CM2-STAFF2 — Two all-round Lot Workers, more staff earlier

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The player can hire a second Lot Worker ("Lot Worker 2") and, thanks to one more employee slot on HQ tiers 1 and 2, earlier. Both Lot Workers do every lot job (load cars, net sold trees, restock sold spots from the bays) and never take the same job.

## Source of truth
- DECISION_LOG 2026-12-03 "drop language switch … two Lot Workers before release" R2, R3 (OWNER DECIDED; „einbetten" = net trees).
- Backlog entry CM2-STAFF2 (Gate C), accept (a)–(e).
- Builds on CM2-35a (schema 29, committed first). GAME_DESIGN staff lines 49–55; `docs/plans/CM2-NET3.md` (optional-role pattern).

## Implementer tier
Tier: L. Reason: money on hire, save shape (validated staff fields) and staff job concurrency.

## Rulings (planner-high, record in DECISION_LOG, see Step 12)
| # | Ruling | Why |
|---|---|---|
| R1 | The 2nd Lot Worker is its own catalog entry `LotWorker2` (maxCount 1, role key everywhere), not `LotWorker.maxCount = 2`. | Every role-keyed table (staff, staffEnergy, live status, NPC id `companyId\|LotWorker2`, seat, carrier ID, model `Staff_LotWorker2`) works unchanged; same pattern as the Netter. |
| R2 | **No schema bump** (stays 29). `staff.LotWorker2` and `staffEnergy.LotWorker2` are optional (nil = not hired, full energy), via `Staff.OptionalRoles`. | Every schema-29 save is valid under the new rules; the load normalize already fills missing optional energy. A pre-STAFF2 server that meets a save with `LotWorker2 = 1` fails `validate` → `MigrationFailed` → `LoadFailed`, nothing overwritten (same outcome a bump gives). NET3 precedent. |
| R3 | Hire cost $2,400 PROVISIONAL; no prerequisite (it can be hired before Lot Worker 1). | 4/3 of the first; below HQ 2 ($2,500). No new refusal code needed. |
| R4 | `employeeCapacity`: tier 1 (Sales Tent) 2 → **3**, tier 2 3 → **4**, both OWNER DECIDED (DECISION_LOG 2026-12-03 R3); tiers 3 (5) and 4 (6) unchanged (5 hires total incl. the HQ-4 Lot Manager fit). | "More staff earlier." |
| R5 | Netting: a Lot Worker (either) nets as today when no Netter is hired (manual machine; electric → input rack). While a Netter is hired both Lot Workers keep the NET3 split (load only netted). | Owner case (2 workers, no Netter) fully covered; no churn in NET3/NET4 tests and step 93 before the freeze. Netter stays hireable, no refund/removal. |
| R6 | Job exclusivity: carriers are distinct (`LotWorker2` carrier ID **-999997**); the director additionally skips orders and sold spots another record of the same company already targets. | Shared carrier 0 would let LW2 "re-claim" LW1's order (`carry` returns true for the same carrier) and hit `HandsFull`. Director skip avoids double walks; the transactions stay the authority. |
| R7 | Rest: stand-to-rest at a 5th rest point `{ x = 2.6, z = 2.6 }` (area frame); no log, no seat model, `Logs` stays 4. | Staff stand when resting (no sit pose); no MODEL part; CM2-BREAKART2 may add a 5th log later. |
| R8 | Post: `LotWorker2Post = { x = 24, z = 5 }`, same facing as Lot Worker 1. | Clear of every KeepClear box; avoids stacking on (26, 5). |
| R9 | `Staff.MaxPerPlot` 4 → 5, `MaxPerServer` 24 → 30 (= 6 plots × 5). | Room for all 4 working roles + equals `#Staff.Roles` (config test). |

## Skill checks
- data: no schema bump; prove old saves validate and round-trip (R2); never a partial write on refusal.
- security/networking: `Employee.Hire` stays server-only; whitelist `LotWorker2` in `Protocol`; idempotent via the request ledger (`DuplicateRequest`); cash debited exactly once inside the critical section.
- npc-ai: staff FSM unchanged; every leg keeps its timeout; a removed record releases its claim (`_remove` already passes `record.role`).
- performance: staff budget 30 per server; no new per-tick allocations beyond one small skip table per idle record.
- localization/gui: text only through `Localization` keys (en + de), kid-simple; the new card reuses the card builder.
- collaboration: rulings recorded (Step 12); hire cost PROVISIONAL, capacities OWNER DECIDED.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | Employees.LotWorker2, Staff tables, HQ capacities |
| `src/shared/Staff.lua` | Change | `carrierOf("LotWorker2")` |
| `src/shared/Protocol.lua` | Change | whitelist `LotWorker2` |
| `src/shared/Localization.lua` | Change | 2 new keys + 1 changed, en + de |
| `src/shared/UiTheme.lua` | Change | `StaffIcons.LotWorker2 = "staffworker"` |
| `src/server/Services/CompanyStaff.lua` | Change | peek skips, `staffLoadOrder` role |
| `src/server/Services/StaffNpcService.lua` | Change | post, skips, load role |
| `src/client/LotManagerTabs/EmployeesTab.lua` | Change | card order |
| tests (see Tests) + `tests/studio/Playtest/Steps/Staff.lua`, `Steps/Netting.lua` | Change | headless + playtest |
| `docs/GAME_DESIGN.md`, `docs/DECISION_LOG.md` | Change | staff lines, rulings |

## Data and config
`GameConfig.Employees`: add after `LotWorker`
`LotWorker2 = { hireCost = 2400, role = "DeliveryStockingLoading", maxCount = 1, evidence = GameConfig.Evidence.Provisional }` with comment `-- CM2-STAFF2: the second all-round Lot Worker; cost PROVISIONAL (DECISION_LOG 2026-12-03).` `LotWorker.maxCount` stays 1.

`GameConfig.Staff`:
- `Roles = { "Cashier", "LotWorker", "LotManager", "Netter", "LotWorker2" }` (index = rest point)
- `WorkingRoles = { "Cashier", "LotWorker", "Netter", "LotWorker2" }`
- `OptionalRoles = { Netter = true, LotWorker2 = true }`
- `LotWorker2CarrierUserId = -999997` (comment: never a live UserId, Studio players, TEST_HOLDER -999999, Netter -999998 or shadows)
- `MaxPerPlot = 5`, `MaxPerServer = 30, -- = 6 plots x 5`
- `LotWorker2Post = { x = 24, z = 5 }, -- CM2-STAFF2; faces { x = 0, z = 5 }`
- `BreakArea.RestPoints` append `{ x = 2.6, z = 2.6 }` (comment: 5th: CM2-STAFF2, standing, no log); `Logs` unchanged (4).
- `Uniform.Beanie.LotWorker2 = { 170, 46, 46 }` (same red as Lot Worker).

`GameConfig.Progression.HQ.tiers`: tier 1 `employeeCapacity = 3, -- OWNER DECIDED 2026-12-03 (CM2-STAFF2; reference 2)`, tier 2 `employeeCapacity = 4, -- OWNER DECIDED 2026-12-03 (CM2-STAFF2; reference 3)`.

Save: no schema change (R2). `BusinessState.new` stays `staff = { Cashier = 0, LotWorker = 0, LotManager = 0 }`; `Staff.newEnergy()` now also yields `LotWorker2 = 100`. `validStaff` and the load normalize need no code change (they iterate `Staff.Roles` / `OptionalRoles`); verify by test.

## Steps
1. `Staff.carrierOf(role)`: `if role == "LotWorker2" then return config().LotWorker2CarrierUserId end` before the default.
2. `Protocol.lua` `EmployeeHire` check: add `and request.payload.employeeId ~= "LotWorker2" -- CM2-STAFF2`.
3. `CompanyStaff.lua`:
   - `staffPeekOrder(companyId, filter: string?, skip: { [number]: boolean }?)`: also skip an order when `skip ~= nil and skip[order.orderNumber]`.
   - `staffPeekRestock(companyId, skip: { Spot }?)`: a spot for which `findSpot(skip, spot) ~= nil` is passed over (`index += 1`, never removed, no bay check).
   - `staffLoadOrder(companyId, orderNumber, role: string?)`: carrier `Staff.carrierOf(role)` instead of `StaffConfig.CarrierUserId` (nil → 0, existing callers unchanged).
   - Update the header comment of `summary` ("one row per role", 5 rows).
4. `StaffNpcService.lua`:
   - `postOf`: `if role == "LotWorker2" then return { x = Config.LotWorker2Post.x, z = Config.LotWorker2Post.z } end`. `postFacing` unchanged (default `LOT_WORKER_FACING`).
   - New `StaffNpcService:_targets(record): ({ [number]: boolean }, { any })`: over `self._records`, every other non-load record with the same `companyId` and a `job` table: `job.orderNumber` (kinds `Load`, `Net`) into the set, `job.spot` (kind `Restock`) into the list.
   - `_nextJob` and `_nextNetJob`: call `_targets` once, pass the set to every `staffPeekOrder` and the list to `staffPeekRestock`.
   - `STEP.CarryingToCar`: `self._companies:staffLoadOrder(record.companyId, job.orderNumber, record.role)`.
   - Header comment: two Lot Workers, R5/R6 in one line each.
5. `EmployeeService.lua`: comment of `hiredCount` lists LotWorker2; no logic change (`hire` already handles an absent optional count).
6. `EmployeesTab.lua`: `local ROLES = { "Cashier", "LotWorker", "LotWorker2", "Netter", "LotManager" } -- card order; LotWorker2: CM2-STAFF2`.
7. `Localization.lua` en / de (next to the NET3 keys):
   - new `staffLotWorker2 = "Lot Worker 2"` / `"Platzarbeiter 2"`
   - new `staffLotWorker2Role = "Does every lot job, just like the first Lot Worker."` / `"Macht alle Arbeiten auf dem Platz, genau wie der erste Platzarbeiter."`
   - changed `staffLotWorkerRole = "Stocks trees, nets them and loads customer cars."` / `"Stellt Bäume auf, netzt sie ein und belädt Kundenautos."`
8. `UiTheme.StaffIcons.LotWorker2 = "staffworker" -- CM2-STAFF2`.
9. Existing tests to adjust (no count change): `GameConfig_Test` "staff config is consistent" → `#Logs == 4`, `#RestPoints == #Roles`; `StaffNpcService_Test` line 635 `MaxPerPlot` 5; `Progression_Test` 134/139 → 4 and 3; `EmployeeService_Test` "hiring respects the employee capacity" → capacity 3 / HQ2 4, hire refusal after `Cashier`, `LotManager`, `Netter` = 1 (hiredCount 3); `CompanyStateService_Test` "Employee.Hire Netter debits once" capped part → cash 10000, hire Cashier, LotWorker, LotWorker2 ok, Netter `EmployeeCapacity`, cash 10000 − 5400; "summary lists the Netter" and `CompanySummaryProtocol_Test` → `#roles == 5`, `roles[5]` id `LotWorker2`, hireCost 2400, not hired; `Protocol_Test` (near line 755) `LotWorker2` accepted; `Localization_Test` key list + the two new keys; `NpcPath_Test` line ~342 also checks `LotWorker2Post` outside every obstacle and routable to `NettingApproach`; `NpcLook_Test` `forStaff("LotWorker2").beanie == Uniform.Beanie.LotWorker2`.
10. Playtest `Steps/Staff.lua`: `ROLE_ORDER` = Staff.Roles order (5), failure text uses `#ROLE_ORDER`; step 47 sets `LotWorker2` 0 too; new step 46a (see Playtest); header lines for 46a and 48 ("N / 3 hired", five cards). `Steps/Netting.lua` step 93 (a) zeroes `LotWorker2` as well.
11. `docs/GAME_DESIGN.md`: line 49 "Hiring cashier or lot worker" → "Hiring staff"; line 51 add one sentence: up to two Lot Workers (CM2-STAFF2), each does every lot job and nets sold trees itself when no Netter is hired; they never take the same order or spot; the 2nd rests standing at rest point 5. Line 53: capacities "N = 3 at the Sales Tent, 4 at the Christmas Pavilion (OWNER DECIDED 2026-12-03, reference 2 and 3)", costs list + "Lot Worker 2 $2,400 (PROVISIONAL)". Line 54 Netter: "While a Netter is hired both Lot Workers load only netted orders."
12. `docs/DECISION_LOG.md`: under the 2026-12-03 entry add `- R4 (CM2-STAFF2 plan, planner-high): rulings R1–R9 of docs/plans/CM2-STAFF2.md` with a one-line summary each (≤ 9 lines).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| EmployeeService_Test | the second Lot Worker hires once | cash 2400 → hire `LotWorker2` ok, cash 0, `staff.LotWorker2` 1, energy 100; again `AlreadyHired`, cash 0; fresh HQ-1 state with Cashier, LotWorker, Netter = 1 and cash 5000 → `EmployeeCapacity`, cash 5000, `staff.LotWorker2` nil |
| CompanyStateService_Test | Employee.Hire LotWorker2 debits once | `sharedService(…, 5000)`: ok, cash 2600, spent +2400, history `EmployeeHired`; same request ID → `DuplicateRequest`, `previousResult` "Success", cash 2600; new ID → `AlreadyHired` |
| BusinessState_Test | optional second lot worker fields | nil/nil validates; `staff.LotWorker2` 2, 1.5, −1 invalid; 1 valid; energy 101 invalid; `staff.LotWorker = 2` invalid; migrate fills energy 100, count stays nil; a 29 save with LotWorker 1 + Netter 1 and no LotWorker2 keys migrates with `staff` unchanged and validates |
| BusinessState_Test | two lot workers survive a save round trip | LotWorker 1/35, LotWorker2 1/40 → deep copy → migrate keeps both counts and energies, validates |
| Staff_Test | carrier and seat of the second lot worker | `carrierOf("LotWorker2") == -999997`; carriers of the 4 working roles pairwise distinct; rest point 5 inside the area, ≥ 2 studs from points 1–4 |
| StaffNpcService_Test | two Lot Workers never take the same order | hire LotWorker + LotWorker2, two netted orders; every tick both jobs' `orderNumber`s differ when both set; each record held an order; both loaded within 60 s (`loadedOrders` +2) |
| StaffNpcService_Test | two Lot Workers never take the same sold spot | two sold spots (`sellSpot` plus an inline second sale `sold2` at (−28, 0), visit `visit:2`); every tick the Restock spots differ; `vacated(h)` 0 within 60 s; no two `staff:` placements share x/z |
| StaffNpcService_Test | the second Lot Worker nets and loads alone | only LotWorker2 hired, one un-netted order; the net lock holder is −999997 at some tick; order netted, then loaded within 60 s |
| StaffNpcService_Test | the second Lot Worker rests at rest point 5 | energy 10 via `setEnergyForTest(A, "LotWorker2", 10)` → `Resting` at `Staff.restPoint(area, "LotWorker2")` (samePoint); after `EnergySaveSeconds` `staffEnergy.LotWorker2` saved |

## Playtest (Studio, via playtester)
Runs now (money and save). Smoke run plus steps 46a, 47, 48 (and 93 for the fixture change).
`46a STAFF_TWO_LOT_WORKERS` (needs 46, shadow S; body in pcall, cleanup always, then rethrow):
1. Fixtures: `setStaff` 0 for Cashier, LotWorker, LotWorker2, Netter; S orders 4 Douglas Medium (`orderTrees`), `awaitDelivery`, `placeOne` ×2 (two stay in the bay); `setProgression { cash = 5000 }`; `setStaff` Cashier 1, LotWorker 1; energies 100.
2. `Employee.Hire LotWorker2` (fresh request ID) ok, cash 2600; same ID → `DuplicateRequest`, cash 2600; new ID → `AlreadyHired`.
3. `Staff_LotWorker2` with `StaffRole` "LotWorker2" within 20 s; summary row 5 hired.
4. `setStaffEnergy LotWorker 21` → LotWorker `Resting` within 30 s. One customer (profile 8) buys order N: LotWorker2's `staffSnapshot` entry holds N, N netted (manual machine, no Netter) and loaded within 90 s (`loadedOrders` +1, `missedPickups` unchanged); a new `staff:` placement on the sold spot within 90 s and bay Medium −1.
5. LotWorker energy 100; two customers buy; at every 0.5 s poll no two S staff entries share an `orderNumber`; both loaded within 120 s.
6. `setStaffEnergy LotWorker2 21` → `Resting` within 30 s, root within 2 studs of `Staff.restPoint(area, "LotWorker2")`; back to a working state with energy ≥ 99 within 90 s.
7. Cleanup: `setStaff` 0 for LotWorker2, LotWorker, Cashier; no `Staff_*` within 3 s.
Step 48 client check (playtester): "N / 3 hired" on R at HQ 1, five cards in order Cashier, Lot Worker, Lot Worker 2, Netter, Lot Manager; Lot Worker 2 card text "Does every lot job, just like the first Lot Worker." and "One-time cost: $2,400".

## Acceptance
- `lune run tools/check.luau` green; expected **1341/1341** (baseline 1332 + 9).
- (a)–(e) of the backlog entry via the tests and step 46a above; (b) capacities 3/4 OWNER DECIDED in GameConfig and GAME_DESIGN; (c) no-bump proof = R2 + the two BusinessState tests; old saves with 1 Lot Worker and/or a Netter load unchanged.
- Standard playtest checks green; no `StaffWorldFailed` warning.

## Out of scope
Lot Workers netting while a Netter is hired (R5; follow-up if the owner wants it); a 5th log/seat model (CM2-BREAKART2); a truck-unloading job (deliveries still land in the bays on server time, GAME_DESIGN line 49); Lot Manager avatar (CM2-G9c); any schema bump.

## Amendment 1 (planner-high, 2026-12-03)
Base is now 90c729f (with CM2-G9c); `WorkingRoles` = { "Cashier", "LotWorker", "Netter", "LotWorker2", "LotManager" } is confirmed.
**Strings (replace the Step 7 strings; all within the 8-word role-line limit, no ALLOW entry):**
| Key | en | de |
|---|---|---|
| `staffLotWorker2Role` (new) | "Does every lot job, like Lot Worker 1." | "Macht alle Arbeiten wie Platzarbeiter 1." |
| `staffLotWorkerRole` (changed) | "Stocks trees, nets them and loads customer cars." (unchanged from plan) | "Stellt Bäume auf, netzt sie und belädt Kundenautos." |
Playtest step 48: the Lot Worker 2 card text is "Does every lot job, like Lot Worker 1.".

**Files (add):** `tests/studio/Cases/UiTheme_Test.lua` "batch 3 icon maps": `expect.equal(staffCount, 5) -- CM2-STAFF2`. `tests/studio/Cases/CompanySummaryProtocol_Test.lua`: `staff.capacity` 2 → 3 (HQ-1 capacity, R/Data). (EmployeeService.lua comment edit is Step 5, fine.)

**Implementer decisions, confirmed:**
- Staff_Test "carrier and seat of the second lot worker": assert pairwise distinct carriers only for the order-carrying roles LotWorker, Netter, LotWorker2, and additionally that none of them is 0 (Cashier and LotManager share carrier 0 by design, they never carry orders).
- `staffPeekOrder` local `skip` → `pass`: rule-3 detail, fine.
- `_targets` skipping `loadTest` records and type-checking `job.orderNumber` / `job.spot`: matches Step 4 ("every other non-load record") and is required defensiveness; keep.
- New StaffNpcService tests reading `_records[id].job`: allowed (test-only read of service internals, same as existing `stateOf` helpers); no new public accessor.

**Expected counts (replace Acceptance line 1):** `lune run tools/check.luau` green, **1349/1349** (baseline 1340 at 90c729f + 9 new).

## Amendment 2 (planner-high, 2026-12-03): step 58 capacity ladder
Studio batch A (main 3ea53d8): step `58 PROGRESSION_LADDER` FAIL "staff capacity at HQ 2 is not 3"; the step still pins the pre-STAFF2 ladder.
**File:** `tests/studio/Playtest/Steps/Progression.lua` (ladder step only).
| Where | Check | Failure text |
|---|---|---|
| after `setProgression({... hqLevel = 1 })` (line ~177), before lot 1 | `summary().staff.capacity == 3` | "staff capacity at HQ 1 is not 3" |
| after `BuyHQ {level = 2}` (line 250, replace) | `== 4` | "staff capacity at HQ 2 is not 4" |
| after `BuyHQ {level = 4}`, on `atFour` | `atFour.staff.capacity == 6` | "staff capacity at HQ 4 is not 6" |
Literal values, each with `-- CM2-STAFF2 (OWNER DECIDED 3/4; HQ 3 = 5, HQ 4 = 6 unchanged)` on the first. HQ 3 is not bought in the step (set via `setProgression`), so no HQ 3 check. Add "staff capacity 3/4/6 at HQ 1/2/4" to the step-58 sentence in `docs/TEST_PLAN.md` if that sentence lists the ladder checks; else no doc change.
**Other pins checked, no change:** `Steps/Staff.lua:753` reads `Progression.employeeCapacity` (follows config); `Progression_Test` 3/4/5, `EmployeeService_Test` 3/4/6, `CompanySummaryProtocol_Test` 3 and `LandView_Test` (fixture value 3, not config) already match.
**Checks:** headless count unchanged. **Re-run:** `{ mode = "full", only = { "58" } }` (deps 02 run with it); PASS detail unchanged.
