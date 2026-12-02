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
