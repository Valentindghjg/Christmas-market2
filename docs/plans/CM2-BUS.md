# CM2-BUS — Bus on the village road; passengers walk in

Written by `planner-high` (Opus 5.5); pipeline `cm2-task`. All decided; anything missing, or TRAFFIC code that differs from `docs/plans/CM2-TRAFFIC.md` (A1, A2): stop and report.

## Goal
One bus drives the TRAFFIC loop, stops once per direction at the ends of the lot row (eastbound x 176, westbound x -176), lets 0-3 passengers off as customers of that side's lots; they buy, carry the tree back to the stop and leave on the next bus.

## Source of truth
Backlog CM2-BUS (a)-(f); DECISION_LOG 2026-12-03 "a bus with passengers, VIP guest" item 1 and freeze line; CM2-TRAFFIC plan; CM2-BUSART (14 x 4.6, `DoorRight` (+2.8, 0, -2.4), nose -Z).
**Time box (owner):** start only once CM2-TRAFFIC is ticked green and before **Fri 2026-12-04 18:00 CET**, else the dispatcher marks it `later`. Green (headless, playtest 1-2, pushed) by **Sat 2026-12-05 12:00 CET**, else the planner commits `Traffic.Bus.Enabled = false` (one line) and the rest is `later`. After the freeze **Sun 2026-12-06 12:00 CET** only that switch may change.
Planner rulings (PROVISIONAL): stops downstream of every lot on their lane, eastbound x 176 (plots 4-6), westbound x -176 (plots 1-3): no arrival passes a stop before turning in; two cars queued behind a dwelling bus stay clear of merge and crossing windows (test); 1 in 3 due arrivals of an eligible lot rides the bus; a carless sale reviews at once from its queue time and counts as loaded; passengers only after the tutorial is Done; the bus runs only in traffic mode `road` (`direct` playtests unchanged).

## Implementer tier
Tier: L. Reason: road concurrency with a longer vehicle, and an order-less sale path in the company section (money, reviews, claims).

## Skill checks
- npc-ai: movement server-side; every new state has a timeout and an exit; a passenger record goes with its avatar.
- performance: the bus is one more record in the TRAFFIC driver (no own loop, tween or script); budget gate rerun. streaming: bus `Atomic` (via `rig`).
- security: no new remote; money only in `npcSettle` in the session section; a carless sale settles once.
- luau-core: `--!strict`; iterate sorted by id. building: original art; plain-Part fallback; parts non-colliding, no Lights.
- collaboration-mode: claim nothing unrun.

## Files
All Change. `src/shared/`: GameConfig, VehicleArt, TrafficPath, TrafficSim. `src/server/Services/`: TrafficService, VehicleWorld, WorldService, CustomerNpcService, CustomerNpcWorld, CompanyStateService, CompanyCocoa, CustomerSimulationService, CustomerOrderService, StudioTestService. `src/server/main.server.lua`. Tests: `tests/studio/Cases/*` below, `tests/studio/Playtest/Steps/Vehicles.lua`.

## Data and config
`GameConfig.Traffic.Bus` (new, last key of `Traffic`; header: OWNER DECIDED 2026-12-03 bus with passengers, values PROVISIONAL):
`Enabled = true, Length = 14, HalfWidth = 2.3, StopXE = 176, StopXW = -176, DwellSeconds = 8, RespawnSeconds = 5, DoorSide = 2.8, DoorForward = 2.4, ShareEvery = 3, MaxPendingPerPlot = 2, PendingSeconds = 120, MaxPassengersPerStop = 3, WalkLegSeconds = 45, WaitSeconds = 150, BoardSeconds = 5`.
Bus active = `Traffic.Enabled and Traffic.Bus.Enabled and` mode `road`. `VehicleArt.BUS_PATH = "Vehicles/VillageBus"`, `BUS_COLOR = {176, 52, 48}`. No save schema change; walker claims are runtime only.

## Steps
1. **TrafficPath**: `corners(pose, length?, halfWidth?)` (default car). `busStops(): {BusStop}` (cached), `BusStop = {id, sigma, x, z, lookX, facing: number, door: {x, z}, sidewalk: {x, z}}`:
   - `E`: sigma `sigmaE(StopXE)` (656), centre (StopXE, LaneZ), lookX 1, facing -1 (serves those plots), door (StopXE + DoorForward, LaneZ + DoorSide) = (178.4, 7.8), sidewalk (door.x, `Passersby.SidewalkZ`) = (178.4, 18).
   - `W`: sigma `sigmaW(StopXW)`, centre (StopXW, -LaneZ), lookX -1, facing 1, door (-178.4, -7.8), sidewalk (-178.4, -18).
2. **TrafficSim**: `new(options)`: `options.Bus` keys override `Traffic.Bus` keys.
   - Vehicle records get `length` (CarLength; bus Bus.Length). Each between-vehicle `L + G` becomes `sep(a, b) = (a.length + b.length) / 2 + Gap` (follower stop, spawn queue); virtual obstacles have CarLength. In Hold, Cross and Merge windows vehicle o counts when its sigma lies in the window widened by `(o.length - CarLength) / 2` at both ends. Cars-only behaviour is identical.
   - `bus(id): boolean`: false if not `Enabled`, not `Bus.Enabled` or moving >= MaxMovingCars - AmbientHeadroom; else kind `Bus`, route loop [sigma0, end] as ambient, stops = `busStops()` in sigma order.
   - Tick for a Lane bus: `stop` also takes the next unserved stop's sigma. At it (s >= sigma - 0.05, v < 0.1): state `Dwell`, event `{id, kind = "BusStop", stop, fallback = false}`; after DwellSeconds: served, `Lane`, event `BusLeave`. Stuck rule skips Dwell. Route end: Despawn as ambient.
   - `Event.kind` adds `"BusStop" | "BusLeave"`, field `stop: string?`; `stats()` adds `buses`, `busStops`; `snapshot` kind `Bus`.
3. **TrafficService**: `start(worldRoot, makeCar, makeBus?)`. `onBus(listener: {stop: (TrafficPath.BusStop) -> (), active: (boolean) -> ()})` (one listener; calls `active(current)` at once).
   - Each second while active, no live bus and clock >= nextBusAt: `makeBus(Traffic, "Bus_" .. n, pose)` at loop sample 1, `sim:bus("bus:" .. n)` (refused: destroy, retry). Bus Despawn: nextBusAt = clock + RespawnSeconds; `busRuns += 1` unless a fallback.
   - Attributes `TrafficId`, `TrafficKind = "Bus"`, `TrafficState` (`Lane`/`Dwell`), `BusStop` (id while dwelling).
   - BusStop: `listener.stop(stop)` in pcall (warn once `[ChristmasMarket2] BusStopFailed <msg>`). `direct` mode, `Enabled == false`, a sim error or `Bus.Enabled == false`: no bus, `active(false)`; `road`: `active(true)` when Bus.Enabled.
   - `stats()` adds `busRuns`; `trafficLoad` counts only its own cars in `left`.
4. **VehicleWorld.bus(parent, name, pose, ctx): Model** as `car` (art `BUS_PATH`, else `[ART]` report and primitive; no collide/touch; `Paint` = BUS_COLOR), then `rig`, `mark(model, "Bus", mode, BUS_PATH)`. Primitive (nose -Z, pivot ground centre): `Body` 4.6 x 6.8 x 14 at y 3.8 BUS_COLOR (PrimaryPart, PivotOffset (0, -3.8, 0)); `Band` 4.7 x 0.4 x 14.1 at y 3.6 (232, 220, 196); `Windows` Glass 4.7 x 2.2 x 12 at y 5.4 (168, 205, 222); `Roof` 4.4 x 0.3 x 13.6 at y 7.35 white Snow; `Wheel` cylinders 0.7 x 2 x 2 at (±2.3, 1, -4.4), (±2.3, 1, 4.0). `WorldService.startTraffic` passes `makeBus`.
5. **CompanyStateService**: session gets `npcWalkers = {}` (runtime, next to `npcClaims`). `hasClaim(session, visitId)` = `claimOf ~= nil or npcWalkers[visitId] == true`; `_npcHasClaim(session, visitId): boolean`.
   - `npcWalkerEligible(companyId): boolean` = available and `state.tutorial.step == "Done"`.
   - `npcWalkerArrive(companyId, visitId)`: `npcArrive` without parking: not eligible `TutorialActive`; no unreserved tree `NoStock`; `npcWalkers[visitId] = true`; same return with `space = nil`.
   - `npcDecide` uses `hasClaim`. `CompanyCocoa` lines with `_npcClaimOf(...) == nil` use `not self:_npcHasClaim(...)`.
   - `npcSettle`: `carless = npcWalkers[visitId] == true`; visit table `{placementId, customerId, carless = carless, perks = if carless then self:perksOf(companyId) else nil}`; signature unchanged (CM2-VIP owns the 6th param). `npcDepart` and `npcSweep` (not live) also clear `npcWalkers`.
6. **CustomerSimulationService.completeVisit**: `visit.carless == true`: skip `createFromSale`, `sale.order = nil`, `sale.review = CustomerOrderService.completeCarless(state, sale, timestamp, queueSeconds, visit.perks)`. **CustomerOrderService.completeCarless(state, sale, timestamp, queueSeconds?, perks?)**: calls the local `complete` with `{orderNumber = 0, soldAt = timestamp, queueSeconds = <clamped as createFromSale>, salePrice = sale.salePrice}` (stars from queue time; reputation, `loadedOrders`, review as a load); returns the review.
7. **CustomerNpcService**:
   - Fields `_bus = false`, `_busPending[companyId] = {count, since}`, `_busTurn`, `_busStats`. `setBus(active)`: false: every pending -> `_arrivalCredit = 1`, `returned += count`, cleared; visits in WaitingForBus/Boarding enter Departing.
   - `arrivalPass`, at a due arrival without override: `_busTurn += 1`; if `self._bus`, `npcWalkerEligible`, world `plotFacing(plotId)` is 1 or -1, `_busTurn % ShareEvery == 0` and pending < MaxPendingPerPlot: pending += 1 (`since` = now when it was 0), `credit -= 1`, held nil, no car. Also per company: pending and `now - since >= PendingSeconds`: credit = 1, `returned += count`, pending cleared. Non-live companies: dropped.
   - `busStop(stop): {boarded, alighted}` (stopped: zeros): (1) visits with `passenger == stop.id` in WaitingForBus -> Boarding. (2) for live companies sorted, while alighted < MaxPassengersPerStop: plot's `plotFacing == stop.facing`, pending >= 1, `_hasRoom`, world `toLot(plotId, x, z)` non-nil for door and sidewalk: `_arrive(companyId, plotId, override?, roll?, false, stop)` (override as `arrivalPass`, cleared on success); success: pending -= 1, `alighted += 1`; failure keeps pending.
   - `_arrive` 6th param `stop: BusStop?`: calls `npcWalkerArrive`; `newVisit(..., space 1, ...)`; `visit.passenger = stop.id`, `stopDoor`, `stopWalk` (lot frame); enters `WalkingFromStop` instead of `Arriving`.
   - Fsm: `WalkingFromStop {Bus.WalkLegSeconds, "WalkingIn"}`, `WalkingToStop {Bus.WalkLegSeconds, "WaitingForBus"}`, `WaitingForBus {Bus.WaitSeconds, "Departing"}` (timeout: `stranded += 1`), `Boarding {Bus.BoardSeconds, "Departing"}`. The three walks are LEG_STATES. Lot points: `GATE_OUT = {x = 0, z = 34}`, `GATE_WALK = {x = 0, z = 57}`.
   - ENTRY: `WalkingFromStop`: `spawnAvatar(plotId, id, seq, stopDoor)` (false: Departing), `setPassenger(id)`, waypoints `{stopWalk, GATE_WALK, GATE_OUT}` (no router). `WalkingIn` skips the spawn for passengers. `WalkingOut` for passengers targets GATE_OUT and its leg exit is `WalkingToStop`. `WalkingToStop`: waypoints `NpcPath.route(from, GATE_OUT, level)` then `GATE_WALK`, `stopWalk`. `WaitingForBus`: stay. `Boarding`: waypoints `{stopDoor}`, done -> Departing. `Departing` for passengers: `dropTree`, despawn, no `dismissCar`.
   - `_settle` success for a passenger: `_leaveQueue`, keep `carrying`, enter `WalkingToStop` (no `dropTree`). Failure: as today (WalkingOut).
   - `_step`: the MaxVisitSeconds check skips the four passenger states. Arriving and its cap stay as TRAFFIC (no stop lies before a turn-in).
   - `snapshot` visits add `passenger`, `sold`; `busStats()` = `{active, pending, alighted, boarded, stranded, returned}`; `busForceForTest(companyId)`: pending 1.
8. **CustomerNpcWorld**: `toLot(plotId, x, z): Point?` (= `NpcPath.fromWorld` of the plot centre); `setPassenger(visitId)` sets avatar attribute `NpcPassenger = true`. `despawn` also removes a held tree.
9. **main.server**: after `WorldService.startTraffic()`: `TrafficService.onBus({stop = function(s) npc:busStop(s) end, active = function(a) npc:setBus(a) end})`. **StudioTestService**: `busSnapshot()` -> `{active, bus = {id, state, stop, x, z}?, runs, npc = busStats, fallbacks}`; `busForce({userId})` -> `{companyId, stop}` (`NoActiveSave`); bus off: both `{disabled = true}`.
10. **Docs**: TECHNICAL_ARCHITECTURE §2 "Bus (CM2-BUS)"; MODEL_INTEGRATION `VehicleWorld.bus`; TEST_PLAN step 103, full +1; DECISION_LOG "CM2-BUS rulings"; PROGRESS.

## Tests (headless)
Update: `GameConfig_Test` asserts `Bus.WalkLegSeconds * Npc.WalkSpeed >= 330` (longest walk ~315) and `Bus.DwellSeconds + 3 < StuckSeconds`. TrafficSim tests pass `{Enabled = true, Bus = {Enabled = true}}`. New (+12):
| File | Test | Asserts |
|---|---|---|
| `TrafficPath_Test` | bus stops leave room before every merge and crossing | 6 plots x 4 spaces, same lane: every sigmaT < stop sigma; stop sigma - 28.5 (two queued cars) > every Merge and Cross window's downstream end (+13); bus rectangle at a stop clear of every leg sample |
| `TrafficPath_Test` | the bus on the loop is clear of the map | `corners(pose, 14, 2.3)` of every loop sample clear (TRAFFIC "Clear") of `MapLayout.pieces()` except CoveredBridge and VillageTree (TRAFFIC A3 r3; ring test covers it) |
| `TrafficSim_Test` | the bus stops at both stops and leaves the map | lone `bus`: BusStop E at (176, 5) ±0.05, BusLeave 8 s ±1 tick later, BusStop W at (-176, -5), Despawn at (SpawnX, -5) within 120 s, fallbacks 0 |
| `TrafficSim_Test` | a busy road with the bus keeps spacing and drains | TRAFFIC busy scenario plus `bus` at t 0 and 5 s after each Despawn: consecutive loop vehicles delta-sigma >= sep - 0.01; bus and car rectangles never overlap (SAT, 0.01); arrivals parked <= 30 s; fallbacks 0 (fail: stop and report, the planner amends with a bus bay) |
| `TrafficSim_Test` | the bus switch off adds nothing | `Bus = {Enabled = false}`: `bus` false, stats.buses 0 |
| `CustomerNpcService_Test` | one due arrival in three rides the bus | `setBus(true)`, rate 1, 3 passes: 2 `npcArrive`, pending 1 |
| `CustomerNpcService_Test` | a bus stop lets passengers off on its side only | pending on a facing -1 and a 1 plot; `busStop(E)`: one `npcWalkerArrive` (-1), `spawnAvatar` at the door, no `spawnCar`; then WalkingIn |
| `CustomerNpcService_Test` | a passenger buys without an order and rides home | settle without order: WalkingToStop, no `dropTree` until Departing, WaitingForBus with carrying; `busStop(E)`: Boarding then removed; `npcDepart` once, `dismissCar` never |
| `CustomerNpcService_Test` | no bus: pending comes by car, a waiter leaves | pending 1, +121 s: next pass one `npcArrive`, returned 1; WaitingForBus 150 s: Departing, stranded 1 |
| `CustomerNpcService_Test` | the bus off changes nothing | default: 3 passes -> 3 `npcArrive`; `busStop` -> 0/0 |
| `CustomerSimulationService_Test` | a carless sale books one review and no order | cash +salePrice, orders unchanged, `loadedOrders` +1, one review with `starsFor(queueSeconds)` |
| `NpcTransactions_Test` | a walker claims no parking | `npcWalkerArrive` ok, `freeParking` unchanged, `npcDecide` ok; tutorial not Done: `TutorialActive`; after `npcDepart` `npcDecide` `NoClaim` |

## Playtest (Studio, via playtester)
New step **"103" `BUS_ROUTE`** (`Steps/Vehicles.lua`, needs "03", `withNpcCleanup`, customers paused as 78, full only: runner step budget 600 s, no per-step timeout; `trafficMode road`, `direct` restored also on failure): (a) `Tutorial.Skip` unless Done; >= 2 displayed trees (as 41 phase 3). (b) within 40 s a `Bus_` under `Traffic` with `TrafficKind == "Bus"`; report `VehicleArtMode`. (c) `npcNextArrival {profile = 8}`, `busForce`: within 150 s the bus has `BusStop == stop` and pivot within 0.5 of the stop centre; during that dwell a `Customer_` with `NpcPassenger` within 4 of the door point; no `VisitCar_` for it. (d) CheckingOut within 200 s, served as step 41 serves; `customerOrders` count unchanged, `sold` true. (e) WaitingForBus with carrying within 60 s; gone within 150 s; `boarded >= 1`, `stranded` 0. (f) `runs >= 2`, traffic fallbacks unchanged; bus and any car on the same lane (abs dz < 3) stay >= 11.4 apart in x (0.25 s samples). (g) step 101's budget gate with the bus running (`trafficLoad {seconds = 60}`, TRAFFIC A2 values and 1/20 rule), fallbacks 0, left 0. Return `alight=<s> sale=<s> board=<s> hz=<mean>/<min> kbps=<k> art=<mode>`.
1. `runPlaytest {mode = "smoke", only = {"37", "73", "78", "101"}}` -> PASS, 0 snaps; then `{mode = "full", only = {"103"}}` -> PASS (reports its snaps).
2. PROGRESS: 103 readings; screenshots (bus at a stop, passenger with tree) or BLOCKED with reason.
3. Full run = CM2-50's (count + 1). Phone frame time: CM2-RC10 (8) TRAFFIC check, bus in view.

## Acceptance
- `lune run tools/check.luau` PASS; headless count = after CM2-TRAFFIC + 12, all passing; `rojo build`.
- Backlog (a)-(f). `Bus.Enabled = false`: no bus, TRAFFIC tests and step 101 unchanged. Passengers claim no space, create no order, sell only via `npcDecide`/`npcSettle`; no new remote or schema change.

## Out of scope
Art upload (CM2-BUSART step 8), passengers yielding to cars, bus sound or lights, a bus in `direct` mode, timetable UI.

## Amendment 1: trafficLoad fallback with the bus (planner-high, 2026-12-04)
Evidence: full run on 8ffc1e2 (real sync): only FAIL 103 (g) `trafficLoad fallbacks 1`.
Likely cause (code): at stop W (x -176) the room after plot 1's Cross window (x -145.5) is 30.5, two queued cars need 28.5; the third car (x -134.5) sits in plot 1's Cross and Merge windows. trafficLoad sends every leaver past stop W (~1 per 3.3 s), so 3+ queue in an 8-s dwell; a crosser or leaver of plot 1 then waits 8 s + queue discharge, near GrantTimeoutSeconds 10: Cross park or WaitExit despawn, phase-dependent. VIP ruled out for (g): trafficLoad needs `npc:count() == 0` and spawns plain cars; the sports car is a plain CarLength car in the sim.
Ruling: `fallbacks 1` is a defect, no tolerance: TRAFFIC A3 says the sim drains the design load with no fallback, step 101 (e) and this plan's (g) say fallbacks 0. A dwell is bounded, not a deadlock: as A4 `_exitQueued`, its time does not count toward deadlock timeouts.
1. **TrafficSim diagnostics**: `FallbackEntry` adds `kind: string` (car.kind), `busState: string?` (live bus state, nil without bus), `busLeftAgo: number?` (clock - `_busLeftAt`, set in `_stepDwell` on leaving; nil before). `_count` fills them.
2. **TrafficSim fix**: in `step`, after `_clock += dt`, if any car is in `Dwell`: for every non-Bus car (sorted ids) add dt to `waitSince`, `stuckSince`, `exitWaitStart` where non-nil. No other change; no bus: identical.
3. **StudioTestService.trafficLoad**: each `fallbackLog` entry gets `stage = "load"` or `"drain"` (log length taken when the load loop ends).
4. **Vehicles.lua**: local `fallbackText(log)` -> entries `reason:kind:id@plot/space t=%.1f bus=<busState|->/<busLeftAgo %.1f|-> stage`; used in 101 (e), 103 (f) (entries from `trafficSnapshot().stats.fallbackLog` after `fallbacksBefore`'s log length) and 103 (g).
5. Docs: DECISION_LOG "CM2-BUS rulings" + this ruling; TECHNICAL_ARCHITECTURE bus, one sentence; PROGRESS (pre-fix repro).

Headless (+2, `TrafficSim_Test`; run test 2 before step 2, record it):
| Test | Asserts |
|---|---|
| a dwelling bus pauses the wait timers | lone bus to BusStop W; then `parked("A", Plot_01, 3)`, `holdDrivewayForTest`, `depart`: A despawns (WaitExit) DwellSeconds + GrantTimeoutSeconds ± 0.2 s later; entry kind `Customer`, busState nil (the bus left the map ~7 s after stop W), busLeftAgo 10 ± 0.2 (`_busLeftAt` outlives the bus) |
| the bus under the trafficLoad schedule causes no fallback | bus phase 0, 4, 8, 12, 16, 20 s (6 runs): trafficLoad schedule (arrive per LoadSpawnSeconds, plots round-robin, lowest `padFree` space, depart 20 s after Parked) 60 s, 4 ambient, bus respawn 5 s, drain <= 120 s: fallbacks 0 (error prints the log), all load cars despawned, spacing as the busy bus test |

Studio (playtester): `runPlaytest {mode = "smoke"}` PASS; `{mode = "full", only = {"101","102","103"}}` PASS; then `{mode = "full", only = {"103"}}` twice more (flake check, phase-dependent): 3/3 PASS. Any FAIL: report the fallbackText line and stop. Not 3/3 green by Sat 2026-12-05 12:00 CET: `Traffic.Bus.Enabled = false` (time box).

**A1 follow-up (2026-12-04):** (1) The timer test asserts busState nil (fixed above). (2) Pre-fix repro and a 0-33 s phase sweep passed, so the cause is unconfirmed. The pause still ships as a preventive change: the third queued car stands in plot 1's windows, and the pause is bounded and has no effect without a bus. Untested difference: Studio uses variable Heartbeat dt, the tests a fixed 1/30. The Studio retest confirms. 103 3/3 PASS: BUS green; PROGRESS notes "8ffc1e2 fallback not reproduced; cause unconfirmed; pause preventive; diagnostics stay". Any FAIL: the playtester reports the fallbackText line and stops; the planner amends from it (bus bay for a queue cause, else a targeted fix). The time box applies.
