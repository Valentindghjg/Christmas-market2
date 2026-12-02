"""AdventSnowman (CM2-DECO4a step 4): little two-ball snowman with a green bobble cap, coal face, gold
carrot nose, red striped scarf, twig arms and a small lantern at his feet. Unlike Props/Snowman.

blender -b --factory-startup --python assets/art/source/Decor/AdventSnowman/build.py -- --out assets/art/source/Decor/AdventSnowman/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 3 x 4 (x, y, z).
Values: docs/plans/CM2-DECO4a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Euler, Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

LX, LY = 0.95, -0.95
# Scarf tail: the plan's r(8, 0, -10) at y -0.7 buried the lower half and both stripes in the torso
# (render 1). Tilted the other way (bottom forward, following the belly) and moved to y -0.76; the
# stripes sit at the plan heights z 1.35 and 1.6 on the tilted tail.
TAIL_ROT = (-24, 0, -10)
TAIL_C = Vector((0.3, -0.76, 1.5))


def body():
    K.snow_cap((1.4, 1.4, 0.2), (0, 0, 0))
    K.ball("Torso", "SnowWhite", 0.95, (0, 0, 0.95), detail=2)
    K.ball("Head", "SnowWhite", 0.62, (0, 0, 2.4), detail=2)
    K.cone("Cap", "RoofGreen", 0.6, 0.12, 0.75, (0, 0, 3.125))
    K.cylinder("Band", "FabricCream", 0.62, 0.18, (0, 0, 2.8))
    K.ball("Pom", "FabricCream", 0.16, (0, 0, 3.55))


def face():
    for s in (-1, 1):
        K.ball("Eyes", "MetalDark", 0.06, (s * 0.2, -0.56, 2.5))
        K.ball("Eyes", "MetalDark", 0.045, (s * 0.18, -0.55, 2.22))
        K.ball("Eyes", "MetalDark", 0.045, (s * 0.06, -0.585, 2.17))
    K.ball("Eyes", "MetalDark", 0.07, (0, -0.93, 1.2))
    K.ball("Eyes", "MetalDark", 0.07, (0, -0.93, 0.85))
    K.cone("Nose", "GoldAccent", 0.09, 0, 0.45, (0, -0.78, 2.38), rot=(90, 0, 0), verts=6)


def scarf():
    K.cylinder("Scarf", "RoofRed", 0.6, 0.25, (0, 0, 1.85))
    K.box("Scarf", "RoofRed", (0.28, 0.1, 0.7), tuple(TAIL_C), rot=TAIL_ROT, bevel=0.02)
    axis = Euler([math.radians(a) for a in TAIL_ROT], "XYZ").to_matrix() @ Vector((0, 0, 1))
    for z in (1.35, 1.6):
        loc = TAIL_C + axis * ((z - TAIL_C.z) / axis.z)
        K.box("Band", "FabricCream", (0.3, 0.11, 0.06), tuple(loc), rot=TAIL_ROT)


def arms():
    for s in (-1, 1):
        K.box("Arms", "BarkBrown", (0.08, 0.08, 0.8), (s * 1.128, 0, 1.628), rot=(0, s * 55, 0))


def lantern():
    K.box("Glow", "LightWarm", (0.26, 0.26, 0.36), (LX, LY, 0.26))
    K.box("Eyes", "MetalDark", (0.36, 0.36, 0.08), (LX, LY, 0.04))
    K.cone("Eyes", "MetalDark", 0.26, 0.04, 0.2, (LX, LY, 0.54), rot=(0, 0, 45), verts=4)
    for dx in (-0.14, 0.14):
        for dy in (-0.14, 0.14):
            K.box("Eyes", "MetalDark", (0.05, 0.05, 0.36), (LX + dx, LY + dy, 0.26))
    K.box("Eyes", "MetalDark", (0.04, 0.04, 0.12), (LX, LY, 0.7))


def build():
    K.seed(53)
    body()
    face()
    scarf()
    arms()
    lantern()
    K.collider("Body", (2.0, 1.9, 3.7), (0, -0.05, 1.85))


K.run(build, tier="A")
