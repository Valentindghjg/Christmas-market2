"""WinterIceSculpture (CM2-SEASON2-m1 model 2): carved ice swan with raised, fanned feather wings and an
S-curved neck on an ice block, standing on a snowy stone plinth with a gold band and frost crystals at the
corners. Static, no glow.

blender -b --factory-startup --python assets/art/source/Decor/WinterIceSculpture/build.py -- --out assets/art/source/Decor/WinterIceSculpture/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 7 (x, y, z).
Values: docs/plans/CM2-SEASON2-m1.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

# Neck S: (radius, depth, midpoint, direction B - A)
NECK = (
    (0.24, 0.98, (0, -0.725, 3.525), (0, -0.25, 0.85)),
    (0.20, 0.93, (0, -0.725, 4.35), (0, 0.25, 0.8)),
    (0.17, 0.72, (0, -0.7, 5.05), (0, -0.2, 0.6)),
)
# Feathers of the +x wing: (length, alpha, loc); beta = 25, the -x wing mirrors x and uses -beta
FEATHERS = (
    (2.2, -10, (1.008, 0.541, 4.032)),
    (2.0, -30, (0.916, 0.85, 3.835)),
    (1.7, -50, (0.781, 1.001, 3.545)),
    (1.3, -70, (0.644, 0.961, 3.252)),
)


def rd(d):
    rot = Vector((0, 0, 1)).rotation_difference(Vector(d).normalized()).to_euler()
    return tuple(math.degrees(v) for v in rot)


def plinth():
    K.box("Base", "StoneGray", (2.6, 2.6, 0.8), (0, 0, 0.4), bevel=0.05)
    K.box("Trim", "GoldAccent", (2.66, 2.66, 0.1), (0, 0, 0.62))
    K.snow_cap((2.5, 2.5, 0.12), (0, 0, 0.8))
    for x in (-1.05, 1.05):
        for y in (-1.05, 1.05):
            K.cone("Wing", "NeedleFrost", 0.16, 0, 0.7, (x, y, 1.27), verts=4)


def ice_block():
    K.box("Ice", "GlassBlue", (1.8, 1.8, 1.0), (0, 0, 1.4), bevel=0.06)
    K.cylinder("Ice", "GlassBlue", 1.0, 0.2, (0, 0, 2.0), verts=8)


def swan_body():
    K.ball("Ice", "GlassBlue", 0.8, (0, 0.3, 2.75), detail=2)
    K.ball("Ice", "GlassBlue", 0.7, (0, -0.3, 2.75), detail=2)
    K.cone("Ice", "GlassBlue", 0.45, 0.05, 0.9, (0, 1.15, 3.15), rot=(-60, 0, 0), verts=8)


def neck_and_head():
    for r, depth, loc, d in NECK:
        K.cylinder("Ice", "GlassBlue", r, depth, loc, rot=rd(d), verts=8)
    K.ball("Ice", "GlassBlue", 0.24, (0, -0.85, 3.95), detail=2)
    K.ball("Ice", "GlassBlue", 0.2, (0, -0.6, 4.75), detail=2)
    K.ball("Ice", "GlassBlue", 0.3, (0, -0.88, 5.45), detail=2)
    K.cone("Beak", "NeedleLushIceShade", 0.13, 0.02, 0.4, (0, -1.3, 5.42), rot=(90, 0, 0), verts=6)
    for x in (-0.2, 0.2):
        K.ball("Beak", "NeedleLushIceShade", 0.06, (x, -1.05, 5.52), detail=1)


def wings():
    for length, alpha, (x, y, z) in FEATHERS:
        for side in (1, -1):
            K.box("Wing", "NeedleFrost", (0.12, 0.5, length), (side * x, y, z), rot=(alpha, side * 25, 0),
                  bevel=0.02)


def build():
    K.seed(107)
    plinth()
    ice_block()
    swan_body()
    neck_and_head()
    wings()
    K.collider("Body", (2.6, 2.6, 5.8), (0, 0, 2.9))


K.run(build, tier="A")
