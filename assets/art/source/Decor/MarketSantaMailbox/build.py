"""MarketSantaMailbox (CM2-DECO2b step 2): a red round-top mailbox on a dark post with a gold collar,
a letter sticking out of the gold slot, a door with a handle, a gold emblem, a glowing side lantern,
a wrapped gift at its foot and snow on the round top and the base.

blender -b --factory-startup --python assets/art/source/Decor/MarketSantaMailbox/build.py -- --out assets/art/source/Decor/MarketSantaMailbox/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 3 x 6 (x, y, z).
Values: docs/plans/CM2-DECO2b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def build():
    K.seed(45)
    # stand
    K.cylinder("Base", "StoneGray", 0.9, 0.3, (0, 0, 0.15), verts=8, bevel=0.04)
    K.cylinder("Post", "MetalDark", 0.18, 2.0, (0, 0, 1.3))
    K.cylinder("Collar", "GoldAccent", 0.3, 0.15, (0, 0, 2.3))
    # body with a round top and a darker trim band where they meet
    K.box("Box", "RoofRed", (1.8, 1.4, 1.9), (0, 0, 3.3), bevel=0.06)
    K.cylinder("Top", "RoofRed", 0.9, 1.4, (0, 0, 4.25), rot=(90, 0, 0), verts=10)
    K.box("Trim", "RoofRedShade", (1.9, 1.5, 0.12), (0, 0, 4.25))
    # front (-Y): slot, letter, door, emblem
    K.box("Slot", "GoldAccent", (0.9, 0.06, 0.18), (0, -0.72, 3.85))
    K.box("SlotDark", "MetalDark", (0.75, 0.06, 0.06), (0, -0.76, 3.85))
    K.box("Letter", "FabricCream", (0.6, 0.04, 0.4), (0.05, -0.8, 4.0), rot=(0, 8, 0))
    K.cylinder("Seal", "RoofRed", 0.07, 0.03, (0.05, -0.835, 4.0), rot=(90, 0, 0))
    K.box("Door", "RoofRedShade", (1.2, 0.05, 0.9), (0, -0.72, 2.95))
    K.ball("Handle", "GoldAccent", 0.08, (0.45, -0.77, 2.95))
    K.cylinder("Emblem", "GoldAccent", 0.2, 0.04, (0, -0.72, 4.6), rot=(90, 0, 0))
    # side lantern (+X); the glow shows through front and back
    K.box("Hook", "MetalDark", (0.35, 0.08, 0.08), (1.07, 0, 3.9))
    K.box("Hook", "MetalDark", (0.06, 0.06, 0.25), (1.2, 0, 3.83))
    K.box("Lantern", "MetalDark", (0.3, 0.3, 0.4), (1.2, 0, 3.55))
    K.box("Glow", "LightWarm", (0.2, 0.34, 0.28), (1.2, 0, 3.55))
    # gift at the foot
    K.box("Gift", "RoofGreen", (0.6, 0.6, 0.5), (-0.95, -0.55, 0.25), bevel=0.03)
    K.box("Ribbon", "GoldAccent", (0.62, 0.12, 0.52), (-0.95, -0.55, 0.26))
    K.box("Ribbon", "GoldAccent", (0.12, 0.62, 0.52), (-0.95, -0.55, 0.26))
    # snow draped over the round top (render round 1: one flat 1.2-wide slab left gaps under its ends):
    # a slab on the flat top facet (z 5.106) plus one on each 36-degree shoulder facet
    K.box("Snow", "SnowWhite", (0.66, 1.5, 0.16), (0, 0, 5.086 + 0.08), bevel=0.07)
    for side in (-1, 1):
        K.box("Snow", "SnowWhite", (0.6, 1.5, 0.14), (side * 0.533, 0, 4.983), rot=(0, side * 36, 0), bevel=0.06)
    K.snow_cap((0.6, 0.5, 0.1), (0.35, 0.35, 0.3))
    K.collider("Body", (2.0, 1.6, 5.3), (0, 0, 2.65))


K.run(build, tier="A")
