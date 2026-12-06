"""SkiSet (CM2-SEASON2-b2a, Winter good 11): a wooden ski rack on a snowy base with two ski pairs standing
upright (red and blue, tips curling to the front, dark bindings, cream straps) and a pair of ski poles
with baskets and cream grips between them. Ski tops face -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/SkiSet/build.py -- --out assets/art/source/Goods/SkiSet/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.4 x 2.0 x 6.0 (x, y, z),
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


def rack():
    K.box("Rack", "WoodWarmShade", (3.2, 1.8, 0.3), (0, 0, 0.15), bevel=0.04)
    for s in (-1, 1):
        K.box("Rack", "WoodWarmShade", (0.24, 0.24, 4.2), (s * 1.45, 0.5, 2.4), bevel=0.03)
    K.snow_cap((3.0, 1.6, 0.1), (0, 0, 0.3))
    for z in (1.6, 4.3):
        K.box("Bars", "WoodWarm", (3.14, 0.2, 0.2), (0, 0.5, z), bevel=0.03)


def ski(part, key, x):
    K.box(part, key, (0.32, 0.08, 4.8), (x, 0.37, 2.8), bevel=0.02)
    K.box(part, key, (0.32, 0.08, 0.4), (x, 0.27, 5.37), rot=(30, 0, 0))
    K.box("Binding", "MetalDark", (0.36, 0.2, 0.5), (x, 0.25, 2.2), bevel=0.03)
    K.box("Binding", "MetalDark", (0.36, 0.16, 0.25), (x, 0.27, 1.5))


def skis():
    for x in (-1.0, -0.62):
        ski("Ski", "CarPaint", x)
    for x in (0.62, 1.0):
        ski("SkiB", "WoolBlue", x)
    for s in (-1, 1):
        K.box("Strap", "FabricCream", (0.8, 0.1, 0.14), (s * 0.81, 0.29, 3.6))


def poles():
    for x, basket_z in ((-0.15, 0.8), (0.15, 0.95)):
        K.cylinder("Pole", "MetalDark", 0.05, 4.6, (x, 0.37, 2.7), verts=6)
        K.cylinder("Pole", "MetalDark", 0.18, 0.05, (x, 0.37, basket_z), verts=8)
        K.cylinder("Grip", "FabricCream", 0.08, 0.5, (x, 0.37, 4.85), verts=6)


def build():
    K.seed(100)
    rack()
    skis()
    poles()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (3.2, 1.8, 5.4), (0, 0, 2.7))
    if os.environ.get("CM2_NO_WRAP") != "1":
        # plan band(0, 0.37, 2.36, 0.1) floated 0.01 off the ski faces (y 0.33..0.41) and 0.02 off the outer ski edges
        # (x +-1.16); 2.30 x 0.06 embeds the ring 0.01, bow moved onto the new front face y 0.28
        band(0, 0.37, 2.30, 0.06, 3.0)
        bow(0, 0.28, 3.0)


K.run(build, tier="A")
