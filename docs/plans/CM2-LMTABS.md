# CM2-LMTABS — Catalog and Analytics tiles in the Lot Manager

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
All six reference tiles again, read-only and client-side: Catalog (4 species: picture, server price, count in storage) and Analytics (6 number cards from `Company.GetSummary`). CM2-35b and CM2-32/33 extend them later.

## Source of truth
BACKLOG_LATER "CM2-LMTABS"; REFERENCE_GAME_LIVE_TEST §4 (OBSERVED order, §4.6 card names); PRODUCT_SPEC "Kid-simple UI"; DECISION_LOG LMSTYLE.

## Implementer tier
Tier: M. Reason: new client tabs, shared view and layout function across modules, 6-tab test re-base; no save, money or remote change.

## Skill checks
- gui: phone first; no overlap, clipping or truncation; the phone tab column may scroll (`revealSelected` keeps the chosen tab visible).
- gui: show server state only and send no request. A missing or partial summary never errors. Cells are pooled by id, and one layout function places them.
- input: tab tiles stay at least 44 px.
- localization: player text only through keys, en and de, at most 3 words.
- luau: `--!strict`; every summary field is read nil-safe.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/LotStatsView.lua` | New | Pure grid texts |
| `src/client/LotManagerTabs/StatGrid.lua` | New | Title plus a card grid (TabHandle) |
| `src/client/LotManagerTabs/CatalogTab.lua`, `AnalyticsTab.lua` | New | Thin wrappers |
| `src/shared/UiTheme.lua` | Change | 6 tabs; `statGridLayout`; drop the "return in CM2-LMTABS" comment |
| `src/shared/Localization.lua` | Change | 11 keys, en and de |
| `tests/studio/Cases/LotStatsView_Test.lua` | New | View tests |
| `tests/studio/Cases/UiTheme_Test.lua`, `Localization_Test.lua`, `tests/headless/run.luau` | Change | Re-base and new tests |

## Data and config
**Tabs.** `UiTheme.LotManagerTabs` keeps the OBSERVED order of §4: Supplier, Catalog, Pricing, Employees, Land, Analytics. New: `{ id = "Catalog", labelKey = "catalog", module = "CatalogTab", icon = "catalog" }` and the same for `Analytics`/`analytics`/`AnalyticsTab` (keys and icons exist).

**Keys** (en / de):
| Key | en | de |
|---|---|---|
| lmCatalogTitle | Your trees | Deine Bäume |
| lmCatalogStock | %d in stock | %d auf Lager |
| lmStatsDay | Day %d | Tag %d |
| lmStatsOnLot | Trees on lot | Bäume am Platz |
| lmStatsSold | Trees sold | Verkaufte Bäume |
| lmStatsAvgPrice | Avg price | Ø Preis |
| lmStatsRevenue | Total revenue | Umsatz gesamt |
| lmStatsSpent | Supplier spending | Ausgaben Lieferant |
| lmStatsWalkedOut | Walked out | Ohne Kauf gegangen |
| lmStatsNone | — | — |
| lmStatsLoading | Loading... | Lädt ... |

**Grid values** (PROVISIONAL, desktop/compact): gap 12/8, titleH 40/28, cellH 120/80, pad 12/8, iconPx 56/40, labelH 24/18, valueH 40/28, noteH 24/18, textSize 18/14, valueSize 30/22, titleSize 24/18.

## Steps
1. **`LotStatsView`** (requires `GameConfig`, `Inventory`, `UiTheme`). Types: `Format = (key: string, ...any) -> string`; `Cell = { id, icon, label, value, note: string }`; `Grid = { title: string, cells: { Cell }, empty: string? }`. Helpers: `num(v)` = finite number (not NaN); money = `format("hudCash", UiTheme.formatMoney(v))`; count = `UiTheme.formatMoney(v)`; a value failing `num` shows `format("lmStatsNone")`.
   - `catalog(summary: any, format: Format): Grid`: title `lmCatalogTitle`. A non-table summary gives no cells and `empty = format("lmStatsLoading")`. Else one cell per `GameConfig.SpeciesOrder` id with a `GameConfig.Trees` entry: `icon = UiTheme.SpeciesIcons[id] or "tree"`, `label = displayName`, `value` = money of `mediumPrice` of the `summary.pricing.species` entry with that `speciesId`, `note = format("lmCatalogStock", n)` with `n` = floored sum of `summary.stock[Inventory.key(id, size)]` over `GameConfig.SizeIds` (non-numbers and negatives count 0).
   - `analytics(summary: any, format: Format): Grid`: title `format("lmStatsDay", summary.day)` if `num(summary.day)`, else `format("analytics")`. A non-table summary or non-table `summary.analytics` (`a`) gives no cells and `empty = Loading`. Else 6 cells in this order, `note = ""`:

     | id | icon | label | value |
     |---|---|---|---|
     | onLot | tree | lmStatsOnLot | count `summary.placementCount` |
     | sold | analytics | lmStatsSold | count `a.sales` |
     | avgPrice | pricing | lmStatsAvgPrice | money `a.averageSale` |
     | revenue | cash | lmStatsRevenue | money `a.revenue` |
     | spent | supplier | lmStatsSpent | money `a.spent` |
     | walkedOut | team | lmStatsWalkedOut | count `a.walkedOutCustomers` |

2. **`UiTheme.statGridLayout(m: Metrics, W: number, count: number): StatGridLayout`** beside `tabSummaryLayout`; exported type `{ title, empty: Box, cells: { Box }, icon, label, value, note: Box, height, textSize, valueSize, titleSize: number }`.
   - `title = box(0, 0, W, titleH)`; `empty = box(0, titleH + gap, W, cellH)`; `columns = W >= 900 and 3 or W >= 420 and 2 or 1`; `cellW = max(0, floor((W - (columns - 1) * gap) / columns))`.
   - Cell i = `box(col * (cellW + gap), titleH + gap + row * (cellH + gap), cellW, cellH)`, `col = (i - 1) % columns`, `row = (i - 1) // columns`.
   - In-cell boxes: `icon = box(pad, (cellH - iconPx) // 2, iconPx, iconPx)`; `textX = 2 * pad + iconPx`, `textW = max(0, cellW - textX - pad)`; `label = box(textX, pad, textW, labelH)`; `value = box(textX, pad + labelH, textW, valueH)`; `note = box(textX, pad + labelH + valueH, textW, noteH)`.
   - `height` = bottom of the last cell, or `titleH + gap + cellH` when `count == 0`.
3. **`StatGrid.create(page: ScrollingFrame, build: (summary: any?, format) -> Grid): TabHandle`**:
   - `Title` label (Title font, `titleSize`); `Empty` label (Muted, centred, shown only when `grid.empty`); pooled `Cell_<id>` Frames (gone ids destroyed; `setCardKind(frame, "card")`, corner `CornerRadius.Panel`), each with an `Icon` badge `UiKit.iconBadge(cell, icon, px, "PineTint", "Pine")` (rebuilt only when icon or px changes) and `Label`, `Value` (Title font), `Note` (Muted, hidden when empty) labels, all `TextScaled` with a UITextSizeConstraint Min 10, Max `textSize` (`valueSize` for `Value`).
   - `render(summary)` stores `build(summary, UiKit.localizedFormat)` (nil included) and lays out. Layout via `TabLayout.onLayout(page, fn(m))`: `W = floor(UiKit.contentWidth(page))`, place from `UiTheme.statGridLayout(m, W, #cells)`, `page.CanvasSize = UDim2.fromOffset(0, height)`. No `shown`.
4. **CatalogTab and AnalyticsTab** (`--!strict`): each returns `{ create = function(page, _context) return StatGrid.create(page, LotStatsView.catalog) end }`, with `.analytics` for AnalyticsTab.
5. Add the 11 keys to `Localization.lua`, en and de.

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| LotStatsView_Test | catalog shows price and stock | `PricingService.summary` with DouglasFir `mediumPrice` 146 and stock `{["DouglasFir:Small"]=2,["DouglasFir:Large"]=3}` give 4 cells in order; cell 1 is "Douglas Fir", "$146", "5 in stock", icon `treedouglas` |
| LotStatsView_Test | catalog without data | a nil summary gives 0 cells and "Loading..."; with no pricing, the value is "—" and the note "0 in stock" |
| LotStatsView_Test | analytics cards | `AnalyticsService.summary` from customerVisits 5, sales 3, revenue 1234, spent 5000, walkedOutCustomers 2, plus placementCount 7 and day 2 give the title "Day 2" and the values 7, 3, $411, $1,234, $5,000, 2 |
| LotStatsView_Test | analytics without data | a nil summary or `analytics = nil` gives 0 cells and "Loading..."; a NaN field shows "—" |
| LotStatsView_Test | German | `de` gives "Tag 2" and "5 auf Lager" |
| UiTheme_Test | statGridLayout fits every screen | for each MATRIX body width with counts 4 and 6: cells inside W, no overlap, the in-cell boxes inside cellH, `height` = the last cell's bottom |
| UiTheme_Test | statGridLayout columns | W 1320 gives 3 columns, 640 gives 2, 400 gives 1; count 0 gives height = titleH + gap + cellH |
| run.luau | client > Catalog and Analytics tabs build through StatGrid (CM2-LMTABS) | both tab files contain `StatGrid.create(page, LotStatsView.`; StatGrid contains `UiTheme.statGridLayout(` and `TabLayout.onLayout(`; no file contains `context.request(` |

**Re-base** (change only these expectations):
- **Tab ids** (Localization_Test and UiTheme_Test "follows the mockup"): `"Supplier,Catalog,Pricing,Employees,Land,Analytics"`.
- **`lotManagerTabId("Catalog")`**: `"Catalog"`.
- **"tabs have icons"**: check `select(2, UiTheme.iconPieces(tab.icon))` in `UiAssets.Pieces`.
- **"fits the Lot Manager on every screen"**: falsy `tabScrolls` only when `not m.compact`.
- **Phone 844x390 tiles**: `expectBox(tab, 0, (index - 1) * 53, 52, 47)`, and `tabScrolls` stays falsy.
- **`LABEL_PREFIXES`**: add `"lmCatalog"` and `"lmStats"`.

If any other existing test fails, stop and report it.

## Playtest (Studio, via playtester)
Deferred to the batch (client-only, read-only): queue "LMTABS" in "Studio-Test ausstehend".
1. Save with at least 1 sale: hook `openmanager Catalog`, then `openmanager Analytics` → both `ok`; Catalog prices equal `summary.pricing`; Analytics values equal `analytics` (`sales`, `revenue`, `spent`, `walkedOutCustomers`, `averageSale`) and `placementCount`: 0 differences.
2. 1920x1022, 844x390, 667x317 (tab column scrolls, Analytics stays visible when selected): screenshots, UI probe 0.
3. Smoke run PASS.

## Acceptance
- `lune run tools/check.luau` PASS, `1311/1311` (1303 + 8).
- Both tiles in `UiTheme.LotManagerTabs` with own module and real summary content; en + de texts ≤ 3 words; no remote, save or server change.
- Studio (batch): steps 1–3 PASS, with desktop and phone screenshots and probe 0.

## Out of scope
Charts, best-sellers, appeal, per-day or per-species stats (CM2-35b); the decor catalog (CM2-32/33); any server or schema change.
