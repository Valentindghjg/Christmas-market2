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

## Illustrated skins (CM2-UIREF-ICONSb)
- Owner's own images, made with the ChatGPT image tool on 2026-11-30 and 2026-12-01 from our own motifs; no reference-game image was used as input (DECISION_LOG 2026-11-30, "UI structure follows the reference"). The raw sheets live in `assets/ui/raw/` and are not committed.
- Source sheets (sha256): `ui_frames_sheet.png` `1324939a0fc443e60ebdf8187a3bd66af1353939334afc603eca4747236fecd2` (4 x 3 cells, two empty), `garland_strip.png` `0cfc60ba7955ce852b6dce19c37dc9799755b66b55a7eedc64ba0cefe061d8cd`, `snow_strip.png` `ac6e5056603604ba759cd9ee431304576098e34568a610ae2bd822b8cd0a44c4`, `title_banner_empty.png` `6c959f1abe322133b1e66b191a45bf998881ff0a8735d027d73f67171d5cbf9f` (2 cells: plaque and barn). `title_banner.png` (with text) is not used.
- `png/art/` gains 14 derived pieces (30 `art_*` in all): `art_window_frame`, `art_card_small`, `art_btn_green`, `art_btn_gold`, `art_btn_red`, `art_btn_cream`, `art_tab_green`, `art_tab_gold`, `art_pill_card`, `art_btn_x`, `art_garland_strip`, `art_snow_strip`, `art_title_plaque` (nine-slice, stretch or tile, sizes in `tools/ui/cut_raw.py` `LAYOUTS`) and `art_barn` (icon, 64 x 64 logical).
- Mapping: `UiTheme.ArtSkins` gives each v2 skin its art piece (window frame, buttons, selected tab, card lip, pill, garland, snow cap, plaque); `UiSkins` shows the art once ready, else the v2 piece, else the flat look. `art_btn_green`, `art_tab_green` and `art_btn_x` are uploaded but not wired yet. Not mapped (v2 stays): `btn_disabled`, `card_sand_lip`, `well_sand`, `badge_white`, `badge_round_white`, `window_shadow`, `snow_end_left`, `snow_end_right`.
- Regenerate from the repository root: `python tools/ui/cut_raw.py`, then `lune run tools/ui/ui_assets.luau check`, `upload`, `status`, `generate`.
