"""SnowBoots (CM2-SEASON2-b1b, Winter good 6): a two-shelf wooden shoe rack with a snowy top and two
pairs of fur-cuffed boots (brown on the plinth, blue on the shelf), dark soles, toes facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/SnowBoots/build.py -- --out assets/art/source/Goods/SnowBoots/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3.6 x 2.8 x 4.6 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1b.md (contract in
CM2-SEASON2-b1.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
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


def rack():
    K.box("Rack", "WoodWarmShade", (3.5, 2.2, 0.2), (0, 0, 0.1), bevel=0.04)
    for s in (-1, 1):
        K.box("Rack", "WoodWarmShade", (0.2, 2.0, 3.8), (s * 1.6, 0, 2.1), bevel=0.03)
    K.box("Shelf", "WoodWarm", (3.5, 2.1, 0.16), (0, 0, 4.08), bevel=0.03)
    K.box("Shelf", "WoodWarm", (3.0, 1.9, 0.16), (0, 0, 2.1))
    K.snow_cap((3.3, 1.9, 0.12), (0, 0, 4.16))


def boot(part, key, x, dy, s):
    """One boot standing on height s, toe -Y; dy shifts every part of the boot along y."""
    K.box("Sole", "MetalDark", (0.6, 1.2, 0.14), (x, -0.1 + dy, s + 0.07), bevel=0.03)
    K.box(part, key, (0.56, 1.1, 0.5), (x, -0.12 + dy, s + 0.39), bevel=0.1)
    K.cylinder(part, key, 0.3, 0.95, (x, 0.22 + dy, s + 0.955), verts=8)
    K.cylinder("Fur", "FabricCream", 0.36, 0.22, (x, 0.22 + dy, s + 1.43), verts=8)


def boots():
    for part, key, s in (("Boot", "BarkBrown", 0.2), ("BootB", "WoolBlue", 2.18)):
        boot(part, key, -0.45, 0.0, s)
        boot(part, key, 0.45, 0.08, s)


def build():
    K.seed(95)
    rack()
    boots()
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (3.5, 2.2, 4.2), (0, 0, 2.1))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 3.4, 2.0, 2.9)
        bow(0, -1.06, 2.9)


K.run(build, tier="A")
