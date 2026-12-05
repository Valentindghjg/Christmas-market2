"""FireworkBattery (CM2-SEASON2-b2b, Winter good 16, Grand Firework Battery): two stacked firework tube batteries
on a snowy wooden pallet, a big red one below and a blue one on top, with gold bands, gold-rimmed tube mouths on the
front ledge and the top, a fuse, and three static glowing stars on the fronts. Front -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/FireworkBattery/build.py -- --out assets/art/source/Goods/FireworkBattery/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.4 x 2.6 x 4.8 (x, y, z),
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


def pallet():
    for y in (-0.95, 0.0, 0.95):
        K.box("Pallet", "WoodWarm", (3.2, 0.3, 0.12), (0, y, 0.06))
        for x in (-1.4, 0.0, 1.4):
            K.box("Pallet", "WoodWarm", (0.36, 0.36, 0.3), (x, y, 0.27))
    for x in (-1.35, -0.81, -0.27, 0.27, 0.81, 1.35):
        K.box("Pallet", "WoodWarm", (0.5, 2.2, 0.1), (x, 0, 0.47))
    K.snow_cap((3.0, 0.4, 0.08), (0, -0.85, 0.52))


def batteries():
    K.box("Wrap", "RoofRed", (3.0, 2.0, 2.0), (0, 0, 1.52), bevel=0.06)
    K.box("WrapB", "WoolBlue", (2.0, 1.2, 1.6), (0, 0.3, 3.32), bevel=0.06)
    K.snow_cap((2.0, 0.24, 0.06), (0, 0.78, 4.12))
    for z in (0.8, 2.3):
        K.box("Trim", "GoldAccent", (3.04, 2.04, 0.14), (0, 0, z))
    K.box("Trim", "GoldAccent", (2.04, 1.24, 0.12), (0, 0.3, 3.7))
    # Amendment 1 (CM2-SEASON2-b2b): tube mouths are gold rims with dark holes so they read as firework tubes
    for x in (-1.2, -0.4, 0.4, 1.2):
        K.cylinder("Trim", "GoldAccent", 0.24, 0.2, (x, -0.6, 2.6), verts=8)
        K.cylinder("Tube", "MetalDark", 0.15, 0.04, (x, -0.6, 2.69), verts=8)
    for x in (-0.6, 0.0, 0.6):
        for y in (-0.05, 0.45):
            K.cylinder("Trim", "GoldAccent", 0.2, 0.2, (x, y, 4.2), verts=8)
            K.cylinder("Tube", "MetalDark", 0.12, 0.04, (x, y, 4.29), verts=8)
    K.box("Tube", "MetalDark", (0.06, 0.3, 0.06), (1.3, -1.13, 0.9))


def stars():
    for s in (-1, 1):
        asterisk((s * 0.8, -1.01, 1.35), 0.7, 0.05, 0.14)
    asterisk((0, -0.31, 3.32), 0.6, 0.05, 0.12)


def build():
    K.seed(105)
    pallet()
    batteries()
    stars()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (3.2, 2.2, 4.2), (0, 0, 2.1))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 3.0, 2.0, 1.95)
        bow(0, -1.06, 1.95)


K.run(build, tier="A")
