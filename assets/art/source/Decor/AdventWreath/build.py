"""AdventWreath (CM2-DECO4a step 1): little green door in a snowy wooden frame with a door wreath -
ten needle balls in a ring, red berries, warm lights and a red bow at the bottom.

blender -b --factory-startup --python assets/art/source/Decor/AdventWreath/build.py -- --out assets/art/source/Decor/AdventWreath/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 2 x 5 (x, y, z).
Values: docs/plans/CM2-DECO4a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

WREATH = (0, -0.35, 2.95)
WREATH_R = 0.6


def on_ring(phi, y):
    p = math.radians(phi)
    return (WREATH[0] + WREATH_R * math.cos(p), y, WREATH[2] + WREATH_R * math.sin(p))


def door():
    K.box("Base", "StoneGray", (2.8, 1.6, 0.3), (0, 0, 0.15), bevel=0.04)
    for x in (-1.15, 1.15):
        # posts 4.06 (plan 4.0): top embedded 0.06 into the lintel, closes the bevel notch seen in render 2
        K.post("Frame", "WoodWarmShade", 4.06, (x, 0, 0.3), width=0.3)
    K.box("Frame", "WoodWarmShade", (2.6, 0.4, 0.3), (0, 0, 4.45), bevel=0.04)
    K.snow_cap((2.7, 0.5, 0.12), (0, 0, 4.6))
    # render 1: bevel notches showed sky at the top corners; door 0.08 taller, embedded 0.06 into the lintel
    K.box("Door", "RoofGreen", (2.0, 0.25, 4.08), (0, 0, 2.32), bevel=0.04)
    for x in (-0.45, 0.45):
        K.box("Panels", "RoofGreenShade", (0.7, 0.06, 1.2), (x, -0.15, 1.1))
    K.ball("Knob", "GoldAccent", 0.08, (0.75, -0.2, 2.1))


def wreath():
    for k in range(10):
        K.ball("Wreath", "NeedleGreen", 0.24, on_ring(36 * k, WREATH[1]))
    for phi in (0, 90, 180):
        K.ball("Berries", "RoofRed", 0.08, on_ring(phi, -0.55))
    for k in range(4):
        K.ball("Lights", "LightWarm", 0.07, on_ring(45 + 90 * k, -0.6))


def bow():
    K.ball("Bow", "RoofRed", 0.12, (0, -0.6, 2.35))
    for s in (-1, 1):
        # narrow end (r 0.05) at the knot
        K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (s * 0.18, -0.6, 2.35), rot=(0, s * 90, 0))
        # tails splay outward at the bottom
        K.box("Bow", "RoofRed", (0.1, 0.04, 0.45), (s * 0.1, -0.6, 2.05), rot=(0, -s * 15, 0))


def build():
    K.seed(50)
    door()
    wreath()
    bow()
    K.collider("Body", (2.8, 1.6, 4.7), (0, 0, 2.35))


K.run(build, tier="A")
