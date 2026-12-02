"""TreeNet (CM2-NET2 step 4): net sleeve for a squeezed tree of height 10 - a diamond lattice of cream
strands between seven rings, gathered by a tie at the foot and at the tip.

blender -b --factory-startup --python assets/art/source/Props/TreeNet/build.py -- --out assets/art/source/Props/TreeNet/model.blend

Origin = tree foot, front -Y, studs, Z up. Values: docs/plans/CM2-NET2.md. NET1 scales it with
ScaleTo(treeHeight / 10) and puts NetBase on the tree foot. No collider.
The lattice is built as diamond quads (each spans three rings) so the Wireframe modifier turns
exactly the ring-to-ring diagonals and the apex strands into strands, with no horizontal ring edges.
Original model, cm2 kit.
"""

import math
import sys

sys.path[:0] = ["tools/art/kit"]
import bmesh  # noqa: E402
import bpy  # noqa: E402

import cm2_kit as K  # noqa: E402

RING_Z = (1.6, 3.0, 4.2, 5.4, 6.6, 7.8, 8.8)
RING_R = (1.45, 1.65, 1.5, 1.3, 1.05, 0.8, 0.5)
PER_RING = 12  # fallback when over budget: 10 per ring, odd rings turned 18 deg
FOOT = (0.0, 0.0, 0.9)
TIP = (0.0, 0.0, 9.7)
STRAND = 0.05


def lattice():
    n = PER_RING
    step = 2 * math.pi / n
    verts = []
    for i, (z, r) in enumerate(zip(RING_Z, RING_R)):
        turn = step / 2 if i % 2 else 0.0  # odd rings turned half a step (15 deg at 12)
        verts += [(r * math.cos(turn + step * j), r * math.sin(turn + step * j), z) for j in range(n)]
    foot, tip = len(verts), len(verts) + 1
    verts += [FOOT, TIP]
    v = lambda i, j: i * n + j % n  # noqa: E731
    rings = len(RING_Z)
    faces = []
    for m in range(rings):  # m = middle ring of the diamond
        for j in range(n):
            # neighbours of ring m have the other parity; ring m vertex j and j+1 bracket them
            lo = foot if m == 0 else (v(m - 1, j) if m % 2 == 0 else v(m - 1, j + 1))
            hi = tip if m == rings - 1 else (v(m + 1, j) if m % 2 == 0 else v(m + 1, j + 1))
            faces.append((lo, v(m, j + 1), hi, v(m, j)))
    return verts, faces


def build():
    K.seed(34)
    verts, faces = lattice()
    obj = K._mesh_object("Strands_FabricCream", verts, faces)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    mod = obj.modifiers.new("Wireframe", "WIREFRAME")
    mod.thickness = STRAND
    mod.offset = 0.0
    mod.use_even_offset = True
    mod.use_replace = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    K._finish_shape(obj, "Strands", "FabricCream", (0, 0, 0), (0, 0, 0), 0.0)
    K.cylinder("Ties", "FabricCreamShade", 0.35, 0.3, (0, 0, 0.9), verts=8)
    K.cylinder("Ties", "FabricCreamShade", 0.2, 0.25, (0, 0, 9.75), verts=8)
    K.attachment("NetBase", (0, 0, 0))


K.run(build, tier="A")
