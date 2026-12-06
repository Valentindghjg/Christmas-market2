"""Snowboard (CM2-SEASON2-b2a, Winter good 12): one violet snowboard with rounded ends standing upright in a
dark metal floor holder with a back post, a gold double chevron on its face and two bindings with red
straps, on a snowy wooden base. Board face -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/Snowboard/build.py -- --out assets/art/source/Goods/Snowboard/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2.6 x 2.0 x 6.0 (x, y, z),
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


def holder():
    K.box("Stand", "MetalDark", (1.5, 0.3, 0.08), (0, 0, 0.44))
    for s in (-1, 1):
        K.box("Stand", "MetalDark", (1.5, 0.08, 0.4), (0, s * 0.11, 0.6))
    K.box("Stand", "MetalDark", (0.2, 0.2, 4.0), (0, 0.16, 2.4))


def board():
    K.box("Board", "ConeViolet", (1.3, 0.14, 3.64), (0, 0, 2.98), bevel=0.03)
    for z in (1.16, 4.8):
        K.cylinder("Board", "ConeViolet", 0.68, 0.14, (0, 0, z), rot=(90, 0, 0), verts=10)
    for z in (3.05, 3.55):
        for s in (-1, 1):
            K.box("Graphic", "GoldAccent", (0.7, 0.04, 0.16), (s * 0.28, -0.08, z), rot=(0, s * 30, 0))


def bindings():
    for z in (1.45, 4.45):
        K.box("Binding", "MetalDark", (0.9, 0.12, 0.55), (0, -0.13, z), bevel=0.03)
        K.box("Binding", "MetalDark", (0.12, 0.45, 0.55), (0.42, -0.38, z), bevel=0.03)
        for xs in (-0.25, 0.12):
            K.box("Strap", "CarPaint", (0.2, 0.2, 0.56), (xs, -0.28, z), bevel=0.05)


def build():
    K.seed(101)
    K.box("Base", "WoodWarmShade", (2.4, 1.8, 0.3), (0, 0, 0.15), bevel=0.04)
    K.snow_cap((2.2, 1.6, 0.1), (0, 0, 0.3))
    holder()
    board()
    bindings()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.2, 1.6, 5.4), (0, 0, 2.7))
    if os.environ.get("CM2_NO_WRAP") != "1":
        # plan band(0, 0, 1.36, 0.14) only touched the board faces (y +-0.07) and left 0.03 slits to its edges
        # (x +-0.65); 1.28 x 0.12 embeds the ring 0.01, bow moved onto the new front face y -0.12
        band(0, 0, 1.28, 0.12, 2.3)
        bow(0, -0.12, 2.3)


K.run(build, tier="A")
