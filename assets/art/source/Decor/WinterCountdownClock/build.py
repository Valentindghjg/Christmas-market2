"""WinterCountdownClock (CM2-SEASON2-m2 model 1): green four-faced New Year street clock on a tall dark post
with gold rings and a red bow, glowing dials with the hands at five to twelve, a snowy pyramid roof with a
gold star on top, and gifts and snow drifts at the stone foot. Static.

blender -b --factory-startup --python assets/art/source/Decor/WinterCountdownClock/build.py -- --out assets/art/source/Decor/WinterCountdownClock/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 12 (x, y, z).
Values: docs/plans/CM2-SEASON2-m2.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

FACE_Z = 8.5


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


def foot():
    K.box("Base", "StoneGray", (2.4, 2.4, 0.6), (0, 0, 0.3), bevel=0.05)
    K.snow_cap((2.3, 2.3, 0.1), (0, 0, 0.6))
    K.box("Step", "StoneGrayShade", (1.6, 1.6, 0.8), (0, 0, 1.08), bevel=0.04)


def post():
    K.cylinder("Post", "MetalDark", 0.3, 6.0, (0, 0, 4.45))
    K.cone("Post", "MetalDark", 0.5, 0.3, 0.6, (0, 0, 1.75))
    K.cone("Post", "MetalDark", 0.3, 0.5, 0.4, (0, 0, 7.2))
    for z in (2.1, 4.5, 6.6):
        K.cylinder("Trim", "GoldAccent", 0.36, 0.15, (0, 0, z))


def bow():
    K.ball("Bow", "RoofRed", 0.12, (0, -0.33, 5.6), detail=1)
    for s in (1, -1):
        K.box("Bow", "RoofRed", (0.5, 0.1, 0.3), (s * 0.3, -0.33, 5.6), rot=(0, -s * 25, 0))
        K.box("Bow", "RoofRed", (0.1, 0.05, 0.6), (s * 0.15, -0.33, 5.25), rot=(0, -s * 15, 0))


def case():
    K.box("Case", "RoofGreen", (2.2, 2.2, 2.2), (0, 0, FACE_Z), bevel=0.06)
    K.box("Trim", "GoldAccent", (2.4, 2.4, 0.15), (0, 0, 7.43))
    K.box("Roof", "RoofGreenShade", (2.4, 2.4, 0.2), (0, 0, 9.6))


def face(psi):
    """One dial set, built for the front (-Y) and turned by psi degrees about Z."""
    c, s = math.cos(math.radians(psi)), math.sin(math.radians(psi))

    def p(x, y, z):
        return (x * c - y * s, x * s + y * c, z)

    K.cylinder("Face", "LightWarm", 0.85, 0.08, p(0, -1.11, FACE_Z), rot=(90, 0, psi), verts=10)
    K.cylinder("Trim", "GoldAccent", 0.95, 0.06, p(0, -1.10, FACE_Z), rot=(90, 0, psi), verts=10)
    for z in (9.2, 7.8):
        K.box("Hands", "MetalDark", (0.06, 0.03, 0.16), p(0, -1.16, z), rot=(0, 0, psi))
    for x in (0.7, -0.7):
        K.box("Hands", "MetalDark", (0.16, 0.03, 0.06), p(x, -1.16, FACE_Z), rot=(0, 0, psi))
    K.box("Hands", "MetalDark", (0.12, 0.04, 0.5), p(0, -1.17, 8.75), rot=(0, 0, psi))
    K.box("Hands", "MetalDark", (0.08, 0.04, 0.7), p(-0.175, -1.17, 8.803), rot=(0, -30, psi))
    K.cylinder("Trim", "GoldAccent", 0.08, 0.06, p(0, -1.19, FACE_Z), rot=(90, 0, psi), verts=6)


def roof():
    K.cone("Roof", "RoofGreenShade", 1.85, 0.2, 1.2, (0, 0, 10.3), rot=(0, 0, 45), verts=4)
    K.cone("Snow", "SnowWhite", 1.81, 1.23, 0.4, (0, 0, 10.0), rot=(0, 0, 45), verts=4)
    K.cylinder("Trim", "GoldAccent", 0.06, 0.6, (0, 0, 11.1), verts=6)
    star("Star", "GoldAccent", 0.45, 0.2, 0.12, (0, 0, 11.5))


# Drifts rest on the ground (plan z 0.15 / 0.1 put their bottoms 0.35 / 0.25 below it, outside the envelope).
def ground():
    K.box("Bow", "RoofRed", (0.5, 0.5, 0.45), (1.5, -1.45, 0.225), bevel=0.03)
    K.box("Trim", "GoldAccent", (0.52, 0.1, 0.47), (1.5, -1.45, 0.235))
    K.box("Trim", "GoldAccent", (0.1, 0.52, 0.47), (1.5, -1.45, 0.235))
    K.box("Case", "RoofGreen", (0.4, 0.4, 0.35), (1.55, -1.02, 0.175), bevel=0.03)
    K.box("Trim", "GoldAccent", (0.42, 0.08, 0.37), (1.55, -1.02, 0.185))
    K.box("Trim", "GoldAccent", (0.08, 0.42, 0.37), (1.55, -1.02, 0.185))
    K.ball("Snow", "SnowWhite", 0.5, (-1.45, 1.4, 0.5), detail=2)
    K.ball("Snow", "SnowWhite", 0.35, (-1.5, 0.85, 0.35), detail=2)


def build():
    K.seed(108)
    foot()
    post()
    bow()
    case()
    for psi in (0, 90, 180, 270):
        face(psi)
    roof()
    ground()
    K.collider("Body", (2.4, 2.4, 11.2), (0, 0, 5.6))


K.run(build, tier="A")
