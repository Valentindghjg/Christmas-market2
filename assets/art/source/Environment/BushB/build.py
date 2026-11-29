"""BushB (CM2-VIBE3): the medium bush: three overlapping lobes, snow on the upward faces, sunk 0.2 into the ground.

blender -b --factory-startup --python assets/art/source/Environment/BushB/build.py -- --out assets/art/source/Environment/BushB/model.blend

Units are studs, Z up, front = -Y, origin = footprint centre at ground. Values: docs/archive/plans/CM2-VIBE3.md;
final values also in DECISION_LOG ("CM2-VIBE3 greenery art (engineering)").
"""

import sys

sys.path[:0] = ["tools/art/kit", "assets/art/source/Environment", "assets/art/source/Buildings"]
import cm2_kit as K, greenery_common as G  # noqa: E401, E402

SNOW_NZ = 0.82  # round 2: less snow, so the bush reads green first (plan range 0.7-0.85)

# half-extents (radii), centre
LOBES = [
    ((1.1, 1.0, 1.0), (-0.4, 0, 0.8)),
    ((0.9, 0.8, 0.8), (0.8, -0.2, 0.6)),
    ((0.7, 0.7, 0.6), (0.1, 0.5, 0.45)),
]


def build():
    K.seed(1302)
    for radii, loc in LOBES:
        G.lobe("Bush", radii, loc, snow_nz=SNOW_NZ)
    K.collider("Bush", (2.4, 1.6, 1.2), (0, 0, 0.6))


K.run(build, tier="B")
