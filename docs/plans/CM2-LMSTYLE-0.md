# CM2-LMSTYLE-0 — Shared Lot Manager tab layout from the Tree Supplier

Written by: `planner` (Opus 5.5). Pipeline: `cm2-task`.
Rule: all decided; if something is missing, stop and report.

## Goal
The Tree Supplier's layout pieces (action row, banner, cards with stepper rows, summary column or bar, info card, font sizes) move into a shared client module plus generic layout maths for LMSTYLE-a/-b/-c. No visible change.

## Source of truth
DECISION_LOG 2026-12-02 "Lot Manager tabs in the Tree Supplier style"; backlog CM2-LMSTYLE-0 and "Rules for all LMSTYLE parts"; builds on CM2-UIREF-LMb, LMFIX f1fa3dc, UICENTER c070780.

**Planner ruling:** headless tests load only `src/shared`/`src/server`, so the pure maths goes into `src/shared/UiTheme.lua` (home of the Supplier maths). Ticket (b) means "no server, remote, money or save change"; `UiTheme.lua` is the one allowed file outside `src/client`/`tests`.

## Implementer tier
Tier: M. Reason: multi-module refactor of a 1000-line tab that must not change visually; no save, money or remote change.

## Skill checks
- roblox-gui: layout from measured page size (`UiKit.contentWidth`, `page.AbsoluteSize`), as today.
- roblox-gui: requests, payloads, busy flags and error keys stay exactly as today.
- roblox-gui: the layout hook (`UiKit.onLayout` + AbsoluteSize signal) connects once per tab, as today.
- roblox-luau-patterns: `--!strict`; exported result types; no globals.
- roblox-localization: no new player text; builders take localized strings.
- collaboration-mode: done = checks PASS, Studio readings queued; never claim a Studio run.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | 4 generic layout functions; `supplier*` become wrappers |
| `src/client/LotManagerTabs/TabLayout.lua` | New | Instance builders and apply functions |
| `src/client/LotManagerTabs/SupplierTab.lua` | Change | Builds and lays out through TabLayout |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 2 tests |
| `tests/headless/run.luau` | Change | 1 source check |

## Data and config
No config, schema or localization change.

## Steps
1. **UiTheme generic maths.** Bodies move unchanged; only names and these parameters change.

| New function | From | Parameter change | Field renames (generic ← old) |
|---|---|---|---|
| `tabFrameLayout(m, W, H, withSummary: boolean, actionCount: number): TabFrameLayout` | `supplierCentreLayout` | `withSummary` = `not sellView` | `actions: {Box}` ← modeBuy/modeSell; `pill` ← refresh; `summary` ← order; `barPrimary` ← barPlace; `barSecondary` ← barClear; new `barTotalSize = if m.compact then 16 else 20` |
| `tabListLayout(m, LW, withBanner: boolean, rowsPerCard: number, cards: number): TabListLayout` | `supplierListLayout` | `cardHeight = header + rowsPerCard * rowPitch + pad` | `banner/bannerButton/bannerText` ← recommend/recButton/recText; `tag` ← rarity; new `stepSize = wide and 24 or 17`, `qtySize = wide and 20 or 15`, `bannerTextMax = wide and 22 or 15` |
| `tabRowLayout(RW, wide: boolean, withExtra: boolean, withArrow: boolean): TabRowLayout` | `supplierSizeRowLayout` | sell box if `withExtra`, arrow if `withArrow` | `extra` ← sell |
| `tabSummaryLayout(m, OW, OH): TabSummaryLayout` | `supplierOrderLayout` | none | `primary` ← placeOrder; `secondary` ← clear |

   Action width: `mw = math.min(if big then 240 else 160, math.floor((L - 68 - rw - (actionCount - 2) * 8) / actionCount))`; `actions[i] = box((i - 1) * (mw + 8), off, mw, 44)` (actionCount 2 gives today's numbers). Export the 4 types. The old functions keep signatures and types and return the old field names copied from the generic result (`supplierCentreLayout` → `tabFrameLayout(m, W, H, not sellView, 2)`; `supplierListLayout` → `tabListLayout(m, LW, not sellView, 3, cards)`; `supplierSizeRowLayout(RW, sellView, wide)` → `tabRowLayout(RW, wide, sellView, not sellView)`; `supplierOrderLayout` → `tabSummaryLayout`). Existing tests stay unchanged.

2. **`TabLayout.lua`** (`--!strict`; requires `UiKit` via `script.Parent.Parent:WaitForChild("UiKit")`, `UiTheme` via `ReplicatedStorage.Shared`). Constants `INFO_TEXT_MIN = 10`, `INFO_CARD_Z = 5` move here from SupplierTab. Builder bodies are today's SupplierTab lines moved verbatim (same class, name, properties, parent, creation order):

| Function | Moves SupplierTab lines | Returns |
|---|---|---|
| `place(item: GuiObject, placed: UiTheme.Box)` | 317-320 | |
| `header(page, actions: {{name: string, text: string}}, pillName, infoName, statusName, listName): Header` | 134-159 | `{actions: {TextButton}, pill, info, status, list}` |
| `banner(list, name, textName, buttonName, buttonText): Banner` | 162-179 | `{frame, text, button, limit}` |
| `card(list, name, title, tagText): CardParts` | 188-199 | `{frame, name, tag}` |
| `stepperRow(card: Frame, name, title, maxText, extraName): StepperRow` | 204-246 (order: frame, well, qty, name, info, minus, plus, max, extra) | `{frame, well, qty, name, info, minus, plus, max, extra}` |
| `summary(page, spec: SummarySpec): Summary` | 261-291 | `{frame, title, lines, count, total, secondary, primary, recentTitle, recent: {TextLabel}}` |
| `infoCard(page, name, textName): InfoCard` | 294-315 | `{frame, text, limit}` |
| `applyHeader(h: Header, f: UiTheme.TabFrameLayout, info: InfoCard)` | 656-666 | |
| `applySummary(s: Summary, f: TabFrameLayout, m: UiTheme.Metrics, showButtons: boolean): boolean` | 675-724 (uses `f.barTotalSize`); returns recentInColumn | boolean |
| `listWidth(h: Header, f: TabFrameLayout): number` | 727-728 | number |
| `applyBanner(b: Banner, l: TabListLayout, textSize: number)` | 742-750; `b.frame.Visible = l.banner ~= nil` | |
| `applyCard(c: CardParts, l: TabListLayout, index, listWidth, textSize)` | 752-757 | |
| `applyRow(r: StepperRow, rl: TabRowLayout, l: TabListLayout, rowIndex, rowWidth, textSize)` | 761-763, 768-790 (no picture; `l.stepSize`, `l.qtySize`) | |
| `onLayout(page: ScrollingFrame, apply: (UiTheme.Metrics) -> ())` | 822-830; fallback `apply(UiTheme.metrics(1920, 1080))` | |

   `SummarySpec = {frameName, titleName, titleText, titleIcon, linesName, countName, totalName, secondaryName, secondaryText, primaryName, primaryText, recentTitleName, recentTitleText, recentPrefix, recentCount}`. Card keeps `setCardKind(cardFrame, "card")`. Export all result types.

3. **SupplierTab.** Pass today's instance names, localized texts, icon and counts unchanged to the builders (e.g. `ModeBuy`, `SupplierList`, `Recommend`, `"Card_" .. speciesId`, `"Row_" .. speciesId .. "_" .. sizeId`, extra name `Sell`, `OrderColumn`, `OrderTrees`, `RecentOrder` prefix with `GameConfig.Supplier.RecentOrders`, `InfoCard`). Keep the creation order: header, banner, cards and rows, summary, info card. `Row` and `Card` types gain `parts` (the TabLayout result) and keep their fields pointing at the same instances (`sell = parts.extra`, `rarity = parts.tag`). `renderView` calls `tabFrameLayout(metrics, width, height, buy, 2)`, `applyHeader`, `applySummary(…, buy)`, `listWidth`, `tabListLayout(metrics, listWidth, buy, #GameConfig.SizeIds, #shownCards)`, `applyBanner`, `applyCard`, `tabRowLayout(rowWidth, l.wide, not buy, buy)`, `applyRow`, then `ensurePicture`/picture place, `renderBuyRow(row, rl.arrow)`/`renderSellRow` as today. Mode fills, icons (667-672), card visibility, sell-qty reset, canvas height and all request/cart/sell/info/order logic stay in SupplierTab. No `UiTheme.supplier*` call remains in SupplierTab.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `UiTheme_Test.lua` | `tab layout equals the supplier layout (CM2-LMSTYLE-0)` | for every `supplierScreens()` size via `supplierPage`, both views: each generic box/number equals the old-name field of the `supplier*` wrapper (frame, list with 4 cards, row, summary when present) |
| `UiTheme_Test.lua` | `tab layout pins the supplier numbers (CM2-LMSTYLE-0)` | buy view, values measured before the refactor (below) |
| `run.luau` | `client > SupplierTab builds through TabLayout (CM2-LMSTYLE-0)` | SupplierTab source contains `WaitForChild("TabLayout")`, no `UiTheme.supplier`; TabLayout source contains `UiTheme.tabFrameLayout` and `UiTheme.tabRowLayout` |

Pins (page W x H from `supplierPage`):
| Screen | Page | actions[1], [2] | pill | info | status | list | summary | textSize, barTotalSize |
|---|---|---|---|---|---|---|---|---|
| 1565x730 | 1239x610 | (0,6,240,44), (248,6,240,44) | (631,6,160,44) | (799,6,44,44) | (0,60,843,20) | (0,84,843,526) | (859,0,380,610) | 15, 20 |
| 844x390 | 736x296 | (0,0,160,44), (168,0,160,44) | (392,0,84,44) | (484,0,44,44) | (0,48,528,20) | (0,72,528,224) | (536,0,200,296) | 14, 16 |

| Screen | LW | banner / button | cardHeight, cardPitch, nameSize, stepSize, qtySize, bannerTextMax | row (RW): minus, qty, plus, max | summary title, primary; sizes |
|---|---|---|---|---|---|
| 1565x730 | 821 | (0,0,821,100) / (549,14,260,72) | 332, 344, 22, 24, 20, 22 | 797: (475,12,60,60), (543,12,74,60), (625,12,60,60), (693,12,96,60) | (20,20,340,44), (20,392,340,72); 22/32/22 |
| 844x390 | 506 | (0,0,506,52) / (382,4,118,44) | 202, 210, 15, 17, 15, 15 | 494: (290,4,44,44), (338,4,44,44), (386,4,44,44), (434,4,56,44) | (8,8,184,24), (8,244,184,44); 15/20/15 |

Sell view 1565x730 row extra (RW 1193): (1065,12,120,60).

## Playtest (Studio, via playtester)
Queue in "Studio-Test ausstehend" (client UI refactor; PC-22/PC-14 open). Steps:
1. Desktop 1565x730, phone 844x390 and 667x317: `openmanager "Supplier"`, screenshot buy, sell and "i" views → same look as before.
2. Add 1 Douglas Fir Medium with +, `OrderTrees` → toast "Order placed", cash drops once.

## Acceptance
- Checks: `lune run tools/check.luau` PASS, expected `1090/1090` (1087 + 3); `ui_scan` 0.
- Ticket (a): SupplierTab builds through TabLayout; all existing Supplier, UIREF-LMb and LMFIX tests PASS unchanged; the pins hold at 1565x730 and 844x390.
- Ticket (b) with the ruling above: diff only in the 5 files listed.

## Out of scope
LMSTYLE-a/-b/-c, CM2-LMTABS, any visual, text, server or remote change.
