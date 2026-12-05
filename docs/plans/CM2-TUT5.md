# CM2-TUT5 — Tutorial a five-year-old can follow

By `planner-high`; implementer `implementer-opus`; playtester; reviewer. Pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
Every fresh save walks the whole loop, one short line and a big pointer at a time: computer → order → bay → place → customer → check out → net → car (paid at checkout). CHECKOUTCARRY switch on or off, phone and desktop.

## Source of truth
Backlog CM2-TUT5; DECISION_LOG 2026-12-05 (TUT5, base-chat defaults ~02:15); PRODUCT_SPEC "Kid-simple UI" rule 6 (≤ 5 words plus arrow/trail); plans CM2-49, CM2-ONB3B. PROVISIONAL (reference tutorial not observed).

**Root cause of "Sell 2 trees" and no PC hint (code-proven):**
1. `SaveSlotPicker.lua` ~l. 494 offers the tutorial only if `profile.tutorialOffered ~= true`; `_touch` sets the flag on every owner play. The owner had played before, so his new save loaded `Done`: no hint bar, and the goal card (ladder goal 1, `hudGoalSellTrees`) popped freely. Runner step 55 asserts exactly this.
2. Even a first save starts at Stock (CM2-ONB3 order Stock → Checkout → Order): the computer appears only at step 3.
3. `canPop` (UiController) only checks the bar's `Visible`, so the card shows whenever the bar hides.

## Implementer tier
Tier: L. Reason: saved tutorial state with new values and old-save resume, events in the sale/order services, cause new.

## Skill checks
- data: no schema bump; values valid for `validate`; load normalizers idempotent. A pre-TUT5 build refuses `Net`/`Load` records (untouched): roll forward only.
- gui: phone first (844x390); overlays by `AbsolutePosition`; nothing over the bar; the client never sets the step.
- input/localization: text names the prompt's own ActionText; every string a key, en + de, ≤ 5 words.
- npc-ai: only the stop count changes. R1-R5 are reversible; the reviewer logs them.

## Rulings
- **R1** Every fresh owner save starts the tutorial (the `tutorialOffered` flag stays for funnel eligibility only). Veterans skip with two taps.
- **R2** Server steps `{ "Order", "Stock", "Checkout", "Net", "Load", "Done" }`. All old names stay, so the old-save mapping is the identity (no rewrite, idempotent by construction): old `Order` redoes the loop from ordering, old `Checkout` continues to Net and Load, old `Stock` places next.
- **R3** Starter trees and the instant first order stay (ONB3). Catch-up stays: placing on `Order` jumps to `Checkout` (no pointer leads to the bay first). Keeps runner 85/90 green.
- **R4** Pick-up + place = server step `Stock` (the bay prompt opens client-only Stocking); customer + check out = `Checkout`. Finer steps are client sub-hints (pure `TutorialHint`).
- **R5** Funnel "Onboarding" renumbers to 11 steps (analytics only).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/Tutorial.lua` | Change | steps, events, min steps, `reconcile` |
| `src/shared/TutorialHint.lua` | New | pure sub-hint table |
| `src/shared/GameConfig.lua` | Change | `GameConfig.Tutorial` |
| `src/shared/BusinessState.lua` | Change | reconcile at load |
| `src/shared/Localization.lua` | Change | en + de keys |
| `src/shared/UiTheme.lua` | Change | arrow and trail sizes |
| `src/server/Services/CustomerOrderService.lua` | Change | Netted/Loaded, reconcile |
| `src/server/Services/CustomerSimulationService.lua` | Change | sale without order |
| `src/server/Services/CustomerNpcService.lua` | Change | `browseStopCount` |
| `src/server/Services/SaveSlotPicker.lua` | Change | R1 |
| `src/client/Tutorial.client.lua` | Change | TutorialHint, targets, hook |
| `src/client/UiController.client.lua` | Change | goal card waits |
| `tests/headless/run.luau` | Change | path, scan |
| `tests/studio/Cases/`: Tutorial, TutorialHint (new), CustomerNpcService, SaveSlotService, OnboardingFunnel, Localization `_Test.lua` | Change | tests |
| `tests/studio/Playtest/Steps/` Tutorial, Funnel, Onboarding | Change | runner 54, 55, 80, 85 |

## Data and config
- `GameConfig.Tutorial = { CustomerBrowseStops = 1 }` PROVISIONAL: browse stops while the save is on `Checkout`.
- Save shape unchanged; new step values `Net`, `Load`; no schema bump (29 stays; 31-34 untouched).
- `UiTheme.TutorialBar`: add `worldArrowSize = 72`, `worldArrowBobStuds = 1`, `worldArrowBobSeconds = 0.8`. `UiTheme.TutorialTrail.width` 1.2 → 1.6. All PROVISIONAL.

## Steps
1. **`Tutorial.lua`**: `Steps` as R2. `EventStep = { Ordered = "Order", Stocked = "Stock", Sold = "Checkout", Netted = "Net", Loaded = "Load" }`. New `MinStep = { Ordered = "Order", Netted = "Net", Loaded = "Net" }`. `advance`: the `Ordered` special case becomes: `MinStep[event]` set and `current < index(MinStep)` → false; else today's rule. New `Tutorial.reconcile(state): boolean`: valid tutorial on `Net`/`Load` and `state.customerOrders` not a table with an entry → step `Checkout`, true; else false. Other functions unchanged.
2. **`BusinessState.migrate`** current-schema block: `Tutorial.reconcile(state)` right after `GoalLadder.normalize(state)`.
3. **`CustomerOrderService`**: require Tutorial from `Shared`. `net`: after `netStage = "netted"` (not the no-op) `Tutorial.advance(state, "Netted")`; local `complete` before `return`: `advance(state, "Loaded")`; `expire` after the loop if `expired > 0`: `Tutorial.reconcile(state)`.
4. **`CustomerSimulationService`** after `Tutorial.advance(state, "Sold")`: `if type(sale.order) ~= "table" then Tutorial.advance(state, "Loaded") end` (carless or failed order; `createFromSale` returns an error string on failure).
5. **`CustomerNpcService`**: new `CustomerNpcService.browseStopCount(seq: number, tutorial: boolean): number` = `GameConfig.Tutorial.CustomerBrowseStops` if `tutorial`, else today's `Npc.BrowseStopsMin + (seq % (Npc.BrowseStopsMax - Npc.BrowseStopsMin + 1))`. At ~l. 652: `tutorial = self._companies.tutorialAttribute ~= nil and self._companies:tutorialAttribute(visit.companyId) == "Checkout"`.
6. **`SaveSlotPicker`** ~l. 490-494: `tutorial = entry.role == "Owner"`, comment CM2-TUT5 R1.
7. **`TutorialHint.lua`** (pure, `--!strict`, no services): `TutorialHint.pick(input): { key: string?, world: string?, gui: string?, bar: boolean }`. Input fields: `step: string?`, `held: string?`, `computerOpen`, `nearComputer`, `hasBayTrees`, `nearBay`, `hasArriving`, `customerAtCounter`, `carrying`, `carriedNetted`, `nearMachine`, `hasPickupTree` (booleans). Rows, first match wins:

| Condition | key | world | gui | bar |
|---|---|---|---|---|
| step not Order/Stock/Checkout/Net/Load | nil | nil | nil | false |
| held not nil and not LotManager/Stocking | nil | nil | nil | false |
| held LotManager, step Order | nil | nil | `Supplier` | false |
| held LotManager, other step | nil | nil | `CloseLotManager` | false |
| held Stocking, step Stock | `tutorialPlace` | nil | nil | true |
| held Stocking, other step | the step's row, world nil | | | true |
| Order, computerOpen | `tutorialOrder` | nil | `LotManagerButton` | true |
| Order, nearComputer | `tutorialComputerPrompt` | `Computer` | nil | true |
| Order | `tutorialComputer` | `Computer` | nil | true |
| Stock, hasBayTrees | nearBay ? `tutorialStockPrompt` : `tutorialStock` | `Bay` | nil | true |
| Stock, hasArriving | `tutorialDelivery` | `ArrivingBay` | nil | true |
| Stock | `tutorialDelivery` | nil | nil | true |
| Checkout | customerAtCounter ? `tutorialCheckout` : `tutorialCheckoutWait` | `Counter` | nil | true |
| Net or Load, carrying, not carriedNetted | nearMachine ? `tutorialNetHold` : `tutorialNet` | `NetMachine` | nil | true |
| Net or Load, carrying, carriedNetted | `tutorialLoad` | `Car` | nil | true |
| Net or Load, hasPickupTree | `tutorialPickUp` | `PickupTree` | nil | true |
| Net | `tutorialNet` | `NetMachine` | nil | true |
| Load | `tutorialLoad` | nil | nil | true |

8. **`Tutorial.client.lua`**: `ACTIVE_STEPS` + `Net`, `Load`. `stepHint` and the held branches of `refresh` become one `TutorialHint.pick(input)`; guards (CompanyReady, base layer, doneUntil, dismissed), Skip, docking and handlers stay. Inputs (keep `nearStockPrompt(`): `nearComputer`/`nearMachine` = root within the prompt's `MaxActivationDistance` of its parent part (`ComputerPrompt` found recursively in the plot; first `NetTree` prompt under `plot.NettingMachine`); `customerAtCounter` = `promptEnabled(counterBase, "CheckoutPrompt")`; `carrying` = `Character.CarriedTree`, `carriedNetted` = its `Netted == true`; `hasPickupTree` = lowest-n Model `PickupTree_<n>` with PrimaryPart in `plot.CustomerOrders`.
   World symbols: `Computer` = `computerSpot`; `Bay`/`ArrivingBay` = `bayTargets`; `Counter` = `counterBase`; `NetMachine` = NetTree prompt parent, else `NettingMachine.PrimaryPart`; `PickupTree` = that PrimaryPart; `Car` = `CustomerCar_<carried OrderNumber>` PrimaryPart, else lowest `CustomerCar_<n>`. GUI: `LotManagerButton` = `lotManagerButton()`; `Supplier` = `supplierTargets()` (order button if shown, else tab); `CloseLotManager` = `ChristmasMarketUI.LotManager` descendant `CloseLotManager`. All GUI targets get the arrow. `bar == false` → `showBar(nil, false)`. Missing part → that pointer hidden, text stays.
   World arrow: size `BAR.worldArrowSize`, `TextScaled = true`; while enabled a RenderStepped bob `StudsOffset.Y = worldArrowStuds + worldArrowBobStuds * sin(2π · os.clock() / worldArrowBobSeconds)`, off when disabled or under `ReducedMotionEnabled` (as `DecorBadge.lua`).
   Studio hook `UiKit.setStudioAction("tutorialHint", fn)` → `{ ok = true, step, key, world, worldPart, gui, guiTarget, barVisible, text }`.
9. **`UiController.client.lua`**: move `tutorialActive()` above `canPop`; `canPop` adds `and not tutorialActive()`; the existing `TutorialStep` connection also calls `updateGoal()`.
10. **Localization** (reworded in place; * new):

| Key | en | de |
|---|---|---|
| tutorialComputer | Walk to your computer! | Lauf zu deinem Computer! |
| tutorialComputerPrompt* | Tap Use computer! | Tippe auf Use computer! |
| tutorialOrder | Tap Lot Manager! | Tippe auf Lot Manager! |
| tutorialDelivery | Your trees are coming! | Deine Bäume kommen gleich! |
| tutorialStock | Walk to your trees! | Lauf zu deinen Bäumen! |
| tutorialStockPrompt | Tap Stock! | Tippe auf Stock! |
| tutorialPlace | Tap the ground to place! | Tippe auf den Boden! |
| tutorialCheckoutWait | Go to the counter! | Geh zur Kasse! |
| tutorialCheckout | Tap Check Out! | Tippe auf Check Out! |
| tutorialPickUp* | Pick up the tree! | Heb den Baum auf! |
| tutorialNet* | Walk to the net machine! | Lauf zur Netzmaschine! |
| tutorialNetHold* | Hold Net tree! | Halte Net tree gedrückt! |
| tutorialLoad* | Put it in the car! | Leg ihn ins Auto! |
| tutorialDone | You did it! Great job! | Geschafft! Super gemacht! |

11. **UiTheme**: values above. **`run.luau`**: `TutorialHint` in `sourcePaths`; the CM2-NOLAYOUT scan looks for `"tutorialStockPrompt"` in `TutorialHint.lua`, `nearStockPrompt(` stays in the client.
12. **Runner** (`tests/studio/Playtest/Steps/`; `machineBase`, `net`, `orderPart`, `prompt`, `teleport` from `ctx` as `Netting.lua`):
   - 54 TUTORIAL_FLOW: setStep `Order` → `orderTrees` + delivery → `Stock` → `placeOne` → `Checkout` → `npcVisit(8)`, serve → `Net` (attribute too) → newest open order n: unless carried (switch on), `teleport` to `PickupTree_n`, `prompt("carry", n)`; `teleport(machineBase())`, `net(n)` → `Load` → `teleport` to `CustomerCar_n`, `prompt("load", n)` → `Done`, not skipped; rejoin → `Done`; setStep `Net` without an open order, rejoin → `Checkout`; setStep `Stock`, rejoin → `Stock`; Skip block unchanged.
   - 55 TUTORIAL_FRESH: first new save `Order` (3 starter trees, flag set); **second new save also `Order`** with 3 trees (cause 1 fixed).
   - 80 FUNNEL_FLOW: await 5 (Tutorial: Order) → order → 6 → `placeOne(R.userId, 1)` → 7 → sale → 9 (First sale 8) → carry/net → 10 → load → 11; `#onboarding == 11`.
   - 85 ONB3_FIRST_CUSTOMER: new save `Order`; after the placed tree `Checkout`; after the sale `Net`; after the first order (`dueIn == 0` kept) still `Net`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Tutorial_Test | existing tests updated | new save `Order`; reset returns `Order`; service test in the new order |
| Tutorial_Test | advances step by step and catches up (rewrite) | Ordered→Stocked→Sold→Netted→Loaded ends `Done`; Stocked on Order → Checkout; Sold on Order → Net |
| Tutorial_Test | events below their minimum step change nothing (new) | Ordered on Stock, Netted/Loaded on Checkout → false; Loaded on Net → Done |
| Tutorial_Test | legacy steps load unchanged and resume (new) | schema-29 Stock/Checkout/Order/Done records keep the step through `migrate`, twice identical; Checkout + Sold → Net |
| Tutorial_Test | reconcile (new) | Net/Load without orders → Checkout once, then false; with an order false; runs in `migrate` |
| Tutorial_Test | services drive Net and Load (new) | `net` → Load, re-net no advance; `load` → Done; `expire` of the only order on Net → Checkout |
| TutorialHint_Test (new) | 6 tests: hidden, LotManager, Order, Stock, Checkout, Net/Load | every row of the step 7 table |
| CustomerNpcService_Test | tutorial arrival buys (update); browseStopCount (new) | step after sale `Net`; tutorial → 1, else today's formula for seq 0..5 |
| SaveSlotService_Test | offers the tutorial on every new owned save (rename) | both new saves `Order`, not skipped, flag true |
| OnboardingFunnel_Test | update | 11 steps: 5 Order, 6 Stock, 7 Checkout, 8 FirstSale, 9 Net, 10 Load, 11 TutorialDone |
| Localization_Test | tutorial keys | 5 new keys listed; word limits pass |

## Playtest (Studio, via playtester)
1. `runPlaytest` smoke plus `only = { "54", "55", "80", "85", "90" }` → PASS (if the CHECKOUTCARRY switch exists on `main`: off, then 54 again with it on).
2. Phone emulator 844x390, new save via the picker (no `tutorialOffer` reset needed, R1), timer from spawn. Within 2 s the `tutorialHint` hook reads `Order`, `tutorialComputer`, `worldPart = "ComputerSpot"`, `barVisible = true`; `trail` hook enabled; `GoalSlot` not Visible.
3. Play by hand, hook after each action: computer → `tutorialComputerPrompt` → `tutorialOrder`/LotManagerButton → gui Supplier → order → `Stock`, gui `CloseLotManager` → `tutorialStock`/Bay → `tutorialStockPrompt` → `tutorialPlace` → `Checkout`, `tutorialCheckoutWait`/CounterBase → `tutorialCheckout` → `Net`, `tutorialPickUp`/PickupTree_n (switch off) → `tutorialNet` → `tutorialNetHold` → `Load`, `tutorialLoad`/CustomerCar_n → `Done`, `tutorialDone`, then the goal card pops. Record the measured time; target **≤ 3:00**.
4. Phone screenshots at Order, Checkout, Net: one line, not clipped, nothing over the bar.
5. Desktop 1564x730: steps 2-3 by hook readouts.
6. `tutorialSet` `Checkout` on the main save, rejoin → `tutorialCheckoutWait`; `tutorialSet` `Load` without an open order, rejoin → `Checkout`.
7. Full run (core loop and runner changed) → PASS except known flakes named in PROGRESS.

## Acceptance
- Checks: `lune run tools/check.luau` PASS; tests `1561/1561` (1550 + 4 Tutorial + 6 TutorialHint + 1 CustomerNpcService; the reviewer re-bases if other tasks landed).
- Ticket (a) cause above; (b) headless table; (c) playtest 2-6 PASS, measured phone time ≤ 3:00; (d) runner 54/55/80/85/90 and a full run PASS; (e) checks. Then CM2-49T (PC-12).

## Contract with CM2-CHECKOUTCARRY
TUT5 reads only `Character.CarriedTree` (`OrderNumber`, `Netted`), `PickupTree_<n>`/`CustomerCar_<n>` in `plot.CustomerOrders`, the `Sold` advance in `CustomerSimulationService` and `CustomerOrderService.net/load/expire`. CHECKOUTCARRY keeps these; switch on, Net starts at `tutorialNet`. Its acceptance (e) carry text is covered here.

## Out of scope
Server steps for pick-up or arrival; removing starter trees; screen-edge arrow; text in the docked phone bar while Stocking; funnel rename; docs beyond PROGRESS/DECISION_LOG (reviewer).
