"""Shared parts for the CM2-13a HQ tiers (Sales Tent, Timber Pavilion, Alpine Hut, Mountain Chalet).

Each Buildings/<Tier>/build.py imports this module as H next to the kit (cm2_kit as K).
Units are studs, Z up, front = -Y, origin = ground pivot. Values: docs/archive/plans/CM2-13a.md;
final values also in DECISION_LOG ("CM2-13a HQ art").
"""

import math

import bmesh
import cm2_kit as K
from mathutils import Vector


# ---------------------------------------------------------------- mesh helpers

def mesh(part, key, verts, faces, bevel=0.0, recalc=True):
    """Free mesh in world coordinates, registered with the kit (joined per palette key)."""
    K._check(part, key)
    obj = K._mesh_object("%s__%s" % (part, key), verts, faces)
    if recalc:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()
    return K._finish_shape(obj, part, key, (0, 0, 0), (0, 0, 0), bevel)


def slab(part, key, top, thick, bevel=0.0):
    """Closed solid: the polygon `top` (3D points, any winding) pushed down by thick in Z."""
    n = len(top)
    verts = [tuple(p) for p in top] + [(p[0], p[1], p[2] - thick) for p in top]
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    return mesh(part, key, verts, faces, bevel)


def pennant(part, key, a, b, c):
    """Flat triangle seen from both sides (valance flags)."""
    return mesh(part, key, [a, b, c], [(0, 1, 2), (0, 2, 1)], recalc=False)


def log(part, key, axis, start, end, centre, radius, cap_key=None, sides=6, ends=(True, True)):
    """Six-sided log from start to end along axis "X" or "Y" (no end faces); centre is the
    (other horizontal, z) position. cap_key adds a darker end disc on both ends."""
    def point(t, ang):
        u, v = centre[0] + radius * math.cos(ang), centre[1] + radius * math.sin(ang)
        return (t, u, v) if axis == "X" else (u, t, v)

    angles = [math.radians(30 + 60 * k) for k in range(sides)]
    verts = [point(start, a) for a in angles] + [point(end, a) for a in angles]
    faces = [(k, (k + 1) % sides, sides + (k + 1) % sides, sides + k) for k in range(sides)]
    obj = mesh(part, key, verts, faces, recalc=False)
    # side faces of an X log point outward with this order; a Y log is mirrored, so flip it
    if axis == "Y":
        for poly in obj.data.polygons:
            poly.flip()
    if cap_key:
        for t, sign, wanted in ((start, -1, ends[0]), (end, 1, ends[1])):
            if not wanted:
                continue
            ring = [point(t + sign * 0.02, a) for a in angles]
            disc = mesh("LogEnds", cap_key, ring, [tuple(range(sides))], recalc=False)
            normal = Vector((sign, 0, 0)) if axis == "X" else Vector((0, sign, 0))
            if disc.data.polygons[0].normal.dot(normal) < 0:
                disc.data.polygons[0].flip()
    return obj


# ---------------------------------------------------------------- HQ parts (plan table)

def desk(loc, width, body_key="WoodWarmShade", top_key="WoodWarm"):
    """Drawer desk 0.9 deep (CM2-13D): top_key top at loc z + 3.2 on a left pedestal with three
    drawer fronts, a right side panel and a back modesty panel (body_key); loc = floor point under
    its centre. Returns the desk-top centre point (x0, y0, T)."""
    x, y, z = loc
    K.box("Desk", top_key, (width, 0.9, 0.2), (x, y, z + 3.1), bevel=0.04)
    px = x - width / 2.0 + 0.75
    K.box("Desk", body_key, (1.3, 0.8, 3.0), (px, y, z + 1.5))
    for dz in (0.55, 1.5, 2.45):
        K.box("Desk", top_key, (1.1, 0.05, 0.8), (px, y - 0.43, z + dz))
    K.box("Desk", body_key, (0.15, 0.8, 3.0), (x + width / 2.0 - 0.2, y, z + 1.5))
    K.box("Desk", body_key, (width - 0.3, 0.1, 1.6), (x, y + 0.3, z + 2.2))
    return (x, y, z + 3.2)


def computer(loc, body_key="MetalDark"):
    """Monitor 1.4 x 0.2 x 1.0 on a stand plus keyboard (body_key), screen 1.2 x 0.8 facing -Y
    (LightWarm); loc = desk-top point under the monitor."""
    x, y, z = loc
    K.box("Computer", body_key, (0.6, 0.4, 0.06), (x, y + 0.15, z + 0.03))
    K.box("Computer", body_key, (0.16, 0.16, 0.5), (x, y + 0.15, z + 0.3))
    K.box("Computer", body_key, (1.4, 0.2, 1.0), (x, y + 0.1, z + 1.0), bevel=0.04)
    K.box("Computer", "LightWarm", (1.2, 0.04, 0.8), (x, y - 0.01, z + 1.0))
    K.box("Computer", body_key, (1.1, 0.35, 0.06), (x, y - 0.3, z + 0.03))


def chair(loc, seat_key, frame_key, angle=20):
    """Chair facing +Y (the desk), turned by angle degrees about Z; loc = floor point under the
    seat. Seat 1.2 x 1.2 at floor + 1.5 (seat_key), four legs and a back (frame_key)."""
    x, y, z = loc
    a = math.radians(angle)

    def at(dx, dy, h):
        return (x + dx * math.cos(a) - dy * math.sin(a), y + dx * math.sin(a) + dy * math.cos(a), z + h)

    rot = (0, 0, angle)
    K.box("Chair", seat_key, (1.2, 1.2, 0.2), at(0, 0, 1.5), rot=rot)
    for dx in (-0.5, 0.5):
        for dy in (-0.5, 0.5):
            K.box("Chair", frame_key, (0.15, 0.15, 1.4), at(dx, dy, 0.7), rot=rot)
    K.box("Chair", frame_key, (1.2, 0.15, 1.4), at(0, -0.55, 2.3), rot=rot)


def stool(loc, seat_key, leg_key):
    """Round stool: 8-sided seat r 0.55 at floor + 1.6 (seat_key) on three legs (leg_key)."""
    x, y, z = loc
    K.cylinder("Stool", seat_key, 0.55, 0.2, (x, y, z + 1.6), verts=8)
    for deg in (90, 210, 330):
        a = math.radians(deg)
        K.box("Stool", leg_key, (0.12, 0.12, 1.5), (x + 0.4 * math.cos(a), y + 0.4 * math.sin(a), z + 0.75))


def desk_props(top, width, cx, keys):
    """Mouse, mug, two papers, desk lamp (LightWarm shade) and a small potted tree on the desk top
    (x0, y0, T); cx = monitor x; keys = palette keys for mouse, mug, paper, lamp, pot."""
    x0, y0, t = top
    K.box("DeskProps", keys["mouse"], (0.18, 0.28, 0.08), (cx + 0.8, y0 - 0.3, t + 0.04))
    mx, my = cx + 1.2, y0 - 0.2
    K.cylinder("DeskProps", keys["mug"], 0.15, 0.3, (mx, my, t + 0.15), verts=6)
    K.box("DeskProps", keys["mug"], (0.08, 0.06, 0.18), (mx + 0.19, my, t + 0.15))
    px, py = cx + 1.95, y0 - 0.05
    K.box("DeskProps", keys["paper"], (0.55, 0.75, 0.02), (px, py, t + 0.01))
    K.box("DeskProps", keys["paper"], (0.55, 0.75, 0.02), (px + 0.05, py - 0.03, t + 0.03), rot=(0, 0, 8))
    lx, ly = x0 - width / 2.0 + 0.45, y0 + 0.15
    K.cylinder("DeskProps", keys["lamp"], 0.25, 0.08, (lx, ly, t + 0.04), verts=6)
    K.box("DeskProps", keys["lamp"], (0.08, 0.08, 1.0), (lx, ly, t + 0.58))
    K.cone("DeskProps", "LightWarm", 0.35, 0.12, 0.35, (lx, ly, t + 1.2), verts=6)
    tx, ty = x0 + width / 2.0 - 0.25, y0 + 0.15
    K.cylinder("DeskProps", keys["pot"], 0.18, 0.25, (tx, ty, t + 0.125), verts=6)
    K.cone("DeskProps", "NeedleGreen", 0.22, 0.0, 0.6, (tx, ty, t + 0.55), verts=6)


def radio(loc, body_key):
    """Radio box 1.0 x 0.5 x 0.6 in body_key with a LightWarm dial; loc = its foot point."""
    x, y, z = loc
    K.box("Radio", body_key, (1.0, 0.5, 0.6), (x, y, z + 0.3), bevel=0.06)
    K.box("Radio", "LightWarm", (0.45, 0.04, 0.18), (x - 0.15, y - 0.26, z + 0.38))
    K.box("Radio", body_key, (0.06, 0.06, 0.5), (x + 0.35, y + 0.12, z + 0.85))  # antenna


def bow(loc, key, size=0.7, facing="-Y"):
    """Ribbon bow of two small prisms meeting at loc (loops point left and right)."""
    w = size / 2.0
    for side in (-1, 1):
        if facing in ("-Y", "Y"):
            c = (loc[0] + side * w / 2.0, loc[1], loc[2])
            K.prism("Bows", key, size * 0.75, 0.16, w, c, rot=(0, -side * 90, 0))
        else:
            c = (loc[0], loc[1] + side * w / 2.0, loc[2])
            K.prism("Bows", key, size * 0.75, 0.16, w, c, rot=(0, -side * 90, 90))


def chain_points(start, end, spacing, sag):
    a, b = Vector(start), Vector(end)
    count = max(2, int(round((b - a).length / spacing)) + 1)
    points = []
    for index in range(count):
        t = index / (count - 1)
        p = a.lerp(b, t)
        p.z -= sag * 4.0 * t * (1.0 - t)
        points.append(p)
    return points


def garland(start, end, bows, bow_key, sag=0.5, spacing=0.45, radius=0.3, facing="-Y", bow_size=0.7):
    """Sagging chain of K.ball detail 0 (NeedleGreen) from start to end; `bows` bows in bow_key
    spread along it (None = no bows). Returns the chain points."""
    points = chain_points(start, end, spacing, sag)
    for p in points:
        K.ball("Garland", "NeedleGreen", radius, tuple(p), detail=0)
    if bow_key and bows:
        for index in range(bows):
            t = (index + 0.5) / bows
            p = Vector(start).lerp(Vector(end), t)
            p.z -= sag * 4.0 * t * (1.0 - t)
            off = Vector((0, -radius - 0.05, 0)) if facing == "-Y" else Vector((radius + 0.05, 0, 0)) \
                if facing == "X" else Vector((-radius - 0.05, 0, 0))
            bow(tuple(p + off), bow_key, bow_size, facing)
    return points


def baubles(points, key, radius=0.18, every=6, drop=0.35):
    """Small balls hanging under every n-th chain point (K.ball detail 0)."""
    for index in range(every // 2, len(points), every):
        p = points[index]
        K.ball("Baubles", key, radius, (p.x, p.y, p.z - drop), detail=0)


def lantern(loc, frame_key):
    """Lantern: frame 0.5 x 0.5 x 0.8 in frame_key (cap, base, crossed bars, hanger) around a
    LightWarm core 0.3 cube; loc = centre."""
    x, y, z = loc
    K.box("Lantern", frame_key, (0.62, 0.62, 0.14), (x, y, z + 0.4))
    K.box("Lantern", frame_key, (0.5, 0.5, 0.1), (x, y, z - 0.38))
    K.box("Lantern", frame_key, (0.5, 0.06, 0.7), (x, y, z))
    K.box("Lantern", frame_key, (0.06, 0.5, 0.7), (x, y, z))
    K.box("Lantern", "LightWarm", (0.34, 0.34, 0.6), (x, y, z))
    K.box("Lantern", frame_key, (0.06, 0.06, 0.3), (x, y, z + 0.6))


def counter(x0, x1, y, floor_z, bows, bow_key):
    """Front counter from x0 to x1, 1.2 deep, centred on y, top at floor_z + 3.6: WoodWarm planks
    (jitter 0.12), WoodWarmShade top board, `bows` bows on the -Y face. Returns the top z."""
    length, cx = x1 - x0, (x0 + x1) / 2.0
    top = floor_z + 3.6
    body = top - 0.2 - floor_z
    count = 4
    h = body / count
    K.planks("Counter", "WoodWarm", count, (length - 0.2, 1.1, h - 0.06), (cx, y, floor_z + h / 2.0),
             (0, 0, h), bevel=0.03, jitter=0.12)
    K.box("Counter", "WoodWarmShade", (length, 1.4, 0.2), (cx, y - 0.05, top - 0.1), bevel=0.05)
    for x in (x0 + 0.25, x1 - 0.25):
        K.box("Counter", "WoodWarmShade", (0.4, 1.2, body), (x, y - 0.02, floor_z + body / 2.0))
    if bow_key and bows:
        for index in range(bows):
            x = x0 + length * (index + 0.5) / bows
            bow((x, y - 0.66, top - 0.85), bow_key, 1.1)
    return top


def star(loc, size, key, facing="-Y", depth=0.2):
    """Flat 5-point star (size = tip-to-tip across) facing -Y; loc = centre."""
    r_out, r_in = size / 2.0, size / 2.0 * 0.45
    ring = []
    for index in range(10):
        ang = math.radians(90 + 36 * index)
        r = r_out if index % 2 == 0 else r_in
        ring.append((loc[0] + r * math.cos(ang), loc[2] + r * math.sin(ang)))
    front = [(u, loc[1] - depth / 2.0, v) for u, v in ring]
    back = [(u, loc[1] + depth / 2.0, v) for u, v in ring]
    verts = [(loc[0], loc[1] - depth / 2.0 - 0.12, loc[2])] + front + back + [(loc[0], loc[1] + depth / 2.0, loc[2])]
    faces = []
    for index in range(10):
        a, b = 1 + index, 1 + (index + 1) % 10
        faces.append((0, a, b))
        faces.append((21, 11 + (index + 1) % 10, 11 + index))
        faces.append((a, 11 + index, 11 + (index + 1) % 10, b))
    return mesh("Star", key, verts, faces)


def gable_snow(span, depth, height, base_z, overhang, cover=0.55, segments=6, thick=0.3):
    """Snow on the upper part of a K.gable_roof (call it with snow=False): one slab per side from
    the ridge down to `cover` of the slope, with a soft scalloped lower edge."""
    run = span / 2.0 + overhang
    pitch = height / (span / 2.0)
    half = depth / 2.0 + overhang - 0.12
    ridge = base_z + height
    for side in (-1, 1):
        ys = [-half + 2 * half * k / segments for k in range(segments + 1)]
        reach = [run * (cover + K._rng.uniform(-0.03, 0.05)) for _ in ys]
        reach[0] = reach[-1] = run * cover
        top_r = [(side * 0.0, y, ridge + 0.02 + thick) for y in ys]
        top_l = [(side * u, y, ridge - u * pitch + 0.02 + thick) for u, y in zip(reach, ys)]
        n = len(ys)
        pts = top_r + top_l
        verts = pts + [(p[0], p[1], p[2] - thick) for p in pts]
        b = 2 * n
        faces = []
        for k in range(n - 1):
            faces.append((k, k + 1, n + k + 1, n + k))  # top
            faces.append((b + k, b + n + k, b + n + k + 1, b + k + 1))  # bottom
            faces.append((n + k, n + k + 1, b + n + k + 1, b + n + k))  # lower edge
            faces.append((k + 1, k, b + k, b + k + 1))  # ridge edge
        faces.append((0, n, b + n, b))
        faces.append((n - 1, b + n - 1, b + 2 * n - 1, 2 * n - 1))
        mesh("Snow", "SnowWhite", verts, faces)


# ---------------------------------------------------------------- radio on its shelf (CM2-HQART1..4)

def retro_radio(loc, case_key="WoodWarm", trim_key="WoodWarmShade"):
    """Retro table radio, foot = loc, front -Y: case 1.1 x 0.55 x 0.75 (case_key, bevel 0.08) under an
    arched top (8-sided cylinder along X, r 0.38, top at foot + 1.13, set 0.1 back so the front stays
    flat); MetalDark grille with 4 trim_key slats on the left, LightWarm dial and 2 GoldAccent knobs on
    the right. No antenna."""
    x, y, z = loc
    K.box("Radio", case_key, (1.1, 0.55, 0.75), (x, y, z + 0.375), bevel=0.08)
    K.cylinder("Radio", case_key, 0.38, 1.04, (x, y + 0.1, z + 0.75), rot=(0, 90, 0), verts=8)
    K.box("Radio", trim_key, (1.12, 0.05, 0.06), (x, y - 0.27, z + 0.74))
    front = y - 0.285
    K.box("Radio", "MetalDark", (0.46, 0.04, 0.5), (x - 0.24, front, z + 0.36))
    for k in range(4):
        K.box("Radio", trim_key, (0.05, 0.04, 0.46), (x - 0.4 + 0.107 * k, front - 0.02, z + 0.36))
    K.box("Radio", "LightWarm", (0.3, 0.04, 0.16), (x + 0.26, front, z + 0.52))
    for dx in (0.16, 0.36):
        K.cylinder("Radio", "GoldAccent", 0.07, 0.08, (x + dx, front - 0.02, z + 0.22), rot=(90, 0, 0), verts=6)


def radio_shelf(x, y_back, z, width=1.4, key="WoodWarmShade"):
    """Small wall shelf standing on the desk top z with its back face at y_back: back board width x 0.08
    x 1.6, two sides 0.1 x 0.8 x 1.5, a shelf board at z + 1.4 carrying 2 books (RoofRed, GoldAccent)."""
    yc = y_back - 0.4
    K.box("RadioShelf", key, (width, 0.08, 1.6), (x, y_back - 0.04, z + 0.8))
    for sx in (-1, 1):
        K.box("RadioShelf", key, (0.1, 0.8, 1.5), (x + sx * (width / 2.0 - 0.05), yc, z + 0.75))
    K.box("RadioShelf", key, (width, 0.8, 0.1), (x, yc, z + 1.45), bevel=0.03)
    K.box("RadioShelf", "RoofRed", (0.16, 0.5, 0.56), (x - 0.38, yc, z + 1.78))
    K.box("RadioShelf", "GoldAccent", (0.14, 0.5, 0.48), (x - 0.2, yc, z + 1.74), rot=(0, 10, 0))
