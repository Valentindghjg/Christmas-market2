"""FrostPolarBear (CM2-DECO4c step 4): chunky polar bear with a blue scarf standing on a snowy ice floe,
head to -Y, with a small glowing foot lantern on the floe. Static.

blender -b --factory-startup --python assets/art/source/Decor/FrostPolarBear/build.py -- --out assets/art/source/Decor/FrostPolarBear/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 5 x 3 (x, y, z).
Values: docs/plans/CM2-DECO4c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

NECK = Vector((0, -0.83, 0.55))
LANTERN = (0.9, -1.5)  # plan (1.0, -1.7) hung over the snow edges (gap to the floe); moved onto the snow


def rd(d):
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return tuple(math.degrees(v) for v in rot)


def floe():
    K.box("Floe", "GlassBlue", (2.6, 4.2, 0.3), (0, 0, 0.15), bevel=0.06)
    K.snow_cap((2.2, 3.6, 0.08), (0, 0.1, 0.3))


def bear():
    K.cylinder("Fur", "FabricCream", 0.75, 2.0, (0, 0.3, 1.55), rot=(90, 0, 0), verts=10)
    for y in (-0.7, 1.3):
        K.ball("Fur", "FabricCream", 0.75, (0, y, 1.55), detail=2)
    for x in (-0.42, 0.42):
        for y in (-0.6, 1.2):
            K.cylinder("Fur", "FabricCream", 0.28, 1.0, (x, y, 0.88), verts=8)
            K.box("Fur", "FabricCream", (0.4, 0.5, 0.14), (x, y - 0.06, 0.45), bevel=0.05)
    K.cylinder("Fur", "FabricCream", 0.42, 0.7, (0, -1.3, 1.8), rot=rd(NECK), verts=8)
    K.ball("Fur", "FabricCream", 0.5, (0, -1.7, 2.0), detail=2)
    K.cylinder("Fur", "FabricCream", 0.24, 0.4, (0, -2.2, 1.9), rot=(90, 0, 0), verts=8)
    for x in (-0.32, 0.32):
        K.ball("Fur", "FabricCream", 0.14, (x, -1.6, 2.42))
    K.ball("Fur", "FabricCream", 0.16, (0, 2.08, 1.7))


def face():
    K.ball("Eyes", "MetalDark", 0.08, (0, -2.38, 1.96))
    for x in (-0.2, 0.2):
        K.ball("Eyes", "MetalDark", 0.06, (x, -2.12, 2.18))


def scarf():
    K.cylinder("Scarf", "NeedleBlue", 0.48, 0.2, (0, -1.35, 1.82), rot=rd(NECK), verts=10)
    K.box("Scarf", "NeedleBlue", (0.2, 0.06, 0.55), (0.3, -1.55, 1.5), rot=(-20, 0, 0))


def foot_lantern():
    x, y = LANTERN
    K.box("Eyes", "MetalDark", (0.3, 0.3, 0.06), (x, y, 0.41))
    K.cone("Eyes", "MetalDark", 0.22, 0.03, 0.16, (x, y, 0.82), rot=(0, 0, 45), verts=4)
    K.box("Glow", "LightWarm", (0.22, 0.22, 0.3), (x, y, 0.59))


def build():
    K.seed(64)
    floe()
    bear()
    face()
    scarf()
    foot_lantern()
    K.collider("Body", (2.6, 4.8, 2.6), (0, -0.1, 1.3))


K.run(build, tier="A")
