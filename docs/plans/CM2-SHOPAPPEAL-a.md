# CM2-SHOPAPPEAL-a — Robux offers at the right moment, offer budget, analytics

Planner: `planner-high`. Pipeline `cm2-task`. All decided; if something is missing, stop and report.

## Goal
Offers pop up at the moment of need, at most one per 4 min across all sources; the rotation only fills gaps. The server decides moments, budget and eligibility; "Not now" mutes a trigger per session; "Get cash" follows every "Not enough cash".

## Source of truth
`docs/design/2026-12-05_SHOPAPPEAL.md` §2, §3A, §4a; PRODUCT_SPEC top bullet "Robux offers at the right moment" (OWNER DECIDED); DECISION_LOG 2026-12-05 CM2-SHOPAPPEAL, rulings R1-R6 (PROVISIONAL); `docs/plans/CM2-OFFERPOP.md`.

## Implementer tier
Tier: L. Reason: new Shop actions (validation, rate limit), eligibility refactor in the purchase prompt path, purchase hooks.

## Merge position and conflicts
Built on `main` cddb98c; merges after CM2-SAVETOLERANT (with G9d-b schema 31, 32/33b schema 32). No schema change. Merge `main` in first; likely conflicts: `main.server.lua` (G9d-b stations: `queueLength` sums every station queue of the plot via the API G9d-b leaves), `CompanyStateService.lua`, `StudioTestService.lua`, `Protocol.lua`, `UiTheme.lua`, `Localization.lua`, their tests, `RunPlaytest.lua`. Runner step **110** (104 G9d-b, 105 32/33b, 106 SAVETOLERANT, 107 REBIRTH, 108 SEASON2-c, 109 SEASON_FLIP).

## Skill checks
- networking/security: OfferAsk/OfferAnswer fields validated (exact keys, fixed sets); own rate limiter; the client never names a product; server triggers need a server-noted moment.
- monetization: no grant or receipt change; eligibility = the exact `_prompt` checks (ComingSoon, Owned, BoostFull, DecorFull, VipGone, NoActiveSave); prompt still only via `Shop.Prompt`.
- gui: phone first; new buttons ≥ 44 px; popup and Get cash box clear of rail, sign, toast row, mini cards; create once, toggle Visible.
- localization: new text only as keys en + de within KID3 limits (≤ 5 words for the trigger line).
- no purchase confirmed in Studio; analytics in pcall; triggers read game state, never spend; no countdown or pressure words.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/OfferBudget.lua` | New | pure session, allow, pick |
| `src/shared/ShopConfig.lua`, `OfferRotation.lua`, `Protocol.lua` | Change | `Offer` fields; gate `Mode`; offer actions |
| `src/server/Services/OfferService.lua` | New | moments, budget, ask/answer, analytics |
| `src/server/Services/MonetizationService.lua` | Change | `_eligible` extracted, `offerable`, handle guard |
| `CompanyStateService.lua`, `StaffNpcService.lua` | Change | `cashOf`, `tiredCount` |
| `src/server/main.server.lua` | Change | wiring, `OfferMoment` RemoteEvent, hooks |
| `src/server/Services/StudioTestService.lua` | Change | `offerSession`, `offerReset` |
| `UiKit.lua`, `ShopPanel.client.lua`, `LotManagerTabs/SupplierTab.lua` | Change | signals; open on tab; `OrderList` |
| `src/client/OfferPopup.client.lua` | Change | moments, ask, Not now, Get cash, art |
| `src/shared/UiTheme.lua`, `src/shared/Localization.lua` | Change | layout boxes, keys |
| tests below, `Playtest/Steps/Offers.lua` (New), `RunPlaytest.lua` | | step 110 |

## Data and config
`ShopConfig.Offer = { intervalSeconds = 300, showSeconds = 20, budgetSeconds = 240, rotationSeconds = 300, afterPurchaseSeconds = 60, pendingSeconds = 30, busyQueue = 6, pollSeconds = 10, getCashSeconds = 6, triggers = { "Shortfall", "Busy", "Tired", "Starter", "OrderList", "Rotation" } }` (240 OWNER DECIDED; 60 and the rest design/PROVISIONAL). Server triggers: Shortfall, Busy, Tired, Starter. Once-per-session triggers: Starter, OrderList. No save field, no schema bump.

## Steps
1. **`OfferBudget.lua`** (`--!strict`, requires `ShopConfig`):
   - `export type Session = { lastShownAt: number?, lastPurchaseAt: number?, muted: {[string]: boolean}, pending: {[string]: number}, once: {[string]: boolean}, rotationKey: string? }`; `OfferBudget.new(): Session`.
   - `isServerTrigger(t)`, `isTrigger(t)` (from `Offer.triggers`).
   - `OfferBudget.allow(s, trigger, now, cfg): string?` → first failing of: `"OfferMuted"` (muted), `"OfferOnce"` (once), `"OfferNoMoment"` (server trigger and no `pending[trigger]` or `now - pending > pendingSeconds`), `"OfferAfterPurchase"` (`now - lastPurchaseAt < afterPurchaseSeconds`), `"OfferBudget"` (`now - lastShownAt < (trigger == "Rotation" and rotationSeconds or budgetSeconds)`); else nil.
   - `OfferBudget.note(s, trigger, now, cfg): boolean` → false if `allow` gives anything but `"OfferNoMoment"` or a pending younger than `pendingSeconds` exists; else `pending[trigger] = now`, true.
   - `OfferBudget.markShown(s, trigger, key, now)`: `lastShownAt = now`, `pending[trigger] = nil`, `once[trigger] = true` for Starter/OrderList, `rotationKey = key` for Rotation. `OfferBudget.mute(s, trigger)`. `OfferBudget.notePurchase(s, now)`.
   - `OfferBudget.pick(trigger, products, offerable: (string) -> boolean, cash: number, rotationKey: string?): string?`: only offerable keys. Shortfall = first Cash product (config order) with `grant.cash >= cash`, else the last (R1); Busy `BoostCashX2`; Tired `BoostRested`; Starter `StarterPack`; OrderList = first with a string `grant.species` (R3); Rotation = `OfferRotation.nextKey` over non-VipGuest keys after `rotationKey`.
2. **`MonetizationService.lua`**: move the `_prompt` checks before `self._prompts += 1` into `:_eligible(userId, product): string?` (same codes, same order); `_prompt` calls it; behaviour unchanged. New `MonetizationService:offerable(userId, key): boolean` = product exists, `category ~= "VipGuest"`, `_eligible` nil. `handle`: an action other than Catalog/Prompt → `UnknownAction`.
3. **`Protocol.lua`**: `ShopActions.OfferAsk = "Shop.OfferAsk"`, `ShopActions.OfferAnswer = "Shop.OfferAnswer"`. `validateShopRequest`: OfferAsk exact keys `{trigger}`, OfferAnswer exact `{trigger, answer}`; trigger not in `ShopConfig.Offer.triggers` → `"InvalidTrigger"`; answer not `"Tapped"`/`"NotNow"` → `"InvalidAnswer"`.
4. **`CompanyStateService:cashOf(companyId): number?`** (session state cash, nil without healthy session; next to `boostSeconds`). **`StaffNpcService:tiredCount(companyId): number`** (non-loadTest records of the company with `Staff.isTired(energy)`).
5. **`OfferService.lua`** (headless; `OfferService.new(deps)`; deps: `clock`, `monetization` (`offerable`), `activeCompanyId(userId)`, `cashOf(companyId)`, `playersOn(companyId)`, `liveCompanyIds()`, `queueLength(companyId)`, `tiredCount(companyId)`, `push(userId, trigger)`, `log(userId, eventName, trigger, productKey)`; dep calls in pcall). Limiter `Protocol.newRateLimiter(6, 10)`.
   - `:moment(userId, trigger)`: session (created on demand); `OfferBudget.note` true → `push`.
   - `:momentForCompany(companyId, trigger)`: `moment` for each of `playersOn`.
   - `:tick()`: for each `liveCompanyIds`: `queueLength >= busyQueue` → Busy; `tiredCount > 0` → Tired.
   - `:notePurchase(userId)`; `:forgetUser(userId)`.
   - `:handle(userId, request)`: `validateShopRequest`, limiter (`RateLimited`), action must be OfferAsk/OfferAnswer (`UnknownAction`). OfferAsk: no active company → `NoActiveSave`; `allow` reason → `{ok=false, errorCode=reason}`; `key = pick(trigger, ShopConfig.Products, offerable bound to userId, cashOf or 0, rotationKey)`; nil → clear `pending[trigger]`, `OfferNone`; else `markShown`, `log(userId, "OfferShown", trigger, key)`, return `{ ok = true, data = { trigger = trigger, productKey = key } }`. OfferAnswer: Tapped → `log("OfferTapped")`; NotNow → `mute`, `log("OfferMuted")`; `{ok = true}`.
   - Clock = main's `businessClock` (Studio `advanceClock` skips the budget).
6. **`main.server.lua`**: RemoteEvent `Remotes.OfferMoment` (created like `Notify`, empty `OnServerEvent`); `offers = OfferService.new{...}` with `push = FireClient(player, { trigger = trigger })`, `log` = AnalyticsService `LogCustomEvent(player, name, 1, { CustomField01 = trigger, CustomField02 = productKey })` (keys `Enum.AnalyticsCustomFieldKeys.CustomField0N.Name`) in pcall, `queueLength = #npc:queue(plotOf(companyId))` (0 without plot). Hooks: `handleBusinessAction`: before `if not response.ok then return response end`, `errorCode == "InsufficientFunds"` on SupplierPlaceOrder, EmployeeHire, ProgressionBuy{LotExpansion, Parking, HQ, ElectricNetter}, DecorBuy or EventBuy → `offers:moment(player.UserId, "Shortfall")`. Tutorial changed handler: `value == "Done"` → `offers:moment(userId, "Starter")` (live transition only, R5). `onApplied` and the pass-finished handler (`purchased == true`) → `offers:notePurchase(userId)`. `shopAction.OnServerInvoke`: OfferAsk/OfferAnswer → `offers:handle`, else `monetization:handle`. A `task.spawn` loop every `pollSeconds` → `offers:tick()`. PlayerRemoving → `offers:forgetUser`.
7. **`StudioTestService`**: `offerSession {userId}` → session copy (or `{}`); `offerReset {userId}` → fresh session; `offers` in the install context.
8. **Client `UiKit.lua`**: in `UiKit.request`, a response with `errorCode == "InsufficientFunds"` calls each `shortfallListeners` entry (`UiKit.onShortfall(fn): () -> ()`). `UiKit.requestShop(category: string?)` / `UiKit.onShopRequested(fn)`; ShopPanel: `if panel.Visible then jumpTo(category, false) else open(category)`. `UiKit.noteOfferMoment(trigger)` / `UiKit.onOfferMoment(fn)`. SupplierTab: when the buy view renders while the tab opens, `UiKit.noteOfferMoment("OrderList")` once per client session.
9. **`OfferRotation.gate`**: `GateState.modeBar: boolean`; reason `"Mode"` after `"Computer"`. Client: true when a `Visible` GuiObject in an `Enabled` ScreenGui under PlayerGui has attribute `GamepadBar == true` (layout, decor place, stocking, break area bars).
10. **`OfferPopup.client.lua`**:
   - `pending = { trigger, untilAt }?` from `OfferMoment.OnClientEvent` and `UiKit.onOfferMoment`, newest wins, `untilAt = os.clock() + pendingSeconds`; the 0.5 s loop drops it when expired, else on gate `"Show"`, layout non-nil, popup hidden → `runSlot(trigger)`, pending = nil.
   - The rotation timer (unchanged) calls `runSlot("Rotation")`.
   - `runSlot(trigger)`: gate as today; `Shop.OfferAsk {trigger}`; not ok → `OfferState = errorCode`; ok → catalog fetch and show as today with `data.productKey`. Gui attribute `OfferTrigger = trigger`.
   - Top line (`From`): Rotation `offerFrom`; Shortfall `offerWhyShortfall`; Busy `offerWhyBusy`; Tired `offerWhyTired`; Starter `offerWhyStarter`; OrderList `localizedFormat("offerWhySpecial", formatMoney(GameConfig.Pricing.TypicalMediumOverride[grant.species]))`.
   - New button `NotNow` (`offerNotNow`, secondary): `Shop.OfferAnswer {trigger, "NotNow"}`, then hide. Buy: `Shop.OfferAnswer {trigger, "Tapped"}` then `Shop.Prompt` as today; a Prompt error shows in the `From` line (no longer the price line). Close (X): hide only.
   - Picture: `UiSkins.content("art_product_" .. key)` (Shortfall: `art_offer_cash`) in an ImageLabel over the badge box; nil → today's `iconBadge`.
   - Get cash: TextButton `OfferUI/GetCash` (`offerGetCash`, Primary, icon `art_offer_cash` else `cash`), shown `getCashSeconds` after `UiKit.onShortfall` (restart on repeat), hidden while the popup shows; tap → `UiKit.requestShop("Cash")`, hide. Not budgeted.
11. **`UiTheme`**: `offerPopupLayout` adds `notNow`: bottom row `notNow (0, ch-44, nw, 44)`, `price (nw+8, ch-44, cw-buyWidth-nw-16, 44)`, buy unchanged; `OfferPopup.notNowWidth = 84`, `compactNotNowWidth = 76`. `UiTheme.getCashBox(m): Box?` = 140×44 centred under `hudLayout(m, 0).toast` at `+4`; nil when outside or overlapping rail(4)/sign/mini cards(3).
12. **Localization** (en / de): `offerWhyShortfall` "Need more cash?" / "Mehr Geld nötig?"; `offerWhyBusy` "Busy market!" / "Viel los!"; `offerWhyTired` "Your team is tired" / "Dein Team ist müde"; `offerWhyStarter` "Great start!" / "Toller Start!"; `offerWhySpecial` "Sells for about %s" / "Bringt etwa %s"; `offerNotNow` "Not now" / "Nicht jetzt"; `offerGetCash` "Get cash" / "Geld holen". Add all to the KID3 TOAST (≤ 5) class and to the OFFERPOP urgency-word test list; "Not now"/"Nicht jetzt" are exempt from the word `now`/`jetzt` only for key `offerNotNow` (a refusal, not pressure).

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| OfferBudget_Test (New), 9 tests | allow order; windows; two triggers; purchase; mute/once; pending; pick Shortfall; pick fixed; pick Rotation | each reason alone, clear → nil; shown at t: t+239 `OfferBudget`, t+240 nil, Rotation t+299/t+300; Tired shown then Busy at +60 → `OfferBudget`; purchase t: t+59 `OfferAfterPurchase`, t+60 nil; NotNow → `OfferMuted`, second Starter `OfferOnce`; no note `OfferNoMoment`, note lapses after 30 s, debounced; cash 0 → CashPinecone, 6000 → CashCabin, 100000 → CashMountain, ineligible skipped; Busy/Tired/Starter/OrderList nil when not offerable; Rotation wraps, skips VipGuest |
| OfferService_Test (New), 6 tests | push once; ask; ineligible; answer; tick; guards | two moments 1 s apart → one push; OfferAsk Tired → BoostRested + log `OfferShown` with trigger; nothing offerable → `OfferNone`, no log; Tapped → `OfferTapped`, NotNow mutes + `OfferMuted`; queue 5 none, 6 Busy, tiredCount 1 Tired; `InvalidTrigger`, `UnknownAction`, 7th call in 10 s `RateLimited`, `NoActiveSave` |
| Protocol_Test | offer actions validate | exact keys, trigger and answer sets |
| MonetizationService_Test | offerable mirrors prompt | ComingSoon, Owned pass, BoostFull, VipGuest → false; buyable → true; `_prompt` codes unchanged |
| | handle rejects offer actions | OfferAsk to `monetization:handle` → `UnknownAction` |
| OfferRotation_Test | gate Mode | `modeBar` → `"Mode"` after Computer; config test reads the new `Offer` fields |
| UiTheme_Test | offer bottom row and Get cash | MATRIX + PHONES: notNow/price/buy disjoint inside content, h ≥ 44; getCashBox non-nil, clear of rail, sign, mini cards |
| Localization_Test | offer keys | en + de present, ≤ 5 words, no urgency words (offerNotNow exemption) |

Expected: **1673/1673** on `main` cddb98c (1651 + 22 new tests); at the merge: the merged base count + 22.

## Playtest (Studio, via playtester)
Runner step **110 OFFER_MOMENTS** (`Steps/Offers.lua`, full mode, after Shop; `offerReset R` first, `shopClearBoosts`, tutorial Done):
1. `setStaff Cashier 1`, `setStaffEnergy Cashier 15` → within 12 s `offerSession R` has `pending.Tired`; `shopAction {R, Shop.OfferAsk {Tired}}` → `BoostRested`; at once OfferAsk Busy → `OfferNoMoment` or `OfferBudget`.
2. `advanceClock 241`: Rotation → `OfferBudget`; `advanceClock 60`: Rotation → ok; OfferAnswer NotNow Rotation; `advanceClock 301`: Rotation → `OfferMuted`.
3. `shopReceipt CashPinecone`; tutorialSet Order then Done → moment; OfferAsk Starter within 60 s → `OfferAfterPurchase`.
4. `shopPasses {PassCashX2}`: OfferAsk results never name it; `shopSetBoost` at cap → Busy pick nil.
5. Hire with cash below the price (`businessAction EmployeeHire` after spending) → `pending.Shortfall`; OfferAsk → a Cash key with grant ≥ cash.
Real-click (desktop + phone 666x374, `probe "OfferUI"` 0): M1 Tired offer shows "Your team is tired" + Hot Cider; M2 Shop open during a moment → shows after closing (≤ 30 s); layout bar open → `OfferState` "Modal"; M3 Not now hides and mutes, X hides only; M4 Get cash under "Not enough cash" opens Shop on Cash; M5 no analytics error in Output. Dark monitor: real-click items go to "Studio-Test ausstehend".

## Acceptance
- `lune run tools/check.luau` green (stylua, selene, tests 1673/1673 on main or base + 22, rojo).
- Design §4a (all items) via the steps above; receipt tests unchanged and green.
- No new products, grants or save fields; art keys `art_offer_cash`, `art_product_<Key>` wired with today's look as fallback.

## Out of scope
HUD "+" and value numbers (-b), toast and celebration (-c), cutting Batch 15-17 (CM2-SHOPART15), the A2 "left because of waiting" variant (R2), the exact shortfall amount (R1).

## Amendment 1 (2026-12-05; base-chat ruling R1, DECISION_LOG "open points of the CM2-SHOPAPPEAL-a plan"; wins over the text above)
R1 "smallest pack ≥ current cash" is replaced by an HQ-level proxy. No "$X more" amount (post-ad row CM2-OFFER-SHORTFALL); no cost site changes.

| Where | Change |
|---|---|
| Data and config | `ShopConfig.Offer.shortfallByHq = { "CashPinecone", "CashSleigh", "CashCabin" }` (index = HQ level; PROVISIONAL, base chat). |
| Step 1 `OfferBudget.pick` | Signature `pick(trigger, products, offerable, hqLevel: number, rotationKey: string?): string?`. Shortfall: `want = shortfallByHq[hqLevel]` if `hqLevel` is 1..#table, else `ShopView.bestValueKey(products)`; return `want` if offerable, else the first offerable Cash product in config order, else nil. `OfferBudget` requires `ShopView`. Other triggers unchanged. |
| Step 4 | `CompanyStateService:cashOf` is not built. New `CompanyStateService:hqLevelOf(companyId): number?` = `Progression.hqLevel(session state)`, nil without a healthy session (next to `boostSeconds`). Files table: `hqLevelOf` instead of `cashOf`. |
| Step 5 `OfferService` | Dep `cashOf` → `hqLevelOf(companyId)`; OfferAsk passes `hqLevelOf(companyId) or 1`. |
| Step 6 `main.server.lua` | Wire `hqLevelOf = function(id) return companyState:hqLevelOf(id) end` instead of `cashOf`. |
| Tests: OfferBudget_Test "pick Shortfall" (same test, new asserts) | hq 1 → CashPinecone, 2 → CashSleigh, 3 → CashCabin, 4 and 6 → `ShopView.bestValueKey(ShopConfig.Products)` (CashMountain today), 0 or nil-defaulted 1 → CashPinecone; CashSleigh not offerable at hq 2 → CashPinecone; no Cash product offerable → nil. |
| Tests: OfferRotation_Test config test | each `shortfallByHq` entry is a product key with category Cash. |
| Tests: OfferService_Test "ask" | add: Shortfall pending, `hqLevelOf` 3 → `productKey` CashCabin. |
| Playtest step 5 | Fresh save at HQ 1: OfferAsk Shortfall → `CashPinecone`; then `setProgression {userId = R, hqLevel = 4}`, `advanceClock 241`, a new Shortfall moment → OfferAsk Shortfall → `ShopView.bestValueKey` (CashMountain today); restore `hqLevel = 1`. |

Test count unchanged (no new test functions). Card text unchanged: "Need more cash?" (`offerWhyShortfall`), no amount.

Clarification (2026-12-05, reviewer, dispatcher ruling): an `hqLevel` below 1 counts as level 1 in `OfferBudget.pick` (`Progression.hqLevel` is always >= 1). The live check "shopSetBoost at cap -> Busy pick nil" is not in step 110 (no hook creates a checkout queue of 6; the headless tests cover the pick); it stays a residual in the Studio queue.
