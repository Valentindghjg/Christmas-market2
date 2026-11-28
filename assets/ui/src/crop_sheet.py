import json, os, sys
from PIL import Image

base = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(base, "ui_v2_export")
os.makedirs(out, exist_ok=True)
SCALE = 4
pieces = json.load(open(os.path.join(base, "sheet_pieces.json"), encoding="utf-8"))
sheet = Image.open(os.path.join(base, "sheet_x4.png")).convert("RGBA")
print("sheet", sheet.size)
manifest = {
    "source": "Figma file tdqR6YjMoXikKkTFAGLCb7 'Christmas Tree Village UI', node 10:326 'EXPORT SHEET (v2 skins)', exported 2026-11-28 at 4x (PNG). Our own design (Claude for the owner); no third-party assets.",
    "scale": SCALE,
    "pieces": [],
}
for p in pieces:
    box = (p["x"] * SCALE, p["y"] * SCALE, (p["x"] + p["w"]) * SCALE, (p["y"] + p["h"]) * SCALE)
    img = sheet.crop(box)
    fn = p["name"] + ".png"
    img.save(os.path.join(out, fn), optimize=True)
    entry = {"name": p["name"], "file": fn, "logicalSize": [p["w"], p["h"]], "pixelSize": list(img.size), "tint": bool(p.get("tint"))}
    if "slice" in p:
        # SliceCenter in image pixels (Rect min x, min y, max x, max y); use SliceScale = 1/4 in Roblox for logical size.
        entry["sliceCenterPx"] = [v * SCALE for v in p["slice"]]
        entry["sliceScale"] = 1 / SCALE
    if "tile" in p:
        entry["tileSizeLogical"] = p["tile"]
    manifest["pieces"].append(entry)
json.dump(manifest, open(os.path.join(out, "manifest.json"), "w", encoding="utf-8"), indent=1)
print("pieces", len(manifest["pieces"]))
