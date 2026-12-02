# CM2-ADVART - Advent calendar visual upgrade

Planner `planner`; implementer `implementer-high`. All decided; anything missing -> stop and report.

## Goal
The Advent window is an illustrated board: owner backdrop, door art per state, wreath on the plaque; today's look until art loads.

## Source of truth
Backlog CM2-ADVART (a)-(e) (`BACKLOG_LATER.md`); DECISION_LOG 2026-12-02 "centred windows, HUD anchors, Batch 5 art"; plans `CM2-ADVTILE.md`, `CM2-PLACEICONS.md`; CM2-SKINRETRY.
**Measured 2026-12-02** (planner): 1536x1024 RGBA, sha256 `91791c8d27c76123f84cd6d395127a9da6a76ede87f3f440be8d0a5768cff0b1`; `low` 128 / `high` 235 -> one component, bbox (10,11)-(1520,1004). Cream panel x 95-1435, y 148-938 -> fractions 0.0557 / 0.1371 / 0.9443 / 0.9345 (rounded inward below). Ready door art ~12 % smaller -> `readyScale`.

## Implementer tier
Tier: M. Reason: art pipeline plus non-trivial client layout, fallbacks and motion; no server or data.

## Skill checks
- gui: grid inside the board's inner panel at every tested size; phones scroll inside it; cells >= 44 px.
- gui: `NumberPlate` above `DoorArt`; images not interactable; `probe ""` 0.
- gui: never blank: no backdrop -> today's list; no door art -> today's door; wreath -> `icon_calendar`; late art via `onReady`.
- gui: UI shows server state; `Advent.Open {door}`, rate limits, error keys, locked line unchanged.
- localization: no new text; state keys stay on each door's Text.
- luau: `if` expressions, no falsy `and/or`, no `pairs` order in tests. tooling: cut deterministic; `UiAssets.lua` only via `generate`.

## Files
| File | Change |
|---|---|
| `assets/ui/raw/advent_backdrop.png`, `assets/ui/png/art/advent_backdrop.png` | New (raw: PC-26; png derived) |
| `tools/ui/cut_raw.py`, `tools/ui/lib/Pipeline.luau` | rows, `ART_NAMES` |
| `assets/ui/manifest.json`, `uploads.json`, `src/shared/UiAssets.lua` | tools only |
| `src/shared/UiTheme.lua`, `src/client/UiKit.lua`, `src/client/AdventPanel.lua` | steps 3-5 |
| `assets/ui/README.md` | provenance (step 6) |
| `tests/tools/ui_assets.luau`, `tests/studio/Cases/UiAssets_Test.lua`, `UiTheme_Test.lua` | tests |

Commit only these; from `raw/` only `advent_backdrop.png`; never `assets/store/`, `.obsidian`, owner-feedback.

## Data and config
`SOURCES` row after `icon_sheet_5.png`: `file` `advent_backdrop.png`, `cols` 1, `rows` 1, `low` 128, `high` 235, names `["advent_backdrop"]` (no `min_part`). `LAYOUTS` row: `"advent_backdrop": ("stretch", (1024, 672), None)` -> `art_advent_backdrop`, logical 256x168.

`UiTheme` (PROVISIONAL, comment `-- CM2-ADVART`):

| Where | Entry |
|---|---|
| `ArtIcons` | `adventwreath = "art_advent_wreath"` |
| `IconFallback` | `adventwreath = "calendar"` |
| `Dialogs.Advent.maxWidth` | 560 -> 640 |
| new `UiTheme.AdventDoorArt` | `closed`/`ready`/`opened` = `"art_advent_door_<key>"`, `special = "art_advent_special"` |
| new `UiTheme.AdventBoard` | `piece = "art_advent_backdrop"`, `aspect = 1024 / 672`, `inner = { left = 0.056, top = 0.138, right = 0.944, bottom = 0.934 }`, `inset = 4`, `gap = 6`, `scrollBar = 6`, `columns = { 6, 4, 3 }`, `plate = { 30, 22, 16 }`, `plateCompact = { 24, 18, 12 }` (w, h, text), `badge = 24`, `artInset = 4`, `readyScale = 1.08`, `pulseScale = 0.04`, `pulseTime = 0.9` |

## Steps
0. `lune run tools/ui/ui_assets.luau status` -> `135 ok`; sha256 of the raw file as above; else stop and report.
1. `cut_raw.py`: the two rows. `python tools/ui/cut_raw.py` twice -> `[CUT] wrote 82 pieces`; the 2nd run changes nothing; only the new PNG and `manifest.json` change. Look: whole frame, snow corners, no fringe.
2. `Pipeline.luau`: append `"art_advent_backdrop"` to `ART_NAMES` (136). `check`, `upload` (1 new), `status` 136 ok, `generate`.
3. `UiTheme.lua`, after `AdventIcons`:
   - `export type AdventBoardLayout = { art: boolean, board: Box, grid: Box, columns: number, cellW: number, cellH: number, canvasHeight: number }`.
   - `function UiTheme.adventDoorState(door: number, today: number, opened: number): string` -> `"opened"` if bit `door-1` of `opened` is set, elseif `door <= today` `"ready"`, else `"closed"`.
   - `function UiTheme.adventBoardLayout(list: Box, art: boolean): AdventBoardLayout`, boxes relative to the list. No art: `board = grid = {0, 0, list.w, list.h}`, `columns = 6`, `cellW = cellH = canvasHeight = 0`. With art (fields of `AdventBoard`):
     - board: `w = min(list.w, floor(list.h*aspect))`, `h = floor(w / aspect)`, `x = floor((list.w - w)/2)`, `y = floor((list.h - h)/2)`.
     - grid: `x = board.x + ceil(board.w*inner.left) + inset`, `y = board.y + ceil(board.h*inner.top) + inset`, right `board.x + floor(board.w*inner.right) - inset`, bottom `board.y + floor(board.h*inner.bottom) - inset`.
     - `cw = grid.w - 2*ClipInset - scrollBar`, `ch = grid.h - 2*ClipInset`; columns = first of `{6, 4, 3}` with `floor((cw - (c-1)*gap)/c) >= MinTouch`, else 3; `cellW` that value; `rows = ceil(24 / columns)`; `cellH = max(MinTouch, min(floor((ch - (rows-1)*gap)/rows), cellW))`; `canvasHeight = rows*cellH + (rows-1)*gap`.
   - Expected: 1565x730 / 1564x672 (topbar rise 58) / 1024x710: board {0,4,616,404}, grid {39,64,538,313}, 6 columns, cell 81x69, no scroll; 844x390: 4 columns, 55x44; 667x317: 3 columns, 54x44 (scrolls).
4. `UiKit.lua`, after `setCornerArt`: `function UiKit.clearCornerArt(target: GuiObject)` sets attribute `CornerArtName` nil and destroys a `CornerArt` child.
5. `AdventPanel.lua` (require `UiSkins` from `script.Parent`, `TweenService`):
   - Title: `UiKit.headerBand(title, "adventwreath", "center")`.
   - New transparent `BoardArea` Frame in `panel`, passed to `bindDialog` as `list`. Children: `Board` ImageLabel (Stretch, ZIndex 1, Visible false) and the `List` ScrollingFrame (ZIndex 2, else as today). Door path: `AdventPanel/BoardArea/List/Door_N`.
   - `applyBoard()` (from a `UiKit.onLayout` callback storing `m`): `list = dialogLayout(m, Dialogs.Advent).list` (nil -> return); `content = UiSkins.content(AdventBoard.piece)`; `L = adventBoardLayout(list, content ~= nil)`; `Board` at `L.board` (Visible/Image when art), `List` at `L.grid` (offsets); `CellSize = if L.art then fromOffset(L.cellW, L.cellH) else UDim2.new(1/6, -6, 0, 56)`; plate size and text by `m.compact`.
   - Per door, once: `DoorArt` ImageLabel (Fit, `UDim2.new(1, -artInset, 1, -artInset)`, centred, ZIndex 2, child UIScale `Pulse`); `NumberPlate` Frame (Cream, UICorner 6, AnchorPoint (0.5, 1), Position `(0.5, 0, 1, -2)`, ZIndex 3) with TextLabel `Number` (`tostring(door)`, DarkText, `fontFace("Title")`, fills the plate); doors 6, 24: `SpecialBadge` ImageLabel (badge^2, AnchorPoint (1, 0), Position `(1, -2, 0, 2)`, ZIndex 4).
   - `renderDoors()`: state via `adventDoorState`; Text, `Active`, inFlight unchanged. `content = UiSkins.content(AdventDoorArt[state])`. With content: `clearCornerArt`; `setFill(button, ART_FILL)`, `ART_FILL = Color3.fromRGB(250, 232, 192)` (not a hover fill -> no skin); BackgroundTransparency 1, TextTransparency 1, `Outline` UIStroke Enabled false; `DoorArt` (Image = content) and `NumberPlate` Visible; `SpecialBadge` Visible only if `UiSkins.content(AdventDoorArt.special)` ~= nil. Without: today's code (fill, gold outline 6/24, `setCornerArt`), transparencies 0, Outline Enabled, art hidden. A skin image still showing on an art door -> stop and report.
   - Pulse: `ready` with art and `pulses[door]` nil -> `Pulse.Scale = readyScale`, play `TweenInfo.new(pulseTime, Sine, InOut, -1, true)` to `readyScale + pulseScale`; else Cancel, nil, Scale 1. The project has no reduced-motion setting.
   - All new images transparent-backed, Active/Interactable false, hidden until used. `UiSkins.onReady(function() applyBoard(); renderDoors() end, panel)`.
6. `assets/ui/README.md`: section "Advent backdrop (CM2-ADVART)" as batch 5 (owner, ChatGPT, 2026-12-02, PC-26; raw committed; measurement; 82 `art_*`).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required (extend) | 136 names incl. `art_advent_backdrop` |
| `UiAssets_Test.lua` | art pieces (extend) | 53 -> 54 (`CM2-ADVART: + wreath`) |
| `UiTheme_Test.lua` | studio batch 1564x730 windows (CM2-UIFIX1) (update) | Advent `expectBox(advent, 462, 67, 640, 560)`; gaps unchanged (45/45) |
| `UiTheme_Test.lua` | Advent door grid inside the board (CM2-ADVART) (new) | sizes 1565x730, 1564x672 (UIFIX1 topbar), 1024x710, 844x390, 667x317: board inside the list, aspect +/-0.02, grid inside the inner fractions, `columns*cellW + (columns-1)*gap <= cw`, cells >= 44; step 3 expected values exactly; desktop `canvasHeight <= ch` |
| `UiTheme_Test.lua` | Advent board and doors fall back without art (CM2-ADVART) (new) | `art = false` -> board = grid = list box, 6 columns, cell 0; `adventDoorState` opened/ready/closed (door 24 = bit 23); door, backdrop ({256, 168}), wreath and `icon_calendar` pieces in `UiAssets.Pieces` |
| `UiTheme_Test.lua` | Advent plate readable (CM2-ADVART) (new) | DarkText on Cream >= 4.5:1 (CM2-43 formula); `plate[3] >= 16`, `plateCompact[3] >= 12`, `badge >= 24`; `plateCompact` w <= 54, h <= 44 |

## Playtest (Studio, via playtester)
Studio now: no (client UI) -> queue "Studio-Test ausstehend"; phones PC-14. No new runner step.
0. `skins` 136/136 (TimedOut -> art readings BLOCKED, not FAIL).
1. Desktop 1564x730: `press HudRailUI/Rail/TapAreas/AdventButtonTap`; `Board` Visible with the backdrop; `List` box inside the cream panel; title icon `art_advent_wreath`.
2. Each `Door_N`: `DoorArt.Image` = its state piece; ready `Pulse.Scale` 1.08-1.12; `Door_6`/`Door_24` `SpecialBadge` >= 24 px; `Number` >= 16 px above the art; `probe ""` 0; screenshot.
3. Open a ready door: status line as before, door shows `opened` art.
4. Phones 844x390, 667x317 (PC-14): readings 1-2, list scrolls, `probe ""` 0.
5. `runPlaytest {mode="smoke"}` PASS (with the batch).

## Acceptance
- `lune run tools/check.luau` PASS; tests 1124/1124 (baseline 1121 + 3); `ui_assets.luau check` ok; `status` 136 ok, 0 pending.
- Backlog (a)-(d) by steps and tests; (e) by the queued playtest.

## Out of scope
Server, rewards, claim flow; Event panel; window chrome; reduced-motion setting; `cut_raw.py` main guard.

## Amendment 1 (2026-12-02, planner)
`ui_assets check` needs pixelSize = logicalSize x 4: the backdrop is cut at **(1024, 672)** (logical 256x168), `AdventBoard.aspect = 1024 / 672` (both changed above; no check relaxed). The raw sha256 is unchanged. Desktop and 844x390 boxes stay as in step 3; at 667x317 the board is 230x150 (was 151), still 3 columns of 54x44. Tests and count (1124) unchanged.
