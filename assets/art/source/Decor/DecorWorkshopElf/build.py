"""DecorWorkshopElf (CM2-DECORECON-m2, model 1): a workshop elf with a hammer beside a workbench
with a toy car and a lantern, a small fir and a gift on a round snowy wooden plinth. Static.

blender -b --factory-startup --python assets/art/source/Decor/DecorWorkshopElf/build.py -- --out assets/art/source/Decor/DecorWorkshopElf/model.blend

Origin = footprint centre on the ground, front -Y, studs, Z up. Envelope 4 x 4 x 6 (x, y, z).
Values: docs/plans/CM2-DECORECON-m2.md. One collider Body, no attachments.
Provenance: original, cm2 kit, 2026-12-05.
"""

import sys

sys.path[:0] = ["tools/art/kit"]
import cm2_kit as K  # noqa: E402

EX, EY = 0.7, 0.1  # elf centre


def plinth():
    K.cylinder("Base", "WoodWarmShade", 1.9, 0.3, (0, 0, 0.15), verts=10, bevel=0.04)
    K.cylinder("Snow", "SnowWhite", 1.85, 0.06, (0, 0, 0.33), verts=10)


def bench():
    K.box("Bench", "WoodWarm", (1.6, 1.2, 0.2), (-0.9, -0.3, 1.9), bevel=0.04)
    for dx in (-0.65, 0.65):
        for dy in (-0.45, 0.45):
            K.box("Bench", "WoodWarm", (0.18, 0.18, 1.5), (-0.9 + dx, -0.3 + dy, 1.05))
    # toy car with gold ball wheels
    K.box("Toy", "RoofRed", (0.6, 0.35, 0.3), (-0.9, -0.35, 2.15), bevel=0.03)
    for dx in (-0.2, 0.2):
        for dy in (-0.18, 0.18):
            K.ball("Trim", "GoldAccent", 0.09, (-0.9 + dx, -0.35 + dy, 2.0), detail=1)
    # lantern
    K.box("Trim", "MetalDark", (0.32, 0.32, 0.06), (-1.45, 0.05, 2.03))
    K.cone("Trim", "MetalDark", 0.24, 0.03, 0.15, (-1.45, 0.05, 2.46), rot=(0, 0, 45), verts=4)
    K.box("Glow", "LightWarm", (0.25, 0.25, 0.35), (-1.45, 0.05, 2.23))


def elf():
    for s in (-1, 1):
        K.box("Trim", "MetalDark", (0.35, 0.55, 0.3), (EX + s * 0.22, 0.0, 0.45), bevel=0.05)  # boots
        # Amendment 2: curled toe tips with bells
        K.cone("Trim", "MetalDark", 0.13, 0.03, 0.3, (EX + s * 0.22, -0.38, 0.42), rot=(90, 0, 0), verts=6)
        K.ball("Trim", "GoldAccent", 0.06, (EX + s * 0.22, -0.53, 0.42), detail=1)
        K.cylinder("Toy", "RoofRed", 0.16, 1.0, (EX + s * 0.22, EY, 1.1))  # legs
    K.cone("Tunic", "RoofGreen", 0.75, 0.45, 1.4, (EX, EY, 2.3))
    K.cylinder("Skin", "FabricCream", 0.78, 0.12, (EX, EY, 1.64), rot=(0, 0, 22.5))  # hem (Amendment 2)
    K.ball("Trim", "GoldAccent", 0.06, (EX, -0.45, 2.45), detail=1)  # buttons (Amendment 2)
    K.ball("Trim", "GoldAccent", 0.06, (EX, -0.38, 2.75), detail=1)
    K.cylinder("Trim", "MetalDark", 0.68, 0.15, (EX, EY, 2.05))  # belt
    K.box("Trim", "GoldAccent", (0.2, 0.06, 0.16), (EX, -0.6, 2.05))  # buckle
    K.cylinder("Skin", "FabricCream", 0.5, 0.15, (EX, EY, 3.05))  # collar
    # head
    K.ball("Skin", "FabricCream", 0.45, (EX, EY, 3.5), detail=2)
    for s in (-1, 1):
        K.cone("Skin", "FabricCream", 0.12, 0.02, 0.45, (EX + s * 0.47, EY, 3.6), rot=(0, s * 70, 0), verts=6)
        K.ball("Trim", "MetalDark", 0.07, (EX + s * 0.15, -0.30, 3.6), detail=1)  # eyes, seated (Amendment 2)
        K.ball("Toy", "RoofRed", 0.07, (EX + s * 0.25, -0.27, 3.42), detail=1)  # cheeks (Amendment 2)
    K.ball("Skin", "FabricCream", 0.09, (EX, -0.36, 3.45), detail=1)  # nose
    K.box("Trim", "MetalDark", (0.18, 0.05, 0.05), (EX, -0.31, 3.3))  # mouth (Amendment 2)
    # hat
    K.cylinder("Skin", "FabricCream", 0.5, 0.18, (EX, EY, 3.85))
    K.cone("Tunic", "RoofGreen", 0.48, 0.04, 1.4, (EX, 0.34, 4.6), rot=(-20, 0, 0))
    K.ball("Skin", "FabricCream", 0.15, (EX, 0.58, 5.25), detail=2)
    # arms, hands outward at the bottom
    for s in (-1, 1):
        K.cylinder("Tunic", "RoofGreen", 0.15, 1.0, (EX + s * 0.62, EY, 2.45), rot=(0, -s * 15, 0))
        K.ball("Skin", "FabricCream", 0.16, (EX + s * 0.75, EY, 1.95), detail=2)
    # hammer in the +x hand
    K.box("Bench", "WoodWarm", (0.08, 0.08, 0.7), (1.45, 0.1, 1.75))
    K.box("Trim", "MetalDark", (0.3, 0.14, 0.14), (1.45, 0.1, 1.43))


def extras():
    # Amendment 2: back right, visible beside the elf in the 3/4 view
    K.fir(2.2, 0.55, (1.35, 1.15, 0.3), tiers=4, trunk_key="WoodWarmShade")
    K.box("Toy", "RoofRed", (0.5, 0.5, 0.45), (1.2, -1.1, 0.525), bevel=0.03)
    K.box("Trim", "GoldAccent", (0.52, 0.1, 0.47), (1.2, -1.1, 0.525))
    K.box("Trim", "GoldAccent", (0.1, 0.52, 0.47), (1.2, -1.1, 0.525))


def build():
    K.seed(73)
    plinth()
    bench()
    elf()
    extras()
    K.collider("Body", (3.8, 3.8, 5.4), (0, 0, 2.7))


K.run(build, tier="A")
