"""AdventCandyLamp (CM2-DECO4a step 3): striped candy-cane pole on a snowy stone foot with a hanging
lantern under the hook, a green bow and a small snow drift.

blender -b --factory-startup --python assets/art/source/Decor/AdventCandyLamp/build.py -- --out assets/art/source/Decor/AdventCandyLamp/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 2 x 8 (x, y, z).
Values: docs/plans/CM2-DECO4a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

POLE_X = -0.6


def stripe(i):
    return ("Stripes", "RoofRed") if i % 2 == 0 else ("Pole", "FabricCream")


def cane():
    K.cylinder("Base", "StoneGray", 0.5, 0.3, (POLE_X, 0, 0.15), bevel=0.04)
    K.snow_cap((0.9, 0.9, 0.1), (POLE_X, 0, 0.3))
    K.snow_cap((1.0, 0.8, 0.1), (0.6, -0.1, 0))
    for i in range(12):
        part, key = stripe(i)
        K.cylinder(part, key, 0.16, 0.5, (POLE_X, 0, 0.55 + 0.5 * i))
    # hook: centre (0, 0, 6.3), radius 0.6, from the pole top over to the lantern side
    for i in range(6):
        theta = 165 - 30 * i
        t = math.radians(theta)
        part, key = stripe(i)
        K.cylinder(part, key, 0.16, 0.36, (0.6 * math.cos(t), 0, 6.3 + 0.6 * math.sin(t)), rot=(0, -theta, 0))
    K.ball("Stripes", "RoofRed", 0.16, (0.6, 0, 6.3))
    K.box("Snow", "SnowWhite", (0.45, 0.34, 0.1), (0, 0, 7.08), bevel=0.04)


def lantern():
    K.box("Chain", "MetalDark", (0.05, 0.05, 0.4), (0.6, 0, 5.95))
    K.cone("LanternTop", "MetalDark", 0.32, 0.06, 0.3, (0.6, 0, 5.6), rot=(0, 0, 45), verts=4)
    K.box("Glow", "LightWarm", (0.36, 0.36, 0.55), (0.6, 0, 5.175))
    for dx in (-0.2, 0.2):
        for dy in (-0.2, 0.2):
            K.box("LanternTop", "MetalDark", (0.06, 0.06, 0.55), (0.6 + dx, dy, 5.175))
    K.box("LanternTop", "MetalDark", (0.48, 0.48, 0.1), (0.6, 0, 4.85))


def bow():
    K.ball("Bow", "RoofGreen", 0.12, (POLE_X, -0.2, 4.3))
    for s in (-1, 1):
        K.cone("Bow", "RoofGreen", 0.05, 0.18, 0.3, (POLE_X + s * 0.18, -0.2, 4.3), rot=(0, s * 90, 0))


def build():
    K.seed(52)
    cane()
    lantern()
    bow()
    K.collider("Body", (2.0, 0.9, 7.1), (-0.1, 0, 3.55))


K.run(build, tier="A")
