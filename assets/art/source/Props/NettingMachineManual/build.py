"""NettingMachineManual (CM2-NET2 step 1): hand-pushed tree netting machine - a galvanized funnel
and exit barrel with the net roll, on a splayed four-leg stand with braces, push handle at the back.

blender -b --factory-startup --python assets/art/source/Props/NettingMachineManual/build.py -- --out assets/art/source/Props/NettingMachineManual/model.blend

Origin = ground pivot, front -Y, studs, Z up. Values: docs/plans/CM2-NET2.md.
Flow +Y (Mouth, back) to -Y (Exit, front); trees run along the axis at z 2.9.
Original model, cm2 kit (owner photo only as inspiration).
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import bmesh  # noqa: E402
from mathutils import Quaternion, Vector  # noqa: E402

import cm2_kit as K  # noqa: E402

AXIS_Z = 2.9
SIDES = 10
SADDLE_Z = 2.35
# Handle bar at y 1.64 (plan 1.7) so the grip sleeves (r 0.11) end at the y 1.75 footprint limit.
HANDLE_Y, HANDLE_Z = 1.64, 2.1


def _deg(euler):
    return tuple(math.degrees(a) for a in euler)


def _axis_rot(direction):
    """Euler (degrees) that turns the kit's upright Z axis onto direction."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())
    return _deg(q.to_euler("XYZ"))


def strut(part, key, a, b, width, height=None, bevel=0.03):
    """Square bar from point a to point b (centre line)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    size = (width, height or width, d.length)
    return K.box(part, key, size, tuple((a + b) / 2), rot=_axis_rot(d), bevel=bevel)


def _recalc(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()


def tube_y(part, key, r_back, r_front, y_back, y_front, z=AXIS_Z, inner=None, sides=SIDES, bevel=0.0):
    """Frustum (or ring when inner is given) along Y on the machine axis; a flat face at the bottom."""
    angles = [2 * math.pi * (k + 0.5) / sides for k in range(sides)]
    ring = lambda r, y: [(r * math.sin(a), y, z - r * math.cos(a)) for a in angles]  # noqa: E731
    n = sides
    if inner is None:
        verts = ring(r_back, y_back) + ring(r_front, y_front)
        faces = [tuple(range(n)), tuple(range(n, 2 * n))]
        faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    else:
        verts = ring(r_back, y_back) + ring(r_front, y_front) + ring(inner, y_back) + ring(inner, y_front)
        faces = []
        for i in range(n):
            j = (i + 1) % n
            faces.append((i, j, n + j, n + i))  # outer wall
            faces.append((2 * n + i, 3 * n + i, 3 * n + j, 2 * n + j))  # inner wall
            faces.append((i, 2 * n + i, 2 * n + j, j))  # back face
            faces.append((n + i, n + j, 3 * n + j, 3 * n + i))  # front face
    obj = K._mesh_object(part + "_" + key, verts, faces)
    _recalc(obj)
    return K._finish_shape(obj, part, key, (0, 0, 0), (0, 0, 0), bevel)


def build():
    K.seed(31)
    # funnel (mouth at the back, +Y), rim ring and the dark opening
    tube_y("Funnel", "StoneGray", 0.95, 0.5, 1.4, -0.2)
    tube_y("Rim", "StoneGrayShade", 1.0, 1.0, 1.48, 1.36, inner=0.85)
    tube_y("FunnelInside", "MetalDark", 0.85, 0.85, 1.48, 1.46)
    # exit barrel, net roll band, dark exit opening (overlaps the barrel end, no shared face)
    tube_y("Barrel", "StoneGray", 0.5, 0.5, -0.2, -1.2)
    tube_y("NetRoll", "FabricCream", 0.72, 0.72, -0.775, -1.125)
    tube_y("BarrelEnd", "MetalDark", 0.42, 0.42, -1.19, -1.24)
    # accents (own addition, no new key): seam flange funnel/barrel, a band round the funnel, exit lip
    tube_y("Rim", "StoneGrayShade", 0.62, 0.62, -0.14, -0.28)
    tube_y("Rim", "StoneGrayShade", 0.86, 0.86, 0.94, 0.82)
    tube_y("Rim", "StoneGrayShade", 0.56, 0.56, -1.14, -1.22, inner=0.42)
    # stand: four splayed legs, saddle, two braces, feet
    for sx in (-1, 1):
        for sy in (-1, 1):
            strut("Legs", "StoneGrayShade", (sx * 1.5, sy * 1.1, 0.05), (sx * 0.7, sy * 0.75, SADDLE_Z), 0.22)
            K.box("Feet", "MetalDark", (0.45, 0.45, 0.1), (sx * 1.5, sy * 1.1, 0.05), bevel=0.03)
    K.box("Saddle", "StoneGrayShade", (1.6, 1.8, 0.15), (0, 0, SADDLE_Z), bevel=0.04)
    t = 0.9 / SADDLE_Z  # legs at the brace height
    brace_x = 1.5 - 0.8 * t
    for sy in (-1, 1):
        brace_y = sy * (1.1 - 0.35 * t)
        K.box("Brace", "StoneGrayShade", (2 * brace_x, 0.12, 0.12), (0, brace_y, 0.9), bevel=0.03)
    # push handle at the back: bar, two arms up to the rim, wooden grips
    K.cylinder("Handle", "MetalDark", 0.08, 2.4, (0, HANDLE_Y, HANDLE_Z), rot=(0, 90, 0), verts=8)
    for sx in (-1, 1):
        rim = Vector((0.0, 1.42, AXIS_Z)) + Vector((sx * 1.1, 0, HANDLE_Z - AXIS_Z)).normalized() * 0.97
        strut("Handle", "MetalDark", (sx * 1.1, HANDLE_Y, HANDLE_Z), tuple(rim), 0.1)
        K.cylinder("Grip", "WoodWarm", 0.11, 0.5, (sx * 0.8, HANDLE_Y, HANDLE_Z), rot=(0, 90, 0), verts=8)
    # pipeline objects
    K.collider("Body", (4, 3, 4), (0, 0, 2))
    K.attachment("Mouth", (0, 1.45, AXIS_Z))
    K.attachment("Exit", (0, -1.25, AXIS_Z))


K.run(build, tier="A")
