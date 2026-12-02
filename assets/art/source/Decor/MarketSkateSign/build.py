"""MarketSkateSign (CM2-DECO2b step 1): a wooden post with a gold cap and a braced arm, a red-framed
picture board hanging on two hooks with a picture of two ice skates (no letters), snow on the arm,
the board and the base, and a small ice patch in front.

blender -b --factory-startup --python assets/art/source/Decor/MarketSkateSign/build.py -- --out assets/art/source/Decor/MarketSkateSign/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 2 x 8 (x, y, z).
Values: docs/plans/CM2-DECO2b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

PIC_Y = -0.105  # picture layer, its back face touches the board front (-0.075)


def skate(cx):
    """One skate seen from the side, toe to +X: boot shaft, foot, blade with a curled toe, two laces."""
    K.box("Boot", "FabricCream", (0.3, 0.06, 0.5), (cx - 0.12, PIC_Y, 5.85))
    K.box("Boot", "FabricCream", (0.55, 0.06, 0.22), (cx, PIC_Y, 5.6))
    K.box("Blade", "StoneGray", (0.7, 0.06, 0.06), (cx + 0.02, PIC_Y, 5.47))
    K.cylinder("Blade", "StoneGray", 0.06, 0.06, (cx + 0.37, PIC_Y, 5.52), rot=(90, 0, 0))
    for z in (5.95, 5.8):
        K.box("Laces", "GoldAccent", (0.2, 0.07, 0.04), (cx - 0.12, -0.11, z))


def build():
    K.seed(44)
    # post on a stone foot
    K.box("Base", "StoneGray", (0.8, 0.8, 0.3), (-1.0, 0, 0.15), bevel=0.04)
    K.post("Post", "WoodWarmShade", 7.2, (-1.0, 0, 0.3), width=0.35)
    K.ball("Cap", "GoldAccent", 0.22, (-1.0, 0, 7.62))
    # arm and diagonal brace (right end up)
    K.box("Arm", "WoodWarmShade", (2.4, 0.22, 0.22), (0.15, 0, 6.9), bevel=0.03)
    K.box("Brace", "WoodWarmShade", (0.85, 0.15, 0.15), (-0.56, 0, 6.5), rot=(0, -45, 0))
    for x in (-0.35, 0.95):
        K.box("Hooks", "MetalDark", (0.06, 0.06, 0.45), (x, 0, 6.6))
    # picture board in a red frame
    K.box("Frame", "RoofRed", (1.95, 0.12, 1.45), (0.3, 0.06, 5.75), bevel=0.03)
    K.box("Board", "WoodWarm", (1.8, 0.15, 1.3), (0.3, 0, 5.75), bevel=0.04)
    for cx in (-0.15, 0.65):
        skate(cx)
    # snow
    K.snow_cap((2.3, 0.3, 0.1), (0.15, 0, 7.01))
    K.snow_cap((2.0, 0.3, 0.12), (0.3, 0.03, 6.475))
    K.snow_cap((0.8, 0.8, 0.12), (-1.0, 0, 0.3))
    # ice patch
    K.cylinder("Ice", "GlassBlue", 0.85, 0.06, (0.45, -0.1, 0.03), verts=10)
    K.collider("Body", (2.8, 1.8, 7.8), (0, 0, 3.9))


K.run(build, tier="A")
