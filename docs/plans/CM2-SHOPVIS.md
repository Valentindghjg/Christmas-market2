# CM2-SHOPVIS — Robux shop that makes players want to buy

Planner `planner` (Opus 5.5); implementer `implementer-high`; lane 2 (worktree, headless only; Studio steps to the batch, DECISION_LOG "two code-task lanes" R2/R4).
Everything below is decided; anything missing: stop and report.

## Goal
Picture cards with honest computed value badges, a Starter hero, gold Owned, one "Coming soon" tab; works at 666x374.

## Source of truth
DECISION_LOG 2026-12-03 "a much more appealing Robux shop before the ad" (R1-R5); PRODUCT_SPEC 2026-11-21 Monetization; CM2-46b; UI_ICON_BRIEF "Batch 6".

## Implementer tier
Tier: M. Reason: client UI over a new pure module, the panel and localization, with viewport lifecycle; no server, money, purchase or save change.

## Skill checks
- gui: phone first (666x374, buttons ≥ `UiTheme.MinTouch`); columns reflow; names truncate; UI shows catalog `state`, Buy only sends `Shop.Prompt`.
- patterns: one turn connection (`RenderStepped`) and one shine task, ended on close, tab switch, re-render.
- performance: ≤ `Layout.maxViewports` ViewportFrames; none turn on compact or reduced motion. input: hover via `MouseEnter/MouseLeave` only.
- localization: keys in `en` and `de` via `localizedFormat`. Honesty (R3): no strike-through, "was/now" or timers; percents computed.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/ShopView.lua` | New | Pure: tabs, items, value math, badges, pictures, layout |
| `src/client/ShopPanel.client.lua` | Change | Cards, hero, Soon tab, viewports, effects |
| `src/shared/Localization.lua` | Change | New keys after `shopErrorUnavailable` in `en` and `de` |
| `tests/studio/Cases/ShopView_Test.lua` | New | Headless tests |
| `tests/headless/run.luau` | Change | Shared map line `ShopView = "src/shared/ShopView.lua", -- CM2-SHOPVIS` |

Untouched: `ShopConfig.lua`, `src/server`, `GameConfig`, `UiTheme`, `UiKit`, `UiAssets`. Overlap with CM2-STAFF2: `Localization.lua` (other block) and one `run.luau` line.

## Data and config (`ShopView`, PROVISIONAL)
`ShopView.SOON="Soon"`; `ShopView.Layout={ cell=160, compactCell=128, gap=8, maxCols=3, pad=6, picture=84, compactPicture=44, name=20, compactName=16, perk=32, compactPerk=14, heroHeight=140, compactHeroHeight=110, soonCell=104, compactSoonCell=88, soonHeight=120, compactSoonHeight=100, maxViewports=2, turnDegPerSec=20, hoverScale=1.04, hoverSeconds=0.12, shineSeconds=0.6, shineEvery=4 }`.

`ShopView.Pictures[key] = { art: string?, icon: string, scale: number?, model: string? }` (art: Batch 6 piece; icon: `UiTheme.ArtIcons` fallback):
| Key | art | icon | scale |
|---|---|---|---|
| StarterPack | art_shop_starter | gift | |
| PassCashX2 / PassReputationX2 | art_pass_cash_x2 / art_pass_rep_x2 | cash / reputation | |
| PassInstantDelivery / PassVip | art_pass_instant / art_pass_vip | supplier / emblem | |
| CashPinecone, Sleigh, Cabin, Village, Mountain | art_cash_pinecone … art_cash_mountain | cash | 0.6, 0.7, 0.8, 0.9, 1 |
| BoostCashX2 / BoostRested | art_boost_cash / art_boost_rested | timer / staffworker | |
| TreeFrostcrown / TreeHollyberry | model `Trees/FrostcrownFir/Large` / `Trees/HollyberrySpruce/Large` | treespruce | |

`picture(key)` fallback: `EventTree*`, `EventDecorPack` → `adventspecial`; `Decor*` → `decorshop`; else `shop`; scale 1.

## Steps
1. `ShopView.lua` (`--!strict`, requires only `ShopConfig`):
   - `tabs(products): {string}`: `ShopConfig.Categories` in order with ≥ 1 `ready` product, then `SOON` if any is not ready → `{Starter, Passes, Cash, Boosts, Soon}`.
   - `items(products, tab)`: `SOON` → not-ready products in order; else ready products of that category.
   - `cashPerRobux(p): number?` = `grant.cash / price` when both > 0. `baseRate(products)` = rate of the cheapest ready `Cash` product (Pinecone, 1200/29).
   - `bonusPercent(p, products): number?` = `math.floor((rate / base - 1) * 100 + 1e-6)` for ready `Cash` products, nil when ≤ 0 → 22, 26, 37, 45.
   - `bestValueKey(products)` = ready `Cash` product with the highest rate. `starterMultiple(products)` = `math.floor(rate(StarterPack) / base + 1e-6)` → 6.
   - `badge(p, products): string?`: `"OneTime"` (category Starter and `perPlayer`), `"BestValue"` (`bestValueKey`), `"OurPick"` (`PassCashX2`), else nil.
   - `columns(width, compact)` = `math.clamp(math.floor((width + gap) / (cell + gap)), 1, maxCols)`; `cardHeight(compact)` = picture + name + perk + 44 + 2·pad (192 / 130).
2. `ShopPanel.client.lua`:
   - Tab buttons from `ShopView.tabs(ShopConfig.Products)` (key `shopCategory<id>`); `panel:SetAttribute("Tabs", table.concat(tabs, ","))`; `open(category)` with a category not in the tabs → `"Starter"`.
   - `ProductList`: `UIGridLayout` instead of `UIListLayout` (LayoutOrder, `CellPadding` gap). In `UiKit.onLayout`: `CellSize`/`FillDirectionMaxCells` from `ShopView.columns(listWidth - 6, m.compact)` and `cardHeight`; Starter tab one cell `(listWidth - 6) × heroHeight`; Soon tab `soonCell × soonHeight` (compact values when `m.compact`); re-render.
   - Card `Frame "Product_<key>"` (`UiKit.card`, `ROW`), attributes `Badge`, `BonusPercent`, `Owned`. Top-down: `Picture` (Frame, picture height), `Name` (`shopName<key>`), `Perk` (one line, text 13 / 11 compact), `Action` (full width, 44).
   - Picture: `UiAssets.Pieces[art]` and `UiSkins.content(art)` non-nil → `ImageLabel "Art"` (Fit, `ArtTint`), refreshed by `UiSkins.onReady(fn, card)`; else `UiKit.iconBadge(picture, icon, math.floor(height * scale), "Header")` centred. `model` found by `ArtLibrary.find` and under `maxViewports` → `ViewportFrame "Viewport"` framed as `DecorPicture.fill`, camera orbiting at `turnDegPerSec` unless compact or reduced motion; else the icon.
   - Perk: Passes, Boosts → `shopPerk<key>` (`BoostCashX2` with `boostSeconds // 60`); Cash → `shopPerkCashBonus(money, percent)` when `bonusPercent`, else `shopPerkCash(money)`; money via `UiTheme.formatMoney`.
   - `TextLabel "Ribbon"` top-right on the picture (height 20, text 12): `OneTime` → `shopBadgeOneTime`, `BestValue` → `shopBadgeBestValue` (`UiKit.setCardKind(ribbon, "tint", "Red")`), `OurPick` → `shopBadgeOurPick` (`"Pine"`).
   - Action: state `Buy` → `shopPriceTag(price)`, `PRIMARY`, `buy(key)`; `Owned` → `shopOwned`, fill `UiKit.Colors.Gold`, inactive, `Owned = true`; else `shopComingSoon`, `SAND`, inactive. Soon cards: no Action and no price; a `Chip` label `shopComingSoon`.
   - Hero (Starter tab) `Product_StarterPack`: square picture left; right: Name (20 / 16), `Contents` = `shopHeroContents(money, reputation)`, `Value` = `shopHeroValue(starterMultiple, localized("shopNameCashPinecone"))`, Action (160 / 120 wide); ribbon OneTime.
   - Effects, off when `reducedMotion()` (`pcall` read of `GuiService.ReducedMotionEnabled`, false on error): hover → `UIScale` to `hoverScale` and back; hero and BestValue card: `UIGradient "Shine"` `Offset.X` −1 → 1 in `shineSeconds` every `shineEvery` s, ended by the open/render token.
   - `clearRows` and `close()` destroy the cards and end the turn connection and shine task.
3. `Localization.lua` keys (en / de):
| Key | en | de |
|---|---|---|
| `shopCategorySoon` | Coming soon | Bald verfügbar |
| `shopPriceTag` | `"\u{E002} %d"` (Robux glyph) | same |
| `shopBadgeBestValue` | Best value | Bester Wert |
| `shopBadgeOneTime` | One-time offer | Einmaliges Angebot |
| `shopBadgeOurPick` | Our pick | Unser Tipp |
| `shopPerkCash` | $%s | $%s |
| `shopPerkCashBonus` | $%s · +%d%% bonus | $%s · +%d%% Bonus |
| `shopHeroContents` | $%s + %s reputation | $%s + %s Ansehen |
| `shopHeroValue` | %dx the cash per Robux of the %s | %dx so viel Geld pro Robux wie %s |
| `shopPerkPassCashX2` | x2 cash from every sale | x2 Geld bei jedem Verkauf |
| `shopPerkPassReputationX2` | x2 reputation | x2 Ansehen |
| `shopPerkPassInstantDelivery` | Tree orders arrive at once | Baumbestellungen kommen sofort |
| `shopPerkPassVip` | Customers pay up to 15% more | Kunden zahlen bis zu 15 % mehr |
| `shopPerkBoostCashX2` | x2 cash for %d min | x2 Geld für %d Min. |
| `shopPerkBoostRested` | All staff fully rested | Alle Mitarbeiter ausgeruht |

## Tests (headless) — `ShopView_Test.lua`, 9 tests
| Test name | Asserts |
|---|---|
| tabs | `{Starter, Passes, Cash, Boosts, Soon}` |
| soon items | 15, first `TreeFrostcrown`; `items(Cash)` 5 in order |
| base rate | 1200/29 within 1e-9 |
| bonus percents | Pinecone nil, 22, 26, 37, 45; a pass nil |
| best value | `CashMountain`; copy with Sleigh cash 999999 → `CashSleigh` |
| starter multiple | 6 |
| badges | Starter OneTime, Mountain BestValue, PassCashX2 OurPick, Sleigh nil |
| pictures | 27 keys with `icon`; Cash scales strictly rise |
| layout | `columns(504, false)` 3, `columns(100, true)` 1, `cardHeight` 192 / 130 |
Expected: `<baseline>+9` passed of `<baseline>+9` (baseline = count on `main` at task start).

## Playtest (Studio batch, via playtester)
1. Desktop: `Tabs` = `Starter,Passes,Cash,Boosts,Soon`; hero with One-time offer, `$20,000 + 750 reputation`, `6x …`, Robux-glyph price → screenshot.
2. Cash: perks +22/26/37/45 %, Mountain Best value, pictures grow → screenshot.
3. Passes: Our pick on Cash x2; with `shopPasses {PassCashX2}` its button is gold Owned, inactive.
4. Soon: 15 small cards, no price, ≤ 2 `Viewport`, turning on desktop.
5. 666x374: buttons ≥ 44, one card row fully visible, no turning; open/close 20 times → `Product_*` count stable.

## Acceptance
- `lune run tools/check.luau` PASS at `<baseline>+9`; ui_scan 0.
- `git diff main -- src/shared/ShopConfig.lua src/server` empty; no new remote or action.
- Backlog entry (a)-(e); steps 1-5 queued in "Studio-Test ausstehend" and the index queue line.
- Batch 6: if `assets/ui/raw/icon_sheet_6.png` arrives before ~Sat 2026-12-05 evening, a small follow-up cuts the 12 `art_<file>` pieces (`tools/ui/ui_assets.luau generate`) and the cards show them with no code change; else the icon fallback ships.

## Out of scope
Prices, IDs, grants, server; sale ribbon or real discount (owner, R4); OfferPopup/EventShopPanel; gamepad; Batch 6 wiring.

## Amendment 1 (2026-12-03): status line outside the grid
Problem: `UiKit.listStatus(productList, …)` sits under the `UIGridLayout`, so a shown status takes the first grid cell.
Fix in `ShopPanel.client.lua` (no UiKit change; status stays the list's first entry like every other dialog):
| # | Change |
|---|---|
| 1 | `ProductList` gets a `UIListLayout` (`SortOrder` LayoutOrder, `Padding` `UDim.new(0, ShopView.Layout.gap)`, `FillDirection` Vertical). |
| 2 | New `Frame "Grid"` in `ProductList`: `BackgroundTransparency` 1, `BorderSizePixel` 0, `LayoutOrder` 1, `Size` `UDim2.new(1, 0, 0, 0)`, `AutomaticSize` Y. The existing `gridLayout` is parented to `Grid`, not `ProductList`. |
| 3 | `status = UiKit.listStatus(productList, "ShopStatus")` unchanged (LayoutOrder −1 → above `Grid`). |
| 4 | All three `card.Parent = productList` → `card.Parent = grid`; `clearRows` iterates `grid:GetChildren()`. |
| 5 | `contentWidth()` and the `productList` `AbsoluteSize` hook stay as they are (`Grid` spans the inset width). |
| 6 | Playtest step 5 adds: during "Loading…" and after a Buy error the cards start below the status line, the first card keeps its cell size. |

Headless check, `tests/tools/ui_scan.luau` (client files loop): per file, collect `X` from `local X = Instance.new("UIGridLayout")`, then the parent `P` from a later `X.Parent = P`; a line `UiKit.listStatus(P,` with `P` in that set → `hit(path, n, "listStatus under a UIGridLayout", line)`. Verify the rule hits the pre-fix line once (stash or temp revert), then ui_scan 0 after the fix.
Test delta: none (ShopView tests stay 9; ui_scan is a scan, not a counted test). Acceptance unchanged: `<baseline>+9`, ui_scan 0.

Implementer decisions reviewed, all accepted: content width minus `ClipInset`; hero ribbon on the card's top-right; OneTime tinted Red (never shares a tab with BestValue); perk 2 lines desktop (fits `perk=32`) / 1 truncated compact; `ShineBand` overlay (ZIndex 9) carrying the `UIGradient "Shine"`; ListWell + corner wells; Soon cards always shown; `close()` clears rows and `render()` returns early while hidden, provided `open()` sets `panel.Visible = true` before it calls `render()`.
