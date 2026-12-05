"""DecorSnowMaker (CM2-DECORECON-m2, model 3): a snow cannon on a red tripod mast blowing a snow plume
to the front, a control box, a fir and a snow pile on a stone base. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorSnowMaker/build.py -- --out assets/art/source/Decor/DecorSnowMaker/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 8 (x, y, z).
Values: docs/plans/CM2-DECORECON-m2.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

BARREL = (65, 0, 0)  # axis (0, -0.906, 0.423)
TOP = Vector((0, 0.4, 5.6))
FEET = [Vector((0, 1.7, 0.3)), Vector((-1.13, -0.25, 0.3)), Vector((1.13, -0.25, 0.3))]


def rd(d):
    e = Vector((0, 0, 1)).rotation_difference(d).to_euler()
    return tuple(math.degrees(a) for a in e)


def base():
    K.box("Base", "StoneGray", (3.0, 3.0, 0.3), (0, 0.3, 0.15), bevel=0.04)
    # Amendment 2: snow cover, a pile and drifts, all above the ground (the plan's pile balls reached z -0.8)
    K.snow_cap((2.8, 2.8, 0.1), (0, 0.3, 0.3))
    K.snow_cap((1.8, 1.0, 0.25), (0, -0.6, 0.4))
    K.ball("Snow", "SnowWhite", 0.4, (-0.45, -0.65, 0.62), detail=2)
    K.ball("Snow", "SnowWhite", 0.35, (0.5, -0.55, 0.6), detail=2)
    K.ball("Snow", "SnowWhite", 0.3, (0.05, -0.9, 0.62), detail=2)


def tripod():
    for foot in FEET:
        d = TOP - foot
        rot = rd(d)
        K.box("Mast", "RoofRed", (0.22, 0.22, 5.46), tuple((foot + TOP) / 2), rot=rot, bevel=0.03)
        K.box("Trim", "GoldAccent", (0.26, 0.26, 0.25), tuple(foot + 0.35 * d), rot=rot)
        K.ball("Snow", "SnowWhite", 0.22, (foot.x, foot.y, 0.45), detail=2)  # foot drift (Amendment 2)


def head():
    K.box("Trim", "MetalDark", (0.8, 0.8, 0.5), (0, 0.4, 5.75))
    for s in (-1, 1):
        K.box("Glow", "LightWarm", (0.3, 0.2, 0.3), (s * 0.55, 0.0, 5.75))
        K.box("Trim", "MetalDark", (0.36, 0.1, 0.36), (s * 0.55, 0.12, 5.75))  # lamp housing (Amendment 2)
    K.cylinder("Body", "FabricCream", 0.75, 2.2, (0, 0.1, 6.4), rot=BARREL, verts=10)
    K.cylinder("Trim", "MetalDark", 0.7, 0.1, (0, 1.15, 5.91), rot=BARREL)  # back grille
    K.cylinder("Trim", "GoldAccent", 0.8, 0.15, (0, -0.92, 6.88), rot=BARREL)  # nozzle ring
    # stripe 10-sided like the barrel (render round 1: the planned 8-sided ring showed only at the barrel corners)
    K.cylinder("Mast", "RoofRed", 0.77, 0.25, (0, 0.1, 6.4), rot=BARREL, verts=10)  # stripe
    # Amendment 2: nozzle, grille spokes and a plume chain from the nozzle tip
    K.cone("Trim", "MetalDark", 0.6, 0.4, 0.3, (0, -1.033, 6.928), rot=BARREL, verts=10)
    K.box("Trim", "GoldAccent", (1.3, 0.08, 0.12), (0, 1.222, 5.876), rot=BARREL)
    K.box("Trim", "GoldAccent", (0.08, 1.3, 0.12), (0, 1.222, 5.876), rot=BARREL)
    K.ball("Snow", "SnowWhite", 0.28, (0, -1.42, 7.08), detail=2)
    K.ball("Snow", "SnowWhite", 0.25, (0.12, -1.68, 6.92), detail=2)
    K.ball("Snow", "SnowWhite", 0.2, (-0.1, -1.72, 6.62), detail=2)
    K.ball("Snow", "SnowWhite", 0.15, (0.05, -1.75, 6.32), detail=2)


def control():
    K.box("Mast", "RoofRed", (0.8, 0.6, 1.0), (1.2, 1.2, 0.8), bevel=0.04)
    K.box("Glow", "LightWarm", (0.2, 0.06, 0.2), (1.2, 0.88, 1.0))
    K.snow_cap((0.8, 0.6, 0.1), (1.2, 1.2, 1.3))


def build():
    K.seed(75)
    base()
    tripod()
    head()
    control()
    # Amendment 1: below the 1500-triangle floor, no reduction, fir tiers 3 -> 4
    K.fir(2.0, 0.6, (-1.25, 1.2, 0.3), tiers=4)
    K.fir(1.4, 0.4, (-1.2, -0.9, 0.3), tiers=3)  # front left (Amendment 2)
    K.collider("Body", (3.6, 3.6, 7.6), (0, 0, 3.8))


K.run(build, tier="A")
