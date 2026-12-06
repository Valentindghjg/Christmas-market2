"""Mountain Chalet (CM2-HQART4, HQ tier 4): a small, warm log cabin with a stone foundation, crossed log
corners, a snowy red gable roof with icicles, a stone chimney, a covered porch with steps, railing,
lanterns and garland, a wreath on the open plank door (CM2-HQDOOR) and a lived-in interior seen through
the front windows.

blender -b --factory-startup --python assets/art/source/Buildings/MountainChalet/build.py -- --out assets/art/source/Buildings/MountainChalet/model.blend

Frozen gameplay values (plan docs/plans/CM2-HQART4.md): COL_Balcony, COL_Sill (CM2-HOTFIX2: COL_Body became hollow wall colliders) and the Entrance,
Computer and Radio attachments are identical to version 3.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Buildings"]
import cm2_kit as K, hq_common as H  # noqa: E401, E402
from mathutils import Matrix  # noqa: E402

BX, BY = 13.0, 9.0  # body half sizes (26 x 18)
EAVE, RIDGE, ROOF_OVER, ROOF_T = 13.0, 19.0, 2.45, 0.5  # 2.5 - 0.05: X stays within 31.225
PITCH = (RIDGE - EAVE) / BX
LOG_R = 0.5
LOG_W = LOG_R * math.cos(math.radians(30))  # half width of a six-sided log (flat outer face)
FOUND = 1.2  # top of the stone foundation and of the porch deck
FRONT_Z0, SIDE_Z0, COURSE = 1.65, 2.1, 0.9
CORNER = 0.9  # crossed log ends stick out this far
JAMB = 0.3
WINDOW = (-3.5, 8.5, 3.6, 7.1)  # v3 sales window: only the Sill collider still uses it
DOOR = (-10.5, -6.5, 1.2, 8.2)
BALCONY_D = 1.8
# CM2-HQDOOR: the leaf (planks, braces, handle, wreath) swings 90 degrees inward on the left jamb
LEAF_PIVOT, LEAF_SHIFT, LEAF_TURN, LEAF_Z0 = (-10.5, -8.65), (0.0, 0.6, 0.0), 90, 0.1

# openings per wall: (t0, t1, z0, z1); t runs along the wall (x on front/back, y on the sides)
FRONT_OPEN = [DOOR, (-3.0, 1.5, 3.6, 7.0), (3.5, 8.0, 3.6, 7.0)]
BACK_OPEN = [(4.5, 7.5, 4.0, 7.5)]
SIDE_OPEN = [(-5.0, -2.0, 4.0, 7.5), (2.0, 5.0, 4.0, 7.5)]


# ---------------------------------------------------------------- wall frame helpers

def wall_point(wall, t, n, z):
    """Point on a wall: t along it, n outward from its outer face, z up."""
    if wall == "F":
        return (t, -BY - n, z)
    if wall == "B":
        return (t, BY + n, z)
    if wall == "L":
        return (-BX - n, t, z)
    return (BX + n, t, z)


def wall_box(part, key, wall, t, n, z, st, sn, sz, bevel=0.0):
    size = (st, sn, sz) if wall in ("F", "B") else (sn, st, sz)
    return K.box(part, key, size, wall_point(wall, t, n, z), bevel=bevel)


def course_cuts(zc, openings):
    """Openings a log course at height zc crosses; the cut is widened by the jamb width."""
    cuts = []
    for t0, t1, z0, z1 in openings:
        if min(zc + LOG_R, z1) - max(zc - LOG_R, z0) > 0.1:
            cuts.append((t0 - JAMB, t1 + JAMB))
    return sorted(cuts)


def log_wall(wall, z0, courses, openings, t_half):
    """Courses of six-sided logs; outer face on the body box, ends crossed out by CORNER, split at openings."""
    axis = "X" if wall in ("F", "B") else "Y"
    for k in range(courses):
        zc = z0 + COURSE * k
        ext = CORNER
        if axis == "X":  # the ends under the side eaves stay below the roof slab
            ext = min(CORNER, max(0.0, (RIDGE - zc - LOG_R - 0.1) / PITCH - BX))
        t_lo, t_hi = -t_half - ext, t_half + ext
        key = "BarkBrownShade" if K._rng.random() < 0.22 else "BarkBrown"
        pos = wall_point(wall, 0.0, -LOG_W, zc)
        fixed = pos[1] if axis == "X" else pos[0]
        start = t_lo
        segments = []
        for a, b in course_cuts(zc, openings):
            segments.append((start, a))
            start = b
        segments.append((start, t_hi))
        for a, b in segments:
            H.log("Logs", key, axis, a, b, (fixed, zc), LOG_R, cap_key="WoodWarm", sides=6,
                  ends=(a == t_lo, b == t_hi))


def casing(wall, opening, z_first, bevel=0.0, key="WoodWarmShade"):
    """Jambs, head and sill fill of one opening, through the whole wall and 0.08 proud of it."""
    t0, t1, z0, z1 = opening
    cut = [z_first + COURSE * k for k in range(16)]
    cut = [zc for zc in cut if min(zc + LOG_R, z1) - max(zc - LOG_R, z0) > 0.1]
    bottom, top = min(cut) - LOG_R - 0.15, max(cut) + LOG_R + 0.15
    depth, n = 2 * LOG_W + 0.16, 0.08 - (2 * LOG_W + 0.16) / 2.0
    for t in (t0 - JAMB / 2.0, t1 + JAMB / 2.0):
        wall_box("Casing", key, wall, t, n, (bottom + top) / 2.0, JAMB, depth, top - bottom, bevel)
    wall_box("Casing", key, wall, (t0 + t1) / 2.0, n, (z1 + top) / 2.0, t1 - t0, depth, top - z1, bevel)
    if z0 - bottom > 0.08:
        wall_box("Casing", key, wall, (t0 + t1) / 2.0, n, (z0 + bottom) / 2.0, t1 - t0, depth, z0 - bottom, bevel)


def shutter(wall, t, z0, z1, width):
    """RoofRed board shutter with two RoofRedShade battens, standing open on the wall."""
    wall_box("Shutter", "RoofRed", wall, t, 0.1, (z0 + z1) / 2.0, width, 0.1, z1 - z0)
    wall_box("Shutter", "RoofRedShade", wall, t, 0.18, (z0 + z1) / 2.0, width - 0.1, 0.06, 0.3)


def glow_window(wall, opening, z_first):
    """Closed window: LightWarm pane, casing frame, cross mullion, two shutters, sill with snow."""
    t0, t1, z0, z1 = opening
    tc, zc, w, h = (t0 + t1) / 2.0, (z0 + z1) / 2.0, t1 - t0, z1 - z0
    casing(wall, opening, z_first)
    wall_box("Pane", "LightWarm", wall, tc, -0.3, zc, w, 0.1, h)
    wall_box("Mullion", "WoodWarmShade", wall, tc, -0.18, zc, 0.18, 0.14, h)
    wall_box("Mullion", "WoodWarmShade", wall, tc, -0.18, zc + 0.2, w, 0.14, 0.18)
    sw = 1.25
    for t in (t0 - JAMB - sw / 2.0 - 0.05, t1 + JAMB + sw / 2.0 + 0.05):
        shutter(wall, t, z0 - 0.15, z1 + 0.15, sw)
    wall_box("Sill", "WoodWarm", wall, tc, 0.25, z0 - 0.1, w + 2 * JAMB + 0.3, 0.5, 0.16)
    p = wall_point(wall, tc, 0.27, z0 - 0.02)
    size = (w + 2 * JAMB + 0.1, 0.42, 0.2) if wall in ("F", "B") else (0.42, w + 2 * JAMB + 0.1, 0.2)
    K.snow_cap(size, p)


# ---------------------------------------------------------------- shell

def foundation_and_floor():
    for sy in (-1, 1):  # the front strip hides under the porch deck
        K.box("Stone", "StoneGray", (2 * BX + 0.2, 1.1, FOUND), (0, sy * (BY - 0.45), FOUND / 2.0),
              bevel=0.08 if sy > 0 else 0.0)
    for sx in (-1, 1):
        K.box("Stone", "StoneGray", (1.1, 2 * BY - 2.0, FOUND), (sx * (BX - 0.45), 0, FOUND / 2.0), bevel=0.08)
    # darker stones set into the visible side and back faces, two staggered rows
    for z, side_ts, back_ts in ((0.33, (-6.5, 1.0, 6.8), (-9.5, -2.0, 5.5)), (0.87, (-3.0, 4.2), (-6.0, 1.8, 9.2))):
        for t in side_ts:
            w = 1.3 + K._rng.uniform(-0.2, 0.4)
            for sx in (-1, 1):
                K.box("Stone", "StoneGrayShade", (0.12, w, 0.42), (sx * (BX + 0.1), t, z))
        for t in back_ts:
            w = 1.3 + K._rng.uniform(-0.2, 0.4)
            K.box("Stone", "StoneGrayShade", (w, 0.12, 0.42), (t, BY + 0.1, z))
    # plank floor z 0..0.06, two alternating tones
    count = 6
    pitch = (2 * BY - 1.9) / count
    for k in range(count):
        key = "WoodWarmShade" if k % 2 == 0 else "BarkBrown"
        K.box("Floor", key, (2 * BX - 1.9, pitch, 0.06), (0, -BY + 0.95 + pitch * (k + 0.5), 0.03))


def walls():
    log_wall("F", FRONT_Z0, 13, FRONT_OPEN, BX)
    log_wall("B", FRONT_Z0, 13, BACK_OPEN, BX)
    for wall in ("L", "R"):
        log_wall(wall, SIDE_Z0, 12, SIDE_OPEN, BY)
        # sill plate under the first side course and top plate up to the eave
        wall_box("Plates", "WoodWarmShade", wall, 0, -LOG_W, (FOUND + SIDE_Z0 - 0.2) / 2.0,
                 2 * BY, 2 * LOG_W, SIDE_Z0 - 0.2 - FOUND)
        wall_box("Plates", "WoodWarmShade", wall, 0, -LOG_W - 0.05, 12.675, 2 * BY, 2 * LOG_W + 0.1, 0.55)
    # windows: front A and B open (no pane), the rest glowing
    for opening in FRONT_OPEN[1:]:
        t0, t1, z0, z1 = opening
        casing("F", opening, FRONT_Z0)
        tc, zc = (t0 + t1) / 2.0, (z0 + z1) / 2.0
        wall_box("Mullion", "WoodWarmShade", "F", tc, -0.72, zc, 0.13, 0.13, z1 - z0)
        wall_box("Mullion", "WoodWarmShade", "F", tc, -0.72, z0 + 2.45, t1 - t0, 0.13, 0.13)
    sw = 1.2
    shutter("F", FRONT_OPEN[1][0] - JAMB - sw / 2.0 - 0.05, 3.45, 7.15, sw)
    shutter("F", FRONT_OPEN[2][1] + JAMB + sw / 2.0 + 0.05, 3.45, 7.15, sw)
    K.box("Sill", "WoodWarm", (WINDOW[1] - WINDOW[0] + 0.8, 1.0, 0.3),
          ((WINDOW[0] + WINDOW[1]) / 2.0, -BY - 0.4, WINDOW[2] - 0.15), bevel=0.04)
    for wall in ("L", "R"):
        for opening in SIDE_OPEN:
            glow_window(wall, opening, SIDE_Z0)
    glow_window("B", BACK_OPEN[0], FRONT_Z0)


def door():
    d0, d1, z0, z1 = DOOR
    casing("F", DOOR, FRONT_Z0)
    m = K.mark()
    K.planks("Door", "WoodWarm", 5, (0.76, 0.2, z1 - LEAF_Z0), (d0 + 0.4, -BY + 0.25, (LEAF_Z0 + z1) / 2.0),
             (0.8, 0, 0), bevel=0.0, jitter=0.04)
    for z in (z0 + 1.1, z1 - 0.7):
        K.box("Door", "WoodWarmShade", (d1 - d0 - 0.4, 0.14, 0.42), ((d0 + d1) / 2.0, -BY + 0.08, z))
    run, rise = d1 - d0 - 0.9, (z1 - 0.7) - (z0 + 1.1)
    K.box("Door", "WoodWarmShade", (math.hypot(run, rise), 0.12, 0.36), ((d0 + d1) / 2.0, -BY + 0.1,
          (z0 + z1 + 0.4) / 2.0), rot=(0, -math.degrees(math.atan2(rise, run)), 0))
    K.box("Door", "MetalDark", (0.26, 0.05, 0.8), (d1 - 0.5, -BY - 0.02, 4.7))
    K.box("Door", "MetalDark", (0.12, 0.16, 0.5), (d1 - 0.5, -BY - 0.1, 4.6), bevel=0.03)
    # wreath: 8 green balls in a ring, gold berries, red bow at the bottom
    wx, wy, wz = -8.5, -9.35, 6.6
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        K.ball("Wreath", "NeedleGreen" if k % 2 == 0 else "NeedleGreenShade", 0.3,
               (wx + 0.55 * math.cos(a), wy, wz + 0.55 * math.sin(a)), detail=0)
    for a in (40, 150, 280):
        r = math.radians(a)
        K.box("Wreath", "GoldAccent", (0.18, 0.18, 0.18), (wx + 0.6 * math.cos(r), wy - 0.28, wz + 0.6 * math.sin(r)),
              rot=(30, 20, 45))
    H.bow((wx, wy - 0.25, wz - 0.55), "RoofRed", 0.7)
    K.turn_since(m, LEAF_PIVOT, LEAF_TURN, LEAF_SHIFT)
    # lanterns on brackets beside the door
    for x in (-11.2, -5.8):
        H.lantern((x, -BY - 0.6, 6.0), "MetalDark")
        K.box("Lantern", "MetalDark", (0.1, 0.62, 0.1), (x, -BY - 0.31, 6.78))


def gables():
    span, high = 2 * BX, RIDGE - EAVE - ROOF_T * 1.1
    for sy in (-1, 1):
        K.prism("Gable", "WoodWarm", span, 0.3, high, (0, sy * (BY - 0.15), EAVE - 0.05))
        K.box("Gable", "WoodWarmShade", (span - 1.4, 0.3, 0.3), (0, sy * (BY + 0.08), EAVE + 0.05))
        step = 1.9 if sy < 0 else 3.0
        x = -BX + 1.4
        while x < BX - 1.2:
            if not (sy < 0 and abs(x) < 1.7):
                top = RIDGE - ROOF_T * 1.1 - (abs(x) + 0.1) * PITCH - 0.05
                bottom = EAVE + 0.38
                if top - bottom > 0.4:
                    K.box("Gable", "WoodWarmShade", (0.2, 0.12, top - bottom),
                          (x, sy * (BY + 0.06), (top + bottom) / 2.0))
            x += step
    # front loft window 2 x 2 at z 15
    K.box("Loft", "LightWarm", (2.0, 0.1, 2.0), (0, -BY - 0.02, 15.0))
    for dz in (-1.1, 1.1):
        K.box("Loft", "WoodWarmShade", (2.5, 0.2, 0.25), (0, -BY - 0.1, 15.0 + dz))
    for dx in (-1.1, 1.1):
        K.box("Loft", "WoodWarmShade", (0.25, 0.2, 2.0), (dx, -BY - 0.1, 15.0))
    K.box("Loft", "WoodWarmShade", (0.16, 0.16, 2.0), (0, -BY - 0.1, 15.0))
    K.box("Loft", "WoodWarmShade", (2.0, 0.16, 0.16), (0, -BY - 0.1, 15.0))
    K.snow_cap((2.4, 0.4, 0.18), (0, -BY - 0.25, 13.99))


def roof():
    span = 2 * BX
    K.gable_roof("Roof", "RoofRed", span, 2 * BY, RIDGE - EAVE, EAVE, overhang=ROOF_OVER,
                 thickness=ROOF_T, snow=False)
    H.gable_snow(span, 2 * BY, RIDGE - EAVE, EAVE, ROOF_OVER, cover=0.8, segments=8, thick=0.45)
    half = span / 2.0 + ROOF_OVER
    ang = math.degrees(math.atan(PITCH))
    slope = math.hypot(half, half * PITCH)
    for sy in (-1, 1):  # barge boards under the gable edges, flush with the roof edge
        for sx in (-1, 1):
            K.box("Fascia", "RoofRedShade", (slope, 0.16, 0.6),
                  (sx * half / 2.0, sy * (BY + ROOF_OVER - 0.1), RIDGE - half / 2.0 * PITCH - 0.38),
                  rot=(0, sx * ang, 0))
    eave_top = RIDGE - half * PITCH
    for sx in (-1, 1):  # eave boards and icicles
        K.box("Fascia", "RoofRedShade", (0.16, 2 * (BY + ROOF_OVER) - 0.1, 0.5),
              (sx * (half - 0.2), 0, eave_top - 0.42))
        for k in range(6):
            y = -BY - 0.6 + (2 * BY + 1.2) * (k + 0.5) / 6.0 + K._rng.uniform(-0.6, 0.6)
            length = K._rng.uniform(0.8, 1.6)
            K.cone("Icicles", "SnowShade", 0.22, 0.0, length, (sx * (half - 0.28), y, eave_top - 0.62 - length / 2.0),
                   rot=(180, 0, 0), verts=6)


def chimney():
    cx, cy = -8.0, 7.0
    K.box("Chimney", "StoneGray", (2.2, 2.2, 6.5), (cx, cy, 14.0 + 3.25), bevel=0.08)
    for z in (17.2, 19.3):
        K.box("Chimney", "StoneGrayShade", (2.3, 2.3, 0.24), (cx, cy, z))
    K.box("Chimney", "StoneGrayShade", (2.6, 2.6, 0.3), (cx, cy, 20.65), bevel=0.06)
    K.snow_cap((2.45, 2.45, 0.24), (cx, cy, 20.8))
    K.box("Chimney", "StoneGrayShade", (1.0, 1.0, 0.6), (cx, cy, 21.1))
    K.box("Chimney", "MetalDark", (0.6, 0.6, 0.04), (cx, cy, 21.39))


# ---------------------------------------------------------------- porch

def rail_run(x0, x1, y):
    length, cx = x1 - x0, (x0 + x1) / 2.0
    K.box("Railing", "WoodWarm", (length, 0.24, 0.2), (cx, y, 2.2))
    count = max(1, int(length / 0.95))
    for k in range(count):
        x = x0 + length * (k + 0.5) / count
        K.box("Railing", "WoodWarmShade", (0.16, 0.16, 0.9), (x, y, 1.65))


def porch():
    y0, y1, xh = -BY, -11.3, 13.2
    sx0, sx1 = DOOR[0], DOOR[1]  # steps span the door
    rows = [(-9.0, -9.55), (-9.55, -10.1), (-10.1, -10.7), (-10.7, y1)]
    for k, (a, b) in enumerate(rows):
        yc, d = (a + b) / 2.0, abs(a - b) - 0.05
        runs = [(-xh, xh)] if k < 2 else [(-xh, sx0), (sx1, xh)]
        for r0, r1 in runs:
            j = K._rng.uniform(-0.06, 0.06)
            K.box("Deck", "WoodWarm", (r1 - r0 + j, d, 0.2), ((r0 + r1) / 2.0, yc, FOUND - 0.1))
    K.box("Deck", "WoodWarmShade", (2 * xh - 0.2, 1.0, FOUND - 0.2), (0, -9.55, (FOUND - 0.2) / 2.0))
    for r0, r1 in ((-xh, sx0), (sx1, xh)):
        K.box("Deck", "WoodWarmShade", (r1 - r0 - 0.2, 1.1, FOUND - 0.2), ((r0 + r1) / 2.0, -10.65, (FOUND - 0.2) / 2.0))
    # two steps at the door: tread tops 0.8 and 0.4
    for top, a, b in ((0.8, -10.1, -10.7), (0.4, -10.7, -11.6)):
        cx, yc, d = (sx0 + sx1) / 2.0, (a + b) / 2.0, abs(a - b)
        K.box("Steps", "WoodWarm", (sx1 - sx0, d, 0.15), (cx, yc, top - 0.075), bevel=0.03)
        K.box("Steps", "WoodWarmShade", (sx1 - sx0 - 0.2, d - 0.1, top - 0.15), (cx, yc + 0.05, (top - 0.15) / 2.0))
    # posts, beam, railing (open at the steps), side rails
    for x in (-12.9, -4.8, 2.5, 10.5, 12.9):
        K.box("Posts", "WoodWarmShade", (0.45, 0.45, 7.2 - FOUND), (x, -11.0, (7.2 + FOUND) / 2.0))
    for x in (-12.9, -4.8, 2.5, 10.5, 12.9):  # knee braces under the beam
        for side in (-1, 1):
            if abs(x + side * 0.8) < xh:
                K.box("Posts", "WoodWarmShade", (1.2, 0.2, 0.2), (x + side * 0.5, -11.0, 6.7),
                      rot=(0, -side * 45, 0))
    K.box("Beam", "WoodWarmShade", (2 * xh + 0.3, 0.5, 0.5), (0, -11.0, 7.45))
    for x in (sx0 - 0.15, sx1 + 0.15):
        K.box("Posts", "WoodWarmShade", (0.32, 0.32, 1.4), (x, -11.0, FOUND + 0.7))
    rail_run(-12.9, sx0 - 0.15, -11.0)
    rail_run(sx1 + 0.15, -4.8, -11.0)
    rail_run(-4.8, 2.5, -11.0)
    rail_run(2.5, 10.5, -11.0)
    rail_run(10.5, 12.9, -11.0)
    for sx in (-1, 1):
        K.box("Railing", "WoodWarm", (0.24, 2.0, 0.2), (sx * 12.9, -10.0, 2.2))
        for y in (-9.6, -10.35):
            K.box("Railing", "WoodWarmShade", (0.16, 0.16, 0.9), (sx * 12.9, y, 1.65))
    # lean-to roof: top 8.8 at the wall to 8.0 at y -11.45, snow cap, icicles
    xr = 13.6
    H.slab("PorchRoof", "RoofRed", [(-xr, -BY, 8.8), (xr, -BY, 8.8), (xr, -11.45, 8.0), (-xr, -11.45, 8.0)], 0.45,
           bevel=0.04)
    H.slab("Snow", "SnowWhite", [(-xr + 0.45, -BY - 0.05, 9.1), (xr - 0.45, -BY - 0.05, 9.1),
                                 (xr - 0.45, -11.0, 8.46), (-xr + 0.45, -11.0, 8.46)], 0.32, bevel=0.1)
    for k in range(8):
        x = -xr + 1.0 + (2 * xr - 2.0) * (k + 0.5) / 8.0 + K._rng.uniform(-0.5, 0.5)
        length = K._rng.uniform(0.45, 0.9)
        K.cone("Icicles", "SnowShade", 0.18, 0.0, length, (x, -11.36, 7.56 - length / 2.0), rot=(180, 0, 0), verts=6)
    # garland along the beam with gold baubles and red bows
    points = H.garland((-xh, -11.35, 7.35), (xh, -11.35, 7.35), 0, None, sag=0.3, spacing=1.25, radius=0.33)
    H.baubles(points, "GoldAccent", radius=0.15, every=5, drop=0.4)
    for k in range(6):
        x = -xh + 2 * xh * (k + 0.5) / 6.0
        t = (x + xh) / (2 * xh)
        H.bow((x, -11.62, 7.35 - 0.3 * 4 * t * (1 - t)), "RoofRed", 0.7)


# ---------------------------------------------------------------- details

def firewood():
    for row in range(3):
        n = 4 if row % 2 == 0 else 3
        x0 = 10.15 if row % 2 == 0 else 10.5
        z = FOUND + 0.36 + 0.62 * row
        for i in range(n):
            key = "BarkBrownShade" if K._rng.random() < 0.35 else "BarkBrown"
            a, b = -10.4 + K._rng.uniform(0, 0.1), -9.2 - K._rng.uniform(0, 0.08)
            H.log("Firewood", key, "Y", a, b, (x0 + 0.7 * i, z), 0.36, cap_key="WoodWarm", sides=6,
                  ends=(True, False))
    for x in (9.72, 12.68):
        K.box("Firewood", "WoodWarmShade", (0.14, 0.14, 2.2), (x, -10.25, FOUND + 1.1))


def stump_and_axe():
    x, y = -14.5, -6.0
    K.cylinder("Stump", "BarkBrown", 0.7, 1.1, (x, y, 0.55), verts=7)
    K.cylinder("Stump", "WoodWarm", 0.62, 0.04, (x, y, 1.11), verts=7)
    K.cylinder("Snow", "SnowWhite", 0.42, 0.16, (x - 0.2, y - 0.1, 1.18), verts=7)
    K.box("Axe", "MetalDark", (0.5, 0.12, 0.36), (x + 0.2, y + 0.05, 1.22), rot=(0, 30, 0), bevel=0.03)
    K.box("Axe", "WoodWarm", (0.12, 0.12, 1.6), (x + 0.2 + 0.4, y + 0.05, 1.3 + 0.69), rot=(0, 30, 0), bevel=0.03)


def sled():
    """Sled lying on its side against the right wall (x 13..13.9, y -6..-3): wooden deck toward the wall,
    red runners with curled fronts facing out."""
    th = math.radians(14)
    ox, y0 = 13.37, -6.0

    def place(part, key, size_n, size_s, size_u, n, s, u, extra=0.0):
        loc = (ox - u * math.sin(th) + n * math.cos(th), y0 + s, u * math.cos(th) + n * math.sin(th))
        obj = K.box(part, key, (size_n, size_s, size_u), loc)
        rot = Matrix.Rotation(-th, 4, "Y") @ Matrix.Rotation(math.radians(extra), 4, "Z")
        obj.rotation_euler = rot.to_euler("XYZ")

    for u in (0.12, 1.58):
        place("Sled", "RoofRed", 0.12, 2.7, 0.12, 0.5, 1.65, u)
        place("Sled", "RoofRed", 0.12, 0.5, 0.12, 0.33, 0.15, u, extra=-49)
        place("Sled", "RoofRed", 0.12, 0.34, 0.12, 0.13, 0.1, u)
        place("Sled", "WoodWarmShade", 0.3, 0.2, 0.1, 0.32, 1.65, u)
    for s in (0.6, 2.7):
        place("Sled", "WoodWarmShade", 0.1, 0.25, 1.7, 0.22, s, 0.85)
    for u in (0.27, 0.66, 1.05, 1.44):
        place("Sled", "WoodWarm", 0.08, 2.6, 0.36, 0.13, 1.65, u)


def interior():
    top = H.desk((0, 6.0, 0.0), 7)
    H.computer((-1.5, top[1], top[2]), "StoneGrayShade")
    H.radio_shelf(2.2, 6.42, 3.2)
    H.retro_radio((2.2, 6.0, 3.2))
    H.chair((-1.5 + 2.2, top[1] - 1.4, 0.0), "RoofRed", "WoodWarmShade")
    H.desk_props(top, 7, -1.5, dict(mouse="StoneGrayShade", mug="RoofRed", paper="SnowWhite", lamp="GoldAccent",
                                    pot="RoofRed"))
    # fireplace on the back wall with a glowing firebox, mantel and chimney breast
    fx, fy = -8.0, 7.9
    K.box("Fireplace", "StoneGray", (3.4, 1.2, 4.0), (fx, fy, 2.0))
    K.box("Fireplace", "StoneGrayShade", (2.2, 0.12, 1.9), (fx, fy - 0.62, 1.0))
    K.box("Fireplace", "LightWarm", (1.6, 0.12, 1.4), (fx, fy - 0.66, 0.85))
    K.box("Fireplace", "WoodWarmShade", (3.9, 1.5, 0.25), (fx, fy - 0.1, 4.12))
    K.box("Fireplace", "StoneGray", (2.4, 0.9, 10.3), (fx, fy + 0.15, 4.25 + 5.15))
    # rug
    K.box("Rug", "RoofRedShade", (4.4, 2.8, 0.04), (-8.0, 4.5, 0.08))
    K.box("Rug", "RoofRed", (3.9, 2.3, 0.04), (-8.0, 4.5, 0.1))
    return top


def build():
    K.seed(134)
    foundation_and_floor()
    walls()
    door()
    gables()
    roof()
    chimney()
    porch()
    firewood()
    stump_and_axe()
    sled()
    top = interior()
    # pipeline objects (colliders and the first three attachments frozen since v3)
    # CM2-HOTFIX2: hollow walls with a door gap (was one solid Body box)
    K.collider("WallBack", (26.0, 1.0, 13.0), (0, 8.5, 6.5))
    K.collider("WallL", (1.0, 16.0, 13.0), (-12.5, 0, 6.5))
    K.collider("WallR", (1.0, 16.0, 13.0), (12.5, 0, 6.5))
    K.collider("FrontA", (2.5, 1.0, 13.0), (-11.75, -8.5, 6.5))
    K.collider("FrontB", (19.5, 1.0, 13.0), (3.25, -8.5, 6.5))
    K.collider("Lintel", (4.0, 1.0, 4.8), (-8.5, -8.5, 10.6))
    K.collider("Desk", (7.0, 0.9, 3.2), (0, 6.0, 1.6))
    K.collider("Fireplace", (3.4, 1.2, 4.0), (-8.0, 7.9, 2.0))
    K.collider("Balcony", (2 * BX + 0.4, BALCONY_D, 1.7), (0, -BY - BALCONY_D / 2.0, 7.5 + 0.45))
    K.collider("Sill", (WINDOW[1] - WINDOW[0] + 0.8, 1.0, 0.3), ((WINDOW[0] + WINDOW[1]) / 2.0, -BY - 0.4,
                                                              WINDOW[2] - 0.15))
    K.attachment("Entrance", ((DOOR[0] + DOOR[1]) / 2.0, -BY, 0))
    K.attachment("Computer", (-1.5, top[1] - 0.3, top[2]))
    K.attachment("Radio", (2.2, 6.0, top[2]))
    K.attachment("ChimneySmoke", (-8.0, 7.0, 21.4))
    K.attachment("WarmLight", (-3.0, 4.5, 6.5))


K.run(build, tier="H")
