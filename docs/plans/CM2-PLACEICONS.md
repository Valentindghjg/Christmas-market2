# CM2-PLACEICONS — Illustrated placement-bar icons (`icon_sheet_4.png`)

Planner `planner`; implementer `implementer-high`; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
The "Placing <tree>" bar shows the owner's illustrated icons on Rotate, Row, Return, Place, the spacing stepper and Done, and the species art in its header; the break-area bar's Rotate too. Until an image is ready, today's icon shows.

## Source of truth
Backlog entry CM2-PLACEICONS (a)-(c); DECISION_LOG 2026-12-02 "HUD at half size, placement bar fixes, illustrated bar icons" (Done reuses `status_done`, Place gets `btn_place`, stepper gets icons); `docs/UI_ICON_BRIEF.md` "Batch 4"; plans `CM2-UIREF-ICONS3.md` (cut/upload pattern) and `CM2-PLACEBAR.md` (key cap, `layoutIcon`).
**Measured 2026-12-02** (planner, `cut_raw` functions on the sheet): 1536×1024 RGBA, sha256 `aa920d29aca9a7c3cef6f12135bcc2574c0fd2db1fccf0680af109b43a262be4`. Alpha 0 1142k px, 1–127 halo 98k, 128–249 30k, bodies 250–254 303k. With `low` 128 / `high` 235 there are 23 components, all in their own cell, none under 287 px (no noise):

| Cell | Piece | Component sizes (px) |
|---|---|---|
| r1c1 | btn_rotate | 57203 |
| r1c2 | btn_row | 14107, 14031, 13930 (three trees) + 10 dots 287–307 |
| r1c3 | btn_return | 65748 |
| r2c1 | btn_place | 41416, 6696 (arrow) |
| r2c2 | btn_gap_less | 49446, 6426, 6322 |
| r2c3 | btn_gap_more | 21667, 21523, 6004, 5989 |

Largest-only would drop two of the row's trees and every arrow → `min_part` 150 (existing option) keeps all 23.

## Implementer tier
Tier: M. Reason: cut/upload of 6 pieces, a small shared helper and wiring in two client modules; client and tooling only (as CM2-UIREF-ICONS3).

## Skill checks
- gui: art never changes a control's size or position; icon images Active/Interactable false; check every pair that shows together (Rotate icon vs `KeyCap`, stepper icon vs its button, header icon vs plaque text), desktop and phone; `probe "StockingUI"` 0 problems.
- gui: a control is never blank: art → today's tinted icon → text/glyph; re-applied via `UiSkins.onReady` (existing `bindIcon`); on/off state stays in fill and outline (art is drawn with `ArtTint`, accent ignored, as today).
- localization: no new or changed player text.
- luau-core: `if` expressions; no `and/or` with falsy values; no `pairs` order assumptions in tests.
- tooling: cut deterministic (second run changes no file; the 66 earlier PNGs byte-identical); `UiAssets.lua` only via `generate`.
- collaboration: existing upload key; nothing published, no paid product; done = verified with evidence.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `assets/ui/raw/icon_sheet_4.png` | New (commit) | owner sheet (backlog PC-25: this task commits it) |
| `tools/ui/cut_raw.py` | Change | one `SOURCES` row |
| `assets/ui/png/art/btn_rotate.png`, `btn_row.png`, `btn_return.png`, `btn_place.png`, `btn_gap_less.png`, `btn_gap_more.png` | New | derived pieces |
| `assets/ui/manifest.json`, `assets/ui/uploads.json`, `src/shared/UiAssets.lua` | Change | entries, IDs (tools only) |
| `tools/ui/lib/Pipeline.luau` | Change | 6 names in `ART_NAMES` |
| `src/shared/UiTheme.lua` | Change | maps and `iconShown` |
| `src/client/UiKit.lua` | Change | `iconContent` uses `iconShown` |
| `src/client/StockingMode.client.lua`, `src/client/BreakAreaMode.lua` | Change | wiring |
| `assets/ui/README.md` | Change | provenance section |
| `tests/tools/ui_assets.luau`, `tests/studio/Cases/UiAssets_Test.lua`, `tests/studio/Cases/UiTheme_Test.lua` | Change | tests |

Commit exactly these. From `assets/ui/raw/` only `icon_sheet_4.png` (not sheets 1-3, 5 or the other raw files); never `assets/store/`, `.gitignore` or the `docs/art/owner-feedback` changes.

## Data and config
`SOURCES` row appended after `icon_sheet_3.png`: `file` `icon_sheet_4.png`, `cols` 3, `rows` 2, `low` 128, `high` 235, `min_part` 150, names `btn_rotate, btn_row, btn_return, btn_place, btn_gap_less, btn_gap_more`. Icon mode (no `LAYOUTS`). Pieces `art_btn_rotate` … `art_btn_gap_more`, 64×64 logical, tint false.

`UiTheme` additions under `-- CM2-PLACEICONS`:

| Icon name | `ArtIcons` | `IconFallback` (today's icon) |
|---|---|---|
| barrotate | art_btn_rotate | rotate |
| barrow | art_btn_row | row |
| barreturn | art_btn_return | returnbay |
| barplace | art_btn_place | place |
| bargapless | art_btn_gap_less | minus |
| bargapmore | art_btn_gap_more | plus |
| bardone | art_status_done | close |

- `UiTheme.StockingIcons = { Rotate = "barrotate", Row = "barrow", Store = "barreturn", Place = "barplace", GapDown = "bargapless", GapUp = "bargapmore", Done = "bardone" } :: { [string]: string }`
- Existing names (`rotate`, `place`, `close`, …) stay unchanged (used elsewhere).

## Steps
0. `lune run tools/ui/ui_assets.luau status` → `120 ok`, else stop and report.
1. `cut_raw.py`: add the row. `python tools/ui/cut_raw.py` twice → `[CUT] wrote 72 pieces`; the second run changes no file; `git status` shows only the 6 new PNGs and `manifest.json` under `assets/ui/` besides `raw/`.
2. `Pipeline.luau` `ART_NAMES` += the 6 `art_btn_*` names in sheet order (126). `check`, `upload` (6 new), `status` (126 ok; rerun `upload` for pending), `generate`.
3. `UiTheme.lua`: the table entries above (next to the ICONS3/STORM blocks), `StockingIcons` after `AdventIcons`, and after `iconPieces`:
   `function UiTheme.iconShown(name: string, ready: (piece: string) -> boolean): (string?, boolean)` — comment "The piece an icon shows: the art once ready, else the tinted piece once ready, else nil (CM2-PLACEICONS)." Returns `(art, true)` if `art ~= nil and ready(art)`, else `(tinted, false)` if `ready(tinted)`, else `(nil, false)` (pieces from `iconPieces`).
4. `UiKit.lua` `iconContent(name)`: `local piece, isArt = UiTheme.iconShown(name, function(p) return UiSkins.content(p) ~= nil end)`; nil → `return nil, false`; else `return UiSkins.content(piece), isArt`. Behaviour identical to today.
5. `StockingMode.client.lua` `buildBar`:
   - `UiKit.headerBand(header, UiTheme.SpeciesIcons[current.speciesId] or "tree", "left")`.
   - The `icons` table (top placement) becomes `Rotate`, `Row`, `Store`, `Done` → `UiTheme.StockingIcons[id]`; stepper loop `GapDown`/`GapUp` → `UiTheme.StockingIcons[id]` (`IconCenter` kept); Place → `UiTheme.StockingIcons.Place`.
   - Keep `stepperText` and the "-"/"+" glyphs (glyph until the icon image is loaded). No layout, key cap or `render` change.
6. `BreakAreaMode.lua` line ~292: Rotate → `UiTheme.StockingIcons.Rotate` (still "left"); Place and Cancel unchanged.
7. `assets/ui/README.md` new section "Illustrated icons, batch 4 (CM2-PLACEICONS)": owner's own images, ChatGPT image tool, 2026-12-02, motifs from `UI_ICON_BRIEF.md` "Batch 4" (provenance as batch 1, no reference-game input); `icon_sheet_4.png` is committed (unlike sheets 1-3; owner PC-25 / backlog); sha256, 3×2, 1536×1024; the 6 pieces (72 `art_*` in all); thresholds and `min_part` with the measurement table above; wiring (`UiTheme.StockingIcons`, Done = `art_status_done`, header = species art).

Expected look:
| Control | Art ready | Fallback |
|---|---|---|
| Rotate, Row, Return, Done (top icon) | illustrated icon above the label | today's tinted icon |
| Place (left icon) | `btn_place` left of the label | tinted `place` |
| Gap -/+ (centred) | gap art, no glyph | tinted minus/plus; neither ready → "-"/"+" |
| Header | species tree art | tinted `tree` |
| Break-area Rotate | `btn_rotate` left | tinted `rotate` |

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required (extend) | 126 names incl. the 6 `art_btn_*` |
| `UiAssets_Test.lua` | art pieces (extend) | count 44 → 51 (comment `-- CM2-PLACEICONS: + 7 bar icons`) |
| `UiTheme_Test.lua` | placement bar icon maps (CM2-PLACEICONS) (new) | `StockingIcons` has exactly the 7 keys above; each value in `ArtIcons`; `UiAssets.Pieces[ArtIcons[v]]` exists; `iconPieces` fallbacks: barrotate→`icon_rotate`, barrow→`icon_row`, barreturn→`icon_returnbay`, barplace→`icon_place`, bargapless→`icon_minus`, bargapmore→`icon_plus`, bardone→`icon_close`, each in `UiAssets.Pieces`; `ArtIcons.bardone == "art_status_done"` |
| `UiTheme_Test.lua` | iconShown falls back (CM2-PLACEICONS) (new) | fake ready sets: all ready → `("art_btn_rotate", true)` for barrotate; only `icon_rotate` → `("icon_rotate", false)`; empty → `(nil, false)`; `iconShown("close", all)` → `("icon_close", false)` (no art) |

## Playtest (Studio, via playtester)
No new runner step. Not run now (client UI only, not a milestone's last task): queue in "Studio-Test ausstehend"; desktop visual readings BLOCKED until PC-22 (viewport 1x1), phone readings until PC-14.
0. Studio Source sizes of the changed scripts = disk; `skins` ready/total 126/126 (TimedOut → read fallbacks, art readings BLOCKED, not FAIL).
1. Desktop 1568x730, open placement at a delivered bay: `StockingBar/Rotate|Row|Store|Done/Icon` Image = the art content, ImageColor3 = `ArtTint`; `Place/Icon` = `art_btn_place`; Row on → `GapDown/GapUp` show art, Text ""; `Header` icon = the species' `art_tree_*`; button sizes unchanged; `KeyCap` box does not intersect `Rotate/Icon`; `probe "StockingUI"` 0 problems; screenshot.
2. Break area placement: `Rotate/Icon` = `art_btn_rotate`.
3. Phone 844x390 and 667x317 (PC-14): same readings, `probe` 0.
4. `runPlaytest {mode="smoke"}` PASS (with the batch).

## Acceptance
- `lune run tools/check.luau` PASS; tests = baseline + 2 (1087/1087 from 1085); `ui_assets.luau check` ok; `status` 126 ok, 0 pending, 0 unresolved.
- Backlog (a) and (b) by steps 1-7 and the tests; PLACEBAR "Rotate key cap clears the Rotate icon" still PASS; (c) by playtest 1-4 (queued).
- Cut reproducible; Files table committed, nothing else from `raw/`.

## Out of scope
New layout, sizes or key cap rules; icons for size segments, break-area Place/Cancel; `cut_raw.py` main guard; sheet 5 (CM2-ADVTILE).
