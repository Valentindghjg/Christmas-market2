# CM2-NETSELF — Player nets a tree at the machine himself

Written by: `planner-high` (Opus 5.5, medium), 2026-12-04. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
The player carries an un-netted tree to the netting machine, sees "Net tree!", holds it 2 s, sees the slide animation and carries a netted tree, on the manual and on the electric machine, with or without a Netter.

## Source of truth
DECISION_LOG 2026-12-04 "Advent reveal and Analytics chart look bad, player cannot net a tree himself" item 1 (OWNER DECIDED, RC10 must-have, `GameConfig` switch, off = today). Netting rulings: archive `DECISION_LOG_2026-11-29_to_2026-12-01_owner.md` (planner rulings 2, 4, 5) and DECISION_LOG 2026-12-03 "CM2-NET4 rulings". Plans CM2-NET1, CM2-NET4, CM2-NETANIM.

## Implementer tier
Tier: L. Reason: the cause is only likely, not proven in Studio; the fix changes server validation of `Order.Net`, the shared machine lock and which orders earn the electric sale bonus (money).

## Cause (static, to confirm in step D)
| Finding | Where |
|---|---|
| The electric machine is built **without** a `NetTree` prompt; it only has `DropTree` on the input rack (playtest step 94 even asserts `NetTree == nil`). | `NettingWorld.machine` electric branch; `WorldService.buildNetting` returns after the drop prompt |
| The server refuses every hold and `Order.Net` with `UseRack` once `ElectricNetting.owned(state)`, for players and staff alike. | `CompanyNetting.beginHold` l.60, `_netOrder` l.120 |
| On a late save a dropped tree goes rack → machine → output rack, where the Lot Worker loads it: the player never gets a netted tree in his hands. | CM2-NET4 design |
| The slide animation needs the `Mouth`/`Exit` attachments, which only the manual machine has. | `NettingFx.beginSlide` |
`WorldLabels.refreshNetPrompts` (prompt only while carrying an un-netted tree) is correct and stays.

## Rulings (implementer copies them into DECISION_LOG as "planner-high: CM2-NETSELF rulings")
- R1 Switch `GameConfig.Netting.SelfNetElectric = true`. `false` = today's behaviour exactly (no `NetTree` on the electric machine, `UseRack`, `DropTree` shown).
- R2 With the switch on, the electric machine gets the same `NetTree` hold prompt as the manual one on `MachineBase`; the player's `DropTree` prompt is hidden on the client (one prompt, no E-key clash). The server still accepts `Order.Drop` (staff use it; a client sending it is harmless and validated as today).
- R3 Staff are unchanged: on the electric machine the Netter and Lot Worker keep the rack path; `staffNetBegin`/`staffNetFinish` still answer `UseRack` there. On the manual machine the Netter's hold keeps the player out with `MachineBusy`.
- R4 A player hold on the electric machine nets with `netMethod = "electric"`, so the 25 % sale bonus (NET4 R1) is paid at load as for a dropped tree (PROVISIONAL; the owner paid $10,000 for the machine, hand-netting must not earn less). No `rackOutAt`, no `queuedAt`; BusinessState already accepts this shape.
- R5 The electric queue never takes `session.netLock`; a player may hand-net while the queue runs. Two players on one save still get `MachineBusy` from each other.

## Skill checks
- Every netting entry point validates on the server: plot ownership, `PlotId`, reach (`withinReach` to `MachineBase`), carrier, hold time; nothing from the client decides netted or the method (networking, security).
- ProximityPrompt hold events are validated like remotes (security HIGH); the hold is timed by the server `_holdClock`, never by the client.
- `Order.Net` keeps its rate limit and request-ID idempotency; a replay answers `DuplicateRequest`, a new request on a netted order is a no-op success without a second `expiresAt` bonus.
- Money only on the server: the bonus is computed at load from `netMethod`; no client value enters it.
- No save schema change, no new remote, no new action; responses stay `{ok, errorCode, revision, data}`.
- No new player strings (keys `promptNet`, `netHint` exist).
- Collaboration: technical and minor gameplay choices are ruled above; nothing here needs owner approval.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `Netting.SelfNetElectric = true` with comment `-- CM2-NETSELF (OWNER DECIDED 2026-12-04): false = only DropTree on the electric machine` |
| `src/server/Services/CompanyNetting.lua` | Change | `byStaff` guard, method by machine |
| `src/server/Services/NettingWorld.lua` | Change | `NetTree` prompt on the electric `MachineBase` |
| `src/server/Services/WorldService.lua` | Change | connect `NetTree` on the electric machine |
| `src/client/WorldLabels.client.lua` | Change | hide `DropTree` with the switch on |
| `src/client/NettingFx.client.lua` | Change | slide fallback to `PathIn`/`PathOut` |
| `src/server/Services/StudioTestService.lua` | Change | `setStaffEnergy` optional `userId` |
| `tests/studio/Cases/CompanyStateService_Test.lua` | Change | 4 new tests, 1 adapted |
| `tests/studio/Playtest/Steps/Netting.lua` | Change | step 94 check adapted, new step 94b |
| `docs/TEST_PLAN.md`, `docs/MODEL_INTEGRATION.md` "Netting machine art" | Change | step 94b line; electric machine also carries `NetTree` on `MachineBase` |

## Steps
**D. Diagnosis first, on unchanged `main` (Studio; record each result in PROGRESS).** R = the local player (`Players:GetPlayers()[1].UserId`). All hooks: `ServerStorage.StudioTestHook:Invoke(...)` in the Server data model.
- D1 `runPlaytest { mode = "full", only = { "94" } }` → PASS (proves: electric machine built, `NetTree` absent, drop path works).
- D2 Manual, fresh: after `runPlaytest { mode = "smoke" }` PASS, `visit { userId = R, profile = 8 }` → order number n (on `NoStock`/`NoParking`: record and skip D2); `prompt { userId = R, kind = "carry", number = n }`; move R's `HumanoidRootPart` to 4 studs in front of `NettingMachine.MachineBase` facing it; real press-hold (see Playtest "Real hold") → `CarriedTree.Netted` true within 3 s.
- D3 Late: `setProgression { userId = R, hqLevel = 2, electricNetter = 1, parkingTier = 4, cash = 20000 }`, `setStaff { userId = R, employeeId = "Netter", count = 1 }`, same for `LotWorker`; visit, carry, stand at `MachineBase` as D2 → record: no "Net tree!" prompt visible (only "Drop tree" near the input rack); `act { userId = R, action = "Order.Net", payload = { orderNumber = n } }` → `UseRack`. Clean up: staff 0, `setProgression { userId = R, electricNetter = 0, hqLevel = 1, parkingTier = 1 }`.
- Decision: D1 PASS, D2 netted, D3 as recorded → implement 1-8. D2 not netted by real input, or D3 shows a "Net tree!" prompt → **stop before step 1 and report** (another cause; the planner amends).

1. `GameConfig.Netting.SelfNetElectric = true` (after `AdvanceIntervalSeconds`).
2. `CompanyNetting.lua`:
   - `beginHold(self, session, state, userId: number, orderNumber: number?, byStaff: boolean)`: replace the l.60 guard with `if ElectricNetting.owned(state) and (byStaff or not Netting.SelfNetElectric) then return false, "UseRack" end`. `netHoldBegin` passes `false`; `staffNetBegin` passes `true`.
   - `CompanyStateService:_netOrder(session, state, userId, orderNumber, byStaff: boolean?)`: same guard with `byStaff == true`; the call becomes `CustomerOrderService.net(state, userId, order.orderNumber, if ElectricNetting.owned(state) then "electric" else "manual")`. `staffNetFinish` passes `true`; the `Order.Net` dispatch (CompanyStateService ~l.1123) stays unchanged (`nil` = player).
   - Update the header comment (one line: CM2-NETSELF, players also hold on the electric machine when the switch is on).
3. `NettingWorld.lua`: extract `local function netPrompt(parent: BasePart): ProximityPrompt` with exactly today's manual properties (Name `NetTree`, ActionText "Net tree!", E, `HoldDuration = ManualPushSeconds`, `MaxActivationDistance = InteractDistance - 2`, no line of sight, `PromptKind` "NetTree"). Manual branch calls it on `anchor`; electric branch, after the drop prompt, calls it on `anchor` when `GameConfig.Netting.SelfNetElectric`.
4. `WorldService.buildNetting`: extract `local function connectNet(netPrompt)` (the three relays `holdBegan`, `holdEnded`, `triggered`). Electric branch: after connecting `DropTree`, `local base = NettingWorld.base(plot)`; if `base:FindFirstChild("NetTree")` is a ProximityPrompt, `connectNet` it (absent is fine; no warn). Manual branch unchanged in behaviour. `main.server.lua` needs no change (`nettingPlayer` reach target is `MachineBase` on both machines).
5. `WorldLabels.client.lua`: `netPrompts` maps prompt → kind (`{ [ProximityPrompt]: string }`, weak keys). In `refreshNetPrompts`: `prompt.Enabled = enabled and not (kind == "DropTree" and GameConfig.Netting.SelfNetElectric)`.
6. `NettingFx.client.lua` `beginSlide`: `mouth = findAttachment(machine, "Mouth") or findAttachment(machine, "PathIn")`, `exit = findAttachment(machine, "Exit") or findAttachment(machine, "PathOut")`. Nothing else changes; the electric `MachineTree` animation stays independent.
7. `StudioTestService.setStaffEnergy`: optional `userId` (number) picks that user's active save, else the shadow's, exactly as `setStaff`; reject a non-number `userId` with `BadStaff`.
8. `Netting.lua` (runner):
   - Step 94 l.502: replace the check with `check((machineModel():FindFirstChild("NetTree", true) ~= nil) == Netting.SelfNetElectric, "electric NetTree does not follow SelfNetElectric")`.
   - Factor 94's leftover-order expiry block into `local function expireLeftovers()` and use it in 94 and 94b.
   - New `addStep("94b", "NET_SELF", { "88" }, withNpcCleanup(selfStep))` after 94, header comment lines for 94b. `selfStep` = `pcall(selfBody)`, then always: `setStaff` R Netter 0 and LotWorker 0, `electricCleanup()`, clear the three ServerStorage attributes below; rethrow.
   - `selfNet(machine: string, n: number)`: if ServerStorage attribute `PlaytestHoldNetSelf == true`: set `PlaytestNetSelfMachine = machine`, `PlaytestNetSelfReady = n`, poll 120 s for the order row `netted == true`, clear both, check "order #n not netted by the player within 120 s"; else `net(n)` (hook path).
   - `selfBody`: (M, fresh) `expireLeftovers()`; `setProgression { userId = R, hqLevel = 1, electricNetter = 0, parkingTier = 4, cash = 20000 }`; poll 5 s manual machine with `NetTree`; `n = sale()`, `carry(n)`, `teleport(machineBase())`, `selfNet("manual", n)`; poll 3 s `CarriedTree.Netted == true`; cash c; teleport to `CustomerCar_n`, `prompt("load", n)`; order gone, cash delta 0. (E, late) `setProgression { userId = R, hqLevel = 2, electricNetter = 1 }`; poll 5 s: `Electric == true`, `MachineBase.NetTree` with `HoldDuration == ManualPushSeconds`, `InputRack…DropTree` present; `n = sale()`, `carry(n)`; then `setStaff` R Netter 1 and LotWorker 1, `setStaffEnergy { userId = R, … energy = 100 }` both; `teleport(machineBase())`, `selfNet("electric", n)`; `CarriedTree.Netted` true; bonus `floor(salePrice × ElectricSaleBonus)`; load as M → cash delta == bonus. Then `m = sale()` (player carries nothing): within 90 s a `staffSnapshot` Netter entry names order m (as step 93 (e)), and within 150 s of the sale order m is gone (loaded by the Lot Worker). Detail: `"manual and electric self-net ok, bonus $<b>, Netter loaded #<m> via the rack"`.

## Tests (headless)
All in `CompanyStateService_Test.lua`, netting block, using `electricService()`/`nettingService()`. Switch overrides use `local original = GameConfig.Netting.SelfNetElectric`, set, `pcall(body)`, restore, rethrow.
| Test name | Asserts |
|---|---|
| "drop, and manual net refused" (adapted) | runs with `SelfNetElectric = false`; body unchanged (`UseRack` from `Order.Net` and `netHoldBegin`) |
| "electric: player hold nets with the bonus method" | switch true; carry 1; `netHoldBegin` ok; hold = ManualPushSeconds; `Order.Net` ok, revision +1; `netStage` "netted", `netMethod` "electric", `rackOutAt` nil, `expiresAt` +ReviewAllowanceSeconds, lock nil; same requestId → `DuplicateRequest`; new requestId → ok, `expiresAt` unchanged; loading it (as the existing load in "drop, and manual net refused") raises cash by `floor(140 × ElectricSaleBonus)` |
| "electric: staff keep the rack" | switch true; `staffClaimOrder(NET_COMPANY, 1, "Netter")` ok; `staffNetBegin(…, 1, "Netter")` → false, "UseRack"; `staffNetFinish` → false, "UseRack"; `staffDropOrder(…, 1, "Netter")` ok, stage "machine" |
| "electric: player errors unchanged" | switch true; `netHoldBegin` without carrying → "NotCarrying"; `Order.Net` without hold → "HoldRequired"; after a completed net `netHoldBegin` → "AlreadyNetted" |
| "manual: the Netter's hold answers MachineBusy" | manual; Netter claims 1 and `staffNetBegin(…, 1, "Netter")` ok; player 42 carries 2; `netHoldBegin(42)` → "MachineBusy"; hold time passes, `Order.Net` 2 → "MachineBusy", order 2 not netted |

## Playtest (Studio, via playtester)
Studio now (order state). Setup for everything: plain Play stops in PlotPickerUI, so start through `runPlaytest` (it picks R's plot). Smoke run PASS first.
**Real hold:** in the client read the visible prompt frame (`PlayerGui.ProximityPrompts`, else `CoreGui.ProximityPrompts`; first visible Frame with `AbsoluteSize.X > 0`), point = `AbsolutePosition + AbsoluteSize/2` in GUI coordinates (`user_mouse_input` adds the 58 px inset itself; do not add it). If no frame within 3 s, point the camera at `MachineBase` and retry. Left button down, wait 2.6 s, up. During the hold (~1 s) read `workspace.NettingFxLocal` has a `NetSlideTree` child and take a screenshot. If the tool cannot hold a button, use an E-key hold; if neither: real input BLOCKED, record it and keep P1.
- P1 `runPlaytest { mode = "full", only = { "94", "94b" } }` → both PASS (hook path).
- P2 `ServerStorage:SetAttribute("PlaytestHoldNetSelf", true)`; `task.spawn` `runPlaytest { mode = "full", only = { "94b" } }`. At each `PlaytestNetSelfReady` (machine from `PlaytestNetSelfMachine`, manual then electric): confirm one prompt reads "Net tree!" and no "Drop tree" prompt is shown; Real hold → `NetSlideTree` seen, `CarriedTree.Netted` true within 3 s. Step 94b PASS (it checks netted, the load and the bonus, and the Netter rack path). Set the attribute back to nil.
- P3 Switch off (Studio-only edit of `GameConfig.Netting.SelfNetElectric = false`, not committed): `runPlaytest { mode = "full", only = { "94" } }` PASS; restore.

## Acceptance
- D recorded in PROGRESS before step 1, with the decision.
- `lune run tools/check.luau` PASS; headless count = baseline + 4 (1533 at e678ae7, plus whatever lands before).
- Ticket (a)-(d): player nets on both machines; Netter hold → `MachineBusy`; `AlreadyNetted`, `NotCarrying` unchanged; no schema change, no new remote; P1 and P2 PASS (or P2 real input BLOCKED with reason) and the smoke run PASS; the Netter still nets rack trees (94b E).
- Switch off = today's behaviour (adapted headless test and P3).

## Out of scope
Staff behaviour and the electric queue; prompt art or new strings; the owner's live save (Studio emulates it with `setProgression`/`setStaff`); a Netter-versus-player race for fresh orders (existing carry rules).

## Amendment A1 (playtest 2026-12-04: real-input 94b FAIL on the manual machine)
**Verdict: (a) real game bug, not a runner artifact.** The runner's `carry` uses the same pickup prompt path as a player (`main.server` → `WorldService.attachCarriedTree`); the tree replicates with `Netted = false` in one frame. Cause: `netPrompts` in `WorldLabels.client.lua` is weak-keyed. A server-created prompt with no Luau reference is dropped by the GC (same defect as CM2-UVF2-D1), so `refreshNetPrompts` stops touching it, and the prompt keeps the `Enabled = false` it got while the player carried nothing. Hence client false / server true, no frame, E dead. It matches the owner's complaint and predates NETSELF (NET1). The hook path never needs the client prompt, so the automated runs pass.

Fix (implementer, keep R1–R5 and the switch semantics):
1. `WorldLabels.client.lua`: `local netPrompts: { [ProximityPrompt]: string } = {}` (strong). Comment: `-- Strong keys: a weak Instance key is dropped once no Luau reference remains (CM2-UVF2-D1, CM2-NETSELF-A1).` At the top of the loop in `refreshNetPrompts`: `if not prompt:IsDescendantOf(workspace) then netPrompts[prompt] = nil; continue end`.
2. Studio-only probe, at the end of `refreshNetPrompts`, inside `if RunService:IsStudio() then` (require `RunService` if missing), as attributes on `script`:
   - `NetProbeReason`: `"noCharacter"`, `"noCarriedTree"`, `"netted=<tostring(attr)>"` or `"ok"`.
   - `NetProbeEnabled` (bool `enabled`).
   - `NetProbeTracked` (registry count).
   - `NetProbeUntracked`: the number of `ProximityPrompt`s under `workspace.Plots` (else `workspace`) with `PromptKind` `NetTree`/`DropTree` that are not in `netPrompts`.
   - `NetProbeAt` (`os.clock()`).
   No player text. It costs nothing in live servers.
3. `DECISION_LOG`, entry "planner-high: CM2-NETSELF rulings": add `- A1: the netting prompt registry is strong and pruned (weak Instance keys are GC-dropped, CM2-UVF2-D1); this was the cause of "cannot use the netting machine yourself". The WorldLabels script carries Studio-only NetProbe* attributes.`
4. Headless count is unchanged (client-only change); `lune run tools/check.luau` PASS.

Retest (playtester):
- Precondition: the owner stops the running Play session (the tool's stop was refused). Start every run through `runPlaytest`; plain Play stalls at the plot picker.
- Run the smoke run, then P1 (`only = {"94","94b"}`).
- Run P2 with `PlaytestHoldNetSelf = true`. At each `PlaytestNetSelfReady`, wait 20 s (gives the GC a chance), then read the client `WorldLabels` attributes. They must show `NetProbeReason "ok"`, `NetProbeEnabled true` and `NetProbeUntracked 0`, and the client `MachineBase.NetTree.Enabled` must be true.
- Then do the Real hold (as before: `user_mouse_input` adds the 58 px inset itself) on the manual machine, then on the electric one. Each must show `NetSlideTree`, and `CarriedTree.Netted` must be true within 3 s. 94b must PASS.
- On FAIL, record all NetProbe* values and stop.
- Run P3 and the full run as before (full run only if due).
