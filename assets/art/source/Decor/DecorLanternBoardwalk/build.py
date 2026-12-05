"""DecorLanternBoardwalk (CM2-DECORECON-m3, model 1): a raised plank boardwalk with a snowy back
railing, three tall posts with hanging lanterns, a garland with string lights and red bows between
the posts, small rail lanterns and two potted firs. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorLanternBoardwalk/build.py -- --out assets/art/source/Decor/DecorLanternBoardwalk/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 10 x 3 x 7 (x, y, z).
Values: docs/plans/CM2-DECORECON-m3.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

TALL = (-4.6, 0.0, 4.6)
RAIL_POSTS = (-2.3, 2.3)
SPAN_X = (-4.6, -2.3, 0.0, 2.3, 4.6)
DIAMOND = (0, 0, 45)


def bevel_visible(obj, width, hidden):
    """Bevel every edge except those lying in a hidden face; hidden = [(axis, sign)] in local space
    (CM2-DECORECON-m step 4: drop hidden-face bevels first; helper as DecorToyTrain)."""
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


def deck():
    for y in (-1.0, 1.0):
        K.box("Beam", "WoodWarmShade", (9.8, 0.3, 0.3), (0, y, 0.2))
        for x in TALL:
            K.box("Beam", "WoodWarmShade", (0.4, 0.4, 0.35), (x, y, 0.175))
    # step 4 (over budget): plank bottoms lie on the beams and face the ground, so their edges get no bevel;
    # named reduction 2: planks 16 -> 12 (size x 0.78, step 0.8, same span -4.79..4.79, so start -4.4)
    first = len(K._shapes)
    K.planks("Deck", "WoodWarm", 12, (0.78, 2.6, 0.25), (-4.4, 0, 0.45), (0.8, 0, 0), bevel=0, jitter=0.03)
    for _, _, obj in K._shapes[first:]:
        bevel_visible(obj, 0.03, [(2, -1)])
    K.snow_cap((9.8, 0.5, 0.1), (0, -1.2, 0.575))


def railing():
    for x in RAIL_POSTS:
        K.box("Beam", "WoodWarmShade", (0.25, 0.25, 1.6), (x, 1.15, 1.37))
    # top face lies under the snow cap (step 4: hidden-face bevel dropped)
    bevel_visible(K.box("Deck", "WoodWarm", (9.6, 0.3, 0.18), (0, 1.15, 2.1)), 0.04, [(2, 1)])
    K.box("Deck", "WoodWarm", (9.6, 0.2, 0.14), (0, 1.15, 1.35), bevel=0.03)
    K.snow_cap((9.6, 0.35, 0.08), (0, 1.15, 2.19))
    for x in RAIL_POSTS:
        K.box("Glow", "LightWarm", (0.22, 0.22, 0.3), (x, 1.15, 2.42))
        K.cone("Post", "MetalDark", 0.2, 0.03, 0.15, (x, 1.15, 2.645), rot=DIAMOND, verts=4)


def tall_post(x):
    K.cylinder("Post", "MetalDark", 0.13, 5.6, (x, 1.15, 3.37), verts=6)
    K.box("Post", "MetalDark", (0.08, 0.9, 0.08), (x, 0.75, 5.9))
    K.box("Post", "MetalDark", (0.06, 0.06, 0.3), (x, 0.35, 5.75))
    K.box("Post", "MetalDark", (0.55, 0.55, 0.08), (x, 0.35, 4.71))
    for dx in (-0.24, 0.24):
        for dy in (-0.24, 0.24):
            K.box("Post", "MetalDark", (0.06, 0.06, 0.6), (x + dx, 0.35 + dy, 5.05))
    K.cone("Post", "MetalDark", 0.35, 0.05, 0.3, (x, 0.35, 5.5), rot=DIAMOND, verts=4)
    K.box("Glow", "LightWarm", (0.42, 0.42, 0.6), (x, 0.35, 5.05))
    K.ball("Trim", "GoldAccent", 0.15, (x, 1.15, 6.32), detail=2)


def garland(count=4):  # named reduction 1: 5 -> 4 balls per span
    for left, right in zip(SPAN_X, SPAN_X[1:]):
        xa, xb = left + 0.15, right - 0.15
        for k in range(count):
            t = (k + 0.5) / count
            x = xa + (xb - xa) * t
            z = 2.15 - 0.5 * 4 * t * (1 - t)
            K.ball("Garland", "NeedleGreen", 0.2, (x, 1.0, z), detail=1)
        K.string_lights((xa, 0.95, 2.0), (xb, 0.95, 2.0), 5, sag=0.5, radius=0.12)
    for x in SPAN_X:
        K.ball("Bow", "RoofRed", 0.12, (x, 0.95, 2.1), detail=1)
        K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (x - 0.18, 0.95, 2.1), rot=(0, -90, 0))
        K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (x + 0.18, 0.95, 2.1), rot=(0, 90, 0))


def potted_firs():
    for x in (-4.3, 4.3):
        K.cone("Bow", "RoofRed", 0.45, 0.55, 0.6, (x, -0.6, 0.875), verts=8)
        K.fir(2.2, 0.6, (x, -0.6, 1.175), tiers=3)


def build():
    K.seed(76)
    deck()
    railing()
    for x in TALL:
        tall_post(x)
    garland()
    potted_firs()
    K.collider("Body", (9.8, 2.8, 6.4), (0, 0, 3.2))


K.run(build, tier="A")
