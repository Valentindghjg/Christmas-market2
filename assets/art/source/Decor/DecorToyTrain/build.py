"""DecorToyTrain (CM2-DECORECON-m1, model 2): big wooden toy train on a snowy display board,
red loco to -Y, a gift wagon and a fir wagon with string lights, two small corner firs. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorToyTrain/build.py -- --out assets/art/source/Decor/DecorToyTrain/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 6 x 12 x 5 (x, y, z).
Values: docs/plans/CM2-DECORECON-m1.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

ALONG_Y = (90, 0, 0)


def bevel_visible(obj, width, hidden):
    """Bevel every edge except those lying in a hidden face; hidden = [(axis, sign)] in local space
    (CM2-DECORECON-m step 4: drop hidden-face bevels first)."""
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


def box(part, key, size, loc, bevel, hidden):
    return bevel_visible(K.box(part, key, size, loc), bevel, hidden)


def wheel(radius, width, loc, key="MetalDark", hub_key="GoldAccent"):
    """K.wheel (axis X) without its hidden inner side: no hub and no rim bevel on the face that looks
    under the body to the opposite wheel."""
    out = 1 if loc[0] >= 0 else -1
    # local +Z points to world +X after r(0,90,0)
    bevel_visible(K.cylinder("Wheels", key, radius, width, loc, rot=(0, 90, 0), verts=10), 0.03, [(2, -out)])
    K.cylinder("Wheels", hub_key, radius * 0.45, 0.05, (loc[0] + out * (width / 2.0 + 0.02), loc[1], loc[2]),
               rot=(0, 90, 0), verts=8)


def wheels(ys):
    for y in ys:
        for x in (-1.0, 1.0):
            # plan z 1.21: the 10-sided wheel's lowest flat floated 0.02 over the rails (top z 0.76): z 1.18
            wheel(0.45, 0.25, (x, y, 1.18), key="MetalDark", hub_key="GoldAccent")


def board():
    box("Base", "WoodWarm", (5.6, 11.6, 0.4), (0, 0, 0.2), 0.05, [(2, -1)])  # bottom on the ground
    K.snow_cap((5.4, 11.4, 0.1), (0, 0, 0.4))
    # named reduction 1 (over budget after the hidden-face drops): ties 14 -> 10, same span y -5.2..5.2
    for k in range(10):
        K.box("Base", "WoodWarm", (2.6, 0.35, 0.12), (0, -5.2 + 10.4 / 9 * k, 0.56))
    for x in (-1.0, 1.0):
        K.box("Trim", "MetalDark", (0.12, 11.2, 0.14), (x, 0, 0.69))
    K.fir(1.6, 0.5, (-2.25, 4.8, 0.5), tiers=3)
    K.fir(1.6, 0.5, (2.25, -4.8, 0.5), tiers=3)


def loco():
    K.box("Trim", "MetalDark", (2.2, 4.0, 0.4), (0, -3.4, 1.4))
    K.cylinder("Loco", "RoofRed", 0.85, 2.6, (0, -4.0, 2.45), rot=ALONG_Y, verts=10)
    # plan smokebox and bands are 8-sided (apothem below the 10-sided boiler radius, boiler corners poke
    # through the gold rings): 10 sides, same orientation as the boiler
    K.cylinder("Trim", "MetalDark", 0.88, 0.3, (0, -5.2, 2.45), rot=ALONG_Y, verts=10)
    for y in (-4.6, -3.4):
        K.cylinder("Trim", "GoldAccent", 0.9, 0.12, (0, y, 2.45), rot=ALONG_Y, verts=10)
    # plan d1.0 @z3.75 leaves a 0.05 gap at the chimney foot beside the boiler ridge: d1.15 @z3.675, same top
    K.cone("Trim", "MetalDark", 0.3, 0.45, 1.15, (0, -4.6, 3.675))
    K.ball("Trim", "GoldAccent", 0.35, (0, -3.6, 3.3))
    K.cylinder("Lights", "LightWarm", 0.22, 0.12, (0, -5.37, 3.0), rot=ALONG_Y)
    K.box("Trim", "GoldAccent", (1.8, 0.4, 0.4), (0, -5.5, 1.15), rot=(30, 0, 0))
    box("Loco", "RoofRed", (2.2, 1.4, 1.9), (0, -2.1, 2.55), 0.06, [(2, 1)])  # top under the roof
    K.box("Wagon", "RoofGreen", (2.5, 1.7, 0.2), (0, -2.1, 3.6), bevel=0.04)
    for s in (-1, 1):
        K.box("Lights", "LightWarm", (0.08, 0.6, 0.6), (s * 1.11, -2.1, 2.9))
    wheels((-4.6, -3.4, -2.2))


def wagon(cy):
    K.box("Trim", "MetalDark", (2.2, 3.0, 0.3), (0, cy, 1.35))
    box("Wagon", "RoofGreen", (2.3, 2.9, 0.9), (0, cy, 1.95), 0.05, [(2, 1)])  # top under the rim
    K.box("Trim", "GoldAccent", (2.4, 3.0, 0.12), (0, cy, 2.42))
    wheels((cy - 0.8, cy + 0.8))


def wagons():
    wagon(0.5)
    box("Loco", "RoofRed", (0.8, 0.8, 0.7), (-0.45, 0.0, 2.6), 0.03, [(2, -1)])  # bottom in the rim
    box("Wagon", "RoofGreen", (0.7, 0.7, 0.6), (0.45, 0.9, 2.55), 0.03, [(2, -1)])  # bottom in the rim; green (Amendment 1)
    wagon(3.9)
    K.fir(1.9, 0.8, (0, 3.9, 2.4), tiers=3)
    K.box("Trim", "MetalDark", (0.3, 0.5, 0.2), (0, -1.2, 1.45))
    K.box("Trim", "MetalDark", (0.3, 0.5, 0.2), (0, 2.2, 1.45))
    for s in (-1, 1):
        K.string_lights((s * 1.25, -0.9, 2.5), (s * 1.25, 1.9, 2.5), 4, sag=0.2, radius=0.1)
        K.string_lights((s * 1.25, 2.5, 2.5), (s * 1.25, 5.3, 2.5), 4, sag=0.2, radius=0.1)


def build():
    K.seed(71)
    board()
    loco()
    wagons()
    K.collider("Body", (5.6, 11.6, 4.4), (0, 0, 2.2))


K.run(build, tier="A")
