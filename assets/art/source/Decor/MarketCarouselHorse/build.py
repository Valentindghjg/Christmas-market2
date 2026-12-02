"""MarketCarouselHorse (CM2-DECO2c step 2): cream carousel horse with gold mane, tail and hooves and
a red saddle on a gold pole, on a round wooden plinth under a red scalloped canopy with warm lights,
a snow cap and a gold finial. Head to -Y. Static (does not turn).

blender -b --factory-startup --python assets/art/source/Decor/MarketCarouselHorse/build.py -- --out assets/art/source/Decor/MarketCarouselHorse/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 6 x 8 (x, y, z).
Values: docs/plans/CM2-DECO2c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

HORSE = "FabricCream"


def at_ring(r, phi_deg, z):
    p = math.radians(phi_deg)
    return (r * math.cos(p), r * math.sin(p), z)


def stand():
    K.cylinder("Plinth", "WoodWarmShade", 1.9, 0.3, (0, 0, 0.15), verts=10, bevel=0.04)
    K.cylinder("Deck", "WoodWarm", 1.6, 0.3, (0, 0, 0.45), verts=10, bevel=0.04)
    K.cylinder("Pole", "GoldAccent", 0.1, 6.3, (0, 0, 3.75))
    for z in (1.2, 5.8):
        K.cylinder("Collar", "RoofRed", 0.16, 0.15, (0, 0, z))


def horse():
    K.box("Body", HORSE, (1.0, 2.2, 1.0), (0, 0, 3.2), bevel=0.06)
    K.box("Neck", HORSE, (0.6, 0.8, 1.2), (0, -1.15, 3.85), rot=(30, 0, 0), bevel=0.05)
    K.box("Head", HORSE, (0.5, 1.0, 0.5), (0, -1.75, 4.45), rot=(25, 0, 0), bevel=0.05)
    K.box("Muzzle", "FabricCreamShade", (0.44, 0.35, 0.42), (0, -2.3, 4.17), rot=(25, 0, 0), bevel=0.04)
    for sx in (-1, 1):
        K.cone("Ears", HORSE, 0.1, 0.02, 0.3, (sx * 0.15, -1.54, 4.95), verts=6)
        K.ball("Eyes", "MetalDark", 0.07, (sx * 0.25, -1.92, 4.46))
        # legs: front pair reaching forward, hind pair back (galloping pose), gold hooves
        K.box("Legs", HORSE, (0.24, 0.24, 1.2), (sx * 0.3, -0.8, 2.45), rot=(-35, 0, 0), bevel=0.03)
        K.box("Legs", HORSE, (0.24, 0.24, 1.2), (sx * 0.3, 0.8, 2.45), rot=(35, 0, 0), bevel=0.03)
        K.box("Hooves", "GoldAccent", (0.28, 0.28, 0.18), (sx * 0.3, -1.16, 1.93), rot=(-35, 0, 0))
        K.box("Hooves", "GoldAccent", (0.28, 0.28, 0.18), (sx * 0.3, 1.16, 1.93), rot=(35, 0, 0))
        K.ball("Studs", "GoldAccent", 0.07, (sx * 0.28, -2.02, 4.32))
    K.box("Mane", "GoldAccent", (0.24, 0.2, 1.3), (0, -0.81, 4.16), rot=(30, 0, 0))
    K.cone("Tail", "GoldAccent", 0.22, 0.06, 1.0, (0, 1.5, 3.2), rot=(-125, 0, 0), verts=6)
    K.box("Saddle", "RoofRed", (1.06, 0.9, 0.18), (0, 0.05, 3.75), bevel=0.04)
    K.box("Saddle", "RoofRed", (1.1, 0.7, 0.6), (0, 0.05, 3.45))
    K.box("Bridle", "RoofRed", (0.54, 0.1, 0.54), (0, -2.02, 4.32), rot=(25, 0, 0))


def canopy():
    K.cylinder("Rim", "GoldAccent", 1.95, 0.2, (0, 0, 6.8), verts=10)
    K.cone("Canopy", "RoofRed", 1.9, 0.15, 0.9, (0, 0, 7.25), verts=10)
    for k in range(10):
        phi = 18 + 36 * k
        K.ball("Scallops", "FabricCream", 0.16, at_ring(1.8, phi, 6.62))
        K.ball("Lights", "LightWarm", 0.1, at_ring(1.5, phi, 7.0))
    K.cone("Snow", "SnowWhite", 1.3, 0.2, 0.55, (0, 0, 7.425), verts=10)
    K.ball("Finial", "GoldAccent", 0.14, (0, 0, 7.8))


def build():
    K.seed(48)
    stand()
    horse()
    canopy()
    K.collider("Body", (3.8, 4.8, 7.8), (0, -0.2, 3.9))


K.run(build, tier="A")
