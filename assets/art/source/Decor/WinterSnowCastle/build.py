"""WinterSnowCastle (CM2-SEASON2-m2 model 2): snow castle - four round corner towers with ice roofs, snow
brims and red flags, curtain walls with merlons, a central keep with a round tower, ice roof and gold star,
a wooden gate in an ice arch with icicles, warm lit arched windows and a snowman by the gate. Static.

blender -b --factory-startup --python assets/art/source/Decor/WinterSnowCastle/build.py -- --out assets/art/source/Decor/WinterSnowCastle/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 8 x 8 x 10 (x, y, z).
Values: docs/plans/CM2-SEASON2-m2.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

TOWERS = ((-2.6, -2.6), (2.6, -2.6), (-2.6, 2.6), (2.6, 2.6))
SX, SY = -1.3, -3.5  # snowman


def star(part, key, r_out, r_in, depth, loc):
    """Flat five-point star in the XZ plane facing -Y: 10 rim points, centre vertex per face."""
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


def window(w, h, x, y, z):
    """Arched window: box (w, 0.12, h) centred at z plus a half-hidden 8-sided disc on its top edge."""
    K.box("Glow", "LightWarm", (w, 0.12, h), (x, y, z))
    K.cylinder("Glow", "LightWarm", w / 2, 0.12, (x, y, z + h / 2), rot=(90, 0, 0), verts=8)


def walls():
    K.box("Shade", "SnowShade", (7.6, 7.6, 0.4), (0, 0, 0.2), bevel=0.1)
    for y in (-2.6, 2.6):
        K.box("Wall", "SnowWhite", (5.2, 0.8, 3.0), (0, y, 1.88), bevel=0.08)
        for x in (-1, 0, 1):
            K.box("Shade", "SnowShade", (0.5, 0.8, 0.5), (x, y, 3.6), bevel=0.08)
    for x in (-2.6, 2.6):
        K.box("Wall", "SnowWhite", (0.8, 5.2, 3.0), (x, 0, 1.88), bevel=0.08)
        for y in (-1, 0, 1):
            K.box("Shade", "SnowShade", (0.8, 0.5, 0.5), (x, y, 3.6), bevel=0.08)


def towers():
    for tx, ty in TOWERS:
        K.cylinder("Wall", "SnowWhite", 1.1, 4.6, (tx, ty, 2.68), verts=10)
        K.cylinder("Shade", "SnowShade", 1.15, 0.25, (tx, ty, 4.83), verts=10)
        K.cone("Roof", "NeedleLushIce", 1.3, 0.05, 2.0, (tx, ty, 5.96), verts=10)
        K.cone("Wall", "SnowWhite", 1.35, 1.15, 0.3, (tx, ty, 5.16), verts=10)
        K.cylinder("Trim", "GoldAccent", 0.05, 0.9, (tx, ty, 7.3), verts=6)
        K.box("Flag", "RoofRed", (0.6, 0.04, 0.4), (tx + 0.33, ty, 7.45))


def keep():
    K.box("Wall", "SnowWhite", (3.2, 3.2, 5.6), (0, 0.5, 3.2), bevel=0.1)
    K.snow_cap((3.1, 3.1, 0.1), (0, 0.5, 6.0))
    for x, y in ((-1.35, -0.85), (1.35, -0.85), (-1.35, 1.85), (1.35, 1.85), (0, -0.85), (0, 1.85),
                 (-1.35, 0.5), (1.35, 0.5)):
        K.box("Shade", "SnowShade", (0.5, 0.5, 0.45), (x, y, 6.2), bevel=0.08)
    K.cylinder("Wall", "SnowWhite", 1.0, 1.6, (0, 0.5, 6.78), verts=10)
    K.cone("Roof", "NeedleLushIce", 1.25, 0.05, 1.5, (0, 0.5, 8.33), verts=10)
    K.cylinder("Trim", "GoldAccent", 0.05, 0.4, (0, 0.5, 9.2), verts=6)
    star("Star", "GoldAccent", 0.32, 0.14, 0.1, (0, 0.5, 9.55))


def windows():
    for x in (-0.8, 0.8):
        window(0.5, 0.8, x, -1.12, 4.6)
    window(0.35, 0.55, 0, -0.47, 6.75)
    for x in (-2.6, 2.6):
        window(0.35, 0.55, x, -3.66, 3.4)


def gate():
    K.box("Door", "WoodWarm", (1.3, 0.12, 1.8), (0, -3.08, 1.3))
    K.cylinder("Door", "WoodWarm", 0.65, 0.12, (0, -3.08, 2.2), rot=(90, 0, 0), verts=10)
    for x in (-0.8, 0.8):
        K.box("Ice", "GlassBlue", (0.3, 0.2, 1.9), (x, -3.05, 1.35))
    K.cylinder("Ice", "GlassBlue", 0.95, 0.16, (0, -3.02, 2.2), rot=(90, 0, 0), verts=10)
    for x in (-1.35, -1.15, 1.15, 1.35):
        K.cone("Ice", "GlassBlue", 0.08, 0, 0.35, (x, -3.02, 3.2), rot=(180, 0, 0), verts=4)


def snowman():
    K.ball("Wall", "SnowWhite", 0.45, (SX, SY, 0.8), detail=2)
    K.ball("Wall", "SnowWhite", 0.3, (SX, SY, 1.45), detail=2)
    for dx in (-0.1, 0.1):
        K.ball("Hat", "MetalDark", 0.05, (SX + dx, -3.77, 1.52), detail=1)
    K.cone("Flag", "RoofRed", 0.06, 0, 0.2, (SX, -3.87, 1.43), rot=(90, 0, 0), verts=6)
    K.cylinder("Hat", "MetalDark", 0.3, 0.06, (SX, SY, 1.72))
    K.cylinder("Hat", "MetalDark", 0.2, 0.35, (SX, SY, 1.92))


def build():
    K.seed(109)
    walls()
    towers()
    keep()
    windows()
    gate()
    snowman()
    K.collider("Body", (7.4, 7.4, 9.6), (0, 0, 4.8))


K.run(build, tier="A")
