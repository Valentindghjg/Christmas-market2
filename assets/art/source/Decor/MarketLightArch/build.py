"""MarketLightArch (CM2-DECO2c step 1): wooden arch gate on two banded pillars with stone feet, a
green garland and warm string lights along the arch, a snowy crown, a gold star on top, a gold bell
with a red bow hanging in the middle and two small firs at the pillar feet.

blender -b --factory-startup --python assets/art/source/Decor/MarketLightArch/build.py -- --out assets/art/source/Decor/MarketLightArch/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 10 x 3 x 12 (x, y, z).
Values: docs/plans/CM2-DECO2c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import random
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

PILLAR_X = 4.3
ARCH_Z = 6.4
ARCH_R = 4.3
SEGMENTS = 8
# 12 round balls r 0.32 on 15 degree steps would leave 0.49-stud gaps (bead chain, DECO2b LanternRow
# render round 1); stretching each ball along the arch tangent closes them into one rope
# (render round 1 here: 1.9 still showed the arch between the pointed ends, so 2.3)
GARLAND_STRETCH = 2.3
# render round 1: snow slabs 1.6 long on the r 4.6 arc (1.81 per segment) left 0.2 gaps; 1.85 closes them
SNOW_LEN = 1.85


def star(part, key, r_out, r_in, depth, loc):
    """Flat five-point star in the XZ plane facing -Y: 10 rim points, centre vertex per face."""
    verts = []
    for y in (-depth / 2, depth / 2):
        for k in range(10):
            a = math.radians(90 + 36 * k)
            r = r_out if k % 2 == 0 else r_in
            verts.append((r * math.cos(a), y, r * math.sin(a)))
    verts += [(0, -depth / 2, 0), (0, depth / 2, 0)]
    front, back = 20, 21
    faces = []
    for k in range(10):
        n = (k + 1) % 10
        faces.append((front, k, n))
        faces.append((back, 10 + n, 10 + k))
        faces.append((k, 10 + k, 10 + n, n))
    obj = K._mesh_object("%s_%s" % (part, key), verts, faces)
    return K._finish_shape(obj, part, key, loc, (0, 0, 0), 0)


def on_arch(radius, theta_deg, y):
    t = math.radians(theta_deg)
    return (radius * math.cos(t), y, ARCH_Z + radius * math.sin(t))


def pillar(x):
    K.box("Foot", "StoneGray", (1.2, 1.2, 0.5), (x, 0, 0.25), bevel=0.04)
    K.snow_cap((1.1, 1.1, 0.1), (x, 0, 0.5))
    K.post("Pillar", "WoodWarmShade", 5.9, (x, 0, 0.5), width=0.6)
    for z in (2.0, 3.8, 5.6):
        K.box("Bands", "RoofRed", (0.66, 0.66, 0.25), (x, 0, z), bevel=0.03)
    K.box("Capital", "WoodWarmShade", (0.8, 0.8, 0.3), (x, 0, ARCH_Z), bevel=0.04)


def arch(rng):
    for i in range(SEGMENTS):
        theta = 11.25 + 22.5 * i
        K.box("Arch", "WoodWarm", (1.75, 0.5, 0.45), on_arch(ARCH_R, theta, 0), rot=(0, 90 - theta, 0), bevel=0.04)
        if 2 <= i <= 5:
            K.box("Snow", "SnowWhite", (SNOW_LEN, 0.55, 0.14), on_arch(4.6, theta, 0), rot=(0, 90 - theta, 0), bevel=0.06)
    for k in range(12):
        theta = 7.5 + 15 * k
        ball = K.ball("Garland", "NeedleGreen", 0.32, on_arch(ARCH_R, theta, -0.25))
        ball.scale = (GARLAND_STRETCH, 1.0, 1.0)
        # long axis along the arch tangent, random twist about it so the facets do not repeat
        ball.rotation_euler = (rng.uniform(0, math.tau), math.radians(90 - theta), 0)
    for k in range(1, 16):
        K.ball("Lights", "LightWarm", 0.14, on_arch(ARCH_R, 11.25 * k, -0.5))


def crown():
    star("Star", "GoldAccent", 0.55, 0.24, 0.16, (0, -0.05, 11.35))
    K.box("Hook", "GoldAccent", (0.06, 0.06, 0.4), (0, 0, 10.3))
    K.cone("Bell", "GoldAccent", 0.4, 0.12, 0.6, (0, 0, 9.8))
    K.ball("Bell", "GoldAccent", 0.1, (0, 0, 9.45))
    K.ball("Bow", "RoofRed", 0.12, (0, -0.12, 10.15))
    K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (0.18, -0.12, 10.15), rot=(0, 90, 0))
    K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (-0.18, -0.12, 10.15), rot=(0, -90, 0))


def build():
    K.seed(47)
    rng = random.Random(47)
    for x in (-PILLAR_X, PILLAR_X):
        pillar(x)
    arch(rng)
    crown()
    for x in (-3.3, 3.3):
        K.fir(2.4, 0.7, (x, -0.6, 0), tiers=3)
    K.collider("Body", (9.6, 1.4, 11.2), (0, 0, 5.6))


K.run(build, tier="A")
