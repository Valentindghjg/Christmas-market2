"""Shared shapes for the CM2-VIBE3 greenery art: the bush lobe.

Units are studs, Z up, front = -Y, origin = footprint centre at ground. Values: docs/archive/plans/CM2-VIBE3.md;
final values also in DECISION_LOG ("CM2-VIBE3 greenery art (engineering)").
"""

import cm2_kit as K
import map_common as M


def lobe(part, radii, loc, jitter=0.1, snow_nz=0.75):
    """One faceted bush lobe: icosphere (80 faces) scaled by the half-extents `radii`, centred on loc,
    each vertex jittered by +-jitter (K.seed). The six axis points stay exact, so the lobe's bounding
    box is exactly loc +- radii. Faces: normal z > snow_nz SnowWhite, normal z < -0.15 BushGreenShade,
    else BushGreen; one mesh per key (the kit joins them per palette key)."""
    unit, faces = M.icosphere1()
    verts = []
    for v in unit:
        axis_point = max(abs(v[0]), abs(v[1]), abs(v[2])) > 0.999
        f = 1.0 if axis_point else 1.0 + K._rng.uniform(-jitter, jitter)
        verts.append(tuple(loc[a] + v[a] * radii[a] * f for a in range(3)))
    groups = {}
    for face in faces:
        n = M._normal(*(verts[i] for i in face))
        if n[2] > snow_nz:
            key = "SnowWhite"
        elif n[2] < -0.15:
            key = "BushGreenShade"
        else:
            key = "BushGreen"
        groups.setdefault(key, []).append(face)
    for key, group in groups.items():
        # the icosphere is wound outward; recalc can flip isolated faces on small patches (CM2-10c)
        M._emit(part, key, verts, group, recalc=False)
