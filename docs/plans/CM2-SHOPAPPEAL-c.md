# CM2-SHOPAPPEAL-c — server-wide purchase toast and buyer celebration

Planner: `planner-high`. Pipeline `cm2-task`. All decided; if something is missing, stop and report.

## Goal
When a premium decor, special tree, event tree, the event decor crate or a game pass is really granted, every player in the server sees a 4 s toast "<DisplayName> got <item>!" (at most one per 20 s per server, queued). The buyer gets a short celebration (burst, sparkles, sound) with "Place it now" (decor) or "Order it now" (trees).

## Source of truth
Design `docs/design/2026-12-05_SHOPAPPEAL.md` §2, §3C, §4c; DECISION_LOG 2026-12-05 SHOPAPPEAL (OWNER DECIDED point 2; no self-drawn art) and the Starter Kit ruling; backlog row 38g; `OWNER_UI_PROMPTS.md` Batches 15-17; plan -a.

## Implementer tier
Tier: L. Reason: hooks the receipt and pass grant paths (once per grant across retries) and adds a rate-limited server-wide broadcast.

## Merge position and conflicts
Built on `main` after -a and -b (merge `main` in first). No schema change. Likely conflicts: `main.server.lua` (-a: `onApplied`, pass handler, `OfferMoment`), `MonetizationService.lua` (-a `_eligible`; -c only `_process` step 4 and `onPassPurchaseFinished`), `StudioTestService`, `ShopConfig`, `UiKit`, `UiTheme`, `Localization`, `UiController` (-b "+"), their tests, `RunPlaytest`. Runner step **112**.

## Skill checks
- monetization: no grant, product or receipt-decision change; the hook runs only after `ledger:finish` succeeded in the same `_process` call and never changes the return value; pcall around it.
- monetization: no toast on `Done` replay, the `Other`/`Applied` branch, any `NotProcessedYet`, Studio hooks (`options ~= nil`) or the join-time pass check.
- networking/privacy: `SocialToast` is server-to-client only (drain `OnServerEvent`); server gap limit and queue cap; payload = DisplayName (≤ 32 bytes) + product key only, no UserId, price or spend.
- gui: phone first; toast non-interactive; buttons ≥ 44 px; clear of rail, sign, toast row, mini cards; create once, toggle `Visible`.
- art: only `art_toast_plate`, `art_toast_star`, `art_fx_sparkle`, `art_fx_confetti`, `art_fx_burst`, `art_product_<Key>`; until ready today's UiKit look; no new images. Sound: the licensed `Notice` only.
- localization: en + de keys in the KID3 classes below; no pressure words.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/SocialToast.lua`, `src/server/Services/SocialToastService.lua`, `src/client/SocialToast.client.lua`, `src/client/PurchaseCelebration.lua` | New | rules, server queue, toast row, buyer card |
| `ShopConfig.lua`, `MonetizationService.lua`, `main.server.lua`, `StudioTestService.lua` | Change | config, `onGranted`, wiring, 3 commands |
| `UiKit.lua`, `DecorCratePanel.lua`, `UiController.client.lua`, `UiTheme.lua`, `Localization.lua` | Change | signals and answers, layouts, keys |
| tests below; `tests/studio/Playtest/Steps/SocialToast.lua` (New), `RunPlaytest.lua` | | step 112 |

## Data and config
`ShopConfig.SocialToast = { categories = { "PremiumDecor", "SpecialTrees", "Event", "Passes" }, gapSeconds = 20, showSeconds = 4, queueMax = 5, maxAgeSeconds = 120, tickSeconds = 1, nameMaxBytes = 32 }` (categories, 20 s and 4 s from the design, OWNER DECIDED scope; the rest PROVISIONAL). Excluded by omission: Starter, Cash, Boosts, VipGuest. No save field, no schema bump.

## Steps
1. **`SocialToast.lua`** (`--!strict`, requires `ShopConfig`):
   - `SocialToast.toastable(product: ShopConfig.Product?): boolean` = product non-nil and `product.category` in `ShopConfig.SocialToast.categories`.
   - `SocialToast.action(product): (string?, string?)` → `"Place", grant.decor` for PremiumDecor; `"Place", nil` for a product with `grant.decorSet` (EventDecorPack); `"Order", grant.species` for a product with a string `grant.species`; `nil, nil` otherwise (passes).
2. **`MonetizationService.lua`** (deps comment gains `onGranted(userId, product)?`):
   - `_process` step 4: after `self:_cacheRecord(userId, record)` and the `refreshPerks` line, before `return GRANTED`: `if options == nil then local ok, err = self:_dep("onGranted", userId, product); if not ok and err ~= "MissingDep:onGranted" then warn("[ChristmasMarket2] purchase announce hook failed: ...") end end`. No other branch calls it (the `Done` return, the `Other`/`Applied` return, every `NOT_PROCESSED`).
   - `onPassPurchaseFinished`: after `product` is known, `local wasOwned = owned[product.key] == true` (read before it is set); at the end, `if not wasOwned then` call `onGranted(userId, product)` the same way. `refreshPasses` and `setPassesForTest` never call it.
3. **`SocialToastService.lua`** (`--!strict`, headless; `SocialToastService.new(deps)`; deps `clock(): number`, `displayName(userId): string?`, `broadcast(payload)`, `celebrate(userId, payload)`, `config?` (default `ShopConfig.SocialToast`); each dep call in pcall; state `_queue: {{name, productKey, at}}`, `_lastSentAt: number?`, `_announced = 0`, `_celebrated = 0`):
   - `:announce(userId: number, product): string` → `"NotToasted"` when `not SocialToast.toastable(product)`; name = `displayName(userId)`, not a non-empty string → `"NoName"`; name = `string.sub(name, 1, nameMaxBytes)`; `celebrate(userId, { kind = "Celebrate", productKey = product.key })`, `_celebrated += 1`; `#_queue >= queueMax` → `"QueueFull"` (no enqueue); else insert `{ name, productKey = product.key, at = clock() }`, call `:tick()`, return `"Queued"`.
   - `:tick()`: `now = clock()`; drop leading entries with `now - at > maxAgeSeconds`; if the queue is non-empty and (`_lastSentAt == nil` or `now - _lastSentAt >= gapSeconds`): pop the first, `broadcast({ kind = "Toast", name = e.name, productKey = e.productKey })`, `_lastSentAt = now`, `_announced += 1`. At most one broadcast per call.
   - `:stateForTest(): { queued: number, announced: number, celebrated: number, lastSentAt: number? }`; `:resetForTest()` (empty queue, counters 0, `_lastSentAt = nil`).
4. **`main.server.lua`**:
   - RemoteEvent `Remotes.SocialToast`, created like `Notify`, `OnServerEvent:Connect(function() end)`.
   - Before `MonetizationService.new`: `local toasts = SocialToastService.new({ clock = businessClock, displayName = player.DisplayName via Players:GetPlayerByUserId (nil if gone), broadcast = socialToast:FireAllClients(payload), celebrate = socialToast:FireClient(player, payload) if present })`.
   - Monetization deps: `onGranted = function(userId, product) toasts:announce(userId, product) end`.
   - `task.spawn` loop: `task.wait(ShopConfig.SocialToast.tickSeconds)` then `toasts:tick()` in pcall.
   - StudioTestService install context gains `toasts = toasts`.
   - `onApplied`, `onRefused`, `ProcessReceipt` and the pass handler stay unchanged.
5. **`StudioTestService`** (Studio only, as today): `socialToastState {}` → `success(toasts:stateForTest())`; `socialToastReset {}` → `resetForTest`, `success(true)`; `socialToastPreview {userId, productKey}` → `ShopConfig.byKey`, nil → `failure("BadArgument")`; `success(toasts:announce(userId, product))`. Ruling: Studio grant hooks (`shopReceipt`, `vipGrant`, `shopPasses`) never announce; the preview is the only Studio entry and goes through the same queue and gap; it grants nothing.
6. **`UiKit.lua`**: `UiKit.requestDecorPlace(itemId: string?)` / `UiKit.onDecorPlaceRequested(fn: (string?) -> ()): () -> ()`; `UiKit.requestSupplier()` / `UiKit.onSupplierRequested(fn: () -> ()): () -> ()` (listener lists like `onComputerToggled`).
7. **`DecorCratePanel.lua`**: `UiKit.onDecorPlaceRequested(function(itemId))`: `tile.Visible` false → return; `itemId` non-nil, the crate lists it with `count > 0` and `placed < max` → `place(itemId)`; else `open()` if `panel.Visible` is false.
8. **`UiController.client.lua`**: `UiKit.onSupplierRequested`: `UiKit.isComputerOpen()` → `UiKit.closeModals()`, `manager.select(UiTheme.lotManagerTabId(nil))`, `manager.open()`; else nothing. The celebration checks `UiKit.isComputerOpen()` itself before calling (step 10).
9. **`SocialToast.client.lua`** (ScreenGui `SocialToastUI`, `UiTheme.SocialToast.displayOrder`; built once):
   - Frame `Toast` (`UiKit.card`; `UiKit.skin(frame, "art_toast_plate")` once `UiSkins.content` has it), `Icon`, TextLabel `Text` (wrapped, truncated at end).
   - `OnClientEvent(payload)`: not a table → ignore. `kind == "Celebrate"` and `ShopConfig.byKey(productKey)` → `PurchaseCelebration.play(product)`. `kind == "Toast"`, string `name` ≤ 32 bytes, known product → `pending = { text, key, untilAt = os.clock() + waitSeconds }` (newest wins).
   - 0.25 s loop: pending and expired → drop; pending, no toast showing and no `Visible` StormUI banner → show for `ShopConfig.SocialToast.showSeconds`, then hide.
   - Text: `UiKit.localizedFormat("socialToastGot", name, UiKit.localized((ShopConfig.textKeys(product))))`.
   - Icon: `art_product_<Key>` content, else `art_toast_star`, else `UiKit.iconBadge(frame, OfferRotation.icon(product.category), iconSize, "Header", "Cream")`.
   - `UiKit.onLayout` places it with `UiTheme.socialToastLayout(m)`.
   - Studio action `socialtoast` → `{ toastShown, toastText, celebrateShown, celebrateAction }` (the last two from `PurchaseCelebration.report()`).
10. **`PurchaseCelebration.lua`** (ScreenGui `CelebrateUI`, `UiTheme.PurchaseCelebration.displayOrder`; built once):
    - Card: `UiKit.card` frame, `Burst` (`art_fx_burst`, hidden when nil), `Picture` (toast icon chain), `Title` = `localizedFormat("celebrateGot", productName)`, `Action` (Primary), `Close` X (button kind `"close"`).
    - `play(product)`: `Effects.play("Notice")`; `sparkles` + `confetti` pieces over the gui (`art_fx_sparkle` / `art_fx_confetti` ImageLabels when ready, else plain Frames in `colorNames` as in `FirstSaleBurst`), tweened over `seconds`, destroyed; layout nil → pieces and sound only.
    - `SocialToast.action`: `"Place"` → Action text `celebratePlace`; `"Order"` → `celebrateOrder`; nil → Action hidden.
    - Card hides after `showSeconds`, on X, or after an action.
    - Place tap: `UiKit.closeModals()`, `UiKit.requestDecorPlace(itemId)`, hide.
    - Order tap: `UiKit.isComputerOpen()` → `UiKit.requestSupplier()`, hide; else Title = `localized("tutorialComputer")`, Action hidden, hide after `hintSeconds`.
    - A new `play` replaces the shown card.
    - `PurchaseCelebration.report(): { shown: boolean, action: string? }`.
11. **`UiTheme.lua`**:
    - `UiTheme.SocialToast = { maxWidth = 340, compactMaxWidth = 260, height = 48, compactHeight = 36, textSize = 18, compactTextSize = 14, pad = 6, displayOrder = 9, waitSeconds = 8 }`.
    - `UiTheme.socialToastLayout(m): { frame: Box, icon: Box, text: Box }`: `w = min(maxWidth, m.width - 2 * hudSide(m))`, frame `box(floor((m.width - w) / 2), m.margin, w, h)` (the storm banner slot), icon `box(pad, pad, h - 2pad, h - 2pad)`, text `box(h, 4, w - h - pad, h - 8)`.
    - `UiTheme.PurchaseCelebration = { width = 340, height = 150, compactWidth = 320, compactHeight = 120, pad = 10, picture = 72, compactPicture = 56, burstScale = 1.6, sparkles = 10, confetti = 24, pieceSize = { 10, 18 }, seconds = 1.6, showSeconds = 6, hintSeconds = 3, displayOrder = 26, colorNames = { "Red", "Primary", "Valid", "Cream", "Pine" } }`.
    - `UiTheme.celebrationLayout(m): { frame, picture, burst, title, close, action }?` via the local `popupFrame(m, w, h)` (nil → nil); with `cw = w - 2pad`, `ch = h - 2pad`, `pic`: picture `box(0, 0, pic, pic)`; burst = picture scaled by `burstScale` about its centre; close `box(cw - 44, 0, 44, 44)`; title `box(pic + 8, 0, cw - pic - 60, ch - 50)`; action `box(pic + 8, ch - 44, cw - pic - 8, 44)`.
12. **Localization** (en / de):
    - `socialToastGot` "%s got %s!" / "%s hat jetzt %s!";
    - `celebrateGot` "You got %s!" / "Du hast jetzt %s!";
    - `celebratePlace` "Place it now" / "Jetzt aufstellen";
    - `celebrateOrder` "Order it now" / "Jetzt bestellen".
    - In the KID3 test: the first two go to `TOAST_KEYS`, the last two to `LABEL_KEYS`. They are not added to the OFFERPOP urgency-word list (post-purchase buttons, not an offer).

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| SocialToast_Test (New) | toastable set | every PremiumDecor, SpecialTrees, Event and Pass product true; StarterPack, all Cash, BoostCashX2, BoostRested, VipGuest false; nil false |
| | action | DecorToyTrain → Place, DecorToyTrain; EventDecorPack → Place, nil; TreeFrostcrown → Order, FrostcrownFir; EventTreeStarlight → Order; PassVip → nil |
| SocialToastService_Test (New) | one grant | announce DecorVillageExpress → `Queued`, 1 broadcast `{kind="Toast", name, productKey}` with exactly these 3 keys, 1 celebrate to the buyer with exactly `{kind, productKey}` |
| | two at once | two announces at t → 1 broadcast; tick at t+19 → still 1; t+20 → 2; further ticks → 2 |
| | not toastable | CashPinecone, StarterPack, BoostRested, VipGuest → `NotToasted`, nothing sent |
| | cap and age | 6 announces at t → 6th `QueueFull`; queued entries older than 120 s are dropped unsent |
| | name rules | displayName nil → `NoName`, nothing sent; 40-byte name → 32 bytes |
| MonetizationService_Test | announce once per receipt | DecorToyTrain receipt → `granted` = {DecorToyTrain}; same receipt again → unchanged |
| | announce after a retry | save fails (`failCount`) → NotProcessedYet, `granted` empty; retry → PurchaseGranted, 1 entry |
| | no announce when refused or by hook | full crate → NotProcessedYet, 0; after space → 1; `processReceiptByKey(..., {present = true})` → 0; finish in another save (`Applied` branch) → 0; CashPinecone receipt → 1 call (filtering is the service's job) |
| | pass announce once | `onPassPurchaseFinished` true → 1; again → 1; purchased false or unknown pass → no change; owned via `refreshPasses` first → 0 |
| Localization_Test | social keys | the 4 keys present in en and de, `%s` counts 2/1/0/0 |
| UiTheme_Test | social toast row | MATRIX + PHONES: frame inside screen, clear of `hudLayout(m, 4)` rail and sign and of `hudLayout(m, 0).toast`; icon and text inside frame |
| | celebration card | the offer popup sizes: non-nil, grown frame inside, clear of rail, sign, toast, mini cards; action h ≥ 44; picture, title, close, action pairwise disjoint |

MonetizationService_Test `setup()` gains `granted = {}` and an `onGranted` dep inserting `product.key`; existing tests unchanged.
Expected: the merged base count (after -b) **+ 14** (SocialToast 2, Service 5, Monetization 4, Localization 1, UiTheme 2).

## Playtest (Studio, via playtester)
Runner step **112 SOCIAL_TOAST** (`Steps/SocialToast.lua`, full mode, after 111, registered like -a's step 110; needs 03; R = the real player):
1. `socialToastReset`; `decorClear`; `shopReceipt {R, DecorToyTrain, pt112-<clock>, 99}` → `PurchaseGranted`; `socialToastState` announced 0, celebrated 0 (Studio grant hooks never announce); `decorClear`.
2. `socialToastPreview {R, CashPinecone}` → `NotToasted`; `{R, StarterPack}` → `NotToasted`; state unchanged.
3. Preview DecorVillageExpress then TreeFrostcrown → announced 1, queued 1, celebrated 2; `advanceClock 20`; within 3 s announced 2, queued 0.
4. `advanceClock 20`; preview PassVip → announced 3 within 3 s.
5. `socialToastReset` (cleanup).
Real-click (two clients, desktop + phone 666x374): C1 `shopReceipt` then preview DecorVillageExpress for A → both clients show "<A's name> got Village Express!" top-centre ~4 s; only A gets card, burst, sound; C2 "Place it now" starts its placement; C3 TreeFrostcrown away from the computer → "Walk to your computer!", at the computer (`openmanager`) → Tree Supplier; C4 two previews → second toast ~20 s later on both; C5 phone: nothing overlaps rail, pills, toast row. Dark monitor → "Studio-Test ausstehend".

Note: the Studio-only `socialToastPreview` (display-only toast through the same queue and gap, grants nothing) is allowed; "never on a test hook" means only the grant hooks (`shopReceipt`, `vipGrant`, `shopPasses`) never toast.

Clarification (reviewer, 2026-12-05): step 3 sends the first announce at once, so the queue holds at most `queueMax` = 5 waiting toasts besides the one sent: 6 announces at one moment give Queued x6 and the 7th QueueFull. The test row "6 announces at t, the 6th QueueFull" is therefore set up with one toast sent just before (t-5), then 6 announces at t (the 6th is QueueFull). Behaviour unchanged.

## Acceptance
- `lune run tools/check.luau` green (stylua, selene, tests = merged base + 14, rojo build).
- Row 38g (a)-(e) via the tests and step 112 plus real-click; existing receipt tests unchanged and green; no new products, grants or images.

## Out of scope
Toast analytics; a toast on the `Other`/`Applied` reconciliation branch (deliberately silent); CM2-SHOPART15 cutting; P2-D; changes to `onApplied` thanks or receipt decisions; a trail to the computer.

## Amendment 1 (2026-12-05) — "Place it now" never silent (Studio run at 55079984)
Cause (code): a missing crate item opens the crate, never "nothing". The silent outcome is the card's own 6 s auto-hide. The stale-crate race is real (5 s summary poll) but only opens the crate instead of placing. Catalog case: not a bug. `manager.open` claims a modal, so `onModalsChanged` closes the tray. `isComputerOpen()` is false, the hint shows for 3 s, and Catalog stays. No change.

Fix:
1. `SocialToast.lua`: `SocialToast.placeChoice(crate: { items: { any }, placed: number, max: number }?, itemId: string?, refreshed: boolean): string`. Returns `"Place"` when `itemId` is non-nil, crate non-nil, `placed < max` and an item has `id == itemId` and `count > 0`. Otherwise it returns `"Refresh"` when `not refreshed and itemId ~= nil`, else `"Open"`.
2. `DecorCratePanel.lua` listener: `choice = SocialToast.placeChoice(crate, itemId, false)`. On `"Refresh"`, call `context.refresh()` (yields), then `choice = placeChoice(crate, itemId, true)`. Studio only: `print("[DECOR] celebrate place " .. choice .. " " .. tostring(itemId))` (`RunService:IsStudio()`). Then `not tile.Visible` → return; `"Place"` → `place(itemId :: string)`; else `open()` if `panel.Visible` is false. Requires SocialToast, RunService.
3. `PurchaseCelebration.lua`: card and `actionButton` `MouseEnter`/`MouseLeave` set two flags. `hideLater` stores `deadline = os.clock() + seconds + CONFIG.holdMaxSeconds`. When its timer fires with the same token while either flag is set and `os.clock() < deadline`, it checks again every 0.5 s; otherwise it calls `hide()`. Show and hint both use it.
4. `UiTheme.PurchaseCelebration`: `showSeconds = 10` (was 6), new `holdMaxSeconds = 10`.

Test: SocialToast_Test `place choice`. Crate `{items={{id="DecorToyTrain",count=1}},placed=0,max=40}`:
- Toy train with refreshed false → Place.
- Village Express with refreshed false → Refresh; with refreshed true → Open.
- nil item → Open.
- placed 40/40 with the toy train, refreshed true → Open.
- toy train count 0, refreshed false → Refresh.
- nil crate, toy train, refreshed false → Refresh.
Expected count: **1754** (1753 + 1). `lune run tools/check.luau` green.

Studio re-test (one run; also the pending a+b+c re-test):
- Smoke run plus step 112.
- C2 x5 real clicks. Each one right after a grant: `shopReceipt` DecorVillageExpress x2 (the first right after the smoke run), EventDecorPack x2, and DecorToyTrain. Then `socialToastPreview` for the same key. Check `socialtoast` (`celebrateShown` true, action Place), then click at once. Pass: each logs `[DECOR] celebrate place` plus a ghost (`start requested`) or the open crate. Hover holds the card past 10 s.
- Catalog: `openmanager Catalog`, preview TreeFrostcrown, real click on "Order it now". Within 2 s, `socialtoast` gives `celebrateShown` true with action nil, the hint text shows, and Catalog stays.
- Phone 666x374: the "+", the three texts, the new art; no overlaps.
- Cross-client: still BLOCKED, stays queued.

## Amendment 2 (2026-12-05) — celebration close glyph, toast vs "Free bay" (Studio at 45afbe02)
**R1, close X.** `PurchaseCelebration` never calls `UiKit.cornerClose` (the card is not a window), so it shows the text "X" next to the icon. Fix:
- `UiKit.lua`: move the -b A3 glyph rule into `local function applyGlyphOnly(button: TextButton, text: string)`. It sets `glyphOnly = text == UiKit.localized("closeGlyph") and iconContent("close") ~= nil`, sets `IconCenter` true or nil, then calls `layoutIcon(button)` and `setTextShown(button, not glyphOnly)`. `cornerClose`'s compact branch calls `applyGlyphOnly(button, originalText)`, with no other change.
- New `function UiKit.glyphClose(button: TextButton)`. Its `apply` returns if `button.Parent == nil`, else calls `applyGlyphOnly(button, button.Text)`. Run it once through `task.defer(apply)` and again from `UiSkins.onReady(apply, button)`. Comment: "-- a close-kind button outside a window: the ready close icon alone, centred; the glyph until then (SHOPAPPEAL-b A4)."
- `PurchaseCelebration.lua`: call `UiKit.glyphClose(closeButton)` after `UiKit.setIcon(closeButton, "close", "left")`.
- No other caller: every other close-kind button already goes through `cornerClose`.

**R2, toast.** Ruling: no layout change. "Free bay" is not a HUD pill. It is the world BillboardGui from `WorldLabels.client.lua` (`bayFree`), and any ScreenGui draws over it. The toast moves with the camera, shows for 4 s and is non-interactive. On paper (phone 666x295, rise 58) the toast spans x 203..463, while the pill stack starts at x 530 and the "+" at x 501. Guard this with real inputs:
- In UiTheme_Test "social toast row", add `{ w = 666, h = 295, topbar = { rise = 58, left = 200, right = 666 } }` and `{ w = 1564, h = 672, topbar = { rise = 58, left = 200, right = 1564 } }`, and call `UiTheme.metrics(size.w, size.h, size.topbar)`.
- Add an assert against the "+": `local l0 = UiTheme.hudLayout(m, 4)`. `plus = { x = l0.hud.x + l0.cashPlusHit.x, y = l0.hud.y + l0.cashPlusHit.y, w = l0.cashPlusHit.w, h = l0.cashPlusHit.h }`, then `assert(not UiTheme.overlaps(frame, plus), label .. ": toast on the +")`.
- This edits an existing test, so the count is unchanged.

**Tests:** 0 new tests. The total stays as in -b A4 (**1755**).

**Studio** (in the -b A4 re-test):
- Desktop and phone: the celebration close shows only the red X.
- Phone 666x374: with the toast showing, take a screenshot and read AbsolutePosition and AbsoluteSize. The `Toast` frame does not overlap `Hud` or `CashPlus`.
- If the covered element is a ScreenGui after all, record it as FAIL with its path, and the planner amends.
