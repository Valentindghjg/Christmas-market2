"""DecorFatherChristmas (CM2-DECORECON-m2, model 2): a larger-than-life, long-robed Father Christmas
with a lantern staff and a gift sack on a snowy stone plinth. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorFatherChristmas/build.py -- --out assets/art/source/Decor/DecorFatherChristmas/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 9 (x, y, z).
Values: docs/plans/CM2-DECORECON-m2.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def plinth():
    K.cylinder("Base", "StoneGray", 1.9, 0.5, (0, 0, 0.25), verts=10, bevel=0.05)
    K.cylinder("Snow", "SnowWhite", 1.8, 0.12, (0, 0, 0.56), verts=10, bevel=0.04)


def robe():
    # Amendment 2: robe, hem and belt turned 18 degrees, a flat face to the front
    K.cone("Robe", "RoofRed", 1.3, 0.7, 4.2, (0, 0, 2.72), rot=(0, 0, 18), verts=10)
    K.cylinder("Fur", "FabricCream", 1.35, 0.3, (0, 0, 0.77), rot=(0, 0, 18), verts=10)  # hem
    K.box("Fur", "FabricCream", (0.4, 0.08, 3.68), (0, -0.956, 2.76), rot=(-7.74, 0, 0))  # front stripe
    K.cylinder("Trim", "MetalDark", 1.08, 0.28, (0, 0, 3.2), rot=(0, 0, 18), verts=10)  # belt
    K.box("Trim", "GoldAccent", (0.4, 0.1, 0.34), (0, -1.06, 3.2))  # buckle
    for s in (-1, 1):
        K.box("Trim", "MetalDark", (0.45, 0.6, 0.28), (s * 0.35, -1.2, 0.76), bevel=0.05)  # boots
    K.ball("Robe", "RoofRed", 0.95, (0, 0, 4.85), detail=2)  # shoulders
    K.cylinder("Fur", "FabricCream", 0.75, 0.25, (0, 0, 5.55), verts=10)  # collar


def head():
    K.ball("Face", "FabricCreamShade", 0.55, (0, 0, 6.15), detail=2)
    K.ball("Face", "FabricCreamShade", 0.12, (0, -0.56, 6.2), detail=1)  # nose
    # Amendment 2: lobed beard, moustache in front, seated eyes and brows
    for s in (-1, 1):
        K.ball("Trim", "MetalDark", 0.06, (s * 0.2, -0.48, 6.35), detail=1)  # eyes
        K.ball("Snow", "SnowWhite", 0.36, (s * 0.3, -0.32, 5.85), detail=2)  # beard side lobes
    K.ball("Snow", "SnowWhite", 0.4, (0, -0.62, 5.45), detail=2)  # beard centre
    K.cone("Snow", "SnowWhite", 0.05, 0.28, 0.45, (0, -0.95, 5.05), rot=(-20, 0, 0))  # beard tip
    for s in (-1, 1):
        K.box("Snow", "SnowWhite", (0.32, 0.18, 0.12), (s * 0.16, -0.64, 6.0), rot=(0, s * 15, 0), bevel=0.03)
        K.box("Snow", "SnowWhite", (0.22, 0.08, 0.07), (s * 0.2, -0.40, 6.45))  # brows
    # hat
    K.cylinder("Fur", "FabricCream", 0.62, 0.22, (0, 0, 6.55), verts=10)
    K.cone("Robe", "RoofRed", 0.62, 0.08, 1.6, (0, 0.15, 7.2), rot=(-15, 0, 0), verts=10)
    K.ball("Fur", "FabricCream", 0.2, (0, 0.36, 8.0), detail=2)


def arms():
    for s in (-1, 1):
        K.cylinder("Robe", "RoofRed", 0.28, 1.8, (s * 1.0, 0, 4.1))
        K.cylinder("Fur", "FabricCream", 0.32, 0.2, (s * 1.0, 0, 3.2))
    K.ball("Mitt", "RoofGreen", 0.3, (1.0, -0.2, 2.9), detail=2)
    K.ball("Mitt", "RoofGreen", 0.3, (-1.0, 0, 2.9), detail=2)


def staff():
    K.cylinder("Staff", "WoodWarm", 0.09, 6.7, (1.0, -0.35, 3.95), verts=6)
    K.box("Trim", "MetalDark", (0.5, 0.06, 0.06), (1.22, -0.35, 7.25))  # arm
    K.box("Trim", "MetalDark", (0.06, 0.06, 0.25), (1.45, -0.35, 7.1))  # hook
    K.box("Trim", "MetalDark", (0.45, 0.45, 0.08), (1.45, -0.35, 6.36))  # lantern base
    K.cone("Trim", "MetalDark", 0.35, 0.05, 0.3, (1.45, -0.35, 6.95), rot=(0, 0, 45), verts=4)  # roof
    K.box("Glow", "LightWarm", (0.36, 0.36, 0.5), (1.45, -0.35, 6.65))


def sack():
    K.ball("Mitt", "RoofGreen", 0.75, (-1.15, -0.6, 1.35), detail=2)
    K.cylinder("Trim", "GoldAccent", 0.25, 0.2, (-1.15, -0.6, 2.1))
    K.cone("Mitt", "RoofGreen", 0.22, 0.34, 0.3, (-1.15, -0.6, 2.3))  # sack neck (Amendment 2)
    K.box("Robe", "RoofRed", (0.4, 0.4, 0.4), (-1.1, -0.6, 2.35), rot=(0, 0, 20), bevel=0.03)
    K.box("Trim", "GoldAccent", (0.42, 0.08, 0.42), (-1.1, -0.6, 2.35), rot=(0, 0, 20))  # ribbons (Amendment 2)
    K.box("Trim", "GoldAccent", (0.08, 0.42, 0.42), (-1.1, -0.6, 2.35), rot=(0, 0, 20))


def build():
    K.seed(74)
    plinth()
    robe()
    head()
    arms()
    staff()
    sack()
    K.collider("Body", (3.8, 3.8, 8.2), (0, 0, 4.1))


K.run(build, tier="A")
