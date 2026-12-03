# CM2-G9c — Lot Manager at the HQ computer

Written by `planner-high`; implemented by `implementer-opus`; playtest `playtester`; review/commit `reviewer` (skill `cm2-task`).
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A hired Lot Manager (HQ 4) walks into the HQ to the lot computer and, when the bays run low, orders the supplier's recommended cart with company cash through the player's server order path. The Employees tab shows it working, not "Standby".

## State before this task
Not done earlier: PCMENU/LMFIX/LMTABS built the Lot Manager **window** (opened at the `ComputerPrompt`); this is the Lot Manager **employee** (hireable since G9a, "Standby" because it is not in `Staff.WorkingRoles`). `ComputerPrompt` (E) and RADIO1's `RadioPrompt` (R) stay untouched.

## Source of truth
Backlog 27a (`docs/BACKLOG_LATER.md` line 54); REFERENCE_GAME_LIVE_TEST line 141 (OBSERVED "Orders trees and works at the lot computer"); CM2-13D plan (`Computer` attachment, 2.5-stud keep-clear in front of the desk for this spot, `Entrance` attachment); staff pattern `docs/archive/plans/CM2-25-26a.md`, NET3.

## Implementer tier
Tier: L. Reason: server code spends company cash (money) inside the critical section; idempotent order IDs.

## Rulings (planner-high, PROVISIONAL gameplay; record in DECISION_LOG, Step 9)
| # | Ruling | Why |
|---|---|---|
| R1 | The Lot Manager orders exactly `SupplierStockService.recommend(state).lines` (1 Small + 2 Medium per species, one species per free bay, trimmed by stock, storage, cash, 9 trees) and places it with `BusinessState.placeCart`. | Same path and prices; nothing new to balance. |
| R2 | It orders only when `BusinessState.storageUsed(state) < ReorderBelowTrees` (6), at most once per `OrderIntervalSeconds` (20 s) while standing at the computer. | One order (≤ 9 ≥ 6 trees) per low period. |
| R3 | Order ID `"lotmanager:" .. state.revision .. ":" .. math.floor(clock)`; dedupe by `placeCart` (`order:<id>` → `DuplicateOrder`). No entry in the client request ledger. | revision unique and saved; a crash loses order and debit together. |
| R4 | Orders count like player orders (history `OrderPlaced`, `spent`, quest "OrderTrees", SalesStats, Tutorial). | One path, no special cases. |
| R5 | No cash reserve, no pause toggle. | recommend never exceeds cash. |
| R6 | Walk: route to the HQ door (`Entrance` attachment, pushed out of the Stand obstacle by `NpcPath.route`), then a straight leg inside to the desk point; leaving is the reverse straight leg, then the normal route to the break area. No HQ, no `ComputerSpot`: it stands at `FallbackPost`. | HQ is an `NpcPath` obstacle; timeouts snap. |
| R7 | Desk point = `ComputerSpot.Position + hqPivot.LookVector * DeskOffset * FitScale`, DeskOffset 1.4 (middle of the 13D keep-clear). Faces the `ComputerSpot`. | Art front = model −Z (`LotArt.roadYaw`); checked in 98 (e). |

## Skill checks
- security: no client input reaches the order; cost from `GameConfig` via `placeCart`; one debit per order ID; a refusal changes nothing.
- concurrency: `staffOrderTrees` inside `withLive` (no yield); unavailable session → `CompanyUnavailable`.
- npc-ai: each new leg has `LegTimeoutSeconds` + snap; `_stand` anchors, `_walkDirect` unanchors; tired always leaves to the break.
- performance: one order attempt per 20 s; `computerStand` lookup only in `_toPost`.
- luau/gui: `--!strict` new modules; world calls via `_call`; no new player text (tab maps Working/OnTheWay/Resting).

## Files
| File | New/Change | Purpose | STAFF2 overlap |
|---|---|---|---|
| `src/shared/GameConfig.lua` | Change | `Staff.WorkingRoles` + `"LotManager"`; new `GameConfig.LotManagerJob` | **conflict**: `WorkingRoles` line |
| `src/server/Services/LotManagerJob.lua` | New | pure cart rule | none |
| `src/server/Services/CompanyStaff.lua` | Change | requires + `staffOrderTrees` | other hunks |
| `src/server/Services/StaffNpcService.lua` | Change | Lot Manager FSM | other hunks (no header/postOf/_nextJob edit) |
| `src/server/Services/StaffNpcWorld.lua` | Change | `computerStand(plotId)` | none |
| `tests/studio/Cases/LotManagerJob_Test.lua` | New | 8 headless tests | none |
| `tests/studio/Playtest/Steps/LotManager.lua` | New | step `98 LOT_MANAGER` | none |
| `tests/studio/Playtest/RunPlaytest.lua` | Change | install `"LotManager"` after `"Netting"` | none |
| `docs/GAME_DESIGN.md` (line 64 only), `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md` | Change | docs | DECISION_LOG: both append (keep both) |

Not touched (STAFF2/lane-1 files): Localization, EmployeesTab, UiTheme, EmployeeService, Protocol, BusinessState, StudioTestService, Steps/Staff.lua, GameConfig_Test. No schema bump, no new action.

## Rebase (whichever lane lands second)
- `GameConfig.Staff.WorkingRoles`: resolved line `WorkingRoles = { "Cashier", "LotWorker", "Netter", "LotWorker2", "LotManager" }, -- LotManager: CM2-G9c`.
- `CompanyStaff.summary` comment: G9c leaves it; the second lander changes "(the Lot Manager until CM2-G9c)" to "(none since CM2-G9c)".
- `MaxPerPlot` 4 (alone) / 5 (with STAFF2) fits the working roles; unchanged.
- DECISION_LOG and expected test count: add both deltas.

## Data and config
Insert directly above `GameConfig.Employees = {` (blank line both sides):
```lua
-- CM2-G9c: the Lot Manager's computer job (docs/plans/CM2-G9c.md); all PROVISIONAL.
GameConfig.LotManagerJob = {
	OrderIntervalSeconds = 20, -- one order attempt per 20 s at the computer
	FirstOrderSeconds = 2, -- first attempt this long after reaching the computer
	ReorderBelowTrees = 6, -- orders only while bays + open orders hold fewer trees
	DeskOffset = 1.4, -- studs in front of the ComputerSpot (CM2-13D keep-clear), times FitScale
	DoorFallbackZ = 12, -- lot-frame z of the door when the HQ has no Entrance attachment
	FallbackPost = { x = 12, z = 4 }, -- no HQ computer: stands here (outside every NpcPath obstacle)
	FallbackFacing = { x = 0, z = 4 },
	RequestPrefix = "lotmanager:",
}
```
`GameConfig.Staff.WorkingRoles = { "Cashier", "LotWorker", "Netter", "LotManager" }` (append; comment `-- LotManager: CM2-G9c`). Do not edit the Employees G9c comment (STAFF2 hunk nearby).

## Steps
1. **`LotManagerJob.lua`** (`--!strict`):
   `LotManagerJob.cart(state): ({ SupplierCart line }?, string?)`, in order: `staff.LotManager` not ≥ 1 → `"NotHired"`; `openOrderCount >= MaxOpenOrders` → `"TooManyOpenOrders"`; `storageUsed >= ReorderBelowTrees` → `"Stocked"`; `rec = SupplierStockService.recommend(state)`; `rec.quantity == 0` → `rec.reason`; else `rec.lines, nil`.
2. **`CompanyStaff.lua`**: requires after `PlacementService`: `BusinessState`, `SupplierStockService`, `LotManagerJob`. In `install`, just before `setStaffForTest`'s comment: `CompanyStateService:staffOrderTrees(companyId: string): (boolean, any)` (server-trusted, StaffNpcService only):
   - in `withLive`: `now = self._clock()`; `refreshIfDue(state, now, self._randomRoll)` true → `session.dirty = true`; `lines, code = LotManagerJob.cart(state)`; nil → `return false, code`; `requestId = RequestPrefix .. state.revision .. ":" .. math.floor(now)`; `ok, result = BusinessState.placeCart(state, requestId, lines, now, BusinessState.deliverySecondsFor(state, self:perksOf(companyId).instantDelivery == true))`; refused → `false, result`; else `revision += 1`, dirty, `true, result`.
   - Not entered → `false, "CompanyUnavailable"`; success → `_notifyReceiving`.
3. **`StaffNpcWorld.lua`**: `StaffNpcWorld:computerStand(plotId: string): { door: Point?, desk: Point, face: Point }?` — `findPlot`; `centerPoint`; HQ = first child `Model` of the plot with `GetAttribute("HqLevel") ~= nil`; `spot = hq:FindFirstChild("ComputerSpot", true)` must be a BasePart, else nil; `pivot = hq:GetPivot()`; `scale` = number attribute `FitScale` or 1; `deskW = spot.Position + pivot.LookVector * (LotManagerJob.DeskOffset * scale)`; `door` = first descendant Attachment named `Entrance` → `NpcPath.fromWorld(c, wp.X, wp.Z)`, else nil; `desk`/`face` = `fromWorld` of `deskW` and `spot.Position`.
4. **`StaffNpcService.lua`** (no header edit; `-- CM2-G9c` comment above each new block; `local Job = GameConfig.LotManagerJob` next to `Config`):
   - `Fsm` (after `LoadLoop`) / `UI_STATUS`: `EnteringHQ` leg, LegTimeoutSeconds / "OnTheWay"; `AtComputer` stationary / "Working"; `LeavingHQ` leg / "Resting".
   - `newRecord`: add `hq = nil :: any`, `hqExit = nil :: Point?`, `nextOrderAt = 0`, `lastOrderCode = nil :: string?`.
   - New `_computerStand(record)`: only when the world has `computerStand`, `_call` it; `desk`, `face` via `validPoint` (both required, else nil); `door = validPoint(raw.door) or { x = desk.x, z = Job.DoorFallbackZ }`.
   - New `_walkDirect(record, state, to, now)`: `_walk` without routing (`waypoints = { to }`, rest as `_startRoute`).
   - `_toPost`: if `record.role == "LotManager"`: `record.hq = self:_computerStand(record)`; with hq → `_walk(record, "WalkingToPost", hq.door, now)`, then `record.hqExit = { x = record.goal.x, z = record.goal.z }`; without → `_walk(..., Job.FallbackPost, now)`. Others unchanged.
   - `STEP.WalkingToPost` on leg done: Lot Manager with `record.hq` → `_walkDirect(record, "EnteringHQ", record.hq.desk, now)`; Lot Manager without → `self:_atComputer(record, Job.FallbackPost, Job.FallbackFacing, now)`; others unchanged.
   - New `_atComputer(record, at, face, now)`: `_stand(record, "AtComputer", at, face, now)`; `record.nextOrderAt = now + Job.FirstOrderSeconds`.
   - `STEP.EnteringHQ`: tired → `self:_leave(record, now)`; leg done → `_atComputer(record, record.hq.desk, record.hq.face, now)`.
   - `STEP.AtComputer`: tired → `_leave`; elseif `now >= record.nextOrderAt - EPSILON`: `ok, code = self._companies:staffOrderTrees(record.companyId)`; `record.lastOrderCode = if ok then "Ok" else tostring(code)`; `record.nextOrderAt = now + Job.OrderIntervalSeconds`.
   - New `_leave(record, now)`: `record.hqExit ~= nil and record.hq ~= nil` → `_walkDirect(record, "LeavingHQ", record.hqExit, now)`, else `_toBreak`.
   - `STEP.LeavingHQ`: leg done → `_toBreak(record, now)`.
   - `snapshot()` entries: `lastOrder = record.lastOrderCode`.
5. **`RunPlaytest.lua`**: add `"LotManager", -- CM2-G9c` right after `"Netting",` in the full-mode installer list.
6. **`Steps/LotManager.lua`**: `addStep("98", "LOT_MANAGER", { "46" }, withNpcCleanup(lotManagerStep))`, header comment with the step text (as `Steps/Netting.lua`).
7. **GAME_DESIGN line 64**: "…$1,250,000 (O); works at the HQ computer: while bays + open orders hold < 6 trees it places the supplier's recommended cart (at most every 20 s) with company cash; rests like other staff (CM2-G9c, PROVISIONAL)."
8. **TEST_PLAN**: bullet after Netter: "Lot Manager (CM2-G9c): `LotManagerJob_Test` (8); step `98 LOT_MANAGER` (`Steps/LotManager.lua`, full, needs `46`, S)."
9. **DECISION_LOG**: new entry `## 2026-12-03 — CM2-G9c Lot Manager job (planner-high)` with R1–R7 one line each.

## Tests (headless) — new `tests/studio/Cases/LotManagerJob_Test.lua`
Harness: copy the helpers of `StaffNpcService_Test.lua` lines 23–200. Fixture `stock(state)`: `state.supplier.refreshAt = 10^9`; every species × Small/Medium stock 5. `fakeWorld` variant `withComputer(world)` adds `computerStand = function() return { door = {x=-8,z=9}, desk = {x=-9.5,z=-6}, face = {x=-9.5,z=-7.5} } end`.
| Test name | Asserts |
|---|---|
| lot manager job config is sane | `LotManager` in `WorkingRoles`; `FallbackPost` outside every `NpcPath.obstacles()` box; interval > 0; `0 < ReorderBelowTrees <= BayCapacity` |
| the cart rule names why it does not order | `NotHired` (LotManager 0); hired, stock, cash 100000 → lines deep-equal `recommend(state).lines`; 6 Douglas Medium in bay 1 → `Stocked`; 1 tree in each of 4 bays → `NoFreeBay`; cash 0 → `InsufficientFunds`; stock emptied → `OutOfStock`; 20 pending records of quantity 0 → `TooManyOpenOrders` |
| staffOrderTrees debits once per order | cash 100000: ok, `data.orderId` starts `"order:lotmanager:"`; cash −cost, `spent` +cost, last history `OrderPlaced`; pending `requestId`s carry the prefix; 2nd call `Stocked`, nothing changed; `placeCart` with the same requestId → `DuplicateOrder`, cash unchanged |
| staffOrderTrees stops when cash, storage or bays are short | `InsufficientFunds` (cash 0), `NoFreeBay`, `Stocked`, `NotHired`, `CompanyUnavailable` (unknown id); each: no pending, cash and revision unchanged |
| its orders stay inside the player's limits | stock 99, cash 10^7, one order: total ≤ `BayCapacity`, ≤ `MaxOrderQuantity`; bays used ≤ free bays; `storageUsed ≤ storageCapacity`; line ≤ stock; open ≤ `MaxOpenOrders` |
| the lot manager walks into the HQ and orders | `withComputer`, hired, stock, cash 100000; summary status `"Arriving"` before the first tick; `runUntil(LM, "AtComputer", 60)` at (−9.5, −6), last `face` (−9.5, −7.5); status `"Working"`; `run(h, 3)` → prefixed pending order, `lastOrder "Ok"`; `run(h, OrderIntervalSeconds)` → no 2nd order, `lastOrder "Stocked"` |
| a tired lot manager leaves the HQ to rest and returns | energy 10 at the computer → `LeavingHQ` within 1 s, `Resting` at `Staff.restPoint(area, "LotManager")`; energy 100 → `AtComputer` within 60 s |
| without an HQ computer it works at the fallback post | fake world `computerStand` returns nil → `AtComputer` at `FallbackPost`; orders (`lastOrder == "Ok"`) |

## Playtest (Studio, via playtester) — batch queue
Lane 2 is headless only; queue in "Studio-Test ausstehend" (money: next batch; smoke + 98 + 58 regression; full run at the hasseln end).
`98 LOT_MANAGER` (shadow S; body in pcall, cleanup always, then rethrow):
a. Remember S's cash, reputation, ladder fields, `staff.LotManager`; `pauseCustomers true`; `advanceClock(DeliverySeconds + 1)`, poll 8 s for no pending order; `Supplier.SellBack` every bay tree of S; `summary().receiving.storageUsed < 6`.
b. `setProgression { lotExpansion = 5, hqLevel = 4, cash = 50000, lotManager = 1 }`; `WorldService.applyHQVisual(S.plotId, 4)`; `supplierRestock` (S).
c. `Staff_LotManager` in S's `Staff` folder within 20 s; R's summary unaffected.
d. staffSnapshot S entry role `LotManager` reaches `AtComputer` within 60 s, `snaps` ≤ 1; S's summary LotManager row status `"Working"`.
e. Root: ≤ 3 studs (horizontal) from S's HQ `ComputerSpot`, `(root − spot)·hqPivot.LookVector > 0`, no CanCollide HQ part in a 1×4×1 box at the root, feet within 1 stud of the floor.
f. Within 30 s of d: S has a pending order whose `requestId` starts `lotmanager:`; S's cash = 50000 − Σ(wholesale × quantity) of those records; history last `OrderPlaced`.
g. `advanceClock(DeliverySeconds + 1)`; within 8 s the order is not pending and S's bays hold its trees (per species/size counts ≥ the ordered ones).
h. Over 25 s no second `lotmanager:` order (`lastOrder` `"Stocked"`).
i. `setStaffEnergy LotManager 21` → `LeavingHQ` or `WalkingToBreak` within 30 s, `Resting` within 60 s.
j. Cleanup: `setStaff LotManager 0` → no `Staff_LotManager` within 3 s; `setProgression(remembered)`; `applyHQVisual(remembered hqLevel)`; `pauseCustomers false`.
Client check (desktop): R at `setProgression { userId = R.userId, hqLevel = 4, lotExpansion = 5, lotManager = 1 }` (restored after): the Employees card shows "Working"/"On the way", never "Waiting for the lot computer"; E (computer) and R (radio) prompts still open with the avatar at the desk.
Step 58 still PASS (hires at cash 0, no order).

## Acceptance
- `lune run tools/check.luau` green; expected **baseline + 8** (baseline = the count on the lane-2 base commit; with STAFF2 landed first: 1341 + 8 = 1349).
- Backlog Accept via the 8 tests and step 98 (avatar at the computer, its delivery arrives); `runPlaytest {mode="full"}` all PASS in the batch; no `StaffWorldFailed` warning.

## Out of scope
Pause toggle or order settings; new HQ species (G9d; recommend picks them up); sitting pose; Workshop content; Localization (`staffStandby` stays, unused).

## Amendment 1 (planner-high, 2026-12-03) — overrides the sections above where they differ
**A1. Two existing tests change (add to "Files").**
| File | Line | Old | New |
|---|---|---|---|
| `tests/studio/Cases/StaffNpcService_Test.lua` | ~646 | `expect.equal(legs, 9) -- CM2-NET1 …` | `expect.equal(legs, 11) -- CM2-NET1: CarryingToMachine; CM2-NET3: CarryingToPickup; CM2-NET4: CarryingToRack; CM2-G9c: EnteringHQ, LeavingHQ` |
| `tests/studio/Cases/NpcTransactions_Test.lua` | ~209 | `expect.equal(view.hired.LotManager, nil)` | `expect.falsy(view.hired.LotManager) -- CM2-G9c: LotManager is a working role` |
No new test names, so the expected count stays **baseline + 8**. Rebase: if STAFF2 also edits these lines, keep both (legs = 11 + STAFF2's new legs; `hired` lines stay `falsy`).

**A2. Step number: `98 LOT_MANAGER`** (96 = COCOA1, 97 = CM2-35a; STAFF2's 46a unaffected). Replace "96" by "98" everywhere above (Steps 6 and 8, Playtest, Acceptance, Rulings R7 "checked in 98 (e)").

**A3. Step 98 (f)/(g)/(h) use `Company.GetSummary(S).data`, no shared-file change** (CompanyStateService and StudioTestService stay untouched; `snapshotForTest` not used for orders):
- (b) after `setProgression`: remember `spent0 = summary.analytics.spent` and `cash0 = summary.cash` (expected 50000).
- (f) within 30 s of (d): `mine` = `summary.deliveries` entries whose `groupId` starts `"order:lotmanager:"`; `#mine >= 1`; all share one `groupId`; `cash0 − summary.cash == Σ mine.cost` and `summary.analytics.spent − spent0 == Σ mine.cost` (the history assertion is dropped; `spent` proves the `OrderPlaced` path, headless test 3 checks history).
- (g) record `ordered[speciesId..":"..sizeId] += quantity` from `mine`; `advanceClock(DeliverySeconds + 1)`; within 8 s no `deliveries` entry with that `groupId` has `status == "Pending"`; S's bays hold per species/size counts ≥ `ordered`.
- (h) over 25 s no second distinct `groupId` with the `order:lotmanager:` prefix; S's staffSnapshot LotManager `lastOrder == "Stocked"`.
Other step 98 parts unchanged.

## Amendment 2 (planner-high, 2026-12-03)
**Cause of 98 (e).** Not sign or offset: art front = model −Z = `LookVector`; `Computer` sits at the keyboard on the desk's front side, so the desk point is in front of the desk (`dot > 0` passed). AlpineHut and MountainChalet carry one solid `Collider_Body` over the whole house by design (MODEL_INTEGRATION "HQ art"). It blocks players only: HQ in `LotStructure`, staff in `CustomerNpc`, non-collidable (`NpcAvatar.registerCollisionGroups`). The anchored Lot Manager at the desk is correct; the check was wrong. No game-code change.

**B1. `Steps/LotManager.lua` (e), replace the `GetPartBoundsInBox` loop** (keep 3-stud, `dot > 0`, feet):
- `check(root.CollisionGroup == ctx.GameConfig.Customers.Npc.CollisionGroups.Npc, "Lot Manager root not in the NPC collision group")`.
- `local scale = hq:GetAttribute("FitScale")` (number, else 1); `along = Vector3.new(offset.X, 0, offset.Z):Dot(look)`; `check(math.abs(along - ctx.GameConfig.LotManagerJob.DeskOffset * scale) <= 0.5, string.format("desk point %.2f studs in front of the ComputerSpot", along))`.
- Same box query; for each `part` with `part.CanCollide`: `check(not PhysicsService:CollisionGroupsAreCollidable(root.CollisionGroup, part.CollisionGroup), "HQ part " .. part:GetFullName() .. " collides with the Lot Manager")` (`PhysicsService` = `game:GetService`). No visual-overlap check: merged art MeshParts have house-wide boxes.

**B2. Step 48 FAIL: playtest residue, not G9c.** G9c leaves `locked` (HQ-tier based) and `hired` unchanged; with R at HQ 1 step 48 passes. R stayed at hqLevel 4 / lotExpansion 5 from the client check (saved). Step 48 is **not changed** (STAFF2's 46a/47/48 ROLE_ORDER edits apply unchanged; no overlap). One-time repair before the re-run (playtester, Studio command bar, server): `setProgression { userId = R.userId, hqLevel = 1, lotManager = 0 }` + `WorldService.applyHQVisual(R.plotId, 1)`; lotExpansion stays (the DecorPlace step sets it to max every full run).

**B3. Client check: no new hook, stays in the batch** (live cannot reach HQ 4). Existing hooks: `StudioUiHook:Invoke("openmanager", "Employees")`, then read `PlayerGui:FindFirstChild("Staff_LotManager", true):FindFirstChild("Info", true).Text` (expects "Working" or "On the way", never "Waiting for the lot computer"); `usecomputer` and `useradio` for the E/R prompts with the avatar at the desk. In one pcall, restore always: remember `snap(R).progression.hqLevel`, `.lotExpansion`, `.staff.LotManager`; `setProgression { userId = R.userId, hqLevel = 4, lotExpansion = 5, lotManager = 1 }` + `applyHQVisual(R.plotId, 4)`; wait until R's summary row is Working (≤ 60 s); read; then `setProgression { userId = R.userId, hqLevel = <old>, lotExpansion = <old>, lotManager = <old> }` + `applyHQVisual(R.plotId, <old>)`; confirm R's summary `staff.roles[3].locked == true` before the full run.

**Re-run scope.** Headless `lune run tools/check.luau` (count unchanged, baseline + 8). Studio: B2 repair; smoke; `only = { "98" }` (a–j); client check B3; `only = { "48" }`; step 58; then the full run (hasseln end).
