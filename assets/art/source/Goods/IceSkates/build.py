"""IceSkates (CM2-SEASON2-b1b, Winter good 7): a wooden post with a crossbar and a ball finial on a snowy
round foot, two pairs of ice skates (cream left, dark right hanging 0.2 lower) by red
laces from the bar, steel blades with curled toes, toes facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/IceSkates/build.py -- --out assets/art/source/Goods/IceSkates/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.4 x 2.4 x 5.6 (x, y, z),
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


BAR_BOTTOM = 4.48


def stand():
    K.cylinder("Base", "WoodWarmShade", 1.1, 0.3, (0, 0, 0.15), verts=8, bevel=0.04)
    K.cylinder("Snow", "SnowWhite", 0.95, 0.08, (0, 0, 0.34), verts=8)
    K.box("Post", "WoodWarm", (0.3, 0.3, 4.6), (0, 0, 2.6), bevel=0.03)
    K.box("Post", "WoodWarm", (3.0, 0.24, 0.24), (0, 0, 4.6), bevel=0.03)
    K.ball("Post", "WoodWarm", 0.2, (0, 0, 5.08), detail=2)
    K.snow_cap((2.9, 0.24, 0.06), (0, 0, 4.72))


def skate(part, key, x, t):
    """One skate hanging with its shaft top at height t, toe -Y."""
    K.box(part, key, (0.4, 0.6, 0.75), (x, 0.15, t - 0.375), bevel=0.08)
    K.box(part, key, (0.4, 1.1, 0.4), (x, -0.1, t - 0.95), bevel=0.1)
    for y in (-0.45, 0.25):
        K.box("Blade", "StoneGray", (0.1, 0.12, 0.25), (x, y, t - 1.27))
    K.box("Blade", "StoneGray", (0.06, 1.3, 0.14), (x, -0.1, t - 1.45))
    K.box("Blade", "StoneGray", (0.06, 0.24, 0.14), (x, -0.85, t - 1.38), rot=(-35, 0, 0))
    K.box("Laces", "RoofRed", (0.14, 0.04, 0.6), (x, -0.16, t - 0.4))
    K.box("Laces", "RoofRed", (0.04, 0.04, BAR_BOTTOM - t), (x, 0.1, (t + BAR_BOTTOM) / 2))


def skates():
    for part, key, xs, t in (("Skate", "FabricCream", (-1.3, -0.8), 3.9), ("SkateB", "MetalDark", (0.8, 1.3), 3.7)):
        for x in xs:
            skate(part, key, x, t)


def build():
    K.seed(96)
    stand()
    skates()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (3.0, 2.2, 5.2), (0, 0, 2.6))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 0.3, 0.3, 1.4)
        bow(0, -0.21, 1.4)


K.run(build, tier="A")
