# CM2-SHOPAPPEAL-b — HUD "+" and value numbers on the shop cards

## Goal
A HUD "+" opens the shop on Cash; shop cards show a product's worth from this session's numbers or config, hidden without data.

## Source of truth
Design `docs/design/2026-12-05_SHOPAPPEAL.md` §2, §3B, §4b; backlog 38f; DECISION_LOG 2026-12-05; plan -a; OWNER_UI_PROMPTS 15, 17.

## Implementer tier
Tier: M. Reason: UI in several files, a read-only stats service, one `Shop.Catalog` field; no save, money, grant or validation change.

## Merge position and shared files
Branch from `main` after SAVETOLERANT and -a merged (else from the -a branch head, merging `main` before the merge); uses -a's `UiKit.requestShop`. Changed by -a too: every Change file below except ShopView, UiController, GamepadFocus/Nav, DecorBadge; tests UiTheme, Localization, MonetizationService. Step **111**.

## Skill checks
- gui: phone first; "+" tap ≥ 44 px, clear of toast and rail; create once, toggle Visible.
- input: gamepad DPadRight, blocked by TextBox focus, held modal, selection, bound mode.
- localization: keys en + de, ≤ 5 words (TOAST class).
- honesty: no new products/grants; no pressure words; lines on `Buy` cards only; "this visit", not "today" (stats are per session).
- luau: reject NaN (`x ~= x`), inf, negatives.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ShopValue.lua`, `src/server/Services/SessionStatsService.lua` | New | formulas; session stats |
| `CompanyPurchases.lua`, `MonetizationService.lua`, `main.server.lua`, `StudioTestService.lua` | Change | probe; `stats`; wiring; commands |
| `ShopView.lua`, `ShopPanel.client.lua` | Change | value row, product art |
| `UiController.client.lua`, `UiKit.lua`, `GamepadFocus.lua`, `GamepadNav.lua` | Change | "+" button, Cash shortcut |
| `DecorBadge.lua`, `OfferPopup.client.lua`, `UiTheme.lua`, `Localization.lua` | Change | chip; boxes; keys |
| `Playtest/Steps/ShopValue.lua` (New), `RunPlaytest.lua`, tests | | step 111 |

## Data and config
`ShopValue.Config = { pollSeconds = 10, windowSeconds = 600, minSeconds = 180, hoursFrom = 120 }` (600 design, rest PROVISIONAL); runtime only, never saved.

## Steps
1. **`ShopValue.lua`** (`--!strict`):
   - `export type Stats` with number fields `sessionSeconds`, `windowSeconds`, `windowCash`, `sessionCash`, `waitSeconds`.
   - `clean(raw: unknown): Stats?`: copy if all five are finite numbers ≥ 0, else nil.
   - `salesMinutes(stats: Stats?, cash: number): number?`: nil unless `sessionSeconds >= minSeconds`, `windowSeconds > 0`, `windowCash > 0`, `cash > 0`; rate = `windowCash / (windowSeconds / 60)`; `math.max(1, math.floor(cash / rate + 0.5))`.
   - `sessionCash(stats): number?` = `math.floor(sessionCash)` if ≥ 1. `waitMinutes(stats): number?` = `math.floor(waitSeconds / 60)` if ≥ 1.
   - `treeValue(species: string?): (number?, number?)`: `x = Economy.typicalPrice(species, "Medium")`, `base = Economy.typicalPrice("DouglasFir", "Medium")`; nil if either is nil or `base <= 0`; `y = math.floor(x / base + 0.5)`.
   - `export type Line = { key: string, chip: string, money: number?, count: number? }`; `line(product, entry, stats: Stats?): Line?`, nil unless `entry.state == "Buy"` (key, chip, value): Cash → minutes `n`: `n < hoursFrom` ? `shopValueMinutes`, clock, count n : `shopValueHours`, clock, count `math.floor(n / 60 + 0.5)`; `PassCashX2` → `shopValueCashX2`, trend, money = sessionCash; `PassInstantDelivery` → `shopValueWait`, clock, count = waitMinutes; string `grant.species` → `shopValueTree`, multiplier, money x, count y; else nil.
2. **`CompanyStateService:valueProbe(companyId): { revenue: number, waits: { [string]: number } }?`** (last in `CompanyPurchases.install`; read only): nil without a healthy session; `revenue = state.revenue`; `waits[requestId]` = max of `math.max(0, dueAt - createdAt)` over `state.pendingOrders` records with a string `requestId` and numeric times.
3. **`SessionStatsService.lua`**: `new({ clock, liveCompanyIds, probe })`; per id `{ startedAt, lastRevenue, samples {at, amount}, sessionCash, waitSeconds, seen }`.
   - `:poll()`: per live id, `probe` in pcall (error/nil → skip). First sight: baseline revenue, current requestIds into `seen` uncounted. Else `delta > 0` → `sessionCash += delta`, append sample; always `lastRevenue = revenue` (a drop only rebases). New requestIds → `waitSeconds += wait`; ids gone from `waits` leave `seen`. Drop samples with `at <= now - windowSeconds`; drop records of non-live ids.
   - `:statsOf(companyId): ShopValue.Stats?`: `sessionSeconds = now - startedAt`, `windowSeconds = math.min(windowSeconds, sessionSeconds)`, `windowCash` = sum of samples, `sessionCash`, `waitSeconds`.
4. **`MonetizationService:_catalog`**: `data.stats` = `_dep("sessionStatsOf", _activeCompanyId(userId))` if ok and a table, else nil.
5. **main**: `SessionStatsService.new` with `businessClock`, closures over `companies:liveCompanyIds()` / `companies:valueProbe(id)`; monetization dep `sessionStatsOf(id)` → `statsOf(id)`; `task.spawn` loop every `pollSeconds` → `poll()`. **StudioTestService** (`sessionStats` in context): `sessionStats {userId}` → `statsOf(companyIdFor(userId))` or `failure("NoActiveSave")`; `sessionStatsPoll` → `poll()`, true.
6. **`ShopView`**: `Layout.value = 20`, `Layout.compactValue = 16`; `cardHeight` adds them (192 → 212, 130 → 146). `ShopView.ProductArt` = the 15 Batch 17 keys; `picture(key)` sets `art = "art_product_" .. key` for them (icon/model kept).
7. **`ShopPanel`**: `stats = ShopValue.clean(data.stats)` per fetch. `buildCard`: row `Value` between Perk and Action when `ShopValue.line` gives one: square icon (`art_chip_<chip>` if in `UiAssets.Pieces` and ready, else `iconBadge` `timer`/`cash`/`treedouglas`), Muted label (11/13) `localizedFormat(key, ...)`, money via `formatMoney`. `fillPicture`: `info.art` in `UiAssets.Pieces` → no viewport. Decor badge: `{ bottomPx = pictureHeight - UiTheme.DecorBadge.bottomGap }`.
8. **`DecorBadge.attach(cell, id, opts: { bottomPx: number?, height: number? }?)`**: `bottomPx` → Y offset (no scale), `height` → size; no opts = today.
9. **"+"**: `hudLayout` adds `cashPlus = box(-(p.cash + p.gap), 0, p.cash, p.cash)` (Hud-relative). UiController: transparent TextButton `CashPlus` in `hud` at `UiTheme.hitBox(cashPlus)`, centred child `Face` (`p.cash` square, corner 0.5, Valid, text `hudCashPlus`, Cream); `art_btn_cash_plus` ready → ImageLabel `Art` in Face, Face fill and text transparent. Activated → `UiKit.requestShop("Cash")`. `UiKit.setCashPlus(button)`; `hudFrames()` adds `cashPlus`.
10. **Gamepad**: `Shortcuts.Cash = "DPadRight"`; `ShortcutState` + `cashPlusShown: boolean?`, `modeBound: boolean?`; allowed = no textBox, no selection, `held == nil`, `cashPlusShown`, not `modeBound` (a `bindMode` is active). GamepadNav fills both, InputBegan adds Cash, `runShortcut(Cash)` → `requestShop("Cash")`; studio command `cash`.
11. **Popup chip**: `offerPopupLayout` + `chip`, `chipInFrom`: `description.h >= 30` → `box(tx, 44, cw - tx, 30)`, false; else `from`, true. Frame `CustomersChip` at `chip`; PremiumDecor offer → `DecorBadge.attach(frame, key, { bottomPx = chip.h, height = chip.h })`, shown, hides description (false) or From (true); else hidden.
12. **Localization** (en / de): `hudCashPlus` "+" / "+"; `shopValueMinutes` "≈ %d min of sales" / "≈ %d Min. Verkäufe"; `shopValueHours` "≈ %d h of sales" / "≈ %d Std. Verkäufe"; `shopValueCashX2` "+$%s this visit" / "+$%s diesen Besuch"; `shopValueWait` "Your orders waited %d min" / "Bestellungen warteten %d Min."; `shopValueTree` "Sells ≈ $%s · %d× Douglas Fir" / "Bringt ≈ $%s · %d× Douglasie". All in KID3 `TOAST_KEYS`.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| ShopValue_Test (New), 6 | clean; minutes; rounding; session/wait; tree; line | bad fields → nil; 179 s or cash 0 → nil, 600 s/$6,000 → $1,200 = 2; tiny → 1, 150 min → Hours 3; 0.5 → nil, 59 s → nil, 125 s → 2; species products match config, Frostcrown 1740/12, Candlelight 2090/15; non-Buy, decor, Starter → nil |
| SessionStatsService_Test (New), 5 | baseline; window; drop; waits; errors | first poll 0; +300 at 10, +200 at 400 → at 700 window 200/600 s, session 500; 800→100→150 adds 50; one wait per requestId, first-sight uncounted; non-live → nil, probe error skips one save |
| MonetizationService_Test | catalog stats | dep table → `data.stats`; no dep → nil |
| ShopView_Test | heights 212/146 (edit); product art | 15 keys → `art_product_<Key>` |
| GamepadFocus_Test | cash shortcut | clear state → true; each blocker alone → false |
| UiTheme_Test | cash plus; offer chip | MATRIX + PHONES: hit ≥ 44, on screen, clear of toast, rail; chip in content, clear of picture, close, price, buy, notNow |

Expected: merged base + **16** tests.


## Playtest (Studio, via playtester)
Step **111 SHOP_VALUE** (`Steps/ShopValue.lua`, full mode, after 110, needs 03, R; `sessionStatsPoll` before each read):
1. `sessionStats R` → five fields ≥ 0.
2. One normal sale (as step 102) → `sessionCash`, `windowCash` grew (> 0).
3. `shopAction {R, Shop.Catalog}` → `data.stats` equals `sessionStats R`.
4. `businessAction SupplierPlaceOrder` (one tree) → `waitSeconds` grew by 0 or `GameConfig.DeliverySeconds`.
5. `advanceClock 601` → `windowCash` 0, `sessionCash` unchanged.
Real-click (desktop, phone 666x374): "+" and `gamepad force on` + `gamepad cash` open Shop on Cash; cash cards show "≈ N min of sales" after sales; a buyable special tree shows "Sells ≈ $1,740 · 12× Douglas Fir"; decor chip on card and decor offer. Dark monitor → "Studio-Test ausstehend".


## Acceptance
- Check green (base + 16); receipt tests unchanged; design §4b via the tests and step 111.
- No new products, grants or save fields; `art_btn_cash_plus`, `art_chip_clock/trend/multiplier`, `art_product_<Key>` wired, today's look as fallback.

## Out of scope
-c; cutting Batch 15-17 (CM2-SHOPART15); other popup value lines; a DPadRight hint; the decor shop panel.

## Amendment 1 (2026-12-05)
Steps 1-11 stand as built. Rulings on the implementer's choices: all eight accepted (stats only with an active save id; invalid revenue probe skipped, invalid wait counts 0 but its id is seen; `sessionSeconds >= 0`; `sessionStats` → `NoActiveSave` without a record, `sessionStatsPoll` a no-op without the service; Buy always below the value slot; decor badge position on Coming-soon cards too; chip rebuilt on every show/layout; lint fixes).

**A1, step 12 `shopValueTree`** (supersedes step 12's tree text; the test stays as is, key stays in `TOAST_KEYS`):
- en `"Sells ≈ $%s (%d× Douglas Fir)"` (5 words: Sells, ≈, (×, Douglas, Fir)); de `"Bringt ≈ $%s (%d× Douglasie)"` (4).
- The middle dot was a word of its own; brackets carry the same comparison without one. Not chosen: dropping "Fir" (unclear), HINT class (toast-sized line), test change (weakens KID3 for all keys).
- Playtest real-click text: "Sells ≈ $1,740 (12× Douglas Fir)".

**A2, step 11a: buy errors on phones** (`OfferPopup.client.lua`, no new UI): the error takes the From line back from the chip.
- New state `local fromError = false`; `showOffer` sets it `false` before its `updateChip(placed)`.
- `updateChip`: build the badge only if `product.category == "PremiumDecor" and not (fromError and placed.chipInFrom)`; the rest of the function unchanged.
- Buy error branch: after `fromLabel.Text = ...`, set `fromError = true`; `if layout ~= nil then updateChip(layout) end`.
- Wide layouts (`chipInFrom` false) are unaffected: the chip keeps the description slot, the error shows in From as today.
- No headless test (client script); playtest: phone 666x374, decor offer, Buy refused (decor full, `DecorFull`, or fast double taps, `RateLimited`) → error text visible in the From line, chip hidden; next offer shows the chip again. Unreachable in Studio → note it in the step report, not a failure.

**Remaining steps (12 onward)**
12. Localization per step 12 with A1's tree strings; all six keys en + de in `TOAST_KEYS`.
13. A2 in `OfferPopup.client.lua`.
14. Tests per the "Tests (headless)" table (16 new).
15. `Playtest/Steps/ShopValue.lua` step 111 + `RunPlaytest.lua` registration (after 110), as in "Playtest".
16. Headless check: expected **1688** tests, 0 failures; selene/stylua clean.

## Amendment 2 (2026-12-05)
Steps 1-14 stand as built. Failure: `cash plus: tap area on screen…` on the 5 compact phones; `hitBox` centres the 44 px area on the 26 px "+" and the HUD starts at y = 8, so the area reaches y = -1.

**Ruling: option (a), tap area clamped in `hudLayout`, Face pinned to the pill.** Not (b) (moves the area off the "+" on all sizes for a 1 px case) and not (c) (weakens the on-screen check).

| File | Change |
|---|---|
| `UiTheme.lua` `HudLayout` type | add `cashPlusHit: Box, -- CM2-SHOPAPPEAL-b: the "+" tap area, Hud-relative, kept on screen` |
| `UiTheme.lua` `hudLayout` | after `local cashPlus = …`: `local plusHit = UiTheme.hitBox(cashPlus)`; `local cashPlusHit = box(plusHit.x, math.max(plusHit.y, -hud.y), plusHit.w, plusHit.h)`; return field `cashPlusHit = cashPlusHit` |
| `UiController.client.lua` layout block (~l. 691) | use `layout.cashPlusHit` instead of `UiTheme.hitBox(layout.cashPlus)`; Face `AnchorPoint = Vector2.zero` (set once at creation, replaces the 0.5/0.5 anchor and scale position); per layout `cashPlusFace.Position = UDim2.fromOffset(layout.cashPlus.x - hit.x, layout.cashPlus.y - hit.y)` |

Rule: the tap area is `hitBox(cashPlus)` moved down only as far as needed to keep its top at screen y ≥ 0 (1 px on the 5 phones, 0 elsewhere); size stays 44x44; the Face never moves, it stays level with the cash pill (on phones 1 px above the tap area's centre).

**Test change** (same test, count unchanged): `hit = absolute(layout.hud, layout.cashPlusHit)`; add `expect.equal(layout.cashPlusHit.w, math.max(p.cash, UiTheme.HitMin))`, the same for `.h`, and `assert(UiTheme.contains(hit, face, 0), label .. ": face outside the tap area")` (move the `face` line above it). All other asserts unchanged. If a phone then hits the toast row or the rail, stop and report (no further shifting).

**Remaining steps**
14a. The fix and the test change above; rerun headless.
15. `Playtest/Steps/ShopValue.lua` step 111 + `RunPlaytest.lua` registration (after 110), as in "Playtest"; add to its "+" check: on 666x374, `CashPlus.AbsolutePosition.Y >= 0` and `CashPlus.AbsoluteSize` 44x44.
16. Headless check: expected **1688** tests, 0 failures; selene/stylua clean.

## Amendment 3 (2026-12-05)
Built on the a+b+c head (`wip/CM2-SHOPAPPEAL-c`). Studio, phone 666x374 (gui 666x295, top bar rise 58): Hud raised to y = -50, so A2's clamp `-hud.y` pushed the tap area down 50 px and left the Face outside it.

**R1, "+" rule** (supersedes A2's clamp and rule): keep the tap area's top at screen y ≥ 0 in gui-inset coordinates, i.e. gui y ≥ `-m.topbar.rise`. `UiTheme.hudLayout`: `local cashPlusHit = box(plusHit.x, math.max(plusHit.y, -(hud.y + m.topbar.rise)), plusHit.w, plusHit.h)`. Phone: hit Hud-relative y -8 (gui -58), Face at offset 8 inside it. `UiController` unchanged.

**R1 test** (same test, no new test): add to `sizes` the real inputs `{ w = 666, h = 295, topbar = { rise = 58, left = 200, right = 666 }, pin = true }` and `{ w = 1564, h = 672, topbar = { rise = 58, left = 200, right = 1564 } }`; `UiTheme.metrics(size.w, size.h, size.topbar)`. Replace the `inside` assert by `assert(UiTheme.onScreen({ x = 0, y = 0, w = m.width, h = m.height }, m.topbar, hit, 0), label .. ": tap area off screen")`. When `size.pin`: `expect.equal(layout.hud.y, -50)`, `expect.equal(hit.y, -58)`, `expect.equal(plus.y - layout.cashPlusHit.y, 8)`.

**R2, phone texts** (no new UI):
| | Change |
|---|---|
| (a) close "X" | `UiKit.cornerClose`, compact branch: after `button.Text = originalText`, `local glyphOnly = originalText == UiKit.localized("closeGlyph") and iconContent("close") ~= nil`; `IconCenter = if glyphOnly then true else nil` (replaces the `nil`), then `layoutIcon(button)`; `setTextShown(button, not glyphOnly)`. Icon-only, centred; also fixes CommunityPopup; "Close"-text buttons unchanged. |
| (b) Starter value | new key `shopHeroValueShort`: en `"%dx the value"`, de `"%dx mehr Wert"`; `ShopPanel` uses it when `compact` (wide keeps `shopHeroValue`). |
| (c) busy error | `shopErrorBusy` en `"Please wait and try again."`, de `"Kurz warten, dann nochmal."` (all users of the key; ≤ 8 words). |

**R3, wording**: with a layout bar open, `OfferState` reads `"Modal"` (the bar holds a modal; `OfferRotation.gate` checks Modal before Mode). Supersedes "Mode" in -a's real-click M2; build unchanged.

**Steps**
17. R1 in `UiTheme.lua` + test; `ShopValue.lua` comment: on 666x374 `CashPlus.AbsolutePosition.Y >= -TopbarInset.Max.Y`, 44x44, Face inside CashPlus.
18. R2 (a) `UiKit.lua`, (b) `Localization.lua` + `ShopPanel.client.lua`, (c) `Localization.lua`.
19. Headless: expected **1752** tests, 0 failures; selene/stylua clean.

**Studio re-test** (a+b+c head, phone 666x374 + desktop): smoke; tap the visible "+" → Shop on Cash (Face inside CashPlus, CashPlus 44x44); offer close shows only the red X (no `KitText` TextFits=false); Starter card value "6x the value" TextFits; decor offer + fast double Buy → "Please wait and try again." fits in From; layout bar open → `OfferState` "Modal"; -c step 112 and its two-client real-click C1-C5. Unreachable items → "Studio-Test ausstehend".

## Amendment 4 (2026-12-05)
Studio at 45afbe02 (desktop 602x721 and phone 666x374, both compact): on the 4 PremiumDecor cards the 30 px "+10% customers" badge sits at the bottom of the 44 px picture and hides most of it. The celebration close and the toast are -c's: see -c Amendment 2 (same implementer run).

**R4, badge in the perk row.** `perkText` returns `""` for PremiumDecor, so the perk row is free on these cards. The badge moves there. Card heights stay 212/146, and the picture is untouched.

| | Change |
|---|---|
| `ShopView.lua` | new `ShopView.decorBadgeRow(compact: boolean, maxHeight: number): (number, number)` returns `bottomPx, height`, with `perk = compactPerk or perk`, `height = math.min(maxHeight, perk)`, `bottomPx = picture + name + perk - (perk - height) // 2` (compact values when compact). Desktop gives 135, 30 (top 105, below the name 84..104); compact gives 74, 14 (top 60 = 44 + 16). |
| `ShopPanel.client.lua` `buildCard` | PremiumDecor: `local bottomPx, height = ShopView.decorBadgeRow(compact, UiTheme.DecorBadge.height)` and `DecorBadge.attach(card, product.key, { bottomPx = bottomPx, height = height })`. Comment: `-- CM2-SHOPAPPEAL-b A4: in the empty perk row, clear of the picture`. `buildHero` is unchanged (no report there). |
| `DecorBadge.lua` | header comment: "on shop cards it sits in the perk row (SHOPAPPEAL-b A4)". No code change. |

**Steps**
20. R4 in `ShopView.lua` and `ShopPanel.client.lua`, plus the comment in `DecorBadge.lua`.
21. -c Amendment 2 (UiKit close glyph, celebration close, toast test).
22. Add `ShopView_Test` test "decor badge in the perk row" (new). For compact false and true: `bottom, h = ShopView.decorBadgeRow(c, 30)`, `top = bottom - h`. Assert `top >= picture + name` and `bottom <= picture + name + perk` (layout values of that mode). Expect `(135, 30)` for false and `(74, 14)` for true. `cardHeight` stays 212/146 (existing asserts).
23. Headless: expect **1755** tests (1754 + 1), 0 failures. `lune run tools/check.luau` green (selene and stylua).

**Studio re-test** (a+b+c head, desktop 602x721 + phone 666x374)
- Smoke run.
- Shop Decor tab, 4 PremiumDecor cards: the `art_product_<Key>` image is fully visible. `CustomersBadge` is below the Name and does not overlap the `Picture` frame (AbsolutePosition.Y ≥ Picture bottom). Its label TextFits, and it ends above the value row and Buy.
- Purchase celebration (`socialToastPreview` DecorVillageExpress): `Close` shows only the red X. `KitText` TextTransparency is 1, or Text is not visible. Desktop and phone.
- Phone: toast check per -c A2 R2.
- The Amendment 3 items not yet passed, plus -c step 112.
- Unreachable items go to "Studio-Test ausstehend".
