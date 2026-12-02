# CM2-LMFIX — Lot Manager cash pill, tab text, loading line, first card

Written by: `planner` (Opus 5.5, medium). Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
A compact cash pill (icon + value) in the Lot Manager header, a clean selected tab, no stale "loading…", and the Supplier list opening at its first card.

## Source of truth
Backlog CM2-LMFIX (a)–(e); DECISION_LOG 2026-12-02 "centred windows, HUD anchors, Batch 5 art"; screenshot `docs/art/owner-feedback/2026-12-02/02_…webp`; sizes as CM2-UICENTER (c070780).

Causes (found in the code):
- Cash: `ManagerCash` is a 220 px `Primary`-tinted TextLabel, value right-aligned at 16 px (the empty orange box).
- Tab: the selected fill `Primary` is in `LightTextFills`, so the proxy outlines DarkText with 1.5 px `TextStroke` (heavy look).
- Loading: `SupplierStatus` starts as "loading…" but `statusText = ""`; `render(summary)` clears only when `statusText == loading`, so with a summary present at first open it never clears.
- First card: the list's `CanvasPosition` is never reset, so it reopens mid-scroll with a card cut under the switch row; the boxes themselves do not overlap (test "supplier centre fits every screen").

## Implementer tier
Tier: M. Reason: client UI across UiTheme, LotManager and SupplierTab plus new layout math and tests. No save, money logic, remote or schema change (cash is display only).

## Skill checks
- roblox-gui: reflow, don't shrink. The cash text stays ≥ 60 % of the pill height. The pill width follows the text, and `TextScaled` + `UITextSizeConstraint` (min 12) is only the safety net.
- roblox-gui: boxes come from pure `UiTheme` functions, re-applied on `UiKit.onLayout` and on each cash text change.
- roblox-gui: check every element pair that shows together: status vs switch row vs list vs first card, and pill vs company vs close.
- roblox-gui: the cash value is `summary.cash` (server state), never computed on the client.
- roblox-input: tap areas unchanged (≥ 44 px), no new input.
- roblox-localization: no new keys; value stays `AutoLocalize = false`; pill width from the localized text.
- collaboration-mode: Studio readings are queued, never claimed.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `Colors.TabGold`, `ManagerCash`, `ManagerCashLayout` type, `managerCashLayout`, compact `cashWidth` 110 → 140 |
| `src/client/LotManager.lua` | Change | cash pill (Frame + badge + value), selected tab fill `TabGold` |
| `src/client/LotManagerTabs/SupplierTab.lua` | Change | status init/visibility, list scroll reset |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 3 new tests, phone cash/company boxes updated |

## Data and config (PROVISIONAL)
- `UiTheme.Colors.TabGold = { 240, 178, 52 }`, added after `Pine`. Comment: "CM2-LMFIX: mean of art_tab_gold (selected Lot Manager tab), flat fallback and contrast reference".
- `UiTheme.ManagerCash = { regular = { height = 36, padX = 8, badge = 28, gap = 6, text = 22 }, compact = { height = 26, padX = 4, badge = 18, gap = 4, text = 16 } }`, placed directly after `UiTheme.HudPills`.
  - $999,999,999: 200 ≤ 220 desktop, 139 ≤ 140 phone; text 22/36 = 61 %, 16/26 = 62 %.
- `managerLayout`: compact `cashWidth` 110 → 140. Desktop stays 220.

## Steps
1. **UiTheme.lua**
   - Export type `ManagerCashLayout = { pill: Box, badge: Box, value: Box, textSize: number }` beside `ManagerLayout`; after `managerLayout`:
     ```lua
     -- CM2-LMFIX: the cash pill hugs its text, right-aligned and centred in `slot`; badge/value relative to the pill.
     function UiTheme.managerCashLayout(m: Metrics, slot: Box, text: string): ManagerCashLayout
       c = if m.compact then ManagerCash.compact else ManagerCash.regular
       fixed = 2*c.padX + c.badge + c.gap
       w = math.min(slot.w, fixed + UiTheme.hudTextWidth(text, c.text))
       h = math.min(slot.h, c.height)
       pill = box(slot.x + slot.w - w, slot.y + (slot.h - h) // 2, w, h)
       badge = box(c.padX, (h - c.badge) // 2, c.badge, c.badge)
       value = box(c.padX + c.badge + c.gap, 0, math.max(0, w - fixed), h)
       return { pill = pill, badge = badge, value = value, textSize = c.text }
     ```
2. **LotManager.lua: the cash pill.** Replace lines 72–74 (`cashLabel` …) with:
   - `cashPill` = `Instance.new("Frame")`, Name `"ManagerCash"`, `BackgroundColor3 = colors.Row`, `BorderSizePixel = 0`, Parent `frame`, then `UiKit.card(cashPill)`.
   - `cashBadge = UiKit.iconBadge(cashPill, "cash", UiTheme.ManagerCash.regular.badge, "Gold")` with `AnchorPoint = (0, 0)`.
   - `cashLabel = UiKit.label(cashPill, "ManagerCashValue", "", UiTheme.ManagerCash.regular.text, true)` with `TextXAlignment = Left` and `TextScaled = true`. Give it a `UITextSizeConstraint` named `"CashSize"` (Max = the layout's `textSize`, Min = 12).
   - Locals `cashSlot: UiTheme.Box?`, `cashMetrics: UiTheme.Metrics?` and `local function layoutCash()`: when both are set, `managerCashLayout(cashMetrics, cashSlot, cashLabel.Text)` → `pill` to `cashPill`, `badge` to `cashBadge`, `value` to `cashLabel` (Position, Size), `textSize` to `TextSize` and `CashSize.MaxTextSize`.
   - `render`: text as today; only when it changed, set it and call `layoutCash()`.
   - In `applyLayout`, replace the `cashLabel` Position/Size/Visible lines with `cashSlot = layout.cash; cashMetrics = m; cashPill.Visible = true; layoutCash()`.
3. **LotManager.lua: tabs.** In `updateTabs`, change `if selected then colors.Primary else colors.Pine` to `if selected then colors.TabGold else colors.Pine`. Everything else stays. `TabGold` is not in `LightTextFills`, so `ensureProxy` drops the outline; `Pine` stays flat without one. Phone tabs stay icon-only (22a3c, mockup #p4), so the 12 px phone criterion does not apply.
4. **SupplierTab.lua: the status line.**
   - Create the label with `""` (line 147) and set `status.Visible = false` right after.
   - In `setStatus`, add `status.Visible = text ~= ""`.
   - `render(nil)` still shows "loading…"; the first summary now clears it.
5. **SupplierTab.lua: scroll reset.** Set `list.CanvasPosition = Vector2.zero` in three places:
   - in `setMode` inside the `mode ~= nextMode` branch, before `renderView()`;
   - in `render` in the `summary == nil` branch, before `renderView()`;
   - in the returned `shown` when `visible` is true.
6. Run `lune run tools/check.luau` and fix stylua/selene findings only.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| UiTheme_Test.lua | `manager cash pill hugs its value (CM2-LMFIX)` | (a) |
| UiTheme_Test.lua | `lot manager tab labels read (CM2-LMFIX)` | (b) |
| UiTheme_Test.lua | `supplier status and first card clear the switch row (CM2-LMFIX)` | (c)/(d) |
| UiTheme_Test.lua | `Lot Manager follows the mockup (CM2-UIREF-LM)` (edit) | `expectBox(phoneInner.cash, 626, 0, 140, 44)` and `expectBox(phoneInner.company, 196, 0, 424, 44)`. |

**(a) Cash pill.** Screens: 1920x1022, 1565x730, 844x390 and 667x317. Slot: `managerLayout(m, hudLayout(m,0).manager).cash`. Texts: "$0", "$4,473", "$999,999,999", "loading…". For each:
- Pill inside the slot, right edges equal.
- `pill.w == min(slot.w, fixed + hudTextWidth(text, textSize))`.
- For the three money texts:
  - `value.x + hudTextWidth ≤ pill.w - padX`;
  - `textSize ≥ 0.6 * pill.h`;
  - pill width − badge − text width ≤ 2·padX + gap, with padX ≤ 16 and gap ≤ 16;
  - the badge is inside the pill and does not overlap the value.
- `pill` does not overlap `company` or `close`.

**(b) Tab labels.**
- WCAG (CM2-43 formula): DarkText on TabGold ≥ 4.5 and Cream on Pine ≥ 4.5.
- `UiStyle.outlined("TabGold")` and `UiStyle.outlined("Pine")` are both false.
- `UiStyle.buttonSkin("Pine", { selected = false, disabled = false, pressed = false }) == nil`; `Fonts.Title.weight` ∈ Regular/Medium/SemiBold/Bold; `TextSize.Title ≥ 15`.
- For each tab, with `en` and `de` labels on 1920x1022: `Icon.pad + Icon.left + Icon.gap + hudTextWidth(label, TextSize.Title) + Icon.pad ≤ tabs[i].w`.

**(c)/(d) Status and first card.** For every `supplierScreens()` size and both views:
- `rowBottom` = max bottom of modeBuy, modeSell, refresh and info.
- `status.y ≥ rowBottom` and `status.y + status.h ≤ list.y`.
- With `sides = clipPadding(6)` and `LW = list.w - sides.left - sides.right`, the first card is the page box (`list.x + sides.left`, `list.y + sides.top + cardsTop`, `LW`, `cardHeight`) from `supplierListLayout(m, LW, sellView, 4)`.
- Its top is ≥ `list.y + sides.top`, and it overlaps none of the four row boxes or `status`.

## Playtest (Studio, via playtester)
Studio now: **no** (layout only, not a milestone's last task; PC-22 and PC-14 open). The reviewer queues L1 and L2 in "Studio-Test ausstehend".
1. **L1 (desktop, after PC-22):** run `openmanager ""` and wait for the Supplier tab with data.
   - Read `ManagerCash` AbsolutePosition/Size and `ManagerCashValue.TextBounds`. The text lies inside the pill minus 8 px on the sides, `TextBounds.Y ≥ 0.6 ×` pill height, and the pill's right edge sits 6 px left of the close button.
   - `SupplierStatus.Visible == false`.
   - At `SupplierList.CanvasPosition.Y == 0`, the first card's top is ≥ the list's top + ClipInset.
   - The selected `Tab_Supplier` has no `TextOutline` under its `KitText`.
   - Switch to Sell back and back, then close and reopen: `CanvasPosition.Y == 0` each time.
   - `probe ""` 0; screenshot vs 02; `runPlaytest {mode="smoke"}` PASS.
2. **L2 (phone, with PC-14 / CM2-UIP):** the same readings at 844x390 and 667x317.

## Acceptance
- Checks: `lune run tools/check.luau` PASS. Tests `1060/1060` (1057 + 3). `lune run tests/tools/ui_scan.luau` 0 hits.
- Backlog (a)–(d) proven headless by the tests above. The status-hidden reading and (e) are queued (L1/L2).

## Out of scope
CM2-PCMENU, CM2-LMTABS, new art, HUD pills, other tabs' status lines; `assets/` and the ONB6/BREAKART plans.
