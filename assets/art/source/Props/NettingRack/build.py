"""NettingRack (CM2-NET2 step 3): wooden tree rack for the electric netting machine - sleepers, two
beams and a deck board with five steel tree holders, a back rail with snow.

blender -b --factory-startup --python assets/art/source/Props/NettingRack/build.py -- --out assets/art/source/Props/NettingRack/model.blend

Origin = ground pivot, front -Y, studs, Z up. Values: docs/plans/CM2-NET2.md.
Slot1..Slot5 sit on the holder tops (z 1.0), x ascending; the rail is at the back (+Y).
Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

SLOTS = (-3.2, -1.6, 0.0, 1.6, 3.2)


def build():
    K.seed(33)
    for k in range(6):
        K.box("Sleeper", "WoodWarmShade", (0.3, 1.8, 0.2), (-3.75 + 1.5 * k, 0, 0.1), bevel=0.03)
    K.planks("Beam", "WoodWarm", 2, (8.0, 0.3, 0.3), (0, -0.6, 0.35), (0, 1.2, 0), jitter=0.03)
    K.box("Board", "WoodWarmShade", (8.0, 1.0, 0.1), (0, 0, 0.55), bevel=0.03)
    for x in SLOTS:
        K.cylinder("Holder", "StoneGray", 0.35, 0.4, (x, 0, 0.8), verts=8)
    for x in (-3.9, 3.9):
        K.post("Post", "WoodWarm", 1.6, (x, 0.75, 0), width=0.25)
    K.box("Rail", "WoodWarm", (8.0, 0.15, 0.15), (0, 0.75, 1.5), bevel=0.03)
    K.snow_cap((8.0, 0.3, 0.12), (0, 0.75, 1.575))
    K.collider("Rack", (8, 1.8, 1.0), (0, 0, 0.5))
    for i, x in enumerate(SLOTS, start=1):
        K.attachment("Slot%d" % i, (x, 0, 1.0))


K.run(build, tier="B")
