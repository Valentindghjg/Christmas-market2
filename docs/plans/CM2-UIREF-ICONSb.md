# CM2-UIREF-ICONSb — Illustrated UI skins replace the v2 Figma skins

Planner `planner`; implementer `implementer-high`; `playtester`; `reviewer`; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
Windows, buttons, selected tabs, pills, cards, garland, snow cap and the title plaque wear the owner's illustrated art; the Lot Manager title shows the barn. A v2 skin shows until its art is ready, the flat code look until either is.

## Source of truth
Backlog entry (a)–(e); plan `docs/plans/CM2-UIREF-ICONS.md` (cut pipeline, art path); DECISION_LOG 2026-11-30 "UI structure follows the reference"; `docs/UI_ICON_BRIEF.md` line 11. Manifest key `sliceCenterPx` is the ticket's `slice`.
**Scope note:** the red X piece (`art_btn_x`) is cut and uploaded only; the window close X art is wired by CM2-UIREF-ICONS2 (its `btn_close` icon), so the close glyph path is touched once.

## Implementer tier
Tier: M. Reason: cut-tool modes plus a skin resolution layer in `UiSkins` used by every skinned control in `UiKit`; client and tooling only.

## Skill checks
- gui: art never changes a control's size, position or layout; images Active/Interactable false; `probe ""` 0, `plaqueChecked` problems 0.
- gui: fallback order art → v2 → flat; each re-applies through `UiSkins.onReady`.
- localization: no new or changed player text.
- luau-core: `if` expressions, no `and/or` with falsy values, no `pairs` order dependence; `--!strict` kept.
- tooling: cut step deterministic (second run changes no file, batch-1 PNGs byte-identical); `UiAssets.lua` only via `generate`.
- collaboration: upload with the existing key; nothing published, no paid product; done means verified with evidence.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tools/ui/cut_raw.py` | Change | skipped cells, `LAYOUTS` modes, 3 new rows |
| `assets/ui/png/art/*.png` | New (14) | derived pieces |
| `assets/ui/manifest.json`, `uploads.json`, `src/shared/UiAssets.lua` | Change | entries, records, IDs |
| `tools/ui/lib/Pipeline.luau` | Change | 14 names in `ART_NAMES` |
| `src/shared/UiTheme.lua` | Change | `ArtSkins`, `skinPieces`, `ArtIcons.barn`, `IconFallback.barn` |
| `src/client/UiSkins.lua` | Change | resolution: `content`, `piece`, `isArt`, `ready` |
| `src/client/UiKit.lua` | Change | resolved piece info, tile sizes, snow ends |
| `src/client/LotManager.lua` | Change | title icon `"barn"` |
| `assets/ui/README.md` | Change | provenance |
| `tests/tools/ui_assets.luau`, `tests/studio/Cases/UiAssets_Test.lua`, `UiTheme_Test.lua` | Change | tests |

Commit exactly these. Never commit or change `assets/ui/raw/`; never use `title_banner.png`; no `.gitignore` change.

## Data and config
`SOURCES` rows (all `low` 128, `high` 235; names row by row; `None` = cell skipped, no `CUT_CELL_EMPTY`). Measured 2026-12-02 at alpha ≥ 128: one component per used cell (17k–97k px; strips 408k/283k px span the full width).
- `ui_frames_sheet.png` cols 4 rows 3: `window_frame, None, None, card_small, btn_green, btn_gold, btn_red, btn_cream, tab_green, tab_gold, pill_card, btn_x`
- `garland_strip.png` cols 1 rows 1: `garland_strip`; `snow_strip.png` cols 1 rows 1: `snow_strip`
- `title_banner_empty.png` cols 2 rows 1: `title_plaque, barn`

`LAYOUTS` (stem → mode, pixel size, sliceCenterPx); stems not listed use today's icon mode (`barn`). Sizes ≈ 1.5× the raw bbox (strips and plaque: width 1024 / 0.5×), multiples of 4; borders cover corners, wood rim and holly.

| Stem | Mode | pixelSize | sliceCenterPx / tile | `ArtSkins` keys |
|---|---|---|---|---|
| window_frame | slice | 464×480 | 84,84,380,396 | window_frame |
| card_small | slice | 352×352 | 48,48,304,304 | card_lip |
| btn_green | slice | 500×200 | 60,60,440,140 | (spare) |
| btn_gold | slice | 500×200 | 60,60,440,140 | btn_primary, btn_primary_pressed |
| btn_red | slice | 500×200 | 60,60,440,140 | btn_close |
| btn_cream | slice | 492×196 | 60,60,432,136 | btn_secondary, btn_secondary_pressed |
| tab_green | slice | 452×448 | 64,64,388,384 | (spare) |
| tab_gold | slice | 452×448 | 64,64,388,384 | card_lip_active |
| pill_card | slice | 520×212 | 104,104,416,108 | pill_lip |
| btn_x | stretch | 384×376 | — | (ICONS2) |
| garland_strip | tile | 1024×108 | tile 256,27 | garland_tile |
| snow_strip | tile | 1024×76 | tile 256,19 | snow_tile |
| title_plaque | slice | 688×152 | 120,48,568,132 | plaque |

Unmapped (v2 stays): `btn_disabled`, `card_sand_lip`, `well_sand`, `badge_white`, `badge_round_white`, `window_shadow`, `snow_end_left`, `snow_end_right`.
Manifest entry: `name "art_<stem>"`, `file "art/<stem>.png"`, `logicalSize` = pixelSize/4, `pixelSize`, `tint false`; slice adds `sliceCenterPx` and `sliceScale 0.25`; tile adds `tileSizeLogical` = logicalSize; then `source` (`"<file> r<r>c<c>"`). Key order exactly this.
`UiTheme.ArtIcons.barn = "art_barn"`, `UiTheme.IconFallback.barn = "lotmanager"`.

## Steps
0. `lune run tools/ui/ui_assets.luau status` → expect `70 ok`; otherwise stop and report. `SkinPreload` unchanged.
1. `cut_raw.py`: (a) skip `None` names (no piece, no empty check). (b) `LAYOUTS` as above. (c) New `finish_layout(piece, size)`: crop alpha bbox, `resize(size, Image.LANCZOS)` to exactly `size`, alpha < 8 → 0, `bleed`; icon stems keep `finish`. Steps (a)–(d) of batch 1 (remap, components, largest per cell, erode) unchanged. (d) Entries per the manifest rule; `print("[CUT] wrote 30 pieces")` via the existing count.
2. `Pipeline.luau` `ART_NAMES` += the 14 `art_*` names (84 required). Run `check`, `upload` (14 new), `status` (expect 84 ok; rerun `upload` to resolve pending, report what stays pending), `generate`.
3. `UiTheme.lua` next to `ArtIcons`: `UiTheme.ArtSkins` (skin name → art piece, table above) and `function UiTheme.skinPieces(name: string): (string?, string)` returning `ArtSkins[name], name`; `barn` entries.
4. `UiSkins.lua` (require `UiTheme` from `Shared`): local `resolved(name): string` = art when `skinPieces` gives one and `SkinPreload.isReady(state, art)`, else `name`. `content(name)` → content of `resolved(name)` if ready, else nil. New `UiSkins.piece(name: string): UiAssets.Piece?` = `UiAssets.Pieces[resolved(name)]`; `UiSkins.isArt(name: string): boolean` = `resolved(name) ~= name`. `ready(name)` = ready of the art when mapped, else of `name`. Update the header comment.
5. `UiKit.lua`: `applySkin` info and `updateSlice` use `UiSkins.piece(...)` instead of `UiAssets.Pieces[...]`; window frame `frameInfo = UiSkins.piece("window_frame")`; local `tileOf(name: string, fallback: { number }): { number }` = resolved piece `tile` or fallback, used for both garland sites (`festiveTheme.tileGarland`) and `layoutSnow` (`tileSnow`). `layoutSnow`: when `UiSkins.isArt("snow_tile")`, destroy `SnowLeft`/`SnowRight` if present and `SnowMid` gets Position `(0, 0)`, Size `UDim2.new(1, 0, 1, 0)`; else today's code. Cap and garland sizes, positions unchanged.
6. `LotManager.lua` line 66: `UiKit.headerBand(title, "barn")`.
7. `assets/ui/README.md`: new section "Illustrated skins (CM2-UIREF-ICONSb)": owner, ChatGPT image tool, 2026-11-30/12-01, own motifs, no reference images as input; the four source files with their `sha256sum`; `title_banner.png` excluded; mapping summary; command `python tools/ui/cut_raw.py`.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required (extend) | `requiredNames()` has 84 names incl. the 14 new |
| `tests/studio/Cases/UiAssets_Test.lua` | art skins | every `UiTheme.ArtSkins` value is in `UiAssets.Pieces`, `tint == false`; v2 piece has `slice` ⇒ art has `slice`; v2 has `tile` ⇒ art has `tile` |
| `tests/studio/Cases/UiAssets_Test.lua` | slice borders fit | for every `art_*` with `slice`: px = size×4, `0 ≤ s1 ≤ s3 ≤ pxW`, `0 ≤ s2 ≤ s4 ≤ pxH`, `s1 + (pxW − s3) < pxW`, `s2 + (pxH − s4) < pxH` |
| `tests/studio/Cases/UiTheme_Test.lua` | skinPieces | `btn_primary` → `art_btn_gold`, `btn_primary`; `plaque` → `art_title_plaque`; `btn_disabled` → nil; `iconPieces("barn")` → `art_barn`, `icon_lotmanager` |

Plus: `python tools/ui/cut_raw.py` twice; `git status --short assets/ui` unchanged after the second run; the 16 batch-1 PNGs unchanged.

## Playtest (Studio, via playtester)
Hooks only via `execute_luau` (`StudioJoinHook`, `StudioUiHook` "press"/"probe"/"skins"/"openmanager").
0. Compare Studio Source sizes of every changed script with disk; read the client viewport first (1x1 → layout and screenshot readings BLOCKED by PC-22; property readings still run).
1. `skins`: record `ready`/`total` (expect 84/84) and reasons. TimedOut again → steps 2–4 read the fallback (v2 or flat) and art readings are BLOCKED (Studio load timeout), not FAIL.
2. Shop window: `FrameSkin.Image` = `art_window_frame` content, SliceCenter `(84,84,380,396)`; a Primary button's `Skin` = `art_btn_gold`; `Garland` TileSize X = `256 * height / 27`; `SnowCap` has `SnowMid` only.
3. `openmanager ""`: selected tab `Skin` = `art_tab_gold`; title plaque `Skin` = `art_title_plaque`; title icon = `art_barn`.
4. Save panel: card `Skin` = `art_card_small`. 5. `probe ""` 0 problems, `plaqueChecked` > 0 with 0 plaque problems.
6. Desktop and phone screenshots of HUD, shop window, Lot Manager, save panel (BLOCKED while the viewport is 1x1).

## Acceptance
- `lune run tools/check.luau` PASS, tests = previous + 3 (one extended); `ui_assets.luau check` ok (84); `status` 84 ok (pending reported).
- Backlog (a)–(d) met; (e) Studio 1–6 PASS or BLOCKED only for load timeout / PC-22.
- Files table committed, nothing from `raw/`; cut step reproducible.

## Out of scope
Close X wiring (ICONS2), ICONS2/ICONS3 icons, spare pieces `art_btn_green`/`art_tab_green` wiring, pressed-state art, `SkinPreload`, removing v2 pieces.
