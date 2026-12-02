"""AdventReindeerSleigh (CM2-DECO4a step 6): red sleigh on gold runners with gifts and a lantern
(+Y half) pulled by a brown reindeer with antlers, harness and bells (-Y half). Static.

blender -b --factory-startup --python assets/art/source/Decor/AdventReindeerSleigh/build.py -- --out assets/art/source/Decor/AdventReindeerSleigh/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 10 x 6 (x, y, z).
Values: docs/plans/CM2-DECO4a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

BODY = ("Torso", "BarkBrown")


def gift(key, size, loc, ribbon):
    w, d, h = size
    K.box(key[0], key[1], size, loc, bevel=0.03)
    K.box(ribbon[0], ribbon[1], (w + 0.02, 0.1, h + 0.02), loc)
    K.box(ribbon[0], ribbon[1], (0.1, d + 0.02, h + 0.02), loc)


def sleigh():
    for s in (-1, 1):
        x = s * 1.0
        K.box("Runners", "GoldAccent", (0.14, 4.0, 0.14), (x, 2.6, 0.07), bevel=0.02)
        K.box("Runners", "GoldAccent", (0.14, 0.6, 0.14), (x, 0.4, 0.3), rot=(-45, 0, 0))
        K.ball("Runners", "GoldAccent", 0.1, (x, 0.18, 0.52))
        for y in (1.4, 3.8):
            # plan (0.1, 0.1, 0.5) at z 0.39 left a 0.01 gap under the body (z 0.65); 0.52 tall, top embedded 0.01
            K.box("Runners", "GoldAccent", (0.1, 0.1, 0.52), (x, y, 0.40))
        K.box("Trim", "GoldAccent", (0.08, 3.6, 0.12), (s * 1.24, 2.7, 1.5))
    K.box("Sleigh", "RoofRed", (2.4, 3.6, 0.9), (0, 2.7, 1.1), bevel=0.06)
    K.box("Sleigh", "RoofRed", (2.4, 0.4, 1.2), (0, 4.3, 2.1), bevel=0.06)
    K.box("Sleigh", "RoofRed", (2.4, 0.3, 0.7), (0, 1.05, 1.85), rot=(25, 0, 0), bevel=0.05)
    K.snow_cap((2.3, 0.36, 0.1), (0, 4.3, 2.7))
    K.box("Seat", "RoofGreen", (2.1, 1.4, 0.25), (0, 3.4, 1.675))
    gift(("Seat", "RoofGreen"), (0.7, 0.7, 0.6), (-0.5, 3.6, 2.1), ("Runners", "GoldAccent"))
    gift(("Chest", "FabricCream"), (0.6, 0.6, 0.8), (0.45, 3.7, 2.2), ("Sleigh", "RoofRed"))
    # lantern on the dash
    K.box("Hooves", "MetalDark", (0.06, 0.06, 0.6), (1.05, 0.95, 2.15))
    K.cone("Hooves", "MetalDark", 0.2, 0.04, 0.15, (1.05, 0.95, 2.835), rot=(0, 0, 45), verts=4)
    K.box("Glow", "LightWarm", (0.24, 0.24, 0.32), (1.05, 0.95, 2.6))


def reindeer():
    K.box(*BODY, (1.0, 2.2, 1.0), (0, -2.4, 2.3), bevel=0.08)
    K.box(*BODY, (0.55, 0.6, 1.1), (0, -3.55, 3.1), rot=(25, 0, 0), bevel=0.05)
    K.box(*BODY, (0.55, 0.9, 0.5), (0, -4.0, 3.75), bevel=0.06)
    K.box(*BODY, (0.45, 0.4, 0.38), (0, -4.5, 3.65))
    K.ball("Nose", "RoofRed", 0.12, (0, -4.72, 3.7))
    K.box("Chest", "FabricCream", (0.7, 0.1, 0.6), (0, -3.52, 2.3))
    K.ball("Chest", "FabricCream", 0.15, (0, -1.25, 2.7))
    K.box("Sleigh", "RoofRed", (1.06, 0.3, 1.06), (0, -2.7, 2.3), bevel=0.03)
    K.box("Sleigh", "RoofRed", (0.65, 0.7, 0.2), (0, -3.35, 2.85), rot=(25, 0, 0))
    K.ball("Runners", "GoldAccent", 0.09, (0, -2.7, 1.72))
    for s in (-1, 1):
        for y in (-3.2, -1.6):
            K.box("Legs", "BarkBrownShade", (0.22, 0.22, 1.7), (s * 0.3, y, 0.95))
            K.box("Hooves", "MetalDark", (0.26, 0.26, 0.12), (s * 0.3, y, 0.06))
        K.cone(*BODY, 0.1, 0.02, 0.3, (s * 0.38, -3.55, 4.0), rot=(0, s * 60, 0), verts=6)
        K.box(*BODY, (0.05, 3.7, 0.05), (s * 0.57, -0.875, 2.2), rot=(-6.25, 0, 0))
        K.ball("Hooves", "MetalDark", 0.06, (s * 0.28, -4.05, 3.85))
        K.box(*BODY, (0.1, 0.1, 0.9), (s * 0.35, -3.6, 4.4), rot=(0, s * 25, 0))
        K.box(*BODY, (0.08, 0.08, 0.4), (s * 0.42, -3.685, 4.73), rot=(25, 0, 0))
        K.box(*BODY, (0.08, 0.08, 0.4), (s * 0.5, -3.685, 4.9), rot=(25, 0, 0))
        K.ball("Runners", "GoldAccent", 0.09, (s * 0.56, -2.7, 2.1))


def build():
    K.seed(55)
    sleigh()
    reindeer()
    K.collider("Body", (2.6, 9.4, 5.0), (0, -0.12, 2.5))


K.run(build, tier="A")
