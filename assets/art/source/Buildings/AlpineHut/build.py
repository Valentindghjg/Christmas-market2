"""Alpine Hut (CM2-HQART3, HQ tier 3): a closed, snowy board-and-batten plank hut on a stone base, the
step below the Mountain Chalet: slate gable roof with a scalloped snow layer and icicles, stone chimney
with a snow ring, plank door standing open (CM2-HQDOOR) with frame and wreath, two glowing side windows,
an open sales hatch with a striped awning, garland and string lights, a lantern, a bench, and the desk
with the radio on its shelf.

blender -b --factory-startup --python assets/art/source/Buildings/AlpineHut/build.py -- --out assets/art/source/Buildings/AlpineHut/model.blend

Frozen gameplay values (plan docs/plans/CM2-HQART3.md): COL_Base, COL_Body, COL_Step and the Entrance,
Computer and Radio attachments are identical to version 3.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Buildings"]
import cm2_kit as K, hq_common as H  # noqa: E401, E402

BASE = 1.2
WX, WY = 11.0, 7.0  # v3 log centre lines: the frozen colliders are written with them
OX, OY, WALL_T, WALL_TOP = 11.4, 7.4, 0.3, 8.5  # outer wall faces, wall thickness, wall top
EAVE, RIDGE, SPAN, ROOF_OVER, ROOF_T, ROOF_DEPTH = 8.5, 14.5, 24.0, 1.8, 0.4, 16.0
HATCH = (-5.0, 5.0, 3.6, 7.1)  # x0, x1, sill z, top z
DOOR = (5.5, 9.5, BASE, BASE + 7.0)
WINDOW = (-3.2, -0.8, 3.7, 6.1)  # side windows: y0, y1, z0, z1
BATTEN_W, BATTEN_D, BATTEN_STEP, CLEAR = 0.22, 0.1, 1.6, 0.4
# CM2-HQDOOR: the leaf (planks, crossbar, handle, wreath) swings 90 degrees inward on the left jamb
LEAF_PIVOT, LEAF_SHIFT, LEAF_TURN = (5.52, -7.14), (0.0, 0.06, 0.0), 90


# ---------------------------------------------------------------- walls

def panel(x0, x1, y0, y1, z0, z1):
    """WoodWarm wall panel between the given bounds."""
    K.box("Walls", "WoodWarm", (x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0),
          bevel=0.03)


def batten_segments(t, openings):
    """z ranges of a batten at t along the wall, kept CLEAR away from the openings (t0, t1, z0, z1)."""
    segments = [(BASE, 8.4)]
    for t0, t1, z0, z1 in openings:
        if t0 - CLEAR <= t <= t1 + CLEAR:
            cut = []
            for a, b in segments:
                if a < z0 - CLEAR:
                    cut.append((a, min(b, z0 - CLEAR)))
                if b > z1 + CLEAR:
                    cut.append((max(a, z1 + CLEAR), b))
            segments = cut
    return [(a, b) for a, b in segments if b - a >= 1.0]


def battens(wall, positions, openings):
    for t in positions:
        for a, b in batten_segments(t, openings):
            zc, h = (a + b) / 2.0, b - a
            if wall in ("F", "B"):
                y = -OY - BATTEN_D / 2.0 if wall == "F" else OY + BATTEN_D / 2.0
                K.box("Battens", "BarkBrownShade", (BATTEN_W, BATTEN_D, h), (t, y, zc))
            else:
                x = -OX - BATTEN_D / 2.0 if wall == "L" else OX + BATTEN_D / 2.0
                K.box("Battens", "BarkBrownShade", (BATTEN_D, BATTEN_W, h), (x, t, zc))


def walls():
    fy0, fy1 = -OY, -OY + WALL_T
    x0, x1, sill, top = HATCH
    d0, d1, _, dz1 = DOOR
    panel(-OX, x0, fy0, fy1, BASE, WALL_TOP)
    panel(x0, x1, fy0, fy1, BASE, sill)
    panel(x0, x1, fy0, fy1, top, WALL_TOP)
    panel(x1, d0, fy0, fy1, BASE, WALL_TOP)
    panel(d0, d1, fy0, fy1, dz1, WALL_TOP)
    panel(d1, OX, fy0, fy1, BASE, WALL_TOP)
    panel(-OX, OX, OY - WALL_T, OY, BASE, WALL_TOP)
    w0, w1, wz0, wz1 = WINDOW
    for sx in (-1, 1):
        xa, xb = sorted((sx * OX, sx * (OX - WALL_T)))
        side_y0, side_y1 = -OY + WALL_T, OY - WALL_T
        panel(xa, xb, side_y0, w0, BASE, WALL_TOP)
        panel(xa, xb, w0, w1, BASE, wz0)
        panel(xa, xb, w0, w1, wz1, WALL_TOP)
        panel(xa, xb, w1, side_y1, BASE, WALL_TOP)
    # battens every 1.6, symmetric about the middle of each wall
    across = [s * (0.8 + BATTEN_STEP * k) for k in range(7) for s in (-1, 1)]
    along = [s * (0.8 + BATTEN_STEP * k) for k in range(4) for s in (-1, 1)]
    battens("F", sorted(across), [HATCH, DOOR])
    battens("B", sorted(across), [])
    for wall in ("L", "R"):
        battens(wall, sorted(along), [WINDOW])
    # corner boards and floor
    for sx in (-1, 1):
        for sy in (-1, 1):
            K.box("Corners", "WoodWarmShade", (0.45, 0.45, WALL_TOP - BASE),
                  (sx * 11.375, sy * 7.375, (BASE + WALL_TOP) / 2.0), bevel=0.03)
    K.box("Floor", "WoodWarmShade", (22.2, 14.2, 0.05), (0, 0, BASE + 0.025))
    # gables with BarkBrownShade battens and a gold star on the front one
    width, height = 2 * OX, 5.2
    for sy in (-1, 1):
        K.prism("Gable", "WoodWarm", width, WALL_T, height, (0, sy * (OY - WALL_T / 2.0), EAVE))
    for x in (-8.0, -5.0, -2.0, 2.0, 5.0, 8.0):
        h = height * (1 - abs(x) / (width / 2.0)) - 0.25
        K.box("Gable", "BarkBrownShade", (0.2, 0.12, h), (x, -OY - 0.05, EAVE + h / 2.0))
    H.star((0, -7.55, 11.6), 1.4, "GoldAccent")


def base():
    K.box("Base", "StoneGray", (24.0, 16.0, BASE), (0, 0, BASE / 2.0), bevel=0.08)
    for sx in (-1, 1):
        for sy in (-1, 1):
            K.box("Base", "StoneGrayShade", (1.2, 1.2, 0.62), (sx * 11.45, sy * 7.45, 0.33))
            K.box("Base", "StoneGrayShade", (0.9, 0.9, 0.5), (sx * 11.6, sy * 7.6, 0.9))
    # snow strips on the 0.6 ledge around the walls, open in front of the door
    ledge = OY + 0.3
    for a, b in ((-11.6, 4.9), (10.1, 11.6)):
        K.snow_cap((b - a, 0.5, 0.1), ((a + b) / 2.0, -ledge, BASE))
    K.snow_cap((23.9, 0.5, 0.1), (0, ledge, BASE))
    for sx in (-1, 1):
        K.snow_cap((0.5, 15.9, 0.1), (sx * (OX + 0.3), 0, BASE))


# ---------------------------------------------------------------- roof and chimney

def roof():
    K.gable_roof("Roof", "RoofSlate", SPAN, ROOF_DEPTH, RIDGE - EAVE, EAVE, overhang=ROOF_OVER,
                 thickness=ROOF_T, snow=False)
    H.gable_snow(SPAN, ROOF_DEPTH, RIDGE - EAVE, EAVE, ROOF_OVER, cover=0.75, segments=8, thick=0.4)
    half = SPAN / 2.0 + ROOF_OVER
    pitch = (RIDGE - EAVE) / (SPAN / 2.0)
    ang = math.degrees(math.atan(pitch))
    slope = math.hypot(half, half * pitch)
    for sy in (-1, 1):
        y = sy * (ROOF_DEPTH / 2.0 + ROOF_OVER + 0.06)
        for sx in (-1, 1):
            cx = sx * half / 2.0
            cz = RIDGE - half / 2.0 * pitch - 0.3
            K.box("Fascia", "RoofSlateShade", (slope, 0.14, 0.5), (cx, y, cz), rot=(0, sx * ang, 0))
    for sx in (-1, 1):
        for y in (-6.0, -2.0, 2.0, 6.0):
            K.cone("Icicles", "SnowShade", 0.12, 0.0, 0.7, (sx * 13.5, y, 6.95), rot=(180, 0, 0), verts=6)


def chimney():
    cx, cy = 8.0, 5.0
    # stack z 9.5..15.45 with its foot cut along the roof slope, 0.3 into the slab, so nothing hangs below
    # the roof inside the hut (a flat foot at 9.5 shows under the slab on the ridge side)
    pitch = (RIDGE - EAVE) / (SPAN / 2.0)
    verts = []
    for z_of in (lambda x: max(9.5, RIDGE - pitch * x - 0.3), lambda x: 15.45):
        for x, y in ((cx - 0.8, cy - 0.8), (cx + 0.8, cy - 0.8), (cx + 0.8, cy + 0.8), (cx - 0.8, cy + 0.8)):
            verts.append((x, y, z_of(x)))
    faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    H.mesh("Chimney", "StoneGrayShade", verts, faces)
    for z in (11.0, 13.5):
        K.box("Chimney", "StoneGray", (1.7, 1.7, 0.15), (cx, cy, z))
    K.box("Chimney", "StoneGrayShade", (2.0, 2.0, 0.3), (cx, cy, 15.6))
    K.box("Chimney", "StoneGray", (0.8, 0.8, 0.5), (cx, cy, 16.0))
    for dy in (-0.7, 0.7):
        K.snow_cap((1.9, 0.5, 0.2), (cx, cy + dy, 15.75))
    for dx in (-0.7, 0.7):
        K.snow_cap((0.5, 0.9, 0.2), (cx + dx, cy, 15.75))


# ---------------------------------------------------------------- front: door, hatch, details

def door():
    x0, x1, z0, z1 = DOOR
    m = K.mark()
    K.planks("Door", "WoodWarm", 4, (0.96, 0.22, z1 - z0), (x0 + 0.5, -7.25, (z0 + z1) / 2.0), (1.0, 0, 0),
             jitter=0.04)
    K.turn_since(m, LEAF_PIVOT, LEAF_TURN, LEAF_SHIFT)
    for x in (5.35, 9.65):
        K.box("DoorFrame", "WoodWarmShade", (0.3, 0.5, z1 - z0), (x, -7.25, (z0 + z1) / 2.0), bevel=0.03)
    K.box("DoorFrame", "WoodWarmShade", (4.6, 0.5, 0.3), ((x0 + x1) / 2.0, -7.25, 8.35), bevel=0.03)
    m = K.mark()
    K.box("Door", "BarkBrownShade", (x1 - x0 - 0.4, 0.1, 0.3), ((x0 + x1) / 2.0, -7.41, z0 + 4.6))
    K.box("Door", "MetalDark", (0.12, 0.15, 0.4), (9.0, -7.45, 4.6))
    K.turn_since(m, LEAF_PIVOT, LEAF_TURN, LEAF_SHIFT)
    K.box("Step", "StoneGrayShade", (x1 - x0 + 0.6, 1.0, BASE - 0.5), ((x0 + x1) / 2.0, -8.5, (BASE - 0.5) / 2.0),
          bevel=0.05)
    # wreath: 8 green balls on a ring, 3 gold berries, red bow at the bottom
    wx, wy, wz = 7.5, -7.6, 6.6
    m = K.mark()
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        K.ball("Wreath", "NeedleGreen", 0.28, (wx + 0.6 * math.cos(a), wy, wz + 0.6 * math.sin(a)), detail=0)
    for deg in (50, 160, 290):
        a = math.radians(deg)
        K.ball("Wreath", "GoldAccent", 0.1, (wx + 0.6 * math.cos(a), wy - 0.3, wz + 0.6 * math.sin(a)), detail=0)
    H.bow((7.5, -7.85, 6.0), "RoofRed", size=0.6)
    K.turn_since(m, LEAF_PIVOT, LEAF_TURN, LEAF_SHIFT)


def lantern():
    H.lantern((10.6, -7.95, 6.4), "BarkBrownShade")
    K.box("Lantern", "BarkBrownShade", (0.12, 0.6, 0.12), (10.6, -7.65, 7.05))


def windows():
    w0, w1, z0, z1 = WINDOW
    yc, zc, w, h = (w0 + w1) / 2.0, (z0 + z1) / 2.0, w1 - w0, z1 - z0
    for sx in (-1, 1):
        K.box("Pane", "LightWarm", (0.1, w, h), (sx * 11.35, yc, zc))
        fx = sx * (OX + 0.05)  # frame 0.2 deep: x 11.35..11.55, 0.15 proud of the wall
        K.box("WindowFrame", "WoodWarmShade", (0.2, w + 0.4, 0.2), (fx, yc, z1 + 0.1))
        for y in (w0 - 0.1, w1 + 0.1):
            K.box("WindowFrame", "WoodWarmShade", (0.2, 0.2, h), (fx, y, zc))
        mx = sx * (OX - 0.02)  # cross mullion just outside the pane
        K.box("WindowFrame", "WoodWarmShade", (0.1, 0.1, h), (mx, yc, zc))
        K.box("WindowFrame", "WoodWarmShade", (0.1, w, 0.1), (mx, yc, zc))
        sill_x = sx * (OX + 0.25)
        K.box("Sill", "WoodWarm", (0.5, 2.8, 0.15), (sill_x, yc, 3.55), bevel=0.03)
        K.snow_cap((0.44, 2.7, 0.12), (sill_x, yc, 3.625))


def awning(width, depth, back, stripes, tilt):
    """Striped RoofRed/FabricCream awning whose back edge sits at `back` and which slopes DOWN to the
    front by tilt degrees. Same call shape as K.awning, whose -tilt rotation lifts the front edge
    instead (no other model uses it). Returns the centre (y, z) of the stripes."""
    t = math.radians(tilt)
    cy = back[1] - depth / 2.0 * math.cos(t)
    cz = back[2] - depth / 2.0 * math.sin(t)
    stripe_w = width / stripes
    for index in range(stripes):
        x = back[0] - width / 2.0 + stripe_w * (index + 0.5)
        K.box("Awning", "RoofRed" if index % 2 == 0 else "FabricCream", (stripe_w, depth, 0.12), (x, cy, cz),
              rot=(tilt, 0, 0), bevel=0.02)
    return cy, cz


def hatch():
    x0, x1, sill, top = HATCH
    y = -OY + WALL_T / 2.0
    K.box("Hatch", "WoodWarm", (11.6, 1.6, 0.22), (0, -7.6, 3.49), bevel=0.04)
    for x in (x0 - 0.25, x1 + 0.25):
        K.box("Hatch", "WoodWarm", (0.5, 0.9, top - sill + 0.4), (x, y, (sill + top) / 2.0 + 0.05), bevel=0.03)
    K.box("Hatch", "WoodWarm", (x1 - x0 + 1.0, 0.9, 0.4), (0, y, top + 0.2), bevel=0.03)
    cy, cz = awning(11.2, 1.6, (0, -7.45, 7.9), 7, 20)
    tilt = math.radians(20)
    ny, nz = -math.sin(tilt), math.cos(tilt)  # top normal of a box turned by +20 degrees about X
    K.box("Snow", "SnowWhite", (10.8, 1.3, 0.1), (0, cy + 0.12 * ny, cz + 0.12 * nz), rot=(20, 0, 0),
          bevel=0.08)
    # garland around the hatch (no bows) and 7 warm bulbs under the awning edge
    gy = -7.7
    H.garland((x0 - 0.6, gy, top + 0.1), (x1 + 0.6, gy, top + 0.1), 0, None, sag=0.2)
    for x in (x0 - 0.6, x1 + 0.6):
        H.garland((x, gy, top - 0.35), (x, gy, sill + 0.3), 0, None, sag=0.0)
    K.string_lights((-5.4, -8.95, 7.25), (5.4, -8.95, 7.25), 7, sag=0.3, radius=0.18, wire=False)


def bench():
    x0, x1 = -10.5, -7.0
    cx, length = (x0 + x1) / 2.0, x1 - x0
    K.box("Bench", "WoodWarm", (length, 0.8, 0.2), (cx, -8.8, 1.6), bevel=0.03)
    for x in (x0 + 0.3, x1 - 0.3):
        K.box("Bench", "BarkBrownShade", (0.22, 0.22, 1.5), (x, -9.05, 0.75))
        K.box("Bench", "BarkBrownShade", (0.22, 0.22, 2.7), (x, -8.45, 1.35))
    K.box("Bench", "WoodWarm", (length, 0.15, 0.7), (cx, -8.3, 2.35), bevel=0.03)
    K.snow_cap((1.4, 0.6, 0.1), (-9.5, -8.8, 1.7))


# ---------------------------------------------------------------- interior

def interior():
    top = H.desk((0, 5.0, BASE), 7, "BarkBrownShade")
    H.computer((-1.2, top[1], top[2]), "RoofSlateShade")
    H.chair((-1.2 + 2.2, top[1] - 1.4, BASE), "WoodWarm", "BarkBrownShade")
    H.desk_props(top, 7, -1.2, dict(mouse="RoofSlateShade", mug="StoneGray", paper="SnowWhite",
                                    lamp="RoofSlateShade", pot="BarkBrownShade"))
    H.radio_shelf(2.0, 5.42, 4.4)
    H.retro_radio((2.0, 5.0, 4.4))
    return top


def build():
    K.seed(133)
    base()
    walls()
    roof()
    chimney()
    door()
    lantern()
    windows()
    hatch()
    bench()
    top = interior()
    # pipeline objects (colliders and the first three attachments frozen since v3)
    K.collider("Base", (24.0, 16.0, BASE), (0, 0, BASE / 2.0))
    # CM2-HOTFIX2: hollow walls with a door gap (was one solid Body box)
    K.collider("WallBack", (22.8, 0.6, 7.3), (0, 7.1, 4.85))
    K.collider("WallL", (0.6, 13.6, 7.3), (-11.1, 0, 4.85))
    K.collider("WallR", (0.6, 13.6, 7.3), (11.1, 0, 4.85))
    K.collider("FrontA", (16.9, 0.6, 7.3), (-2.95, -7.1, 4.85))
    K.collider("FrontB", (1.9, 0.6, 7.3), (10.45, -7.1, 4.85))
    K.collider("Lintel", (4.0, 0.6, 0.3), (7.5, -7.1, 8.35))
    K.collider("Desk", (7.0, 0.9, 3.2), (0, 5.0, 2.8))
    K.collider("Step", (4.6, 1.0, BASE - 0.5), (7.5, -8.5, (BASE - 0.5) / 2.0))
    K.attachment("Entrance", (7.5, -8.0, 0))
    K.attachment("Computer", (-1.2, top[1] - 0.3, top[2]))
    K.attachment("Radio", (2.0, 5.0, top[2]))
    K.attachment("ChimneySmoke", (8.0, 5.0, 16.3))
    K.attachment("WarmLight", (-3.0, 3.8, 6.4))


K.run(build, tier="H")
