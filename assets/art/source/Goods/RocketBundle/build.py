"""RocketBundle (CM2-SEASON2-b2b, Winter good 14): a hooped steel bucket heaped with snow on a round snowy
wooden base, six red and blue rockets with gold noses on sticks fanned out of it, and a tall stick in the middle
carrying a static glowing star sign. Front -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/RocketBundle/build.py -- --out assets/art/source/Goods/RocketBundle/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2.8 x 2.8 x 5.8 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b2b.md (contract in
CM2-SEASON2-b1.md via CM2-SEASON2-b2.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon,
one static Neon MeshPart Glow (key LightWarm; no light objects, particles or scripts).
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import os
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def band(cx, cy, w, d, z):  # ribbon ring, 0.35 high, 0.06 thick, outside a w x d rectangle
    for s in (-1, 1):
        K.box("WrapOverlay", "WrapRibbon", (w + 0.12, 0.06, 0.35), (cx, cy + s * (d / 2 + 0.03), z))
        K.box("WrapOverlay", "WrapRibbon", (0.06, d, 0.35), (cx + s * (w / 2 + 0.03), cy, z))


def bow(cx, y, z):  # y = front face of the band
    K.ball("WrapOverlay", "WrapRibbon", 0.16, (cx, y - 0.08, z), detail=2)
    for s in (-1, 1):
        K.cone("WrapOverlay", "WrapRibbon", 0.05, 0.24, 0.4, (cx + s * 0.22, y - 0.08, z), rot=(0, s * 90, 0), verts=6)
        K.box("WrapOverlay", "WrapRibbon", (0.1, 0.04, 0.5), (cx + s * 0.1, y - 0.04, z - 0.35), rot=(0, s * 15, 0))


def asterisk(c, length, d, h):  # 6-ray Glow star facing -Y: three boxes turned 0, 60, -60 deg about Y
    for ry in (0, 60, -60):
        K.box("Glow", "LightWarm", (length, d, h), c, rot=(0, ry, 0))


def bucket():
    K.cylinder("Base", "WoodWarmShade", 1.3, 0.3, (0, 0, 0.15), verts=8, bevel=0.04)
    K.cylinder("Snow", "SnowWhite", 1.15, 0.08, (0, 0, 0.34), verts=8)
    K.cone("Bucket", "StoneGray", 0.75, 0.92, 1.3, (0, 0, 1.03), verts=10)
    K.cylinder("Bucket", "StoneGray", 0.82, 0.08, (0, 0, 0.7), verts=10)
    K.cylinder("Bucket", "StoneGray", 0.89, 0.08, (0, 0, 1.25), verts=10)
    K.cylinder("Bucket", "StoneGray", 0.97, 0.1, (0, 0, 1.6), verts=10)
    K.cone("Fill", "SnowWhite", 0.9, 0.6, 0.25, (0, 0, 1.8), verts=10)


def rockets():
    for k in range(6):
        a = math.radians(30 + 60 * k)
        ca, sa = math.cos(a), math.sin(a)
        p0 = (0.5 * ca, 0.5 * sa, 1.9)
        u = (0.139 * ca, 0.139 * sa, 0.990)
        rot = (-8 * sa, 8 * ca, 0)

        def at(t):
            return (p0[0] + t * u[0], p0[1] + t * u[1], p0[2] + t * u[2])

        if k % 2 == 0:
            stick, s_at, b_at, n_at, part, key = 1.7, 0.75, 2.1, 2.8, "Rocket", "RoofRed"
        else:
            stick, s_at, b_at, n_at, part, key = 1.3, 0.55, 1.7, 2.4, "RocketB", "WoolBlue"
        K.box("Stick", "WoodWarmShade", (0.06, 0.06, stick), at(s_at), rot=rot)
        K.cylinder(part, key, 0.17, 1.0, at(b_at), rot=rot, verts=8)
        K.cone("Nose", "GoldAccent", 0.17, 0.0, 0.4, at(n_at), rot=rot, verts=8)


def sign():
    # plan (0.08, 0.08, 3.25) at z 3.475 ended at z 5.1, under the star: only its corners met the lower rays and a
    # 0.06 notch stayed open below the ball (bottom z 5.18); 3.35 at z 3.525 runs the stick 0.02 into the ball
    K.box("Stick", "WoodWarmShade", (0.08, 0.08, 3.35), (0, 0, 3.525))
    K.ball("Glow", "LightWarm", 0.12, (0, 0, 5.3), detail=1)
    asterisk((0, 0, 5.3), 0.7, 0.1, 0.14)


def build():
    K.seed(103)
    bucket()
    rockets()
    sign()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.4, 2.4, 5.2), (0, 0, 2.6))
    if os.environ.get("CM2_NO_WRAP") != "1":
        # plan band(0, 0, 0.1, 0.1) left 0.01 slits around the 0.08 sign stick; 0.06 x 0.06 embeds the ring 0.01,
        # bow moved onto the new front face y -0.09
        band(0, 0, 0.06, 0.06, 4.6)
        bow(0, -0.09, 4.6)


K.run(build, tier="A")
