"""FrostCrystalFir (CM2-DECO4c step 5): frosted silver fir in a stone pot with ice-blue baubles and warm
lights on its three lower tiers, an ice snowflake on top and a blue gift beside the pot. Static.

blender -b --factory-startup --python assets/art/source/Decor/FrostCrystalFir/build.py -- --out assets/art/source/Decor/FrostCrystalFir/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 3 x 3 x 7 (x, y, z).
Values: docs/plans/CM2-DECO4c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import math
import sys

from mathutils import Vector

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

# K.fir(5.0, 1.3, (0, 0, 0.7), tiers=4): tier bottoms, radii, bauble angles and light offsets (plan step 5)
TIERS = ((1.4, 1.3, [270 + 72 * k for k in range(5)], 36),
         (2.475, 0.988, [225 + 90 * k for k in range(4)], 45),
         (3.55, 0.676, [270 + 120 * k for k in range(3)], 60))
FLAKE = Vector((0, 0, 6.4))


def pot():
    K.cylinder("Pot", "StoneGray", 0.75, 0.6, (0, 0, 0.3), verts=10, bevel=0.04)
    K.cylinder("Pot", "StoneGray", 0.8, 0.12, (0, 0, 0.6), verts=10)
    K.cylinder("Snow", "SnowWhite", 0.7, 0.1, (0, 0, 0.68), verts=10)


def on_tier(z_b, r, phi):
    a = math.radians(phi)
    return (0.9 * r * math.cos(a), 0.9 * r * math.sin(a), z_b + 0.1)


def baubles():
    for z_b, r, angles, offset in TIERS:
        for phi in angles:
            K.ball("Crystals", "GlassBlue", 0.11, on_tier(z_b, r, phi))
            K.ball("Lights", "LightWarm", 0.07, on_tier(z_b, r, phi + offset))


def flake():
    K.ball("Crystals", "GlassBlue", 0.14, tuple(FLAKE))
    for k in range(6):
        a = math.radians(60 * k)
        d = Vector((math.sin(a), 0, math.cos(a)))
        K.box("Crystals", "GlassBlue", (0.08, 0.08, 0.5), tuple(FLAKE + 0.25 * d), rot=(0, 60 * k, 0))


def gift():
    K.box("Gift", "NeedleBlue", (0.45, 0.45, 0.4), (0.95, -0.95, 0.2), bevel=0.03)
    K.box("Snow", "SnowWhite", (0.47, 0.1, 0.42), (0.95, -0.95, 0.21))
    K.box("Snow", "SnowWhite", (0.1, 0.47, 0.42), (0.95, -0.95, 0.21))


def build():
    K.seed(65)
    pot()
    K.fir(5.0, 1.3, (0, 0, 0.7), tiers=4, needle_key="NeedleSilver")
    baubles()
    flake()
    gift()
    K.collider("Body", (2.6, 2.6, 6.9), (0, 0, 3.45))


K.run(build, tier="A")
