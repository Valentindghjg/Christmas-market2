"""WoodenSled (CM2-SEASON2-b1a, Winter good 4): a wooden sled standing upright on its tail on a snowy
board, slatted deck facing -Y, red runners with curled noses and a straw pull rope at the top, held by
two leaning stand struts at the back. Static.

blender -b --factory-startup --python assets/art/source/Goods/WoodenSled/build.py -- --out assets/art/source/Goods/WoodenSled/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2.8 x 2.4 x 4.6 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1a.md (contract in
CM2-SEASON2-b1.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import os
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

# plan y 0.07 left a 0.02 slit between the slats' back (y -0.03) and the rails' front; 0.04 embeds them 0.01
RAIL_Y = 0.04


def band(cx, cy, w, d, z):  # ribbon ring, 0.35 high, 0.06 thick, outside a w x d rectangle
    for s in (-1, 1):
        K.box("WrapOverlay", "WrapRibbon", (w + 0.12, 0.06, 0.35), (cx, cy + s * (d / 2 + 0.03), z))
        K.box("WrapOverlay", "WrapRibbon", (0.06, d, 0.35), (cx + s * (w / 2 + 0.03), cy, z))


def bow(cx, y, z):  # y = front face of the band
    K.ball("WrapOverlay", "WrapRibbon", 0.16, (cx, y - 0.08, z), detail=2)
    for s in (-1, 1):
        K.cone("WrapOverlay", "WrapRibbon", 0.05, 0.24, 0.4, (cx + s * 0.22, y - 0.08, z), rot=(0, s * 90, 0), verts=6)
        K.box("WrapOverlay", "WrapRibbon", (0.1, 0.04, 0.5), (cx + s * 0.1, y - 0.04, z - 0.35), rot=(0, s * 15, 0))


def curl(x):
    for deg in (22.5, 67.5, 112.5, 157.5):
        t = math.radians(deg)
        K.box("Runners", "RoofRed", (0.14, 0.2, 0.36), (x, -0.25 + 0.45 * math.cos(t), 3.9 + 0.45 * math.sin(t)), rot=(deg, 0, 0))


def sled():
    for k in range(6):
        K.box("Deck", "WoodWarm", (1.7, 0.14, 0.45), (0, -0.1, 0.9 + 0.55 * k), bevel=0.03)
    for s in (-1, 1):
        K.box("Frame", "WoodWarmShade", (0.16, 0.16, 3.4), (s * 0.6, RAIL_Y, 2.3))
        for z in (1.0, 2.3, 3.6):
            K.box("Frame", "WoodWarmShade", (0.5, 0.14, 0.14), (s * 0.75, 0.14, z))
        K.box("Runners", "RoofRed", (0.14, 0.2, 3.6), (s * 0.9, 0.2, 2.1), bevel=0.03)
        curl(s * 0.9)
        K.box("Frame", "WoodWarmShade", (0.2, 0.2, 3.25), (s * 0.6, 0.575, 1.85), rot=(15.3, 0, 0))
    K.box("Rope", "LotStraw", (1.66, 0.1, 0.1), (0, -0.68, 3.95))


def build():
    K.seed(93)
    K.box("Base", "WoodWarmShade", (2.6, 2.2, 0.3), (0, 0, 0.15), bevel=0.04)
    K.snow_cap((2.4, 2.0, 0.1), (0, 0, 0.3))
    sled()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.4, 1.9, 4.4), (0, 0.2, 2.2))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0.065, 1.94, 0.48, 2.3)
        bow(0, -0.235, 2.3)


K.run(build, tier="A")
