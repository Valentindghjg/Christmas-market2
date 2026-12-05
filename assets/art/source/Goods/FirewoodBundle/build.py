"""FirewoodBundle (CM2-SEASON2-b1a, Winter good 1): a stack of eleven logs in a wooden rack, two
straw rope ties, light log ends facing -Y, snow on the stack and the top rails. Static.

blender -b --factory-startup --python assets/art/source/Goods/FirewoodBundle/build.py -- --out assets/art/source/Goods/FirewoodBundle/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4.0 x 3.0 x 4.4 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1a.md (contract in
CM2-SEASON2-b1.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
Provenance: original, cm2 kit, 2026-12-05.
"""

import os
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

ROW_AC = (-1.14, -0.38, 0.38, 1.14)
ROW_B = (-0.76, 0.0, 0.76)
# plan r0.38 is the round log; with n7 the flat faces sat 0.04 inside it and left gaps to the base and
# between the rows, so 0.38 is the inscribed radius here (circumradius 0.38 / cos(180/7) = 0.42), ends 0.33
LOG_R = 0.42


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
    K.box("Rack", "WoodWarmShade", (3.9, 2.5, 0.3), (0, 0, 0.15), bevel=0.04)
    for x in (-1.8, 1.8):
        for y in (-1.05, 1.05):
            K.box("Rack", "WoodWarmShade", (0.3, 0.3, 3.5), (x, y, 2.05), bevel=0.03)
    for y in (-1.05, 1.05):
        K.box("Rack", "WoodWarmShade", (3.9, 0.3, 0.25), (0, y, 3.9), bevel=0.03)


def logs():
    rows = (("Logs", "BarkBrown", 0.68, ROW_AC), ("LogsB", "BarkBrownShade", 1.34, ROW_B), ("Logs", "BarkBrown", 2.0, ROW_AC))
    for part, key, z, xs in rows:
        for x in xs:
            K.cylinder(part, key, LOG_R, 2.2, (x, 0, z), rot=(90, 0, 0), verts=7)
            K.cylinder("LogEnds", "WoodWarm", 0.33, 0.06, (x, -1.11, z), rot=(90, 0, 0), verts=7)


def ropes():
    for y in (-0.55, 0.55):
        K.box("Rope", "LotStraw", (3.2, 0.14, 0.14), (0, y, 2.42))
        for x in (-1.6, 1.6):
            K.box("Rope", "LotStraw", (0.14, 0.14, 2.0), (x, y, 1.42))


def build():
    K.seed(90)
    rack()
    logs()
    ropes()
    K.snow_cap((3.0, 2.0, 0.12), (0, 0, 2.38))
    for y in (-1.05, 1.05):
        K.snow_cap((3.9, 0.3, 0.1), (0, y, 4.025))
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (4.0, 2.5, 4.0), (0, 0, 2.0))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0, 3.1, 2.24, 1.34)
        bow(0, -1.18, 1.34)


K.run(build, tier="A")
