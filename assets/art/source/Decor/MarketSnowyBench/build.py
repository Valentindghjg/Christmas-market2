"""MarketSnowyBench (CM2-DECO2a step 2): rustic plank bench on two log stumps, plank backrest with a
red top rail and gold post caps, snow on the seat and the rail, a striped blanket over the left end.
Sitter faces -Y. Differs from the iron park bench Props/Bench.

blender -b --factory-startup --python assets/art/source/Decor/MarketSnowyBench/build.py -- --out assets/art/source/Decor/MarketSnowyBench/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 3 x 4 (x, y, z).
Values: docs/plans/CM2-DECO2a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def build():
    K.seed(42)
    # stumps and seat
    for x in (-2.1, 2.1):
        K.cylinder("Stumps", "BarkBrown", 0.45, 1.1, (x, 0, 0.55), verts=8, bevel=0.04)
    K.planks("Seat", "WoodWarm", 3, (5.6, 0.42, 0.22), (0, -0.55, 1.21), (0, 0.44, 0), jitter=0.03)
    # backrest
    for x in (-2.5, 2.5):
        K.box("BackPosts", "WoodWarmShade", (0.3, 0.3, 2.4), (x, 0.6, 2.3), bevel=0.04)
    K.planks("Back", "WoodWarm", 2, (5.4, 0.2, 0.45), (0, 0.6, 1.85), (0, 0, 0.6), jitter=0.03)
    K.box("TopRail", "RoofRed", (5.8, 0.35, 0.35), (0, 0.6, 3.25), bevel=0.06)
    for x in (-2.5, 2.5):
        K.ball("PostCaps", "GoldAccent", 0.22, (x, 0.6, 3.6), detail=0)
    # snow on the rail and the right half of the seat
    K.snow_cap((5.8, 0.4, 0.12), (0, 0.6, 3.425))
    K.snow_cap((3.0, 1.2, 0.15), (0.9, -0.11, 1.32))
    # blanket over the left end: top and front fold, two stripes each (0.02 proud, no z-fighting)
    K.box("Blanket", "FabricCream", (1.4, 1.35, 0.12), (-1.9, -0.1, 1.38))
    K.box("Blanket", "FabricCream", (1.4, 0.12, 0.7), (-1.9, -0.82, 1.05))
    for x in (-2.3, -1.5):
        K.box("Stripes", "RoofRedShade", (0.18, 1.39, 0.16), (x, -0.1, 1.38))
        K.box("Stripes", "RoofRedShade", (0.18, 0.16, 0.74), (x, -0.82, 1.05))
    K.collider("Body", (6.0, 1.8, 3.8), (0, 0.05, 1.9))


K.run(build, tier="A")
