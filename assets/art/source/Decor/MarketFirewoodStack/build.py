"""MarketFirewoodStack (CM2-DECO2a step 3): covered log store - sleepers, four posts, a red lean-to
roof (front lower) with snow, four nested rows of split logs with light end grain, a lantern on the
front-left post and a small snow drift. Differs from the open Props/WoodStack.

blender -b --factory-startup --python assets/art/source/Decor/MarketFirewoodStack/build.py -- --out assets/art/source/Decor/MarketFirewoodStack/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 5 x 3 x 4 (x, y, z).
Values: docs/plans/CM2-DECO2a.md. One collider Body, no attachments. Original model, cm2 kit.
Post heights reach just into the tilted roof underside (front 3.1, back 3.42) so no gap stays.
"""

import random
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

LOG_R = 0.32
ROWS = ((5, 0.52, -1.28), (4, 1.07, -0.96), (5, 1.62, -1.28), (4, 2.17, -0.96))


def build():
    K.seed(43)
    rng = random.Random(43)
    # base and frame
    for y in (-0.55, 0.55):
        K.box("Sleepers", "WoodWarmShade", (4.4, 0.3, 0.2), (0, y, 0.1), bevel=0.03)
    for x in (-2.0, 2.0):
        K.post("Posts", "WoodWarmShade", 3.1, (x, -0.75, 0), width=0.3)
        K.post("Posts", "WoodWarmShade", 3.42, (x, 0.75, 0), width=0.3)
    # lean-to roof, front lower
    K.box("Roof", "RoofRed", (4.8, 2.4, 0.2), (0, -0.05, 3.3), rot=(12, 0, 0), bevel=0.05)
    K.box("RoofEdge", "RoofRedShade", (4.9, 0.2, 0.25), (0, -1.22, 3.05), rot=(12, 0, 0), bevel=0.03)
    K.box("Snow", "SnowWhite", (4.7, 2.3, 0.18), (0, -0.05, 3.48), rot=(12, 0, 0), bevel=0.08)
    # logs: nested rows along X, each log along Y with a light end-grain disc on its front (-Y) end
    for count, z, x0 in ROWS:
        for k in range(count):
            x = x0 + 0.64 * k
            length = 1.5 + rng.uniform(-0.08, 0.08)
            twist = rng.uniform(0, 360 / 7)
            K.cylinder("Logs", "BarkBrown", LOG_R, length, (x, 0, z), rot=(90, twist, 0), verts=7)
            K.cylinder("EndGrain", "WoodWarm", 0.26, 0.04, (x, -length / 2 - 0.01, z), rot=(90, twist, 0), verts=7)
    # lantern on the front-left post: hook, short hanger, open frame, glow inside
    K.box("Hook", "MetalDark", (0.08, 0.35, 0.08), (-2.0, -0.95, 2.6))
    K.box("Hook", "MetalDark", (0.05, 0.05, 0.1), (-2.0, -1.1, 2.54))
    for z in (2.225, 2.475):
        K.box("Lantern", "MetalDark", (0.3, 0.3, 0.05), (-2.0, -1.1, z))
    for dx in (-0.125, 0.125):
        for dy in (-0.125, 0.125):
            K.box("Lantern", "MetalDark", (0.05, 0.05, 0.3), (-2.0 + dx, -1.1 + dy, 2.35))
    K.box("Glow", "LightWarm", (0.2, 0.2, 0.2), (-2.0, -1.1, 2.35))
    K.box("Drift", "SnowWhite", (1.0, 0.7, 0.2), (1.9, -1.1, 0.1), bevel=0.08)
    K.collider("Body", (4.4, 1.6, 3.4), (0, 0, 1.7))


K.run(build, tier="A")
