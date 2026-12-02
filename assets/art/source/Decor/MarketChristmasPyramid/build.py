"""MarketChristmasPyramid (CM2-DECO2c step 3): Erzgebirge-style Christmas pyramid - octagonal base with
eight candles, three tiers on turned posts around a central shaft, small figures, firs and gifts on the
tiers, a snowy top deck, an eight-blade rotor and a gold star. Static (the rotor does not turn).

blender -b --factory-startup --python assets/art/source/Decor/MarketChristmasPyramid/build.py -- --out assets/art/source/Decor/MarketChristmasPyramid/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 6 x 12 (x, y, z).
Values: docs/plans/CM2-DECO2c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

OCT = (0, 0, 22.5)
# Blades (2.3 long at r 1.45) would end at r 0.30, 0.05 short of the hub (r 0.25): no floating parts,
# so they sit at r 1.4 and are 2.4 long (inner end r 0.2, inside the hub; outer tip r 2.6 as before + 0.05).
BLADE_R, BLADE_LEN = 1.4, 2.4


def star(part, key, r_out, r_in, depth, loc):
    """Flat five-point star in the XZ plane facing -Y: 10 rim points, centre vertex per face."""
    verts = []
    for y in (-depth / 2, depth / 2):
        for k in range(10):
            a = math.radians(90 + 36 * k)
            r = r_out if k % 2 == 0 else r_in
            verts.append((r * math.cos(a), y, r * math.sin(a)))
    verts += [(0, -depth / 2, 0), (0, depth / 2, 0)]
    front, back = 20, 21
    faces = []
    for k in range(10):
        n = (k + 1) % 10
        faces.append((front, k, n))
        faces.append((back, 10 + n, 10 + k))
        faces.append((k, 10 + k, 10 + n, n))
    obj = K._mesh_object("%s_%s" % (part, key), verts, faces)
    return K._finish_shape(obj, part, key, loc, (0, 0, 0), 0)


def ring8(r, z):
    """Eight points at phi = 22.5 + 45 k (the octagon corners)."""
    for k in range(8):
        p = math.radians(22.5 + 45 * k)
        yield (r * math.cos(p), r * math.sin(p), z)


def figure(coat, hat, x, y, z):
    K.cone("Coats", coat, 0.32, 0.12, 0.8, (x, y, z + 0.4), verts=8)
    K.ball("Heads", "FabricCream", 0.17, (x, y, z + 0.95))
    K.cone("Hats", hat, 0.17, 0.02, 0.3, (x, y, z + 1.2), verts=6)


def red(x, y, z):
    figure("RoofRed", "RoofGreen", x, y, z)


def green(x, y, z):
    figure("RoofGreen", "RoofRed", x, y, z)


def frame():
    K.cylinder("Base", "WoodWarmShade", 2.9, 0.4, (0, 0, 0.2), rot=OCT, bevel=0.05)
    for r, z in ((2.3, 3.6), (1.8, 6.4), (1.3, 8.8)):
        K.cylinder("Decks", "WoodWarm", r, 0.2, (0, 0, z), rot=OCT, bevel=0.04)
    K.cylinder("Snow", "SnowWhite", 1.25, 0.1, (0, 0, 8.95), rot=OCT, bevel=0.04)
    K.cylinder("Shaft", "WoodWarmShade", 0.12, 10.2, (0, 0, 5.5))
    for (w, h), r, z in (((0.16, 3.1), 2.1, 1.95), ((0.14, 2.6), 1.6, 5.0), ((0.12, 2.2), 1.1, 7.6)):
        for p in ring8(r, z):
            K.box("Posts", "WoodWarmShade", (w, w, h), p)
    for x, y, _ in ring8(2.55, 0):
        K.cylinder("CandleCups", "GoldAccent", 0.18, 0.1, (x, y, 0.45), verts=6)
        K.cylinder("Candles", "FabricCream", 0.12, 0.8, (x, y, 0.8), verts=6)
        K.cone("Flames", "LightWarm", 0.08, 0.01, 0.22, (x, y, 1.32), verts=6)


def tiers():
    # tier 1 (floor 0.4)
    red(0, -1.2, 0.4)
    green(1.04, 0.6, 0.4)
    K.fir(1.6, 0.45, (-1.04, 0.6, 0.4), tiers=3)
    K.box("Gifts", "RoofGreen", (0.35, 0.35, 0.3), (0.55, -1.0, 0.55), bevel=0.02)
    K.box("Gifts", "RoofRed", (0.3, 0.3, 0.25), (-0.55, -1.05, 0.525), bevel=0.02)
    # tier 2 (floor 3.7)
    K.fir(1.4, 0.4, (0, -0.9, 3.7), tiers=3)
    red(0.78, 0.45, 3.7)
    green(-0.78, 0.45, 3.7)
    # tier 3 (floor 6.5)
    red(0, -0.6, 6.5)
    K.fir(1.2, 0.3, (0, 0.55, 6.5), tiers=2)


def rotor():
    K.cylinder("Hub", "GoldAccent", 0.25, 0.3, (0, 0, 10.5))
    for k in range(8):
        phi = 45 * k
        p = math.radians(phi)
        loc = (BLADE_R * math.cos(p), BLADE_R * math.sin(p), 10.6)
        K.box("Blades", "WoodWarm", (BLADE_LEN, 0.5, 0.06), loc, rot=(25, 0, phi))
    K.cylinder("Spire", "GoldAccent", 0.06, 0.6, (0, 0, 10.95))
    star("Star", "GoldAccent", 0.45, 0.2, 0.12, (0, 0, 11.3))


def build():
    K.seed(49)
    frame()
    tiers()
    rotor()
    K.collider("Body", (5.6, 5.6, 11.6), (0, 0, 5.8))


K.run(build, tier="A")
