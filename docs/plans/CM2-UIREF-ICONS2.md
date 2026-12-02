# CM2-UIREF-ICONS2 — Illustrated icons, batch 2 (`icon_sheet_2.png`)

Planner `planner`; implementer `implementer-high`; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
The wired places of the entry show the owner's illustrated art; today's tinted icon or text stays until an image is ready.

## Source of truth
Backlog entry (a)–(e); plans `CM2-UIREF-ICONS.md`, `CM2-UIREF-ICONSb.md`; `docs/UI_ICON_BRIEF.md` "Batch 2".
**Corrections to the entry:** `status` expects **102** ok (70 + 14 ICONSb + 18), not 88. Measured 2026-12-02: the sheet's alpha never reaches 255 (max 254), so `high` is **250** (with 255 no icon would be opaque). 235/250 gives one component per cell (≥ 18.6k px; each gingerbread group is one).

## Implementer tier
Tier: M. Reason: cut row, a skin fallback chain in `UiSkins`, the close path in `UiKit`, wiring in eight modules; client and tooling only.

## Skill checks
- gui: art never changes a control's size, position or box; images Active/Interactable false; `probe ""` 0 problems, plaque problems 0.
- gui: fallback art → tinted icon / v2 skin → text or flat; re-applied via `UiSkins.onReady`.
- localization: no new or changed player text.
- luau-core: `if` expressions, no `and/or` with falsy values, no `pairs` order
- tooling: cut deterministic (second run changes no file; the 30 earlier PNGs byte-identical); `UiAssets.lua` only via `generate`.
- collaboration: existing upload key; nothing published, no paid product; done = verified with evidence.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tools/ui/cut_raw.py` | Change | one `SOURCES` row |
| `assets/ui/png/art/*.png` | New (18) | derived icons |
| `manifest.json`, `uploads.json`, `UiAssets.lua` | Change | entries, IDs |
| `tools/ui/lib/Pipeline.luau` | Change | 18 names in `ART_NAMES` |
| `src/shared/UiTheme.lua` | Change | maps below |
| `src/shared/UiStyle.lua` | Change | `SkinState.corner`, corner close skin |
| `src/client/UiSkins.lua` | Change | fallback chain, `resolve` |
| `src/client/UiKit.lua` | Change | close art, `IconHidden`, error badge, rotation |
| 8 client modules of step 7 | Change | wiring |
| `assets/ui/README.md` | Change | provenance |
| tests below | Change | tests |

Commit exactly these; never `assets/ui/raw/` or `.gitignore`.

## Data and config
`SOURCES` row after batch 1: `icon_sheet_2.png`, cols 6, rows 3, `low` 235, `high` 250, names: `status_done, status_no, status_open, status_locked, btn_close, btn_trash, btn_rename, tree_douglas, tree_fraser, tree_noble, tree_spruce, icon_timer, icon_hot, icon_order, team_1, team_2, team_3, team_4`. Icon mode (no `LAYOUTS`).

`UiTheme` additions (— = no tinted fallback: text as today):

| Icon name | `ArtIcons` | `IconFallback` |
|---|---|---|
| statusdone / statusopen / statuslocked | art_status_done / _open / _locked | place |
| statusno | art_status_no | close |
| trash, rename | art_btn_trash, art_btn_rename | — |
| treedouglas, treefraser, treenoble, treespruce | art_tree_douglas, _fraser, _noble, _spruce | tree |
| timer | art_icon_timer | clock |
| hot | art_icon_hot | chevronleft |
| order | art_icon_order | — |
| team1 … team4 | art_team_1 … art_team_4 | — |

- `UiTheme.SpeciesIcons = { DouglasFir = "treedouglas", FrasierFir = "treefraser", NobleFir = "treenoble", BlueSpruce = "treespruce" }`
- `UiTheme.TeamSizeIcons = { Solo = "team1", Duo = "team2", Trio = "team3", Quad = "team4" }`
- `function UiTheme.questStatusIcon(claimed: boolean, locked: boolean, complete: boolean): string` → claimed `"statusdone"`, elseif locked `"statuslocked"`, elseif complete `"place"`, else `"statusopen"`.
- Close X (entry (b) `btn_close` + (e) `art_btn_x`): `ArtSkins.btn_close_corner = "art_btn_x"`, `ArtSkins.btn_close_square = "art_btn_close"`; new `UiTheme.SkinFallback = { btn_close_corner = "btn_close_square", btn_close_square = "btn_close" }`; `skinPieces(name)` returns `ArtSkins[name], SkinFallback[name] or name`; `UiTheme.CloseArt = { art_btn_x = true, art_btn_close = true }`. Desktop corner close: `art_btn_x` → `art_btn_close` (both stretch) → today's skin and X; phones unchanged.

## Steps
0. `ui_assets.luau status` → `84 ok`, else stop and report.
1. `cut_raw.py`: add the row only; two runs → `[CUT] wrote 48 pieces`, the second changes no file.
2. `Pipeline.luau` `ART_NAMES` += 18 (102). `check`, `upload` (18 new), `status` (102 ok; rerun `upload` for pending), `generate`.
3. `UiTheme.lua`: the additions above.
4. `UiStyle.lua`: `SkinState` += `corner: boolean?`; `buttonSkin`: `kind == "close"` → `if state.corner == true then "btn_close_corner" else "btn_close"`.
5. `UiSkins.lua`: `resolved(name)` walks at most 4 steps: `art, nextName = skinPieces(current)`; art ready → art; `nextName == current` → current; else `current = nextName`. New `UiSkins.resolve(name: string): string` returns it. `ready`, `content`, `piece`, `isArt` keep their code.
6. `UiKit.lua`:
   - `refreshButtonSkin` passes `corner = button:GetAttribute("KitCorner") == true`.
   - `layoutIcon`: after the name check, `IconHidden == true` → `removeIconParts(target)`, return.
   - `cornerClose` `apply`, desktop: set `KitCorner` true (refresh skin on change); `drawn = UiTheme.CloseArt[UiSkins.resolve("btn_close_corner")] == true`; `IconHidden` = `if drawn then true else nil`; `layoutIcon(button)`; `setTextShown(button, not drawn and iconContent("close") == nil)`. Compact: `KitCorner` nil, `IconHidden` nil, `layoutIcon(button)`, then today's code. `KitKind` stays `"close"` (plaque probe).
   - `iconBadge(parent, name, px, fill, iconColor, tintedRotation: number?)`: in `build`, `icon.Rotation = if isArt then 0 else (tintedRotation or 0)`.
   - `setStatusError`: icon `"close"` → `"statusno"`.
7. Call sites:
   - `QuestPanel.lua`: row build keeps `setIcon(claim, "place", "left")`; in render, filled rows call `UiKit.setIcon(view.claim, UiTheme.questStatusIcon(row.claimed == true, row.locked == true, row.complete == true), "left")`; empty rows `"place"`.
   - `PlotPicker.lua` `redraw`: after `ui.status.Text`, `UiKit.setStatusError(ui.status, not (row.free and not full))`; the no-row branch `UiKit.setStatusError(ui.status, false)`.
   - `WorldLabels.client.lua` line 281: `"close"` → `"statusno"`.
   - `SavePanel.lua`: after creating `rename`: `UiKit.setIcon(rename, "rename", "left", true)`; after `trash`: `UiKit.setArtImage(trash, "trash")`.
   - `SavePicker.client.lua`, `TeamPanel.client.lua`, `TeammateFinder.client.lua` size loops: `UiKit.setIcon(button, UiTheme.TeamSizeIcons[size], "left", true)`.
   - `SupplierTab.lua`: `ensurePicture` icon `UiTheme.SpeciesIcons[row.speciesId] or "tree"`; `setDemand` High → `UiKit.iconBadge(row.frame, "hot", px, "Valid", "Cream", 90)` without `badge.Rotation`; Low unchanged; refresh pill `"clock"` → `"timer"`; after creating `orderTitle`: `UiKit.setIcon(orderTitle, "order", "left")`.
8. `assets/ui/README.md` "Illustrated icons": add `icon_sheet_2.png` (provenance as batch 1), its sha256, thresholds 235/250 and why, the close order.

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required (extend) | 102 names incl. the 18 new |
| `UiAssets_Test.lua` | art pieces (extend) | count 17 → 34 |
| `UiAssets_Test.lua` | art skins (change) | own v2 piece: today's asserts; else the `skinPieces` fallback chain (≤ 4 steps) reaches a `UiAssets.Pieces` name |
| `UiTheme_Test.lua` | skinPieces (extend) | `btn_close_corner` → `art_btn_x`, `btn_close_square`; `btn_close_square` → `art_btn_close`, `btn_close`; `btn_close` → `art_btn_red`, `btn_close` |
| `UiTheme_Test.lua` | iconPieces (extend) | `statusno` → `art_status_no`, `icon_close`; `hot` → `art_icon_hot`, `icon_chevronleft`; `team3` → `art_team_3`, `icon_team3` and `UiAssets.Pieces.icon_team3 == nil` |
| `UiTheme_Test.lua` | questStatusIcon | (t,t,t) done; (f,t,t) locked; (f,f,t) place; (f,f,f) open |
| `UiTheme_Test.lua` | batch 2 icon maps | `SpeciesIcons` keys = `GameConfig.SpeciesOrder`; its and `TeamSizeIcons`' values in `ArtIcons`; `CloseArt` keys are `ArtSkins` values |
| `UiStyle_Test.lua` | button skin (extend) | `kind "close", corner true` → `btn_close_corner`; without corner `btn_close` |

## Playtest (Studio, via playtester)
Hooks only via `execute_luau` (`StudioJoinHook`, `StudioUiHook` "press"/"probe"/"skins"/"openmanager").
0. Studio Source sizes of changed scripts = disk; client viewport first (1x1 → art/layout/screenshot readings BLOCKED by PC-22; then check the fallbacks render and run the Studio unit cases).
1. `skins`: `ready`/`total` (expect 102/102), reasons. TimedOut → read the fallbacks; art readings BLOCKED, not FAIL.
2. Before a save is active (fresh Play; `listPanel` refuses with an active save: stop/start Play to return): `Trash` `ArtImage` = `art_btn_trash` (text hidden) or text `X`; `Rename` icon `art_btn_rename` or none; size tabs `art_team_1`…`_4` or none; plot picker on a taken lot: status `ErrorBadge` icon `art_status_no` (fallback red X badge).
3. Join (`StudioJoinHook`); a corner close: `Skin.Image` = `art_btn_x`, Stretch, no `Icon`, text hidden; fallback slice skin with X icon or glyph.
4. `press` QuestsButton: claim icons = `questStatusIcon`. `openmanager ""`: species pictures, High `Demand` `art_icon_hot` Rotation 0, refresh pill `art_icon_timer`, `OrderTitle` `art_icon_order`.
5. `probe ""` 0 problems, plaque problems 0; desktop and phone screenshots of save panel, quests, Supplier tab, Team panel (BLOCKED while 1x1).

## Acceptance
- `lune run tools/check.luau` PASS, tests = previous + 2 (6 extended); `ui_assets.luau check` ok; `status` 102 ok (pending reported).
- Backlog (a)–(c) and (e) met; (d) Studio 1–5 PASS or BLOCKED only for load timeout / PC-22.
- Files table committed, nothing from `raw/`; cut reproducible.

## Out of scope
ICONS3; phone close; Low demand chevron; other `"close"` icons (Cancel, confirm delete); removing v2 pieces.
