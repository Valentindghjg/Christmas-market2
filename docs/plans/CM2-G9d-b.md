# CM2-G9d-b — Checkout stations 2 and 3 with own queues and a Cashier each

Written by `planner-high`; implemented by `implementer-opus`; pipeline `cm2-task`. Everything below is decided; if something is missing, the implementer stops and reports.

**Branch:** `wip/CM2-G9d-b` (cut from main 08b3e61). Pushed there, **not merged into main before CM2-RC10** (owner rule 2026-12-04); merged after the ad onto a main that may hold small RC10 fixes. Keep the diff mergeable: append to lists, no reordering or drive-by reformatting.

## Goal
At HQ 2/3 a second checkout counter, at HQ 4 a third, each with its own customer queue. Each extra station is served by its own Cashier (`Cashier2`, `Cashier3`) or by hand at its counter prompt.

## Source of truth
GAME_DESIGN "HQ" bullet (HQ 2: 2 stations, HQ 4: 3, OBSERVED); `docs/BACKLOG_LATER.md` 27b2; parent split `docs/plans/CM2-G9d.md`; DECISION_LOG 2026-12-03 STAFF2 R4 (role-per-entry pattern, OptionalRoles, no schema bump for staff) and lane R5 (distinct schema numbers).

## Implementer tier
Tier: L. Reason: save schema bump with migration (trees, decor, break area out of the new keep-clear boxes), a new hireable employee (money), checkout prompt validation and per-station sale settlement.

## Rulings (PROVISIONAL gameplay; record in DECISION_LOG, step 12)
| # | Ruling |
|---|---|
| D1 | Stations 2/3 stand alone in the lot at fixed config positions, like station 1 (CM2-LOTLAY). No `Checkout_2/3` attachments on the HQ art, no HQ art re-upload. Station 2 mirrors station 1 across the gate: counter centre (14, 16.5). Station 3 stands left of station 1: counter centre (-22, 16.5). |
| D2 | Queues: station 2 is an L toward the gate, (14, 19.5), (14, 23), (10.5, 23), (7, 23). Station 3 is an L away from the gate, (-22, 19.5), (-22, 23), (-25.5, 23), (-29, 23). The cashier stands at (x, `StaffDepth` 14). |
| D3 | New KeepClear boxes `Checkout2` {5.5, 18, 13, 25} and `Checkout3` {-31, -18, 13, 25} ({minX, maxX, minZ, maxZ}), reserved at every HQ level like `Stand`. A counter is built only while the HQ level has that many stations. |
| D4 | **Save schema 31**; 30 is skipped (lane R5 reserved it for CM2-32/33b, which depends on this task and now takes **32**). Migration 29 → 31 clears both boxes as schema 26 did for `Netting`; decor whose crate is full stays in place (no item loss). |
| D5 | A station is **open** when the HQ level has it (`checkoutStations` ≥ k) and, for k ≥ 2, its Cashier is hired (`staff.Cashier<k>` ≥ 1). Station 1 is always open. Extra stations never open without their Cashier, so an unlock never strands customers at an unmanned counter. |
| D6 | A customer picks its station once, when it enters `WalkingToQueue`: the open station with the fewest queued visits; a tie goes to the lowest index. Load-test visits always use station 1. A station that closes later keeps its queue (served by hand or walk-out). |
| D7 | `Cashier2` (HQ 2) and `Cashier3` (HQ 4): own catalog entries, $1,200 each (= OBSERVED Cashier), optional roles (no staff schema change). `employeeCapacity` unchanged (HQ 4: 6 for 7 roles). |
| D8 | Cashier k serves only station k (`cashierReady(companyId, k)`). Its post is `staffPoint(k)`, facing `queueSlot(1, k)`; it rests at rest point 6 (Cashier2) or 7 (Cashier3), standing. |
| D9 | Each station clones the existing CM2-13b counter art (`LotArt.PATHS.Counter`, tier A). **No MODEL sub-step**, no upload, no PC entry. |

## Skill checks
- data/server-data: one migration step per version, a second migrate is a no-op; refunds recorded (`MigrationRefund`); an invalid state is never saved.
- security/networking: the prompt's station is re-validated (integer 1..3) in `checkoutAt`; reach against that station's counter; hire whitelist adds exactly `Cashier2`, `Cashier3`; a hire debits once.
- npc-ai/performance: decisions stay in the server director; every state keeps its timeout; at most 3 stations scanned per queue join, no new Heartbeat.
- luau-types: `--!strict`; optional `station: number?` defaults to 1. localization: new strings only as keys (en + de).

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/GameConfig.lua, NpcPath.lua, LotArt.lua, Progression.lua | Change | config, station geometry, open stations (steps 1-3) |
| src/shared/BusinessState.lua | Change | schema 31 migration (step 4) |
| src/shared/Protocol.lua, Localization.lua, UiTheme.lua | Change | whitelist, strings, icons (steps 5, 11, 12) |
| src/server/Services/CustomerNpcService.lua, CustomerNpcWorld.lua, CompanyStateService.lua | Change | per-station queues (steps 6-8) |
| src/server/Services/WorldService.lua, LotArtWorld.lua, src/server/main.server.lua | Change | counters, prompts (steps 2, 9, 10) |
| src/server/Services/StaffNpcService.lua, StudioTestService.lua, src/client/LotManagerTabs/EmployeesTab.lua | Change | station cashiers (step 11) |
| tests/studio/Cases/CheckoutStations_Test.lua (new) and the cases under Tests | New/Change | headless |
| tests/studio/Playtest/Steps/Stations.lua (new), RunPlaytest.lua | New/Change | step 104 |
| docs/GAME_DESIGN.md, MODEL_INTEGRATION.md, DECISION_LOG.md | Change | step 12 |

## Data and config
- `Customers.Npc.Path.ExtraStations = { [2] = { Counter = {minX=11.5,maxX=16.5,minZ=15.5,maxZ=17.5}, QueueSlots = <D2 station 2> }, [3] = { Counter = {minX=-24.5,maxX=-19.5,minZ=15.5,maxZ=17.5}, QueueSlots = <D2 station 3> } }` (PROVISIONAL); station 1 config unchanged.
- `Placement.KeepClear`: append `{ id = "Checkout2", ... }`, `{ id = "Checkout3", ... }` (D3) after `Netting`.
- `Employees.Cashier2 = { hireCost = 1200, role = "Checkout", maxCount = 1, requiredHqTier = 2, evidence = Provisional }`; `Cashier3` the same with `requiredHqTier = 4`.
- `Staff.Roles` and `Staff.WorkingRoles`: append `"Cashier2", "Cashier3"` (rest index 6, 7). `OptionalRoles` += both. New `Staff.StationCashiers = { "Cashier", "Cashier2", "Cashier3" }` (index = station). `MaxPerPlot` 5 → 7, `MaxPerServer` 30 → 42 (6 × 7). `BreakArea.RestPoints` append `{ x = -2.6, z = 2.6 }`, `{ x = 2.6, z = -2.6 }` (standing, no log). `Uniform.Beanie.Cashier2/3 = { 214, 170, 72 }`.
- `BusinessState.SCHEMA_VERSION = 31 -- CM2-G9d-b: checkout boxes 2 and 3 cleared`.

## Steps
1. **NpcPath**: local `stationPath(station: number?)` returns `{Counter, QueueSlots}` (nil/1 → `Path.Counter`/`Path.QueueSlots`; 2, 3 → `ExtraStations[k]`; else `error("unknown checkout station")`). `queueSlot(index: number, station: number?)`, `staffPoint(station: number?)` (x = counter centre, z = `StaffDepth`), new `counterBox(station: number?): Box`. `obstacles()` appends `Counter2`, `Counter3` (inflated by `CounterClearance`) after `FenceRight`.
2. **LotArt**: `LotArt.counterAt(station: number?): {x, z}`, the centre of the station's config counter box (station 1 = `LotArt.COUNTER`). `LotArtWorld.counter(plot, ctx, station: number?)` pivots at `counterAt(station)`, names the model `CheckoutCounter` (1) or `CheckoutCounter_<k>`.
3. **Progression**: `checkoutStations(state): number` (tier value); `openCheckoutStations(state): { number }` per D5, ascending; `unlocks` lists `CheckoutStations` with `active = true` (new key `landUnlockCheckoutStations`).
4. **BusinessState**: extract the body of `clearNettingBox` into local `clearKeepClearBox(state, id: string): number` (trees back to bay or refunded at wholesale, break area to default when it overlaps); `clearNettingBox(state)` returns `clearKeepClearBox(state, "Netting")` (behaviour unchanged). New `BusinessState.clearCheckoutBoxes(state): number`: for `Checkout2` then `Checkout3`, clear trees and break area as above, then `DecorPlacement.pickUp` every `decorPlacements` entry whose `DecorFootprint.box(itemId, x, z, yaw)` overlaps the box (require `DecorFootprint`; ids sorted; `false, "DecorFull"` leaves the entry in place); returns trees moved + decor picked up. Migration: `if state.schemaVersion == 29 then state.schemaVersion = 31; BusinessState.clearCheckoutBoxes(state) end` after the 28 → 29 block (comment: 30 skipped, D4).
5. **Protocol**: `EmployeeHire` whitelist adds `"Cashier2"`, `"Cashier3"` (comment CM2-G9d-b).
6. **CompanyStateService**: `npcOpenStations(companyId: string): { number }`: no session → `{1}`; else `Progression.openCheckoutStations(state)`. Read-only, no revision, no yield.
7. **CustomerNpcService**:
   - visit field `station = nil :: number?`; snapshot adds `station = visit.station`.
   - Queue key `plotId .. "#" .. station`; `_joinQueue` sets `visit.station` first if nil via `_pickStation(visit)` (D6; loadTest → 1); `_leaveQueue`, `_queueIndex` use `visit.station or 1`.
   - `queueSlot(index, visit.station)` in `ENTRY.WalkingToQueue` and `STEP.Queued`; `loadTarget` unchanged (station 1).
   - `ENTRY.CheckingOut`: face `NpcPath.staffPoint(visit.station)`; every `showCheckout` call (show and the three hides) passes `visit.station` as the third argument.
   - `_atCounter(plotId, station: number)`; `STEP.CheckingOut` calls `self._staff:cashierReady(visit.companyId, visit.station or 1)`.
   - `checkout(companyId, plotId, station: number?)`: station nil → 1; not an integer in 1..`#Staff.StationCashiers` → `false, "NoCustomer"`; then the existing checks against `_atCounter(plotId, station)`.
   - `queue(plotId, station: number?)` (default 1).
8. **CustomerNpcWorld**: `showCheckout(plotId, info, station: number?)` forwards `station` to `WorldService.setCheckoutPrompt`.
9. **WorldService**: `buildCounter(plot, station: number)` uses `LotArt.counterAt(station)` and `LotArtWorld.counter(plot, ART_CTX, station)`; primitive model name as in step 2; prompt attribute `Station = station`; `Triggered` → `checkoutHandler(player, plotId, station)`. The setup call becomes `buildCounter(plot, 1)`. New local `syncStations(plot, level)`: for k = 2, 3, build `CheckoutCounter_<k>` when `k <= tiers[LotArt.hqLevel(level)].checkoutStations` and it is missing, destroy it when k is above. `applyHQVisual` calls it after `buildHQ`. `checkoutBase`, `checkoutTarget`, `setCheckoutPrompt` take a last `station: number?` (default 1). Handler type `((Player, string, number) -> ())?`.
10. **main.server**: `checkoutAt(player, plotId, station: number?)`: station nil → 1; not an integer 1..3 → return silently (before the interval stamp); reach against `WorldService.checkoutTarget(plotId, station)`; `npc:checkout(companyId, plotId, station)`. The interval limit stays per player across stations.
11. **Staff**: StaffNpcService `postOf`/`postFacing`: a role at index k of `StationCashiers` → `staffPoint(k)` / `queueSlot(1, k)`; the walk-in end state `OnDuty` for every station cashier. `cashierReady(companyId, station: number?)` looks up `companyId .. "|" .. StationCashiers[station or 1]`. StudioTestService `prompt` kind `checkout`: optional `arg.station` (integer 1..3, else `failure("BadArgument")`), `context.checkoutAt(player, plotId, arg.station or 1)`. UiTheme `StaffIcons.Cashier2/3 = "staffcashier"`. EmployeesTab `ROLES = { "Cashier", "Cashier2", "Cashier3", "LotWorker", "LotWorker2", "Netter", "LotManager" }`; the locked info text is `staffLockedHq2` when `GameConfig.Employees[role].requiredHqTier == 2`, else `staffLocked`.
12. **Localization** (en / de): `staffCashier2` "Cashier 2" / "Kassierer 2"; `staffCashier3` "Cashier 3" / "Kassierer 3"; `staffCashier2Role` "Runs checkout station 2." / "Bedient Kasse 2."; `staffCashier3Role` "Runs checkout station 3." / "Bedient Kasse 3."; `staffLockedHq2` "Requires the Timber Pavilion (HQ 2)." / "Benötigt den Holzpavillon (HQ 2)."; `landUnlockCheckoutStations` "%d checkout stations" / "%d Kassen". **Docs**: GAME_DESIGN HQ bullet: extra stations live, each opens with its Cashier. MODEL_INTEGRATION line ~187: stations 2/3 clone the counter art as `CheckoutCounter_<k>`. DECISION_LOG: entry "CM2-G9d-b" with D1–D9, one line each, including "CM2-32/33b takes schema 32".

## Tests (headless)
Count: main 08b3e61 baseline + new cases, 0 failures (report it).
| Test case file | Test name | Asserts |
|---|---|---|
| CheckoutStations_Test (new; harness copied from CustomerCheckout_Test, fake `cashierReady(_, companyId, station)` keyed `companyId.."|"..station`) | picks the shortest open queue | HQ 2 + Cashier2: visit 1 → station 1, visit 2 → station 2; without Cashier2 both → 1 |
| same | HQ 4 opens station 3 only with Cashier3 | `npcOpenStations` {1,2,3} / {1,2} / {1} |
| same | each station serves its own queue | Cashier on station 2 only: station-2 visit sold after `CashierCheckoutSeconds`, station-1 visit still `CheckingOut` |
| same | manual checkout per station | `checkout(A, plot, 2)` sells the station-2 visit; a repeat → `NoCustomer`; cash once per sale; station 0/4/1.5 → `NoCustomer` |
| same | prompt per station | `showCheckout` calls carry station 2 for the station-2 visit and hide with station 2 |
| NpcPath_Test | station geometry | D2 slots and staff points; `obstacles()` ends with `Counter2`, `Counter3`; slot 1 of each station outside its inflated counter; routes from every `aisle` to every station tail avoid obstacles |
| GameConfig_Test | keep-clear | `Checkout2/3` boxes contain their counter boxes and queue slots ± `Clearance`; no overlap with Gate, Sign, Pickup, Stand |
| BusinessState_Test | schema 31 | version 31; a v29 save with a tree, a decor item and the break area in `Checkout2` → tree in bay (or refund recorded), decor in crate, break area default; full-crate decor stays; second migrate is a no-op |
| Progression_Test, LandView_Test | unlocks | `CheckoutStations` active and its line; `openCheckoutStations` per D5 |
| EmployeeService_Test, Protocol_Test | hire | Cashier2 at HQ 1 → `EmployeeLocked`, at HQ 2 debits 1200 once; Cashier3 at HQ 3 → `EmployeeLocked`; whitelist accepts both |
| StaffNpcService_Test, Staff_Test | posts | Cashier2 post `staffPoint(2)`, `cashierReady(A, 2)` true only when Cashier2 is `OnDuty`; rest points 6/7 inside the area |
| Localization_Test, CompanySummaryProtocol_Test | counts | new keys en/de; 7 roles |
Fixtures with trees or decor inside the new boxes move outside them; never weaken an assertion; if one cannot move, stop and report.

## Playtest (Studio, via playtester)
**Queued in "Studio-Test ausstehend"; runs only after CM2-RC10** (after the merge onto main). New file `Steps/Stations.lua`, installed after `"Checkout"` in RunPlaytest; step `104 CHECKOUT_STATIONS` (needs 03). Then `runPlaytest {mode = "full"}`.
1. Setup: customers paused; save HQ level, staff and cash of R; `setProgression {hqLevel = 2, cash = 20000}`; `setStaff` Cashier 0, Cashier2 0.
2. `CheckoutCounter_2` exists on R's plot with a `CheckoutPrompt` whose `Station` = 2; no `CheckoutCounter_3`.
3. `Employee.Hire {employeeId = "Cashier2"}` ok, cash 18800; the same request ID → `DuplicateRequest`; within 30 s a staff record Cashier2 `OnDuty` within 2 studs (XZ) of `staffPoint(2)` in world space.
4. Unpause; `npcVisit` 2: within 60 s one visit queues at station 1 (waits, no Cashier) and one at station 2; the station-2 visit is sold by Cashier2 (cash rises by its price once). `prompt {kind = "checkout", station = 1}` near counter 1 sells the other.
5. `setProgression {hqLevel = 4}` → `CheckoutCounter_3` exists; `hqLevel = 1` → both extra counters gone.
6. Always restore R's HQ level, staff, cash and the pause state.

## Acceptance
- Checks: `lune run tools/check.luau` (stylua --check, selene, headless tests, rojo build) all green; count as above.
- Headless: each station serves its own queue; sales idempotent; migration 29 → 31 clears the boxes without item loss.
- Studio (after RC10): HQ 2 shows a second station that serves customers; `runPlaytest {mode="full"}` all PASS.
- Branch `wip/CM2-G9d-b` pushed, not merged into main.

## Out of scope
New counter or HQ art (D9); the simulated tick's `1 + staff.Cashier`; capacity changes; moving stations with the HQ (CM2-32/33b); re-routing queues of a closed station.

## Amendment 1 (2026-12-04, after implementation: 1544/1544, three open items)
| # | Ruling |
|---|---|
| A1 | Playtest step 4: **accepted**. Customers stay paused; `npcVisit` 2 drives the visits (the tick runs while paused). |
| A2 | Decor in a new box with a full crate (`DecorMaxCount`) **moves to a free spot** in `clearCheckoutBoxes`; it is not left in place. Scan x = -38..38, then z = -25..25, both in steps of 2 (x outer, z inner, ascending). Keep the entry's id and yaw. Take the first spot where `DecorPlacement.check(input, itemId, x, z, yaw)` passes, with `input = Stocking.layoutInput(state)` and `input.decor = DecorPlacement.boxes(state.decorPlacements, entry.id)`. No free spot: the entry stays (lot full; the existing `normalize` cap applies; a known edge in DECISION_LOG). The return value counts moved decor too. |
| A3 | **Obstacles follow the built stations**; station 3 stays at D1/D2. `NpcPath.obstacles(stations: number?)` adds `Counter2` only when `(stations or 3) >= 2` and `Counter3` only when `>= 3`. `NpcPath.route(from, to, level, stations: number?)` passes `stations` on. `approach` and `browseSpot` keep `obstacles()` (all counters). New `CompanyStateService:npcCheckoutStations(companyId): number`: no session → 1, else `Progression.checkoutStations(state)`, read-only. Callers: CustomerNpcService `_startRoute` and the `GATE_OUT` route pass `if visit.loadTest then 1 else self._companies:npcCheckoutStations(visit.companyId)`; StaffNpcService's route (line ~226) passes `npcCheckoutStations(record.companyId)`, or 1 for load-test records; StudioTestService passes nil. At HQ 4 the seam at x = -18 between the inflated Counter1 and Counter3 stays a walkway (the bodies are 3 studs apart); PROVISIONAL. |
| A4 | Implementer decisions **confirmed**: CounterClearance 1.5 in the keep-clear test; checkout validates the station first; helpers `queueKey`, `stationOf`, `counterName`; method `_pickStation`; FrostIgloo at x -36.5. The GameConfig keep-clear test may skip `Checkout2/3` only if a separate assertion checks that both boxes contain their counter and queue slots. |
| A5 | NpcPath route test: the existing case passes `stations = 1` and keeps its pre-task corners; the corners (-18, 14) and (-18, 19) are asserted only in a new case with `stations = 3`. |

Tests added:
| Test case file | Test name | Asserts |
|---|---|---|
| BusinessState_Test (or CompanyStateService_Test, through `loadCompany`) | full crate decor survives load | v29 save, crate of the item at `DecorMaxCount`, one entry of it in `Checkout2` → after the real load path (migrate and `DecorPlacement.normalize` via `CompanyStateService:loadCompany`) the entry exists outside both boxes with the same id, crate still at max |
| NpcPath_Test | obstacles per station count | `obstacles(1)` has no Counter2/3, `obstacles(2)` Counter2 only, `obstacles()` and `obstacles(3)` both |
| CustomerNpcService_Test | HQ 1 route ignores station 3 | at HQ 1 a route from the back left to queue slot 1 passes no point with x = -18 and 14 < z < 19 |
