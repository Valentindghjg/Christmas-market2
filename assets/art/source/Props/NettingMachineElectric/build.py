"""NettingMachineElectric (CM2-NET2 step 2): powered tree netting machine - a red housing on legs over
a roller conveyor, galvanized funnel, barrel and net roll inside, motor with cooling fins on the
snowy roof, status lamp, three LEDs on the front lintel and a power cable down the back.

blender -b --factory-startup --python assets/art/source/Props/NettingMachineElectric/build.py -- --out assets/art/source/Props/NettingMachineElectric/model.blend

Origin = ground pivot, front -Y, studs, Z up. Values: docs/plans/CM2-NET2.md.
Flow +Y (InputRack, PathIn) to -Y (PathOut, OutputRack). Motor, StatusLamp and Leds are the only
parts in their palette keys, so they stay separate MeshParts for NET4 (Neon, shake).
Original model, cm2 kit (owner photo only as inspiration).
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402

import cm2_kit as K  # noqa: E402

AXIS_Z = 2.2
SIDES = 10
ROOF_TOP = 4.2


def _axis_rot(direction):
    q = Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())
    return tuple(math.degrees(a) for a in q.to_euler("XYZ"))


def strut(part, key, a, b, width, bevel=0.0):
    """Square bar from point a to point b (centre line)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    return K.box(part, key, (width, width, d.length), tuple((a + b) / 2), rot=_axis_rot(d), bevel=bevel)


def _recalc(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()


def tube_y(part, key, r_back, r_front, y_back, y_front, z=AXIS_Z, sides=SIDES):
    """Closed frustum along Y on the machine axis; a flat face at the bottom."""
    angles = [2 * math.pi * (k + 0.5) / sides for k in range(sides)]
    ring = lambda r, y: [(r * math.sin(a), y, z - r * math.cos(a)) for a in angles]  # noqa: E731
    n = sides
    verts = ring(r_back, y_back) + ring(r_front, y_front)
    faces = [tuple(range(n)), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    obj = K._mesh_object(part + "_" + key, verts, faces)
    _recalc(obj)
    return K._finish_shape(obj, part, key, (0, 0, 0), (0, 0, 0), 0.0)


def build():
    K.seed(32)
    # conveyor frame: four posts, two side rails, ten rollers
    for sx in (-1, 1):
        for sy in (-1, 1):
            K.post("Frame", "StoneGrayShade", 1.2, (sx * 1.0, sy * 2.2, 0), width=0.3)
        K.box("Frame", "StoneGrayShade", (0.2, 4.8, 0.25), (sx * 0.95, 0, 1.25), bevel=0.04)
    for k in range(10):
        K.cylinder("Rollers", "MetalDark", 0.16, 1.7, (0, -2.25 + 0.5 * k, 1.3), rot=(0, 90, 0), verts=8)
    # steel plinths under the side walls (own addition: the walls start at z 1.2 and need support)
    for sx in (-1, 1):
        K.box("Frame", "StoneGrayShade", (0.44, 3.0, 1.22), (sx * 1.75, 0, 0.61), bevel=0.05)
        K.box("Frame", "StoneGrayShade", (0.6, 3.16, 0.14), (sx * 1.75, 0, 0.07), bevel=0.04)
    # housing: side walls, roof slab, front and back lintels
    for sx in (-1, 1):
        K.box("Housing", "RoofRed", (0.5, 3.2, 2.6), (sx * 1.75, 0, 2.5), bevel=0.06)
    K.box("Housing", "RoofRed", (4.0, 3.4, 0.4), (0, 0, 4.0), bevel=0.08)
    for sy in (-1, 1):
        K.box("Panel", "RoofRedShade", (3.0, 0.2, 0.6), (0, sy * 1.6, 3.5), bevel=0.04)
    # trim strips on the wall faces (own addition, Panel key): one band at the wall foot
    for sx in (-1, 1):
        K.box("Panel", "RoofRedShade", (0.56, 3.26, 0.22), (sx * 1.75, 0, 1.32), bevel=0.04)
    # inside: funnel, its dark opening, barrel, net roll
    tube_y("Funnel", "StoneGray", 1.0, 0.55, 1.5, -0.3)
    tube_y("FunnelInside", "MetalDark", 0.88, 0.88, 1.55, 1.49)
    tube_y("Barrel", "StoneGray", 0.55, 0.55, -0.3, -1.6)
    tube_y("NetRoll", "FabricCream", 0.75, 0.75, -1.35, -1.65)
    # mounting arms from barrel and funnel to the side walls (own addition, Frame key)
    for sx in (-1, 1):
        K.box("Frame", "StoneGrayShade", (1.06, 0.16, 0.16), (sx * 1.0, -0.95, AXIS_Z), bevel=0.03)
        K.box("Frame", "StoneGrayShade", (0.86, 0.16, 0.16), (sx * 1.1, 0.6, AXIS_Z), bevel=0.03)
    # roof: motor with fins, snow
    K.box("Motor", "TruckGreen", (1.4, 1.2, 0.9), (0.8, 0.6, 4.65), bevel=0.06)
    for z in (4.38, 4.56, 4.74, 4.92):  # four horizontal cooling fins on the motor's +X face
        K.box("Fins", "MetalDark", (0.2, 1.0, 0.08), (1.58, 0.6, z))
    K.snow_cap((4.1, 3.5, 0.2), (0, 0, ROOF_TOP))
    # status lamp on a short post, three LEDs on the front lintel face
    K.cylinder("LampPost", "MetalDark", 0.06, 0.6, (-1.5, -1.3, 4.5), verts=6)
    K.ball("StatusLamp", "BulbGreen", 0.25, (-1.5, -1.3, 4.95), detail=0)
    for x in (-0.5, 0.0, 0.5):
        K.box("Leds", "BulbAmber", (0.18, 0.06, 0.18), (x, -1.71, 3.5))
    # power cable: motor back across the snow, over the back edge, down to a plug on the ground
    cable = [(0.8, 1.15, 4.55), (1.3, 1.8, 4.45), (1.9, 1.8, 3.6), (1.9, 1.8, 0.4)]
    for a, b in zip(cable, cable[1:]):
        strut("Cable", "MetalDark", a, b, 0.1)
    K.box("Cable", "MetalDark", (0.4, 0.4, 0.4), (1.9, 1.75, 0.2), bevel=0.04)
    # pipeline objects
    K.collider("Body", (4.0, 4.8, 4.2), (0, 0, 2.1))
    K.attachment("InputRack", (0, 3.9, 0))
    K.attachment("OutputRack", (0, -3.9, 0))
    K.attachment("PathIn", (0, 2.4, 1.6))
    K.attachment("PathOut", (0, -2.4, 1.6))
    K.attachment("Lamp", (-1.5, -1.3, 4.95))


K.run(build, tier="A")
