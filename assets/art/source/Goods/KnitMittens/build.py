"""KnitMittens (CM2-SEASON2-b1b, Winter good 5): a wooden peg board on a snowy plinth with three pairs of
knitted mittens (red and blue at the top, green below) hanging by cream cords from wooden pegs, cream
cuffs and knit bands, the mittens facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/KnitMittens/build.py -- --out assets/art/source/Goods/KnitMittens/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.6 x 2.4 x 5.4 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1b.md (contract in
CM2-SEASON2-b1.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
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


PAIRS = ((-0.8, 4.2, "Mitt", "RoofRed"), (0.8, 4.2, "MittB", "WoolBlue"), (0.0, 2.6, "MittC", "RoofGreen"))


def board():
    K.box("Base", "WoodWarmShade", (3.4, 2.0, 0.3), (0, 0, 0.15), bevel=0.04)
    for s in (-1, 1):
        K.box("Base", "WoodWarmShade", (0.3, 0.3, 4.6), (s * 1.5, 0.4, 2.6), bevel=0.03)
    K.box("Base", "WoodWarmShade", (3.6, 0.4, 0.3), (0, 0.4, 4.85), bevel=0.03)
    for px, pz, _, _ in PAIRS:
        K.cylinder("Base", "WoodWarmShade", 0.06, 0.3, (px, 0.17, pz), rot=(90, 0, 0), verts=6)
    K.box("Board", "WoodWarm", (3.0, 0.16, 3.4), (0, 0.4, 3.0), bevel=0.03)
    K.snow_cap((3.4, 0.36, 0.1), (0, 0.4, 5.0))
    K.snow_cap((3.2, 1.0, 0.1), (0, -0.45, 0.3))


def mitten(part, key, x, zc, side):
    """side -1 = left mitten A (thumb at x - 0.33), +1 = right mitten B (thumb at x + 0.33)."""
    K.box(part, key, (0.55, 0.26, 0.75), (x, 0.1, zc), bevel=0.12)
    K.box(part, key, (0.2, 0.22, 0.36), (x + side * 0.33, 0.1, zc - 0.05), rot=(0, -side * 25, 0))
    K.box("Cuff", "FabricCream", (0.6, 0.3, 0.25), (x, 0.1, zc + 0.48), bevel=0.06)
    K.box("Cuff", "FabricCream", (0.57, 0.28, 0.08), (x, 0.1, zc + 0.05))


def mittens():
    for px, pz, part, key in PAIRS:
        zc = pz - 0.75
        for side in (-1, 1):
            mitten(part, key, px + side * 0.32, zc, side)
        K.box("Cuff", "FabricCream", (0.7, 0.05, 0.12), (px, 0.12, pz - 0.09))


def build():
    K.seed(94)
    board()
    mittens()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (3.4, 2.0, 5.1), (0, 0, 2.55))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0.4, 3.3, 0.3, 0.9)
        bow(0, 0.19, 0.9)


K.run(build, tier="A")
