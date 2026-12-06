# CM2-LAYOUTFREE-b — Fixtures move alone (part b1: save schema 34, shared rules, server)

Written by `planner-high`; implemented by `implementer-opus`; playtested by `playtester`; reviewed by `reviewer` (skill `cm2-task`). Everything below is decided; if something is missing, the implementer stops and reports.

## Goal
The HQ, each checkout station and the netting machine get their own saved spot and turn (`Fixture.Move`, server-checked); customers and staff still reach every queue, counter and the machine. Part b2 (`docs/plans/CM2-LAYOUTFREE-b2.md`) adds the layout-mode selection.

## Split and branch
| Part | Content | Tier |
|---|---|---|
| b1 (this plan) | schema 34, layout model, `Fixture.Move`, world/NPC/staff follow; client compile fixes | L |
| b2 | layout mode selects and moves each fixture; strings; ghost | M |
- Both on `wip/CM2-LAYOUTFREE-b` (b2 on top of b1); merge to `main` only after Thu 2026-12-10 09:00, both parts together, after both Studio PASS.
- Schema 34 unless another task merged 34 first; then the next free number (reviewer checks `SCHEMA_VERSION` on `main` before the merge).

## Source of truth
Owner request 2026-12-06 (every item moves alone except the Loading Bay, the netting machine too) and the base-chat ruling for b; CM2-32/33b (HqFrame, HqMove, H1-H10), CM2-G9d-b, CM2-NET1/3/4, CM2-CHECKOUTCARRY, CM2-SAVETOLERANT.

## Decisions
- **Display trees: not movable in layout mode.** They are stock, not fixtures: customers reserve, walk to and carry them, and `Stock.Store` + `Stock.Place` already move any tree; a layout move would race those reservations for no new outcome.
- **Fixed:** Loading Bay (`Bays`), pickup row, sign, gate, fence, parking, spawn. The work yard stays keep-clear for every fixture; only the netting machine may stand in it, at its default spot.
- **Old saves keep what they show:** the HQ and each checkout get the spot the schema-33 group frame gave them; the netting machine its default.
- **Busy:** HQ and checkouts: today's `npc:checkoutBusy` (`HqBusy`); Netting: `NetBusy` (step 6).

## Implementer tier
Tier: L. Reason: save schema 34 with migration and a replaced remote action with validation.

## Skill checks
- data: versioned field `fixtures`, deep-copied default, migrate 33 -> 34 then validate (invalid = load error, nothing written); only finite grid numbers saved.
- networking: `Fixture.Move` exact keys, types, ranges checked first; NaN/inf refused by `isPlacement`.
- security: the server re-checks every spot against the saved state; idempotency, membership, rate limit from `companies:handle` (as `Hq.Move`); a guard error counts as busy.
- npc-ai: `repost` re-routes after a move; reachability uses the NPCs' own `NpcPath` router.
- luau: `--!strict`; `HqFrame`, `HqMove` stay pure.

## Files
| File | New/Change | Purpose |
|---|---|---|
| src/shared/GameConfig.lua | Change | `HqMove.FixtureIds`, `Anchors`; drop `Anchor`, `GroupIds` |
| src/shared/HqFrame.lua | Change | layout model (API below) |
| src/shared/HqMove.lua | Change | per-fixture check and move |
| src/shared/BusinessState.lua | Change | schema 34, migration, validate |
| src/shared/Protocol.lua | Change | `Fixture.Move` replaces `Hq.Move` |
| src/shared/NpcPath, Stocking, Staff, DecorPlacement | Change | `hq` becomes `HqFrame.Layout?` (step 8) |
| src/server/Services/CompanyHqMove, CompanyStateService, CompanyNetting, CompanyRebirth, WorldService, StaffNpcService, CustomerNpcService, StudioTestService; main.server | Change | steps 3-10 |
| src/client/LayoutMode, DecorPlaceMode, BreakAreaMode, StockingMode.client | Change | compile fixes (step 9) |
| tests/studio/Cases/*, Playtest/Steps/HqMove.lua, new Steps/Fixtures.lua | Change/New | tests below |

## Data and config
- `GameConfig.HqMove` (PROVISIONAL): keep `Grid = 1`, `YawStep = 90`, `IgnoredIds`, `WorkYard`; remove `Anchor`, `GroupIds`; add
  `FixtureIds = { "Stand", "Checkout", "Checkout2", "Checkout3", "Netting" }`,
  `Anchors = { Stand = { x = -8, z = -4 }, Checkout = { x = -12, z = 19 }, Checkout2 = { x = 12, z = 19 }, Checkout3 = { x = -24, z = 19 }, Netting = { x = 36, z = 5 } }`,
  `StationIds = { "Checkout", "Checkout2", "Checkout3" }` (index = station).
- Save schema 34: field `fixtures = { Stand, Checkout, Checkout2, Checkout3, Netting }`, each `{x, z, yaw}` passing `HqFrame.isPlacement`. Field `hqPlacement` removed.
- Migration (chain step after 32 -> 33): `if state.schemaVersion == 33 then state.schemaVersion = 34; state.fixtures = HqFrame.migrateLayout(HqFrame.placementOrDefault(state.hqPlacement)); state.hqPlacement = nil end`.
- `newState` and legacy-v1 path: `fixtures = HqFrame.defaultLayout()`; `validate`: `HqFrame.isLayout(state.fixtures)` replaces the `hqPlacement` line.
- Plot attributes `Fixture<Id>X/Z/Yaw` per id (client preview); `HqX/HqZ/HqYaw` removed.
- Error codes: `UnknownFixture`, `InvalidPlacement`, `OutsideLot`, `KeepClear`, `TooClose`, `HqUnreachable`, `NetUnreachable`, `HqBusy`, `NetBusy` (+ handle's `RateLimited`, `DuplicateRequest`).

## Steps
1. **HqFrame.lua** (`export type Layout = { [string]: Placement }`; internal `about(anchor, p, x, z)` = today's `point` about a given anchor, inverse likewise). API (replaces `default`, `of`, `fromAttributes`, `point`, `inverse`, `box`, `isGroupId`, `groupBoxes`; keeps `isPlacement`, `rotate`, `worldTurn`):
   - `isFixtureId(id: unknown): boolean`; `defaultOf(id: string): Placement` (anchor, yaw 0); `defaultLayout(): Layout`.
   - `isLayout(v: unknown): boolean` exactly the five keys, each `isPlacement`.
   - `layoutOf(state): Layout` deep copy of a valid `state.fixtures`, else default; `placementOrDefault(v): Placement` copy if valid else `defaultOf("Stand")`; `placementOf(layout?, id): Placement` the entry if valid else `defaultOf(id)`.
   - `memberPoint(layout: Layout?, id, x, z): (number, number)` and `memberInverse(...)` about `Anchors[id]`; `memberBox(layout?, id, box): Box` (AABB of both turned corners, keeps `box.id`).
   - `memberBoxes(layout?, id): { Box }` the KeepClear box with that id in its frame; for `"Netting"` also `Customers.Npc.BrowseNettingZone` in the Netting frame with id `"NettingBrowse"`.
   - `keepClear(layout?): { Box }` KeepClear in config order, fixture ids turned in their own frame, others unchanged (nil layout = config table).
   - `attributeName(id, axis)` = `"Fixture" .. id .. axis` (X, Z, Yaw); `layoutFrom(get: (name: string) -> unknown): Layout`, an invalid triple gives `defaultOf(id)`.
   - `migrateLayout(hq: Placement): Layout`: Stand = copy of hq; for each station id s: `x, z = about(Anchors.Stand, hq, Anchors[s].x, Anchors[s].z)`, yaw = hq.yaw; Netting = `defaultOf("Netting")`. (Every station point keeps its world spot.)
2. **HqMove.lua**:
   - `fixedBoxes(input, id, spot)`: KeepClear boxes that are not fixture ids and not IgnoredIds; `memberBoxes(input.hq, other)` for every other fixture id; `WorkYard` unless `id == "Netting"` and spot equals `defaultOf("Netting")`; the break area box.
   - `reachable(layout, level): string?`: H5 as today with `layout` (from `NpcPath.aisle(1)` to `queueSlot(4, s, layout)`, `staffPoint(s, layout)` for s = 1..3, `counterApproach(k, layout)` for k = 1..4; stations 3) -> `"HqUnreachable"`; then N5 (`S = GameConfig.Staff`) from `{ x = S.BayApproachX, z = -22 }` to the Netting-frame `S.NettingApproach`, `S.InputRackApproach`, `S.OutputRackApproach`, and from that output point to `counterApproach(1, layout)` and `{ x = S.Pickup.FirstX, z = S.Pickup.ApproachZ }` -> `"NetUnreachable"`; else nil.
   - `checkInput(input, fixtureId: unknown, spot: unknown): (boolean, string?)` order: `UnknownFixture` -> `InvalidPlacement` -> `OutsideLot` (each member box, today's bounds) -> `KeepClear` -> `TooClose` (trees, then decor, against every member box) -> reachability with `layout = table.clone(input.hq or defaultLayout())`, `layout[fixtureId] = spot`.
   - `check(state, fixtureId, spot)`; `move(state, payload, busy: boolean)`: `UnknownFixture` if the id is not a fixture id; busy -> `NetBusy` for Netting else `HqBusy`; then `checkInput`; on ok `state.fixtures = layoutOf(state)`, `state.fixtures[id] = {x, z, yaw}`, return `(true, table.clone(state.fixtures[id]))`.
3. **BusinessState.lua**: `SCHEMA_VERSION = 34 -- CM2-LAYOUTFREE-b`; data steps above; `clearKeepClearBox(state, id)` takes its box from `HqFrame.keepClear(HqFrame.layoutOf(state))` (older chain steps get the default frame). CompanyRebirth (~98): `state.fixtures = HqFrame.defaultLayout()`.
4. **Protocol.lua**: `FixtureMove = "Fixture.Move"` replaces `HqMove` in `Actions`, in the company action set (line ~90) and in validation: exact keys `{fixtureId, x, z, yaw}` else `UnexpectedField`; `HqFrame.isFixtureId(fixtureId)` else `UnknownFixture`; `isPlacement({x, z, yaw})` else `InvalidPlacement`.
5. **CompanyHqMove / CompanyStateService** renames: `setHqMoveGuard` -> `setFixtureMoveGuard(fn(companyId, fixtureId) -> boolean)`; `setHqMovedHandler` -> `setFixtureMovedHandler(fn(companyId, layout, hqLevel))`; `_moveHq` -> `_moveFixture` (guard gets `payload.fixtureId`); `_notifyHqMoved` -> `_notifyFixtureMoved` (passes `layoutOf(state)`); `npcHqPlacement` -> `npcLayout`; `setHqPlacementForTest` -> `setFixtureForTest(companyId, fixtureId: string?, spot: Placement?)` (nil id = default layout). `HqMove` -> `FixtureMove` in the action set (~947) and dispatch (~1174); flag `hqMoved` -> `fixtureMoved` (~1207, ~1260; rebirth still sets it).
6. **CompanyNetting**: `CompanyStateService:nettingBusy(companyId): boolean` = no session -> false; `session.netLock ~= nil` or `ElectricNetting.lists(state)` has `#input > 0`, `machine ~= nil` or `#output > 0`. **StaffNpcService**: `nettingBusy(companyId): boolean` = a live non-loadTest record of the company in `CarryingToMachine`, `Netting` or `CarryingToRack`.
7. **main.server.lua**: guard `function(companyId, fixtureId) if fixtureId == "Netting" then return companies:nettingBusy(companyId) or staff:nettingBusy(companyId) end; <today's checkoutBusy body> end`; handler: `WorldService.applyHQVisual(plotId, hqLevel, layout)`, `resyncNettingOrders(plotId, companyId)`, `staff:repost(companyId)`; line ~1622 passes `HqFrame.layoutOf(state)`.
8. **Consumers** (`hq` keeps its name, type becomes `HqFrame.Layout?`):
   | Call site | Member |
   |---|---|
   | NpcPath `queueSlot`, `staffPoint`, `counterBox` (station s) | `StationIds[s or 1]` |
   | NpcPath `counterSpot`, `counterApproach`, `counterGap` | `Checkout` |
   | NpcPath `obstacles`: Stand box / Netting box | `Stand` / `Netting` (Bays, fences fixed) |
   | NpcPath `browseKeepOut`: `keepClear(layout)` + BrowseNettingZone | `Netting` |
   | DecorPlacement line ~151 BrowseNettingZone | `memberBox(input.hq, "Netting", zone)` |
   | StaffNpcService `_framed`, door fallback (~369) | `Stand` |
   | StaffNpcService `nettingApproach/inputRackApproach/outputRackApproach(layout)`, machine facing (~143, ~589) | `Netting` (callers pass `self:_hqOf(record)`) |
   | StaffNpcService `repost` | also `role == "Netter"` with `REPOST_STATION` states |
   | WorldService: HQ model, counter `CheckoutCounter` / `_2` / `_3` | `Stand` / `Checkout` / `Checkout2` / `Checkout3` |
   | WorldService NettingMachine: `buildNetting` sets `DefaultPivot`, then places it from `layoutFrom(attributes)`; `applyHQVisual` re-pivots | `Netting` |
   | WorldService ~1462 counter pickup frame and its spot key string | `Checkout` |
   `hqTransform` -> `fixtureTransform(plot, id, p)` about `Anchors[id]`; `applyHQVisual(plotId, level, layout?)` places all five, sets the 15 attributes.
9. **Client compile fixes**: readers of `HqX/HqZ/HqYaw` use `HqFrame.layoutFrom(function(n) return plot:GetAttribute(n) end)`; LayoutMode `hq` selection and DecorPlaceMode HQ session move only `"Stand"`: spot `placementOf(layout, "Stand")`, `HqMove.checkInput(input, "Stand", spot)`, request `Fixture.Move {fixtureId = "Stand", x, z, yaw}`, ghost plates from `memberBoxes({ Stand = spot }, "Stand")`. b2 replaces this.
10. **StudioTestService**: `commands.fixturePlacement(arg)`: `{reset = true}` or `{fixtureId, x, z, yaw}` -> `setFixtureForTest`, then the handler path (world, repost). Remove `hqPlacement`.
11. Done check: `grep -rnE "HqMove\.Anchor|GroupIds|HqFrame\.(of|default|fromAttributes|point|inverse|box|isGroupId|groupBoxes)\(|hqPlacement|Hq\.Move|HqX|HqYaw" src tests` is empty.

## Tests (headless)
Existing tests that passed a group spot P now pass `HqFrame.migrateLayout(P)`; their asserts stay. New:
| Test case file | Test name | Asserts |
|---|---|---|
| HqFrame_Test | `migrateLayout keeps the group geometry` | P = (-8,-4,0), (-2,-10,90), (4,-6,270): queueSlot/staffPoint/counterApproach equal the old group values |
| HqFrame_Test | `isLayout needs exactly the five fixtures` | missing, extra key, yaw 45, NaN -> false |
| HqFrame_Test | `layoutFrom defaults per fixture` | one bad triple -> that id default, others read |
| HqFrame_Test | `keepClear turns each fixture alone` | Checkout2 moved: its box moved, Stand/Checkout unchanged |
| HqMove_Test | `each fixture fits at its default spot` | checkInput(default input, id, defaultOf(id)) ok for all five |
| HqMove_Test | `a checkout moves alone` | Checkout2 to a free spot ok; only `fixtures.Checkout2` changes |
| HqMove_Test | `refusals per fixture` | "Bays" UnknownFixture; yaw 45 InvalidPlacement; Checkout onto Stand KeepClear; tree on spot TooClose |
| HqMove_Test | `netting only home inside the work yard` | Netting (28,-20) KeepClear; a Grid-2 scan finds at least one ok spot outside the yard |
| HqMove_Test | `busy codes` | move(busy) Netting -> NetBusy, Stand -> HqBusy |
| BusinessState_Test | `schema 34 migrates the moved HQ group` | v33 with hqPlacement (-2,-10,90) -> fixtures = migrateLayout, hqPlacement nil, schema 34 |
| BusinessState_Test | `validate refuses a bad layout` | fixtures nil / extra key / bad yaw -> invalid |
| BusinessState_Test | `a new state uses the default layout` | `newState` fixtures = defaultLayout |
| Protocol_Test | `Fixture.Move payload` | ok; extra key UnexpectedField; "Bays" UnknownFixture; x 0.5 InvalidPlacement; Hq.Move unknown |
| NpcPath_Test | `a station follows only its own fixture` | moving Checkout3 moves staffPoint(3) only |
| DecorPlacement_Test | `decor follows the moved netting zone` | decor refused in the moved Netting zone, allowed at the old spot when clear |
| CompanyHqMove_Test | `Fixture.Move saves and notifies` | fixtures[id] set, handler gets the layout; Netting guard true -> NetBusy, unchanged |
Expected count: base count + 16 (1846 at 885a36c7; 1849 with LAYOUTFREE-a merged).

## Playtest (Studio, via playtester)
Smoke run plus:
1. `105 HQ_MOVE` (rewrite): via `Fixture.Move {fixtureId = "Stand"}` the HQ moves, every `CheckoutCounter*` stays; cleanup `fixturePlacement {reset = true}`.
2. New `106 FIXTURE_MOVE` (Steps/Fixtures.lua, needs 03, 104; HQ 2, Cashier, Cashier2): (a) Checkout2 to the first free spot `checkInput` finds on Grid 2 -> ok; `CheckoutCounter_2` within 0.5 stud of its frame point; Cashier2 OnDuty at `staffPoint(2, layout)` within 30 s; a customer buys at station 2. (b) Checkout onto the Stand -> KeepClear. (c) Netting to a free spot outside the yard -> ok, `NettingMachine` follows; a staff-netted order reaches the output rack and the counter; with a tree in the input rack -> `NetBusy`. (d) `flush`, `rejoin`: the 15 attributes equal the save. Cleanup reset.
3. Desktop and phone 666x374: the HQ ghost moves the HQ alone; gamepad: the layout tile stays hidden.

## Acceptance
- `lune run tools/check.luau` PASS with the count above; step 11 grep empty.
- `BusinessState.SCHEMA_VERSION = 34`; a schema-33 save loads with every fixture where it stood; a fresh save gets defaults.
- `Fixture.Move` moves exactly one fixture; refusals leave the save unchanged; replay `DuplicateRequest`.
- Customers reach every queue, cashier post and counter approach; staff reach the machine and the counter; keep-clear zones (Loading Bay path, work yard) hold.
- Merged only after 2026-12-10 09:00 together with b2.

## Risks
- N5 may fail for the default layout if the router's walk area excludes the yard: `each fixture fits at its default spot` shows it; stop and report.
- After the merge RC10 cannot read schema-34 saves.

## Out of scope
b2 work; display trees; gamepad layout mode (CM2-GAMEPAD2).

## Amendment 1 (2026-12-06, after b1 implementation)
1. **Step id:** the new step is `113 FIXTURE_MOVE` (106 is SAVE_TOLERANT, 110-112 SHOPAPPEAL; 113 is free). Every "106 FIXTURE_MOVE" above reads 113.
2. **(c) acceptance:** "a staff-netted order reaches the output rack and the counter" is replaced by: the order appears in the output rack within 90 s, then `loadedOrders` rises by exactly 1 within 90 s (as implemented in Steps/Fixtures.lua).
3. **Step 11 grep:** the grep must list only these allowed hits, nothing else: `src/shared/BusinessState.lua` legacy/migration path (`hqPlacement` in the 32->33 and 33->34 steps), `tests/studio/Cases/BusinessState_Test.lua` migration tests (`hqPlacement`), `tests/studio/Cases/Protocol_Test.lua` negative test (`"Hq.Move"` is unknown). Acceptance line "step 11 grep empty" reads "step 11 grep shows only the allowed hits".
4. **Accepted out-of-list files:** `tests/studio/Playtest/RunPlaytest.lua` (registers Fixtures), `tests/studio/Playtest/Support/Base.lua` and `Support/Fixtures.lua` (read the new plot attributes via `fixturePlacement`), the 8 Cases files with the 33->34 schema checks.
5. **Accepted implementer decisions:** `setFixtureForTest` refuses an unknown id or bad spot; `fixturePlacement` returns `{ok, fixtures}`; WorldService anchors from `HqFrame.defaultOf(id)`; step 105 uses V90 (-8,-12,90), refused spot (-8,2,0), counters stay; HqMove_Test: Stand alone at V270/V90 expects `HqUnreachable`, a migrated group passes per fixture.
