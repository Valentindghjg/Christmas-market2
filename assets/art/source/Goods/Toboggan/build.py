"""Toboggan (CM2-SEASON2-b2a, Winter good 10): a flat slatted wooden toboggan standing upright on a snowy
board, its nose curling up and over to the front, a blue cushion, red crossbars with straw rope side rails
and a straw pull loop hanging from the curl tip, leaning back on two struts. Faces -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/Toboggan/build.py -- --out assets/art/source/Goods/Toboggan/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2.6 x 2.6 x 5.4 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b2a.md (contract in
CM2-SEASON2-b1.md via CM2-SEASON2-b2.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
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


def board():
    for x in (-0.6, -0.2, 0.2, 0.6):
        K.box("Board", "WoodWarm", (0.4, 0.12, 4.12), (x, 0, 2.44), bevel=0.03)
    for deg in (22.5, 67.5, 112.5, 157.5, 202.5):
        t = math.radians(deg)
        K.box("Board", "WoodWarm", (1.6, 0.12, 0.42), (0, -0.5 + 0.5 * math.cos(t), 4.5 + 0.5 * math.sin(t)), rot=(deg, 0, 0))
    for z in (1.0, 2.2, 3.4):
        K.box("Rail", "RoofRed", (1.8, 0.12, 0.14), (0, -0.11, z))
    K.box("Cushion", "WoolBlue", (1.2, 0.2, 1.6), (0, -0.15, 1.6), bevel=0.08)


def ropes():
    for s in (-1, 1):
        K.box("Rope", "LotStraw", (0.08, 0.08, 2.54), (s * 0.86, -0.2, 2.2))
        K.box("Rope", "LotStraw", (0.08, 0.08, 1.0), (s * 0.5, -1.0, 3.8))
    K.box("Rope", "LotStraw", (1.08, 0.08, 0.08), (0, -1.0, 3.3))


def build():
    K.seed(99)
    K.box("Base", "WoodWarmShade", (2.4, 2.4, 0.3), (0, 0, 0.15), bevel=0.04)
    K.snow_cap((2.2, 2.2, 0.1), (0, 0, 0.3))
    board()
    ropes()
    for s in (-1, 1):
        K.box("Stand", "WoodWarmShade", (0.2, 0.2, 3.05), (s * 0.6, 0.53, 1.8), rot=(18.6, 0, 0))
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.2, 2.2, 5.0), (0, 0, 2.5))
    if os.environ.get("CM2_NO_WRAP") != "1":
        # plan band(0, 0, 1.62, 0.14) floated 0.01 off the board on all sides (board 1.6 x 0.12); 1.58 x 0.10 embeds
        # the ring 0.01, bow moved onto the new front face y -0.11
        band(0, 0, 1.58, 0.10, 3.0)
        bow(0, -0.11, 3.0)


K.run(build, tier="A")
