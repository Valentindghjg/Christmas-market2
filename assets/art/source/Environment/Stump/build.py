"""Stump (CM2-VIBE3): a cut tree stump with three root flares and a snowy top, and a felled log beside it.

blender -b --factory-startup --python assets/art/source/Environment/Stump/build.py -- --out assets/art/source/Environment/Stump/model.blend

Units are studs, Z up, front = -Y, origin = footprint centre at ground. Values: docs/archive/plans/CM2-VIBE3.md;
final values also in DECISION_LOG ("CM2-VIBE3 greenery art (engineering)").
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402
from mathutils import Matrix  # noqa: E402

STUMP = (-0.8, 0.1)
LOG = (0.9, -0.3, 0.3)
FLARE_AZIMUTHS = (30, 150, 270)  # 0/120/240 turned 30 degrees, so no flare runs into the log
FLARE_TILT = 68  # round 2: 60 -> 68 and base z 0.28 -> 0.24, r 0.25 -> 0.28, so the roots hug the ground


def build():
    K.seed(1306)
    sx, sy = STUMP
    K.cone("Stump", "BarkBrown", 0.8, 0.7, 1.0, (sx, sy, 0.5), verts=8)
    for a in FLARE_AZIMUTHS:
        # 4-sided root, wide at the trunk, pointing out and down: FLARE_TILT out from straight down
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        base = (sx + 0.6 * ca, sy + 0.6 * sa, 0.24)
        out, down = 0.5 * math.sin(math.radians(FLARE_TILT)), 0.5 * math.cos(math.radians(FLARE_TILT))
        loc = (base[0] + out / 2 * ca, base[1] + out / 2 * sa, base[2] - down / 2)
        K.cone("Stump", "BarkBrown", 0.28, 0, 0.5, loc, verts=4)
        # round 3: spin the pyramid 45 degrees about its own axis first, so a ridge (not a flat face) runs on top
        spin = Matrix.Rotation(math.radians(45), 3, "Z")
        tilt = Matrix.Rotation(math.radians(a), 3, "Z") @ Matrix.Rotation(math.radians(180 - FLARE_TILT), 3, "Y")
        K._shapes[-1][2].rotation_euler = (tilt @ spin).to_euler()
    K.cylinder("Stump", "WoodWarm", 0.66, 0.06, (sx, sy, 1.03), verts=8, bevel=0.03)
    # bevel only the 90-degree rim edges of the cut disc, not its 45-degree side edges (budget)
    K._shapes[-1][2].modifiers["Bevel"].angle_limit = math.radians(60)
    K.snow_cap((0.9, 0.7, 0.1), (-0.95, 0.25, 1.06))
    # felled log along X, a hexagon with one edge-vertex on the ground
    K.cylinder("Log", "BarkBrown", 0.3, 1.8, LOG, rot=(0, 90, 0), verts=6)
    for dx in (-0.91, 0.91):
        K.cylinder("Log", "WoodWarm", 0.26, 0.04, (LOG[0] + dx, LOG[1], LOG[2]), rot=(0, 90, 0), verts=6)
    K.snow_cap((1.5, 0.35, 0.08), (LOG[0], LOG[1], 0.53))
    K.collider("Stump", (1.5, 1.5, 1.0), (-0.8, 0.1, 0.5))
    K.collider("Log", (1.8, 0.6, 0.6), (0.9, -0.3, 0.3))


K.run(build, tier="B")
