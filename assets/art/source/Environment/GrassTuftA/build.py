"""GrassTuftA (CM2-VIBE3): a green grass tuft, 8 leaning blades on a small ring around one upright centre blade.

blender -b --factory-startup --python assets/art/source/Environment/GrassTuftA/build.py -- --out assets/art/source/Environment/GrassTuftA/model.blend

Units are studs, Z up, front = -Y, origin = footprint centre at ground. Values: docs/archive/plans/CM2-VIBE3.md;
final values also in DECISION_LOG ("CM2-VIBE3 greenery art (engineering)"). The buried COL_Base makes the
MeshPart non-colliding.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

BASE_Z = -0.05  # blade bases sit just below the ground


def blade(key, r_bottom, h, base, t, a):
    """4-sided blade leaning t degrees from vertical toward azimuth a; its base centre is `base`."""
    st, ct = math.sin(math.radians(t)), math.cos(math.radians(t))
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
    loc = (base[0] + h / 2 * st * ca, base[1] + h / 2 * st * sa, base[2] + h / 2 * ct)
    K.cone("Tuft", key, r_bottom, 0, h, loc, rot=(0, t, a), verts=4)


REACH = 0.78  # ring radius + h sin t stays inside the 1.6 footprint (half 0.8)


def build():
    K.seed(1304)
    blade("BushGreen", 0.12, 1.5, (0, 0, BASE_Z), 5, 0)
    for i in range(8):
        a = i * 40 + K._rng.uniform(-10, 10)
        r = K._rng.uniform(0.0, 0.3)
        t = K._rng.uniform(12, 30)
        h = min(K._rng.uniform(1.0, 1.5), (REACH - r) / math.sin(math.radians(t)))
        base = (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), BASE_Z)
        blade("BushGreen", 0.12, h, base, t, a)
    K.collider("Base", (0.3, 0.3, 0.1), (0, 0, -0.05))


K.run(build, tier="B")
