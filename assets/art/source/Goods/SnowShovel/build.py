"""SnowShovel (CM2-SEASON2-b1a, Winter good 3): a slatted wooden crate filled with snow holding two
snow shovels blade up (red left, blue right and 0.4 lower), the blade scoops facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/SnowShovel/build.py -- --out assets/art/source/Goods/SnowShovel/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.0 x 2.8 x 5.2 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1a.md (contract in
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


def crate():
    K.box("Crate", "WoodWarmShade", (2.6, 1.8, 0.2), (0, 0, 0.1))
    for s in (-1, 1):
        K.box("Crate", "WoodWarmShade", (2.6, 0.16, 1.4), (0, s * 0.82, 0.9), bevel=0.03)
        K.box("Crate", "WoodWarmShade", (0.16, 1.5, 1.4), (s * 1.22, 0, 0.9), bevel=0.03)
        for t in (-1, 1):
            K.box("Crate", "WoodWarmShade", (0.24, 0.24, 1.7), (s * 1.24, t * 0.84, 0.85), bevel=0.03)
        for z in (0.45, 1.35):
            K.box("Slats", "WoodWarm", (2.7, 0.08, 0.3), (0, s * 0.92, z), bevel=0.02)
        K.snow_cap((2.6, 0.2, 0.08), (0, s * 0.82, 1.6))
    K.box("Snow", "SnowWhite", (2.3, 1.5, 0.2), (0, 0, 1.4), bevel=0.08)


def shovel(x, drop, blade_part, blade_key):
    K.cylinder("Handles", "WoodWarm", 0.1, 3.2 - drop, (x, 0, 1.8 - drop / 2), verts=6)
    K.cone("Trim", "MetalDark", 0.12, 0.3, 0.5, (x, 0, 3.3 - drop), verts=6)
    zb = 4.15 - drop
    K.box(blade_part, blade_key, (1.1, 0.12, 1.5), (x, 0, zb), bevel=0.05)
    for s in (-1, 1):
        K.box(blade_part, blade_key, (0.1, 0.35, 1.5), (x + s * 0.5, -0.12, zb))
    K.box("Trim", "MetalDark", (1.12, 0.16, 0.12), (x, 0, 4.94 - drop))


def build():
    K.seed(92)
    crate()
    shovel(-0.6, 0.0, "Blade", "CarPaint")
    shovel(0.6, 0.4, "BladeB", "WoolBlue")
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.8, 2.0, 5.0), (0, 0, 2.5))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 2.72, 1.92, 0.9)
        bow(0, -1.02, 0.9)


K.run(build, tier="A")
