"""FrostSnowflakeArch (CM2-DECO4c step 1): ice-block arch on a snowy stone base with icicles under the
arch, a big snowflake with warm tip lights on top and two small frosted firs inside, facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Decor/FrostSnowflakeArch/build.py -- --out assets/art/source/Decor/FrostSnowflakeArch/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 2 x 6 (x, y, z).
Values: docs/plans/CM2-DECO4c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

FLAKE = Vector((0, 0, 4.2))


def flake_dir(angle):
    a = math.radians(angle)
    return Vector((math.sin(a), 0, math.cos(a)))


def base():
    K.box("Base", "StoneGray", (5.6, 1.2, 0.3), (0, 0, 0.15), bevel=0.05)
    K.snow_cap((5.4, 1.0, 0.1), (0, 0, 0.3))


def arch():
    for i in range(9):
        t = math.radians(10 + 20 * i)
        K.box("Arch", "GlassBlue", (0.5, 0.4, 0.92), (2.4 * math.cos(t), 0, 0.4 + 2.4 * math.sin(t)),
              rot=(0, -(10 + 20 * i), 0), bevel=0.03)
    for s in (-1, 1):
        K.box("Arch", "GlassBlue", (0.6, 0.44, 0.3), (s * 2.4, 0, 0.55))
    for j in range(7):
        t = math.radians(30 + 20 * j)
        K.cone("Arch", "GlassBlue", 0.08, 0, 0.35, (2.2 * math.cos(t), 0, 0.27 + 2.2 * math.sin(t)),
               rot=(180, 0, 0), verts=4)


def flake():
    K.cylinder("Flake", "SnowWhite", 0.3, 0.15, tuple(FLAKE), rot=(90, 0, 0), verts=6)
    for k in range(6):
        a = 60 * k
        d = flake_dir(a)
        K.box("Flake", "SnowWhite", (0.14, 0.12, 1.2), tuple(FLAKE + 0.6 * d), rot=(0, a, 0))
        for side in (-40, 40):
            e = flake_dir(a + side)
            K.box("Flake", "SnowWhite", (0.1, 0.1, 0.4), tuple(FLAKE + 0.85 * d + 0.15 * e), rot=(0, a + side, 0))
        K.ball("Lights", "LightWarm", 0.08, tuple(FLAKE + 1.22 * d))


def build():
    K.seed(61)
    base()
    arch()
    flake()
    for s in (-1, 1):
        K.fir(1.4, 0.35, (s * 1.4, -0.25, 0.4), tiers=2, needle_key="NeedleSilver")
    K.collider("Body", (5.6, 1.2, 5.5), (0, 0, 2.75))


K.run(build, tier="A")
