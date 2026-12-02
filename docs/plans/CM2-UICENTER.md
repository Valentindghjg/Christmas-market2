# CM2-UICENTER — Centred windows and HUD column anchors

Written by: `planner` (Opus 5.5, medium). Implemented by: `implementer-high`. Playtested by: `playtester`. Reviewed and committed by: `reviewer`. Pipeline: skill `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Windows centred on both axes; tile column vertically centred on the left; pills in the top-right corner (top margin = right margin); pill values never clip.

## Source of truth
- DECISION_LOG 2026-12-02 "centred windows, HUD anchors, Batch 5 art" (owner points and planner rulings).
- Backlog CM2-UICENTER (a)–(e); screenshots `docs/art/owner-feedback/2026-12-02/02_*`, `03_*`. A5 (`hudHiddenBy`): windows need not clear the HUD row.

## Implementer tier
Tier: M. Reason: client layout math across UiTheme, UiController and many tests; no save, money or remote change.

## Skill checks
- roblox-gui: guis stay on `CoreUISafeInsets`. Only the pill stack may draw above the gui top, and only inside the free `GuiService.TopbarInset` span (HUDSIGN, `onScreen`).
- roblox-gui: keep the `UiKit.onLayout` re-layout on `AbsoluteSize`/`TopbarInset`.
- roblox-gui: reflow, never shrink: text never goes below `HudTextMin` 12. If a pill title does not fit, hide it.
- roblox-gui/input: 96 px thumbstick reserve clear; tap areas ≥ 44x44, no overlap, in the gui (UIHALF).
- roblox-localization: no new keys; titles hide by the localized text width; K/M/B is number formatting (`AutoLocalize = false` kept).

## Files
| File | Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | `dialogLayout`, `hudLayout` (pills, manager), `tileColumnLayout`, `HudPills`/`HudTiles` keys, `Dialogs` flags, new `hudTextWidth`, `shortCount`, `pillTextLayout`, `DialogSpec.plaque`, `supplierCentreLayout` stack threshold (step 11) |
| `src/client/UiController.client.lua` | Change | `layoutPill` uses `pillTextLayout`; reputation text uses `shortCount` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 6 new tests; update the expected values listed below and the two supplier tests (step 11) |

UiKit, LotManager, panels and `computerTrayLayout` stay unchanged.

## Data and config (PROVISIONAL unless noted)
- Delete `HudTiles.*.topScale` and `HudPills.*.top`.
- New `HudPills.regular.textRight = 10` and `HudPills.compact.textRight = 6` (value clear of the art rim, screenshot 03).
- New `HudPills.regular.valueWidth = 38` and `HudPills.compact.valueWidth = 38`: the Reputation value box (5 wide glyphs at 12 px).
- New `HudPills.titleGap = 4`.
- New `HudPills.glyph = { wide = 0.62, narrow = 0.3 }` (em factors for FredokaOne; narrow means space, `.`, `,`, `:`, `'` and U+00B7).
- Pill widths stay 160/128 (UIHALF caps).
- `DialogSpec` gets `plaque: boolean?`. Set `plaque = true` in `Dialogs` Picker, Team, Shop, Finder, Quests, Advent, Event and Music (they straddle a plaque); not DeleteConfirm.

## Steps
1. `UiTheme.dialogLayout`, desktop branch only (the compact branch is unchanged; it is already centred):
   - `over = if spec.plaque then Festive.plaqueOverhang else 0`
   - `w = min(spec.maxWidth, floor(W*widthScale), W - 2*margin)`
   - `h = min(spec.maxHeight, floor(H*heightScale), H - 2*margin - over)`
   - `frame = box(floor((W-w)/2), over + floor((H-over-h)/2), w, h)`
   - Drop the HUD-row clamp and the bottom trim.
2. `hudLayout`, desktop manager: `w = min(W - 2*margin, MANAGER_MAX_WIDTH)`, `h = min(H - 2*margin, MANAGER_MAX_HEIGHT)`, `manager = box(floor((W-w)/2), floor((H-h)/2), w, h)`. Phones are unchanged (`margin` box).
3. `hudLayout`, pills:
   - `x = W - p.right - p.width`
   - `raised = m.topbar.rise > 0 and x >= m.topbar.left + GAP and x + p.width <= m.topbar.right`
   - `y = if raised then p.right - m.topbar.rise else p.right`
4. `tileColumnLayout`: `centred = floor((m.height - m.topbar.rise - height) / 2)`. Then `top = max(m.margin + over, min(centred, m.height - m.margin - reserve - height - over))`, with `reserve`, `over` and the rest as today.
5. New `UiTheme.hudTextWidth(text: string, size: number): number`:
   - Iterate with `utf8.codes`.
   - Add `size*glyph.narrow` for narrow code points and `size*glyph.wide` for all others.
   - Return `math.ceil` of the sum.
6. New `UiTheme.shortCount(n: number): string`:
   - Treat NaN, ±inf and negatives as 0, then `v = floor(n)`.
   - `v < 1e5` → `"%d"`
   - `v < 1e6` → `floor(v/1e3) .. "K"`
   - `v < 1e7` → `string.format("%.1fM", floor(v/1e5)/10)`
   - `v < 1e9` → `floor(v/1e6) .. "M"`
   - otherwise → `floor(v/1e9) .. "B"`
7. New `export type PillText = { title: Box?, value: Box, valueMax: number }` and `UiTheme.pillTextLayout(m: Metrics, id: string, pill: Box, titleText: string?): PillText` (boxes relative to the pill).
   - Setup: `p = hudPills(m)`, `badge = if id=="Cash" then p.badge else p.rowBadge`, `pad = (pill.h - badge)//2`, `left = 2*pad + badge`, `right = pill.w - p.textRight`.
   - Cash: `value = box(left, 0, right-left, pill.h)`, `valueMax = p.cashText`.
   - Day: the same value box, `valueMax = p.valueText`.
   - Reputation: `value = box(right - p.valueWidth, 0, p.valueWidth, pill.h)`, `titleBox = box(left, 0, value.x - titleGap - left, pill.h)`, `valueMax = p.valueText`.
   - Lot: `tagW = floor(pill.w*0.38)`, `value = box(pill.w - pad - tagW, pad, tagW, pill.h - 2*pad)`, `titleBox = box(left, 0, value.x - pad - left, pill.h)`, `valueMax = p.labelText`.
   - `title = titleBox` only when `titleText ~= nil and hudTextWidth(titleText, HudTextMin) <= titleBox.w`, else nil.
   - Reputation with `title == nil`: `value = box(left, 0, right-left, pill.h)`.
8. `UiController.layoutPill(id, placed, m)`:
   - `local t = UiTheme.pillTextLayout(m, id, placed, if pill.title then pill.title.Text else nil)`.
   - Place the value label (`cashLabel`, `reputationLabel`, `dayLabel` or `lotStatusLabel`) at `t.value` with `PillSize.MaxTextSize = t.valueMax`. `lotStatusLabel` gets `AnchorPoint (0,0)`; its open-dot code is unchanged.
   - When `pill.title` exists: `pill.title.Visible = t.title ~= nil`; place it at `t.title` with MaxTextSize `p.labelText`.
9. `UiController` reputation line: `reputationLabel.Text = UiTheme.shortCount(summary.reputation)`.
10. Existing tests whose expectations encode the old anchoring (`topScale`, `p.top`, the HUD-row dialog clamp, the rail-shifted manager): update to the values below; any other failing test: stop and report.
    - "HUD follows #s3": column `24,474,134,132`, hud `1740,20,160,153`.
    - "phone HUD follows #p3": column `10,134,92,122`, hud `708,8,128,95`.
    - "Lot Manager follows the mockup": manager `160,55,1600,912` at 1920x1022 and `12,12,936,518` at 960x542. The inner boxes are unchanged.
11. Amendment (2026-12-02, after the step-10 stop). The centred manager widens the Supplier page on tablets (page W 698 at 1024x710, 634 at 960x542; before: 542, 478, both stacked). Ruling: option (a), big-only. Options (b) and (c) are rejected: (b) leaves the compact size rows with `nameLine.w` 0 (they need RW ≥ 356, so L ≥ 390), and (c) would put the big `supplierOrderLayout` into 200 px. Not CM2-LMFIX scope.
    - `supplierCentreLayout`: `local stacked = W < (if big then 786 else 600)`. 786 = 380 column + 16 gap + 390 list. Phones are unchanged (compact L = W − 208 ≥ 434).
    - Update the comment above it: "below 600 px (phones) or 786 px (big screens) it becomes a bottom bar".
    - Results: 1024x710, 1024x652 and 960x542 stay stacked as before; their stacked list is wide at LW 676 (row RW 652 ≥ 610 for sell) and compact at LW 612. 1280x720 (W 954) and larger keep the column.
    - Test "supplier centre fits every screen": replace `elseif W < 600 then` with `elseif W < (if m.compact then 600 else 786) then`. At the end, add: `supplierPage({1024, 710})` buy view → `bar ~= nil`; `supplierPage({1112, 768})` gives `W == 786`, and the buy view has `order ~= nil` and `list.w == 390`.
    - Test "supplier size rows fit both views": no change; it passes with the new threshold. If it still fails, stop and report.
    - No new tests, so the count stays 1057.

## Tests (headless)
Test sizes (gui px):
- Desktop D: 1565x672, 1024x652, 1920x1022.
- Phones P: 844x390 plus every size in `PHONES`.
- Each size runs without a topbar and with one: `{rise=58, left=160, right=w}` on desktop, `{rise=44, left=160, right=w}` on phones.
- Column shapes: `{S,S,W,S,S}`, `{S,S,W,S}`, `{S,S,W}`.

| File | Test | Asserts |
|---|---|---|
| UiTheme_Test | windows are centred (CM2-UICENTER) | For the manager and every `Dialogs` spec on D and P: window box = frame grown up by `plaqueOverhang` when desktop and `spec.plaque`. \|top−bottom\| ≤ 8, \|left−right\| ≤ 8, all four gaps ≥ `m.margin`. `plaque == true` for all specs except DeleteConfirm. |
| UiTheme_Test | tile column centred (CM2-UICENTER) | For every shape set and case: `column.x == HudTiles.left`. Desktop: \|top + rise + h/2 − (H + rise)/2\| ≤ 8. Phones: the same, or `top == H − margin − 96 − h − over` when `centred` is larger. Column hit boxes stay above `H − margin − 96` on phones. |
| UiTheme_Test | pills in the top-right corner (CM2-UICENTER) | `hud.x + hud.w == W − p.right` in every case. With a topbar: `hud.y + rise == p.right` and `UiTheme.onScreen(gui, topbar, hud, 0)`. Without one: `hud.y == p.right`. Negative cases at 1565x672 (`right = w − 40`; `left = hud.x`): `hud.y == p.right`. |
| UiTheme_Test | pill texts fit (CM2-UICENTER) | D and P, English titles: `hudTextWidth(v, 12) <= value.w` for Cash `"$99,999,999"`, Reputation `shortCount(9999999)` and `"99999"`, Day `"Day 999 · 23:59"`, and Lot "Closed", "Paused" and "Open". The value lies inside `0..pill.w − textRight` (Lot: `pill.w − pad`); a shown title fits and clears the value; the regular Reputation title shows. |
| UiTheme_Test | shortCount (CM2-UICENTER) | 0→"0", 25549→"25549", 99999→"99999", 100000→"100K", 999999→"999K", 1e6→"1.0M", 9999999→"9.9M", 1e7→"10M", 999999999→"999M", 1e9→"1B", -5→"0", 0/0→"0" |
| UiTheme_Test | hudTextWidth (CM2-UICENTER) | `("", 12) == 0`, `("99999", 12) == 38`, `("Day 999 · 23:59", 12) == 93`, `(" ", 10) == 3` |

## Playtest (Studio, via playtester)
Studio now: no (layout only, not the milestone's last task; PC-22 blocks desktop readings). The reviewer queues U1 and U2 in "Studio-Test ausstehend".
1. U1 (desktop, after PC-22): open the Lot Manager, then Quests, then Advent.
   - Read the `AbsolutePosition`/`AbsoluteSize` of the `LotManager` frame, `QuestPanel`, `AdventPanel` (plus `TitlePlaque`), `HudRailUI/Rail` and `ChristmasMarketUI/Hud`, and the ScreenGui's `AbsolutePosition`/`AbsoluteSize`.
   - Compute (a)–(c): window gaps ≤ 8 px apart; the column centre Y is within 8 px of viewport/2; the pill screen top is 20 ±4 px.
   - The `TextBounds` of `CashLabel`, `ReputationLabel` and `DayLabel` lie inside their pills.
   - `probe ""` returns 0. Compare screenshots with 02 and 03. `runPlaytest {mode="smoke"}` PASS.
2. U2 (phone, with PC-14 / CM2-UIP): the same readings at 844x390 and 667x317.

## Acceptance
- Checks: `lune run tools/check.luau` PASS, tests `1057/1057` (1051 + 6). `lune run tests/tools/ui_scan.luau` 0 hits.
- Backlog (a)–(d) headless: new tests plus the unchanged UIHALF, toast, tutorial bar, mini card, offer, storm banner and sign detail tests. (e) is queued (U1/U2).

## Out of scope
CM2-LMFIX (manager cash, tabs, loading), CM2-PCMENU (tray), CM2-ADVTILE (snow caps, art), pill sizes, Lot tag art, phone Studio readings.
