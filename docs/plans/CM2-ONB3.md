# CM2-ONB3 — Hands-on first session

Written by: `planner-high`. Implemented by: `implementer-opus`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A new save starts with starter trees in a bay and one customer already waiting: the player places a tree, sells it at the counter, then orders in the Lot Manager, and that first order arrives at once.

## Source of truth
- PRODUCT_SPEC top bullet "Cleanup, then first-session onboarding" (B), OWNER DECIDED 2026-11-29.
- DECISION_LOG 2026-11-29 "repo cleanup first, then first-session onboarding overhaul" ideas 1, 2; the netting ruling (7) there: no netting step here.
- Backlog `CM2-ONB3` (a)-(d). CM2-49, CM2-SALE1, CM2-ONB1, CM2-BROWSE.

## Implementer tier
Tier: L. Reason: save schema 25 with a migration, a server inventory grant into the bays, and a change to the delivery timing of a paid order.

## Skill checks
- roblox-data: versioned schema; migrate, then validate; the new field gets a default in `new`, the 24→25 step and the legacy-v1 branch; booleans only (serializable).
- roblox-data: the grant runs inside the `UpdateAsync` transform for a missing record only, so a transform retry rebuilds the record and never grants twice; rejoin and teammates load an existing record (no grant).
- roblox-security: no client input reaches the grant, the hold or the instant flag; no new remote, no new action, no payload field.
- roblox-npc-ai: the new FSM state has a positive timeout and a success exit; the over-long visit guard must not fire because of the wait.
- roblox-localization: no new player text (existing `tutorial*` keys cover every hint).

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `GameConfig.Onboarding` |
| `src/shared/Tutorial.lua` | Change | new step order and advance rule |
| `src/shared/BusinessState.lua` | Change | schema 25, `onboarding` field, `grantStarter`, `deliverySecondsFor`, `holdsFirstCustomer`, instant first delivery |
| `src/server/Services/PersistenceService.lua` | Change | grant on a fresh record |
| `src/server/Services/CompanyStateService.lua` | Change | delivery seconds via `deliverySecondsFor`, `npcHoldsForStock`, snapshot fields |
| `src/server/Services/CustomerNpcService.lua` | Change | `WaitingForStock` state, arrival hold |
| `src/client/Tutorial.client.lua` | Change | header comment only (order Stock → Checkout → Order) |
| `tests/studio/Cases/Onboarding_Test.lua` | New | grant, migration, instant delivery, hold, waiting visit |
| `tests/studio/Cases/Tutorial_Test.lua`, `OnboardingFunnel_Test.lua`, `SaveSlotService_Test.lua`, every test pinning schema 24 | Change | new order and schema 25 |
| `tests/studio/Playtest/Steps/Tutorial.lua`, `Steps/Funnel.lua` | Change | steps 54, 55, 80 in the new order |
| `tests/studio/Playtest/Steps/Onboarding.lua` | New | step 85 `ONB3_FIRST_CUSTOMER`; install it in `RunPlaytest.execute` right after `Steps/Funnel` |

## Data and config
```lua
GameConfig.Onboarding = {
	StarterTrees = { speciesId = "DouglasFir", sizeId = "Medium", count = 3 }, -- PROVISIONAL (CM2-ONB3)
	FirstCustomerWaitSeconds = 240, -- PROVISIONAL: the waiting first customer gives up after this
}
```
- Schema field `onboarding = { starterGranted: boolean, firstDeliveryInstant: boolean }`.
  - `BusinessState.new`: `{ starterGranted = false, firstDeliveryInstant = false }` (only PersistenceService grants).
  - Migration 24 → 25 and the legacy-v1 branch: `{ starterGranted = true, firstDeliveryInstant = false }` (old saves get nothing), except the old-tutorial rule in step 2.
- `SCHEMA_VERSION = 25`. **CM2-NET1's planned schema 25 becomes 26** (report this; the backlog entry is not edited by this task).
- Tutorial steps: `Tutorial.Steps = { "Stock", "Checkout", "Order", "Done" }`; `EventStep` unchanged. Funnel steps follow automatically: 5 "Tutorial: Stock", 6 "Tutorial: Checkout", 7 "First sale", 8 "Tutorial: Order", 9 "Tutorial done" (`FirstSaleAfter = "Checkout"` stays).

## Steps
1. **Tutorial.lua**
   - `Steps` as above; `Tutorial.new(true)` returns step `"Stock"` (it takes `Steps[1]`, so write `step = if active then Tutorial.Steps[1] else "Done"`).
   - `advance`: keep the "completes its step and every earlier one" rule for `Stocked` and `Sold`; `Ordered` advances only when the current step is `"Order"` (an early order during Stock or Checkout returns false and changes nothing). Code: after computing `current`/`target`, `if eventStep == "Order" and tutorial.step ~= "Order" then return false end`.
   - Header comment: new order and the reason (CM2-ONB3, owner 2026-11-29). `guaranteesSale`, `skip`, `attribute`, `isValid` unchanged.
2. **BusinessState.lua**
   - `isOnboarding(value): boolean`: a table whose `starterGranted` and `firstDeliveryInstant` are booleans; `validate` returns false otherwise (next to the `Tutorial.isValid` check).
   - `BusinessState.grantStarter(state): (boolean, string?)`: return `false, "AlreadyGranted"` if `state.onboarding.starterGranted`; `bay = Receiving.freeBay(state)`, `false, "NoFreeBay"` if nil; `false, "StorageFull"` if `storageUsed(state) + count > storageCapacity(state)`; `Receiving.add(state, bay, speciesId, sizeId, count)` (false → `false, "InvalidStarter"`); then `starterGranted = true`, `firstDeliveryInstant = true`; No history entry, no cash, no `spent`; return `true, nil`.
   - Migration block after 23→24:
     ```
     if state.schemaVersion == 24 then
         state.schemaVersion = 25
         -- Schema 25 (CM2-ONB3): onboarding record; a save still on the old first step "Order"
         -- gets the starter trees and starts at "Stock" (hands-on order).
         state.onboarding = { starterGranted = true, firstDeliveryInstant = false }
         if type(state.tutorial) == "table" and state.tutorial.step == "Order" and state.tutorial.skipped ~= true then
             state.onboarding.starterGranted = false
             if BusinessState.grantStarter(state) then state.tutorial.step = "Stock" end
             state.onboarding.starterGranted = true
         end
     end
     ```
     A failed grant leaves the step on "Order", which is valid (it is now the third step). Old "Stock" and "Checkout" keep their names and stay valid.
   - Legacy-v1 branch: `state.onboarding = { starterGranted = true, firstDeliveryInstant = false }`.
   - `BusinessState.deliverySecondsFor(state, perkInstant: boolean): number` = `0` if `perkInstant` or `state.onboarding.firstDeliveryInstant == true`, else `GameConfig.DeliverySeconds`.
   - `placeCart`: when `state.onboarding.firstDeliveryInstant == true`, `dueIn = 0` regardless of `deliverySeconds`; after all checks passed and the records were written, set `state.onboarding.firstDeliveryInstant = false`. Failed carts leave the flag alone. Later carts use `deliverySeconds or GameConfig.DeliverySeconds` (30) as today.
   - `BusinessState.holdsFirstCustomer(state): boolean` = `state.sales == 0 and Receiving.storedTotal(state) > 0 and` no placement in `state.layout.placements` without a `state.reservations` entry.
3. **PersistenceService.load**, `previous == nil` branch: after `loadedState.saveSize = ...` call `BusinessState.grantStarter(loadedState)`; on `false` `warn` once with the code (the fresh record still loads). Then the existing `settings.tutorial` line. Update the function comment (every fresh record gets the starter trees, CM2-ONB3).
4. **CompanyStateService**
   - Supplier summary (around line 947) and `SupplierPlaceOrder` dispatch (around line 984): pass `BusinessState.deliverySecondsFor(state, self:perksOf(companyId).instantDelivery == true)` (summary) and the same value (placeCart's `deliverySeconds` argument).
   - `function CompanyStateService:npcHoldsForStock(companyId: string): boolean`: false without a session, else `BusinessState.holdsFirstCustomer(session.state)`. Read-only, no `_withSession`.
   - Test snapshot: add `onboarding = table.clone(state.onboarding)` and `storedTotal = Receiving.storedTotal(state)`; pending entries gain `createdAt = order.createdAt, dueAt = order.dueAt`.
5. **CustomerNpcService**
   - Fsm: `WaitingForStock = { timeout = GameConfig.Onboarding.FirstCustomerWaitSeconds, onTimeout = "Browsing" }`; add it to `GIVE_UP_STATES`.
   - Private `CustomerNpcService:_holds(companyId: string): boolean`: `local fn = self._companies.npcHoldsForStock`; true only if `type(fn) == "function"` and `fn(self._companies, companyId) == true` (fakes without the method keep today's behaviour).
   - `ENTRY.Browsing`: first line `if not visit.waited and not visit.loadTest and self:_holds(visit.companyId) then self:_enter(visit, "WaitingForStock") return end`.
   - `ENTRY.WaitingForStock(self, visit, now)`: `visit.waited = true` (the avatar stands where WalkingIn ended).
   - `STEP.WaitingForStock(self, visit, now)`: if `timedOut(visit, now)` or `not self:_holds(visit.companyId)`: `visit.waitedSeconds = now - visit.enteredAt`, `self:_enter(visit, "Browsing")`.
   - `newVisit`: `waited = false`, `waitedSeconds = 0`. Over-long guard in `_step`: `now - visit.startedAt - visit.waitedSeconds > self._maxVisitSeconds` (during the wait the elapsed time stays under 2.5 + 20 + 240 < 420).
   - `arrivalPass`: before the credit block, `if self:_holds(companyId) and self:countOnPlot(plotId) >= 1 then` skip this company's arrival this pass (credit unchanged, `_held` unchanged). So exactly one customer waits.
   - Snapshot entries: add `waited = visit.waited`.
6. **Tutorial.client.lua**: header comment states the order Stock → Checkout → Order (CM2-ONB3). No logic change: `stepHint` and `refresh` already handle each step on its own (Stock: bay arrow / Layout tile; Checkout: counter; Order: computer, Lot Manager, Supplier targets).
7. **Existing tests** (mechanical, report each in the handback):
   - Every `expect.equal(..., 24)` schema pin → 25 (BusinessState, SaveMigration, DayCycle, Tutorial tests).
   - `Tutorial_Test`: offered step `"Stock"`; "advances step by step" rewritten for Stock → Checkout → Order → Done incl. "Ordered during Stock returns false" and "Sold during Stock catches up to Order"; "order, stocking and a sale…" becomes: deliver an order first (step stays Stock), stock → Checkout, simulated sale → Order, `placeOrder` → Done; `resetTutorialForTest` expects `"Stock"`.
   - `OnboardingFunnel_Test` line 64: `steps[5].name == "Tutorial: Stock"`; lines 92-113: the tutorial step argument `"Order"` → `"Stock"` and the expected name `"Tutorial: Stock"`.
   - `SaveSlotService_Test` 748-749: `"Stock"`.
   - A test that fails only because a fresh persisted record now holds starter trees: after load set `state.bays = Receiving.newBays()`. A CustomerNpcService test that fails only because the hold applies: set the test save's `sales = 1` before the visit. No other test edits.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| Onboarding_Test | grantStarter fills one bay once | fresh `new` state: true; bay 1 DouglasFir Medium 3; flags true/true; second call `false,"AlreadyGranted"`, bay unchanged; cash and spent unchanged |
| Onboarding_Test | grantStarter refuses a full lot | all bays busy → `NoFreeBay`; storage full → `StorageFull`; nothing changed |
| Onboarding_Test | a fresh persisted record gets the trees, a reload does not | PersistenceService with the existing mock store: first `load` → storedTotal 3, starterGranted; release, second `load` → storedTotal 3; `requireExisting` load of a missing key grants nothing (SaveNotFound) |
| Onboarding_Test | migrates 24 to 25 | schema-24 fixture on Done: flags true/false, bays untouched; fixture on old "Order" with empty bays: step "Stock", storedTotal 3, flags true/true; fixture on "Order" with all bays busy: step "Order", nothing granted; "Stock"/"Checkout" fixtures keep their step; all validate |
| Onboarding_Test | the first delivery is instant, later ones 30 s | after grant: `deliverySecondsFor(state,false) == 0`; placeCart at t=100 → dueAt 100, flag false; next cart → dueAt t+30; a refused cart (InsufficientFunds) keeps the flag |
| Onboarding_Test | old saves wait 30 s | migrated Done save: first cart dueAt t+30 |
| Onboarding_Test | holdsFirstCustomer | true with bay trees, sales 0, no display; false after one unreserved placement, with sales 1, or with empty bays |
| Onboarding_Test | the first customer waits, then buys | CustomerNpcService with the existing fakes plus `npcHoldsForStock` returning a toggled flag: visit enters `WaitingForStock` after WalkingIn; no second arrival while held; flag off → Browsing next tick; `waitedSeconds` > 0 and no over-long give-up |
| Onboarding_Test | the wait times out | held for 241 s → Browsing (then its normal exit) |
| Tutorial_Test | (rewritten cases, step 7) | new order, early order ignored |

## Playtest (Studio, via playtester)
Tutorial and runner flow change: run `runPlaytest {mode="full"}` (not smoke). First compare the Studio Source sizes of every changed script with disk (instance `230fae60-3e4c-464e-9e11-822d761af053`); act only through `execute_luau` hooks, never mouse or keyboard.
1. Step 54 `TUTORIAL_FLOW` (rewritten): `tutorialSet "Stock"`; `orderTrees` + `advance(DELIVERY_WAIT)` + `awaitDelivery` → step still "Stock"; `placeOne` → "Checkout"; `npcVisit(8)`, serve the counter → "Order"; `orderTrees(R.userId, 1)` → "Done", attribute "Done"; rejoin and skip checks as today, with `setStep("Stock")` before the second rejoin. 
2. Step 55 `TUTORIAL_FRESH`: first new save → step "Stock", snapshot `storedTotal == 3`, `onboarding.starterGranted == true`; the second new save → "Done" and `storedTotal == 3`; `playSave(first)` again → `storedTotal == 3` (no second grant).
3. Step 80 `FUNNEL_FLOW` (rewritten on SAVE_T only): play → 5 entries; `placeOne(R.userId, 1)` → 6; `playSave(saveA)` adds nothing, `playSave(saveId)` back adds nothing; `npcVisit(8)`, serve → 8; `orderTrees(R.userId, 1)` → 9 and FirstSession 1; names checked against `OnboardingFunnel.Steps`.
4. New step 85 `ONB3_FIRST_CUSTOMER`, deps `{ "03" }`, `withNpcCleanup`: remember `customersPaused`, `pauseCustomers false`; fresh SAVE_T with `tutorialOffer false`, play it → within 30 s one visit on `R.plotId` in `WaitingForStock`; after 15 s more still exactly one visit on the plot; `placeOne(R.userId, 1)` → within 5 s that visit has left `WaitingForStock`; within `120 + BrowseMaxSeconds` it is `CheckingOut`; serve → step "Order"; `orderTrees(R.userId, 1)` → pending entry `dueAt == createdAt`, step "Done", `awaitDelivery` without `advance`; `rejoin` → `storedTotal` unchanged, `starterGranted` true; restore the pause state, `playSave(saveA)`, delete SAVE_T.
5. BLOCKED: screenshots/layout (viewport 1x1, PC-22); phone tutorial time is owner-only (PC-12). Optional: `StudioUiHook "probe"` after step 85's play shows `LayoutTile` `HasTrees == true`.

## Acceptance
- Checks: `lune run tools/check.luau` CHECK PASS; expected tests `1002/1002` (993 + 9 new; rewritten cases keep their count). If the count differs, report the real number and why.
- (a) Every fresh save record gets 3 Medium Douglas Firs in one bay, once, on the server; rejoin and teammates get nothing more.
- (b) Tutorial order Stock → Checkout → Order → Done in `Tutorial.lua`, the services and the client; saves on the old "Order" step move to "Stock" with the starter trees through schema 25.
- (c) A new save's first supplier order has `dueAt == createdAt`; later orders 30 s; one customer waits at the lot until a tree is displayed (or 240 s), and no second one arrives meanwhile.
- (d) Headless tests above PASS; Studio full run PASS incl. steps 54, 55, 80, 85.

## Out of scope
Ground trail and big first sale (CM2-ONB3B); netting hint (CM2-NET1, which now takes schema 26); ad gift (CM2-ONB6); new strings or HUD changes; phone timing (owner, PC-12).

## Amendment 1 (2026-12-02, Studio full run FAIL on step 85)
Causes (796745a):
- **85, no waiting customer (product bug):** `CompanyStateService:npcArrive` returns `NoStock` without an unreserved placement, which is exactly the hold state, so a new save never gets a car. The headless test used a fake `npcArrive`.
- **03 "no free receiving bay" (runner):** step 54 runs on SAVE_A and now ends with an order that is never placed, so each full run leaves 1 tree in a new SAVE_A bay (4 bays). The starter grant is not involved (SAVE_A is not fresh).
- **07 `UnexpectedField`, 13 nil `expiresAt` (runner, not product):** `only` adds the smoke steps; 07 needs 06 and 13 needs 12, both unselected, so `needMet` counts them as met and they run after 03 failed: `orderBays[userId]` is nil (no `bay` key, `hasExactKeys` fails) and `orderA` is 0 (`findOrder` nil). ONB3 changed neither the payload nor customer orders.

Fix steps:
| # | File | Change |
|---|---|---|
| F1 | `CompanyStateService.lua` `npcArrive` | `if not unreserved and not BusinessState.holdsFirstCustomer(state) then return false, "NoStock" end`; comment: CM2-ONB3, the held first customer arrives before a tree is displayed. |
| F2 | `Support/Fixtures.lua` | `drainShadowBays()` becomes `drainBays(userId: number): string` (body uses `userId`; callers pass `S.userId`). In `preflight`, before the bay check: if R's `baysUsed >= bayCount`, `rDrained = drainBays(R.userId)` (else `"none"`) and re-read `snapshot`; append `, R bays drained: <rDrained>` to both result strings. |
| F3 | `Steps/Core.lua` | 07, per user first: `check(type(orderBays[userId]) == "number", "no order bay from step 04")`. 13: `local row = findOrder(first, orderA)`; `check(row ~= nil, "customer order #" .. orderA .. " from step 08 missing")`; use `row.expiresAt`. |
| F4 | `Steps/Onboarding.lua` step 85 | wait poll 30 → 45 s (pass 5 s + car 2.5 s + WalkingIn leg up to 20 s); message "within 45 s". |

Headless, `NpcTransactions_Test`, new "npcArrive admits the held first customer only": `setup(0)`, `BusinessState.grantStarter(state)`, `npcArrive(COMPANY, "visit:1")` truthy; `state.sales = 1`, `npcArrive(COMPANY, "visit:2")` → false, `"NoStock"`. Tests: real baseline + 1 (report it).

Re-test (playtester): compare changed Source sizes with disk; stop and start Play first. 1) `runPlaytest {mode="full"}`: all PASS incl. 54, 55, 80, 85 (03 may report a drain). 2) `runPlaytest {mode="smoke", only={"85"}}` twice: 03 and 85 PASS both times. Acceptance (d) needs this re-test.
