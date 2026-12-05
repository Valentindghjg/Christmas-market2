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
