"""CandleLanternPost (CM2-DECO4b step 2): dark iron post on a snowy stone base with gold rings, a glowing
four-post lantern on top (pyramid roof, gold finial), a red bow with holly on the post and a small
glowing foot lantern in the snow. Static.

blender -b --factory-startup --python assets/art/source/Decor/CandleLanternPost/build.py -- --out assets/art/source/Decor/CandleLanternPost/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2 x 2 x 8 (x, y, z).
Values: docs/plans/CM2-DECO4b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

FOOT = (0.78, -0.78)


def post():
    K.snow_cap((1.9, 1.9, 0.08), (0, 0, 0))
    K.box("Base", "StoneGray", (1.2, 1.2, 0.4), (0, 0, 0.2), bevel=0.05)
    K.snow_cap((1.1, 1.1, 0.1), (0, 0, 0.4))
    K.cylinder("Post", "MetalDark", 0.14, 5.6, (0, 0, 3.2))
    for z in (0.575, 5.9):
        K.cylinder("Trim", "GoldAccent", 0.22, 0.15, (0, 0, z))


def lantern():
    K.box("Post", "MetalDark", (0.9, 0.9, 0.12), (0, 0, 6.06))
    for x in (-0.38, 0.38):
        for y in (-0.38, 0.38):
            K.box("Post", "MetalDark", (0.08, 0.08, 1.0), (x, y, 6.62))
    K.box("Post", "MetalDark", (0.74, 0.74, 0.06), (0, 0, 6.57))
    K.cone("Post", "MetalDark", 0.65, 0.1, 0.5, (0, 0, 7.37), rot=(0, 0, 45), verts=4)
    K.box("Glow", "LightWarm", (0.7, 0.7, 0.9), (0, 0, 6.57))
    K.ball("Trim", "GoldAccent", 0.12, (0, 0, 7.72))


def bow():
    K.ball("Bow", "RoofRed", 0.12, (0, -0.2, 4.6))
    for s in (-1, 1):
        # narrow end (r 0.05) at the knot
        K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (s * 0.18, -0.2, 4.6), rot=(0, s * 90, 0))
        K.box("Holly", "RoofGreen", (0.3, 0.06, 0.14), (s * 0.2, -0.18, 4.82), rot=(0, s * 30, 0))


def foot_lantern():
    x, y = FOOT
    K.box("Post", "MetalDark", (0.3, 0.3, 0.06), (x, y, 0.11))
    K.cone("Post", "MetalDark", 0.22, 0.03, 0.16, (x, y, 0.52), rot=(0, 0, 45), verts=4)
    K.box("Glow", "LightWarm", (0.22, 0.22, 0.3), (x, y, 0.29))


def build():
    K.seed(57)
    post()
    lantern()
    bow()
    foot_lantern()
    K.collider("Body", (1.2, 1.2, 7.8), (0, 0, 3.9))


K.run(build, tier="A")
