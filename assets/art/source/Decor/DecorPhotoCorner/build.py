"""DecorPhotoCorner (CM2-DECORECON-m3, model 3): a photo spot on a snowy wooden platform - a green
backdrop wall with a gold frame, a red crest arch with warm lights and stars, a red sleigh bench with
a cream cushion, two tall flanking firs, gifts and two lantern posts. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorPhotoCorner/build.py -- --out assets/art/source/Decor/DecorPhotoCorner/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 10 x 6 x 10 (x, y, z).
Values: docs/plans/CM2-DECORECON-m3.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

DIAMOND = (0, 0, 45)


def star(part, key, r_out, r_in, depth, loc):
    """Flat five-point star in the XZ plane facing -Y: 10 rim points, centre vertex per face (DECO2c)."""
    verts = []
    for y in (-depth / 2, depth / 2):
        for k in range(10):
            a = math.radians(90 + 36 * k)
            r = r_out if k % 2 == 0 else r_in
            verts.append((r * math.cos(a), y, r * math.sin(a)))
    verts += [(0, -depth / 2, 0), (0, depth / 2, 0)]
    front, back = 20, 21
    faces = []
    for k in range(10):
        n = (k + 1) % 10
        faces.append((front, k, n))
        faces.append((back, 10 + n, 10 + k))
        faces.append((k, 10 + k, 10 + n, n))
    obj = K._mesh_object("%s_%s" % (part, key), verts, faces)
    return K._finish_shape(obj, part, key, loc, (0, 0, 0), 0)


def platform():
    K.box("Deck", "WoodWarm", (9.6, 5.6, 0.3), (0, 0, 0.15), bevel=0.04)
    K.snow_cap((9.6, 0.6, 0.1), (0, -2.5, 0.3))


def backdrop():
    K.box("Wall", "RoofGreen", (8.4, 0.3, 6.0), (0, 2.4, 3.3), bevel=0.05)
    K.cylinder("Wall", "RoofGreen", 2.3, 0.3, (0, 2.4, 6.3), rot=(90, 0, 0), verts=16)
    K.box("Trim", "GoldAccent", (8.8, 0.4, 0.3), (0, 2.4, 6.45))
    for x in (-4.35, 4.35):
        K.box("Trim", "GoldAccent", (0.3, 0.4, 6.0), (x, 2.4, 3.3))
    for i in range(8):
        th = 11.25 + 22.5 * i
        t = math.radians(th)
        K.box("Crest", "RoofRed", (0.95, 0.4, 0.35), (2.4 * math.cos(t), 2.4, 6.3 + 2.4 * math.sin(t)),
              rot=(0, 90 - th, 0), bevel=0.04)
    for k in range(13):
        t = math.radians(15 * k)
        K.ball("Lights", "LightWarm", 0.13, (2.15 * math.cos(t), 2.2, 6.3 + 2.15 * math.sin(t)), detail=1)
    star("Star", "GoldAccent", 0.55, 0.24, 0.18, (0, 2.3, 9.3))
    # Amendment 3: (-3.2, 5.2) -> (-2.3, 5.5) and (3.3, 4.2) -> (2.2, 4.0), clear of the flanking firs
    for x, z in ((-2.3, 5.5), (-1.6, 4.4), (1.8, 5.4), (2.2, 4.0)):
        star("Star", "GoldAccent", 0.35, 0.15, 0.08, (x, 2.22, z))
    for x in (-3.6, 3.6):
        K.snow_cap((2.0, 0.5, 0.12), (x, 2.4, 6.6))


def sleigh():
    K.box("Sleigh", "RoofRed", (3.0, 1.4, 1.0), (0, 0.9, 0.95), bevel=0.08)
    K.box("Sleigh", "RoofRed", (3.0, 0.4, 1.6), (0, 1.5, 1.9), bevel=0.08)
    K.box("Cushion", "FabricCream", (2.8, 1.0, 0.2), (0, 0.8, 1.55), bevel=0.05)
    for x in (-1.2, 1.2):
        K.box("Trim", "GoldAccent", (0.15, 3.0, 0.15), (x, 0.6, 0.38))
        K.cylinder("Trim", "GoldAccent", 0.35, 0.15, (x, -0.9, 0.7), rot=(0, 90, 0), verts=8)
    K.snow_cap((3.0, 0.4, 0.1), (0, 1.5, 2.7))


def gifts():
    for part, key, size, loc in (("Sleigh", "RoofRed", (0.8, 0.8, 0.7), (-2.4, -1.8, 0.65)),
                                 ("Wall", "RoofGreen", (0.7, 0.7, 0.9), (-1.7, -2.0, 0.75))):
        K.box(part, key, size, loc, bevel=0.03)
        K.box("Trim", "GoldAccent", (size[0] + 0.02, 0.14, size[2] + 0.02), loc)
        K.box("Trim", "GoldAccent", (0.14, size[1] + 0.02, size[2] + 0.02), loc)
    K.box("Cushion", "FabricCream", (0.6, 0.6, 0.5), (2.2, -1.9, 0.55), bevel=0.03)


def lantern_posts():
    for x in (-4.5, 4.5):
        K.cylinder("Post", "MetalDark", 0.12, 3.2, (x, -2.4, 1.9))
        K.box("Post", "MetalDark", (0.5, 0.5, 0.08), (x, -2.4, 3.54))
        K.box("Lights", "LightWarm", (0.4, 0.4, 0.55), (x, -2.4, 3.855))
        K.cone("Post", "MetalDark", 0.35, 0.05, 0.3, (x, -2.4, 4.28), rot=DIAMOND, verts=4)


def build():
    K.seed(78)
    platform()
    backdrop()
    for x in (-3.4, 3.4):
        K.fir(6.5, 1.4, (x, 0.8, 0.3), tiers=4)
    sleigh()
    gifts()
    lantern_posts()
    K.collider("Body", (9.6, 5.6, 9.6), (0, 0, 4.8))


K.run(build, tier="A")
