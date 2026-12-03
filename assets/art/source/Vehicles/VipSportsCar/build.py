"""VIP Sports Car (CM2-VIPCARART): low two-seat coupe, long wedge bonnet, fastback, gold trim,
gold roof rack for the roof tree. Values: docs/plans/CM2-VIPCARART.md (with Amendments 1 and 2).

blender -b --factory-startup --python assets/art/source/Vehicles/VipSportsCar/build.py -- --out assets/art/source/Vehicles/VipSportsCar/model.blend
"""

import math
import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Vehicles"]
import cm2_kit as K, vehicle_common as V  # noqa: E401, E402

HX = 2.3  # half body width
R = 0.6  # wheel radius
AXLES = (-2.75, 2.75)
ZC = V.wheel_z(R)
RA = 0.7  # arch radius
SILL, BELT = 0.4, 1.6
Y0, Y1 = -0.6, 3.0  # cabin at the belt line
ROOF = 2.65


def build():
    # -- lower body (Paint, built first): arches, long wedge bonnet dropping 0.2 to the nose
    profile = [(-4.3, SILL)]
    for axle in AXLES:
        for ang in V.arch_angles(ZC, RA, SILL):
            profile.append((axle + RA * math.cos(ang), ZC + RA * math.sin(ang)))
    profile += [(4.3, SILL), (4.3, BELT), (Y0, BELT), (-4.3, BELT - 0.2)]
    V.extrude_x("Paint", "CarPaint", profile, -HX, HX, bevel=0.15)

    # -- cabin (Paint): raked windscreen, fastback
    hb, ht, t0, t1 = 2.15, 1.7, 0.5, 2.0
    V.loft("Paint", "CarPaint", (hb, Y0, Y1, BELT), (ht, t0, t1, ROOF), bevel=0.12)
    front = ((-hb, Y0, BELT), (hb, Y0, BELT), (ht, t0, ROOF), (-ht, t0, ROOF))
    rear = ((-hb, Y1, BELT), (hb, Y1, BELT), (ht, t1, ROOF), (-ht, t1, ROOF))
    V.panel("Glass", "GlassBlue", front, 0.07, 0.93, 0.12, 0.88, (0, -1, 0.3))
    V.panel("Glass", "GlassBlue", rear, 0.1, 0.9, 0.18, 0.86, (0, 1, 0.3))
    for s in (-1, 1):
        side = ((s * hb, Y0, BELT), (s * hb, Y1, BELT), (s * ht, t1, ROOF), (s * ht, t0, ROOF))
        V.panel("Glass", "GlassBlue", side, 0.06, 0.94, 0.14, 0.86, (s, 0, 0))
    for s in (-1, 1):
        K.box("Paint", "CarPaint", (0.25, 0.18, 0.3), (s * 2.325, -0.2, 1.92))
        K.box("Mirrors", "MetalDark", (0.3, 0.1, 0.1), (s * 2.23, -0.2, 1.85))

    # -- gold trim: rocker strips between the arches, door seams, grille surround, twin exhausts, hubs
    for s in (-1, 1):
        K.box("Trim", "GoldAccent", (0.1, 3.80, 0.22), (s * 2.32, 0, 0.53))
        for y in (-0.5, 1.6):
            K.box("Trim", "GoldAccent", (0.04, 0.05, 0.8), (s * 2.33, y, 1.05))
    K.box("Trim", "GoldAccent", (2.0, 0.06, 0.5), (0, -4.33, 0.85))
    K.box("Grille", "MetalDark", (1.8, 0.08, 0.36), (0, -4.36, 0.85))
    for s in (-1, 1):
        K.cylinder("Trim", "GoldAccent", 0.14, 0.3, (s * 0.8, 4.38, 0.5), rot=(90, 0, 0), verts=8)
    for axle in AXLES:
        for s in (-1, 1):
            V.wheel(R, 0.7, (s * 2.05, axle, ZC), hub_key="GoldAccent")

    # -- lights, bumpers, rear wing
    for s in (-1, 1):
        K.box("Lights", "LightWarm", (0.9, 0.1, 0.22), (s * 1.55, -4.33, 0.95), rot=(-15, 0, 0))
    K.box("TailLights", "RoofRed", (3.6, 0.1, 0.2), (0, 4.33, 1.3))
    K.box("TailLights", "MetalDark", (3.8, 0.06, 0.34), (0, 4.33, 1.3))
    for y in (-4.3, 4.3):
        K.box("Bumpers", "MetalDark", (4.6, 0.3, 0.3), (0, y, 0.5), bevel=0.06)
    K.box("Wing", "CarPaint", (3.6, 0.5, 0.1), (0, 3.95, 2.0))
    for s in (-1, 1):
        K.box("Wing", "MetalDark", (0.12, 0.2, 0.4), (s * 1.2, 3.95, 1.75))

    # -- gold roof rack (top at z 3.0) for the roof tree
    for s in (-1, 1):
        K.box("Rack", "GoldAccent", (0.12, 1.6, 0.12), (s * 1.2, 1.25, 2.94))
        for e in (-1, 1):
            K.box("Rack", "GoldAccent", (0.18, 0.25, 0.3), (s * 1.2, 1.25 + e * 0.6, 2.8))
    for e in (-1, 1):
        K.box("Rack", "GoldAccent", (2.52, 0.12, 0.12), (0, 1.25 + e * 0.5, 2.94))

    # -- snow: roof under the rack, bonnet slab on the slope
    K.snow_cap((3.1, 1.25, 0.1), (0, 1.25, ROOF))
    slope = math.degrees(math.atan(0.2 / 3.7))
    K.box("Snow", "SnowWhite", (3.7, 2.9, 0.1), (0, -2.45, 1.54), rot=(slope, 0, 0), bevel=0.05)

    # -- pipeline objects
    K.collider("Body", (4.6, 8.8, 2.35), (0, 0, 1.475))
    K.attachment("CargoAnchor", (0, 1.25, 3.0))


K.seed(171)
K.run(build, tier="A")
