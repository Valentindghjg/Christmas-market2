# CM2-50FIX — Full-run failures of CM2-50 run 2 (4a0a558)

Written by: `planner-high` (Opus 5.5, medium). Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The full Studio run passes steps 11, 13, 14, 16, 37, 54, 78 and 94 again, whatever staff the owner's own playtest left on the test player's save, and a future failure of this kind names its cause in the FAIL line.

## Source of truth
- Evidence: PROGRESS "2026-12-03 CM2-25HANG reviewed and committed; CM2-50 full run 2" (100/108, FAIL 13, 14, 16, 37, 54, 78, 94; rerun: still 16, 37, 78, 94, new 11). Run 1 at 17c40bf (`docs/archive/PROGRESS_2026-12-03_to_2026-12-03_CM2-50-run1.md`): 107/108, only 97 (fixed by CM2-97FIX).
- Code diff 17c40bf..4a0a558 in `src/server`: only `snapshotForTest.historyTail` (41CASH), `PersistenceService.markDeleted` (25HANG) and Advent config. Nothing in carrying, netting, expiry, NPCs, staff or the tutorial changed. NETANIM, SPAWNPOP and STAFF2 were already in run 1. So no failure is a code regression between the runs; the new factor is the owner's playtest on the same Studio place (same account 4584569287, the `R` player, whose "Playtest A" save the runner plays).
- CM2-STAFF2 added the hireable `LotWorker2` (`GameConfig.Employees.LotWorker2`, carrier ID -999997, `OptionalRoles`), but the playtest preflight was never updated for it.

## Root cause (hypotheses, evidence-weighted)
| Step | Failure | Hypothesis | Confidence |
|---|---|---|---|
| all below | | **H1:** `R`'s save has `staff.LotWorker2 = 1` from the owner's playtest. `Fixtures.resetPlayerStaff` resets only `LotWorker`, `Cashier`, `Netter` (and `preflight` checks only `LotWorker`, `Cashier`), so Lot Worker 2 stays hired and claims `R`'s oldest un-carried order (`CompanyStaff.staffPeekOrder`/`staffClaimOrder`) during the steps. | high |
| 11 RESPAWN | order not released within 5 s | After `respawn` the order is released; LW2 claims it at once, so `order.carried` is true again (flaky: depends on where LW2 is). | high (H1) |
| 13 LOAD | order #2720 not netted | LW2 is netting/holding at the machine or holds the order, `net()` gets no effect (`MachineBusy` or `NotCarrying`). | medium (H1) |
| 14 ISOLATION_CARRY | player carries a tree from the shadow plot | Cascade of 13: 13 failed while `R` still held order A, and step 14 checks `carriedTree() == nil` without a clean start. PASS on rerun (13 skipped). Test bug. | high |
| 16 EXPIRY | missedPickups +1, expected +2 | LW2 loaded one of the two open orders before the clock advance, so only one expired. | high (H1) |
| 37 / 78 | order already carried before loading | The NPC waits at its car while LW2 already carries its tree. | high (H1) |
| 94 NET_ELECTRIC | teleport target missing | `carry(n)` teleports to `PickupTree_n`, which LW2 has already picked up (nil target). | high (H1) |
| 54 TUTORIAL_FLOW | after the sale: Done, expected Order | `Done` needs an `Ordered` event (`BusinessState.placeCart`) while the step is `Order`; the only automatic orderer is the Lot Manager job (`CompanyStaff`, request prefix `lotmanager:`). **H2:** a Lot Manager on `R`, or a stray client order. Not proven; diagnostics below decide it. PASS on rerun. | low |
| console | 4x DataStore queue, key `profile:4584569287` | Profile writes from rejoins/save switches in quick succession; throttled, not lost. No action. | — |

## Implementer tier
Tier: L. Reason: the causes are not proven in Studio yet (H1 strong, H2 open), and the fix touches a server test snapshot; a bug whose cause is not yet known.

## Skill checks
- Rojo and this repo are the source of truth; no Studio-only change to the place.
- `StudioTestService`/`snapshotForTest` stay Studio-only test paths; no new remote, no change to a protocol action or save schema.
- Server-authoritative: the playtest changes staff only through the existing `setStaff` hook (Studio-only, `RunService:IsStudio` guard unchanged).
- No player-visible string is added (FAIL details are test output, not Localization).
- Headless checks for every change; agents print only failures and the summary.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tests/studio/Playtest/RunPlaytest.lua` | Change | `RunPlaytest.staffResetRoles(employees)`; `ctx.staffResetRoles` |
| `tests/studio/Playtest/Support/Fixtures.lua` | Change | staff reset over every employee; preflight asserts all zero; shadow join clears LW2 |
| `tests/studio/Playtest/Support/Base.lua` | Change | `carrierText`, `releaseHeld` helpers |
| `tests/studio/Playtest/Steps/Core.lua` | Change | steps 11, 13, 14, 16 diagnostics; 14 clean start |
| `tests/studio/Playtest/Steps/Npc.lua` | Change | `loadAndAwaitDeparture` message names the carrier |
| `tests/studio/Playtest/Steps/Netting.lua` | Change | `carry` names the carrier when the pickup tree is gone |
| `tests/studio/Playtest/Steps/Tutorial.lua` | Change | step 54 failure names the pending orders |
| `src/server/Services/CompanyStateService.lua` | Change | `snapshotForTest`: `carriedBy` per order row, `requestId` per pending row |
| `tests/studio/Cases/Playtest_Test.lua` | Change | +1 test |
| `tests/studio/Cases/CompanyStateService_Test.lua` | Change | +1 test |
| `docs/TEST_PLAN.md` | Change | one bullet in §3b "Repeatable run" |

## Steps
1. **`RunPlaytest.staffResetRoles(employees: { [string]: any }): { string }`** (pure, next to `stallVerdict`): returns every key of `employees`, sorted alphabetically. In `execute`, next to `ctx.describeVisits`: `ctx.staffResetRoles = RunPlaytest.staffResetRoles`.
2. **`Fixtures.resetPlayerStaff`**: replace the literal list `{ "LotWorker", "Cashier", "Netter" }` with `ctx.staffResetRoles(GameConfig.Employees)` (Cashier, LotManager, LotWorker, LotWorker2, Netter). `count = before[id] or 0` stays (optional roles are nil). The NPC poll: replace the role condition by "any `staffSnapshot().staff` entry with `entry.plotId == R.plotId` and `entry.role` in that list" (build a set once). Header comment: "CM2-50FIX: every employee, incl. LotWorker2 (STAFF2) and LotManager".
3. **`preflight`** (non-soak branch): replace the two checks of `LotWorker` and `Cashier` by one loop over the same list: `check((snapshot.staff[id] or 0) == 0, "player has " .. id .. " hired after the staff reset")`. The soak branch stays as it is.
4. **`shadowJoin`**: after the `Netter` line add `call("setStaff", { employeeId = "LotWorker2", count = 0 }) -- CM2-50FIX: clears a Lot Worker 2 left in S's save`.
5. **`CompanyStateService:snapshotForTest`**: in the existing `orderRows` loop add `row.carriedBy = if order then order.carriedBy else nil` (comment `-- CM2-50FIX: who holds the tree`); in the `pending` builder add `requestId = order.requestId, -- CM2-50FIX`. Nothing else in the snapshot changes; `CustomerOrderService.summary` (client-facing) is not touched.
6. **Base helpers** (exported on `ctx` like the others):
   - `carrierText(userId: number, number: number): string`: from `snap(userId)`: `"#<n> gone"` if the order is missing, else `"#<n> carriedBy <carriedBy or none>, stage <stage or nil>, netted <netted>"`.
   - `releaseHeld(): number`: for every row of `snap(R.userId).customerOrders` with `carriedBy == R.userId`, `act(R.userId, "Order.Release", { orderNumber = row.orderNumber })` (ignore the response); then `poll(function() return carriedTree() == nil end, 3)` and `check(..., "player still carries a tree after the release")`; returns the number released.
7. **Core.lua**:
   - 11: the 5 s failure message becomes `"order " .. orderA .. " not released with its pickup tree within 5 s (" .. carrierText(R.userId, orderA) .. ")"`.
   - 13: the `not netted` check message becomes `"order #" .. orderA .. " not netted (" .. carrierText(R.userId, orderA) .. ")"`.
   - 14: first line of the step: `local released = releaseHeld()`; the return string appends `"; released " .. released .. " leftover carry"` when `released > 0`.
   - 16: before `advance`, build `local carriers = {}` with `tostring(order.orderNumber) .. ":" .. tostring(order.carriedBy)` for every `rBefore.customerOrders` row; the missedPickups message appends `", open before: " .. table.concat(carriers, ", ")`.
8. **Npc.lua `loadAndAwaitDeparture`**: the "already carried" message becomes `string.format("order %d already carried before loading (carriedBy %s)", number, tostring(order.carriedBy))`.
9. **Netting.lua `carry`**: before the teleport, `local part = orderPart(R.plotId, "PickupTree_" .. number)` and `check(part ~= nil, "PickupTree_" .. number .. " missing before carry (" .. ctx.carrierText(R.userId, number) .. ")")`, then `teleport(part)`.
10. **Tutorial.lua step 54**: replace `expectStep("Order", "after the sale")` by a local check: read `tutorialOf(R.userId).step`; if it is not `"Order"`, fail with `string.format("after the sale: tutorial step %s, expected Order (pending: %s; staff: %s)", step, pendingText, staffText)` where `pendingText` joins `orderId .. "/" .. tostring(requestId)` of `snap(R.userId).pendingOrders` (or `"none"`) and `staffText` joins `id .. "=" .. count` of `snap(R.userId).staff` sorted by id. Also add before step 2 (`setStep("Stock")`): `check((snap(R.userId).staff.LotManager or 0) == 0, "save has a Lot Manager, expected 0")`.
11. **TEST_PLAN §3b "Repeatable run"**, after the stalled-run bullets, one bullet: "Staff on the player's save (CM2-50FIX): PREFLIGHT sets every employee of `GameConfig.Employees` on `R` to 0 and names the reset in its PASS detail (`staff reset: LotWorker2 1->0` means a manual playtest left one); a new employee is covered by itself (`RunPlaytest.staffResetRoles`)."

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `Playtest_Test.lua` | `staffResetRoles covers every employee` | `staffResetRoles(GameConfig.Employees)` equals `{ "Cashier", "LotManager", "LotWorker", "LotWorker2", "Netter" }`; its length equals the key count of `GameConfig.Employees`; `staffResetRoles({ b = {}, a = {} })` equals `{ "a", "b" }` |
| `CompanyStateService_Test.lua` | `snapshotForTest names the carrier and the pending request` | fixture as in "Stock actions refuse a player carrying a tree" (order "1" with `carriedBy = 42`), plus `state.pendingOrders["po_1"] = { orderId = "po_1", requestId = "lotmanager:3:100", speciesId = "DouglasFir", sizeId = "Medium", quantity = 1, createdAt = 100, dueAt = 160, status = "Pending", bay = 1 }`; `BusinessState.validate(state)` truthy; snapshot `customerOrders[1].carriedBy == 42`, `pendingOrders[1].requestId == "lotmanager:3:100"` |

If `BusinessState.validate` refuses the pending fixture, the implementer stops and reports (no fixture guessing).

## Playtest (Studio, via playtester)
0. Owner: no own Play session and no Studio use during the run (the runner needs exactly one player). Before Play: nothing else.
1. Start Play. Before any run, read `StudioTestHook:Invoke("snapshot", <R userId>).staff` and record it (expected per H1: `LotWorker2 = 1`; this proves or refutes H1).
2. `runPlaytest { mode = "full", only = { "02a", "02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12", "13", "14", "15", "16", "37", "54", "78", "88", "94" } }` → all PASS; step 03 detail names the staff reset (expected `LotWorker2 1->0` on the first run); record each FAIL line in full.
3. Smoke run → 13/13 PASS.
4. One full run → 108 steps, 0 FAIL expected (step 64 `[ART] MissingArtAsset Trees/FallbackProbe/Small` is expected). Record SUMMARY, beat max, every FAIL line.
5. If step 1 showed no `LotWorker2` and 37/78/94 still fail: record the `carriedBy` values from the FAIL details (-999997 = LW2, -999998 = Netter, 0 = Lot Worker, `R` userId = player) and stop; the planner amends. If 54 fails again: record the pending `requestId`s (`lotmanager:` = H2) and stop.

## Acceptance
- `lune run tools/check.luau` green (stylua, selene, rojo build); headless 1469/1469 (1467 + 2).
- Studio steps 1-4 above: the listed only-run all PASS, smoke 13/13, one full run with no FAIL; results in PROGRESS with the step-1 staff reading (which confirms or refutes H1).
- No change to game rules, save schema, remotes or player strings; `src` diff limited to the two `snapshotForTest` fields.
- CM2-50 stays open: its own full run on the release commit follows (CM2-RC10 repeats it at the freeze).

## Out of scope
- Making Lot Worker 2 behave differently in the game (its claim of a released order is the intended staff behaviour).
- Isolating the owner's own saves from the runner's "Playtest A" save (a separate test account): only if H1 is refuted and leftovers recur.
- The DataStore queue warnings (throttled profile writes, no loss); a ticket only if a write fails.
