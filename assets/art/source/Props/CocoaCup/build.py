"""CocoaCup (CM2-DECO2d step 2): a cream take-away cup (no handle) with a brown sleeve, cocoa and a
foam top, held by a customer after buying at the cocoa machine.

blender -b --factory-startup --python assets/art/source/Props/CocoaCup/build.py -- --out assets/art/source/Props/CocoaCup/model.blend

Origin = cup bottom centre, front -Y, studs, Z up. Envelope 0.5 x 0.5 x 0.6 (x, y, z).
Values: docs/plans/CM2-DECO2d.md. Attachment Grip, no collider. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def build():
    K.seed(67)
    K.cylinder("Cup", "FabricCream", 0.22, 0.5, (0, 0, 0.25), verts=8, bevel=0.02)
    K.ball("Cup", "FabricCream", 0.08, (0, 0, 0.5))
    K.cylinder("Sleeve", "WoodWarmShade", 0.235, 0.18, (0, 0, 0.22), verts=8)
    K.cylinder("Sleeve", "WoodWarmShade", 0.2, 0.04, (0, 0, 0.49), verts=8)
    K.attachment("Grip", (0, 0, 0.3))


K.run(build, tier="B")
