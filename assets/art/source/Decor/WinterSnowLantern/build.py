"""WinterSnowLantern (CM2-SEASON2-m1 model 1): Nordic snowball lantern - a cone of stacked snowballs
(rings of 8, 6 and 4 plus a top ball) glowing from a warm core inside, on a snowy base with two snow
drifts and a little fir behind it. Static.

blender -b --factory-startup --python assets/art/source/Decor/WinterSnowLantern/build.py -- --out assets/art/source/Decor/WinterSnowLantern/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 4 (x, y, z).
Values: docs/plans/CM2-SEASON2-m1.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

# (count, ball radius, ring radius, z, phase in degrees, ball detail)
RINGS = (
    (8, 0.48, 1.22, 0.62, 22.5, 2),
    (6, 0.44, 0.85, 1.30, 0.0, 1),
    (4, 0.40, 0.55, 1.94, 45.0, 1),
)


def base():
    K.cylinder("Base", "SnowShade", 1.9, 0.2, (0, 0, 0.1), verts=10, bevel=0.08)


def snowballs():
    for n, r, ring, z, phase, detail in RINGS:
        for i in range(n):
            a = math.radians(phase + 360.0 * i / n)
            K.ball("Balls", "SnowWhite", r, (ring * math.cos(a), ring * math.sin(a), z), detail=detail)
    K.ball("Balls", "SnowWhite", 0.40, (0, 0, 2.46), detail=2)


def glow():
    K.cone("Glow", "LightWarm", 0.9, 0.35, 1.9, (0, 0, 1.15), verts=8)


def drifts():
    K.ball("Balls", "SnowWhite", 0.35, (1.45, -1.25, 0.35), detail=1)
    K.ball("Balls", "SnowWhite", 0.25, (1.0, -1.55, 0.25), detail=1)


def build():
    K.seed(106)
    base()
    snowballs()
    glow()
    drifts()
    K.fir(1.6, 0.4, (-1.5, 1.45, 0), tiers=3)
    K.collider("Body", (3.4, 3.4, 2.9), (0, 0, 1.45))


K.run(build, tier="A")
