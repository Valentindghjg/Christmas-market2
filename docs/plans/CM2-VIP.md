# CM2-VIP — VIP guest: pay 5 Robux, he buys one tree at 10x

Written by `planner-high` (Opus 5.5); pipeline `cm2-task`. Everything is decided; anything missing: stop and report. Lands after CM2-TRAFFIC (shared files `WorldService`, `CustomerNpcService`, `CustomerNpcWorld`), CM2-VIPCARART and CM2-VIPLOOK.

## Goal
After the tutorial, then every 10 minutes, a rich VIP guest drives up in a sports car and waits at the lot entrance. The player can pay 5 Robux (developer product "VIP Guest"); the VIP then shops and pays 10x for one tree. Unpaid, he leaves after 90 s and nothing happens.

## Source of truth
DECISION_LOG 2026-12-03 "VIP guest and bus" (owner ~22:30, approves the 5-Robux product; the owner creates it, PC-39). Receipt pipeline: `MonetizationService` header and `_process` (CM2-46a), `CompanyPurchases.grantPurchase`. Sale: `CustomerSimulationService.completeVisit` (storm pattern). Not the game pass `PassVip` (Evergreen VIP, +15 % tolerance): unrelated, unchanged.

## Implementer tier
Tier: L. Reason: a paid developer product (receipt grant into the save), money on the sale, a new saved field.

## Skill checks
- monetization: value only from the receipt grant (`processReceipt` → `grantPurchase`); `PromptProductPurchaseFinished` is never used; unknown, absent or unsaved stays `NotProcessedYet`; a replayed receipt grants nothing (receipt ID in the save).
- monetization: a receipt that arrives after the VIP left still gives the player a paid VIP (pending count in the save); no purchase is ever lost.
- security: the prompt is server-side (`ProximityPrompt.Triggered`), the server checks the player's active company owns the plot and a VIP waits; Shop rate limiter applies.
- npc-ai: every new wait has a timeout; a paid VIP's failed pick or walk-out keeps the pending count.
- luau-core: `--!strict` in new modules; pure logic headless-testable through injected deps.
- collaboration-mode: claim no Studio result not run; the product ID stays 0 in code until PC-39.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/GameConfig.lua` | Change | `GameConfig.VipGuest` |
| `src/shared/ShopConfig.lua` | Change | product `VipGuest`, `Grant.vipGuest` |
| `src/shared/Purchases.lua` | Change | `vipGuests` field, apply, pending, consume |
| `src/shared/OfferRotation.lua` | Change | skip category `VipGuest` |
| `src/shared/Localization.lua` | Change | keys below |
| `src/server/Services/CustomerSimulationService.lua` | Change | VIP 10x on the sale |
| `src/server/Services/CompanyStateService.lua`, `CompanyPurchases.lua` | Change | `npcDecide`/`npcSettle` args, `vipStatus` |
| `src/server/Services/VipGuestService.lua` | New | offer schedule, paid VIP |
| `src/server/Services/CustomerNpcService.lua` | Change | `vip` visits, state `VipWaiting` |
| `src/server/Services/CustomerNpcWorld.lua`, `WorldService.lua`, `VehicleWorld.lua` | Change | sports car, VIP look, prompt |
| `src/server/Services/MonetizationService.lua` | Change | `promptKey`, VIP guard |
| `src/server/main.server.lua`, `Services/StudioTestService.lua` | Change | wiring, test hooks |

## Data and config
- `GameConfig.VipGuest` (new, after `Traffic`; header: OWNER DECIDED 2026-12-03 (5 Robux, 10x, first at the start then every 10 min, sports car), timings PROVISIONAL): `Enabled = true, FirstDelaySeconds = 20, IntervalSeconds = 600, WaitSeconds = 90, PaidRetrySeconds = 30, PriceMultiplier = 10, PendingCap = 20, PromptDistance = 12, PaidQueuePatienceSeconds = 270, TickSeconds = 1`.
- `ShopConfig`: `Grant` type gains `vipGuest: number?`; append `product("VipGuest", "VipGuest", 5, true, false, { vipGuest = 1 })` (category `VipGuest` is not in `ShopConfig.Categories`, so no tab, section or Soon card shows it). `CREATED_IDS` gets no entry (id 0) until PC-39; then the line `VipGuest = <id>,` is the only change. id 0: `_prompt` already returns `ComingSoon`, and `VipGuestService` spawns no offers (`productReady` false).
- **Save** (no schema bump; precedent CM2-ONB4 `goalStep`): `state.purchases.vipGuests` optional integer, nil = 0, valid 0..`PendingCap`. Old builds keep the field (whole-table save). `Purchases.isValid`: nil or integer in range, else false. `Purchases.normalize`: clamp to 0..PendingCap.
- Pending rule: `Purchases.apply` with `grant.vipGuest` sets `vipGuests = min((vipGuests or 0) + 1, PendingCap)`; `Applied` gains `vipGuest: number` (0/1). `Purchases.vipPending(state): number`; `Purchases.consumeVip(state): boolean` (pending >= 1: decrement, true; else false).

## Steps
1. **Config and shared** as above. `OfferRotation.candidates` skips `product.category == "VipGuest"`.
2. **CustomerSimulationService.completeVisit** gains 9th param `vip: boolean?`. If `vip == true and Purchases.consumeVip(state)`: `storm = 1` (VIP ignores the storm), `vipBonus = sale.salePrice * (PriceMultiplier - 1)`, add to `cash` and `revenue`, `SalesStats.noteRevenue`, `BusinessState.record(state, "VipBonus", vipBonus)`, `sale.vipBonus = vipBonus`, `sale.vip = true`; the cash-multiplier bonus uses `salePrice * PriceMultiplier` in place of `salePrice * storm`. `vip` true but nothing pending: a normal sale. Quest progress and the order's `salePrice` stay the base price.
3. **CompanyStateService**: `npcDecide(companyId, visitId, customerNumber, roll?, guaranteed?)`: option `guaranteed = Tutorial.guaranteesSale(state) or guaranteed == true`. `npcSettle(companyId, visitId, placementId, onSold, queueSeconds?, vip?)` passes `vip` to `completeVisit`. **CompanyPurchases** adds `vipStatus(companyId): {pending: number, tutorialDone: boolean}?` (nil without a healthy session; `tutorialDone` = `state.tutorial.step == "Done"`).
4. **CustomerNpcService**:
   - `_arrive(companyId, plotId, forcedNumber?, roll?, sightseer?, vip?)`: `visit.vip = vip` ("Offer" | "Paid" | nil) set before `_enter("Arriving")`; for "Paid" `visit.queuePatience = PaidQueuePatienceSeconds`.
   - `ENTRY.Arriving` / `ENTRY.WalkingIn`: `spawnCar(plotId, id, space, seq, visit.vip ~= nil)`, `spawnAvatar(plotId, id, seq, door, visit.vip ~= nil)`.
   - Fsm `VipWaiting = { timeout = GameConfig.VipGuest.WaitSeconds, onTimeout = "WalkingOut" }`; add to `GIVE_UP_STATES`. `ENTRY.Browsing`: first line after the sightseer branch: `if visit.vip == "Offer" then self:_enter(visit, "VipWaiting") return end`. `ENTRY.VipWaiting`: `_call("showVipPrompt", visit.plotId, visit.id, true)`. `_enter`: leaving `VipWaiting` calls `showVipPrompt(plotId, id, false)` (the CheckingOut pattern). `STEP.VipWaiting`: `vip == "Paid"`: `waitedSeconds += now - enteredAt`, `_enter("Browsing")`; else `timedOut`: same add, `_walkOut`.
   - `_decide` passes `guaranteed = visit.vip == "Paid"`; `_settle` passes `vip = visit.vip == "Paid"`.
   - Public: `spawnVip(companyId, plotId, paid: boolean): (boolean, string)` (`_hasRoom` false → `false, "NoRoom"`; else `_arrive(..., nil, nil, nil, if paid then "Paid" else "Offer")`); `payVip(visitId): boolean` (visit exists, `vip == "Offer"`, state not in WalkingOut/Departing → "Paid", true); `vipVisit(visitId): {state, vip, sold}?`. `snapshot` rows gain `vip`.
5. **VipGuestService.lua** (`--!strict`). `new(deps)`: `companies` (`liveCompanyIds`, `vipStatus`), `npc` (`spawnVip`, `payVip`, `vipVisit`), `plotOf(companyId)`, `clock()`, `productReady(): boolean`, `notify(companyId, key)`. Runtime per company `{active: {visitId, kind: "Offer"|"Paid"}?, nextOfferAt: number?, retryAt: number}`; forgotten when not live.
   - `tick()` per live company, sorted by id; nothing when `not Enabled`:
     1. `active` whose `vipVisit` is nil or (Paid and `sold`) → cleared (Offer cleared → offer slot done).
     2. `pending >= 1`: active Offer → `payVip` (true: kind Paid; false: clear it). No active and `now >= retryAt` → `spawnVip(..., true)`; success: active Paid; always `retryAt = now + PaidRetrySeconds`.
     3. Else, `productReady()` and `tutorialDone`: `nextOfferAt` nil → `now + FirstDelaySeconds`; no active and `now >= nextOfferAt` → `spawnVip(..., false)`; success: active Offer, `notify(companyId, "vipArrived")`, `nextOfferAt = now + IntervalSeconds`; failure: `nextOfferAt = now + PaidRetrySeconds`.
   - `promptable(companyId): boolean` = active Offer, its visit in `VipWaiting`, pending 0. `wake(companyId)` runs step 2 for it at once.
   - "First at the start" = 20 s after the tutorial is Done in this session (or 20 s after a Done save loads); then 600 s after each offer spawn; only while the save is loaded (no offline catch-up).
6. **Sports car and look**: `VehicleWorld.sportsCar(parent, name, pose, ctx)` (art path `Vehicles/VipSportsCar` from CM2-VIPCARART; primitive fallback = `primitiveCar` in red, `[ART]` log as for cars; `rig` as for cars when TRAFFIC added it). `WorldService.spawnVisitCar(plotId, seq, space, vip?)` builds it when `vip`; everything else (traffic or the 2-s drive, roof tree, `adoptCar`) unchanged. `CustomerNpcWorld.spawnCar(..., vip?)` passes it; `spawnAvatar(..., vip?)` uses `NpcLook.vip()` (CM2-VIPLOOK) and sets attribute `VipGuest = true`.
7. **Prompt** `CustomerNpcWorld:showVipPrompt(plotId, visitId, on)`: on: on the avatar's `HumanoidRootPart` a `ProximityPrompt` "VipPrompt" (`ActionText` key `vipPromptAction`, `ObjectText` format `vipPromptObject` with the product price, `HoldDuration 0`, `MaxActivationDistance = PromptDistance`, `RequiresLineOfSight = false`) and a `BillboardGui` "VipBadge" (key `vipBadge`, `AlwaysOnTop`, offset 3.5 above the head, the speech-bubble style). `Triggered(player)` → `deps.onVipPrompt(player, plotId)`. off or avatar gone: destroy both.
8. **MonetizationService**: `promptKey(userId, productKey): response` = the limiter (`RateLimited`) then `_prompt`. In `_prompt` for `product.grant.vipGuest`: after the `NoActiveSave` check, `deps.vipPromptable(companyId)` (missing dep or false) → `{ok = false, errorCode = "VipGone"}`.
9. **main.server**: build `VipGuestService` (`productReady = function() local p = ShopConfig.byKey("VipGuest"); return p ~= nil and p.id > 0 end`; `notify` = `tell` to every player on the save); `task.spawn` loop every `TickSeconds`, pcall-wrapped (warn once per error text). `onVipPrompt(player, plotId)`: the player's plot (`plotOf(activeCompanyId)`) must equal `plotId`, else ignore; `promptKey(userId, "VipGuest")`; `VipGone` → `tell(player, "vipGone")`. `vipPromptable` dep = `vip:promptable`. `onApplied`: `grant.vipGuest` → `vip:wake(companyId)` and `tell(player, "vipThanks")` instead of `shopThanks`.
10. **StudioTestService**: `vipSpawn({paid: boolean})` → `spawnVip` on the hook player's company (`{visitId}`); `vipGrant({purchaseId})` → `processReceiptByKey("VipGuest", {PlayerId, PurchaseId, CurrencySpent = 5}, {present = true})`; `vipState()` → `{pending, active, promptable}`; `vipTick()` → `tick()`.
11. **Docs**: TECHNICAL_ARCHITECTURE §2 bullet "VIP guest (CM2-VIP)"; MODEL_INTEGRATION line for `sportsCar`; TEST_PLAN step 102; PROGRESS entry; DECISION_LOG entry "CM2-VIP rulings" (no schema bump, storm ignored, cash x2 applies on the 10x).

## Localization (English)
`shopNameVipGuest` "VIP Guest", `shopDescVipGuest` "A rich guest buys one tree at 10x price.", `vipArrived` "A VIP guest has arrived! He waits at your lot entrance.", `vipPromptAction` "Let him shop", `vipPromptObject` "VIP guest · %d Robux", `vipBadge` "VIP guest · pays 10x for a tree", `vipThanks` "The VIP guest is shopping. He pays 10x for his tree!", `vipGone` "The VIP guest has already left.".

## Tests (headless, + 11)
| File | Test | Asserts |
|---|---|---|
| `Purchases_Test` | a VIP grant adds one pending VIP | apply → `vipPending` 1; replay blocked by `hasReceipt`; cap 20 |
| `Purchases_Test` | vipGuests validates and loads without it | nil valid; -1, 21, 1.5 invalid; normalize clamps |
| `Purchases_Test` | consumeVip uses one pending | 1 → true, 0; 0 → false |
| `CustomerSimulationService_Test` | a paid VIP pays 10x once | salePrice P: cash +10P, `VipBonus` 9P, pending 1 → 0; second VIP sale: +P |
| `CustomerSimulationService_Test` | the VIP ignores the storm, cash x2 applies | storm 3, multiplier 2: cash +20P |
| `MonetizationService_Test` | the VIP prompt needs a waiting VIP | `vipPromptable` false → `VipGone`; true → prompt; id 0 → `ComingSoon` |
| `MonetizationService_Test` | a VIP receipt grants once into the save | two calls same PurchaseId → one pending, both `PurchaseGranted` |
| `VipGuestService_Test` | the first offer comes 20 s after the tutorial, then every 600 s | fake clock; no offer while not Done or `productReady` false |
| `VipGuestService_Test` | paying turns the waiting VIP into a paid one | pending 1 + active Offer → `payVip` once |
| `VipGuestService_Test` | a late receipt still brings a paid VIP | pending 1, no active → `spawnVip(paid)` at once, retried every 30 s |
| `CustomerNpcService_Test` | an unpaid VIP waits 90 s, then walks out | `VipWaiting` at Browsing; WalkingOut at 90 s; paid at 30 s → Browsing |
`ShopView_Test` / `OfferRotation_Test` (extend existing): `VipGuest` in no tab, section or candidate list.

## Playtest (Studio, via playtester)
New step **"102" `VIP_GUEST`** (`Steps/Shop.lua`, needs "03", `withNpcCleanup`, customers paused as in step 78, Traffic `direct`): (a) `vipSpawn {paid=false}`: avatar with `VipGuest`, `VipPrompt` present within 30 s; (b) `vipGrant {purchaseId="studio-vip-1"}` → `PurchaseGranted`, pending 1, the same visit leaves `VipWaiting`, buys; cash delta = 10 x its `salePrice` (+- 0), pending 0; (c) repeat `vipGrant` same ID: pending 0, cash unchanged; (d) `vipSpawn {paid=false}`, wait 92 s: walked out, cash unchanged, pending 0. Then smoke + steps 37, 73, 78, 101, 102 PASS; screenshot of the VIP at the entrance with the prompt and the sports car parked (world screenshots BLOCKED as before: say so).

## Acceptance
- `stylua --check src tests`, `selene src tests`, `lune run tests/headless/run.luau` (count + 11 and the two extended, all passing), `rojo build`.
- With the product ID 0 no offer spawns and nothing is prompted; with `Enabled = false` the service does nothing (paid pending too) and every customer path is unchanged.
- Money from a VIP only through `completeVisit` with a pending count that only a granted receipt creates.

## Freeze
Green = headless, step 102 and the code on `main` by **Sat 2026-12-05 12:00 CET**; else the planner sets `GameConfig.VipGuest.Enabled = false` (one line) and the rest ships after the ad. Live also needs PC-39 (the ID) and the two art tasks; without the ID it ships hidden.

## Out of scope
Several VIPs at once, a VIP leaderboard, any random reward, VIP during the tutorial, offline VIPs, a client card or HUD timer.

## Amendment 1 (2026-12-04, implementer stop)
1. **Texts.** `vipArrived`, `vipThanks` and `vipGone` reach the player through `tell` (a toast, like `shopThanks`), so they keep the toast cap of 5 words: add the three keys to `TOAST_KEYS` in `Localization_Test` (a tighter class, no exemption). Replacement texts below; all other keys keep the 8-word cap.

| Key | en | de |
|---|---|---|
| `shopNameVipGuest` | VIP Guest | VIP Guest (Creator Hub text, English in both tables like `shopNamePassVip`) |
| `shopDescVipGuest` | A rich guest buys one tree at 10x price. | same English text (as `shopDescPassVip`) |
| `vipArrived` | A VIP guest is here! | Ein VIP-Gast ist da! |
| `vipPromptAction` | Let him shop | Einkaufen lassen |
| `vipPromptObject` | VIP guest · %d Robux | VIP-Gast · %d Robux |
| `vipBadge` | VIP guest · pays 10x for a tree | VIP-Gast · zahlt 10x für einen Baum |
| `vipThanks` | The VIP guest pays 10x! | Der VIP-Gast zahlt 10x! |
| `vipGone` | The VIP guest has left. | Der VIP-Gast ist schon weg. |

The "Localization (English)" section above is superseded by this table.
2. **Step 11.** The implementer writes TECHNICAL_ARCHITECTURE, MODEL_INTEGRATION, TEST_PLAN and DECISION_LOG; the `reviewer` writes the PROGRESS entry (implementer rule 6).
3. **Studio step** number **102** confirmed.
4. **Implementer decisions**, all confirmed: (1) `vip` as `_arrive`'s 7th parameter; (2) `CustomerNpcWorld.new(deps?)` with `onVipPrompt`, forward-declared in `main`; (3) helper `WorldService.vipBadge`; (4) `sportsCar` sets VehicleKind "Car", keeps the art paint, fallback red (198, 32, 38), art path a local constant in VehicleWorld; (5) `VipGuestService:stateForTest`, `wake` runs only step 2; (6) hooks take `arg.userId`, the tick uses `os.clock`; (7) German table as in point 1.
5. **Extra changes**, all confirmed as required follow-ons: `tests/headless/run.luau` registration; `ShopConfig_Test` count 27→28 with VipGuest in ORDER/PRICES; counts in `MonetizationService_Test` (28), `CustomerNpcService_Test` (Fsm 23), `ShopView_Test` (28).

## Amendment 2 (2026-12-04, reviewer pre-review)
Ruling (b): step 102 is a **runner step** (repeatable evidence in the morning run; a manual procedure gives none before the freeze).
1. **Files** gain `tests/studio/Playtest/Steps/Shop.lua` (Change): `addStep("102", "VIP_GUEST", { "03" }, ctx.withNpcCleanup(...))` after step 53; the module list already loads Shop. `docs/TEST_PLAN.md`: full mode count +1.
2. **Hook gap.** A hook-spawned VIP is not `VipGuestService`'s `active`, so a grant would spawn a second paid VIP instead of paying the waiting one. Add `VipGuestService:adoptForTest(companyId, visitId, kind: "Offer"|"Paid")` (sets `runtime.active`); `vipSpawn` calls it on success. The product id stays 0, so the live loop spawns no offers during the step.
3. **Checks** (R, storm calm from preflight, traffic `direct`, customers paused as in step 101; `pauseCustomers true` again at the end, also on failure):
   - (0) Tutorial Skip unless Done; one displayed Medium Douglas Fir before each sale (step 86 pattern); one normal `visit` sale gives P = cash delta / salePrice.
   - (a) `vipSpawn {paid = false}` → visitId; within 30 s a `Customer_` with `NpcVisitId` = visitId, `VipGuest == true`, a `VipPrompt` under its `HumanoidRootPart` and a `VipBadge`; its `VisitCar_` has `VehicleKind == "Car"`, `VehicleArtMode` reported in the detail (Art or Primitive both pass); `vipState`: promptable true, pending 0.
   - (b) `vipGrant {purchaseId = "studio-vip-<runId>"}` → decision `PurchaseGranted`; within 5 s `vipState` pending 0 or 1 and active is the same visitId with kind Paid; within 90 s that visit's `customerOrders` row is sold; cash delta = 10 x salePrice x P (exact); pending 0; no second `Customer_` with `VipGuest` appeared.
   - (c) the same `vipGrant` again: `PurchaseGranted`, pending 0, cash unchanged after 5 s, no new `VipGuest` avatar.
   - (d) `vipSpawn {paid = false}`, wait 92 s: the visit is gone or WalkingOut/Departing, never sold, cash unchanged, pending 0.
   - Detail: `x<P> vip=<delta> art=<mode> walk=<s>`. Screenshot only if the world capture works, else BLOCKED as before.

## Amendment 3 (2026-12-04, implementer decisions)
1. **Confirmed:** (d) waits for `VipWaiting` (max 30 s), then 92 s; (b) `ctx.serveCounter()` serves the paid VIP at `CheckingOut`, sold = snapshot `sold == true` plus its order row; walk = spawn to prompt+badge; purchase ID `studio-vip-<server clock>`; step 53 counts 28 / ComingSoon 16 (VipGuest has ID 0).
2. **Cleanup hook `vipReset {userId}`** (StudioTestService, beside `vipState`): `BadArgument` / `NoActiveSave` as `vipState`; calls `context.companies:clearVipForTest(companyId)` then `vip:resetForTest(companyId)`; returns `success({ pending = 0 })`.
   - `CompanyStateService:clearVipForTest(companyId): boolean` in `CompanyPurchases.lua` next to `vipStatus`: healthy session only, inside `_withSession` sets `state.purchases.vipGuests = 0` (dirty, no immediate save); false without a session. Comment: Studio test instrument only.
   - `VipGuestService:resetForTest(companyId)`: `self._runtime[companyId] = nil` (drops active, nextOfferAt, retryAt).
3. **Step 102 order:** call `vipReset` once at the start (after preflight checks) and once at the end inside the step's own `pcall`, so it also runs on failure, before `withNpcCleanup`'s npc reset despawns any VIP avatar; then `pauseCustomers true`; rethrow the step error after both. A failed `vipReset` fails the step (detail `vipReset <code>`).
