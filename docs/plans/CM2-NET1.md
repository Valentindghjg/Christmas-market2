# CM2-NET1 — Manual netting machine and the net-before-car flow

Written by `planner-high`; implemented by `implementer-opus`; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

**HOLD (dispatcher 2026-12-02):** schema 26 must not reach RC8. Commit and push only to `wip/CM2-NET1`; merge to `main` only after the owner has published CM2-RC8.

## Goal
A sold tree is netted at a manual machine right of the bays ("Net tree!", 2 s hold) before it can be loaded; netting never costs stars.

## Source of truth
PRODUCT_SPEC "Tree netting machine"; DECISION_LOG 2026-11-30 "tree netting machine" (rulings 1-3, 6, 7, numbers); backlog CM2-NET1 (a)-(h). Schema **26** (ONB3 took 25).

## Implementer tier
Tier: L. Reason: schema 26 migration, new validated action with a lock, core loop.

## Skill checks
- data: pure migrate step 25→26, then validate; schema-25 saves load without loss.
- networking/security: `Order.Net` payload exactly `{ orderNumber }`; server checks plot, reach, carrier, lock holder, hold time; client never sends time or state.
- Rate limit: `Order.Net` runs through `handle` (10/10 s per action, 40/10 s global); hold events never touch the save.
- Idempotent: replayed `requestId` returns the recorded result; netting a netted order is a no-op success; `expiresAt` grows once.
- npc-ai: staff states time out and release the claimed order on failure or despawn.
- luau: `--!strict`; critical sections never yield; the lock is never saved.

## Files
Shared: `GameConfig`, `LotArt`, `Stocking`, `NpcPath`, `BusinessState`, `Protocol`, `Localization` (all Change). Server: **new** `Services/CompanyNetting.lua` (lock mixin) and `Services/NettingWorld.lua` (machine, net look, hint); Change `CustomerOrderService`, `CompanyStateService`, `CompanyStaff`, `WorldService`, `StaffNpcService`, `StaffNpcWorld`, `StudioTestService`, `main.server.lua`. Client: `WorldLabels.client.lua`. Tests: Cases below; runner `Support/Base.lua`, `Steps/Core|Npc|Reviews|Soak|Staff.lua`, **new** `Steps/Netting.lua`, `RunPlaytest.lua`.

## Data and config
- `GameConfig.Netting` (PROVISIONAL, DECISION_LOG): `ManualPushSeconds = 2`, `ReviewAllowanceSeconds = 15`, `HoldToleranceSeconds = 0.25`, `LockGraceSeconds = 3`, `Machine = { x = 36, z = 3, sizeX = 4, sizeZ = 3, height = 4 }` (lot frame, centre).
- `GameConfig.Placement.KeepClear` append `{ id = "Netting", minX = 32, maxX = 40, minZ = 0, maxZ = 6 }` (inside `BrowseNettingZone`, which stays unchanged; right of the bays = lot +z, as on every plot, mirrored plots via `lotPosition`).
- `GameConfig.Staff.NettingApproach = { x = 28, z = 4.5 }` (outside inflated Bays/Netting).
- `LotArt.PATHS.NettingMachine = "Props/NettingMachineManual"`, `LotArt.PATHS.TreeNet = "Props/TreeNet"` (CM2-NET2 art slots); `LotArt.NETTING = { x = Machine.x, z = Machine.z }`.
- Order fields (schema 26): `netStage` nil | "queued" | "netting" | "netted"; `netMethod` nil | "manual" | "electric". NET1 writes only `"netted"`/`"manual"`; validate rejects other types/values.
- `state.onboarding.netHintDone` boolean (required from 26); new saves false.
- **Migration 25→26** (in `BusinessState.migrate`, after the 24→25 block): set `schemaVersion = 26`; every open order gets `netStage = "netted"`, `netMethod = "manual"` (expiresAt unchanged); `onboarding.netHintDone = false`; call `BusinessState.clearNettingBox(state)`. Legacy v1 path: onboarding gets `netHintDone = false`; `new()` too.
- `BusinessState.clearNettingBox(state): number` (returns trees moved): for each placement in sorted `placementId` order whose circle (`Stocking.radius(sizeId)`) hits `Stocking.keepClearBox("Netting")`: remove the placement and its `reservations` entry; `bay = Receiving.storeBay(state, speciesId)`; if `bay` and `storageUsed + 1 <= storageCapacity` and `Receiving.add(state, bay, speciesId, sizeId, 1)` then stored; else credit `GameConfig.wholesaleFor(speciesId, sizeId) or 0` to `cash` and `BusinessState.record(state, "MigrationRefund", refund)` when refund > 0. Then if `Stocking.breakAreaBox(state.breakArea)` overlaps the Netting box, `state.breakArea = Staff.defaultBreakArea(state)`.

## Steps
1. **Config/LotArt/Stocking/NpcPath** as in Data. `Stocking.hitsBox(x, z, r, box): boolean` = today's local; `Stocking.keepClearBox(id)` errors on unknown id. `NpcPath.obstacles()` order: Stand, Counter, Bays, Netting (Clearance), FenceLeft, FenceRight; update its comment.
2. **BusinessState**: `SCHEMA_VERSION = 26`; validation of order fields and `isOnboarding` (adds `netHintDone`); migration as in Data.
3. **CustomerOrderService**:
   - `net(state, userId, orderNumber, method: string): (boolean, any)`: `UnknownOrder`; `carriedBy ~= userId` → `NotCarrying`; already netted → `true, orderNumber` (no change); else `netStage = "netted"`, `netMethod = method`, `expiresAt += ReviewAllowanceSeconds`; returns `true, orderNumber`.
   - `load`: after the `WrongCar` check, `netStage ~= "netted"` → `NotNetted` (existing error order unchanged).
   - `complete`: `pickup = max(0, timestamp - soldAt - (netted and ReviewAllowanceSeconds or 0))`; stars and `textKey` use this pickup.
   - `summary`: each order row adds `netted = order.netStage == "netted"`; top level adds `netHint = onboarding.netHintDone == false and some order is not netted` (false when `onboarding` is not a table).
4. **CompanyNetting.lua** (mixin, `install(CompanyStateService)` like CompanyStaff; copy its `withLive` pattern). Runtime lock `session.netLock = { userId, orderNumber, since }`, never saved; `self._holdClock` (default `os.clock`, set in `new()`; tests replace). Stale = `holdClock - since > ManualPushSeconds + LockGraceSeconds`.
   - `netHoldBegin(companyId, userId): (boolean, string?)`: player's carried order (`carriedBy`) else `NotCarrying`; netted → `AlreadyNetted`; live lock of another user → `MachineBusy`; else set lock. No revision change.
   - `netHoldEnd(companyId, userId)`: clears the lock only if held by `userId` and `holdClock - since < ManualPushSeconds - HoldToleranceSeconds` (early release; a completed hold stays for `Triggered`).
   - `clearLockFor(session, userId)` (module function).
   - `_netOrder(session, state, userId, orderNumber)` (no yield): `UnknownOrder`; `NotCarrying`; netted → `true, orderNumber`; lock nil/stale → `HoldRequired`; other holder → `MachineBusy`; other order or `holdClock - since < ManualPushSeconds - HoldToleranceSeconds` → `HoldRequired`; then `CustomerOrderService.net(..., "manual")`, `session.netLock = nil`, `onboarding.netHintDone = true`.
   - `staffNetBegin/staffNetFinish(companyId, orderNumber)`: same with `StaffConfig.CarrierUserId`; finish does `revision += 1`, `dirty`, `_notifyOrders`.
   - `netLockForTest(companyId, held: boolean)`: holder userId `-1`, orderNumber 0, `since = holdClock()`.
5. **CompanyStateService**: install mixin; `Order.Net` in `MEMBER_ACTIONS`, `ORDER_ACTIONS`; dispatch `self:_netOrder(session, state, userId, payload.orderNumber)`. `releaseCarried`, `Order.Release` success and `staffReleaseOrder` call `clearLockFor` (carrier id for staff). `staffPeekOrder` returns `netted`.
6. **Protocol**: `OrderNet = "Order.Net"`, in `actionSet`; validate with the Carry/Release branch (only `orderNumber`).
7. **NettingWorld.lua** (ctx like `LotArtWorld.Ctx`):
   - `machine(plot, ctx): Model` "NettingMachine" at `lotPosition(Machine.x, Machine.z)`, yaw `LotArt.roadYaw`; invisible collidable anchor `MachineBase` (sizeX × height × sizeZ on `lotTop`); art `PATHS.NettingMachine` via `LotArt.choose`, else primitive (≤ 8 parts, `Metal` 163,162,165: 4 legs 0.3×2.4×0.3, lying cylinder `Funnel` 3×2.2×2.2 at height 3, `NetRoll` 0.8); `LotArtMode`; STRUCTURE_GROUP.
   - Prompt `NetTree` on `MachineBase`: ActionText "Net tree!", `HoldDuration = ManualPushSeconds`, `MaxActivationDistance = InteractDistance - 2`, no line of sight, key E, `PromptKind = "NetTree"`.
   - Billboard `NetHint` on `MachineBase` (Enabled false, AlwaysOnTop, MaxDistance 80, offset y 4): label `Arrow` "▼", label `Text` with `HintKey = "netHint"` (no `LabelKind`: not decluttered).
   - `applyNetLook(model, netted)`: sets attribute `Netted`; netted: art `PATHS.TreeNet` scaled to the tree's bbox height, else part `NetOverlay` = upright cylinder (bbox height, diameter 0.75·min(x,z)) on the bbox centre, Fabric 236,236,228, Transparency 0.45, no collide/query/touch, Massless, Anchored like the PrimaryPart.
   - `setHint(plot, visible)`.
8. **WorldService**: build the machine per plot after `buildReceiving`; `nettingTarget(plotId): BasePart?`; `setNetHint(plotId, visible)`; `setNettingHandlers({ holdBegan, holdEnded, triggered })` wired to the prompt's server events (`PromptButtonHoldBegan`, `PromptButtonHoldEnded`, `Triggered`) with `(player, plotId)`. `attachCarriedTree(..., netted: boolean?)` and `attachNpcTree(..., netted: boolean?)` apply the look before welding. Pickup trees use `order.netted`; an existing pickup whose `Netted` differs is rebuilt.
9. **main.server**: handlers check CompanyReady, own plot, reach to `nettingTarget`; holdBegan → `netHoldBegin` (toast only `machineBusy`); holdEnded → `netHoldEnd`; triggered → `performOrderAction(OrderNet, { orderNumber = carried })`. `orderReachAllowed`/`ORDER_REACH_ACTIONS` cover `OrderNet`. `ORDER_ERROR_KEYS` add `NotNetted = "notNetted"`, `MachineBusy = "machineBusy"`. On `OrderNet` success re-attach the carried tree netted; `orderLook` also returns `netted`; `syncCarriedVisual` re-attaches when `Netted` differs. Orders-changed handler calls `WorldService.setNetHint(plotId, summary.netHint == true)`. `orderCallbacks.netBegin(player)` / `net(player)` for the test service.
10. **Staff**: FSM adds `CarryingToMachine` (leg) and `Netting` (leg false), both timeout `LegTimeoutSeconds`, UI "Working". After a claim: `job.netted` → `CarryingToCar`, else walk to `Staff.NettingApproach`. `Netting`: no lock yet → `staffNetBegin` (retry each step); with lock and `ManualPushSeconds` elapsed → `staffNetFinish`; ok → `holdTree(..., true)` and `CarryingToCar`; finish refused or state timeout → `staffReleaseOrder` + `_afterJob`. `_remove` with a claimed job also releases (clears the lock). `holdTree(staffId, sizeId, speciesId, netted?)` passes `netted` on.
11. **StudioTestService**: `prompt` kind `net` = `netBegin`, wait `ManualPushSeconds + 0.1`, `net`; command `netBusy { userId, on }` → `netLockForTest`; snapshot rows carry `netted`.
12. **WorldLabels**: `NetTree` → ActionText `promptNet`, ObjectText ""; each `NetTree` prompt `Enabled` locally = own `CarriedTree` has `Netted == false` (refresh on CharacterAdded, character ChildAdded/Removed). `HintKey` labels → `UiKit.localized(key)`.
13. **Localization** (en / de): `promptNet` "Net tree!" / "Baum einnetzen!"; `netHint` "Net tree!" / "Baum einnetzen!"; `notNetted` "Net it first!" / "Erst einnetzen!"; `machineBusy` "Machine busy" / "Maschine belegt".
14. **Existing tests**: current-schema literal 25 → 26; the frozen-schema-23 keep-clear test exempts `Netting` (schema 26 clears it); StaffNpcService fakes expecting `CarryingToCar` after a claim return `netted = true`. Any other changed test or golden (NpcPath route, tree in the box): stop and report.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| SaveMigration_Test | schema 25 save migrates to 26 with netted orders | schema-25 fixture, 2 open orders → `netted/manual`, expiresAt same, `netHintDone` false, valid |
| SaveMigration_Test | schema 26 stores netting-box trees back | tree at (36,3) Medium → bay +1, placement gone; tree at (-30,-20) kept |
| SaveMigration_Test | schema 26 refunds a netting-box tree without room | storage full → cash + wholesale, `MigrationRefund` entry |
| SaveMigration_Test | schema 26 moves a break area off the machine | break area (36,3) → `defaultBreakArea` |
| BusinessState_Test | validate rejects bad net fields | bad `netStage`/`netMethod`, onboarding without `netHintDone` → invalid |
| CustomerOrderService_Test | load refuses an un-netted order | `NotCarrying`/`WrongCar` keep precedence, then `NotNetted` |
| CustomerOrderService_Test | net is idempotent and extends expiry once | twice → ok both, expiresAt +15 once |
| CustomerOrderService_Test | fast netted load gets 5 stars | load at soldAt + 15 + StarMaxSeconds[5] → 5 stars |
| CustomerOrderService_Test | netting alone never expires an order | net at patience − 1, `expire` at patience + 1 → 0 |
| CustomerOrderService_Test | summary shows netted and the hint | rows `netted`; `netHint` true/false cases |
| CompanyStateService_Test | Order.Net needs a completed hold | no hold / short hold → `HoldRequired`; full hold → ok, revision +1, `netHintDone` true |
| CompanyStateService_Test | a second holder gets MachineBusy | B `netHoldBegin` and B `Order.Net` → `MachineBusy` |
| CompanyStateService_Test | Order.Net replay is idempotent | same requestId → same response; netted order → ok, expiry not extended again |
| CompanyStateService_Test | the machine lock clears and goes stale | early hold end, release, `releaseCarried` clear it; stale lock taken over |
| CompanyStateService_Test | staff nets then loads | `staffNetBegin`/`staffNetFinish`/`staffLoadOrder` ok |
| Protocol_Test | Order.Net payload is validated | extra key, non-integer, missing → rejected |
| StaffNpcService_Test | Lot Worker nets on the way to the car | WalkingToPickup → CarryingToMachine → Netting → CarryingToCar, finish once |
| StaffNpcService_Test | Lot Worker releases when the machine stays busy | Netting timeout → `staffReleaseOrder` |
| GameConfig_Test | netting machine keeps the lot clear at every level | levels 0..max: box in lot; no overlap with other KeepClear, HQ footprints, `Path.Counter`, queue slots ± Clearance, gate fences, truck x ≥ 43, apron; machine inside box and `BrowseNettingZone`; `toWorld/fromWorld` round trip both facings |
| NpcPath_Test | staff points stay outside the netting obstacle | pickupApproach 1..4, LotWorkerPost, NettingApproach, bayApproach 1..4 not strictly inside any obstacle; route post → NettingApproach clear |
| Stocking_Test | no tree on the netting machine | `Stocking.check` (36,3) → `KeepClear` |
| LotArt_Test | netting art slots are declared | both paths `isValidPath`; `LotArt.NETTING` = config |

## Playtest (Studio, via playtester)
Studio now (save, core loop) and the **full run** (runner/core-loop change), on branch `wip/CM2-NET1`. New file `Steps/Netting.lua`, installed after `Storm`.
1. `88 NET_FLOW` (needs 03): (a) R's plot has `NettingMachine.MachineBase` with `NetTree` (HoldDuration 2), lot-frame centre inside KeepClear `Netting`. (b) sale → order N `netted` false; `NetHint` Enabled true; carry; `act Order.Load` → `NotNetted`, order open. (c) `netBusy on` → `act Order.Net` → `MachineBusy`; `netBusy off`. (d) `act Order.Net` → `HoldRequired`. (e) teleport far → `act Order.Net` → `OutOfReach`. (f) teleport to machine, `prompt net` → `netted` true, expiresAt +15, `CarriedTree.Netted` true, `NetHint` Enabled false. (g) car, `prompt load` → order gone, stars 5.
2. `89 NET_REJOIN` (needs 88): order A netted then `Order.Release`, order B un-netted; `rejoin` → A netted, B not; pickup trees' `Netted` attributes match; `NetHint` false.
3. Every existing successful load nets first (Base helper `net(n)`: teleport to `MachineBase`, `prompt("net", n)`); star expectations subtract 15 (floor 0). Full 90/90, soak 8/8 PASS.

## Acceptance
- Checks: `lune run tools/check.luau` PASS, expected **1146/1146** (1124 + 22).
- Backlog (a)-(h) met; Studio: full run PASS, steps 88 and 89 PASS, `MachineBusy` and `NotNetted` seen, rejoin keeps net state.
- Code only on `wip/CM2-NET1` until RC8 is published.

## Out of scope
Netter (NET3), electric machine, racks, bonus (NET4), final models (NET2), tutorial steps, stages `queued`/`netting` in play.

## Amendment 1 (2026-12-02, from CM2-NET2 wiring contract)
Ticket: a netted tree is squeezed narrower. Replaces step 7 `applyNetLook` and the art part of step 7 `machine`; HOLD above unchanged. NET2 art may not exist yet: the fallbacks below are the tested path.
- **LotArt** (pure): `LotArt.NET_SQUEEZE = 0.5`; `LotArt.TREE_NET_HEIGHT = 10`; `LotArt.netScale(treeHeight: number): number` = `treeHeight / TREE_NET_HEIGHT` (errors on non-positive).
- **`applyNetLook(model, netted)`**: always sets attribute `Netted`. Not netted, or attribute `NetSqueezed` already true: nothing more (idempotent; a netted look is never undone, rebuilds use fresh models). Netted:
  1. Read before changing: `pivot = model:GetPivot()`, `cf, size = model:GetBoundingBox()`; `treeHeight = size.Y`; foot = `pivot:PointToWorldSpace(Vector3.new(ax, minY, az))` where `(ax, az)` = PrimaryPart position in pivot space (trunk axis) and `minY` = bbox bottom in pivot space.
  2. Squeeze: every BasePart descendant (excluding `NetOverlay`/net clone): in pivot space, `offset.X`, `offset.Z` from the trunk axis × `NET_SQUEEZE` (Y kept, rotation kept); `Size = Vector3.new(Size.X * NET_SQUEEZE, Size.Y, Size.Z * NET_SQUEEZE)`. Set `NetSqueezed = true`.
  3. Net: `LotArt.choose(..., PATHS.TreeNet)` art → clone, `ScaleTo(LotArt.netScale(treeHeight))`, `PivotTo` so attachment `NetBase` world position = foot (yaw = model pivot yaw); name `TreeNet`, parent `model`. Else the procedural `NetOverlay` (step 7 values, diameter from the squeezed bbox: 0.75·min(x, z) after step 2).
  4. All net parts: CanCollide/CanQuery/CanTouch false, Massless, Anchored like the PrimaryPart; welded to the PrimaryPart (`WeldConstraint`) when it is unanchored.
  `attachCarriedTree`/`attachNpcTree`/pickup trees call it before welding (step 8 unchanged).
- **Machine art** (step 7 `machine`): art `Props/NettingMachineManual` found → pivot at `lotPosition(Machine.x, Machine.z)` on `lotTop`, yaw `roadYaw`; its collider part `Body` (4 × 3 × 4 art, matches sizeX 4 × height 4 × sizeZ 3) is renamed `MachineBase`, Transparency 1, Anchored, CanCollide true, and carries prompt and billboard; no separate anchor is built. Attachments `Mouth` (funnel top, bay side) and `Exit` (barrel end, road side) stay unused by NET1 (NET3/NET4 use them). Fallback primitive: as step 7, plus attachments `Mouth` and `Exit` on `MachineBase` at its top back centre / bottom front centre, so both paths expose the same names. Step 88(a) reads `MachineBase` either way.
- **Tests**: LotArt_Test adds `net look constants` (`NET_SQUEEZE` 0.5; `netScale(10)` 1, `netScale(5)` 0.5; `netScale(0)` errors). Acceptance count **1147/1147** (1124 + 23). Playtest 88(f) adds: `CarriedTree` bbox width ≤ 0.6 × the un-netted width read in 88(b), and it has a `TreeNet` or `NetOverlay` child.

## Amendment 2 (2026-12-02, implementer stop at 1107/1124)
Rulings on the 17 failing existing tests; these edits are now allowed (no others, step 14's stop rule still holds):
1. **Un-netted loads** (`NotNetted`): `CustomerOrderService_Test` (the 6 tests): call `CustomerOrderService.net(state, userId, n, "manual")` after carry and before load, and add 15 to the load timestamp wherever stars, reputation gain or `textKey` are asserted (expected values stay). `CustomerNpcService_Test` (2) and `CompanyStateService_Test` "loading notifies one review": right after the order exists set `order.netStage = "netted"`, `order.netMethod = "manual"` in the session state and add 15 to the load clock where stars are asserted. The real hold path is covered by the new CompanyStateService tests.
2. **StaffNpcService_Test** (real CompanyStateService): the harness sets `h.service._holdClock` to the same fake clock that drives staff ticks, so staff really net. `addOrder(h, ..., netted: boolean?)` gains a last param defaulting `true` (sets `netStage = "netted"`, `netMethod = "manual"`); the 7 existing tests keep their path. New helper `markNetted(h, orderNumber)` is called by the restock tests after `npcSettle` creates its order. The leg-state count test expects **7** (`CarryingToMachine` added). The two new staff tests use `addOrder(..., false)`; the busy test holds the lock with `netLockForTest(companyId, true)` and ticks past `LegTimeoutSeconds`.
3. **Test lock holder**: `netLockForTest` uses holder `CompanyNetting.TEST_HOLDER = -999999` (never a Studio local player id, those are -1..-8, nor `CarrierUserId` 0). Step 88(c) expects `MachineBusy`.
4. **Implementer decisions accepted**: art collider `Collider_Body` is the `MachineBase` (replaces Amendment 1's `Body`); squeeze halves the flat axes in pivot space; without PrimaryPart the net follows the first BasePart in `GetDescendants` order; `syncPlotWorld`/`clearPlotVisuals` set the hint (false on clear); `staffReleaseOrder` clears the carrier's lock even when the release fails.

**Remaining step-14 work**: the 23 new headless tests (Tests table plus Amendment 1's LotArt test); `Support/Base.lua` helper `net(n)` (teleport to `MachineBase`, `prompt("net", n)`) exported on `ctx`; `net(n)` before every successful `prompt("load", n)` in `Steps/Core.lua` (263, 317 if it expects success), `Npc.lua` (`loadAndAwaitDeparture`), `Reviews.lua` (`loadAt`), `Soak.lua` (165-167) and every Lot-Worker-free load in `Staff.lua`; star/gain expectations of netted loads subtract 15 (floor 0, Core 260-261, Reviews); Staff.lua timeouts for Lot Worker loads +10 s (netting detour); new `Steps/Netting.lua` with `88 NET_FLOW` and `89 NET_REJOIN` (plus Amendment 1's 88(f) check), installed in `RunPlaytest.lua` after `"Storm"`.

**Acceptance**: `lune run tools/check.luau` **1147/1147**; full 90/90, soak 8/8.
