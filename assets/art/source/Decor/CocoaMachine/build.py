"""CocoaMachine (CM2-DECO2d step 1): a red hot-chocolate vending machine on a dark plinth with a lit
front panel (a mug with steam), a cup nook with a cup under a gold nozzle, a keypad and a coin plate,
a garland under the snowy roof, a mug sign on top and a snowy standing mat in front.

blender -b --factory-startup --python assets/art/source/Decor/CocoaMachine/build.py -- --out assets/art/source/Decor/CocoaMachine/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 6 x 7 (x, y, z):
cabinet y 0..3, mat y -3..0. Values: docs/plans/CM2-DECO2d.md. Collider Body (cabinet only),
attachments CupSpot (customer stand) and Dispenser (the nook). Original model, cm2 kit.
Order matters: K.run names each merged MeshPart after the first shape of its key, so the first
(and only) LightWarm shape is Glow.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def build():
    K.seed(66)
    # body
    K.box("Plinth", "MetalDark", (3.7, 2.7, 0.3), (0, 1.6, 0.15), bevel=0.04)
    K.box("Cabinet", "RoofRed", (3.4, 2.4, 5.6), (0, 1.65, 3.1), bevel=0.06)
    for x in (-1.62, 1.62):
        for y in (0.5, 2.8):
            K.box("Pilasters", "RoofRedShade", (0.25, 0.25, 5.6), (x, y, 3.1))
    for x in (-1.72, 1.72):
        for z in (1.2, 1.4, 1.6):
            K.box("Vents", "MetalDark", (0.06, 1.2, 0.08), (x, 1.65, z))
    # roof, snow and the mug sign on top
    K.box("Roof", "WoodWarm", (3.7, 2.7, 0.3), (0, 1.6, 6.05), bevel=0.04)
    K.snow_cap((3.6, 2.6, 0.2), (0, 1.6, 6.2))
    K.box("Sign", "WoodWarmShade", (2.4, 0.2, 0.5), (0, 0.6, 6.55), bevel=0.03)
    K.box("Icon", "FabricCream", (0.28, 0.06, 0.3), (0, 0.47, 6.55))
    K.box("Icon", "FabricCream", (0.08, 0.06, 0.16), (0.19, 0.47, 6.57))
    # lit front panel with a mug picture
    K.box("Glow", "LightWarm", (2.3, 0.1, 1.8), (0, 0.38, 4.7))
    K.box("Frame", "GoldAccent", (2.6, 0.08, 2.0), (0, 0.42, 4.7))
    K.box("Mug", "RoofRedShade", (0.8, 0.06, 0.9), (-0.1, 0.31, 4.55), bevel=0.02)
    K.box("Mug", "RoofRedShade", (0.2, 0.06, 0.45), (0.42, 0.31, 4.6))
    for x in (-0.35, -0.1, 0.15):
        K.box("Steam", "SnowWhite", (0.08, 0.06, 0.35), (x, 0.31, 5.3))
    # cup nook
    K.box("Nook", "MetalDark", (1.2, 0.1, 1.1), (0, 0.42, 2.95))
    K.box("Hood", "RoofRedShade", (1.4, 0.5, 0.15), (0, 0.2, 3.55), bevel=0.03)
    for x in (-0.66, 0.66):
        K.box("Hood", "RoofRedShade", (0.12, 0.5, 1.2), (x, 0.2, 2.95))
    K.cylinder("Nozzle", "GoldAccent", 0.06, 0.15, (0, 0.15, 3.42))
    K.box("Tray", "GoldAccent", (1.2, 0.5, 0.08), (0, 0.2, 2.44))
    # cup in the nook (same look as Props/CocoaCup)
    K.cylinder("Cup", "FabricCream", 0.2, 0.5, (0, 0.15, 2.73), verts=8, bevel=0.02)
    K.cylinder("Cocoa", "WoodWarmShade", 0.18, 0.04, (0, 0.15, 2.98), verts=8)
    # controls
    K.box("Keypad", "MetalDark", (0.6, 0.08, 0.8), (1.15, 0.41, 2.95))
    for x in (1.0, 1.3):
        for z in (3.2, 2.95, 2.7):
            K.ball("Buttons", "GoldAccent", 0.06, (x, 0.36, z))
    K.box("CoinPlate", "MetalDark", (0.5, 0.08, 0.7), (-1.15, 0.42, 2.95))
    K.box("Slot", "GoldAccent", (0.08, 0.06, 0.3), (-1.15, 0.37, 3.1))
    K.box("Flap", "MetalDark", (1.6, 0.08, 0.5), (0, 0.42, 1.2))
    K.box("Stripe", "GoldAccent", (3.4, 0.06, 0.12), (0, 0.43, 2.0))
    # garland under the roof edge
    for i in range(7):
        K.ball("Garland", "NeedleGreen", 0.18, (-1.5 + 0.5 * i, 0.3, 5.9))
    K.ball("Bow", "RoofRed", 0.12, (0, 0.12, 5.9))
    # snowy standing mat in front (z <= 0.2, outside the collider)
    K.box("MatEdge", "RoofRed", (3.0, 2.6, 0.06), (0, -1.5, 0.03))
    K.box("Mat", "WoodWarm", (2.7, 2.3, 0.06), (0, -1.5, 0.06))
    K.snow_cap((0.9, 0.8, 0.1), (-0.9, -2.3, 0.09))
    K.snow_cap((0.7, 0.6, 0.1), (1.0, -0.6, 0.09))
    K.collider("Body", (3.6, 2.6, 6.6), (0, 1.6, 3.3))
    K.attachment("CupSpot", (0, -1.5, 0))
    K.attachment("Dispenser", (0, 0.1, 3.2))


K.run(build, tier="A")
