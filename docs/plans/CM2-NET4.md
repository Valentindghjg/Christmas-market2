# CM2-NET4 — Electric netting machine at HQ 2

Written by `planner-high`, 2026-12-03; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
From HQ 2 the player buys the electric netting machine once ($10,000, Land tab); it replaces the manual one, nets up to 5 queued trees in turn, and each tree it nets pays +25 % when loaded.

## Source of truth
DECISION_LOG 2026-11-30 "tree netting machine" (rulings 1, 3-6, numbers; Addendum 3 (b)(2)); CM2-STORM R1; backlog CM2-NET4; plans NET1, NET3; MODEL_INTEGRATION "Netting machine art (CM2-NET2)".

**Rulings:** R1 bonus = `floor(order.salePrice × 0.25)` on the base price; storm, Golden Till and Cash Rush never multiply it. R2 no schema bump: `progression.electricNetter` and the order fields are optional; schema 26 already accepts `queued`/`netting`/`electric`. R3 the purchase is a Progression kind (reuses idempotency, Land tab, world rebuild). R4 "Take tree" = the existing `CarryOrder` prompt on the output-rack tree; "Drop tree" = new action `Order.Drop`. R5 the output rack covers the old staff pickup approach (z 9): `Staff.Pickup.ApproachZ` → 17. R6 4 parking spaces = at most 4 open orders: Studio queues 4; 5 and `BucketFull` are headless.

## Implementer tier
Tier: L. Reason: money debit and bonus, persisted fields, a new validated action, a server-time queue shared with staff.

## Skill checks
- data: optional fields, old saves load as manual, bad present values invalid. security: exact payloads; server checks member, reach, carrier, owner, capacity.
- money: one debit via `Progression.check`; replay → `DuplicateRequest`; bonus in `complete` (order removed, pays once).
- concurrency: queue changes in the critical section, no yield; claims via `carry`.
- npc-ai: new leg state times out; a failed drop releases the order. luau: `--!strict`, new params trailing.
- gui: label ≤ 3 words, toast ≤ 5; en + de; no new image. economy: $10,000 sink, payback ~200 sales.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ElectricNetting.lua`, `src/client/NettingFx.client.lua` | New | steps 2, 10 |
| shared `GameConfig`, `Progression`, `BusinessState`, `Protocol`, `LandView`, `Localization`, `UiTheme`, `LotArt` | Change | steps 1, 3-5, 10 |
| server `CustomerOrderService`, `ProgressionService`, `CompanyProgression`, `CompanyNetting`, `CompanyStaff`, `CompanyStateService`, `StaffNpcService`, `NettingWorld`, `WorldService`, `StudioTestService`, `main.server` | Change | steps 6-9 |
| client `LotManagerTabs/LandTab`, `WorldLabels.client` | Change | step 10 |
| Tests below, `Playtest/Steps/Netting.lua`; docs (step 11) | Change | |

**Shared** with ONB4/5/7, DECO1, DECO3, NET3: **run after NET3 is on `main`** (pull first); additions in blocks marked `-- CM2-NET4` after theirs; edit no foreign line except those named here. `RunPlaytest.lua` unchanged.

## Data and config
- `GameConfig.Netting` add (PROVISIONAL): `ElectricCycleSeconds = 5`, `InputCapacity = 5`, `OutputCapacity = 5`, `ElectricSaleBonus = 0.25`, `ElectricMachine = { id = "ElectricNetter", x = 36, z = 5, cashCost = 10000, requiredHqLevel = 2, evidence = GameConfig.Evidence.Provisional }`.
- KeepClear `Netting` `maxZ` 6 → 10 (electric layout z 0.2..9.8).
- `GameConfig.Staff.Pickup.ApproachZ = 9` → `17` (R5); add `InputRackApproach = { x = 28, z = 4.5 }`, `OutputRackApproach = { x = 28, z = 9 }`.
- `LotArt.PATHS.NettingElectric = "Props/NettingMachineElectric"`, `LotArt.PATHS.NettingRack = "Props/NettingRack"`.
- Save (all optional, R2): `progression.electricNetter` integer 0..1; order `queuedAt`, `netStartedAt`, `rackOutAt`, `netWaitSeconds`: nil or integer ≥ 0. `queued` needs `queuedAt`; `netting` needs `queuedAt` and `netStartedAt`; output rack = `netted` + `electric` + `rackOutAt`. `new()`/migrations unchanged.

## Steps
1. **Config/LotArt** as above.
2. **ElectricNetting.lua** (pure):
   - `owned(state): boolean` = `progression.electricNetter == 1`.
   - `stageOf(order): string` = `"input"` (queued), `"machine"` (netting), `"output"` (`rackOutAt ~= nil`), else `"pickup"`.
   - `lists(state)`: `{ input, machine?, output }`; input by (`queuedAt`, `orderNumber`), output by (`rackOutAt`, `orderNumber`); machine = lowest `netStartedAt`.
   - `drop(state, userId, orderNumber, now): (boolean, any)` in order: not owned `NotOwned`; missing `UnknownOrder`; `carriedBy ~= userId` `NotCarrying`; `netStage == "netted"` `AlreadyNetted`; `#input >= InputCapacity` `BucketFull`. Then `carriedBy = nil`, `netStage = "queued"`, `netMethod = "electric"`, `queuedAt = now`, `onboarding.netHintDone = true`, `advance(state, now)`; `true, orderNumber`.
   - `advance(state, now): number` (changes, ≤ `InputCapacity + 2` rounds): machine `m`, `done = netStartedAt + ElectricCycleSeconds`; `now < done` → stop; output full → `m.netStartedAt = now - cycle` (not counted), stop; else finish at `done`: `netStage = "netted"`, `rackOutAt = done`, `netWaitSeconds = done - queuedAt`, `expiresAt += netWaitSeconds + ReviewAllowanceSeconds`, clear `queuedAt`/`netStartedAt`, +1, `t = done`. Then the input head: `netStage = "netting"`, `netStartedAt = max(t or queuedAt, queuedAt)`, +1; loop. Nothing left → stop.
3. **Progression**: KIND `ElectricNetter` = `{ max = 1, current = (owned and 1 or 0), entry = function(t) return t == 1 and Netting.ElectricMachine or nil end }` ; `unlocks` = `NetBonus` value `floor(ElectricSaleBonus × 100 + 0.5)` (25), `NetQueue` value `InputCapacity`, both active; `summary` adds `electricNetter = { owned = bool, next = Progression.offer(state, "ElectricNetter") }`.
4. **BusinessState**: `validProgression` adds `electricNetter` nil or in 0..1; orders: the four fields and stage rules (Data); current-schema `migrate` branch calls `clearNettingBox(state)` after `DayCycle.normalize` (idempotent).
5. **Protocol**: `OrderDrop = "Order.Drop"` (actionSet, validated with the Carry/Release branch); `ProgressionBuyElectricNetter = "Progression.BuyElectricNetter"` (actionSet; `PROGRESSION_TARGETS` entry `key = "level", min = 1, max = 1, code = "InvalidLevel"`).
6. **Server money and orders**:
   - `ProgressionService.buyElectricNetter(state, level)`: owned → `AlreadyOwned`; `Progression.hqLevel(state) < requiredHqLevel` → `HqLevelTooLow`; else `buy(state, "ElectricNetter", level, cost = cashCost, "ElectricNetter", "electricNetter")` ; on success `clearNettingBox(state)` and `DecorPlacement.normalize(state)`.
   - `CompanyProgression.ACTIONS`/`buy` add it; `TEST_FIELDS.electricNetter` 0..1.
   - **CustomerOrderService**: `carry`: `netStage` `queued`/`netting` → `InMachine`; on success `rackOutAt = nil`. `expire` skips `queued`/`netting`. `complete`: `pickup = max(0, timestamp - soldAt - allowance - (order.netWaitSeconds or 0))`; when `netMethod == "electric"`: `bonus = math.floor(order.salePrice * ElectricSaleBonus)`; > 0: `cash`, `revenue` += bonus, `record(state, "NetBonus", bonus)`; result `netBonus` (else 0). `summary` rows add `stage`, `slot` (index in its rack list), `cycleStart` (machine row); top level `electric`.
   - **CompanyNetting**: `_netOrder`, `netHoldBegin`, `staffNetBegin` → `UseRack` first when owned. New `:_dropOrder(session, state, userId, n)` = `drop(..., self._clock())` + `clearLockFor`; `:staffDropOrder(companyId, n, role?)` (carrier `Staff.carrierOf(role)`; revision +1, dirty, `_notifyOrders`).
   - **CompanyStateService**: both in `MEMBER_ACTIONS`; `OrderDrop` in `ORDER_ACTIONS`, dispatched after `OrderNet`; `serviceCustomerOrdersAll`: `advance(state, clock)` before `expire`, return `changed + advanced`, orders payload when either > 0.
7. **CompanyStaff/StaffNpcService** (else NET3 unchanged): `staffPeekOrder` skips `queued`/`netting` in every filter, rows add `rackOut`; `getStaffView` adds `electric`, records copy it like `netterHired`. Leg state `CarryingToRack` (timeout `LegTimeoutSeconds`, "Working"). Claimed un-netted order with `electric` (Netter or Lot Worker): walk to `InputRackApproach` instead of the machine, then `staffDropOrder`; ok → clear held tree, `claimed = false`, `_afterJob`; `BucketFull` → retry each step until timeout, then `staffReleaseOrder` + `_afterJob`. Load job with `rackOut` walks to `OutputRackApproach`. Lot Worker with `electric`: peek `"netted"`; none and no Netter → peek `"unnetted"` (drop job).
8. **World**:
   - `NettingWorld.machine(plot, ctx, electric: boolean?)`: electric → art `NettingElectric` at `lotPosition(36, 5)`, yaw `roadYaw`, `Collider_Body` → `MachineBase` (no `NetTree`, `NetHint` kept); `NettingRack` clones `InputRack` (at attachment `InputRack`, machine yaw) and `OutputRack` (at `OutputRack`, yaw + π), `Collider_Rack` → `RackBase`; prompt `DropTree` on InputRack `RackBase` ("Drop tree", hold 0, distance `InteractDistance - 2`, no line of sight, key E, `PromptKind`). No art: NET1 primitive 4 × 4.2 × 4.8 + Part racks 8 × 1 × 1.8 with the MODEL_INTEGRATION attachments. Attributes `Electric`, `Working`, `CycleStart`, `CycleSeconds`.
   - `NettingWorld.slotPosition(plot, "Input"|"Output", slot): Vector3?`; `setWorking(plot, working, cycleStart?)` (attributes; `StatusLamp`/`Leds` Neon while working, else SmoothPlastic); `squeeze(model)` extracted from `applyNetLook` step 2 (same behaviour).
   - **WorldService**: `setNettingElectric(plotId, electric)` rebuilds when `Electric` differs (prompts from the stored handlers, new `dropTree`); `inputRackTarget(plotId)`. `syncCustomerOrders`: `"pickup"` as today; `"output"` → `PickupTree_<n>` at its output slot, attributes `Stage`/`Slot`, rebuilt when they differ; `"input"` → squeezed `RackTree_<n>` (no prompt) at its slot; `"machine"` → `MachineTree` at `PathIn`; stale ones destroyed; then `setWorking`.
   - **main.server**: progression handler and `syncPlotWorld` → `setNettingElectric(plotId, electricNetter == 1)`, `clearPlotVisuals` → false. Drop prompt → `nettingPlayer` check → `performOrderAction(OrderDrop, { orderNumber = carried })`; reach `inputRackTarget`; success → `detachCarriedTree`. `ORDER_ERROR_KEYS`: `BucketFull`/`InMachine` → `rackFull`, `UseRack` → `useRack`. Reviews handler: `netBonus > 0` → `tell` the plot's players `netBonusToast` (`UiTheme.formatMoney`).
9. **StudioTestService**: snapshot order rows add `stage`, `slot`.
10. **Client/UI**:
   - `NettingFx.client.lua`: per RenderStepped, for each `NettingMachine` with `Electric` and `Working`: `alpha = clamp((GetServerTimeNow() - CycleStart) / CycleSeconds, 0, 1)`, pivot `MachineTree` locally `PathIn` → `PathOut`; `Motor` shakes ±0.03 studs on X at 12 Hz, restored when idle.
   - `WorldLabels`: `DropTree` → `promptDrop`, enabled like `NetTree`; `CarryOrder` on a tree with `Stage == "output"` → `promptTake`.
   - `LandView`: `BUY_ACTIONS.ElectricNetter` (`Progression.BuyElectricNetter`, field `level`); `ERROR_KEYS.HqLevelTooLow = "landErrorRequirements"`; kind `ElectricNetter`: status `landNetOwned`/`landNetManual`, next `landNextNet` (money). `LandTab` `SPECS` append `{ kind = "ElectricNetter", name = "Land_ElectricNetter", section = "electricNetter", titleKey = "landNetTitle" }`; `UiTheme.LandIcons.ElectricNetter = "staffworker"`.
   - Strings en / de: `landNetTitle` Netting Machine / Netzmaschine; `landNetManual` Hand machine / Handmaschine; `landNetOwned` Electric machine / Elektro-Maschine; `landNextNet` Electric: %s / Elektrisch: %s; `landUnlockNetBonus` +%d%% per tree / +%d%% pro Baum; `landUnlockNetQueue` Holds %d trees / Fasst %d Bäume; `promptDrop` Drop tree / Baum ablegen; `promptTake` Take tree / Baum nehmen; `rackFull` Rack full / Ablage voll; `useRack` Use the rack / Nimm die Ablage; `netBonusToast` +$%s net bonus / +$%s Netz-Bonus.
11. **Docs**: GAME_DESIGN netting bullet (price, HQ 2, queue, R1); TEST_PLAN rows + step 94; DECISION_LOG "planner: CM2-NET4 rulings" R1-R6; MODEL_INTEGRATION NET4 line "wired (CM2-NET4)".

## Tests (headless)
Delta **+20 / +20** on the count after NET3. Allowed edits: literals `Netting` maxZ 6 and `ApproachZ` 9 and NpcPath routes changed only by them (name each); field sets gaining the new summary/result fields; leg-state count 9. Else stop and report.

| File | Test name | Asserts |
|---|---|---|
| ElectricNetting_Test (new) | drop refuses bad requests | `NotOwned`, `UnknownOrder`, `NotCarrying`, `AlreadyNetted`; state unchanged |
| ElectricNetting_Test | drop starts the machine | stage `machine` at `now`, `netHintDone` true |
| ElectricNetting_Test | queue holds five | 1 machine + 5 input; next drop `BucketFull` |
| ElectricNetting_Test | one tree per cycle in order | advance +5, +10: outputs in drop order |
| ElectricNetting_Test | pauses while output is full | 5 outputs: no 6th; carry one → next advance finishes |
| ElectricNetting_Test | rejoin resumes by server time | advance(+3600): 5 outputs, then paused |
| ElectricNetting_Test | rack time costs no stars | `expiresAt += wait + 15`; `expire` skips queued/netting; quick load 5 stars |
| ElectricNetting_Test | carry from the racks | queued → `InMachine`; output → ok, `rackOutAt` nil |
| CustomerOrderService_Test | electric bonus paid once | salePrice 200: cash/revenue +50, `NetBonus` record, `netBonus` 50; reload `UnknownOrder`, cash same; payback comment 10000 / 50 = 200 sales |
| CustomerOrderService_Test | no bonus on manual, base price in a storm | manual 0; `stormMultiplier` 2 → 50 |
| CompanyStateService_Test | BuyElectricNetter debits once | HQ 1 `HqLevelTooLow`; 9,999 `InsufficientFunds`; ok −10000, notified; same id `DuplicateRequest`; new id `AlreadyOwned` |
| CompanyStateService_Test | purchase clears the widened box | tree at (36, 8) back to its bay |
| CompanyStateService_Test | drop, and manual net refused | `Order.Drop` ok + orders notified; `Order.Net`/`netHoldBegin` `UseRack`; replayed load id pays no 2nd bonus |
| CompanyStateService_Test | orders pass advances the queue | clock +5 → one finished, notified |
| StaffNpcService_Test | netter drops into the input rack | WalkingToPickup → CarryingToRack → idle; stage `machine` |
| StaffNpcService_Test | lot worker takes from the output rack | no Netter: drop, advance, load via `OutputRackApproach`; bonus once |
| BusinessState_Test | electric fields validate and round-trip | no keys valid; `electricNetter` 2, bare `queued`, wait −1 invalid; migrate keeps values |
| ProgressionProtocol_Test | electric payloads | `{ level = 1 }` ok; 2 `InvalidLevel`; extra key; `Order.Drop` as Carry |
| Progression_Test | electric netter offer | HQ 1 row unmet, not ready; owned → `next` nil; unlocks 25 / 5 |
| GameConfig_Test | electric layout keeps clear | values; machine + racks inside KeepClear `Netting`; rack and pickup approaches outside `NpcPath.obstacles()` |

## Playtest (Studio, via playtester)
**Studio now** (money, save, core loop): smoke + step 94, then the full run. `addStep("94", "NET_ELECTRIC", { "88" }, …)` in `Steps/Netting.lua` on R; ids `"net4-" .. GenerateGUID` made once per run; local `prompt` kind `drop` added there.
1. `setProgression { hqLevel = 1, cash = 20000, electricNetter = 0, parkingTier = 4 }`; buy `{ level = 1 }` → `HqLevelTooLow`, cash 20000.
2. `hqLevel = 2`; buy → ok, cash 10000; same id → `DuplicateRequest`; new id → `AlreadyOwned`; cash 10000.
3. ≤ 5 s: `Electric`, `InputRack.RackBase.DropTree`, `OutputRack`, centre (36, 5) ± 0.1, no `NetTree`.
4. 4 × `sale()`, carry, drop → `machine` + `input` slots 1..3; `MachineTree`, `Working`, `StatusLamp` Neon.
5. First order `output` within 5 ± 1.5 s, its `PickupTree` at output slot 1.
6. `rejoin` with ≥ 2 queued → all 4 `output` within 20 s.
7. Take one, load → cash delta `floor(salePrice × 0.25)`, 5 stars.
8. Cleanup: load the rest; `setProgression { electricNetter = 0, hqLevel = 1, parkingTier = 1 }`; manual machine back ≤ 5 s.
9. Client: pass-through, motor, prompts, bonus toast, Land card; phone `probe` 0.

## Acceptance
- `lune run tools/check.luau` PASS (+20 / +20 after NET3); `ui_scan` 0; Studio 94 and full run PASS.
- Backlog (a)-(f) with R6 (Studio queues 4). On `main` only if green before the freeze (Sun 2026-12-06 ~12:00 CET), else `wip/CM2-NET4`.

## Out of scope
Model changes, tutorial, balancing.

## Amendment 1 (2026-12-03, implementer questions at 1250/1250)
1. **Purchase refresh:** add `ProgressionBuyElectricNetter` to `PLACEMENT_ACTIONS` and `RECEIVING_ACTIONS`; its success response also sets `breakAreaChanged = true` and `decorChanged = true` (`clearNettingBox` may move the break area, `DecorPlacement.normalize` may return decor). New test CompanyStateService_Test "electric purchase refreshes placements": success response has `placementsChanged`, `receivingChanged`, `breakAreaChanged`, `progressionChanged` all true.
2. **Drop reach:** the drop prompt handler uses its own check `dropPlayer(player, plotId)` = `nettingPlayer` with `withinReach(player, WorldService.inputRackTarget(plotId))` in place of `nettingTarget`; on reach failure `tell(player, "outOfReach")` (no silent return); other failures (not ready, wrong plot) stay silent. `DropTree.MaxActivationDistance` stays `InteractDistance - 2` on `RackBase`, so prompt and check measure to the same part.
3. **Ruling on rebuild:** after every `setNettingElectric` call that rebuilt the machine, main.server re-syncs the plot's orders at once (`WorldService.syncCustomerOrders(plotId, companies:getCustomerOrders(companyId), orderCallbacks)`, the same call the orders handler makes; skipped when the plot has no company).
4. **Implementer decisions accepted:** `NettingWorld.pathPosition`; `slot` nil on machine/pickup rows; non-`BucketFull` refusals release the order in `CarryingToRack`; `clearNettingBox` after `DayCycle.normalize`; CanCollide off on rack/machine trees; output tree falls back to the pickup row when the slot is missing; manual machine sets `Electric = false`; step 94 expires step 89's 2 open orders first. **Corrected:** `netBonusToast` goes through `tell(player, "netBonusToast", UiTheme.formatMoney(netBonus))` (key + args, localized on the client), not a server-formatted string via `notify:FireClient`.
5. **DECISION_LOG text** (entry "2026-12-03 — planner: CM2-NET4 rulings"): R1 the electric sale bonus is `floor(order.salePrice × ElectricSaleBonus)` on the base price, paid once when the order is loaded; the snowstorm, Golden Till and Cash Rush never multiply it. R2 no schema bump: `progression.electricNetter` (0..1) and the order fields `queuedAt`, `netStartedAt`, `rackOutAt`, `netWaitSeconds` are optional; schema 26 already accepts the stages `queued`/`netting` and the method `electric`. R3 the machine is a Progression kind (`Progression.BuyElectricNetter { level = 1 }`), reusing idempotency, the Land tab and the world rebuild; errors `AlreadyOwned`, `HqLevelTooLow`, `InsufficientFunds`. R4 "Take tree" is the existing carry prompt on the output-rack tree; "Drop tree" is the new action `Order.Drop`. R5 KeepClear `Netting` grows to z 0..10 for the racks, so the staff pickup approach moves from z 9 to z 17. R6 a lot has at most 4 parking spaces, so Studio queues 4 trees; the 5-tree queue and `BucketFull` are proven headless.
6. **Counts:** headless **1251/1251** (1250 + 1); `ui_scan` 0; Studio step 94 and the full run unchanged.

## Amendment 2 (2026-12-03, step 94 "first cycle took 9.5 s / 7.3 s")
**Cause (code, not PEDS):** (a) game: after a drop, `ElectricNetting.advance` runs only on drop/carry and in `serviceCustomerOrdersAll`, which main.server runs every `CustomerVisitIntervalSeconds` = 5 s. The saved times are right (`rackOutAt = netStartedAt + 5`), but the tree moves to the output rack and "Take tree" appears up to 5 s late. This is a real game bug: the machine looks like it takes 5-10 s. Timestamps are whole `os.time` seconds, which adds up to ±1 s. (b) test: `firstDrop` is taken at drop 1, but polling starts only after drops 2-4 and the slot checks, so the measured time also includes that loop.
1. **Game fix:** `GameConfig.Netting.AdvanceIntervalSeconds = 1` (PROVISIONAL). New `CompanyStateService:advanceElectricAll()` = `_runPass(filter: some order has `netStage` `queued` or `netting`, step: `n = ElectricNetting.advance(state, self._clock())`, return `n, false, if n > 0 then { loaded = {}, reviews = {} } else false`)`. main.server: `every(Netting.AdvanceIntervalSeconds, "electric netting", function() return companies:advanceElectricAll() end)` next to the "customer orders" timer. `serviceCustomerOrdersAll` keeps its `advance` call, since `advance` is idempotent.
2. **StudioTestService** snapshot order rows add `cycleStart` and `rackOutAt`.
3. **Step 94, timing** (replaces the check `|cycle − 5| ≤ 1.5`): right after drop 1, `snap` and read the first order's `cycleStart` (it must be a number). After drops 2-4 set `dropsDone = os.clock()`. Poll the first order for `output` with timeout `ElectricCycleSeconds + AdvanceIntervalSeconds + 1.5`. Check (i) server: `rackOutAt − cycleStart == ElectricCycleSeconds` exactly; (ii) wall clock: `ElectricCycleSeconds − 1.5 ≤ os.clock() − firstDrop ≤ math.max(dropsDone − firstDrop, ElectricCycleSeconds) + AdvanceIntervalSeconds + 1.5`.
4. **Step 94, stock:** before the 4 sales, `call("advanceClock", { seconds = GameConfig.Supplier.RefreshSeconds + 1 })` to force a fresh supplier roll (Medium stock ≥ 8), then one `orderTrees(R.userId, 4)` plus `advance(DELIVERY_WAIT)` and `awaitDelivery`, so all four `sale()` calls take from that bay and never order again. If `orderTrees` still fails, the failure text adds `supplier.refreshIn` and the Douglas/Medium stock from `Company.GetSummary` (diagnosis; that would be a real bug, so stop and report).
5. **Test:** CompanyStateService_Test "electric pass advances on its own": owned, one tree dropped, clock +5 → `advanceElectricAll()` finishes it (stage `output`), orders are notified, and the customer-orders pass is not called.
6. **Expected:** headless +1 (**1252/1252** on top of Amendment 1's 1251; otherwise current count + 1); `ui_scan` 0. Studio: step 94 PASS three times in a row (full run, `only={"94"}` twice), server cycle exactly 5, wall cycle ≤ about 7.5 s when the poll starts before the finish. Full run PASS with PEDS in the tree.

## Amendment 3 (2026-12-03, NET4FIX Studio: SupplierOutOfStock everywhere)
**Cause (code; not the 1 s pass):** `advanceElectricAll` only enters sessions with a `queued`/`netting` order and does not yield, so it cannot starve the other passes. The real cause is in the test setup. `refreshAt` is saved from the business clock, which includes the session's `advanceClock` offset; a new Play session starts again at offset 0. So the test profile's saved `refreshAt` lies ahead by the previous run's whole offset plus 240 s. `orderTrees` reacts to `SupplierOutOfStock` with `advance(refreshIn + 1)` (clamped to 86400), but `commands.advanceClock` accepts only 0 < s ≤ 3600 and silently returns nil above that. Once one run has advanced more than about 3,360 s in total, every later session never restocks. NET4FIX's extra `advance(RefreshSeconds + 1)` and the back-to-back reruns crossed that line. Steps 18-88, 49 (0 trees) and soak (0 visits without stock) fail as a result. Live play has no offset, so this is not a game bug.
1. **CompanyStateService** (Studio test helper, next to `setDayForTest`): `restockSupplierForTest(companyId): boolean` sets `state.supplier.refreshAt = self._clock()`, calls `SupplierStockService.refreshIfDue(state, self._clock(), self._randomRoll)`, then revision +1 and `dirty`; false when there is no session.
2. **StudioTestService**: `commands.supplierRestock(arg)`, `arg` = userId (number) or nil (shadow), handled like `setProgression`: `NoActiveSave`, else `success()`.
3. **Base.lua `orderTrees`**: on `SupplierOutOfStock`, `invoke("supplierRestock", userId)` replaces the `advance(...)` line, then one retry as today. **RunPlaytest**: right after R (and S when used) has an active save, before the first step, `invoke("supplierRestock", R.userId)` (and S), so a stale `refreshAt` from older sessions is cleared at the start of every run.
4. **Step 94**: `invoke("supplierRestock", R.userId)` replaces `advance(GameConfig.Supplier.RefreshSeconds + 1)`; `orderTrees(R.userId, 4)` and the diagnosis text stay.
5. **Test:** CompanyStateService_Test "test restock clears a future refreshAt": set `refreshAt = clock + 90000`, stock 0 → `restockSupplierForTest` → every stock ≥ 1, `refreshAt = clock + RefreshSeconds`.
6. **Optional first check in Studio**, before the fix (no code): `Company.GetSummary` for R → `supplier.refreshIn` > 3600 confirms the cause.
7. **Expected:** headless **1263/1263** (1262 + 1); ui_scan 0. Studio: `only={"94"}` PASS twice in a row, then full run back to about 101/101 (no SupplierOutOfStock) and soak 8/8. RateLimited in 41/42/83/84 is expected to go away with the cascade; if it stays, stop and report with the failing action and its `Protocol.allowRequest` bucket (separate diagnosis).
