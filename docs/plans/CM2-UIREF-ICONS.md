# CM2-UIREF-ICONS — Our own illustrated icons, batch 1 (part a of the split)

Planner `planner`; implementer `implementer-high`; `playtester`; `reviewer`; pipeline `cm2-task`. Everything is decided; if something is missing, stop and report.

## Goal
HUD tiles, LM tabs, pills, save emblems and plot picker arrows show the owner's illustrated icons (15 + 1 mirrored); tinted icons stay as fallback until an image is ready.

## Source of truth
Backlog entry (a)–(d); PRODUCT_SPEC and DECISION_LOG 2026-11-30 "UI structure follows the reference" (tool and date per icon); `docs/UI_ICON_BRIEF.md` "Must have".
**Split (entry allows it):** this plan = `icon_sheet_1.png`. Skins (frames sheet, strips, title plaque, barn icon) → CM2-UIREF-ICONSb; batch 2 (entry (e)) → CM2-UIREF-ICONS2; both add rows to `cut_raw.py` `SOURCES`.

## Implementer tier
Tier: M. Reason: image-cleaning tool with connected components plus an icon render path change in `UiKit` used by six client modules; client and tooling only (no save, money, remote).

## Skill checks
- gui: art never changes a control's size or layout; fallback until ready; images not Active/Interactable; `probe ""` 0.
- localization: no new or changed player text (arrow glyphs stay, hidden while art shows).
- luau-core: `if` expressions, no `and/or` with falsy values, no `pairs` order dependence.
- tooling: cut step deterministic; `UiAssets.lua` only via `generate`.
- collaboration: upload with the existing key; nothing published, no paid product.

## Files
| File | New/Change | Purpose |
|---|---|---|
| `tools/ui/cut_raw.py` | New | cut, clean, PNGs, manifest entries |
| `assets/ui/png/art/*.png` | New (16) | derived icons |
| `assets/ui/manifest.json`, `uploads.json`, `src/shared/UiAssets.lua` | Change | entries; generated records, IDs |
| `tools/ui/lib/Pipeline.luau` | Change | art names; upload basename |
| `src/shared/UiTheme.lua` | Change | `ArtIcons`, `IconFallback`, `iconPieces` |
| `src/client/UiKit.lua` | Change | art render path, `setArtImage` |
| `src/client/SavePanel.lua`, `StockingMode.client.lua`, `PlotPicker.lua` | Change | icon names |
| `assets/ui/README.md` | Change | provenance |
| `tests/tools/ui_assets.luau`, `tests/studio/Cases/UiAssets_Test.lua`, `UiTheme_Test.lua` | Change | tests |

Commit exactly these. Never commit or change `assets/ui/raw/` (stays untracked; `title_banner.png` gitignored, unused); no `.gitignore` change.

## Data and config
`cut_raw.py` `SOURCES` (one row): `icon_sheet_1.png`, cols 5, rows 3, `low` 128, `high` 235, names row by row:
`tile_shop, tile_quests, tile_gamepass, tile_layout, tile_decorate, tab_supplier, tab_catalog, tab_pricing, tab_employees, tab_land, tab_analytics, emblem_save, icon_cash, icon_reputation, arrow_left`; extra `arrow_right` = `arrow_left` flipped left-right (`Image.FLIP_LEFT_RIGHT`). Measured 2026-12-02: alpha ≥ 128 gives 15 components of 43k–69k px, one per cell, plus a 1.4k px sparkle (dropped); icons cross the grid lines, so never crop by grid.

Manifest entry per piece: `{"name": "art_<stem>", "file": "art/<stem>.png", "logicalSize": [64, 64], "pixelSize": [256, 256], "tint": false, "source": "icon_sheet_1.png r<row>c<col>"}` (arrow_right: `"source": "icon_sheet_1.png r3c5 mirrored"`). Top-level `"artSource": "Owner's own images, ChatGPT image tool, 2026-12-01, own motifs (assets/ui/raw, not committed); cut by tools/ui/cut_raw.py"`.

`UiTheme.ArtIcons` (icon name → piece): `shop=art_tile_shop, quests=art_tile_quests, gift=art_tile_gamepass, layout=art_tile_layout, decorate=art_tile_decorate, supplier=art_tab_supplier, catalog=art_tab_catalog, pricing=art_tab_pricing, employees=art_tab_employees, land=art_tab_land, analytics=art_tab_analytics, emblem=art_emblem_save, cash=art_icon_cash, reputation=art_icon_reputation, arrowleft=art_arrow_left, arrowright=art_arrow_right`.
`UiTheme.IconFallback` (name → tinted icon key): `layout=row, decorate=decor, emblem=tree, catalog=tree` (arrowleft/arrowright have no tinted fallback).

## Steps
0. **TimedOut check first.** `TimedOut` = no `PreloadAsync` status callback within 10 s in each of 3 rounds (`SkinPreload.endRound`); a wrong or moderated ID answers `Failure`, and these 54 IDs were 54/54 ready on 2026-11-28. So it is a Studio-side load timeout (likely the hidden 1x1 Play viewport, PC-22), not an ID fault. Run `lune run tools/ui/ui_assets.luau status`: expect `54 ok`; otherwise stop and report. No `UiSkins`/`SkinPreload` change.
1. `tools/ui/cut_raw.py` (Python 3.12 + Pillow as `crop_sheet.py`; run `python tools/ui/cut_raw.py` from the repo root). Per source: (a) missing → `CUT_RAW_MISSING <file>`, exit 1; (b) alpha a<low→0, a≥high→255, else `round((a-low)*255/(high-low))`; (c) 4-connected components of alpha>0 over the whole sheet; cell = `(floor(cy*rows/H), floor(cx*cols/W))` of the centroid; keep the largest per cell, all else alpha 0; no component ≥ 5000 px in a cell → `CUT_CELL_EMPTY <file> r<r>c<c>`, exit 1; (d) erode 1 px (kept pixel with a 4-neighbour outside its component → alpha 0; removes the fringe); (e) crop bbox, scale `240/max(w,h)` with `Image.LANCZOS`, paste centred at `((256-w')//2, (256-h')//2)` on transparent 256×256; (f) alpha < 8 → 0; (g) bleed: each alpha-0 pixel gets the RGB of the nearest alpha ≥ 128 pixel (multi-source 4-neighbour BFS, seeds row-major), alpha stays 0; (h) save `assets/ui/png/art/<stem>.png` (`optimize=True`). Rewrite `manifest.json`: drop `art_*` pieces, append new ones sorted by name, set `artSource`, `json.dump(indent=1, ensure_ascii=False)` + newline. Print `[CUT] wrote 16 pieces`.
2. `Pipeline.luau`: add `ART_NAMES` (the 16 `art_*` names) to `requiredNames()` (70 names). In `upload`, pass `fileName = string.match(piece.file, "[^/]+$")`. Then run `check`, `upload` (16 new; v2 records skipped), `status` (expect 70 ok, else wait and rerun `upload` to resolve; report pending ones), `generate`.
3. `UiTheme.lua` (next to `LotManagerTabs`): `ArtIcons`, `IconFallback` as above; `function UiTheme.iconPieces(name: string): (string?, string)` returns `ArtIcons[name]` and `"icon_" .. (IconFallback[name] or name)`.
4. `UiKit.lua`: `iconContent(name)` → `(string?, boolean)`: ready art piece content (true), else the tinted piece's (false). Art: `ImageColor3 = Color3.new(1, 1, 1)`, accents ignored. `iconBadge`: art → `Back.Visible = false`, icon `px`; else `Back.Visible = true`, `px - 10`. `layoutIcon` with badge: art → Back hidden, icon `occupied`; no badge: today's size. Padding and positions unchanged.
5. `UiKit.setArtImage(target: TextButton, name: string)`: when `UiTheme.ArtIcons[name]` is ready, an ImageLabel `ArtImage` (BackgroundTransparency 1, ScaleType Fit, Size `UDim2.new(1, -8, 1, -8)`, AnchorPoint/Position centre, ZIndex `zLayer.icon`, Active/Interactable false) and `setTextShown(target, false)`; not ready → no `ArtImage`, text shown. Idempotent; re-runs through `UiSkins.onReady`.
6. Call sites: `SavePanel.lua` both `iconBadge(..., "tree", ..., "Red", "Gold")` → `"emblem"`; `StockingMode.client.lua` `addActionTile("LayoutTile", "layoutTile", 10, "row", ...)` → `"layout"` (the Row button keeps `"row"`); `PlotPicker.lua` after creating `prev`/`nextButton`: `UiKit.setArtImage(prev, "arrowleft")`, `UiKit.setArtImage(nextButton, "arrowright")`. All other sites change through the global mapping.
7. `assets/ui/README.md`, section "Illustrated icons (CM2-UIREF-ICONS)": owner, ChatGPT image tool, 2026-12-01, own motifs from `docs/UI_ICON_BRIEF.md`, no reference images as input; sheet name and its `sha256sum`; raw sheets not committed; command `python tools/ui/cut_raw.py`; amend the "no AI-generated art" line for `art_*` (DECISION_LOG 2026-11-30).

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| `tests/tools/ui_assets.luau` | art pieces are required | `requiredNames()` has 70 names incl. all 16 `art_*` |
| `tests/tools/ui_assets.luau` | the committed manifest passes check (existing) | covers the 16 new PNGs |
| `tests/studio/Cases/UiAssets_Test.lua` | art pieces | every `UiTheme.ArtIcons` value is in `UiAssets.Pieces`, `tint == false`, size `{64, 64}` |
| `tests/studio/Cases/UiTheme_Test.lua` | iconPieces | `shop` → `art_tile_shop`, `icon_shop`; `layout` → `art_tile_layout`, `icon_row`; `emblem` → tinted `icon_tree`; `close` → nil, `icon_close`; every `IconFallback` target is a v2 icon key |

Plus: run `python tools/ui/cut_raw.py` twice; `git status --short assets/ui` unchanged after the second run.

## Playtest (Studio, via playtester)
Hooks only through `execute_luau` (`StudioJoinHook`, `StudioUiHook` "press"/"probe"/"skins"/"openmanager").
0. Compare Studio Source sizes of every changed script with disk; read the client viewport (1x1 → layout and screenshot readings BLOCKED by PC-22, property readings still run).
1. `skins`: record `ready`/`total` (expect 70/70) and reasons. If TimedOut again: steps 2–5 read the fallback (tinted icon, `Back` visible, arrow glyph text shown) and the art readings are BLOCKED (Studio load timeout), not FAIL.
2. HUD: `ShopButton`/`QuestsButton`/`GamepassButton` icon `Image` = `art_tile_shop`/`_quests`/`_gamepass` content, `ImageColor3` white, `Back.Visible` false; Cash/Reputation pills `art_icon_*`; `LayoutTile` `art_tile_layout`.
3. `openmanager ""`: Supplier, Pricing, Employees, Land tab icons = their `art_tab_*`.
4. Save panel: card `Emblem` icon = `art_emblem_save`. 5. Plot picker: `Prev`/`Next` `ArtImage` = `art_arrow_left`/`_right`, text hidden.
6. `probe ""` 0; desktop and phone screenshots of HUD, Lot Manager, save panel (BLOCKED while the viewport is 1x1).

## Acceptance
- `lune run tools/check.luau` PASS, tests = previous + 4; `ui_assets.luau check` ok (70); `status` 70 ok (pending ones reported).
- Files table committed, nothing from `raw/`; cut step reproducible.
- Studio 1–6 PASS, or BLOCKED only for load timeout / PC-22.

## Out of scope
ICONSb, ICONS2, ICONS3; `UiSkins`/`SkinPreload`; SupplierTab demand chevrons; SavePicker back button; removing v2 icons.
