"""Village Bus (CM2-BUSART): red-and-cream winter village bus, passenger door on the right.

blender -b --factory-startup --python assets/art/source/Vehicles/VillageBus/build.py -- --out assets/art/source/Vehicles/VillageBus/model.blend

Units are studs, Z up, front = -Y, origin = footprint centre on the wheel contact plane.
Values: docs/plans/CM2-BUSART.md. The CarPaint body is built first, so the MeshPart is Paint.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Vehicles"]
import cm2_kit as K, vehicle_common as V  # noqa: E401, E402

W = V.W  # 4.6
hx = 2.3
AXLES = (-4.4, 4.0)
R, RA, SILL = 1.0, 1.12, 0.6

# upper body loft: (half_x, y0, y1, z)
BOT = (2.3, -6.9, 6.9, 3.4)
TOP = (2.2, -6.7, 6.8, 7.6)


def u_of(y):
    """Side-quad u for a body y (plan step 3)."""
    return (y + 6.9) / 13.8


def build():
    zc = V.wheel_z(R)

    # 1. lower body (Paint, first): side profile with two wheel arches
    profile = [(-6.9, SILL)]
    for axle in AXLES:
        for ang in V.arch_angles(zc, RA, SILL):
            profile.append((axle + RA * math.cos(ang), zc + RA * math.sin(ang)))
    profile += [(6.9, SILL), (6.9, 3.4), (-6.9, 3.4)]
    V.extrude_x("Paint", "CarPaint", profile, -hx, hx, bevel=0.15)

    # 2. upper body (Paint) and cream band
    V.loft("Paint", "CarPaint", BOT, TOP, bevel=0.2)
    hb, y0, y1, zb = BOT
    ht, t0, t1, zt = TOP
    sides = {s: ((s * hb, y0, zb), (s * hb, y1, zb), (s * ht, t1, zt), (s * ht, t0, zt)) for s in (-1, 1)}
    front = ((-hb, y0, zb), (hb, y0, zb), (ht, t0, zt), (-ht, t0, zt))
    rear = ((-hb, y1, zb), (hb, y1, zb), (ht, t1, zt), (-ht, t1, zt))
    for s in (-1, 1):
        V.panel("Band", "FabricCream", sides[s], 0.02, 0.98, 0.0, 0.1, (s, 0, 0))
    V.panel("Band", "FabricCream", front, 0.02, 0.98, 0.0, 0.1, (0, -1, 0))
    V.panel("Band", "FabricCream", rear, 0.02, 0.98, 0.0, 0.1, (0, 1, 0))

    # 3. glass and door
    V.panel("Glass", "GlassBlue", front, 0.06, 0.94, 0.12, 0.9, (0, -1, 0.3))
    V.panel("Glass", "GlassBlue", rear, 0.12, 0.88, 0.25, 0.85, (0, 1, 0.3))
    # left side (Blender +x): 5 equal windows over u 0.04-0.96, 0.03 gaps
    gap = 0.03
    win = (0.92 - 4 * gap) / 5.0
    for k in range(5):
        u0 = 0.04 + k * (win + gap)
        V.panel("Glass", "GlassBlue", sides[1], u0, u0 + win, 0.18, 0.88, (1, 0, 0))
    # right side (Blender -x, passenger side): 4 windows behind the door, 1 ahead of it
    ya, yb, g = -1.2, 6.5, 0.15
    wy = (yb - ya - 3 * g) / 4.0
    for k in range(4):
        a = ya + k * (wy + g)
        V.panel("Glass", "GlassBlue", sides[-1], u_of(a), u_of(a + wy), 0.18, 0.88, (-1, 0, 0))
    V.panel("Glass", "GlassBlue", sides[-1], u_of(-6.6), u_of(-3.6), 0.18, 0.88, (-1, 0, 0))
    K.box("Door", "MetalDark", (0.1, 2.0, 6.25), (-2.31, -2.4, 3.775))
    for y in (-2.9, -1.9):
        K.box("Glass", "GlassBlue", (0.1, 0.9, 5.6), (-2.35, y, 3.8))
    K.box("Steps", "MetalDark", (0.4, 2.0, 0.15), (-2.15, -2.4, 0.55))

    # 4. running gear, front and rear
    for axle in AXLES:
        for s in (-1, 1):
            V.wheel(R, 0.7, (s * 2.0, axle, zc))
    for y in (-6.825, 6.825):
        K.box("Bumpers", "MetalDark", (4.6, 0.35, 0.5), (0, y, 0.85), bevel=0.08)
    K.box("Grille", "MetalDark", (2.6, 0.08, 0.9), (0, -6.95, 1.45))
    for z in (1.3, 1.6):  # slats at the grille thirds, 0.05 ahead of it (as V.car)
        K.box("Grille", "StoneGray", (2.4, 0.06, 0.06), (0, -7.0, z))
    for s in (-1, 1):
        K.box("Lights", "LightWarm", (0.8, 0.1, 0.45), (s * 1.55, -6.95, 1.5))
        K.box("TailLights", "RoofRed", (0.5, 0.1, 0.7), (s * 1.75, 6.95, 1.9))
        K.box("TailLights", "MetalDark", (0.66, 0.06, 0.86), (s * 1.75, 6.95, 1.9))
        K.box("Mirrors", "MetalDark", (0.12, 0.2, 0.7), (s * 2.33, -6.95, 5.6))
        # self-review fix (checklist 3): short bracket so the mirror does not float off the corner
        K.box("Mirrors", "MetalDark", (0.3, 0.3, 0.08), (s * 2.2, -6.85, 5.85))
    K.box("Lights", "LightWarm", (2.8, 0.1, 0.5), (0, -6.75, 7.25))  # blank lit destination sign
    K.cylinder("Wreath", "NeedleGreen", 0.55, 0.12, (0, -6.97, 2.55), rot=(90, 0, 0), verts=8)
    V.bow((0, -7.0, 2.2), scale=0.8)

    # 5. roof and pipeline objects
    K.snow_cap((4.2, 13.2, 0.18), (0, 0, 7.6))
    K.box("Roof", "StoneGray", (2.4, 3.0, 0.4), (0, 2.0, 7.98))
    K.snow_cap((2.2, 2.8, 0.1), (0, 2.0, 8.18))
    K.collider("Body", (4.6, 14.0, 7.2), (0, 0, 4.0))
    K.attachment("DoorRight", (-2.8, -2.4, 0))


K.seed(161)
K.run(build, tier="A")
