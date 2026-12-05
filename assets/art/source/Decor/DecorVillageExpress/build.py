"""DecorVillageExpress (CM2-DECORECON-m1, model 3): green steam loco to -Y with a wreath on the
smokebox, a tender with snowy logs and a red coach with lit windows and string lights, on a
short snowy track. Static premium decor.

blender -b --factory-startup --python assets/art/source/Decor/DecorVillageExpress/build.py -- --out assets/art/source/Decor/DecorVillageExpress/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 18 x 8 (x, y, z).
Values: docs/plans/CM2-DECORECON-m1.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

ALONG_Y = (90, 0, 0)


def wheel(radius, width, loc, key="MetalDark", hub_key="GoldAccent"):
    """K.wheel (axis X) without its hidden inner side: no hub and no rim bevel on the face that looks
    under the body to the opposite wheel (CM2-DECORECON-m step 4, hidden-face bevels first)."""
    out = 1 if loc[0] >= 0 else -1
    obj = K.cylinder("Wheels", key, radius, width, loc, rot=(0, 90, 0), verts=10)
    mesh = obj.data
    weights = mesh.attributes.get("bevel_weight_edge") or mesh.attributes.new("bevel_weight_edge", "FLOAT", "EDGE")
    for edge in mesh.edges:
        zs = [mesh.vertices[i].co.z * out for i in edge.vertices]  # local +Z points to world +X after r(0,90,0)
        weights.data[edge.index].value = 0.0 if max(zs) < 0 else 1.0
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = 0.03
    mod.segments = 1
    mod.limit_method = "WEIGHT"
    K.cylinder("Wheels", hub_key, radius * 0.45, 0.05, (loc[0] + out * (width / 2.0 + 0.02), loc[1], loc[2]),
               rot=(0, 90, 0), verts=8)


def wheels(radius, ys):
    for y in ys:
        for x in (-1.9, 1.9):
            # plan z = 0.7 + r: the 10-sided wheel's lowest flat (0.951 r) floated over the rails: rest on them
            wheel(radius, 0.35, (x, y, 0.69 + radius * math.cos(math.radians(18))), key="MetalDark", hub_key="GoldAccent")


def wreath(centre, ring_r, ball_r, knot_loc, knot_r):
    """Ring of needle balls in the XZ plane plus a red bow (knot and two cones, narrow end inward)."""
    cx, cy, cz = centre
    for k in range(8):
        a = math.radians(45 * k)
        K.ball("Garland", "NeedleGreen", ball_r, (cx + ring_r * math.cos(a), cy, cz + ring_r * math.sin(a)))
    kx, ky, kz = knot_loc
    K.ball("Paint", "CarPaint", knot_r, knot_loc)
    for s in (-1, 1):
        K.cone("Paint", "CarPaint", 0.05, 0.18, 0.3, (kx + s * 0.18, ky, kz), rot=(0, s * 90, 0))


def track():
    K.box("Ballast", "StoneGray", (5.0, 17.6, 0.3), (0, 0, 0.15), bevel=0.04)
    for k in range(22):
        K.box("Ties", "WoodWarmShade", (4.8, 0.45, 0.2), (0, -8.4 + 0.8 * k, 0.4))
    for s in (-1, 1):
        K.box("Frame", "MetalDark", (0.18, 17.6, 0.2), (s * 1.9, 0, 0.6))
        # plan x 2.65 overhung the ballast edge (2.5) by 0.45 in the air: x 2.4, the tie ends stand in the snow
        K.snow_cap((0.6, 17.4, 0.12), (s * 2.4, 0, 0.3))


def boiler_snow(y, length, boiler_r, axis_z):
    """Snow saddle on the boiler ridge: two slabs on the two top facets of the 10-sided boiler.
    (Plan: one flat slab 1.4 wide on the ridge vertex, which floated up to 0.23 above the facets.)"""
    tilt = 18.0
    width, thick = 0.8, 0.12
    d = width / 2.0 - 0.05  # slab centre along the facet, measured from the ridge
    t = math.radians(tilt)
    for s in (-1, 1):
        px = s * d * math.cos(t)
        pz = boiler_r - d * math.sin(t)
        nx, nz = s * math.sin(t), math.cos(t)
        off = thick / 2.0 - 0.01
        K.box("Snow", "SnowWhite", (width, length, thick), (px + nx * off, y, axis_z + pz + nz * off),
              rot=(0, s * tilt, 0), bevel=0.054)


def loco():
    K.box("Frame", "MetalDark", (3.4, 6.8, 0.5), (0, -5.4, 2.45))
    wheels(1.0, (-7.6, -5.6, -3.6))
    K.cylinder("Paint", "TruckGreen", 1.35, 4.8, (0, -6.0, 4.05), rot=ALONG_Y, verts=10)
    # plan smokebox and bands are 8-sided (boiler corners poke through): 10 sides like the boiler
    K.cylinder("Frame", "MetalDark", 1.4, 0.6, (0, -8.4, 4.05), rot=ALONG_Y, verts=10)
    for y in (-7.2, -6.0, -4.8):
        K.cylinder("Trim", "GoldAccent", 1.42, 0.15, (0, y, 4.05), rot=ALONG_Y, verts=10)
    # plan d1.3 @z6.0 left a 0.1 gap at the chimney foot beside the boiler ridge: d1.6 @z5.85, same top
    K.cone("Frame", "MetalDark", 0.45, 0.65, 1.6, (0, -7.6, 5.85))
    K.cylinder("Trim", "GoldAccent", 0.7, 0.15, (0, -7.6, 6.7))
    K.ball("Trim", "GoldAccent", 0.55, (0, -5.6, 5.45))
    K.cylinder("Lights", "LightWarm", 0.35, 0.2, (0, -8.78, 5.1), rot=ALONG_Y)
    K.box("Paint", "CarPaint", (3.6, 0.3, 0.5), (0, -8.6, 2.45))
    # plan z 1.6 left the rotated cowcatcher 0.14 below the chassis (top z 2.06): z 1.75
    K.box("Paint", "CarPaint", (3.0, 0.6, 0.7), (0, -8.4, 1.75), rot=(35, 0, 0))
    # plan bow at y -8.85 reached y -9.03 (envelope -9.0): y -8.8
    wreath((0, -8.8, 3.7), 0.55, 0.18, (0, -8.8, 4.25), 0.13)
    boiler_snow(-6.0, 4.0, 1.35, 4.05)
    # cab
    K.box("Paint", "TruckGreen", (3.8, 2.2, 3.2), (0, -2.7, 4.3), bevel=0.08)
    K.box("Paint", "CarPaint", (4.2, 2.6, 0.3), (0, -2.7, 6.05), bevel=0.06)
    for s in (-1, 1):
        K.box("Lights", "LightWarm", (0.08, 1.0, 0.9), (s * 1.91, -2.7, 4.9))
    K.snow_cap((3.8, 2.2, 0.15), (0, -2.7, 6.2))


def tender():
    K.box("Frame", "MetalDark", (3.4, 3.5, 0.4), (0, 0.45, 2.4))
    K.box("Paint", "TruckGreen", (3.8, 3.4, 1.8), (0, 0.45, 3.5), bevel=0.06)
    K.box("Trim", "GoldAccent", (3.9, 3.5, 0.12), (0, 0.45, 4.42))
    for x in (-0.8, 0.0, 0.8):
        K.cylinder("Ties", "WoodWarmShade", 0.35, 3.0, (x, 0.45, 4.6), rot=ALONG_Y, verts=6)
    # plan (3.4,3.2) at z 4.95 overhung the outer logs by 0.6 above the rim: 2.4 x 3.0 at z 4.92 on the log ridges
    K.snow_cap((2.4, 3.0, 0.12), (0, 0.45, 4.92))
    wheels(0.8, (-0.5, 1.4))


def coach():
    K.box("Frame", "MetalDark", (3.4, 6.0, 0.4), (0, 5.7, 2.4))
    K.box("Paint", "CarPaint", (4.0, 6.0, 2.8), (0, 5.7, 4.0), bevel=0.08)
    K.box("Trim", "GoldAccent", (4.06, 6.0, 0.12), (0, 5.7, 3.6))
    for s in (-1, 1):
        for k in range(4):
            K.box("Lights", "LightWarm", (0.08, 0.9, 0.9), (s * 2.01, 4.05 + 1.1 * k, 4.4))
    # plan roof z 5.6 left a 0.025 gap over the body (top 5.4): z 5.585, snow follows
    K.box("Paint", "TruckGreen", (4.3, 6.4, 0.35), (0, 5.7, 5.585), bevel=0.12)
    K.snow_cap((4.0, 6.0, 0.2), (0, 5.7, 5.76))
    # plan y 8.85 left the railing 0.1 behind the coach end (y 8.7): y 8.75
    K.box("Trim", "GoldAccent", (3.6, 0.1, 0.8), (0, 8.75, 3.0))
    wheels(0.8, (3.6, 7.8))
    for s in (-1, 1):
        # plan (x 2.1, z 5.3) hung the wire ends 0.12 below the bevelled eave: x 2.05, z 5.44
        K.string_lights((s * 2.05, 2.9, 5.44), (s * 2.05, 8.5, 5.44), 7, sag=0.35, radius=0.12)


def couplers():
    # not in the plan: the loco/tender and tender/coach chassis had open 0.7 and 0.5 gaps
    K.box("Frame", "MetalDark", (0.4, 0.9, 0.25), (0, -1.65, 2.4))
    K.box("Frame", "MetalDark", (0.4, 0.7, 0.25), (0, 2.45, 2.4))


def build():
    K.seed(72)
    track()
    loco()
    tender()
    coach()
    couplers()
    K.collider("Body", (5.0, 17.6, 6.8), (0, 0, 3.4))


K.run(build, tier="A")
