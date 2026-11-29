"""Forest Cluster A (CM2-10c): patch of five firs of varied heights.

blender -b --factory-startup --python assets/art/source/Environment/ForestClusterA/build.py -- --out assets/art/source/Environment/ForestClusterA/model.blend

Units are studs, Z up, front = -Y (the valley side), origin = footprint centre at ground. Values: docs/archive/plans/CM2-10c.md, lush tiers docs/plans/CM2-VIBE5.md;
final values also in DECISION_LOG ("CM2-10c nature art (engineering)").
"""

import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Environment", "assets/art/source/Buildings"]
import cm2_kit as K, map_common as M  # noqa: E401, E402


# (x, y), top height, base radius, needle key, tiers, tiers with a flat side to +-Y (CM2-VIBE5 Amendment 1)
FIRS = [
    ((-3.0, 2.0), 28.0, 6.0, "ForestNeedle", 8, 0),
    ((6.0, -4.0), 22.0, 5.0, "ForestNeedleShade", 8, 0),
    ((-6.0, -6.5), 18.0, 4.2, "ForestNeedle", 8, 0),
    ((6.5, 6.0), 15.0, 3.6, "ForestNeedleShade", 8, 0),
    ((-8.0, 7.5), 12.0, 2.83, "ForestNeedle", 8, 2),
]
# Amendment 1: the flat +-Y side put a rim corner on -X (W 22.00 > 21.86), so fir 5 also takes fallback (a), R 3.0 -> 2.83
# y of the third fir -6 -> -6.5 (plan latitude) so the hexagon footprints meet the L contract
# CM2-VIBE5: every fir is a lush fir with 8 tiers (6 sides); keys NeedleGreen(Shade) -> ForestNeedle(Shade)


def build():
    K.seed(182)
    for index, ((x, y), top, radius, key, tiers, flat) in enumerate(FIRS, start=1):
        M.lush_fir(top, radius, (x, y, 0), tiers=tiers, verts=6, needle_key=key, flat_y_tiers=flat)
        K.collider("Trunk%d" % index, (1.4, 1.4, 6), (x, y, 3))


K.run(build, tier="B")
