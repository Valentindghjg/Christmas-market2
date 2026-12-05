"""FireworkFountain (CM2-SEASON2-b2b, Winter good 15): a slatted wooden crate with corner posts on a snowy base,
one tall red fountain cone and two violet ones with gold rims and caps, short fuses, and a static fan-shaped
glowing spark spray on the centre fuse. Front -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/FireworkFountain/build.py -- --out assets/art/source/Goods/FireworkFountain/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.4 x 2.4 x 5.2 (x, y, z),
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


def crate():
    K.box("Base", "WoodWarmShade", (3.2, 2.2, 0.3), (0, 0, 0.15), bevel=0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            K.box("Base", "WoodWarmShade", (0.2, 0.2, 1.5), (sx * 1.4, sy * 0.75, 1.15), bevel=0.03)
    for z in (0.75, 1.45):
        K.box("Base", "WoodWarmShade", (2.8, 0.06, 0.16), (0, -0.81, z))
    K.snow_cap((3.0, 2.0, 0.1), (0, 0, 0.3))
    K.snow_cap((2.4, 0.4, 0.08), (0, 0.55, 1.8))
    K.box("Crate", "WoodWarm", (2.9, 1.6, 1.4), (0, 0, 1.1), bevel=0.04)


def cones():
    K.cone("Cone", "RoofRed", 0.55, 0.18, 1.8, (0, -0.1, 2.7), verts=8)
    K.cylinder("Rim", "GoldAccent", 0.6, 0.12, (0, -0.1, 1.86), verts=8)
    K.cylinder("Rim", "GoldAccent", 0.22, 0.1, (0, -0.1, 3.65), verts=8)
    K.cone("Rim", "GoldAccent", 0.45, 0.42, 0.14, (0, -0.1, 2.4), verts=8)
    K.box("Fuse", "WoodWarmShade", (0.05, 0.05, 0.3), (0, -0.1, 3.85))
    for s in (-1, 1):
        K.cone("ConeB", "ConeViolet", 0.38, 0.12, 1.3, (s * 1.0, 0.1, 2.45), verts=8)
        K.cylinder("Rim", "GoldAccent", 0.42, 0.1, (s * 1.0, 0.1, 1.85), verts=8)
        K.cylinder("Rim", "GoldAccent", 0.15, 0.08, (s * 1.0, 0.1, 3.14), verts=8)
        K.box("Fuse", "WoodWarmShade", (0.05, 0.05, 0.25), (s * 1.0, 0.1, 3.3))


def spray():
    tx, ty, tz = 0.0, -0.1, 4.0
    K.ball("Glow", "LightWarm", 0.1, (tx, ty, tz), detail=1)
    for phi in (-40, -20, 0, 20, 40):
        p = math.radians(phi)
        K.box("Glow", "LightWarm", (0.05, 0.05, 1.0), (tx + 0.5 * math.sin(p), ty, tz + 0.5 * math.cos(p)), rot=(0, phi, 0))


def build():
    K.seed(104)
    crate()
    cones()
    spray()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (3.0, 2.0, 4.0), (0, 0, 2.0))
    if os.environ.get("CM2_NO_WRAP") != "1":
        # plan band(0, 0, 3.0, 1.7) with bow(0, -0.91) put the bow tip at y -1.23, outside the 2.4 envelope (y +-1.2);
        # depth 1.64 sinks the front and back straps 0.03 into the corner posts (0.02 in front of the crate between
        # them, plan 0.05), bow on the new front face y -0.88 reaches y -1.20
        band(0, 0, 3.0, 1.64, 1.1)
        bow(0, -0.88, 1.1)


K.run(build, tier="A")
