"""DecorFarmTruck (CM2-DECORECON-m1, model 1): vintage red farm pickup, hood to -Y, a wreath on
the grille and a lit, snowy fir with a gift in the wooden bed. Static premium decor.

blender -b --factory-startup --python assets/art/source/Decor/DecorFarmTruck/build.py -- --out assets/art/source/Decor/DecorFarmTruck/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 12 x 7 (x, y, z).
Values: docs/plans/CM2-DECORECON-m1.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def bevel_visible(obj, width, hidden):
    """Bevel every edge except those lying in a hidden face; hidden = [(axis, sign)] in local space
    (CM2-DECORECON-m Amendment 1 wheel rule)."""
    mesh = obj.data
    weights = mesh.attributes.get("bevel_weight_edge") or mesh.attributes.new("bevel_weight_edge", "FLOAT", "EDGE")
    limits = {(a, s): max(v.co[a] * s for v in mesh.vertices) for a, s in hidden}
    for edge in mesh.edges:
        cos = [mesh.vertices[i].co for i in edge.vertices]
        on_hidden = any(all(abs(c[a] * s - limits[(a, s)]) < 1e-4 for c in cos) for a, s in hidden)
        weights.data[edge.index].value = 0.0 if on_hidden else 1.0
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 1
    mod.limit_method = "WEIGHT"
    return obj


def wheel(radius, width, loc, key="MetalDark", hub_key="GoldAccent"):
    """K.wheel (axis X) without its hidden inner side: no hub and no rim bevel on the face that looks
    under the body to the opposite wheel."""
    out = 1 if loc[0] >= 0 else -1
    # local +Z points to world +X after r(0,90,0)
    bevel_visible(K.cylinder("Wheels", key, radius, width, loc, rot=(0, 90, 0), verts=10), 0.03, [(2, -out)])
    K.cylinder("Wheels", hub_key, radius * 0.45, 0.05, (loc[0] + out * (width / 2.0 + 0.02), loc[1], loc[2]),
               rot=(0, 90, 0), verts=8)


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


def chassis():
    for x in (-2.15, 2.15):
        for y in (-3.4, 3.4):
            # plan z 1.0: the 10-sided wheel's lowest flat sits at z 0.049 (floats); z 0.951 rests on the ground
            wheel(1.0, 0.6, (x, y, 0.951), key="MetalDark", hub_key="GoldAccent")
    # plan (3.6,10.6,0.4)@z1.1 left a 0.2 gap under hood, cab and bed (bottoms z 1.45-1.5): 0.6 tall, top z 1.5
    K.box("Frame", "MetalDark", (3.6, 10.6, 0.6), (0, 0, 1.2), bevel=0.03)
    for s in (-1, 1):
        K.box("Paint", "CarPaint", (0.9, 2.4, 0.5), (s * 2.0, -3.4, 2.3), bevel=0.08)
        K.box("Paint", "CarPaint", (0.6, 2.4, 0.5), (s * 2.25, 3.4, 2.3), bevel=0.08)
        K.box("Trim", "MetalDark", (0.5, 2.8, 0.15), (s * 2.35, -0.75, 1.45))


def cab():
    K.box("Paint", "CarPaint", (3.8, 3.2, 1.6), (0, -3.7, 2.3), bevel=0.1)
    K.box("Paint", "CarPaint", (4.2, 2.7, 2.8), (0, -0.75, 2.9), bevel=0.1)
    K.box("Paint", "CarPaint", (4.4, 2.9, 0.25), (0, -0.75, 4.42), bevel=0.06)
    K.box("Glass", "GlassBlue", (3.4, 0.1, 0.95), (0, -2.13, 3.75))
    for s in (-1, 1):
        K.box("Glass", "GlassBlue", (0.1, 1.8, 0.9), (s * 2.12, -0.75, 3.75))
    # front: grille, headlights, bumper, wreath
    K.box("Trim", "MetalDark", (2.8, 0.16, 1.1), (0, -5.35, 2.3))
    for s in (-1, 1):
        K.cylinder("Lights", "LightWarm", 0.32, 0.16, (s * 1.45, -5.4, 2.6), rot=(90, 0, 0), verts=8)
    K.box("Trim", "GoldAccent", (4.2, 0.3, 0.3), (0, -5.45, 1.4), bevel=0.05)
    wreath((0, -5.5, 2.3), 0.45, 0.16, (0, -5.6, 2.7), 0.12)


def bed():
    K.box("Bed", "WoodWarm", (4.2, 4.8, 0.3), (0, 3.0, 1.6), bevel=0.03)
    for s in (-1, 1):
        K.box("Bed", "WoodWarm", (0.25, 4.8, 1.2), (s * 1.975, 3.0, 2.35), bevel=0.04)
        for y in (0.8, 3.0, 5.2):
            K.box("Trim", "MetalDark", (0.2, 0.2, 1.6), (s * 2.0, y, 2.55))
    K.box("Bed", "WoodWarm", (4.2, 0.25, 1.2), (0, 5.3, 2.35), bevel=0.04)
    # load: lit fir and a gift
    K.fir(3.6, 1.4, (0, 3.0, 1.75), tiers=4)
    for s in (-1, 1):
        # plan z 3.05 buried the bulbs in the bed sides (top z 2.95), no glow visible: wire from the stake tops
        K.string_lights((s * 2.0, 0.8, 3.3), (s * 2.0, 5.2, 3.3), 6, sag=0.3, radius=0.12)
    K.box("Paint", "CarPaint", (0.8, 0.8, 0.7), (-1.2, 4.75, 2.1), bevel=0.03)
    K.box("Trim", "GoldAccent", (0.82, 0.14, 0.72), (-1.2, 4.75, 2.1))
    K.box("Trim", "GoldAccent", (0.14, 0.82, 0.72), (-1.2, 4.75, 2.1))
    # Amendment 1 gift fix: a stacked gold gift with a red ribbon, visible above the bed walls
    K.box("Trim", "GoldAccent", (0.6, 0.6, 0.8), (-1.2, 4.75, 2.84), bevel=0.03)
    K.box("Paint", "CarPaint", (0.62, 0.12, 0.82), (-1.2, 4.75, 2.84))


def build():
    K.seed(70)
    chassis()
    cab()
    bed()
    K.snow_cap((4.2, 2.7, 0.15), (0, -0.75, 4.55))
    K.snow_cap((3.6, 2.0, 0.12), (0, -4.0, 3.1))
    K.collider("Body", (5.4, 11.4, 5.4), (0, 0, 2.7))


K.run(build, tier="A")
