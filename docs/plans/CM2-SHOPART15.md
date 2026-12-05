# CM2-SHOPART15 — Cut Batches 15-16 and the first 4 product pictures, PC upload entry

## Goal
Owner's SHOPAPPEAL pictures cut into `assets/ui/png/art/` and the manifest; after his upload (PC-55) the SHOPAPPEAL a/b/c fallbacks show them.

## Source of truth
Backlog 38h; `docs/art/OWNER_UI_PROMPTS.md` Batches 15-17 (keys); precedent `docs/plans/CM2-EVENTART.md` Phase A/B1. Base chat 2026-12-05: owner files are never renamed or moved, only mapped in `cut_raw.py`. No agent-drawn art.

## Implementer tier
Tier: S. Reason: config rows, an env var and a fit mode in `cut_raw.py`; art and docs only, no runtime code.

## Skill checks
- collaboration: raw files stay untracked owner files (never staged, moved, renamed, edited); provenance via `ART_SOURCE`/`source`.
- tooling: deterministic output; every existing PNG byte-identical after the re-cut (`git diff --stat` shows only the new files).
- gui: `toast_plate` is a 9-slice; holly ends must lie outside the slice centre.
- localization: no text in any picture.

## Mapping (checked by the planner on the raw files)
| Raw file (main checkout `assets/ui/raw/`) | Cell | Stem → key `art_<stem>` |
|---|---|---|
| `icon_sheet_14.png` (= Batch 15, 3×2) | r1c1..r2c3 | `btn_cash_plus`, `offer_cash`, `chip_clock`, `chip_trend`, `chip_multiplier`, `toast_star` |
| `icon_sheet_15.png` (= Batch 16, 2×2) | r1c1, r2c1 | `toast_plate`, `fx_confetti` (ribbon) |
| `icon_sheet_15.png` | r1c2, r2c2 | `fx_sparkle`, `fx_burst` |
| `lantern_boardwalk.png` | 1×1 | `product_DecorLanternBoardwalk` |
| `classic_farm_truck.png` | 1×1 | `product_DecorFarmTruck` |
| `giant_snow_globe_v2.png` | 1×1 | `product_DecorSnowGlobe` |
| `workshop_elf_v2.png` | 1×1 | `product_DecorWorkshopElf` |
`giant_snow_globe.png` and `workshop_elf.png` (v1) are not used.

## Files
| File | Change |
|---|---|
| `tools/ui/cut_raw.py` | env var, fit mode, 7 `SOURCES` rows, 5 `LAYOUTS` rows |
| `assets/ui/png/art/*.png` | 14 new |
| `assets/ui/manifest.json` | 14 new `art_` entries (written by the tool) |
| `docs/CLAUDE_BACKLOG.md`, `docs/BACKLOG_INDEX.md` | PC-55, PC-46 delta, row 38h status, new row 38h2 |

## Steps, Phase A (now)
1. `RAW_DIR = os.environ.get("CM2_RAW_DIR") or os.path.join(ROOT, "assets", "ui", "raw")` (the raw files live only in the main checkout).
2. `finish(piece, canvas=CANVAS)`: use `fit = canvas * FIT // CANVAS` and `canvas` in place of `FIT`/`CANVAS`; default output unchanged. In `cut_source`: `layout is None` → `finish(cell_img)`; `layout[0] == "fit"` → `finish(cell_img, layout[1][0])`; else `finish_layout(...)` as today. `main` unchanged (logical = pixel // 4).
3. `SOURCES` rows, appended after `icon_sheet_13.png` (`min_part` 100 on all; `low`/`high` 128/235 unless given):
   - `icon_sheet_14.png` 3×2, names as in the mapping.
   - `icon_sheet_15.png` 2×2, names `["toast_plate", None, "fx_confetti", None]`.
   - `icon_sheet_15.png` 2×2, `low` 24, `high` 255, names `[None, "fx_sparkle", None, "fx_burst"]` (keeps the soft glow; two rows on one file: `icon_sheet_8.png` precedent).
   - four 1×1 rows, one per product file, names as in the mapping.
4. `LAYOUTS`: `"toast_plate": ("slice", (600, 200), (120, 64, 480, 136))`; `"product_DecorLanternBoardwalk"`, `"product_DecorFarmTruck"`, `"product_DecorSnowGlobe"`, `"product_DecorWorkshopElf"`: `("fit", (512, 512), None)`. Other new stems: icon mode (256, logical 64).
5. From the worktree root: `CM2_RAW_DIR="C:/Users/valen/OneDrive/Dokumente/ChatGPT/Christmas Market/assets/ui/raw" python tools/ui/cut_raw.py` → `[CUT] wrote 149 pieces`; `lune run tools/ui/ui_assets.luau check` ok.
6. Check the 14 PNGs over dark and light backgrounds: one whole motif, no neighbour bits, no text, soft glow on sparkle and burst (burst centre transparent). `CUT_CELL_EMPTY`, a broken piece or a visible fringe → stop and report; no threshold tuning.
7. Commit 1 `art: cut Batches 15-16 and 4 product pictures (CM2-SHOPART15)`: `cut_raw.py`, 14 PNGs, manifest. Never stage `assets/ui/raw/`.
8. Docs commit (`docs: PC-55 upload entry and SHOPART15 status (CM2-SHOPART15)`), PC-46 format:
   - **PC-55 Upload der SHOPAPPEAL-Bilder (CM2-SHOPART15)**; Art: sonstiges; Problem: 14 geschnittene Bilder (Keys oben) warten auf deinen Upload. Schritte: PowerShell im Projektordner, `ROBLOX_OPEN_CLOUD_API_KEY` und `CM2_ART_CREATOR` gesetzt: `lune run tools/ui/ui_assets.luau upload; lune run tools/ui/ui_assets.luau status`; dann im Chat „PC-55 erledigt“. Prüfen: `assets/ui/uploads.json` hat für alle 14 Keys eine `imageId`; `status` meldet sie `ok`. Blockiert: CM2-SHOPART15 Phase B. Danach: CM2-SHOPART15 Phase B. WIP-Branch: none. Seit: 2026-12-05, implementer.
   - PC-46 step 4: replace „(der Agent benennt es in `icon_sheet_14.png` um)“ with „aber nicht `icon_sheet_14.png` oder `icon_sheet_15.png` (schon Batch 15/16); der Agent übernimmt den Namen“; Prüfen: drop „oder `icon_sheet_14.png` dort“.
   - Row 38h: status „Phase A done (<SHA>), waits on PC-55“. New row 38h2 **CM2-SHOPART17B** · S · Depends: owner delivers the other 11 Batch-17 pictures. Do: map each by content to `product_<Key>` (table rows 5-15), one 1×1 `SOURCES` row and a `fit` `LAYOUTS` row each as in this plan, PC upload entry, `generate`. Accept: like this plan. Index rows updated (CM2-BLIDX).

## Phase B (after PC-55)
`lune run tools/ui/ui_assets.luau generate`; commit `UiAssets.lua` and `uploads.json` with a Studio case in `tests/studio/Cases/UiAssets_Test.lua`: `"Batch 15-17 keys (CM2-SHOPART15)"`, `expect.truthy(UiAssets.Pieces[key], key)` for the 14 keys. Studio look: add one line to "Studio-Test ausstehend" (HUD +, offer pop-up, shop card of the 4 decor products, purchase toast and celebration).

## Acceptance
- Phase A: `ui_assets.luau check` ok; `lune run tools/check.luau` PASS, test count unchanged; diff = A7 files only, no existing PNG changed; PC-55 filed. (Row 38h's `status` check is impossible before the upload; `check` replaces it.)
- Phase B: the 14 keys in `UiAssets.Pieces`; check PASS; Studio line queued.

## Out of scope
38h2 pictures, PC-46 badge, wiring, any drawn pixels.
