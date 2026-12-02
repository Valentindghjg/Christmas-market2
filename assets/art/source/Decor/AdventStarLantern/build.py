"""AdventStarLantern (CM2-DECO4a step 2): wooden post with an arm and a hanging glowing star (gold core,
fourteen warm spikes), a small snowy fir and a gift below.

blender -b --factory-startup --python assets/art/source/Decor/AdventStarLantern/build.py -- --out assets/art/source/Decor/AdventStarLantern/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 3 x 8 (x, y, z).
Values: docs/plans/CM2-DECO4a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

STAR = Vector((0.4, 0, 4.9))


def spike_dirs():
    dirs = []
    for axis in range(3):
        for s in (-1, 1):
            d = [0, 0, 0]
            d[axis] = s
            dirs.append(Vector(d))
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                dirs.append(Vector((sx, sy, sz)).normalized())
    return dirs


def post():
    K.cylinder("Base", "StoneGray", 0.45, 0.3, (-1.0, 0, 0.15), bevel=0.04)
    K.snow_cap((0.8, 0.8, 0.1), (-1.0, 0, 0.3))
    K.post("Post", "WoodWarmShade", 6.6, (-1.0, 0, 0.3), width=0.3)
    K.ball("Cap", "GoldAccent", 0.2, (-1.0, 0, 7.05))
    K.box("Arm", "WoodWarmShade", (1.7, 0.2, 0.2), (-0.25, 0, 6.6), bevel=0.03)
    K.box("Arm", "WoodWarmShade", (0.7, 0.14, 0.14), (-0.65, 0, 6.25), rot=(0, -45, 0))
    K.box("Chain", "MetalDark", (0.05, 0.05, 0.6), (0.4, 0, 6.2))


def star():
    K.ball("Core", "GoldAccent", 0.35, tuple(STAR))
    for d in spike_dirs():
        rot = Vector((0, 0, 1)).rotation_difference(d).to_euler()
        loc = STAR + 0.65 * d
        K.cone("Star", "LightWarm", 0.22, 0, 0.7, tuple(loc), rot=tuple(math.degrees(a) for a in rot), verts=4)


def ground():
    K.fir(1.6, 0.45, (0.6, 0.6, 0), tiers=3)
    K.box("Gift", "RoofRed", (0.5, 0.5, 0.4), (0.5, -0.7, 0.2), bevel=0.03)
    K.box("Ribbon", "GoldAccent", (0.52, 0.1, 0.42), (0.5, -0.7, 0.21))
    K.box("Ribbon", "GoldAccent", (0.1, 0.52, 0.42), (0.5, -0.7, 0.21))


def build():
    K.seed(51)
    post()
    star()
    ground()
    K.collider("Body", (2.8, 2.0, 7.2), (-0.05, 0, 3.6))


K.run(build, tier="A")
