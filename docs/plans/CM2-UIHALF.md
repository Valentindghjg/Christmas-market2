# CM2-UIHALF — HUD tiles and pills at about half size, all devices

Written by: `planner` (Opus 5.5), 2026-12-02. Absorbs 22a3d CM2-UI3H.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
Tile column, action tiles and pill stack draw at about half size on every device; every tappable HUD element keeps a ≥ 44x44 px hit area, none overlapping.

## Source of truth
PRODUCT_SPEC top bullet "HUD at half size" and "Tap targets"; DECISION_LOG 2026-12-02 "HUD at half size"; backlog CM2-UIHALF (a)-(e); BACKLOG_LATER 22a3d; plan CM2-UIREF-HUD (layout functions).

**Planner ruling R1 (phones; record in DECISION_LOG):** the 65 % per-dimension phone limit cannot be met. 3 column rows need 132 px of 44 px hit rows, but 65 % of 170 px is 110 px, so tiles could be at most 22 px tall. 12 px labels (≈ 37 px) also need tiles 44 px wide. Phones therefore get ≤ 55 % of baseline **area** and ≤ 85 % per dimension; desktop and tablet keep ≤ 55 % per dimension.

## Implementer tier
Tier: M. Reason: client layout across three modules plus press and hover forwarding; no save, money or remote change.

## Skill checks
- gui: place by measured boxes; check every pair of HUD elements that can show together (visuals and hit areas); interactive UI stays inside the screen and above the phone thumbstick reserve.
- gui: shrink only down to the text floor (12 px); probe H4b must report no fit/clip violations.
- input: hit areas are `TextButton`s, so they fire only for presses that began on them. `Selectable = false` keeps gamepad focus on the visual button. The key cap stays tied to `PreferredInput == KeyboardAndMouse` and `GetStringForKeyCode`.
- localization: no new strings. Labels keep their existing keys.
- luau: typed signatures; restyle stays idempotent (`TileStyle`). Done = checks pass plus Studio readings, or a precise BLOCKED.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `src/shared/UiTheme.lua` | Change | new table values, `HitMin`, `HudTextMin`, `hitBox`, `hitOverhang`; `actionTileLayout` and `tileColumnLayout` deltas |
| `src/client/UiKit.lua` | Change | tap areas for rail tiles and action tiles, press and hover forwarding, text floor, key cap offset |
| `src/client/UiController.client.lua` | Change | `PILL_MIN_TEXT = UiTheme.HudTextMin` |
| `tests/studio/Cases/UiTheme_Test.lua` | Change | 3 new tests, 4 edited tests (below) |
| `docs/TEST_PLAN.md` | Change | section J: one sentence "HUD half size, text floor and hit areas: `UiTheme_Test` (CM2-UIHALF)." |

## Data and config (`UiTheme.HudTiles` / `HudPills`, all PROVISIONAL; only the listed keys change)
| Key | regular old → new | compact old → new |
|---|---|---|
| tile | 128x146 → 64x72 | 60x52 → 44x34 |
| wide | 270x104 → 134x52 | 126x50 → 92x32 |
| gap / rowGap | 14/16 → 6/8 | 6/8 → 4/11 |
| badge / wideBadge / badgeTop / widePad | 80/76/12/16 → 40/36/6/8 | 28/36/4/8 → 16/20/2/4 |
| text / wideText | 24/30 → 13/15 | 14/15 → 12/12 |
| action / **actionHeight** (new) | 128/– → 64/64 | 52/– → 44/33 |
| actionGap / actionBottom / actionBadge | 20/26/72 → 12/18/36 | 12/10/28 → 8/10/16 |
| key / **keyOffset** (new) | 40/– → 22/7 | 0/– → 0/0 |
| pills width / cash / row / gap | 300/80/62/10 → 160/42/32/5 | 156/42/32/5 → 128/26/20/3 |
| pills badge / rowBadge | 56/44 → 28/24 | 30/24 → 18/14 |
| pills cashText / labelText / valueText | 44/22/30 → 22/12/15 | 23/12/16 → 16/12/12 |
Unchanged: `left`, `topScale`, pills `right`, `top`, `order`. New constants: `UiTheme.HitMin = 44`, `UiTheme.HudTextMin = 12`.

## Steps
1. `UiTheme`:
   - Apply the table above.
   - Add `function UiTheme.hitBox(b: Box): Box`. It sets `hw = max(b.w, HitMin)` and `hh = max(b.h, HitMin)` and returns `box(b.x - (hw - b.w) // 2, b.y - (hh - b.h) // 2, hw, hh)`.
   - Add `function UiTheme.hitOverhang(compact: boolean): number`. It returns `max(0, ceil((HitMin - min(tile.h, wide.h)) / 2))` of that variant: 0 regular, 6 compact.
   - `tileColumnLayout`: with `over = hitOverhang(m.compact)`, set `top = max(m.margin + over, min(floor(m.height * c.topScale), m.height - m.margin - reserve - height - over))`.
   - `actionTileLayout`: the height becomes `c.actionHeight`, with `y = m.height - c.actionBottom - c.actionHeight`. The width stays `c.action`.
2. `UiKit`, tap areas. In `ensureRail`, create `Folder "TapAreas"` under the rail frame and under `actionFrame`. In `makeRailButton` and `addActionTile`, create `local area = UiKit.hitArea(folder, name .. "Tap")` and set:
   - `Size` = offset 0, `Selectable = false`, `ZIndex = zLayer.icon + 1`, `Visible = false`.
   - Store `tapAreas[button] = area` in a new local `tapAreas: { [GuiButton]: TextButton }`.
   - Call `UiKit.onActivated(area, function(...) if button.Visible then for _, h in ipairs(table.clone(handlers[button] or {})) do h(...) end end end)`. Handlers run unconditionally while the tile is visible, as `Activated` did; the Layout tile guards itself.
   - Call `bindInteraction(button, area)` (step 3).
3. `bindInteraction(button: GuiButton, source: GuiObject?)`: listen to `(source or button).InputBegan/InputEnded` and apply the states to `button`. Existing callers pass no `source`.
4. Placing the tap areas:
   - In `applyRail`, after `placeRailButtons(visible, tiles, ...)`: for each visible tile with box `b` (frame-relative, inset added), `hb = UiTheme.hitBox(b)`; set the area's Position and Size to `hb` and `Visible = true`. Every other rail button's area gets `Visible = false` (tray, stash, hidden).
   - In `applyActionTiles`: the same with each tile's screen box. Hidden tiles get `Visible = false`.
   - The rail frame keeps `RailInset = 6`, which covers `hitOverhang` (6).
5. `styleTile`: `RailTextLimit.MinTextSize = UiTheme.HudTextMin`. `dropTileStyle` restores `UiTheme.RailTextMin`.
6. `styleActionTile`:
   - `edge = floor(c.actionHeight * 0.08)`.
   - `cap.Position = UDim2.new(1, c.keyOffset, 0, -c.keyOffset)`. This replaces the fixed 14 in `addActionTile`; remove it there.
   - `cap.TextSize` stays `floor(c.key * 0.55)`, which gives 12.
7. `UiController`: `PILL_MIN_TEXT = UiTheme.HudTextMin`. `SignTap` stays one hit area over the whole stack (160x153 desktop, 128x95 phone). Nothing else changes.

## Tests (headless, `UiTheme_Test`)
| Test name | Asserts |
|---|---|
| "HUD at half size" (new) | Desktop: at 1568x730, 1024x710 and 1920x1022, with shapes `{S,S,W,S,S}`, each box is ≤ 0.55 of its baseline per dimension: column (270x428), `hudLayout(m,0).hud` (300x296), every box of `actionTileLayout(m,1)` and `(m,2)` (128x128). Phones: at every `PHONES` size and 844x390, against baselines column 126x170, pills 156x153 and action 52x52, each box's area is ≤ 0.55 and each dimension ≤ 0.85 (R1). |
| "HUD text floor" (new) | `HudTextMin == 12`. Both variants: `text`, `wideText`, `cashText`, `labelText`, `valueText` ≥ 12; `key > 0 ⇒ floor(key*0.55) ≥ 12`; `badgeTop+badge+2+text ≤ tile.h`; `wideBadge ≤ wide.h`; `2*floor(actionHeight*0.08)+actionBadge+text ≤ actionHeight`; `badge ≤ cash`; `rowBadge ≤ row`; `cashText ≤ cash`; `valueText ≤ row`. |
| "HUD hit areas never overlap" (new) | At all sizes of the first test: `hitBox` of each column tile (screen coordinates), of the pill stack and of the action tiles. Run once with 1 action tile, once with 2. Each hit box is ≥ 44x44 and inside the screen; no pair overlaps; each tile's hit box extends at most `RailInset` past its tile; on compact the lowest tile hit box ends ≤ `m.height - m.margin - 96`. |
| "phone windows, buttons and text meet the compact limits" (edit) | Rail buttons and the action tile: `within(UiTheme.hitBox(b), 44, 52)`. |
| "HUD follows #s3" (edit) | Column (24,432,134,132); tiles (0,0,64,72), (70,0,64,72), (0,80,134,52); hud (1740,14,160,153); pill 1 (0,0,160,42); action (928,998,64,64); 2-row x 890. |
| "phone HUD follows #p3" (edit) | Column (10,120,92,122); hud (708,6,128,95); action (400,347,44,33). |
| "phone HUD stays under 20 %" (edit) | Loop over `PHONES` and 844x390, same sum ≤ 0.2 of the screen area (ex-UI3H (a)). |
Other tests with px derived from these tables (tray, sign details, stocking bar, toast, tutorial bar): update to the new values, list each changed assertion in the report; stop on any failure the tables do not explain.

## Playtest (Studio, via playtester; smoke run plus these steps)
0. Studio Source = disk. Client `ViewportSize` 1x1 (PC-22 open): steps 2-3 BLOCKED and queued in "Studio-Test ausstehend"; steps 4-6 still run; the commit is not blocked. Actions only via `StudioUiHook` `press`/`probe`, never the mouse.
2. Desktop (1568x730 or the real viewport) on a ready save. Read `AbsoluteSize` (±2 px):
   - `HudRailUI/Rail`: 146x224 with Advent and Event live, 146x144 without them (column + 2×6).
   - Each square tile 64x72, `GamepassButton` 134x52.
   - `ChristmasMarketUI/Hud`: 160x153.
   - `HudRailUI/ActionTiles/LayoutTile`: 64x64, with `KeyCap` visible at 22x22.
   - Each `Rail/TapAreas/<Name>Tap` equals its tile.
3. `probe ""` reports 0 H4b violations. Take a screenshot.
4. `press HudRailUI/Rail/TapAreas/ShopButtonTap` → `ShopUI/ShopPanel` Visible (this proves the forwarding); close it.
5. `press HudRailUI/ActionTiles/TapAreas/LayoutTileTap` with `HasTrees` true → `StockingUI` opens. At tutorial step Stock the arrow sits on `LayoutTile`. If step Stock cannot be reached, queue the arrow check.
6. `runPlaytest {mode="smoke"}` PASS.
7. Queue for 22a4 CM2-UIP (PC-14): phones 844x390 and 667x317. Expected: column 92x122 (frame 104x134), tiles 44x34 and 92x32, Hud 128x95, LayoutTile 44x33, no KeyCap, `probe ""` 0, screenshots.

## Acceptance
- `lune run tools/check.luau` PASS: stylua, selene, headless and rojo build. Expected count: previous (1026) + 3 = 1029/1029; record the real number.
- `lune run tests/tools/ui_scan.luau` reports 0 hits.
- Backlog (a)-(e) as amended by R1. Studio steps PASS, or BLOCKED and queued as in step 0. Ticks 22a3d, then 22a3, when the reviewer accepts.

## Out of scope
CM2-PLACEBAR, BillboardGui text, tray buttons, snow caps, the Decorate tile, phone readings (22a4), German lengths.
