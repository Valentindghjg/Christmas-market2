"""AdventGingerbreadHut (CM2-DECO4a step 5): little gingerbread house with the gable to the front -
icing-snow roof, chimney, arched door, glowing windows with icing crosses, candy on the ridge,
gumdrops, two lollipops and a small snowy fir behind.

blender -b --factory-startup --python assets/art/source/Decor/AdventGingerbreadHut/build.py -- --out assets/art/source/Decor/AdventGingerbreadHut/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 5 x 5 x 5 (x, y, z).
Values: docs/plans/CM2-DECO4a.md. One collider Body, no attachments. Original model, cm2 kit.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

# render 1: candy at z 4.3 floated ~0.1 over the snowy ridge (plan allows +-0.1)
RIDGE_Z = 4.2


def house():
    K.snow_cap((4.6, 4.6, 0.2), (0, 0, 0))
    K.box("Walls", "WoodWarm", (3.4, 3.0, 2.4), (0, 0, 1.4), bevel=0.06)
    K.prism("Walls", "WoodWarm", 3.4, 3.0, 1.4, (0, 0, 2.6))
    K.gable_roof("Roof", "WoodWarmShade", 3.4, 3.0, 1.4, 2.6, overhang=0.4, thickness=0.25)
    # render 1: the plan box (z 3.5..4.5) floated over the roof on its outer side (roof top ~3.1 at x 1.15);
    # extended down to z 3.0 (top unchanged), the lower part is hidden in the roof
    K.box("Walls", "WoodWarm", (0.5, 0.5, 1.5), (0.9, 0.5, 3.75))
    K.snow_cap((0.6, 0.6, 0.12), (0.9, 0.5, 4.5))


def front():
    K.box("Door", "BarkBrown", (0.9, 0.1, 1.5), (0, -1.52, 0.95))
    K.cylinder("Door", "BarkBrown", 0.45, 0.1, (0, -1.52, 1.7), rot=(90, 0, 0))
    K.ball("Knob", "GoldAccent", 0.06, (0.28, -1.6, 0.95))
    for s in (-1, 1):
        K.box("Icing", "FabricCream", (0.1, 0.12, 1.5), (s * 0.5, -1.54, 0.95))
    K.box("Icing", "FabricCream", (3.5, 0.14, 0.12), (0, -1.52, 2.55))


def windows():
    for s in (-1, 1):
        # front windows
        K.box("Glow", "LightWarm", (0.6, 0.08, 0.6), (s * 1.05, -1.52, 1.6))
        K.box("Icing", "FabricCream", (0.08, 0.1, 0.6), (s * 1.05, -1.55, 1.6))
        K.box("Icing", "FabricCream", (0.6, 0.1, 0.08), (s * 1.05, -1.55, 1.6))
        K.box("Icing", "FabricCream", (0.75, 0.16, 0.08), (s * 1.05, -1.56, 1.26))
        # side windows (crosses rotated 90 degrees about Z)
        K.box("Glow", "LightWarm", (0.08, 0.6, 0.6), (s * 1.72, 0, 1.6))
        K.box("Icing", "FabricCream", (0.08, 0.1, 0.6), (s * 1.75, 0, 1.6), rot=(0, 0, 90))
        K.box("Icing", "FabricCream", (0.6, 0.1, 0.08), (s * 1.75, 0, 1.6), rot=(0, 0, 90))
    K.cylinder("Glow", "LightWarm", 0.25, 0.08, (0, -1.52, 3.1), rot=(90, 0, 0))


def candy():
    for y in (-1.6, -0.8, 0, 0.8, 1.6):
        K.ball("Candy", "RoofRed", 0.14, (0, y, RIDGE_Z))
    for s in (-1, 1):
        K.ball("Candy", "RoofRed", 0.12, (s * 1.0, -1.65, 0.32))
        K.cone("Gumdrop", "RoofGreen", 0.18, 0.08, 0.2, (s * 1.45, -1.7, 0.3), verts=6)
        K.cylinder("Icing", "FabricCream", 0.04, 1.0, (s * 2.0, -1.9, 0.7))
        part, key = ("Candy", "RoofRed") if s < 0 else ("Gumdrop", "RoofGreen")
        K.cylinder(part, key, 0.3, 0.08, (s * 2.0, -1.9, 1.45), rot=(90, 0, 0), verts=10)


def build():
    K.seed(54)
    house()
    front()
    windows()
    candy()
    K.fir(1.6, 0.45, (-1.95, 1.95, 0.2), tiers=3)
    K.collider("Body", (4.0, 3.6, 4.4), (0, 0, 2.2))


K.run(build, tier="A")
