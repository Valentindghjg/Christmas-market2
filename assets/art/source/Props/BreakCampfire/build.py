"""BreakCampfire (CM2-BREAKART a): staff break area - stone-ring fire pit with a log teepee and
embers on a hearth, two plank benches on the side seats, a log stool on the back seat, all on an
irregular dry-grass ground patch with snow lumps on the rim.

blender -b --factory-startup --python assets/art/source/Props/BreakCampfire/build.py -- --out assets/art/source/Props/BreakCampfire/model.blend

Origin = pad centre at ground, front -Y, studs, Z up. Values: docs/plans/CM2-BREAKART.md.
Seats match GameConfig.Staff.BreakArea.Logs (benches at x = +-2.4 = Logs 2/3, stool at +Y 2.4 = Logs 1, second stool at -Y 2.4 = Logs 4, CM2-BREAKART2).
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Quaternion, Vector  # noqa: E402

import cm2_kit as K  # noqa: E402

PATCH_TOP = 0.08
HEARTH_TOP = 0.12
RING_R = 1.5
STONE_COUNT = 10
# 10 stones of 0.55 width on r 1.5 would leave 0.39 gaps; the plan's gap rule (<= 0.12) wins,
# so the tangential width is set from the ring slot (2 pi 1.5 / 10 = 0.94).
STONE_W, STONE_D, STONE_H = 0.92, 0.5, 0.42
LOG_R, LOG_LEN, LOG_TOP_Z, LOG_FOOT_Z, LOG_OVERSHOOT = 0.14, 1.5, 0.9, 0.2, 0.08
BENCH_X, SEAT_TOP, SEAT_W, SEAT_LEN, SEAT_T = 2.4, 1.3, 1.1, 3.4, 0.16
STOOL = (0.0, 2.4)
STOOL2 = (0.0, -2.4)


def _deg(euler):
    return tuple(math.degrees(a) for a in euler)


def _axis_rot(direction, twist=0.0):
    """Euler (degrees) that turns the kit's upright Z axis onto direction, with a twist about it."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(direction).normalized())
    q = q @ Quaternion((0, 0, 1), math.radians(twist))
    return _deg(q.to_euler("XYZ"))


def ground_patch():
    """Irregular 12-sided slab, radii 3.5-3.9, top at PATCH_TOP, 0.08 thick."""
    sides, verts = 12, []
    radii = [K._rng.uniform(3.5, 3.9) for _ in range(sides)]
    angles = [math.radians(360.0 / sides * i + K._rng.uniform(-6, 6)) for i in range(sides)]
    for z in (PATCH_TOP - 0.08, PATCH_TOP):
        for r, a in zip(radii, angles):
            verts.append((r * math.cos(a), r * math.sin(a), z))
    faces = [tuple(reversed(range(sides))), tuple(range(sides, 2 * sides))]
    faces += [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
    obj = K._mesh_object("Ground_GrassDry", verts, faces)
    return K._finish_shape(obj, "Ground", "GrassDry", (0, 0, 0), (0, 0, 0), 0.04)


def snow_lump(x, y, radius, height):
    """Flattened half icosphere sitting on the patch, bottom closed."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in bm.verts:
        k = 1.0 + K._rng.uniform(-0.06, 0.06)
        v.co = Vector((v.co.x * radius * k, v.co.y * radius * 0.7 * k, v.co.z * height * k))
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    mesh = bpy.data.meshes.new("SnowLump_SnowWhite")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("SnowLump_SnowWhite", mesh)
    bpy.context.scene.collection.objects.link(obj)
    yaw = math.degrees(math.atan2(y, x)) + 90.0  # long side along the rim
    return K._finish_shape(obj, "SnowLump", "SnowWhite", (x, y, PATCH_TOP - 0.02), (0, 0, yaw), 0.0)


def stone(index, angle):
    """Faceted 6-sided chunk: hexagon base, bulging mid ring, smaller twisted top ring."""
    j = lambda: 1.0 + K._rng.uniform(-0.1, 0.1)  # noqa: E731
    w, d, h = STONE_W * j(), STONE_D * j(), STONE_H * j()
    rings = ((0.0, 0.85, 0.0), (0.55, 1.0, 0.0), (1.0, 0.55, 30.0))  # (height, scale, twist)
    verts = []
    for hz, s, tw in rings:
        for i in range(6):
            a = math.radians(60.0 * i + tw)
            jit = 1.0 + K._rng.uniform(-0.08, 0.08)
            verts.append((math.cos(a) * w / 2 * s * jit, math.sin(a) * d / 2 * s * jit,
                          h * hz * (1.0 + K._rng.uniform(-0.06, 0.06) * (hz > 0))))
    faces = [tuple(reversed(range(6))), tuple(range(12, 18))]
    faces += [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)]
    for i in range(6):  # mid ring to the twisted top ring: two triangles per side
        faces.append((6 + i, 6 + (i + 1) % 6, 12 + i))
        faces.append((12 + i, 6 + (i + 1) % 6, 12 + (i + 1) % 6))
    key = "StoneGray" if index % 2 == 0 else "StoneGrayShade"
    part = "Stone" if key == "StoneGray" else "StoneShade"
    obj = K._mesh_object(part + "_" + key, verts, faces)
    x, y = RING_R * math.cos(angle), RING_R * math.sin(angle)
    # local X (width) along the tangent, local Y (depth) toward the centre
    yaw = math.degrees(angle) + 90.0 + K._rng.uniform(-8, 8)
    tilt = (K._rng.uniform(-8, 8), K._rng.uniform(-8, 8), yaw)
    return K._finish_shape(obj, part, key, (x, y, PATCH_TOP - 0.05), tilt, 0.0)


def fire_log(azimuth):
    """Teepee log: foot on the hearth inside the stones, top just past the centre at LOG_TOP_Z."""
    out = Vector((math.cos(math.radians(azimuth)), math.sin(math.radians(azimuth)), 0))
    rise = LOG_TOP_Z - LOG_FOOT_Z
    run = math.sqrt(LOG_LEN ** 2 - rise ** 2)
    top = -out * LOG_OVERSHOOT + Vector((0, 0, LOG_TOP_Z))
    foot = top + out * run - Vector((0, 0, rise))
    axis = (top - foot).normalized()
    rot = _axis_rot(axis, K._rng.uniform(0, 45))
    K.cylinder("FireLog", "BarkBrown", LOG_R, LOG_LEN, tuple((top + foot) / 2), rot=rot, verts=8)
    cap = foot - axis * 0.01  # outer face 0.025 beyond the log end (no z-fighting)
    K.cylinder("LogEnd", "WoodWarm", 0.11, 0.03, tuple(cap), rot=rot, verts=8)


def embers():
    """Low faceted mound: 8-sided base, twisted shoulder ring, slightly off-centre peak."""
    base, h, verts = HEARTH_TOP, 0.3, []
    for i in range(8):
        a = math.radians(45.0 * i)
        r = 0.55 * (1.0 + K._rng.uniform(-0.06, 0.06))
        verts.append((r * math.cos(a), r * math.sin(a), base))
    for i in range(8):
        a = math.radians(45.0 * i + 22.5)
        r = 0.34 * (1.0 + K._rng.uniform(-0.1, 0.1))
        verts.append((r * math.cos(a), r * math.sin(a), base + h * K._rng.uniform(0.5, 0.65)))
    verts.append((0.04, -0.03, base + h))
    faces = [tuple(reversed(range(8)))]
    for i in range(8):
        faces.append((i, (i + 1) % 8, 8 + i))
        faces.append((8 + i, (i + 1) % 8, 8 + (i + 1) % 8))
        faces.append((8 + i, 8 + (i + 1) % 8, 16))
    obj = K._mesh_object("Embers_LightWarm", verts, faces)
    return K._finish_shape(obj, "Embers", "LightWarm", (0, 0, 0), (0, 0, 0), 0.0)


def bench(x):
    pitch = SEAT_W / 3.0
    K.planks("BenchSeat", "WoodWarm", 3, (pitch - 0.05, SEAT_LEN, SEAT_T),
             (x - pitch, 0, SEAT_TOP - SEAT_T / 2), (pitch, 0, 0), bevel=0.04, jitter=0.03)
    leg_h = SEAT_TOP - SEAT_T
    for y in (-1.3, 1.3):
        K.box("BenchLeg", "WoodWarmShade", (0.9, 0.22, leg_h), (x, y, leg_h / 2), bevel=0.04)
    K.box("BenchLeg", "WoodWarmShade", (0.14, 2.4, 0.14), (x, 0, 0.4), bevel=0.04)


def stool():
    x, y = STOOL
    K.cylinder("Stool", "BarkBrown", 0.55, 1.05, (x, y, 1.05 / 2), rot=(0, 0, 11), verts=8, bevel=0.04)
    K.cylinder("StoolTop", "WoodWarm", 0.5, 0.05, (x, y, 1.1 - 0.025), rot=(0, 0, 11), verts=8)
    K.cylinder("StoolRing", "WoodWarmShade", 0.3, 0.06, (x, y, 1.05 + 0.03), rot=(0, 0, 33), verts=8)
    # light heartwood inside the ring, so the ring reads as end grain and not as a hollow log
    K.cylinder("StoolTop", "WoodWarm", 0.15, 0.07, (x, y, 1.05 + 0.035), rot=(0, 0, 4), verts=8)


def stool2():
    """Second stool (CM2-BREAKART2): slightly shorter, thinner and turned differently."""
    x, y = STOOL2
    K.cylinder("Stool", "BarkBrown", 0.5, 0.95, (x, y, 0.95 / 2), rot=(0, 0, -19), verts=8, bevel=0.04)
    K.cylinder("StoolTop", "WoodWarm", 0.45, 0.05, (x, y, 1.0 - 0.025), rot=(0, 0, -19), verts=8)
    K.cylinder("StoolRing", "WoodWarmShade", 0.27, 0.06, (x, y, 0.95 + 0.03), rot=(0, 0, 7), verts=8)
    K.cylinder("StoolTop", "WoodWarm", 0.13, 0.07, (x, y, 0.95 + 0.035), rot=(0, 0, -12), verts=8)


def build():
    K.seed(17)
    ground_patch()
    K.cylinder("Hearth", "BarkBrownShade", 1.3, 0.1, (0, 0, HEARTH_TOP - 0.05), verts=10)
    for deg, r, h in ((45, 0.42, 0.17), (135, 0.32, 0.14), (225, 0.45, 0.2), (315, 0.36, 0.15)):
        a = math.radians(deg + K._rng.uniform(-6, 6))
        snow_lump(3.15 * math.cos(a), 3.15 * math.sin(a), r, h)
    for i in range(STONE_COUNT):
        stone(i, math.radians(360.0 / STONE_COUNT * i + 9.0))
    for azimuth in (0, 90, 180, 270):
        fire_log(azimuth)
    embers()
    for x in (-BENCH_X, BENCH_X):
        bench(x)
    stool()
    stool2()
    # pipeline objects
    K.collider("BenchLeft", (SEAT_W, SEAT_LEN, SEAT_TOP), (-BENCH_X, 0, SEAT_TOP / 2))
    K.collider("BenchRight", (SEAT_W, SEAT_LEN, SEAT_TOP), (BENCH_X, 0, SEAT_TOP / 2))
    K.collider("Stool", (1.1, 1.1, 1.1), (STOOL[0], STOOL[1], 0.55))
    K.collider("Stool2", (1.0, 1.0, 1.0), (STOOL2[0], STOOL2[1], 0.5))
    K.collider("FirePit", (3.6, 3.6, 0.5), (0, 0, 0.25))
    K.attachment("Stool", (STOOL[0], STOOL[1], 0))


K.run(build, tier="A")
