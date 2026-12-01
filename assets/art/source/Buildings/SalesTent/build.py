"""Sales Tent (CM2-HQART1, HQ tier 1): a festive market tent, the humble start of the row: plank deck,
four poles on footings with an eave-beam frame and knee braces, a pyramid canopy of eight red and cream
gores folded at their middle, ridge snow, a finial with a gold star, a scalloped valance under a gold
cord, string lights, a back wall of folded cloth panels, a blank hanging sign over the counter, a crate
stack with saplings, the counter, and the desk with the retro radio on its shelf. No walls, no shingles.

blender -b --factory-startup --python assets/art/source/Buildings/SalesTent/build.py -- --out assets/art/source/Buildings/SalesTent/model.blend
"""

import math
import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Buildings"]
import cm2_kit as K, hq_common as H  # noqa: E401, E402

FLOOR = 0.4
EAVE_X, EAVE_Y, EAVE_Z, APEX_Z, CLOTH = 9.7, 6.7, 7.5, 9.8, 0.15
FOLD = 0.2  # each gore dips this far at the middle of its eave edge


def scallop(part, key, p0, p1, depth, segments=5):
    """Half-disc flap hanging from the straight edge p0-p1, seen from both sides."""
    mid = tuple((a + b) / 2.0 for a, b in zip(p0, p1))
    u = tuple(a - m for a, m in zip(p0, mid))
    verts = [mid]
    for k in range(segments + 1):
        th = math.pi * k / segments
        verts.append((mid[0] + u[0] * math.cos(th), mid[1] + u[1] * math.cos(th),
                      mid[2] + u[2] * math.cos(th) - depth * math.sin(th)))
    faces = []
    for k in range(segments):
        faces += [(0, k + 1, k + 2), (0, k + 2, k + 1)]
    H.mesh(part, key, verts, faces, recalc=False)


def canopy():
    apex = (0.0, 0.0, APEX_Z)
    c = [(-EAVE_X, -EAVE_Y), (EAVE_X, -EAVE_Y), (EAVE_X, EAVE_Y), (-EAVE_X, EAVE_Y)]
    gores = []
    for index in range(4):
        a, b = c[index], c[(index + 1) % 4]
        m = ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
        gores += [(a, m), (m, b)]
    ray = {}  # snow reach per seam, shared by the two gores that meet there
    for index, (p, q) in enumerate(gores):
        key = "RoofRed" if index % 2 == 0 else "FabricCream"
        pe, qe = (p[0], p[1], EAVE_Z), (q[0], q[1], EAVE_Z)
        f = ((p[0] + q[0]) / 2.0, (p[1] + q[1]) / 2.0, EAVE_Z - FOLD)
        H.slab("Canopy", key, [apex, pe, f], CLOTH)
        H.slab("Canopy", key, [apex, f, qe], CLOTH)
        # snow on the upper ~45 % of the gore, its lower edge bulging into two soft drips
        fp = ray.setdefault(p, 0.43 + K._rng.uniform(-0.03, 0.03))
        fq = ray.setdefault(q, 0.43 + K._rng.uniform(-0.03, 0.03))
        s = [(0.0, 0.0, APEX_Z + 0.22)]
        for t, fr in ((0.0, fp), (0.33, None), (0.67, None), (1.0, fq)):
            if fr is None:
                fr = fp + (fq - fp) * t + K._rng.uniform(0.04, 0.09)
            x, y = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            s.append((x * fr, y * fr, APEX_Z + (EAVE_Z - APEX_Z) * fr + 0.2))
        H.slab("Snow", "SnowWhite", s, 0.22)
    # scalloped valance: half-disc flaps about 1.2 wide hanging 0.6 under the eave
    z = EAVE_Z - CLOTH
    count = 0
    for index in range(4):
        a, b = c[index], c[(index + 1) % 4]
        length = abs(b[0] - a[0]) + abs(b[1] - a[1])
        n = max(1, round(length / 1.2))
        nx, ny = (0, -1) if index == 0 else (1, 0) if index == 1 else (0, 1) if index == 2 else (-1, 0)
        for k in range(n):
            t0, t1 = k / n, (k + 1) / n
            p0 = (a[0] + (b[0] - a[0]) * t0 + nx * 0.03, a[1] + (b[1] - a[1]) * t0 + ny * 0.03, z)
            p1 = (a[0] + (b[0] - a[0]) * t1 + nx * 0.03, a[1] + (b[1] - a[1]) * t1 + ny * 0.03, z)
            scallop("Valance", "RoofRedShade" if count % 2 == 0 else "FabricCreamShade", p0, p1, 0.6)
            count += 1
    # gold cord along the valance top; the back run sits on the inner face and the side runs end at
    # y +-6.73, so the depth stays within the frozen 13.75 limit (front edge = string lights)
    cz = EAVE_Z - CLOTH - 0.05
    K.box("Cord", "GoldAccent", (19.5, 0.06, 0.1), (0, -6.76, cz))
    K.box("Cord", "GoldAccent", (19.5, 0.06, 0.1), (0, 6.70, cz))
    for sx in (-1, 1):
        K.box("Cord", "GoldAccent", (0.06, 13.46, 0.1), (sx * 9.76, 0, cz))


def frame():
    """Eave beams on the pole tops, knee braces in the front and back frames, footings, finial."""
    for y in (-5.6, 5.6):
        K.box("Beams", "WoodWarm", (17.7, 0.3, 0.3), (0, y, 7.45), bevel=0.04)
    for x in (-8.6, 8.6):  # 0.1 lower than the front/back beams so they stay under the side-gore folds
        K.box("Beams", "WoodWarm", (0.3, 11.7, 0.3), (x, 0, 7.35), bevel=0.04)
    for y in (-5.6, 5.6):
        K.box("Braces", "WoodWarm", (0.2, 0.2, 1.41), (-8.1, y, 6.8), rot=(0, 45, 0))
        K.box("Braces", "WoodWarm", (0.2, 0.2, 1.41), (8.1, y, 6.8), rot=(0, -45, 0))
    for x in (-8.6, 8.6):
        for y in (-5.6, 5.6):
            K.box("Footings", "WoodWarmShade", (0.8, 0.8, 0.3), (x, y, FLOOR + 0.15), bevel=0.04)
    K.box("Finial", "WoodWarm", (0.2, 0.2, 1.2), (0, 0, 10.5))
    H.star((0, 0, 11.4), 0.9, "GoldAccent")


def back_wall():
    """Eight cloth panels turned +-3 degrees in turn (folds) under the wooden top rail."""
    for i in range(8):
        x = -8.5 + 2.125 * (i + 0.5)
        key = "FabricCream" if i % 2 == 0 else "FabricCreamShade"
        K.box("BackWall", key, (2.15, 0.2, 5.0), (x, 5.6, FLOOR + 2.5), rot=(0, 0, 3 if i % 2 == 0 else -3),
              bevel=0.04)
    K.box("BackWall", "WoodWarm", (17.2, 0.3, 0.25), (0, 5.6, FLOOR + 5.05), bevel=0.04)


def sign():
    """Blank WoodWarm board with a RoofRed frame, hanging from the front eave beam over the counter."""
    x, y, z = -1.6, -5.75, 6.6
    K.box("Sign", "WoodWarm", (3.0, 0.1, 0.9), (x, y, z), bevel=0.03)
    fy = -5.82
    for dz in (-0.4, 0.4):
        K.box("Sign", "RoofRed", (3.0, 0.04, 0.1), (x, fy, z + dz))
    for dx in (-1.45, 1.45):
        K.box("Sign", "RoofRed", (0.1, 0.04, 0.7), (x + dx, fy, z))
    for hx in (-2.8, -0.4):
        K.box("Sign", "MetalDark", (0.06, 0.06, 0.25), (hx, -5.72, 7.175))  # touches the board back


def crate(loc, size, rot_z):
    """WoodWarm crate standing on loc with two WoodWarmShade bands at 1/4 and 3/4 of its height."""
    x, y, z = loc
    K.box("Crates", "WoodWarm", (size, size, size), (x, y, z + size / 2.0), rot=(0, 0, rot_z), bevel=0.04)
    for t in (0.25, 0.75):
        K.box("Crates", "WoodWarmShade", (size + 0.06, size + 0.06, 0.12), (x, y, z + size * t), rot=(0, 0, rot_z))


def crate_stack():
    """Left inside behind the counter end, no colliders: two crates on the deck, a third on top with
    three saplings."""
    crate((-7.6, -3.6, FLOOR), 1.4, 0)
    crate((-7.7, -2.0, FLOOR), 1.2, 8)
    crate((-7.6, -3.6, FLOOR + 1.4), 1.0, -12)
    for dx, dy in ((-0.25, 0.0), (0.25, 0.0), (0.0, 0.25)):
        K.cone("Saplings", "NeedleGreen", 0.28, 0.0, 0.9, (-7.6 + dx, -3.6 + dy, FLOOR + 2.4 + 0.45), verts=6)


def build():
    K.seed(131)
    # plank deck 18 x 12 x 0.4
    K.planks("Deck", "WoodWarmShade", 8, (18.0, 1.44, FLOOR), (0, -5.25, FLOOR / 2.0), (0, 1.5, 0),
             bevel=0.03, jitter=0.1)
    # poles, frame and canopy
    for x in (-8.6, 8.6):
        for y in (-5.6, 5.6):
            K.post("Poles", "WoodWarm", 7.25, (x, y, FLOOR), width=0.5)
    frame()
    canopy()
    back_wall()
    sign()
    crate_stack()
    # counter (opening x 4.4..8.4 = entrance), desk, computer, radio on its shelf
    H.counter(-7.6, 4.4, -5.2, FLOOR, 3, "RoofRed")
    top = H.desk((0, 4.6, FLOOR), 7)
    H.computer((-1.2, top[1], top[2]))
    H.stool((-1.2 + 2.2, top[1] - 1.4, FLOOR), "RoofRed", "WoodWarm")
    H.desk_props(top, 7, -1.2, dict(mouse="MetalDark", mug="RoofRed", paper="FabricCream", lamp="MetalDark",
                                    pot="RoofRed"))
    H.radio_shelf(2.0, 5.1, top[2])
    H.retro_radio((2.0, 4.6, top[2]))
    # string lights on the front eave and both sides
    K.string_lights((-EAVE_X, -6.82, 7.3), (EAVE_X, -6.82, 7.3), 11, sag=0.5, radius=0.22)
    for x in (-9.72, 9.72):
        K.string_lights((x, -EAVE_Y, 7.3), (x, EAVE_Y, 7.3), 9, sag=0.5, radius=0.22)
    # pipeline objects
    K.collider("Deck", (18.0, 12.0, FLOOR), (0, 0, FLOOR / 2.0))
    for index, (x, y) in enumerate(((-8.6, -5.6), (8.6, -5.6), (-8.6, 5.6), (8.6, 5.6))):
        K.collider("Pole%d" % (index + 1), (0.5, 0.5, 7.25), (x, y, FLOOR + 3.625))
    K.collider("BackWall", (17.0, 0.3, 5.2), (0, 5.6, FLOOR + 2.6))
    K.collider("Counter", (12.0, 1.4, 3.6), (-1.6, -5.25, FLOOR + 1.8))
    K.collider("Desk", (6.0, 0.9, 3.2), (0, 4.6, FLOOR + 1.6))
    K.attachment("Entrance", (6.4, -6.0, 0))
    K.attachment("Computer", (-1.2, top[1] - 0.3, top[2]))
    K.attachment("Radio", (2.0, 4.6, top[2]))
    K.attachment("WarmLight", (0, 0, 7.0))


K.run(build, tier="H")
