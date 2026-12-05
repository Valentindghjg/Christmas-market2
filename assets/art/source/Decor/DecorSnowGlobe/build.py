"""DecorSnowGlobe (CM2-DECORECON-m3, model 2): a giant snow globe on a gilded wooden pedestal with
warm lights and a red bow; inside a snowy village scene (house, starred fir, snowman). The palette has
no transparent key (planner ruling), so the globe is a solid GlassBlue back half-shell with open ribs
in front, and the scene stays visible. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorSnowGlobe/build.py -- --out assets/art/source/Decor/DecorSnowGlobe/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 5 x 5 x 8 (x, y, z).
Values: docs/plans/CM2-DECORECON-m3.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import math
import sys

import bmesh
from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

C = Vector((0, 0, 3.9))
R = 2.3
SHELL_U, SHELL_V = 12, 8


def rd(d):
    e = Vector((0, 0, 1)).rotation_difference(Vector(d)).to_euler()
    return tuple(math.degrees(a) for a in e)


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


def pedestal():
    K.cylinder("Base", "WoodWarmShade", 2.3, 0.5, (0, 0, 0.25), verts=10, bevel=0.05)
    K.cylinder("Trim", "GoldAccent", 2.32, 0.12, (0, 0, 0.3), verts=10)
    K.cylinder("Snow", "SnowWhite", 2.25, 0.1, (0, 0, 0.55), verts=10)
    K.cone("Base", "WoodWarmShade", 2.0, 1.7, 1.2, (0, 0, 1.1), verts=10)
    K.cylinder("Trim", "GoldAccent", 1.75, 0.15, (0, 0, 1.7), verts=10)
    for k in range(10):
        if k == 7:
            continue  # Amendment 3: phi 270 deg lies inside the bow knot, deleted
        p = math.radians(18 + 36 * k)
        K.ball("Lights", "LightWarm", 0.12, (1.9 * math.cos(p), 1.9 * math.sin(p), 1.1), detail=1)
    K.ball("Roof", "RoofRed", 0.15, (0, -1.95, 1.1), detail=2)
    K.cone("Roof", "RoofRed", 0.05, 0.2, 0.35, (-0.2, -1.95, 1.1), rot=(0, -90, 0))
    K.cone("Roof", "RoofRed", 0.05, 0.2, 0.35, (0.2, -1.95, 1.1), rot=(0, 90, 0))


def back_shell():
    """Solid back half of the globe (y >= 0), built with bmesh like the star helper."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=SHELL_U, v_segments=SHELL_V, radius=R)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(0, 1, 0), clear_inner=True)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.1)
    verts = [tuple(v.co) for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    obj = K._mesh_object("Glass_GlassBlue", verts, faces)
    return K._finish_shape(obj, "Glass", "GlassBlue", tuple(C), (0, 0, 0), 0)


def front_ribs(equator=True):
    for phi_deg in (225, 270, 315):
        phi = math.radians(phi_deg)
        for i in range(8):
            th = math.radians(-78.75 + 22.5 * i)
            loc = C + R * Vector((math.cos(th) * math.cos(phi), math.cos(th) * math.sin(phi), math.sin(th)))
            d = (-math.sin(th) * math.cos(phi), -math.sin(th) * math.sin(phi), math.cos(th))
            K.box("Glass", "GlassBlue", (0.12, 0.12, 0.92), tuple(loc), rot=rd(d))
    if equator:
        for i in range(8):
            phi_deg = 191.25 + 22.5 * i
            phi = math.radians(phi_deg)
            loc = C + R * Vector((math.cos(phi), math.sin(phi), 0))
            size = (0.92, 0.12, 0.12)
            if i in (0, 7):
                # Amendment 3: end segments shortened, outer ends pulled 0.15 inside the shell silhouette
                size = (0.62, 0.12, 0.12)
                loc = Vector((-2.2265 if i == 0 else 2.2265, -0.5958, 3.9))
            K.box("Glass", "GlassBlue", size, tuple(loc), rot=(0, 0, phi_deg + 90))


def scene():
    K.cylinder("Snow", "SnowWhite", 1.6, 0.2, (0, 0, 2.3), verts=10)
    K.box("House", "WoodWarm", (1.0, 0.8, 0.8), (-0.35, 0.25, 2.8), bevel=0.03)
    K.prism("Roof", "RoofRed", 1.2, 1.0, 0.5, (-0.35, 0.25, 3.2))
    K.box("Lights", "LightWarm", (0.3, 0.06, 0.3), (-0.35, -0.17, 2.8))
    K.fir(1.8, 0.5, (0.65, -0.1, 2.4), tiers=3)
    star("Star", "GoldAccent", 0.25, 0.11, 0.08, (0.65, -0.1, 4.35))
    K.ball("Snow", "SnowWhite", 0.28, (-0.5, -0.8, 2.65), detail=2)
    K.ball("Snow", "SnowWhite", 0.2, (-0.5, -0.8, 3.05), detail=2)


def crown():
    K.cylinder("Trim", "GoldAccent", 0.5, 0.2, (0, 0, 6.25), verts=10)
    # plan z 6.85 left the star's lowest tips (z 6.49) 0.14 above the crown (top 6.35): z 6.65, tips 0.06
    # into the crown, top 7.1
    star("Star", "GoldAccent", 0.45, 0.2, 0.12, (0, 0, 6.65))


def build():
    K.seed(77)
    pedestal()
    back_shell()
    front_ribs()
    scene()
    crown()
    K.collider("Body", (4.6, 4.6, 7.4), (0, 0, 3.7))


K.run(build, tier="A")
