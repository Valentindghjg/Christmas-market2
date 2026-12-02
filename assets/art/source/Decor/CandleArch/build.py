"""CandleArch (CM2-DECO4b step 1): wooden candle arch on a snowy base - nine arch segments carrying
seven candles in gold cups, and a little village inside (two houses with red roofs, a church tower with
a spire, glowing windows and two small firs). Faces -Y. Static.

blender -b --factory-startup --python assets/art/source/Decor/CandleArch/build.py -- --out assets/art/source/Decor/CandleArch/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 2 x 4 (x, y, z).
Values: docs/plans/CM2-DECO4b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

ARCH_Z = 0.4
ARCH_R = 2.35
CANDLE_R = 2.6


def base():
    K.box("Base", "WoodWarmShade", (5.6, 1.2, 0.4), (0, 0, 0.2), bevel=0.05)
    K.snow_cap((5.4, 0.4, 0.08), (0, -0.4, 0.4))
    K.snow_cap((5.4, 0.4, 0.1), (0, 0.4, 0.4))


def arch():
    for i in range(9):
        theta = 10 + 20 * i
        t = math.radians(theta)
        loc = (ARCH_R * math.cos(t), 0, ARCH_Z + ARCH_R * math.sin(t))
        # render 1: V-notches showed between the segments on the outer edge (0.85 long); 0.92 closes them
        K.box("Arch", "WoodWarm", (0.5, 0.3, 0.92), loc, rot=(0, -theta, 0), bevel=0.03)
    for s in (-1, 1):
        K.box("Arch", "WoodWarm", (0.6, 0.34, 0.3), (s * ARCH_R, 0, 0.55))


def candles():
    for k in range(7):
        t = math.radians(15 + 25 * k)
        x, z = CANDLE_R * math.cos(t), ARCH_Z + CANDLE_R * math.sin(t)
        K.cylinder("Cups", "GoldAccent", 0.14, 0.1, (x, 0, z + 0.05), verts=6)
        K.cylinder("Candles", "FabricCream", 0.1, 0.6, (x, 0, z + 0.3), verts=6)
        K.cone("Flames", "LightWarm", 0.07, 0.01, 0.2, (x, 0, z + 0.7), verts=6)


def village():
    K.box("Village", "WoodWarm", (0.9, 0.2, 0.7), (-1.0, 0, 0.75))
    K.box("Village", "WoodWarm", (0.7, 0.2, 0.55), (1.05, 0, 0.675))
    K.box("Village", "WoodWarm", (0.5, 0.2, 1.4), (0, 0, 1.1))
    K.prism("Roofs", "RoofRed", 1.0, 0.24, 0.45, (-1.0, 0, 1.1))
    K.prism("Roofs", "RoofRed", 0.8, 0.24, 0.4, (1.05, 0, 0.95))
    K.cone("Roofs", "RoofRed", 0.36, 0, 0.6, (0, 0, 2.1), rot=(0, 0, 45), verts=4)
    K.box("Flames", "LightWarm", (0.2, 0.06, 0.2), (-1.0, -0.12, 0.75))
    K.box("Flames", "LightWarm", (0.2, 0.06, 0.2), (1.05, -0.12, 0.68))
    K.box("Flames", "LightWarm", (0.16, 0.06, 0.3), (0, -0.12, 1.3))
    for s in (-1, 1):
        K.fir(0.9, 0.25, (s * 0.5, 0, 0.4), tiers=2)


def build():
    K.seed(56)
    base()
    arch()
    candles()
    village()
    K.collider("Body", (5.6, 1.2, 3.8), (0, 0, 1.9))


K.run(build, tier="A")
