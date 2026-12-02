"""FrostIceLantern (CM2-DECO4c step 2): ice-block lantern (four ice pillars, ice slabs, pyramid ice roof
with icicles and a snowflake finial) around a warm glowing core, on a snowy stone plinth. Static.

blender -b --factory-startup --python assets/art/source/Decor/FrostIceLantern/build.py -- --out assets/art/source/Decor/FrostIceLantern/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 2 x 2 x 6 (x, y, z).
Values: docs/plans/CM2-DECO4c.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402


def plinth():
    K.snow_cap((1.9, 1.9, 0.08), (0, 0, 0))
    K.box("Base", "StoneGray", (1.3, 1.3, 1.6), (0, 0, 0.88), bevel=0.05)
    K.snow_cap((1.2, 1.2, 0.1), (0, 0, 1.68))


def ice():
    K.box("Ice", "GlassBlue", (1.1, 1.1, 0.16), (0, 0, 1.86), bevel=0.03)
    for x in (-0.45, 0.45):
        for y in (-0.45, 0.45):
            K.box("Ice", "GlassBlue", (0.22, 0.22, 1.7), (x, y, 2.79), bevel=0.03)
    K.box("Ice", "GlassBlue", (1.2, 1.2, 0.2), (0, 0, 3.74), bevel=0.04)
    K.cone("Ice", "GlassBlue", 0.85, 0.1, 0.7, (0, 0, 4.19), rot=(0, 0, 45), verts=4)
    for x in (-0.25, 0, 0.25):
        K.cone("Ice", "GlassBlue", 0.06, 0, 0.3, (x, -0.58, 3.54), rot=(180, 0, 0), verts=4)


def glow():
    K.cylinder("Glow", "LightWarm", 0.25, 0.9, (0, 0, 2.39), verts=8)
    K.cone("Glow", "LightWarm", 0.12, 0.01, 0.3, (0, 0, 2.99), verts=6)


def finial():
    for k in range(3):
        K.box("Flake", "SnowWhite", (0.08, 0.06, 0.6), (0, 0, 4.8), rot=(0, 60 * k, 0))


def build():
    K.seed(62)
    plinth()
    ice()
    glow()
    finial()
    K.collider("Body", (1.3, 1.3, 5.1), (0, 0, 2.55))


K.run(build, tier="A")
