"""FrostIgloo (CM2-DECO4c step 3): little snow-block igloo (stepped dome with block seams), entrance
tunnel and dark door to -Y, a warm lit window, a stack of ice blocks and a small frosted fir. Static.

blender -b --factory-startup --python assets/art/source/Decor/FrostIgloo/build.py -- --out assets/art/source/Decor/FrostIgloo/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 5 x 5 x 3 (x, y, z).
Values: docs/plans/CM2-DECO4c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

DOME = ((2.0, 1.94, 0.35), (1.94, 1.73, 0.85), (1.73, 1.32, 1.35), (1.32, 0, 1.85))


def rd(d):
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return tuple(math.degrees(v) for v in rot)


def dome():
    for r1, r2, z in DOME:
        K.cone("Dome", "SnowWhite", r1, r2, 0.5, (0, 0, z), verts=12)
    for r, z in ((1.96, 0.6), (1.76, 1.1), (1.35, 1.6)):
        K.cylinder("Seams", "SnowShade", r, 0.05, (0, 0, z), verts=12)


def entrance():
    K.box("Dome", "SnowWhite", (1.6, 1.2, 0.8), (0, -1.85, 0.5), bevel=0.05)
    K.cylinder("Dome", "SnowWhite", 0.8, 1.2, (0, -1.85, 0.9), rot=(90, 0, 0), verts=12)
    K.cylinder("Seams", "SnowShade", 0.83, 0.1, (0, -2.35, 0.9), rot=(90, 0, 0), verts=12)
    K.box("Door", "MetalDark", (1.0, 0.06, 1.0), (0, -2.46, 0.65))
    K.cylinder("Door", "MetalDark", 0.5, 0.06, (0, -2.46, 1.15), rot=(90, 0, 0), verts=10)


def window():
    a = math.radians(240)
    flat = Vector((math.cos(a), math.sin(a), 0))
    # tilted to the dome slope (plan: upright disc at R 1.78 floated above the dome at its top edge)
    K.cylinder("Glow", "LightWarm", 0.28, 0.12, tuple(1.76 * flat + Vector((0, 0, 1.0))),
               rot=rd(flat + Vector((0, 0, 0.55))), verts=8)


def blocks():
    for loc in ((1.6, -1.6, 0.275), (1.95, -1.25, 0.275), (1.75, -1.45, 0.625)):
        K.box("Blocks", "GlassBlue", (0.5, 0.4, 0.35), loc, bevel=0.03)


def build():
    K.seed(63)
    K.snow_cap((4.8, 4.8, 0.1), (0, 0, 0))
    dome()
    entrance()
    window()
    blocks()
    K.fir(1.6, 0.4, (-1.9, -1.9, 0.1), tiers=2, needle_key="NeedleSilver")
    K.collider("Body", (4.0, 4.4, 2.1), (0, -0.2, 1.05))


K.run(build, tier="A")
