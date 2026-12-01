# CM2-UIREF-LM — Lot Manager window in the reference structure (shell)

Planner (Opus 5.5), 2026-12-01; pipeline `cm2-task`. Everything below is decided; if something is missing, the implementer stops and reports.

**Split (M budget):** this plan = window shell, Accept (a), (c), (d) and (e) for shell/Pricing/Employees/Land keys. Supplier centre (b) and the rest of (e) = **CM2-UIREF-LMb**. Catalog and Analytics have no content: left out, filed as **CM2-LMTABS**.

## Goal
At the HQ computer one framed window: title plaque and company name top-left, cash and red X top-right, a left column of big tiles (Tree Supplier, Pricing, Employees, Land).

## Source of truth
Mockup `docs/ui-mockup/index.html` `#s4` (desktop) and `#p4` (phone, icon-only tiles); DECISION_LOG 2026-12-01 "UI v3 HTML mockup approved" (phone 98 % exception) and 2026-11-30 "UI structure follows the reference"; PRODUCT_SPEC kid-simple rules (labels ≤ 3 words). No owner decision open.

## Implementer tier
Tier: M. Reason: client UI in three modules plus re-pinned layout tests; no server, save, money, remote or order-validation change.

## Skill checks
- collaboration-mode: low-risk layout/copy; PROGRESS records the split and the left-out tiles.
- gui: phone first (844x390, 780x281); title, company, cash, close, tiles and body never overlap; touch targets ≥ 44x44.
- gui: create once, change `Text`/`Visible` only; cash is server state; `probe ""` 0; company text truncates.
- input: tiles and X keep `UiKit.onActivated`; no new bindings.
- localization: en and de together; `%` args keep order and count; company name is player text (`playerText` true).
- luau-types: `--!strict`; narrow `company: Box?`; no new `any`.

## Files
| File | Change |
|---|---|
| `src/shared/UiTheme.lua` | tab list, manager constants, `hudLayout` manager box, `managerLayout`, `ManagerLayout` type |
| `src/client/LotManager.lua` | header, tiles, `setCompany` |
| `src/client/UiController.client.lua` | `manager.setCompany` in `updateReady` |
| `src/shared/Localization.lua` | 11 keys (en, de) |
| `tests/studio/Cases/UiTheme_Test.lua`, `Localization_Test.lua` | see Tests |

## Data and config (`UiTheme.lua`)
- `UiTheme.LotManagerTabs` = Supplier (`tabSupplier`, `SupplierTab`, icon `supplier`), Pricing, Employees, Land (entries unchanged); Catalog and Analytics removed, comment `-- Catalog and Analytics return in CM2-LMTABS.`
- `MANAGER_MAX_WIDTH = 1600`, `MANAGER_MAX_HEIGHT = 912` (mockup `#s4`); `PHONE_TAB_WIDTH = 52` (mockup `#p4`). `PHONE_MANAGER_PADDING` 6 and `TAB_SCROLLBAR` 6 stay.

## Steps
1. **`hudLayout` manager box.** Desktop: `left = m.margin + m.railWidth + GAP`, `top = m.margin + HUD_HEIGHT + GAP` (no `plaqueOverhang`), `available = max(0, m.width - left - m.margin)`, `w = min(available, 1600)`, `h = min(m.height - top - m.margin, 912)`, `x = left + floor((available - w) / 2)`. Phone: `box(m.margin, m.margin, max(0, m.width - 2*m.margin), max(0, m.height - 2*m.margin))`; comment: owner 98 % exception.
2. **`managerLayout(m, manager)`**, `p` = 12 desktop / 6 phone, `cw = max(0, w - 2p)`, `ch = max(0, h - 2p)`, `n = #UiTheme.LotManagerTabs`. Header row y 0, height 44: `title = box(0, 0, T, 44)`, `close = box(cw - 44, 0, 44, 44)`, `cash = box(cw - 44 - G - C, 0, C, 44)`, company `x = T + G2`, `w = cash.x - G - x`; `company = nil` when `w < 120`. Desktop T 360 (`UiTheme.Festive.plaqueMaxWidth`), C 220, G 8, G2 16; phone T 190, C 110, G 6, G2 6. Column: desktop `tabBar = box(0, 56, 240, ch - 56)`, tile gap 12, `tileH = max(44, min(120, floor((tabBar.h - (n-1)*12) / n)))`, tile i `box(0, (i-1)*(tileH+12), 240, tileH)`, `body = box(256, 56, cw - 256, ch - 56)`. Phone: `tabBar = box(0, 50, 52, ch - 50)`, gap 6, `tileH = max(44, min(52, floor((tabBar.h - (n-1)*6) / n)))`, `tabScrolls = n*tileH + (n-1)*6 > tabBar.h`, tile width `52 - (scrolls ? TAB_SCROLLBAR : 0)`, tile i `box(0, (i-1)*(tileH+6), tw, tileH)`, `body = box(58, 50, cw - 58, ch - 50)`. Desktop `tabScrolls` uses the same formula with gap 12. Type `ManagerLayout`: `cash: Box` (always), new `company: Box?`; `header` stays `box(0, 0, cw, 44)`.
3. **`LotManager.lua`**:
   - `UiKit.headerBand(title, "lotmanager")` (no straddle; plaque hugs the text top-left).
   - New `local companyLabel = UiKit.label(frame, "ManagerCompany", "", UiTheme.TextSize.Title, true)`, `TextXAlignment.Left`, `TextTruncate.AtEnd`, `TextColor3 = colors.DarkText`; Visible = layout company ~= nil and text ~= "".
   - `cashLabel` placed at `layout.cash` on every screen (drop the nil branch).
   - Remove the `Indicator` frame, `indicatorTween`, `placeIndicator` and its calls. `revealSelected` stays.
   - `updateTabs`: per tile `UiKit.setFill(button, if selected then colors.Primary else colors.Pine)`, `UiKit.setSelected(button, selected)`, then `button.TextColor3 = if selected then colors.DarkText else colors.Cream`; `setIconAccent` as today.
   - `applyLayout` per tile: desktop `Text = UiKit.localized(tab.labelKey)`, `TextSize = UiTheme.TextSize.Title`, `UiKit.setIcon(button, tab.icon, "left", false)`, attribute `IconCenter` nil; phone `Text = ""`, `UiKit.setIcon(button, tab.icon, "left", true)`, `button:SetAttribute("IconCenter", true)`. No badge argument. Call `updateTabs(false)` at the end so colours survive a skin refresh.
   - `Manager` type and table: `setCompany: (text: string) -> ()` sets `companyLabel.Text` and re-applies its Visible rule.
4. **`UiController.client.lua` `updateReady`**: after `status.Text = company`, call `manager.setCompany(if ready then company else "")`.
5. **`Localization.lua`** (en / de, exact):

| Key | en | de |
|---|---|---|
| tabSupplier | Tree Supplier | Baumlieferant |
| lotManagerTabSoon | This part opens in a later update. | Dieser Bereich kommt in einem späteren Update. |
| lotManagerTabError | This tab could not open. Try again. | Bereich lässt sich nicht öffnen. Versuch es später. |
| landUnlockElfWorkshopSoon | Elf Workshop with a Lot Manager (soon) | Elfenwerkstatt mit Lot Manager (kommt bald) |
| landWorkshopLocked | Needs Mountain Chalet (HQ 4) and Lot Manager. | Braucht Bergchalet (HQ 4) und Lot Manager. |
| pricingRule | Medium price per tree. Small %d%%, large %d%%. | Mittelpreis pro Baum. Klein %d %%, groß %d %%. |
| pricingAutoHint | Auto pricing follows the typical price. | Automatische Preise folgen dem üblichen Preis. |
| pricingWholesaleTypical | Wholesale medium: $%d. Typical price: $%d. | Einkauf Mittel: %d $. Üblicher Preis: %d $. |
| pricingSentimentFair | Fair price. Most shoppers pay it gladly. | (unchanged) |
| staffCapacityFull | All slots taken. Upgrade your HQ. | Alle Stellen besetzt. Baue dein HQ aus. |
| staffNoWages | Staff cost once, when hired. No wages. | Personal kostet nur beim Einstellen. Kein Lohn. |

## Tests (headless)
| File | Test | Asserts |
|---|---|---|
| UiTheme_Test | new "Lot Manager follows the mockup (CM2-UIREF-LM)" | ids Supplier, Pricing, Employees, Land; 1920x1022: manager (238,94,1600,912), tabBar (0,56,240,832), tiles (0,(i-1)*132,240,120), body (256,56,1320,832), close (1532,0,44,44), cash (1304,0,220,44), company (376,0,920,44), `tabScrolls` false; 844x390: manager (8,8,828,374), tiles (0,(i-1)*58,52,52), body (58,50,758,312), cash (656,0,110,44), company (196,0,454,44) |
| UiTheme_Test | "desktop Lot Manager boxes unchanged (22a3c)" | delete; move its two `festiveOutset` lines into the new test |
| UiTheme_Test | "fits the Lot Manager on every screen" | `#inner.tabs == #LotManagerTabs`; `tabScrolls` false; tile w ≥ 44 phone / 88 desktop, h ≥ 44; cash non-nil, clear of title, close, company |
| UiTheme_Test | "phone Lot Manager fits 70 % x 80 % (22a3c)" | rename "... 98 % exception (UI v3)": manager = (mg, mg, W-2mg, H-2mg); drop the 70/80 % asserts; BASELINE and overlap checks stay (+ company); tile y = (i-1)*(h+6) |
| UiTheme_Test | small 780x281 pins | manager (8,8,764,265), body (58,50,694,203) |
| Localization_Test | kid-simple limits | `LABEL_KEYS` + `tabSupplier, pricing, employees, land, lotManagerTitle, lotManagerClose`; `DEFERRED` loses `land`, `lotManagerTab`, `pricing`, `staff`; comment for the rest: `-- CM2-UIREF-LMb (Supplier tab texts)` |

Other tests pinning an old manager/body box: update to the formula values. Expected count: base + 1 (982 → 983 if the base is 982).

## Playtest (Studio, via playtester)
Studio now (Accept (d)). Instance `230fae60-3e4c-464e-9e11-822d761af053`, place 92354134900807. Smoke run first.
0. **Stale-script check** (Rojo once left a stale script): in Edit, compare `#Source` with the disk byte count (`wc -c` and LF-only `tr -d '\r' < f | wc -c`) for `ReplicatedStorage.Shared.UiTheme`, `ReplicatedStorage.Shared.Localization`, `StarterPlayer.StarterPlayerScripts.Client.LotManager`, `…Client.UiController`, `ServerStorage.UnitTest.Cases.UiTheme_Test`, `…Cases.Localization_Test`. Mismatch: one `rojo serve default.project.json`, re-check; still stale → BLOCKED.
1. Walk to the HQ computer, open the Lot Manager from the tray (`LotManagerButton`) → `ChristmasMarketUI/LotManager` Visible; `Title` plaque top-left; `ManagerCompany.Text` == the save name; `ManagerCash.Text` == `$` + cash; 4 tiles `Tab_Supplier`, `Tab_Pricing`, `Tab_Employees`, `Tab_Land`, Supplier gold/selected, the others pine; no `Tab_Catalog`, `Tab_Analytics`, `TabBar/Indicator`. Screenshot.
2. Each tile shows its page as before; Supplier: add 1 tree, `OrderTrees` → recent order line, cash drops. X closes.
3. `probe ""` with the manager open → 0 problems.
4. Phone 844x390 (device emulator; else queue in "Studio-Test ausstehend", PC-14): icon-only tiles 52 px, window ≈ 98 %, probe 0, screenshot.

## Acceptance
- `lune run tools/check.luau` PASS (count above).
- Ticket (a) minus Catalog/Analytics, (c), (d) shell, (e) for the keys above; ordering unchanged (`Supplier.PlaceOrder`).

## Out of scope
Supplier centre and its keys (LMb); Catalog/Analytics (LMTABS); skins/icons (ICONS); HUD; any server change.
