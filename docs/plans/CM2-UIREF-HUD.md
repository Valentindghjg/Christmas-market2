# CM2-UIREF-HUD — HUD in the reference structure

`planner` (Opus 5.5), pipeline `cm2-task`. All decided; if anything is missing, stop and report.

## Goal
HUD like the reference: left tile column, top-right pills, bottom-centre Layout [L] tile.

## Source of truth
PRODUCT_SPEC and DECISION_LOG "UI structure follows the reference" (2); PRODUCT_SPEC "Kid-simple UI" (4); DECISION_LOG "UI v3 HTML mockup approved"; mockup `docs/ui-mockup/index.html` `#s3`, `#p3` (`#s4`: no HUD by the Lot Manager).

## Implementer tier
Tier: M. Reason: client layout over UiTheme, UiKit and five scripts, new pure layouts; no save, money or remote change.

## Skill checks
- gui: phone first; HUD parts, toast and tutorial bar never overlap; targets >= 44 px; pure `UiTheme` boxes; create once, toggle Visible; show server state only.
- input: `UiKit.onActivated`; L ignores `gameProcessed`, focused TextBox, held modal; key caps follow `PreferredInput` (`GetPropertyChangedSignal`), text `GetStringForKeyCode` (else `key.Name`).
- localization: en + de keys within the word limits; numbers `AutoLocalize = false`.

## Decisions
- D1 Decorate [B]: no decor placement exists yet, so DECO3 adds it: `UiKit.addActionTile("DecorateTile", "decorateTile", 20, "decor", Enum.KeyCode.B)`.
- D2 Layout tile / L starts stocking mode on the lowest own bay whose `StockBay` prompt is Enabled (`bayTargets` rule); none: tile greyed, no-op. In a session L stays "row".
- D3 Pills replace the sign; `SaveStatus` goes; a tap on the stack opens `SignDetails` (only `DetailStatus`) below it, also before CompanyReady.
- D4 An open Lot Manager hides the whole HUD on every screen (was phone only).
- D5 Order: Shop 20, Quests 30, Gamepass 32 (wide), Advent 34 (was 40), Event 35; Saves 50 only before CompanyReady (KID2 D3). No backing/garland behind the column; the tray keeps its list style.

## Data and config (OBSERVED, mockup)
`UiTheme.HudTiles` and `UiTheme.HudPills`, each `{ regular = {...}, compact = {...} }`:

| Key | regular | compact |
|---|---|---|
| Tiles `tile`,`wide` {w,h} | {128,146},{270,104} | {64,72},{134,50} |
| `gap`/`rowGap`/`left`/`topScale` | 14/16/24/0.40 | 6/8/10/0.31 |
| `badge`/`wideBadge`/`badgeTop`/`widePad`/`text`/`wideText` | 80/76/12/16/24/30 | 40/36/6/8/13/15 |
| `action`/`actionGap`/`actionBottom`/`actionBadge`/`key` | 128/20/26/72/40 | 64/12/10/36/0 |
| Pills `width`/`cash`/`row`/`gap`/`right`/`top` | 300/80/62/10/20/14 | 156/42/32/5/8/6 |
| Pills `badge`/`rowBadge`/`cashText`/`labelText`/`valueText` | 56/44/44/22/30 | 30/24/23/12/16 |
`HudPills.order = { "Cash", "Reputation", "Lot", "Day" }`. Key cap 14 px outside the top-right corner (PROVISIONAL). Phone: tiles + pills + action <= 20 % of the screen (UI3H).

## Steps
| # | File | Change |
|---|---|---|
| 1 | `src/shared/UiTheme.lua` | Add the tables above. New `UiTheme.tileColumnLayout(m: Metrics, shapes: {string}): { column: Box, tiles: {Box} }`: rows of two squares; a `"Wide"` fills a row; tiles relative to `column`; `x = left`; `y = max(margin, min(floor(h*topScale), h - margin - colH))` (compact also `- THUMB_RESERVE`). New `UiTheme.actionTileLayout(m, count): {Box}` (screen): centred row, `y = h - actionBottom - action`. New local `hudSide(m) = max(left + wide.w, right + width) + GAP`. |
| 1b | `hudLayout(m, railButtons)` | Same signature. `hud` = pill stack (`x = w - right - width`, `y = top`, `h = cash + 3*row + 3*gap`); `sign = hud`; new `pills: {{id, box}}` (relative to `hud`, `HudPills.order`); drop `chips`, `status`, top-bar rise, UVF13 overflow; `rail`/`railButtons` = `tileColumnLayout(m, n squares)`, `railScrolls = false`, `railCanvas = rail.h`. `toast` width = `max(0, min(TOAST_MAX_WIDTH, w - 2*hudSide(m)))`. Update `HudLayout`. |
| 1c | `UiTheme.lua` others | `signDetailsLayout(m)` -> `{ frame: Box, status: Box }`: frame `(hud.x, hud.y + hud.h + GAP, hud.w, 16 + STATUS_HEIGHT)`, status `(8, 8, hud.w - 16, STATUS_HEIGHT)`. `tutorialBarLayout`: width from `w - 2*hudSide(m)`; docked `y = hud.y + hud.h + GAP`. Delete `CHIP_DEFS`, `CHIP_GAP`, `STATUS_TOP`, `FULL_STRIP_WIDTH`. |
| 2 | `src/client/UiKit.lua` rail | `applyRail` styles buttons in `Rail` with new local `styleTile(button, shape, compact)` (shape = attribute `TileShape`, default `"Square"`): `UiKit.clearIcon`; child `Badge` = `iconBadge(button, RailIcon, badge|wideBadge, "Gold"|"Red")` (square: anchor (0.5,0) at (0.5, badgeTop); wide: anchor (0,0.5) at (widePad, 0.5)); UIPadding `TileInset` (square: top `badgeTop+badge+2`, centred; wide: left `2*widePad+wideBadge`, left-aligned); text size `text|wideText` (also `RailTextLimit.MaxTextSize`), DarkText; snow cap as today; attribute `TileStyle` skips repeats. Tray buttons: drop `Badge`/`TileInset`/`TileStyle`, then `styleRailButton`. Layout from `tileColumnLayout(m, shapes)`; `Rail.ScrollingEnabled = false`. Delete `RailBacking`, `RailGarland` (tray `Garland` stays). |
| 2b | `UiKit.lua` action tiles | `UiKit.addActionTile(name: string, textKey: string, order: number, iconName: string, key: Enum.KeyCode?): TextButton`: Frame `ActionTiles` in HudRailUI; card button, `iconBadge(tile, iconName, actionBadge, "Sand", "Wood")` top-centre, label bottom (size `text`), `Visible = false`; TextLabel `KeyCap` (Pine, white, Title font, corner), `key` px, Visible iff key, `spec.key > 0` and PreferredInput KeyboardAndMouse. `applyRail` places visible tiles by `actionTileLayout`; Frame Visible = `not railHidden and heldModal() == nil and not computerOpen`; re-apply on Visible and modal changes. |
| 3 | `src/client/UiController.client.lua` | `Hud` = transparent Frame (drop festive and `updateSignOutset`) with cards `CashPill`, `ReputationPill`, `LotPill`, `DayPill` (`UiKit.card`; `iconBadge` Gold `cash`/`reputation`/`clock`, Pine `store`). Keep `CashLabel`, `ReputationLabel` + `ReputationTitle` (Muted), `LotStatusLabel` (tint, `OpenDot`) + `LotTitle`, `DayLabel`. Delete `chipLabels`, `status`. `SignTap` covers `Hud`; `setDetailsOpen` drops the CompanyReady gate. `updateChrome`: `hide = managerOpen`. Layout from `pills` and `signDetailsLayout`. |
| 4 | `src/client/ShopPanel.client.lua` | `open(category: string?)`: `selected = category or "Starter"`; `render` sets panel attribute `Category`. `gamepassButton = UiKit.addRailButton("GamepassButton", "gamepassButton", 32, "gift")`, attribute `TileShape = "Wide"`, Visible as `shopButton`; press: open on / switch to `"Passes"`; close if already there. |
| 5 | `src/client/AdventPanel.lua` | Rail order 40 -> 34 (and UiKit's slot comment). |
| 6 | `src/client/StockingMode.client.lua` | `layoutTile = UiKit.addActionTile("LayoutTile", "layoutTile", 10, "row", Enum.KeyCode.L)`. Local `firstStockPrompt(): ProximityPrompt?` (own plot `Receiving/Bay_1..GameConfig.Receiving.BayCount`, Enabled child `StockBay`). 1 s loop: `Visible = CompanyReady and PlotId string`, attribute `HasTrees`, `UiKit.setEnabled`. Press / L (D2 gates, Visible, HasTrees) -> `task.defer(start, prompt)`. |
| 7 | `src/client/Tutorial.client.lua` | `layoutTile()` = `HudRailUI/ActionTiles/LayoutTile` if `shown` and `HasTrees`. Stock step, no modal: tile -> bar `tutorialLayoutTile`, `setGuiTarget(tile, true)`, world target nil; else today's text and world arrow. |
| 8 | `src/shared/Localization.lua` | en / de: `gamepassButton` "Gamepass" / "Gamepass"; `layoutTile` "Layout" / "Aufbau"; `hudReputationTitle` "Reputation" / "Ruf"; `hudYourLot` "Your lot" / "Dein Platz"; `tutorialLayoutTile` "Tap Layout" / "Tippe auf Aufbau". |

## Tests (headless, `tests/studio/Cases/UiTheme_Test.lua`)
| Test name | Asserts |
|---|---|
| HUD follows #s3 | 1920x1080, shapes S,S,W: column (24, 432), tiles (0,0,128,146), (142,0,128,146), (0,162,270,104); `hud` = (1600,14,300,296), Cash pill (0,0,300,80); `actionTileLayout(m,1)[1]` = (896,926,128,128), with 2 tiles `[1].x = 822` |
| phone HUD follows #p3 | 844x390, S,S,W,S: column (10, 76), height 210; `hud` = (680,6,156,153); action (390,316,64,64) |
| phone HUD stays under 20 % | 844x390: tiles S,S,W,S,S + 4 pills + 1 action <= 0.2 * 844 * 390 |
| HUD parts never overlap | 1920x1080, 1366x768, 1024x768, 800x600, 844x390, 667x375, 666x316; S,S,W,S,S: column, pills, 1 and 2 action tiles, toast, `tutorialBarLayout(m)` and `(m, true)` clear, on screen |
| sign details under the pills | frame y = hud bottom + 8, w = hud.w |
Delete (14): every test from "scrolls the rail instead of overflowing" through "puts the save status below the chips" (l. 255-556) except "rail text size" and "rail badge leaves text room"; plus "HUD chips fill the strip", "Open pill clears the sign snow", "places the sign details under the sign". Others drop only `chips` loops.

## Playtest (Studio now: visible launch change)
0. Studio Source sizes of changed scripts = disk; client `CurrentCamera.ViewportSize` 1x1 -> layout readings BLOCKED (queue, new PC entry), steps 2, 4-6 still run.
1. Actions only via `execute_luau` (Client): `StudioJoinHook` `listPanel`, `StudioUiHook` `press <path under PlayerGui>`, `usecomputer`, `openmanager`; never mouse.
2. Ready save: `HudRailUI/Rail` shows Shop, Quests, Gamepass (+Advent/Event if live), no Travel/More/Hide/Menu; `ChristmasMarketUI/Hud` has 4 pills, `CashLabel` = server cash, `LotStatusLabel` Open.
3. Desktop: Absolute boxes = first test row +-2 px; `LayoutTile/KeyCap` Visible.
4. press `HudRailUI/Rail/GamepassButton` -> `ShopUI/ShopPanel` Visible, attribute `Category = "Passes"`.
5. press `HudRailUI/ActionTiles/LayoutTile`: `HasTrees` false -> no `StockingUI`; true -> `StockingUI` opens; at tutorial step Stock the GUI arrow sits on the tile.
6. `openmanager` -> Hud, Rail, ActionTiles hidden; close -> shown.
7. Phone 844x390: second test row +-2 px, no KeyCap; screenshots desktop + phone; `probe ""` 0.

## Acceptance
- `lune run tools/check.luau` PASS (count = previous - 14 + 5; record it).
- Backlog (a)-(d) with D1, D3; playtest PASS or BLOCKED with reason.

## Out of scope
Decorate tile, icon art, Lot Manager layout, paid products, server.

## Amendment 2026-12-01 (implementer stop, check 968/976)
Wins over the lines above where they differ. All values pure in `UiTheme`; `GAP` = 8.

| # | Decision |
|---|---|
| A1 | `actionTileLayout`: `x0 = max(floor((w - rowWidth)/2), left + wide.w + GAP)`. 800x600 stays in "never overlap" (2 tiles from x 302). |
| A2 | `stockingBarLayout` compact: `x = max(left + wide.w + GAP, min(floor(0.3*w), w - right - width - GAP - barW))` (compact HudTiles/HudPills): the bar ends left of the pills. Pills stay visible while stocking (hiding them is PC-15 option 1). Test: `x >= floor(0.3*w)` becomes `x >= 144 and x <= floor(0.3*w)`. |
| A3 | Phone rule "buttons 44–52 px" wins (the mockup approval excepts only the Lot Manager). Compact: `tile {60,52}`, `wide {126,50}`, `badge 28`, `badgeTop 4`, `text 14`, `action 52`, `actionBadge 28` (PROVISIONAL, scaled from #p3). "phone HUD follows #p3": column (10,116,126,170), action (396,328,52,52). "compact limits": add `within(UiTheme.actionTileLayout(m, 1)[1], 44, 52)`. |
| A4 | Baseline, all five phones: `hud {156,153}`, `rail6 {126,172}`, `rail8 {126,232}`; comment "CM2-UIREF-HUD re-based on the approved #p3; the 20 % sum stays with CM2-UI3H / PC-15". "phone HUD stays under 20 %" stays a #p3 reading at 844x390 only (14.6 %); it does not settle PC-15. |
| A5 | D4 widened (mockup #s1, #s2, #s4 show windows without HUD): `UiTheme.hudHiddenBy(managerOpen: boolean, baseLayer: boolean, held: string?): boolean` = `managerOpen or baseLayer or (held ~= nil and UiTheme.Dialogs[held] ~= nil)`. `updateChrome`: `hide = UiTheme.hudHiddenBy(managerOpen, UiKit.baseLayerOpen(), UiKit.heldModal())`; also call it from `UiKit.onModalsChanged`. Stocking, BreakAreaMode, JoinPad, Offer keep the HUD. Tests: delete "festive chrome clears the HUD", "plaque clears the HUD", and in "fits the Lot Manager on every screen" the three manager vs rail/hud/status lines; new "dialogs hide the HUD": true for (true,false,nil), (false,true,nil), held Shop, Quests, Advent, Event, Finder, Team, Music; false for nil, Stocking, BreakAreaMode, JoinPad, Offer. |
| A6 | `offerPopupLayout`: after the rail drop, if `grown` overlaps `hud.sign`, once `frame.y = sign.y + sign.h + GAP + o` (960x542: y 326, clear of column, pills, cards). Width stays 340 (garland min 320). |
| A7 | `applyRail`: Rail frame = column grown by `UiTheme.RailInset` per side (`CanvasSize` the same), tiles at `tile.x/y + RailInset`: strokes and snow caps stay inside the clipping frame, `probeRail` passes. `probe()`: drop `statusTop`; `chipsBottom` -> `pillsBottom` = max bottom of visible `Hud` children named `*Pill`. |

Playtest deltas: step 2 reads `Hud/CashPill/CashLabel`; step 3 also `pillsBottom` = hud bottom ±2; step 6 also press `HudRailUI/Rail/ShopButton` -> Hud, Rail, ActionTiles hidden, close -> shown.
Acceptance count: previous − 16 + 6 (replaces − 14 + 5).
