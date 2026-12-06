"""Snowshoes (CM2-SEASON2-b1b, Winter good 8): two crossed wooden snowshoes (oval bent-wood frames with
cream lacing and a brown binding) standing in the snow of a small plinth and leaning on a capped post,
the bindings facing -Y. Static.

blender -b --factory-startup --python assets/art/source/Goods/Snowshoes/build.py -- --out assets/art/source/Goods/Snowshoes/model.blend
(CM2_NO_WRAP=1 skips the WrapOverlay ribbon, previews only.)

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2.6 x 2.0 x 5.2 (x, y, z),
every vertex within 2.6 studs of the origin. Values: docs/plans/CM2-SEASON2-b1b.md (contract in
CM2-SEASON2-b1.md). Attachment TreeBase, one collider Body, WrapOverlay key WrapRibbon.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import os
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

A, B, CZ = 0.65, 1.7, 2.0
SEGMENTS = 12


def band(cx, cy, w, d, z):  # ribbon ring, 0.35 high, 0.06 thick, outside a w x d rectangle
    for s in (-1, 1):
        K.box("WrapOverlay", "WrapRibbon", (w + 0.12, 0.06, 0.35), (cx, cy + s * (d / 2 + 0.03), z))
        K.box("WrapOverlay", "WrapRibbon", (0.06, d, 0.35), (cx + s * (w / 2 + 0.03), cy, z))


def bow(cx, y, z):  # y = front face of the band
    K.ball("WrapOverlay", "WrapRibbon", 0.16, (cx, y - 0.08, z), detail=2)
    for s in (-1, 1):
        K.cone("WrapOverlay", "WrapRibbon", 0.05, 0.24, 0.4, (cx + s * 0.22, y - 0.08, z), rot=(0, s * 90, 0), verts=6)
        K.box("WrapOverlay", "WrapRibbon", (0.1, 0.04, 0.5), (cx + s * 0.1, y - 0.04, z - 0.35), rot=(0, s * 15, 0))


def stand():
    K.box("Base", "WoodWarmShade", (2.4, 1.6, 0.3), (0, 0, 0.15), bevel=0.04)
    K.snow_cap((2.2, 1.4, 0.1), (0, 0, 0.3))
    K.box("Base", "WoodWarmShade", (0.3, 0.3, 4.4), (0, 0.5, 2.5), bevel=0.03)
    # plan (0.45, 0.45, 0.15)@z 4.78 floated 0.005 above the post top (4.70); 0.16 high at z 4.775 sits on it,
    # top unchanged at 4.855 under the snow cap
    K.box("Base", "WoodWarmShade", (0.45, 0.45, 0.16), (0, 0.5, 4.775))
    K.snow_cap((0.45, 0.45, 0.08), (0, 0.5, 4.855))


def shoe(y, tau_deg):
    tau = math.radians(tau_deg)

    def r(u, w):  # (x, z) of the shoe point (u across, w along) about the centre (0, CZ)
        return (u * math.cos(tau) + w * math.sin(tau), CZ - u * math.sin(tau) + w * math.cos(tau))

    pts = [r(A * math.cos(2 * math.pi * i / SEGMENTS), B * math.sin(2 * math.pi * i / SEGMENTS)) for i in range(SEGMENTS)]
    for i in range(SEGMENTS):
        (x0, z0), (x1, z1) = pts[i], pts[(i + 1) % SEGMENTS]
        dx, dz = x1 - x0, z1 - z0
        K.box(
            "Frame",
            "WoodWarm",
            (0.12, 0.1, math.hypot(dx, dz) + 0.06),
            ((x0 + x1) / 2, y, (z0 + z1) / 2),
            rot=(0, math.degrees(math.atan2(dx, dz)), 0),
        )
    for w in (-1.0, -0.4, 0.4, 1.0):
        x, z = r(0, w)
        K.box("Lacing", "FabricCream", (2 * A * math.sqrt(1 - (w / B) ** 2), 0.06, 0.1), (x, y, z), rot=(0, tau_deg, 0))
    K.box("Lacing", "FabricCream", (0.1, 0.06, 3.2), (0, y, CZ), rot=(0, tau_deg, 0))
    x, z = r(0, 0.2)
    K.box("Binding", "BarkBrown", (0.5, 0.14, 0.4), (x, y - 0.07, z), rot=(0, tau_deg, 0), bevel=0.04)


def build():
    K.seed(97)
    stand()
    # plan y 0.28 / 0.17 left 0.02 between the back shoe and the post (front face y 0.35) and 0.01 between the
    # shoes; 0.30 / 0.20 makes the back shoe lean on the post and the front shoe on the back one
    shoe(0.30, 20)
    shoe(0.20, -20)
    K.attachment("TreeBase", (0, 0, 0))
    K.collider("Body", (2.4, 1.6, 4.9), (0, 0, 2.45))
    if os.environ.get("CM2_NO_WRAP") != "1":
        band(0, 0.5, 0.3, 0.3, 4.2)
        bow(0, 0.29, 4.2)


K.run(build, tier="A")
