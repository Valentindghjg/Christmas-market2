"""WoolScarf (CM2-SEASON2-b1a, Winter good 2): a wooden coat stand on a snowy round foot with three
striped wool scarves (red and blue over the bar, green over the front hook, fringed ends), the green
scarf facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/WoolScarf/build.py -- --out assets/art/source/Goods/WoolScarf/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.6 x 2.6 x 6.0 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1a.md (contract in
CM2-SEASON2-b1.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
Provenance: original, cm2 kit, 2026-12-05.
"""

import os
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

SEG = 0.5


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
    K.cylinder("Base", "WoodWarmShade", 1.1, 0.3, (0, 0, 0.15), verts=8, bevel=0.04)
    K.cylinder("Snow", "SnowWhite", 0.95, 0.08, (0, 0, 0.32), verts=8)
    K.cylinder("Pole", "WoodWarm", 0.16, 5.0, (0, 0, 2.8), verts=8)
    K.ball("Pole", "WoodWarm", 0.22, (0, 0, 5.45), detail=2)
    K.box("Pole", "WoodWarm", (2.8, 0.16, 0.16), (0, 0, 5.0))
    for x in (-1.45, 1.45):
        K.ball("Pole", "WoodWarm", 0.1, (x, 0, 5.0), detail=1)
    K.box("Pole", "WoodWarm", (0.14, 0.6, 0.14), (0, -0.38, 4.4))
    K.ball("Pole", "WoodWarm", 0.1, (0, -0.7, 4.4), detail=1)
    K.snow_cap((1.6, 0.18, 0.06), (0, 0, 5.08))


def strip(part, key, size, x, y, top, count):
    """Stack of 0.5-high segments, main key on even k, cream stripe on odd k; returns the bottom z."""
    for k in range(count):
        p, c = (part, key) if k % 2 == 0 else ("Stripes", "FabricCream")
        K.box(p, c, size, (x, y, top - SEG / 2 - SEG * k))
    return top - SEG * count


def fringe(part, key, x, y, bottom, offsets):
    for dx in offsets:
        K.box(part, key, (0.1, 0.08, 0.25), (x + dx, y, bottom - 0.12))


def scarves():
    for part, key, x, n in (("Scarf", "RoofRed", -1.15, 6), ("ScarfB", "WoolBlue", 1.15, 5)):
        K.box(part, key, (0.6, 0.36, 0.16), (x, 0, 5.14), bevel=0.04)
        front = strip(part, key, (0.6, 0.1, 0.5), x, -0.13, 5.12, n)
        strip(part, key, (0.6, 0.1, 0.5), x, 0.13, 5.12, n)
        fringe(part, key, x, -0.13, front, (-0.2, 0.0, 0.2))
    K.box("ScarfC", "RoofGreen", (0.8, 0.3, 0.14), (0, -0.5, 4.54), bevel=0.04)
    for x in (-0.2, 0.2):
        # plan 0.36 wide left a 0.04 slit between the two ends that showed the pole; 0.4 closes it
        bottom = strip("ScarfC", "RoofGreen", (0.4, 0.1, 0.5), x, -0.5, 4.47, 4)
        fringe("ScarfC", "RoofGreen", x, -0.5, bottom, (-0.1, 0.1))


def build():
    K.seed(91)
    stand()
    scarves()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.8, 1.6, 5.6), (0, 0, 2.8))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 0.32, 0.32, 1.6)
        bow(0, -0.22, 1.6)


K.run(build, tier="A")
