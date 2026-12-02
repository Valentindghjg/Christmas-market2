# UI v2 images (CM2-VIBE4b)

Source: Figma file tdqR6YjMoXikKkTFAGLCb7 'Christmas Tree Village UI', node 10:326 'EXPORT SHEET (v2 skins)', exported 2026-11-28 at 4x (PNG). Our own design (Claude for the owner); no third-party assets.

## Provenance and licence
- Owner approval: 2026-11-28 ("perfekt, ein Meisterwerk"; look exactly from Figma, in very high quality).
- Our own design, drawn for the owner in Figma. No third-party art, no Toolbox assets. The `png/` pieces are not AI-generated; the only AI-assisted art is the `art_*` set in `png/art/` (see "Illustrated icons" below; DECISION_LOG 2026-11-30).
- `png/` holds 54 files: 9-slice skins, snow and garland tiles and 34 icons. They are 4x exports with true alpha, cut from the Figma export sheet by `src/crop_sheet.py`; `manifest.json` lists every piece (`logicalSize`, `pixelSize`, `tint`, `sliceCenterPx`, `sliceScale`, `tileSizeLogical`).
- `src/ui_v2_spec.md` is the design spec; `src/ui_v2_svgs.js` holds the SVG sources of the icons and tiles (`ICONS` has the 34 icon keys).
- Provenance of the alpha: the Figma export sheet was exported twice (white and black backing, Figma node 10:326 / 11:457, at 4x) and the true alpha was computed from the difference of the two. `src/crop_sheet.py` then cuts the matted sheet into the 54 files.

## Upload and regenerate
Needs `ROBLOX_OPEN_CLOUD_API_KEY` (assets write) and `CM2_ART_CREATOR` (`user:<id>` or `group:<id>`). The key is only sent in request headers and never printed.

```
lune run tools/ui/ui_assets.luau check             # manifest, files, PNG headers, slice rects
lune run tools/ui/ui_assets.luau upload [--force]  # changed PNGs as Decals, records in uploads.json
lune run tools/ui/ui_assets.luau generate          # writes src/shared/UiAssets.lua
lune run tools/ui/ui_assets.luau status            # Asset Delivery state per image (ok / pending)
```

- `uploads.json` keeps one record per piece (`sha256`, `decalId`, `imageId`, `uploadedAt`). A piece whose sha256 matches its record is never uploaded again unless `--force`. The file is saved after every piece, so a stopped run resumes.
- Uploads are Decals; the Image ID used by `ImageLabel.Image` is read from the downloaded Decal (`imageIdFromDecal`). A record with a null `imageId` is resolved on the next `upload` run without a new upload.
- A transport error after the POST is ambiguous (`ART_UPLOAD_AMBIGUOUS`): it is never retried and nothing is recorded; check the Creator Dashboard.
- `generate` is deterministic (sorted names); a piece without an Image ID becomes `id = 0`.

The game never shows a blank control: pending or rejected images (id 0, or `UiAssets.Enabled = false`) fall back to the flat code look (CM2-VIBE4c).

## Illustrated icons (CM2-UIREF-ICONS)
- Owner's own images, made with the ChatGPT image tool on 2026-12-01 from our own motifs in `docs/UI_ICON_BRIEF.md`; no reference-game image was used as input (DECISION_LOG 2026-11-30, "UI structure follows the reference").
- Source sheet: `icon_sheet_1.png` (sha256 `b988454a8d427edd2e551d44e2f3e051dfee70e34832309ba0a555cddaad8b32`), 5 x 3 icons. The raw sheets live in `assets/ui/raw/` and are not committed.
- `png/art/` holds the 16 derived pieces (`art_*`, 64 x 64 logical, 256 x 256 px, not tinted; `art_arrow_right` is the mirrored `art_arrow_left`). `manifest.json` carries `artSource` and each piece's `source` cell.
- Regenerate from the repository root: `python tools/ui/cut_raw.py` (Python 3.12 + Pillow; deterministic). Then `lune run tools/ui/ui_assets.luau check`, `upload`, `status`, `generate`.
- The game keeps the tinted v2 icon (`UiTheme.IconFallback`) until an art piece is ready.

## Illustrated icons, batch 2 (CM2-UIREF-ICONS2)
- Owner's own images, made with the ChatGPT image tool from our own motifs in `docs/UI_ICON_BRIEF.md` "Batch 2" (same provenance as batch 1: DECISION_LOG 2026-11-30, "UI structure follows the reference"; no reference-game image was used as input). The raw sheet lives in `assets/ui/raw/` and is not committed.
- Source sheet: `icon_sheet_2.png` (sha256 `d134e33ed2737a1e26c0f51fad661bdafef00546fc5dcb6a0b7c042ea192e68d`), 6 x 3 icons. `png/art/` gains 18 derived pieces (48 `art_*` in all, 64 x 64 logical, not tinted): `art_status_done`, `art_status_no`, `art_status_open`, `art_status_locked`, `art_btn_close`, `art_btn_trash`, `art_btn_rename`, `art_tree_douglas`, `art_tree_fraser`, `art_tree_noble`, `art_tree_spruce`, `art_icon_timer`, `art_icon_hot`, `art_icon_order`, `art_team_1` to `art_team_4`.
- Alpha thresholds 235 / 250 (`low` / `high` in `tools/ui/cut_raw.py`): measured on this sheet, its alpha never reaches 255 (maximum 254), so with 255 no icon would become opaque; 235 / 250 gives one component per cell (at least 18.6k px, each gingerbread group is one component).
- Close order on desktop: `art_btn_x` (corner close skin, stretch), then `art_btn_close` (square close skin), then today's `btn_close` skin with the X icon or glyph (`UiTheme.SkinFallback`, `UiSkins.resolve`). Phones keep the square close skin.

## Illustrated icons, batch 3 (CM2-UIREF-ICONS3)
- Owner's own images, made with the ChatGPT image tool from our own motifs in `docs/UI_ICON_BRIEF.md` "Batch 3" and "Later" (same provenance as batch 1: DECISION_LOG 2026-11-30, "UI structure follows the reference"; no reference-game image was used as input). The raw sheet lives in `assets/ui/raw/` and is not committed.
- Source sheet: `icon_sheet_3.png` (sha256 `6358dce85c48283d7cd834ead0b1b2f0dd9e082718850276e9f79521b6d2cc54`), 6 x 3 icons, 1774 x 887 RGBA. `png/art/` gains 18 derived pieces (66 `art_*` in all, 64 x 64 logical, not tinted): `art_icon_storm`, `art_icon_netting`, `art_icon_cocoa`, `art_icon_radio`, `art_icon_track_jolly`, `art_icon_track_calm`, `art_icon_track_dreamy`, `art_icon_track_merry`, `art_icon_decor_shop`, `art_staff_cashier`, `art_staff_worker`, `art_staff_manager`, `art_mood_bargain`, `art_mood_fair`, `art_mood_pricey`, `art_mood_toohigh`, `art_advent_door`, `art_advent_special`.
- Alpha thresholds 128 / 235 (`low` / `high`, as batch 1), measured on this sheet: alpha 0 background (556k px) with a 1 to 127 halo (166k px), icon bodies 250 to 254 (776k px), only 1538 px at 255. This gives one main component per cell (at least 32k px) and joins the cocoa steam.
- `min_part` 150 (new opt-in `SOURCES` option of `tools/ui/cut_raw.py`): a cell also keeps every detached part of at least 150 px whose centroid lies in the cell: the moon stars (4023, 1268, 927 px, `art_icon_track_dreamy`), the gift sparkles (400, 360, 206, 200 px, `art_advent_special`) and one storm snowflake (212 px). No other part of 50 px or more exists in any cell. Without `min_part` the cut is unchanged.
- Wired: staff cards (`UiTheme.StaffIcons`), Pricing sentiment (`UiTheme.SentimentIcons`), Advent door corner art (`UiTheme.AdventIcons`, `UiKit.setCornerArt`). The nine later icons (storm, netting, cocoa, radio, four tracks, decor shop) are cut and uploaded only: no `ArtIcons` entry yet.

## Illustrated icons, batch 4 (CM2-PLACEICONS)
- Owner's own images, made with the ChatGPT image tool on 2026-12-02 from our own motifs in `docs/UI_ICON_BRIEF.md` "Batch 4" (same provenance as batch 1: DECISION_LOG 2026-11-30, "UI structure follows the reference"; no reference-game image was used as input). Unlike sheets 1 to 3, `assets/ui/raw/icon_sheet_4.png` is committed (owner PC-25 / backlog).
- Source sheet: `icon_sheet_4.png` (sha256 `aa920d29aca9a7c3cef6f12135bcc2574c0fd2db1fccf0680af109b43a262be4`), 3 x 2 icons, 1536 x 1024 RGBA. `png/art/` gains 6 derived pieces (72 `art_*` in all, 64 x 64 logical, not tinted): `art_btn_rotate`, `art_btn_row`, `art_btn_return`, `art_btn_place`, `art_btn_gap_less`, `art_btn_gap_more`.
- Alpha thresholds 128 / 235 (`low` / `high`, as batch 1), measured on this sheet: alpha 0 for 1142k px, a 1 to 127 halo (98k px), 128 to 249 (30k px), bodies 250 to 254 (303k px). 23 components, each in its own cell, none under 287 px (no noise): r1c1 `btn_rotate` 57203; r1c2 `btn_row` 14107, 14031, 13930 (three trees) and 10 dots of 287 to 307; r1c3 `btn_return` 65748; r2c1 `btn_place` 41416 and 6696 (arrow); r2c2 `btn_gap_less` 49446, 6426, 6322; r2c3 `btn_gap_more` 21667, 21523, 6004, 5989.
- `min_part` 150: the largest component alone would drop two of the row's trees and every arrow; 150 keeps all 23 components.
- Wired: the placement bar (`UiTheme.StockingIcons`: Rotate, Row, Return, Place, spacing stepper, Done) and the break-area Rotate. Done reuses `art_status_done` (icon name `bardone`). The bar header shows the species art (`UiTheme.SpeciesIcons`). Until an art piece is ready the tinted icon shows (`UiTheme.IconFallback`, `UiTheme.iconShown`).

## Illustrated icons, batch 5 (CM2-ADVTILE)
- Owner's own images, made with the ChatGPT image tool on 2026-12-02 from our own motifs in `docs/UI_ICON_BRIEF.md` "Batch 5" (same provenance as batch 4; no reference-game image was used as input). `assets/ui/raw/icon_sheet_5.png` is committed (owner PC-26).
- Source sheet: `icon_sheet_5.png` (sha256 `5d2725b36020db517ecf985481a474aeddc7458216a32c641d26d980b0f3fd30`), 3 x 3 pieces in brief table order, 1254 x 1254 RGBA. Alpha thresholds 128 / 235; 31 components, each in its own cell: one body per cell, 19 stars (155 to 4814 px) in r1c2 `tile_event` and 4 sparkles (117 to 391 px) in r3c1 `advent_door_ready`. `min_part` 100 keeps all 31 (150 would drop two sparkles).
- 9 derived pieces (81 `art_*` in all): `art_tile_advent`, `art_tile_event`, `art_tile_lotmanager`, `art_tile_settings`, `art_advent_wreath`, `art_advent_door_closed`, `art_advent_door_ready`, `art_advent_door_opened` (64 x 64 logical, not tinted) and `art_snow_cap` (105 x 33 logical, 420 x 132 px, 9-slice centre 72, 40, 348, 44; rounded ends about 60 px wide, drips to the bottom edge).
- Wired: the Advent and Event rail tiles (`tileadvent`, `tileevent`), the computer menu's Lot Manager and Settings tiles (`UiTheme.ComputerMenu.art`, now with the `art_` prefix) and the HUD tile snow caps (`UiTheme.ArtSkins.snow_cap`, kind "cap" in `UiKit.snowCap`; fallback the strip). The door and wreath pieces are for CM2-ADVART (the ready door is about 12 % smaller in its canvas: its sparkles widen the bbox).

## Advent backdrop (CM2-ADVART)
- Batch 5 (owner's own image, made with the ChatGPT image tool on 2026-12-02 from our own motif; no reference-game image was used as input). `assets/ui/raw/advent_backdrop.png` is committed (owner PC-26).
- Source: `advent_backdrop.png` (sha256 `91791c8d27c76123f84cd6d395127a9da6a76ede87f3f440be8d0a5768cff0b1`), 1 x 1 piece, 1536 x 1024 RGBA. Alpha thresholds 128 / 235: one component, bbox (10, 11)-(1520, 1004). Cream panel x 95-1435, y 148-938 (`UiTheme.AdventBoard.inner`).
- 1 derived piece (82 `art_*` in all): `art_advent_backdrop` (stretch, 1024 x 672 px, 256 x 168 logical, not tinted). Wired in the Advent window with the door pieces `art_advent_door_closed/ready/opened` and the wreath title icon; fallbacks as in `UiTheme.AdventDoorArt` and `UiTheme.IconFallback`.

## Illustrated skins (CM2-UIREF-ICONSb)
- Owner's own images, made with the ChatGPT image tool on 2026-11-30 and 2026-12-01 from our own motifs; no reference-game image was used as input (DECISION_LOG 2026-11-30, "UI structure follows the reference"). The raw sheets live in `assets/ui/raw/` and are not committed.
- Source sheets (sha256): `ui_frames_sheet.png` `1324939a0fc443e60ebdf8187a3bd66af1353939334afc603eca4747236fecd2` (4 x 3 cells, two empty), `garland_strip.png` `0cfc60ba7955ce852b6dce19c37dc9799755b66b55a7eedc64ba0cefe061d8cd`, `snow_strip.png` `ac6e5056603604ba759cd9ee431304576098e34568a610ae2bd822b8cd0a44c4`, `title_banner_empty.png` `6c959f1abe322133b1e66b191a45bf998881ff0a8735d027d73f67171d5cbf9f` (2 cells: plaque and barn). `title_banner.png` (with text) is not used.
- `png/art/` gains 14 derived pieces (30 `art_*` in all): `art_window_frame`, `art_card_small`, `art_btn_green`, `art_btn_gold`, `art_btn_red`, `art_btn_cream`, `art_tab_green`, `art_tab_gold`, `art_pill_card`, `art_btn_x`, `art_garland_strip`, `art_snow_strip`, `art_title_plaque` (nine-slice, stretch or tile, sizes in `tools/ui/cut_raw.py` `LAYOUTS`) and `art_barn` (icon, 64 x 64 logical).
- Mapping: `UiTheme.ArtSkins` gives each v2 skin its art piece (window frame, buttons, selected tab, card lip, pill, garland, snow cap, plaque); `UiSkins` shows the art once ready, else the v2 piece, else the flat look. `art_btn_green`, `art_tab_green` and `art_btn_x` are uploaded but not wired yet. Not mapped (v2 stays): `btn_disabled`, `card_sand_lip`, `well_sand`, `badge_white`, `badge_round_white`, `window_shadow`, `snow_end_left`, `snow_end_right`.
- Regenerate from the repository root: `python tools/ui/cut_raw.py`, then `lune run tools/ui/ui_assets.luau check`, `upload`, `status`, `generate`.
