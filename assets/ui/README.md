# UI v2 images (CM2-VIBE4b)

Source: Figma file tdqR6YjMoXikKkTFAGLCb7 'Christmas Tree Village UI', node 10:326 'EXPORT SHEET (v2 skins)', exported 2026-11-28 at 4x (PNG). Our own design (Claude for the owner); no third-party assets.

## Provenance and licence
- Owner approval: 2026-11-28 ("perfekt, ein Meisterwerk"; look exactly from Figma, in very high quality).
- Our own design, drawn for the owner in Figma. No third-party art, no Toolbox assets, no AI-generated art.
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
