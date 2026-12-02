"""CandleStarSled (CM2-DECO4b step 5): wooden hand sled (curled runners and a pull rope to -Y) with a
snowy back slat, three candles at the front, a red gift, a green blanket and a big gold star with
warm lights on a mast at the back, facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Decor/CandleStarSled/build.py -- --out assets/art/source/Decor/CandleStarSled/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 5 x 5 (x, y, z).
Values: docs/plans/CM2-DECO4b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

STAR = Vector((0, 0.9, 2.8))
HANDLE = Vector((0, -2.4, 0.25))


def rd(d):
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return tuple(math.degrees(v) for v in rot)


def runners():
    for s in (-1, 1):
        x = s * 0.8
        K.box("Runners", "WoodWarmShade", (0.14, 3.6, 0.14), (x, 0.3, 0.07), bevel=0.02)
        K.box("Runners", "WoodWarmShade", (0.14, 0.6, 0.14), (x, -1.7, 0.3), rot=(-45, 0, 0))
        K.ball("Runners", "WoodWarmShade", 0.1, (x, -1.92, 0.52))
        for y in (-0.9, 1.5):
            # plan (0.1, 0.1, 0.5) at z 0.39 only touched the bevelled slat edge (0.64); 0.52 tall, top embedded 0.02
            K.box("Runners", "WoodWarmShade", (0.1, 0.1, 0.52), (x, y, 0.40))
        a = Vector((x, -1.92, 0.52))
        d = HANDLE - a
        K.cylinder("Rope", "FabricCream", 0.03, d.length, tuple(a + 0.5 * d), rot=rd(d), verts=4)
    K.box("Runners", "WoodWarmShade", (0.16, 0.16, 1.76), (0, 0.9, 1.58))
    K.box("Rope", "FabricCream", (0.4, 0.08, 0.08), tuple(HANDLE))


def deck():
    for i in range(5):
        K.box("Deck", "WoodWarm", (1.9, 0.5, 0.12), (0, -1.1 + 0.6 * i, 0.7), bevel=0.03)
    K.snow_cap((1.8, 0.4, 0.08), (0, 1.3, 0.76))


def star():
    K.cylinder("Star", "GoldAccent", 0.45, 0.25, tuple(STAR), rot=(90, 0, 0), verts=10)
    for k in range(5):
        a = math.radians(72 * k)
        d = Vector((math.sin(a), 0, math.cos(a)))
        K.cone("Star", "GoldAccent", 0.32, 0, 0.9, tuple(STAR + 0.8 * d), rot=rd(d), verts=4)
        b = math.radians(72 * k + 36)
        light = STAR + 0.5 * Vector((math.sin(b), 0, math.cos(b))) + Vector((0, -0.15, 0))
        K.ball("Lights", "LightWarm", 0.07, tuple(light))


def load():
    for x, h in ((-0.5, 0.6), (0, 0.8), (0.5, 0.5)):
        K.cylinder("Star", "GoldAccent", 0.16, 0.1, (x, -0.8, 0.81), verts=6)
        K.cylinder("Rope", "FabricCream", 0.11, h, (x, -0.8, 0.86 + h / 2), verts=6)
        K.cone("Lights", "LightWarm", 0.07, 0.01, 0.2, (x, -0.8, 0.96 + h), verts=6)
    K.box("Gift", "RoofRed", (0.6, 0.6, 0.5), (0.45, 0.2, 1.01), bevel=0.03)
    K.box("Star", "GoldAccent", (0.62, 0.1, 0.52), (0.45, 0.2, 1.01))
    K.box("Star", "GoldAccent", (0.1, 0.62, 0.52), (0.45, 0.2, 1.01))
    K.box("Blanket", "RoofGreen", (0.8, 0.6, 0.2), (-0.45, 0.2, 0.86), bevel=0.04)


def build():
    K.seed(60)
    runners()
    deck()
    star()
    load()
    K.collider("Body", (2.4, 4.5, 4.1), (0, -0.15, 2.05))


K.run(build, tier="A")
