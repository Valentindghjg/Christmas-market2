"""SparklerBox (CM2-SEASON2-b2b, Winter good 13): an open red sparkler box with gold diamonds and a gold-striped
lid propped up behind it, standing on a wooden crate on a snowy base; three fanned bundles of grey sparklers tied
with gold, each centre tip lit by a small static glow star. Box front -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/SparklerBox/build.py -- --out assets/art/source/Goods/SparklerBox/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.0 x 2.2 x 5.0 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b2b.md (contract in
CM2-SEASON2-b1.md via CM2-SEASON2-b2.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon,
one static Neon MeshPart Glow (key LightWarm; no light objects, particles or scripts).
Provenance: original, cm2 kit, 2026-12-05.
"""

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


BUNDLES = ((-0.55, 0.1, 2.3), (0.0, -0.1, 2.6), (0.55, 0.1, 2.3))  # (bx, by, sparkler length) A, B, C


def base():
    K.box("Base", "WoodWarmShade", (2.8, 2.0, 0.3), (0, 0, 0.15), bevel=0.04)
    for z in (0.8, 1.5):
        K.box("Base", "WoodWarmShade", (2.3, 0.08, 0.18), (0, -0.77, z))
    K.snow_cap((2.6, 1.8, 0.1), (0, 0, 0.3))
    K.box("Crate", "WoodWarm", (2.2, 1.5, 1.5), (0, 0, 1.15), bevel=0.04)


def sparkler_box():
    K.box("Box", "RoofRed", (2.0, 1.2, 0.1), (0, 0, 1.95))
    for s in (-1, 1):
        K.box("Box", "RoofRed", (2.0, 0.1, 0.9), (0, s * 0.55, 2.35))
        K.box("Box", "RoofRed", (0.1, 1.0, 0.9), (s * 0.95, 0, 2.35))
    K.box("Box", "RoofRed", (2.0, 0.1, 1.1), (0, 0.74, 3.33), rot=(-15, 0, 0))
    for x in (-0.6, 0.0, 0.6):
        K.box("Trim", "GoldAccent", (0.2, 0.04, 0.2), (x, -0.61, 2.1), rot=(0, 45, 0))
    K.box("Trim", "GoldAccent", (2.04, 0.12, 0.16), (0, 0.69, 3.34), rot=(-15, 0, 0))


def sparklers():
    for bx, by, length in BUNDLES:
        K.box("Trim", "GoldAccent", (0.26, 0.26, 0.1), (bx, by, 2.5))
        for ox, oy in ((0, 0), (0.08, 0), (-0.08, 0), (0, 0.08), (0, -0.08)):
            K.box("Spark", "StoneGray", (0.07, 0.07, length), (bx + ox, by + oy, 2.0 + length / 2),
                  rot=(-60 * oy, 60 * ox, 0))
        tip = (bx, by, 2.0 + length)
        K.ball("Glow", "LightWarm", 0.12, tip, detail=1)
        asterisk(tip, 0.4, 0.03, 0.03)


def build():
    K.seed(102)
    base()
    sparkler_box()
    sparklers()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.8, 2.0, 4.6), (0, 0, 2.3))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 2.0, 1.2, 2.45)
        bow(0, -0.66, 2.45)


K.run(build, tier="A")
