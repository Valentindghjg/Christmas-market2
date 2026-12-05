# CM2-CHECKOUTCARRY — Sold tree into the player's hands, Cashier sales next to the counter

Written by: `planner-high`, 2026-12-05, against `main` @ e1bae55. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A player who checks out at the counter holds the sold tree at once and carries it to the net machine and the car. A Cashier sale (and any tree that is put down) waits right next to the counter, where staff or the player pick it up.

## Source of truth
Backlog entry (acceptance (a)-(e)); DECISION_LOG 2026-12-05 "… checkout carry …" item (4) and "… base-chat defaults ~02:15" (TUT5 first, acceptance (e)). Plans CM2-NETSELF, CM2-N2, CM2-NET3, CM2-NET4.

## Implementer tier
Tier: L. Reason: order state inside the sale's settle section (one atomic write of `carriedBy` next to money and the order), staff routes and the server checkout validation change.

## Rulings (implementer copies them into DECISION_LOG as "planner-high: CM2-CHECKOUTCARRY rulings")
- R1 Switch `GameConfig.Customers.CheckoutCarry = true`. `false` = today exactly: `checkoutAt` refuses with full hands (`handsFull`), nothing is carried, pickup trees and staff approaches use the pickup row.
- R2 The player checkout carries **inside** `npcSettle`'s session section (same write as the sale; no new remote, action or schema field: `carriedBy` exists and is cleared on load). No pickup tree is built for that order.
- R3 Full hands (already carrying an order, the only carried thing): the sale goes through, the new order waits uncarried at its counter spot, toast `checkoutAtCounter`.
- R4 Switch on: **every** uncarried order in stage `pickup` stands on its counter spot (Cashier, full-hands and forced `visit` sales, trees released by death/leave/save switch, a Netter's put-back). `output` and machine stages unchanged. Spot index = `clamp(order.parkingSpace, 1, 4)` (stable; open orders never share a space).
- R5 Counter spots (lot frame, z toward the road), inside KeepClear `Checkout` (no tree, decor or break area can stand there), east of the counter before the gate path:

  | Space | Spot (x, z) | Staff approach (x, z) | Gap to counter body |
  |---|---|---|---|
  | 1 | -9.5, 14.5 | -7.5, 14.5 | 2.2 |
  | 2 | -9.5, 18 | -7.5, 18 | 2.1 |
  | 3 | -6.5, 14.5 | -4.5, 14.5 | 5.1 |
  | 4 | -6.5, 18 | -4.5, 18 | 5.0 |

  "Within 6 studs of the counter" = horizontal distance from the trunk to the nearest point of the counter body `Npc.Path.Counter` (x -16.5..-11.5, z 15.5..17.5). Pickup trees stay in group `LotTree` (no new NPC obstacle).
- R6 Staff walk to `Staff.orderApproach(space)` (counter approach with the switch on, today's `pickupApproach` off); claims, netting, the rack path and `CarryingToPickup` are otherwise unchanged.
- R7 Leave, death, respawn, save switch: code unchanged (`releaseCarried`; load clears `carriedBy`); by R4 the tree reappears on its counter spot. Expiry of a carried order and the stocking block while carrying (`handsFull`) are unchanged.
- R8 Money unchanged: the sale pays in `completeVisit`, loading only the electric bonus (NET4 R1). Interval, reach and `CheckoutBusy` stay; the carrier is the validated player of `checkoutAt`, never a client value.
- R9 Tutorial (acceptance (e)): switch on, on the step right after the sale, while carrying: bar `tutorialCarryNet` (pointer: net machine) until netted, then `tutorialCarryCar` (pointer: that order's car). Part E targets the CM2-49 tutorial; see its TUT5 gate.

## Skill checks
- The counter prompt is validated on the server like a remote (ready, plot ownership, interval, reach); the carrier is that player's `UserId` (security).
- `npcSettle` stays one session section: sale, order and `carriedBy` are written together; a failed settle carries nothing; a second settle of the visit answers `ReservationRequired` (idempotency).
- `carriedBy` only for a positive-integer carrier with empty hands; no new remote, action or save field (networking).
- Staff targets are pure lot-frame points outside every `NpcPath.obstacles()` box and inside the walk area (npc-ai).
- Player text only through Localization keys, en and de.
- Collaboration: technical and minor gameplay choices, ruled above; no owner decision open.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `Customers.CheckoutCarry`, `Customers.CounterPickup` |
| `src/shared/NpcPath.lua`, `Staff.lua`, `Localization.lua` | Change | spot helpers; `orderApproach`; 3 keys |
| `src/server/Services/CompanyStateService.lua`, `CustomerNpcService.lua` | Change | carrier in the settle |
| `src/server/main.server.lua` | Change | `checkoutAt` |
| `src/server/Services/WorldService.lua`, `StaffNpcService.lua` | Change | tree position; staff approach |
| `src/shared/Tutorial.lua`, `src/client/Tutorial.client.lua` | Change | Part E only |
| `tests/studio/Cases/CustomerCheckout_Test.lua`, `NpcPath_Test.lua`, `Staff_Test.lua`, `Tutorial_Test.lua` | Change | new tests |
| `tests/studio/Playtest/Support/Base.lua`; `Steps/Checkout.lua`, `Npc.lua`, `Goals.lua`, `Soak.lua`, `Staff.lua` | Change | runner |
| `docs/TEST_PLAN.md`, `docs/DECISION_LOG.md` | Change | step 41b line; rulings |

## Data and config
After `MaxOpenCustomerOrders` in `GameConfig.Customers`:
```lua
-- CM2-CHECKOUTCARRY (OWNER DECIDED 2026-12-05): false = today's pickup row and the handsFull refusal
CheckoutCarry = true,
-- PROVISIONAL: lot-frame spots per parking space next to the counter (inside KeepClear Checkout)
CounterPickup = {
	Spots = { { x = -9.5, z = 14.5 }, { x = -9.5, z = 18 }, { x = -6.5, z = 14.5 }, { x = -6.5, z = 18 } },
	Approach = { { x = -7.5, z = 14.5 }, { x = -7.5, z = 18 }, { x = -4.5, z = 14.5 }, { x = -4.5, z = 18 } },
},
```
No schema or migration.

## Steps
1. GameConfig as above.
2. `NpcPath.lua` (pure, after `staffPoint`):
   - `NpcPath.counterSpot(space: number): Point` → copy of `GameConfig.Customers.CounterPickup.Spots[math.clamp(math.floor(space), 1, 4)]`; a non-finite `space` → index 1.
   - `NpcPath.counterApproach(space: number): Point` → same over `Approach`.
   - `NpcPath.counterGap(p: Point): number` → horizontal distance from `p` to the `Path.Counter` box (0 inside).
3. `Staff.lua`: `Staff.orderApproach(space: number): Point` → `NpcPath.counterApproach(space)` if `GameConfig.Customers.CheckoutCarry`, else `Staff.pickupApproach(space)`. (require `NpcPath`; no cycle, NpcPath does not require Staff).
4. `CompanyStateService:npcSettle(companyId, visitId, placementId, onSold, queueSeconds, vip, carrierUserId: number?)`: inside the section, after `if space ~= nil then … end` and before `return true, sale`:
   ```lua
   -- CM2-CHECKOUTCARRY: the checking-out player holds the tree at once (same write as the sale)
   if sale.order ~= nil and isPositiveInteger(carrierUserId)
       and CustomerOrderService.carriedOrderNumber(state, carrierUserId :: number) == nil then
       CustomerOrderService.carry(state, carrierUserId :: number, sale.order.orderNumber)
   end
   ```
   Add a local `isPositiveInteger` (number, finite, integer, > 0); one comment line on the new parameter.
5. `CustomerNpcService`: `checkout(companyId, plotId, carrierUserId: number?)` → `self:_serve(visit, carrierUserId)`; `_serve(visit, carrierUserId: number?)` → `pcall(self._settle, self, visit, carrierUserId)`; `_settle(visit, carrierUserId: number?)` passes it as the 7th argument of `npcSettle`. The Cashier tick keeps `self:_serve(visit)` (nil). Comment on `checkout`: "carrierUserId (CM2-CHECKOUTCARRY): the validated player who holds the tree".
6. `main.server.lua` `checkoutAt`:
   - Wrap the `handsFull` refusal: `if not config.Customers.CheckoutCarry and companies:getCarriedOrderNumber(...) ~= nil then tell(player, "handsFull") return end`.
   - `local ok, sale = npc:checkout(companyId, plotId, if carry then player.UserId else nil)` (`carry` = the switch). If `carry and ok` and `sale.order` is a table, `n = sale.order.orderNumber`: when `companies:getCarriedOrderNumber(companyId, player.UserId) == n` and `player.Character` exists → `orderLook(player, n)` and `WorldService.attachCarriedTree(character, n, speciesId, sizeId, netted)`; when it is not n → `tell(player, "checkoutAtCounter")`.
   Update the comment above `checkoutLast` (empty hands only with the switch off).
7. `WorldService.syncCustomerOrders`, pickup build: after `base` is computed and before the rack-slot override: `if GameConfig.Customers.CheckoutCarry then local spot = NpcPath.counterSpot(order.parkingSpace); base = lotPosition(plot, spot.x, spot.z, lotTop(plot)) end` (NpcPath is required already). Rack-slot override, `column` and label stagger stay; extend the row comment.
8. `StaffNpcService`: the three `Staff.pickupApproach(…)` calls (~l.429, 464, 581) become `Staff.orderApproach(…)` with the same arguments.
9. `Localization.lua`, en after `handsFull` and de after its `handsFull`:
   | Key | en | de |
   |---|---|---|
   | `checkoutAtCounter` | Hands full! The tree waits next to the counter | Hände voll! Der Baum wartet neben der Kasse |
   | `tutorialCarryNet` | Carry the tree to the net machine | Trag den Baum zur Netzmaschine |
   | `tutorialCarryCar` | Bring the tree to the customer's car | Bring den Baum zum Auto des Kunden |
   (`tutorial*` keys with the other `tutorial*` keys; dropped if Part E is skipped.)
10. **Part E (tutorial), TUT5 gate:** if `git log main` shows a CM2-TUT5 commit or `Tutorial.Steps` on `main` differs from `{ "Stock", "Checkout", "Order", "Done" }`, skip Part E and its test, finish 1-9 and 11, and report "Part E needs amendment"; the planner writes Amendment E against TUT5. Otherwise:
    - `Tutorial.carryHint(step: any, carryOn: boolean, carrying: boolean, netted: boolean): string?` → `nil` unless `carryOn and carrying and step == "Order"`; then `"tutorialCarryCar"` if `netted`, else `"tutorialCarryNet"`.
    - `Tutorial.client.lua` (require `Tutorial` from Shared): `stepHint` gets a third return `carryKey: string?`. First lines: `carried` = the character's `CarriedTree` (nil-safe); `key = Tutorial.carryHint(step, GameConfig.Customers.CheckoutCarry, carried ~= nil, carried ~= nil and carried:GetAttribute("Netted") == true)`; `tutorialCarryNet` → `localized(key)`, the plot's `NettingMachine` `FindFirstChild("MachineBase", true)` (BasePart or nil), key; `tutorialCarryCar` → `localized(key)`, `CustomerOrders.CustomerCar_<CarriedTree OrderNumber>` PrimaryPart or nil, key. In `refresh`'s last branch, with `carryKey` set: `setGuiTarget(nil, false)` (the existing `refreshSeconds` loop picks up carry changes).
11. Runner (Studio only; see Playtest): `Base.lua` adds and exports in `ctx` next to `serveCounter`:
    - `heldByR(number): boolean` → R's snapshot row for `number` has `carried == true and carriedBy == R.userId`.
    - `atCounterSpot(plotId, number, userId): (boolean, string)` → `PickupTree_<number>` PrimaryPart in lot frame (`NpcPath.fromWorld`, plot centre) within 1 stud of `NpcPath.counterSpot(parkingSpace)` (row from `snap(userId)`) and `counterGap ≤ 6`; string `"#n at (x, z), gap g"`.
    - `Npc.lua` `loadAndAwaitDeparture` and `Goals.lua` `deliver`: the "already carried" check passes when `heldByR(n)`; if held, skip the PickupTree poll, teleport and carry; net and load as before.
    - `Soak.lua` `servePlayerOrders`: first, for an order with `carriedBy == R.userId` (any parity): `net(number)`, teleport to `CustomerCar_<n>` if present, `prompt("load", n)`.
    - `Checkout.lua`: new step `addStep("41b", "CHECKOUT_CARRY", { "03" }, withNpcCleanup(carryStep))` after 41, header comment lines. `carryStep`:
      Switch on: a) `ensureDouglas`, `npcVisit(8)`, poll CheckingOut (as 41), `serveCounter() == "served"`; new order n: `heldByR(n)`, within 2 s `CarriedTree.OrderNumber == n`, no `PickupTree_n`; `ctx.holdSeconds > 0` → emit `HOLD 41b tree in hand`, wait. b) `net(n)`, `CarriedTree.Netted` within 3 s; load at `CustomerCar_n`: order gone, cash delta 0 (electric bonus if the summary has `electric`). c) `m = visit(R.userId, 8)`: `atCounterSpot` true, carry m; `npcVisit(8)`, served; new order k not carried, `heldByR(m)`, within 3 s `atCounterSpot(R.plotId, k, R.userId)`. d) net and load m; carry k from its spot: `heldByR(k)`. Detail `"in hand #n, +$0 at load; full hands #k at counter (gap g); picked up"`.
      Switch off: one served sale: not carried, `PickupTree_n` within 3 s, `atCounterSpot` false; detail `"switch off: pickup row"`.
    - `Staff.lua` step 44: after the sales check, with the switch on, for each new S order: within 3 s `atCounterSpot(S.plotId, n, S.userId)` and not carried. Step 46: after its sale, with the switch on, `atCounterSpot` true before the Lot Worker wait.
12. Docs: `TEST_PLAN.md` one line for step 41b and the 44/46 additions; DECISION_LOG rulings R1-R9.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `CustomerCheckout_Test.lua` | "a player checkout puts the tree in the carrier's hands" | `checkout(A, PLOT_1, 42)` ok; `getCarriedOrderNumber(A, 42)` = new order; row `carried`; sales +1, cash +price once; again → `NoCustomer` |
| same | "full hands: the next sale waits uncarried" | queue of 2; checkout with 42 twice; first carried by 42, second `carried == false`, 42 still holds the first; sales +2 |
| same | "a Cashier sale and a carrier-less checkout carry nothing" | Cashier harness (`addCompany(…, 1, 1)`): served order not carried; second company, `checkout(A, PLOT_1)` without carrier: not carried |
| same | "an invalid carrier is ignored" | carriers `0`, `-1`, `1.5`, `0/0`, one fresh harness each: sale ok, not carried |
| `NpcPath_Test.lua` | "counter spots lie next to the counter, clear of the queue" | k = 1..4: `counterGap(spot) ≤ 6` and `> 0`; spot inside KeepClear `Checkout` and outside `Gate`; not strictly inside any `obstacles()` box; ≥ 4.5 from every queue slot; pairwise ≥ 3; `inLot(spot, 1)`; `counterSpot(0)`/`(9)`/`(0/0)` clamp to 1/4/1 |
| same | "counter approaches are walkable" | k = 1..4: approach outside every obstacle, `inWalkArea(p, 1)`, `#NpcPath.route(approach, NpcPath.door(k), 1) > 0` |
| `Staff_Test.lua` | "orderApproach follows CheckoutCarry" | switch true: `orderApproach(2)` = `counterApproach(2)`; false: = `pickupApproach(2)`; restore with `pcall` |
| `Tutorial_Test.lua` (Part E) | "carryHint by switch, carrying and net" | Order/on/carrying/unnetted → `tutorialCarryNet`; netted → `tutorialCarryCar`; switch off, not carrying, or step `Checkout` → nil |

Switch overrides: `local original = GameConfig.Customers.CheckoutCarry`, set, `pcall(body)`, restore, rethrow.

## Playtest (Studio, via playtester)
Studio now (order state, core loop). Start through `runPlaytest`. Key input does not reach the game: all actions go through StudioTestHook (`prompt checkout/carry/net/load`, `visit`, `npcVisit`), the same server handlers as the prompts. The real E hold was proven by CM2-NETSELF A1; not repeated.
1. Smoke run PASS.
2. `runPlaytest { mode = "full", only = { "41", "41b", "44", "46", "88", "94", "94b" } }` → all PASS.
3. `runPlaytest { mode = "full", only = { "41b" }, holdSeconds = 15 }`: at `HOLD 41b` screenshot the character holding the tree; record the path.
4. Switch off (Studio-only edit `GameConfig.Customers.CheckoutCarry = false`, not committed): `only = { "41", "41b", "44", "46" }` PASS; restore.
5. Full run PASS (core-loop change).

## Acceptance
- `lune run tools/check.luau` PASS; headless count = baseline + 8 (+7 if Part E is skipped).
- Ticket (a) the new tests; (b) playtest 2-4 (in hand, netted, +$0 at load; full hands → counter spot; Cashier tree ≤ 6 studs from the counter body (44), Lot Worker (46) and player (41b d) pick it up; switch off = old); (c) playtest 2 and 5; (d) checks; (e) Part E, or reported by the TUT5 gate. No new remote, action or save field.

## Out of scope
Counter-spot art or sign; the KeepClear `Pickup` box (stays for switch off); a client "drop tree" action; TUT5's step model (Amendment E).

## Amendment 1 (2026-12-05, planner-high)
Cause: two headless FAILs after steps 1-9 and 11 (check 1555/1557). Both are plan gaps, not code bugs.

**A1-1 `checkoutAtCounter` too long.** The English text has 9 words; the default panel limit is 8 (Localization_Test "keeps panel texts within the kid-simple limits (CM2-KID3)"). Shorten the text; no ALLOW entry (kid-simple text is the owner's goal).
| Key | en (new) | de (unchanged) |
|---|---|---|
| `checkoutAtCounter` | Hands full! Tree waits at the counter | Hände voll! Der Baum wartet neben der Kasse |
Change `src/shared/Localization.lua` line ~39 only. The comment in `main.server.lua` ~l. 1034 stays.

**A1-2 Part E retired.** CM2-TUT5 (`docs/plans/CM2-TUT5.md`, rows `tutorialNet`/`tutorialNetHold`/`tutorialLoad`, ≤ 5 words) owns the carry hints, and its plan says it covers acceptance (e). So: no `tutorialCarryNet`/`tutorialCarryCar` keys, no `Tutorial.carryHint`, no `Tutorial_Test` case, no change to `Tutorial.lua`/`Tutorial.client.lua`. Step 10 and its Tests row are void; no Amendment E follows. Acceptance (e) reads: "covered by CM2-TUT5".

**A1-3 `StaffNpcService_Test.lua` joins the plan** (Files table: Change, "Lot Worker test follows the switch"). The test "the Lot Worker loads the oldest order exactly once" (~l. 355) assumed the pickup row; staff now go to `Staff.orderApproach`.
1. Lift its body into a local function above it: `local function loadsOldestOnce(carryOn: boolean)`. First lines: `local original = GameConfig.Customers.CheckoutCarry`, `GameConfig.Customers.CheckoutCarry = carryOn`, `local ok, err = pcall(function() … body … end)`, restore `original`, `if not ok then error(err, 0) end`.
2. In the body: `local approach = Staff.orderApproach(2)`; then `expect.equal` on `approach.x`/`approach.z` against `NpcPath.counterApproach(2)` when `carryOn`, else against `Staff.pickupApproach(2)`.
3. `local firstStop = NpcPath.route(approach, NpcPath.door(2), 0)[1] or approach` (an empty route means the avatar stands on the approach). Everything else in the body stays as is.
4. Two tests in place of the old one: "the Lot Worker loads the oldest order exactly once" → `loadsOldestOnce(true)`; "the Lot Worker loads the oldest order exactly once (switch off)" → `loadsOldestOnce(false)`.
If the switch-on variant still fails after this on anything but the approach (e.g. the walk-check or load count), stop and report: that is a service bug, not a test gap.

**Counts.** Headless total 1557 → 1558 (one new switch-off test); expected `lune run tools/check.luau` PASS with 1558/1558. Acceptance line becomes: "headless count = baseline + 8 (7 planned without Part E, plus the switch-off variant)".

**Docs.** DECISION_LOG gains "A1: checkoutAtCounter shortened (en); Part E retired to CM2-TUT5" under the CHECKOUTCARRY rulings. Playtests unchanged.
