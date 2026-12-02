"""CandleMiniFir (CM2-DECO4b step 4): small snowy fir in a banded wooden tub with clip-on candles on its
three lower tiers, a gold star on top and a red gift beside the tub. Static.

blender -b --factory-startup --python assets/art/source/Decor/CandleMiniFir/build.py -- --out assets/art/source/Decor/CandleMiniFir/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 3 x 6 (x, y, z).
Values: docs/plans/CM2-DECO4b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

# K.fir(4.2, 1.2, (0, 0, 0.7), tiers=4): tier bottoms and radii (plan step 4)
TIERS = ((1.288, 1.2, [270 + 72 * k for k in range(5)]),
         (2.191, 0.912, [225 + 90 * k for k in range(4)]),
         (3.094, 0.624, [270 + 120 * k for k in range(3)]))
STAR = Vector((0, 0, 5.35))


def tub():
    K.cylinder("Tub", "WoodWarm", 0.7, 0.7, (0, 0, 0.35), verts=10, bevel=0.04)
    for z in (0.15, 0.55):
        K.cylinder("Bands", "MetalDark", 0.73, 0.08, (0, 0, z), verts=10)
    K.cylinder("Soil", "BarkBrown", 0.62, 0.06, (0, 0, 0.7), verts=10)


def candles():
    for z_b, r, phis in TIERS:
        for phi in phis:
            p = math.radians(phi)
            x, y = 0.9 * r * math.cos(p), 0.9 * r * math.sin(p)
            K.cylinder("Clips", "GoldAccent", 0.1, 0.06, (x, y, z_b + 0.03), verts=6)
            K.cylinder("Candles", "FabricCream", 0.07, 0.35, (x, y, z_b + 0.175), verts=6)
            K.cone("Flames", "LightWarm", 0.06, 0.01, 0.16, (x, y, z_b + 0.43), verts=6)


def star():
    K.ball("Clips", "GoldAccent", 0.18, tuple(STAR))
    for k in range(6):
        a = math.radians(60 * k)
        d = Vector((math.sin(a), 0, math.cos(a)))
        rot = Vector((0, 0, 1)).rotation_difference(d).to_euler()
        K.cone("Clips", "GoldAccent", 0.1, 0, 0.35, tuple(STAR + 0.3 * d),
               rot=tuple(math.degrees(v) for v in rot), verts=4)


def gift():
    K.box("Gift", "RoofRed", (0.45, 0.45, 0.4), (0.95, -0.85, 0.2), bevel=0.03)
    K.box("Clips", "GoldAccent", (0.47, 0.1, 0.42), (0.95, -0.85, 0.21))
    K.box("Clips", "GoldAccent", (0.1, 0.47, 0.42), (0.95, -0.85, 0.21))


def build():
    K.seed(59)
    tub()
    K.fir(4.2, 1.2, (0, 0, 0.7), tiers=4)
    candles()
    star()
    gift()
    K.collider("Body", (2.4, 2.4, 5.8), (0, 0, 2.9))


K.run(build, tier="A")
