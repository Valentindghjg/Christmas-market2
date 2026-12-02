"""CandleWreathStand (CM2-DECO4b step 3): round wooden table on four braced legs with an Advent wreath
lying on it - twelve needle balls, red berries, four red candles of which one (1st Advent) is lit -
a gold bow on the front edge and a green gift under the table. Static.

blender -b --factory-startup --python assets/art/source/Decor/CandleWreathStand/build.py -- --out assets/art/source/Decor/CandleWreathStand/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 3 x 4 (x, y, z).
Values: docs/plans/CM2-DECO4b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

RING_R = 0.75
RING_Z = 2.35


def on_ring(phi, z):
    p = math.radians(phi)
    return (RING_R * math.cos(p), RING_R * math.sin(p), z)


def table():
    K.snow_cap((2.8, 2.8, 0.12), (0, 0, 0))
    K.cylinder("Table", "WoodWarm", 1.1, 0.2, (0, 0, 2.1), verts=12, bevel=0.04)
    for s in (-1, 1):
        for t in (-1, 1):
            K.box("Legs", "WoodWarmShade", (0.16, 0.16, 2.0), (s * 0.6, t * 0.6, 1.06))
        K.box("Legs", "WoodWarmShade", (1.36, 0.1, 0.1), (0, s * 0.6, 0.5))
        K.box("Legs", "WoodWarmShade", (0.1, 1.36, 0.1), (s * 0.6, 0, 0.5))


def wreath():
    for k in range(12):
        K.ball("Wreath", "NeedleGreen", 0.24, on_ring(30 * k, RING_Z))
    for k in range(4):
        # render 1: berries at z 2.58 floated over the valley between two needle balls; z 2.5 seats them
        K.ball("Berries", "RoofRed", 0.08, on_ring(15 + 90 * k, 2.5))
    for k in range(4):
        phi = 45 + 90 * k
        K.cylinder("Berries", "RoofRed", 0.13, 0.95, on_ring(phi, 2.675), verts=8)
        if phi == 225:
            # plan z 3.28 left the flame 0.005 above the candle top (3.15); 3.27 embeds it
            K.cone("Flame", "LightWarm", 0.08, 0.01, 0.25, on_ring(phi, 3.27), verts=6)
        else:
            K.cylinder("Wicks", "MetalDark", 0.02, 0.1, on_ring(phi, 3.2))


def ribbon():
    K.ball("Ribbon", "GoldAccent", 0.1, (0, -1.12, 2.1))
    for s in (-1, 1):
        # narrow end (r 0.04) at the knot
        K.cone("Ribbon", "GoldAccent", 0.04, 0.15, 0.26, (s * 0.16, -1.12, 2.1), rot=(0, s * 90, 0))
        # tails splay outward from the knot (as DECO4a wreath; r(0, s*15, 0) crossed them into a V)
        K.box("Ribbon", "GoldAccent", (0.08, 0.04, 0.4), (s * 0.08, -1.13, 1.82), rot=(0, -s * 15, 0))


def gift():
    K.box("Gift", "RoofGreen", (0.5, 0.5, 0.4), (0.2, 0.1, 0.32), bevel=0.03)
    K.box("Ribbon", "GoldAccent", (0.52, 0.1, 0.42), (0.2, 0.1, 0.33))
    K.box("Ribbon", "GoldAccent", (0.1, 0.52, 0.42), (0.2, 0.1, 0.33))


def build():
    K.seed(58)
    table()
    wreath()
    ribbon()
    gift()
    K.collider("Body", (2.2, 2.2, 3.4), (0, 0, 1.7))


K.run(build, tier="A")
