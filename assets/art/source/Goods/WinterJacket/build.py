"""WinterJacket (CM2-SEASON2-b2a, Winter good 9): a red padded winter jacket with cream fur trim (hem,
cuffs, collar), gold zips and a folded hood with snow, on a headless dress form (metal pole, cream neck
and knob) standing on a round snowy wooden foot, zipper facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/WinterJacket/build.py -- --out assets/art/source/Goods/WinterJacket/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2.6 x 2.6 x 6.0 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b2a.md (contract in
CM2-SEASON2-b1.md via CM2-SEASON2-b2.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
Provenance: original, cm2 kit, 2026-12-05.
"""

import os
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def band(cx, cy, w, d, z):  # ribbon ring, 0.35 high, 0.06 thick, outside a w x d rectangle
    for s in (-1, 1):
        K.box("WrapOverlay", "WrapRibbon", (w + 0.12, 0.06, 0.35), (cx, cy + s * (d / 2 + 0.03), z))
        K.box("WrapOverlay", "WrapRibbon", (0.06, d, 0.35), (cx + s * (w / 2 + 0.03), cy, z))


def bow(cx, y, z):  # y = front face of the band
    K.ball("WrapOverlay", "WrapRibbon", 0.16, (cx, y - 0.08, z), detail=2)
    for s in (-1, 1):
        K.cone("WrapOverlay", "WrapRibbon", 0.05, 0.24, 0.4, (cx + s * 0.22, y - 0.08, z), rot=(0, s * 90, 0), verts=6)
        K.box("WrapOverlay", "WrapRibbon", (0.1, 0.04, 0.5), (cx + s * 0.1, y - 0.04, z - 0.35), rot=(0, s * 15, 0))


def stand():
    K.cylinder("Base", "WoodWarmShade", 1.2, 0.3, (0, 0, 0.15), verts=8, bevel=0.04)
    K.cylinder("Snow", "SnowWhite", 1.05, 0.08, (0, 0, 0.34), verts=8)
    K.cylinder("Stand", "MetalDark", 0.1, 2.4, (0, 0, 1.5), verts=6)


def jacket():
    K.cylinder("Jacket", "RoofRed", 0.75, 1.6, (0, 0, 3.4), verts=8)
    K.cone("Jacket", "RoofRed", 0.75, 0.6, 0.8, (0, 0, 4.6), verts=8)
    for s in (-1, 1):
        K.ball("Jacket", "RoofRed", 0.34, (s * 0.74, 0, 4.85), detail=2)
        K.cylinder("Jacket", "RoofRed", 0.22, 1.5, (s * 0.86, 0, 4.1), verts=8)
        K.cylinder("Trim", "FabricCream", 0.24, 0.2, (s * 0.86, 0, 3.45), verts=8)
        # plan (s*0.4, -0.64) unrotated hung up to 0.2 in front of the body: its front is a vertex (0, -0.75),
        # so at x 0.4 the face is at y -0.58; turned 22.5 deg onto the face and embedded 0.01
        K.box("Zip", "GoldAccent", (0.36, 0.06, 0.06), (s * 0.368, -0.62, 3.3), rot=(0, 0, s * 22.5))
    K.box("Jacket", "RoofRed", (0.9, 0.35, 0.8), (0, 0.45, 5.0), bevel=0.12)
    K.cylinder("Trim", "FabricCream", 0.8, 0.2, (0, 0, 2.7), verts=8)
    K.cylinder("Trim", "FabricCream", 0.45, 0.25, (0, 0, 5.05), verts=8)
    K.box("Zip", "GoldAccent", (0.08, 0.06, 1.4), (0, -0.72, 3.5))
    K.snow_cap((0.7, 0.3, 0.06), (0, 0.45, 5.4))


def form():
    K.cylinder("Form", "FabricCreamShade", 0.2, 0.5, (0, 0, 5.3), verts=6)
    K.ball("Form", "FabricCreamShade", 0.14, (0, 0, 5.6), detail=1)


def build():
    K.seed(98)
    stand()
    jacket()
    form()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.2, 2.2, 5.6), (0, 0, 2.8))
    if os.environ.get("CM2_NO_WRAP") != "1":
        # plan band(0, 0, 0.2, 0.2) left 0.013 slits to the 6-sided pole's flat sides (x +-0.087) and only touched its
        # y +-0.1 edges; 0.154 x 0.18 embeds the ring 0.01, bow moved onto the new front face y -0.15
        band(0, 0, 0.154, 0.18, 1.5)
        bow(0, -0.15, 1.5)


K.run(build, tier="A")
