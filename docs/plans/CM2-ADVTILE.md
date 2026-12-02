# CM2-ADVTILE — Batch 5 art: Advent and Event tiles, computer menu tiles, snow caps

Planner `planner`; implementer `implementer-high`. Everything is decided; if something is missing, stop and report.

## Goal
Advent and Event HUD tiles and the computer menu's Lot Manager and Settings tiles show the owner's art; HUD tile snow caps get rounded ends and drips. Until an image loads, today's glyph or strip shows.

## Source of truth
Backlog CM2-ADVTILE (a)-(d) (`docs/BACKLOG_LATER.md`); DECISION_LOG 2026-12-02 "centred windows, HUD anchors, Batch 5 art" (snow cap ruling); `UI_ICON_BRIEF.md` "Batch 5"; plans `CM2-PLACEICONS.md` (pipeline), `CM2-PCMENU.md` (`TileArt`); CM2-SKINRETRY (late art).
**Measured 2026-12-02** (planner, trial cut with `cut_raw` functions, checked visually): `icon_sheet_5.png` 1254×1254 RGBA, sha256 `5d2725b36020db517ecf985481a474aeddc7458216a32c641d26d980b0f3fd30`, 3×3 in brief table order. With `low` 128 / `high` 235: 31 components, each in its own cell; besides one body per cell, 19 stars 155–4814 px in r1c2 (event) and 4 sparkles 117–391 px in r3c1 (door_ready). `min_part` 100 keeps all 31 (150 drops two sparkles). Snow cap r3c3: 36754 px, bbox 420×133; rounded ends about 60 px wide, smooth body to y ≈ 80, drips to y 132.

## Implementer tier
Tier: M. Reason: cut/upload of 9 pieces, a new 9-slice snow path, wiring in UiKit and two panels; client and tooling only.

## Skill checks
- gui: art never changes a control's size or position; images Active/Interactable false; pairs shown together (cap vs badge, art vs label) on desktop and phone; `probe ""` 0.
- gui: never blank: art → tinted icon → glyph; snow: cap art → strip art → v2 strip; late art via existing `UiSkins.onReady` bindings (`iconBadge`, `applyTileArt`, `snowCap`).
- gui: no clipping: each tile cap box inside the rail frame (RailInset 6 ≥ overhang 2).
- localization: no new player text. luau-core: `if` expressions, no `and/or` with falsy values, no `pairs` order in tests.
- tooling: cut deterministic (72 earlier PNGs byte-identical); `UiAssets.lua` only via `generate`. collaboration: existing upload key; nothing published; done = verified.

## Files
| File | Change |
|---|---|
| `assets/ui/raw/icon_sheet_5.png` | New, committed (PC-26) |
| `tools/ui/cut_raw.py` | one `SOURCES` row, one `LAYOUTS` row |
| `assets/ui/png/art/` 9 PNGs | New, derived |
| `assets/ui/manifest.json`, `uploads.json`, `src/shared/UiAssets.lua` | tools only |
| `tools/ui/lib/Pipeline.luau` | 9 `ART_NAMES` |
| `src/shared/UiTheme.lua`, `src/client/UiKit.lua`, `src/client/AdventPanel.lua`, `src/client/EventShopPanel.lua` | wiring |
| `assets/ui/README.md` | provenance |
| `tests/tools/ui_assets.luau`, `tests/studio/Cases/UiAssets_Test.lua`, `UiTheme_Test.lua` | tests |

Commit exactly these. From `raw/` only `icon_sheet_5.png` (never `advent_backdrop.png`, CM2-ADVART); never `assets/store/`, `.obsidian`, `docs/art/owner-feedback`.

## Data and config
`SOURCES` row after `icon_sheet_4.png`: `file` `icon_sheet_5.png`, `cols` 3, `rows` 3, `low` 128, `high` 235, `min_part` 100, names `tile_advent, tile_event, tile_lotmanager, tile_settings, advent_wreath, advent_door_closed, advent_door_ready, advent_door_opened, snow_cap`.
`LAYOUTS` row: `"snow_cap": ("slice", (420, 132), (72, 40, 348, 44))` → `art_snow_cap` 105×33, slice {72, 40, 348, 44}; the other 8 icon mode 64×64, tint false.

`UiTheme` additions (all PROVISIONAL, comment `-- CM2-ADVTILE`):

| Where | Entry |
|---|---|
| `ArtIcons` | `tileadvent = "art_tile_advent"`, `tileevent = "art_tile_event"` |
| `IconFallback` | `tileadvent = "calendar"`, `tileevent = "event"` |
| `ArtSkins` | `snow_cap = "art_snow_cap"` |
| `SkinFallback` | `snow_cap = "snow_tile"` |
| `ComputerMenu.art` | `LotManagerButton = "art_tile_lotmanager"`, `ComputerSettingsButton = "art_tile_settings"` (was un-prefixed, never matched) |
| new | `UiTheme.TileSnowHeight = 10` (px desktop; compact × `Skin.compactDecor`) |

Doors and wreath: no `UiTheme` entry (CM2-ADVART). `calendar`/`event` stay for headers and the mini card.

## Steps
0. `lune run tools/ui/ui_assets.luau status` → `126 ok`, else stop and report.
1. `cut_raw.py`: the two rows above (no other change; no main guard). `python tools/ui/cut_raw.py` twice → `[CUT] wrote 81 pieces`; second run changes no file; under `assets/ui/` only the 9 PNGs and `manifest.json` change (besides `raw/`). Look: 8 icons centred, `snow_cap.png` 420×132 with both rounded ends whole.
2. `Pipeline.luau` `ART_NAMES` += the 9 `art_*` names in sheet order (135). `check`, `upload` (9 new), `status` (135 ok; rerun `upload` if pending), `generate`.
3. `UiTheme.lua`: the table entries above, `TileSnowHeight` next to `RailInset`, and after `snowCapBox`:
   - `function UiTheme.snowCapSliceScale(capHeight: number, pixelHeight: number): number` → `if pixelHeight > 0 then capHeight / pixelHeight else 1`.
   - `function UiTheme.tileSnowBox(tile: Box, compact: boolean): Box` → with `o = if compact then 0 else Festive.snowOverhang`, `k = if compact then Skin.compactDecor else 1`: `{ x = tile.x - o, y = tile.y, w = tile.w + 2 * o, h = TileSnowHeight * k }`. (same box as `UiKit.snowCap` draws, in the rail frame's coordinates).
4. `UiKit.lua`:
   - `layoutSnow(cap: Frame, height: number, kind: string?)`. First: `local capArt = kind == "cap" and UiSkins.resolve("snow_cap") == "art_snow_cap" and UiSkins.content("snow_cap") ~= nil`. If `capArt`: destroy children `SnowLeft`, `SnowRight`, `SnowMid`; `snowImage(cap, "SnowArt", "snow_cap")` with `s = UiSkins.piece("snow_cap").slice`: `ScaleType = Slice`, `SliceCenter = Rect.new(s[1], s[2], s[3], s[4])`, `SliceScale = UiTheme.snowCapSliceScale(height, UiSkins.piece("snow_cap").size[2] * UiAssets.Scale)`, `Position = UDim2.fromOffset(0, 0)`, `Size = UDim2.fromScale(1, 1)`; return. Else destroy a `SnowArt` child if present, then today's code unchanged.
   - `function UiKit.snowCap(target: GuiObject, height: number, overhang: number?, kind: string?)`: sets attribute `SnowKind` to `if kind == "cap" then "cap" else "strip"`; `relayout` reads it and calls `layoutSnow(cap, capHeight, if target:GetAttribute("SnowKind") == "cap" then "cap" else nil)`.
   - Tile call sites `styleRailButton`, `styleTile`, `styleMenuTile`: `10 *` → `UiTheme.TileSnowHeight *`, 4th argument `"cap"`. Window chrome, `PlotPicker`, `SavePanel`, mini card keep the strip.
5. `AdventPanel.lua:91` `"calendar"` → `"tileadvent"`; `EventShopPanel.lua:67` `"event"` → `"tileevent"`.
6. `assets/ui/README.md` section "Illustrated icons, batch 5 (CM2-ADVTILE)", as the batch 4 section: provenance (owner, ChatGPT image tool, 2026-12-02, brief "Batch 5"), sheet committed (PC-26), the measurement above, 9 pieces (81 `art_*`), `snow_cap` slice, wiring; door and wreath pieces are for CM2-ADVART (the ready door is about 12 % smaller in its canvas: its sparkles widen the bbox).

Look: rail tiles show the art in the badge (white tint, no badge back; else tinted calendar/event on gold); menu tiles show `TileArt` with `Badge` hidden (else the badge); HUD tile caps show `SnowArt` (else the strip as today).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required (extend) | 135 names incl. the 9 new |
| `UiAssets_Test.lua` | art pieces (extend) | count 51 → 53 (comment `CM2-ADVTILE: + 2 HUD tiles`) |
| `UiTheme_Test.lua` | computer tile art falls back to the glyph (CM2-PCMENU) (update) | fake `{ art_tile_lotmanager = { id = 1 } }` → `"art_tile_lotmanager"`, Settings nil, Saves nil, `{}` nil; with `UiAssets.Pieces` both tiles return their `art_tile_*` |
| `UiTheme_Test.lua` | Advent and Event tile art (CM2-ADVTILE) (new) | `ArtIcons.tileadvent == "art_tile_advent"`, `tileevent == "art_tile_event"`, both in `UiAssets.Pieces`; `iconPieces` fallbacks `icon_calendar`, `icon_event` in `UiAssets.Pieces`; `iconShown("tileadvent", ·)`: all ready → `("art_tile_advent", true)`, only `icon_calendar` → `("icon_calendar", false)`, empty → `(nil, false)` |
| `UiTheme_Test.lua` | tile snow cap stays inside the rail (CM2-ADVTILE) (new; after "HUD at half size") | for `halfSizes()` plus 1565×730 and 667×317, shapes `HALF_SHAPES`: each `tileSnowBox(tile shifted by RailInset, m.compact)` lies within `{0, 0, column.w + 2·RailInset, column.h + 2·RailInset}` and has h > 0; `ArtSkins.snow_cap == "art_snow_cap"`, `SkinFallback.snow_cap == "snow_tile"`; `UiAssets.Pieces.art_snow_cap` size {105, 33}, slice {72, 40, 348, 44}; `snowCapSliceScale(10, 132)` ≈ 0.0758 ±0.001, `(10, 0)` → 1 |

## Playtest (Studio, via playtester)
Studio now: no (client UI only, not a milestone's last task): queue in "Studio-Test ausstehend"; phones need PC-14. No new runner step.
0. Source sizes = disk; `skins` ready/total 135/135 (TimedOut → fallbacks; art readings BLOCKED, not FAIL).
1. Desktop 1564×730, HUD: `AdventButton/Badge` and `EventButton/Badge` icon Image = content of `art_tile_advent` / `art_tile_event`, ImageColor3 255,255,255; every rail tile's `SnowCap` has `SnowArt` (ScaleType Slice, SliceCenter 72,40,348,44) and no `SnowMid`; each `SnowCap` absolute box inside the rail frame's; zoomed screenshot of the column, compare with owner-feedback `03`.
2. `usecomputer`: `LotManagerButton/TileArt` and `ComputerSettingsButton/TileArt` Visible, Image = the `art_tile_*` content, their `Badge` hidden; menu tiles' `SnowCap` has `SnowArt`; screenshot, compare with `04`.
3. Lot Manager window `SnowCap` still has `SnowMid`; `probe ""` 0.
4. Phone 844×390 and 667×317 (PC-14): readings 1-3, `probe ""` 0.
5. `runPlaytest {mode="smoke"}` PASS (with the batch).

## Acceptance
- `lune run tools/check.luau` PASS; tests = baseline + 2 (1121/1121 from 1119); `ui_assets.luau check` ok; `status` 135 ok, 0 pending, 0 unresolved.
- Backlog (a)-(c) by steps 1-6 and tests; (d) by playtest 0-5 (queued); cut reproducible; only the Files table committed.

## Out of scope
Door, wreath and backdrop wiring (CM2-ADVART); snow on panels, mini cards and the HUD sign; tile sizes or layout; `cut_raw.py` main guard.
