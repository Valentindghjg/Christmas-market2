# CM2-BROWSE — Customers stroll from tree to tree

Written by: `planner-high` (Opus 5.5, medium). Implemented by: the agent for the tier below. Playtested by: `playtester` (Haiku 5.5). Reviewed and committed by: `reviewer` (Sonnet 5.5, high). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A customer no longer stands 6 s in one spot: after walking in it visits 2–4 displayed trees (a short look at each, facing the tree), then picks the last one and buys as today, or walks out after the last stop.

## Source of truth
- DECISION_LOG 2026-11-30 "20 decorations and a hot chocolate vending machine", **Addendum 2**, planner rulings (1)–(5) (OWNER DECIDED; overrides the OBSERVED "decides at the entrance").
- PRODUCT_SPEC top bullet "20 decorations", Addendum 2; backlog entry CM2-BROWSE Accept (a)–(d).
- Today's FSM: `src/server/Services/CustomerNpcService.lua` (`Fsm`, `ENTRY`, `STEP`, `_decide`); geometry `src/shared/NpcPath.lua`.

## Implementer tier
Tier: L. Reason: the stock reservation now starts earlier and is held across the browse (reservation lifetime, `ReservationSeconds`, sale expiry and the decision timing of the core loop), plus a new read path into the company session.

## Skill checks
- npc-ai: decisions and movement stay server-side; the browse is a bounded sub-state of `Browsing` with a per-leg timeout (snap) and an overall timeout; every exit cleans up (reservation, queue, avatar) through the existing paths.
- npc-ai: no PathfindingService; reuse `NpcPath.route` (box router) once per stop, never per tick.
- performance: server heartbeat + physics ≤ 16 ms per 5-s window with 24 customers (existing `serverWorkOk`); no per-tick allocation beyond today's (stop list built once on entering `Browsing`).
- luau: `--!strict`, typed `BrowseTree`/`BrowseStop`; pure functions headless-testable; no yields inside `_withSession`.
- collaboration: odds and economy unchanged (ruling 1); netting zone PROVISIONAL.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | Npc browse keys, `ReservationSeconds`, `MaxVisitSeconds`; remove `BrowseSeconds` |
| `src/shared/NpcPath.lua` | Change | `browseKeepOut()`, `browseSpot()` |
| `src/server/Services/CustomerNpcService.lua` | Change | browse sub-state, `browseRoute`, `_decide` split, snapshot fields |
| `src/server/Services/CompanyStateService.lua` | Change | `npcBrowseTrees` (read-only) |
| `tests/studio/Cases/CustomerNpcService_Test.lua` | Change | 7 new tests, 1 adjusted |
| `tests/studio/Cases/NpcPath_Test.lua` | Change | 2 new tests |
| `tests/studio/Cases/GameConfig_Test.lua` | Change | formulas + 1 new test |
| `tests/studio/Cases/NpcTransactions_Test.lua` | Change | `165` → `235` |
| `tests/studio/Playtest/Steps/Npc.lua` | Change | step 38 extended, new steps 83, 84, header comment |
| other runner steps (see Step 6) | Change | wait budgets + `BrowseMaxSeconds` |
| `docs/GAME_DESIGN.md` | Change | line 40: browse sentence |

## Data and config
`GameConfig.Customers.Npc` (no save schema change, no migration):
| Key | Value | Tag |
|---|---|---|
| `BrowseSeconds` | removed (no other reader besides GameConfig_Test) | — |
| `BrowseStopsMin` | 2 | PROVISIONAL (owner ruling 4) |
| `BrowseStopsMax` | 4 | PROVISIONAL (owner ruling 4) |
| `BrowsePauseSeconds` | 1.5 | PROVISIONAL (owner ruling 4) |
| `BrowseLegTimeoutSeconds` | 15 | PROVISIONAL (lot diagonal ≈ 130 studs at walk speed 10) |
| `BrowseMaxSeconds` | 70 | ≥ 4 × (15 + 1.5) = 66 |
| `BrowseNettingZone` | `{ minX = 30, maxX = 40, minZ = 0, maxZ = 10 }` | PROVISIONAL, lot frame: right of the bays seen from the lot facing them (+z); comment: "CM2-NET1 places the machine inside this box or moves the box" |
| `ReservationSeconds` | 165 → **235** | ≥ 70 + 2×20 + 1 + 117 + 3 = 231; update its comment |
| `MaxVisitSeconds` | 360 → **420** | ≥ 2.5 + 4×20 + 70 + 1 + 117 + 3 + 120 + 10 = 403.5 |

## Steps
1. **NpcPath** (after `obstacles`):
   - `NpcPath.browseKeepOut(): { Box }` — every `GameConfig.Placement.KeepClear` box (all ids, incl. Stand, Checkout = queue L, Gate, Pickup, Bays, Spawn, Sign) and `Npc.BrowseNettingZone` (id `"Netting"`), each inflated by `Npc.Clearance` with the existing `inflate`; order: KeepClear order, then Netting.
   - `NpcPath.browseSpot(tree, level: number): Point?` — same 4 candidates and the same `d` as `approach` (z+d, z−d, x+d, x−d); a candidate is valid when `inLot(candidate, level)` and not `strictlyInside` any box of `obstacles()` or `browseKeepOut()`; returns the first valid one, else **nil** (no centre fallback). nil for a tree without numeric x/z.
2. **CompanyStateService** (next to `npcDecide`): `function CompanyStateService:npcBrowseTrees(companyId: string, visitId: string): { BrowseTree }` — read-only, no `_withSession`, no revision bump; `{}` without a session. Returns every `state.layout.placements` entry whose `state.reservations[placementId]` is nil or reserved by `visitId` (match on the reservation's customer id field as `npcCancel` does) and whose transform has numeric x/z, as `{ placementId, x, z, sizeId }`, sorted by `placementId`.
3. **CustomerNpcService — pure route** (exported, static): `export type BrowseTree = { placementId: string, x: number, z: number, sizeId: string? }`, `export type BrowseStop = { placementId: string, spot: Point, tree: Point }`.
   `function CustomerNpcService.browseRoute(start: Point, trees: { BrowseTree }, chosenId: string?, count: number, level: number): { BrowseStop }`:
   - candidates = trees except `chosenId` with `NpcPath.browseSpot ~= nil` (input order).
   - chosen stop (when `chosenId` is in `trees`): spot = `browseSpot(chosen)` or else `NpcPath.approach(chosen, level)` (today's spot; documented fallback); if both nil, spot = tree centre.
   - with a chosen tree: take `min(count − 1, #candidates)` others greedily, each time the candidate with the least `distance(prev, spot) + distance(spot, chosenSpot)`, then append the chosen stop last. Without: take `min(count, #candidates)` greedily by least `distance(prev, spot)`. `prev` starts at `start` and becomes each taken spot. Ties: lower `placementId` (string compare). No tree twice.
   - `count < 1` is treated as 1. Returns `{}` when nothing qualifies.
4. **CustomerNpcService — FSM**:
   - `Fsm.Browsing = { timeout = Npc.BrowseMaxSeconds, onTimeout = "WalkingToTree" }` (onTimeout stays for the exit table; the real exit is `visit.browseExit`).
   - `_decide(visit): boolean` no longer enters a state: on success it sets the fields as today and `visit.pickSpot = nil`, returns true; on failure it sets `visit.decision`, logs, returns false. `giveUpForTest`, `_releaseIfHeld` unchanged.
   - New `ENTRY.Browsing(self, visit, now)`:
     1. `local picked = self:_decide(visit)` (same call, same roll: ruling 1).
     2. `visit.browseExit = if picked then "WalkingToTree" else "WalkingOut"`.
     3. Stops: if picked or `visit.decision == "NoEligibleStock"`: `trees = self._companies:npcBrowseTrees(visit.companyId, visit.id)` (pcall-free; a non-table result counts as `{}`); `count = Npc.BrowseStopsMin + (visit.seq % (Npc.BrowseStopsMax − Npc.BrowseStopsMin + 1))`; `visit.browseStops = CustomerNpcService.browseRoute(self:_position(visit) or visit.goal, trees, if picked then visit.placementId else nil, count, visit.level)`. Any other failure code: `visit.browseStops = {}`.
     4. If picked: `visit.pickSpot` = spot of the last stop whose `placementId == visit.placementId` (nil if absent).
     5. `visit.browseIndex = 1`, `visit.browseLooks = {}`; if `#browseStops == 0` → `self:_enter(visit, visit.browseExit)`; else `visit.browsePhase = "walk"` and `self:_startRoute(visit, stops[1].spot, now)`.
   - New `STEP.Browsing(self, visit, now)` (replaces today's):
     - `timedOut(visit, now)` → `self:_enter(visit, visit.browseExit)`; return.
     - phase `"walk"`: `if self:_advance(visit, now)` → `_beginLook(visit, now, false)`; elseif `elapsed(now, visit.legStartedAt, Npc.BrowseLegTimeoutSeconds)` → `self:_snap(visit)` then `_beginLook(visit, now, true)`.
     - phase `"look"`: once `elapsed(now, visit.lookAt, Npc.BrowsePauseSeconds)`: `browseIndex += 1`; next stop exists → phase `"walk"`, `_startRoute(visit, stop.spot, now)`; else `_enter(visit, visit.browseExit)`.
   - `CustomerNpcService:_beginLook(visit, now, snapped: boolean)`: `stop = browseStops[browseIndex]`; `pos = self:_position(visit)`; append `{ placementId = stop.placementId, distance = if pos then NpcPath.distance(pos, stop.spot) else nil, snapped = snapped }` to `visit.browseLooks`; `self:_call("face", visit.id, stop.tree)`; `visit.browsePhase = "look"`; `visit.lookAt = now`.
   - `ENTRY.WalkingToTree`: route to `visit.pickSpot` when set, else today's `NpcPath.approach(...)` / `_stay`.
   - `newVisit` adds `browseStops = {}`, `browseIndex = 1`, `browsePhase = nil :: string?`, `lookAt = nil :: number?`, `browseLooks = {}`, `browseExit = nil :: string?`, `pickSpot = nil :: Point?`.
   - Clocks (ruling 3): `queuedAt` (ENTRY.Queued), the settle `queueSeconds` and the order's pickup timer stay where they are; nothing reads `startedAt` except the visit cap.
5. **Snapshot**: each visit entry adds `browse = { planned = #visit.browseStops, looks = table.clone(visit.browseLooks), stops = <list of stop placementIds> }`.
6. **Runner** (`tests/studio/Playtest/Steps/Npc.lua`, follow the pattern and dependency list of step 78; update the header comment with the 38/83/84 details):
   - Step 38 `NPC_GIVE_UP`: `goneFirst` budget 45 → 90 s and message "after 90 s"; during the poll keep the last `customer.browse`; after it is gone check `#looks >= 2` (2 Douglas are shown) and no look `snapped`; history check unchanged.
   - Step 37: unchanged code; its 150-s wave deadline stays.
   - Every other runner wait that covers a spawned customer passing `Browsing` (grep `npcVisit`, `npcNextArrival`, `WaitingAtCar`, `findNpc` in `Steps/Checkout.lua`, `Funnel.lua`, `Staff.lua`, `Tutorial.lua`, `Soak.lua`) gets `+ GameConfig.Customers.Npc.BrowseMaxSeconds` added to its seconds budget; list each changed line in the report. Soak timings (`03`) are not changed.
   - New step **83 `NPC_BROWSE`** (deps `{ "03" }`, wrapped in `withNpcCleanup`): `ensureDouglas(4)`; check `PhysicsService:CollisionGroupsAreCollidable(Groups.Npc, Groups.Player) == false`; `npcVisit(8)`; poll (90 s) until the visit's state is past `Browsing` (`WalkingToTree` or later); then from the last snapshot: `browse.planned` in 2..4, `#looks == planned`, looks' placementIds distinct, last look `== customer.placementId`, every look `distance <= Npc.ArriveRadius + 0.5` and not `snapped`, `customer.snaps == 0`. Return "browse buy: N stops, chosen last".
   - New step **84 `NPC_BROWSE_PERF`** (deps `{ "03" }`, `withNpcCleanup`): `ensureDouglas(12)`; spawn 4 visits `npcVisit(8)`, `npcVisit(20)`, `npcVisit(32)`, `npcVisit(8)` (R's plot budget full); then `call("npcLoadTest", { seconds = 20, staff = false })` (fills plots 2–6 with load NPCs, 24 total); check `result.serverOk` (message with `serverWorstMs`), `result.snaps == 0`, `result.left == 0`, and in a snapshot right after: R's 4 real visits exist and their `customerSnaps` delta is 0. Return "browse perf: worst X ms, peak N".
7. **Docs**: `docs/GAME_DESIGN.md` line 40 — replace "browses, picks a tree" by "strolls past 2–4 displayed trees (a short look at each), then buys the last one or walks out (CM2-BROWSE, owner Addendum 2)". PROGRESS and backlog are the reviewer's.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| CustomerNpcService_Test | `browse visits 2-4 trees, none twice, chosen last` | 6 trees; 3 profile-8 visits one after another (seq 1,2,3), each until past `Browsing`: `planned` 3, 4, 2; looks distinct; last look = `placementId`; `history` = `FULL_PATH` prefix |
| CustomerNpcService_Test | `decide runs once when browsing starts, same roll` | wrap `h.service.npcDecide` (count + args); 1 call, made in the tick `Browsing` was entered; args `(A, visitId, 8, nil)`; reservation exists while `Browsing` |
| CustomerNpcService_Test | `seeded picks and prices match direct decisions` | `h.roll` from `Random.new(2026)`; customer numbers 1–12 on 4 trees, each run to `WalkingToTree`/`Departing`, then reset; reference harness h2: `npcArrive` + `npcDecide(A, "ref:i", n, roll)` + `npcCancel` + `npcDepart`; decision and `salePrice` sequences equal |
| CustomerNpcService_Test | `browse time leaves review and patience clocks alone` | (a) Cashier hired: order `queueSeconds` ≤ `CashierCheckoutSeconds + 1`; (b) Cashier 0: walk-out exactly at `queuedAt + queuePatience` (± one 0.2-s tick), not earlier |
| CustomerNpcService_Test | `no pick browses then walks out` | profile 5, 3 trees: `planned` 3 (seq 1), no reservation at any tick, history ends `Browsing, WalkingOut, Departing` |
| CustomerNpcService_Test | `one tree is one stop, a vanished tree none` | 1 tree, profile 8: `planned` 1, look = douglas_1; second harness: remove the placement during `WalkingIn` → `planned` 0, next state `WalkingOut` |
| CustomerNpcService_Test | `a stuck browse leg snaps and goes on` | stuck world (`harness(nil, true)`; WalkingIn snaps first): after `BrowseLegTimeoutSeconds` + 0.2 a look with `snapped = true`, `snaps` +1, visit leaves `Browsing` within `BrowseMaxSeconds` |
| CustomerNpcService_Test | `the visit cap ends a long visit` (adjusted) | at 4.8 s the visit exists and is not `Departing`; at 5.4 s `Departing` |
| NpcPath_Test | `browse spots avoid every keep-out at every lot level` | levels 0..`Progression.LotExpansion.maxLevel`; trees on a 2-stud grid over the lot, every `FootprintRadius` size: each non-nil spot is `inLot`, `x < 43` (MapLayout `Truck` lane offset), not strictly inside any `browseKeepOut()` or `obstacles()` box |
| NpcPath_Test | `browseRoute orders stops and caps them` | pure: 0 trees → `{}`; 3 trees, count 4, no pick → 3 stops by nearest; with a chosen tree it is last and appears once; ties by placementId |
| GameConfig_Test | existing formulas | reservation adds `BrowseMaxSeconds`; visit cap replaces `BrowseSeconds` by `BrowseMaxSeconds` |
| GameConfig_Test | `browse budget covers its stops` | `BrowseMaxSeconds >= BrowseStopsMax * (BrowseLegTimeoutSeconds + BrowsePauseSeconds)`; `1 <= Min <= Max` |
| NpcTransactions_Test | `npcDecide reserves for ReservationSeconds` | literal 235 |

## Playtest (Studio, via playtester)
Full run (core loop changed): `runPlaytest {mode="full"}`. Instance `230fae60-3e4c-464e-9e11-822d761af053`; first compare Studio Source sizes of the 4 changed `src/` scripts with disk; act only through `execute_luau` hooks in the Client datamodel (`StudioJoinHook`, `StudioUiHook`, "/" paths), never mouse input; screenshots BLOCKED (PC-22, viewport 1x1) — rely on server readings.
1. Steps 36–40 and 78 PASS (37 NPC_WALK: on a snap FAIL report the snap log; a lone queue-corner snap is CM2-NPCSNAP, report it, do not fix here).
2. 83 NPC_BROWSE → planned 2–4, chosen last, distances ≤ 2, 0 snaps.
3. 38 NPC_GIVE_UP → profile 5 looks ≥ 2, then walks out.
4. 84 NPC_BROWSE_PERF → `serverOk`, worst ms reported, 0 snaps, 0 left.
5. Whole run PASS count `N/N`.

## Acceptance
- Checks: `lune run tools/check.luau` PASS, tests **1003/1003** (993 + 10 new).
- (a) Browsing is a route of 2–4 stops (capped by displayed trees), 1.5 s facing each; `npcDecide` once at browse start with the same roll; pick = last stop, no pick walks out.
- (b) The headless tests above PASS.
- (c) Keep-clear test PASS at levels 0–6; NPC/player non-collidable read back in step 83.
- (d) Studio full run PASS incl. 83 and 84 (server work ≤ 16 ms with 24 customers).

## Out of scope
- The queue-corner snap (CM2-NPCSNAP); trees as route obstacles; changing odds, prices, review formula or queue patience.
- The netting machine itself (CM2-NET1 aligns with or moves `BrowseNettingZone`); passers-by; load NPCs (`LoadLoop`) do not browse.
