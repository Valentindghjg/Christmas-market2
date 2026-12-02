"""MarketGiftPile (CM2-DECO2a step 1): a pile of five wrapped presents with ribbons and bows,
one stacked on the big red box, plus a round hatbox; a little snow on the low gift and the hatbox.

blender -b --factory-startup --python assets/art/source/Decor/MarketGiftPile/build.py -- --out assets/art/source/Decor/MarketGiftPile/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 3 (x, y, z).
Values: docs/plans/CM2-DECO2a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

PROUD = 0.02
BAND = 0.2

# centre x, y, base z, (sx, sy, h), yaw, key, ribbon key, bow
PRESENTS = (
    (-0.75, 0.45, 0.0, (1.8, 1.6, 1.3), 6, "RoofRed", "GoldAccent", False),
    (1.1, 0.55, 0.0, (1.4, 1.4, 1.0), -12, "RoofGreen", "FabricCream", True),
    (0.55, -1.0, 0.0, (1.1, 1.1, 0.8), 20, "FabricCream", "RoofRed", True),
    (-1.15, -1.05, 0.0, (1.0, 0.9, 0.65), -25, "RoofGreen", "GoldAccent", False),
    (-0.7, 0.35, 1.3, (1.2, 1.1, 0.9), -10, "FabricCream", "RoofGreen", True),
)


def present(key, rkey, size, base, yaw, bow):
    """size = (sx, sy, h); base = (x, y, z) of the footprint centre; yaw in degrees."""
    sx, sy, h = size
    x, y, z = base
    rot = (0, 0, yaw)
    body_h, lid_h = 0.82 * h, 0.18 * h
    K.box("Box", key, (sx, sy, body_h), (x, y, z + body_h / 2), rot=rot, bevel=0.03)
    K.box("Lid", key + "Shade", (sx + 0.1, sy + 0.1, lid_h), (x, y, z + body_h + lid_h / 2), rot=rot)
    # two crossing bands, 0.02 proud of the body sides, the lid sides and the lid top
    for along_x in (True, False):
        body = (sx + 2 * PROUD, BAND, body_h) if along_x else (BAND, sy + 2 * PROUD, body_h)
        lid_x, lid_y = sx + 0.1 + 2 * PROUD, sy + 0.1 + 2 * PROUD
        lid = (lid_x, BAND, lid_h + PROUD) if along_x else (BAND, lid_y, lid_h + PROUD)
        K.box("Ribbon", rkey, body, (x, y, z + body_h / 2), rot=rot)
        K.box("Ribbon", rkey, lid, (x, y, z + body_h + (lid_h + PROUD) / 2), rot=rot)
    if bow:
        top = z + h
        yaw_r = math.radians(yaw)
        for tilt in (55, -55):
            t = math.radians(tilt)
            # loop leans 55 degrees out from the lid-top centre: the narrow end sits at the knot,
            # the wide end opens outward (cone turned by 180 so its narrow top points inward)
            dx, dz = math.sin(t) * 0.2, math.cos(t) * 0.2
            loc = (x + dx * math.cos(yaw_r), y + dx * math.sin(yaw_r), top + dz)
            K.cone("Bow", rkey, 0.2, 0.05, 0.4, loc, rot=(0, tilt + 180, yaw))
        K.ball("Bow", rkey, 0.1, (x, y, top + 0.05), detail=0)


def build():
    K.seed(41)
    for x, y, z, size, yaw, key, rkey, bow in PRESENTS:
        present(key, rkey, size, (x, y, z), yaw, bow)
    # hatbox
    K.cylinder("Box", "RoofRed", 0.38, 0.55, (-1.5, 1.55, 0.275), verts=8)
    K.cylinder("Lid", "RoofRedShade", 0.42, 0.12, (-1.5, 1.55, 0.61), verts=8)
    K.cylinder("Ribbon", "GoldAccent", 0.4, 0.1, (-1.5, 1.55, 0.28), verts=8)
    # snow on the low gift (#4) and the hatbox
    K.box("Snow", "SnowWhite", (0.8, 0.7, 0.08), (-1.15, -1.05, 0.65 + 0.04), rot=(0, 0, -25), bevel=0.03)
    K.cylinder("Snow", "SnowWhite", 0.34, 0.06, (-1.5, 1.55, 0.67 + 0.03), verts=8)
    K.collider("Body", (3.6, 3.4, 2.2), (0, 0, 1.1))


K.run(build, tier="A")
