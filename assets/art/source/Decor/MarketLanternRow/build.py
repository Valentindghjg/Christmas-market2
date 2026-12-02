"""MarketLanternRow (CM2-DECO2b step 3): four dark lamp posts with glowing lanterns, a sagging green
garland with red bows and warm string lights between them, three small snowy firs and a snow drift.

blender -b --factory-startup --python assets/art/source/Decor/MarketLanternRow/build.py -- --out assets/art/source/Decor/MarketLanternRow/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 10 x 2 x 7 (x, y, z).
Values: docs/plans/CM2-DECO2b.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import random
import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

POSTS = (-4.2, -1.4, 1.4, 4.2)
GARLAND_Z = 4.95
SAG = 0.7
# render round 1: 6 round balls r 0.2 per span left gaps (bead chain); 7 balls r 0.22 stretched 1.35
BALLS_PER_SPAN = 7
GARLAND_R = 0.22
GARLAND_STRETCH = 1.35


def lamp_post(x):
    K.box("Foot", "StoneGray", (0.6, 0.6, 0.3), (x, 0, 0.15), bevel=0.04)
    K.snow_cap((0.55, 0.55, 0.08), (x, 0, 0.3))
    K.cylinder("Post", "MetalDark", 0.12, 5.4, (x, 0, 3.0), verts=6)
    K.cylinder("Ring", "GoldAccent", 0.18, 0.12, (x, 0, 1.2))
    # lantern: base plate, glow body, four corner bars, pyramid roof, gold finial
    K.box("LanternBase", "MetalDark", (0.5, 0.5, 0.1), (x, 0, 5.75))
    K.box("Glow", "LightWarm", (0.36, 0.36, 0.55), (x, 0, 6.075))
    for dx in (-0.2, 0.2):
        for dy in (-0.2, 0.2):
            K.box("Frame", "MetalDark", (0.06, 0.06, 0.55), (x + dx, dy, 6.075))
    K.cone("LanternRoof", "MetalDark", 0.38, 0.05, 0.35, (x, 0, 6.525), rot=(0, 0, 45), verts=4)
    K.ball("Finial", "GoldAccent", 0.08, (x, 0, 6.75))
    # garland knot on the post with a red bow in front (narrow cone ends at the knot)
    K.ball("Garland", "NeedleGreen", 0.26, (x, 0.1, GARLAND_Z))
    K.ball("Bow", "RoofRed", 0.1, (x, -0.2, 4.85))
    K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (x + 0.18, -0.2, 4.85), rot=(0, 90, 0))
    K.cone("Bow", "RoofRed", 0.05, 0.18, 0.3, (x - 0.18, -0.2, 4.85), rot=(0, -90, 0))


def span(x0, x1, rng):
    """Garland swag: balls stretched along the curve and twisted at random, so they close into one rope."""
    xa, xb = x0 + 0.12, x1 - 0.12
    for k in range(BALLS_PER_SPAN):
        t = (k + 0.5) / BALLS_PER_SPAN
        x = xa + (xb - xa) * t
        z = GARLAND_Z - SAG * 4 * t * (1 - t)
        slope = -SAG * 4 * (1 - 2 * t) / (xb - xa)  # dz/dx of the sag curve
        ball = K.ball("Garland", "NeedleGreen", GARLAND_R, (x, 0.1, z))
        ball.scale = (GARLAND_STRETCH, 1.0, 1.0)
        ball.rotation_euler = (rng.uniform(0, math.tau), -math.atan(slope), 0)
    K.string_lights((xa, -0.1, 4.85), (xb, -0.1, 4.85), 5, sag=SAG, radius=0.12)


def build():
    K.seed(46)
    rng = random.Random(46)
    for x in POSTS:
        lamp_post(x)
    for x0, x1 in zip(POSTS, POSTS[1:]):
        span(x0, x1, rng)
    for x in (-2.8, 0.0, 2.8):
        K.fir(1.8, 0.5, (x, 0.35, 0.15), tiers=3)
    K.snow_cap((9.4, 1.0, 0.15), (0, 0.2, 0))
    K.collider("Body", (9.4, 1.4, 6.8), (0, 0.1, 3.4))


K.run(build, tier="A")
