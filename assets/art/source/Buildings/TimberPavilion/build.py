"""Timber Pavilion (CM2-HQART2, HQ tier 2): an open, festive timber pavilion on a stone plinth, the step
between the Sales Tent and the Alpine Hut: plank floor, low board half-walls on the back and sides (the
front stays open), timber frame with knee braces and a tie beam, a shingle-look green hip roof of six
courses with snow and icicles, garlands, five lanterns, a crate corner with saplings, a blank sign, the
counter, and the desk with the radio on its shelf. No closed walls, no door, no chimney.

blender -b --factory-startup --python assets/art/source/Buildings/TimberPavilion/build.py -- --out assets/art/source/Buildings/TimberPavilion/model.blend
"""

import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Buildings"]
import cm2_kit as K, hq_common as H  # noqa: E401, E402

FLOOR = 0.6
POSTS = [(x, y) for y in (-7.0, 7.0) for x in (-10.0, 0.0, 10.0)]
FOOT_TOP = FLOOR + 1.3
BEAM_Z = 8.2  # beam centre; 0.8 square, so its top meets the roof underside
BEAM_BOTTOM = BEAM_Z - 0.4
# hip roof: eave half sizes, eave and ridge heights (top surface of band 0), ridge half length
ROOF_A, ROOF_B, EAVE_Z, RIDGE_Z, RIDGE_R, ROOF_T = 11.7, 8.7, 8.0, 12.6, 3.0, 0.3
COURSES = (0.0, 0.12, 0.24, 0.36, 0.48, 0.60)  # shingle courses (slope fractions)
STEP = 0.07
# Amendment 1: r 0.35 / spacing 0.65, maxTriangles 4000
GARLAND_SPACING, GARLAND_RADIUS = 1.0, 0.4  # CM2-HQART2: 0.8 -> 1.0 to stay under 5600 triangles


def hip(f0, lift, thick, key, part):
    """Hip roof shell from slope fraction f0 up to the ridge, raised by lift."""
    def at(f, sx, sy):
        return (sx * (ROOF_A + (RIDGE_R - ROOF_A) * f), sy * ROOF_B * (1 - f),
                EAVE_Z + (RIDGE_Z - EAVE_Z) * f + lift)
    lo = [at(f0, -1, -1), at(f0, 1, -1), at(f0, 1, 1), at(f0, -1, 1)]
    r0, r1 = (-RIDGE_R, 0.0, RIDGE_Z + lift), (RIDGE_R, 0.0, RIDGE_Z + lift)
    top = lo + [r0, r1]
    bot = [(p[0], p[1], p[2] - thick) for p in top]
    verts = top + bot
    faces = [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4),
             (10, 11, 7, 6), (11, 7, 8), (11, 10, 9, 8), (10, 6, 9),
             (0, 6, 7, 1), (1, 7, 8, 2), (2, 8, 9, 3), (3, 9, 6, 0)]
    H.mesh(part, key, verts, faces)


def roof():
    for index, f0 in enumerate(COURSES):
        hip(f0, STEP * index, ROOF_T, "RoofGreen" if index % 2 == 0 else "RoofGreenShade", "Roof")
        if index >= 2:  # snow from f 0.28 up, leaving a green lip at each course
            hip(f0 + 0.04, STEP * index + 0.01, 0.12, "SnowWhite", "Snow")
    z = EAVE_Z - ROOF_T / 2.0
    for sy in (-1, 1):
        K.box("Fascia", "RoofGreenShade", (2 * ROOF_A + 0.24, 0.12, 0.42), (0, sy * (ROOF_B + 0.06), z))
    for sx in (-1, 1):
        K.box("Fascia", "RoofGreenShade", (0.12, 2 * ROOF_B, 0.42), (sx * (ROOF_A + 0.06), 0, z))
    for sy in (-1, 1):
        for x in (-10.0, -6.0, -2.0, 2.0, 6.0, 10.0):
            K.cone("Icicles", "SnowShade", 0.12, 0.0, 0.7, (x, sy * 8.7, 7.45), rot=(180, 0, 0), verts=6)


def frame():
    for x, y in POSTS:
        K.box("Footings", "StoneGray", (1.3, 1.3, 1.3), (x, y, FLOOR + 0.65))
        K.post("Posts", "WoodWarmShade", BEAM_BOTTOM - FOOT_TOP, (x, y, FOOT_TOP), width=0.9)
        # 45 degree knee braces into the beams
        dirs = [(-1 if x > 0 else 1, 0)] if x != 0 else [(-1, 0), (1, 0)]
        if x != 0:
            dirs.append((0, -1 if y > 0 else 1))
        for dx, dy in dirs:
            c = (x + dx * 1.05, y + dy * 1.05, BEAM_BOTTOM - 0.6)
            K.box("Braces", "WoodWarm", (0.3, 0.3, 1.75), c, rot=(-45 * dy, 45 * dx, 0))
    for y in (-7.0, 7.0):
        K.box("Beams", "WoodWarm", (21.0, 0.8, 0.8), (0, y, BEAM_Z), bevel=0.05)
    for x in (-10.0, 10.0):
        K.box("Beams", "WoodWarm", (0.8, 15.0, 0.8), (x, 0, BEAM_Z), bevel=0.05)
    K.box("Beams", "WoodWarm", (19.2, 0.6, 0.6), (0, 0, BEAM_Z), bevel=0.04)  # tie beam for the centre lantern


def floor():
    """Plank floor on the plinth; the 0.033 gaps show the stone as seams."""
    K.planks("Floor", "WoodWarmShade", 15, (20.0, 0.9, 0.05), (0, -6.533, 0.625), (0, 0.933, 0), bevel=0.02,
             jitter=0.1)


def half_walls():
    """Three board rows (top z 1.71) under a cap rail (top z 1.83) on the sides and back; the front stays
    open. The rail colliders are frozen at 1.1 high (top z 1.7), so the wall stays within 0.15 of them."""
    for sx in (-10.0, 10.0):
        K.planks("HalfWall", "WoodWarm", 3, (0.2, 12.7, 0.34), (sx, 0, 0.82), (0, 0, 0.36), jitter=0)
        K.box("HalfWall", "WoodWarmShade", (0.32, 12.7, 0.12), (sx, 0, 1.77), bevel=0.03)
    for sx in (-5.0, 5.0):
        K.planks("HalfWall", "WoodWarm", 3, (8.7, 0.2, 0.34), (sx, 7.0, 0.82), (0, 0, 0.36), jitter=0.06)
        K.box("HalfWall", "WoodWarmShade", (8.7, 0.32, 0.12), (sx, 7.0, 1.77), bevel=0.03)


def crate(loc, size, rot_z):
    """WoodWarm crate standing on loc with two WoodWarmShade bands at 1/4 and 3/4 of its height."""
    x, y, z = loc
    K.box("Crates", "WoodWarm", (size, size, size), (x, y, z + size / 2.0), rot=(0, 0, rot_z), bevel=0.04)
    for t in (0.25, 0.75):
        K.box("Crates", "WoodWarmShade", (size + 0.06, size + 0.06, 0.12), (x, y, z + size * t), rot=(0, 0, rot_z))


def crate_corner():
    """Front-left inside, no colliders: two crates on the floor, a third on top with three saplings."""
    crate((-8.4, -5.9, 0.65), 1.4, 0)
    crate((-8.9, -4.4, 0.65), 1.2, 8)
    crate((-8.4, -5.9, 2.05), 1.0, -12)
    for dx, dy in ((-0.25, 0.0), (0.25, 0.0), (0.0, 0.25)):
        K.cone("Saplings", "NeedleGreen", 0.28, 0.0, 0.9, (-8.4 + dx, -5.9 + dy, 2.9 + 0.45), verts=6)


def sign():
    """Blank WoodWarm board with a RoofRed frame on the front face of the front-left post; no text."""
    x, y, z = -10.0, -7.55, 4.6
    K.box("Sign", "WoodWarm", (1.6, 0.1, 1.1), (x, y, z), bevel=0.03)
    fy = -7.62
    for dz in (-0.5, 0.5):
        K.box("Sign", "RoofRed", (1.6, 0.04, 0.1), (x, fy, z + dz))
    for dx in (-0.75, 0.75):
        K.box("Sign", "RoofRed", (0.1, 0.04, 0.9), (x + dx, fy, z))


def build():
    K.seed(132)
    K.box("Plinth", "StoneGray", (22.0, 16.0, FLOOR), (0, 0, FLOOR / 2.0), bevel=0.08)
    floor()
    half_walls()
    frame()
    roof()
    crate_corner()
    sign()
    H.counter(-6.0, 5.0, -7.4, FLOOR, 4, "RoofRed")
    top = H.desk((0, 6.2, FLOOR), 7)
    H.computer((-1.5, top[1], top[2]))
    H.chair((-1.5 + 2.2, top[1] - 1.4, FLOOR), "RoofRed", "WoodWarmShade")
    H.desk_props(top, 7, -1.5, dict(mouse="MetalDark", mug="RoofRed", paper="SnowWhite", lamp="MetalDark",
                                    pot="RoofRed"))
    H.radio_shelf(2.2, 6.72, top[2])
    H.retro_radio((2.2, 6.2, top[2]))
    # garland on the front and both side beams, lanterns under the front beam
    H.garland((-10.5, -7.72, 7.75), (10.5, -7.72, 7.75), 5, "RoofRed", sag=0.7,
              spacing=GARLAND_SPACING, radius=GARLAND_RADIUS)
    for sx in (-1, 1):
        H.garland((sx * 10.72, -7.5, 7.75), (sx * 10.72, 7.5, 7.75), 5, "RoofRed", sag=0.7,
                  spacing=GARLAND_SPACING, radius=GARLAND_RADIUS, facing="X" if sx > 0 else "-X")
    for x in (-7.5, -2.5, 2.5, 7.5):
        H.lantern((x, -7.0, BEAM_BOTTOM - 1.15), "WoodWarmShade")
        K.box("Lantern", "WoodWarmShade", (0.06, 0.06, 0.5), (x, -7.0, BEAM_BOTTOM - 0.25))
    H.lantern((0, 0, 6.75), "WoodWarmShade")  # centre lantern on the tie beam
    K.box("Lantern", "WoodWarmShade", (0.06, 0.06, 0.7), (0, 0, 7.55))
    # pipeline objects
    K.collider("Plinth", (22.0, 16.0, FLOOR), (0, 0, FLOOR / 2.0))
    for index, (x, y) in enumerate(POSTS):
        K.collider("Post%d" % (index + 1), (1.3, 1.3, BEAM_BOTTOM - FLOOR), (x, y, (FLOOR + BEAM_BOTTOM) / 2.0))
    for sx in (-10.0, 10.0):
        K.collider("RailSide%s" % ("L" if sx < 0 else "R"), (0.3, 12.7, 1.1), (sx, 0, FLOOR + 0.55))
    K.collider("RailBack", (18.7, 0.3, 1.1), (0, 7.0, FLOOR + 0.55))
    K.collider("Counter", (11.0, 1.4, 3.6), (-0.5, -7.45, FLOOR + 1.8))
    K.collider("Desk", (7.0, 0.9, 3.2), (0, 6.2, FLOOR + 1.6))
    K.attachment("Entrance", (7.0, -8.0, 0))
    K.attachment("Computer", (-1.5, top[1] - 0.3, top[2]))
    K.attachment("Radio", (2.2, 6.2, top[2]))
    K.attachment("WarmLight", (0, 0, 6.1))


K.run(build, tier="H")
