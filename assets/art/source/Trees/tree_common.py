"""Shared builder for the CM2-12 trees (16 sale species x 3 sizes, 2 special trees x 3 sizes (CM2-FIRSMALL-B);
CM2-G9d adds the HQ 2 four, CM2-G9d-c adds HQ 3/4; CM2-EVENTROBUX-m adds 3 event specials x 3 sizes).

Each Trees/<Species>/<Size>/build.py calls build("<Species>", "<Size>") through K.run.
Geometry: stacked star-rimmed cones (star_cone) with a dark inner core, a snow band on
every tier, a leader, a six-sided trunk with a root flare, plus a per-species accent
(frost undersides, gold topper, berry clusters, upright cones). Units are studs, Z up, front = -Y,
origin = trunk foot. Values: docs/archive/plans/CM2-12.md; final values also in DECISION_LOG.
"""

import math

import bmesh
import cm2_kit as K

# Size classes: total height H (incl. leader/topper), class radius R, model seed offset.
SIZES = {
    "Small": {"H": 6.0, "R": 1.9},
    "Medium": {"H": 8.0, "R": 2.5},
    "Large": {"H": 10.0, "R": 3.1},
}
SPECIAL_SIZES = {"Small": {"H": 6.24, "R": 2.02}, "Medium": {"H": 8.32, "R": 2.66}, "Large": {"H": 10.4, "R": 3.3}}  # CM2-FIRSMALL-B: sale ratio x 1.04 / 1.065

# Species table (plan CM2-12). r: factor x class R, or "abs" for an absolute radius.
# tiers: per size. t: visible trunk / H. taper: radius loss bottom -> top tier.
# hf: tier height / crown (CM2-VIBE5). p, inner: star rim points and notch ratio.
# droop: point drop as a fraction of tier height (negative = tips turn up).
# snow: snow share of a tier's visible band (step / h). accent: extra parts.
# p_size: per-size p override (CM2-VIBE5 budget fallback: FrasierFir Small 8 -> 7, 800 tris).
# cone_key: palette key of the upright cones for accent "cones" (CM2-G9d-c).
# CM2-G9d-c shape keys (the defaults keep every older model identical):
# profile (1.0): tier radius R x (1 - taper x (i/(n-1)) ** profile); above 1 the crown stays wide longer (column).
# lean (0.0): tier i and its parts shift lean x R x (i/(n-1)) ** 3 along +X, cubic, clamped by LEAN_STEP (weeping).
# nod (0.0): leader tilt toward +X in degrees, about the leader base (arched top).
# snow_on (True): False skips the snow bands (cedar: snow on hanging points always shards).
# core_h (1.0): dark core height as a share of the crown, from the crown base.
# CM2-VIBE5: 8 / 9 / 10 overlapping tiers (specials 10), lush keys; B3 sets the specials' keys.
SPECIES = {
    "DouglasFir": {
        "needle": "NeedleLushGreen", "core": "NeedleLushGreenShade", "r": 1.0,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.138, "taper": 0.75, "hf": 0.34, "p": 9, "inner": 0.88,
        "droop": 0.102, "snow": 0.27,  # plan 0.45; VIBE5 round 3 (drooping points read white-dominant)
        "leader": 0.10, "trunk_top": None, "accent": None, "seed": 101,
    },
    "FrasierFir": {
        "needle": "NeedleLushDeep", "core": "NeedleLushDeepShade", "r": 0.85,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.10, "taper": 0.80, "hf": 0.34, "p": 8, "inner": 0.82,
        "droop": -0.06, "snow": 0.40, "p_size": {"Small": 7},
        "leader": 0.10, "trunk_top": None, "accent": "frost", "seed": 202,
    },
    "NobleFir": {
        "needle": "NeedleLushSage", "core": "NeedleLushSageShade", "r": 1.0,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.14, "taper": 0.70, "hf": 0.30, "p": 7, "inner": 0.70,
        "droop": -0.04, "snow": 0.50, "leader": 0.10, "trunk_top": None, "accent": None, "seed": 303,  # was 0.85: poked through the top tier (VIBE5)
    },
    "BlueSpruce": {
        "needle": "NeedleLushBlue", "core": "NeedleLushBlueShade", "r": 1.0,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.08, "taper": 0.82, "hf": 0.34, "p": 11, "inner": 0.86,
        "droop": 0.0, "snow": 0.35, "leader": 0.14, "trunk_top": None, "accent": None, "seed": 404,
    },
    # CM2-G9d part M: the four HQ 2 species (plan docs/plans/CM2-G9d.md).
    "BalsamFir": {  # narrow, dense, dark
        "needle": "NeedleLushBalsam", "core": "NeedleLushBalsamShade", "r": 0.80,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.10, "taper": 0.80, "hf": 0.34, "p": 9, "inner": 0.84,
        "droop": 0.04, "snow": 0.35, "leader": 0.12, "trunk_top": None, "accent": None, "seed": 707,
    },
    "NorwaySpruce": {  # hanging tips
        "needle": "NeedleLushNorway", "core": "NeedleLushNorwayShade", "r": 1.0,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.10, "taper": 0.78, "hf": 0.34, "p": 10, "inner": 0.86,
        "droop": 0.14, "snow": 0.27, "leader": 0.10, "trunk_top": None, "accent": None, "seed": 808,
    },
    "EasternWhitePine": {  # soft, open
        "needle": "NeedleLushPine", "core": "NeedleLushPineShade", "r": 1.05,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.16, "taper": 0.70, "hf": 0.30, "p": 7, "inner": 0.80,  # plan 0.66; G9d review (snow broke into shards)
        "droop": 0.06, "snow": 0.42, "leader": 0.08, "trunk_top": None, "accent": None, "seed": 909,  # plan snow 0.30; G9d review (continuous bands)
    },
    "ConcolorFir": {  # silvery
        "needle": "NeedleLushConcolor", "core": "NeedleLushConcolorShade", "r": 0.95,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.12, "taper": 0.76, "hf": 0.32, "p": 8, "inner": 0.78,
        "droop": -0.03, "snow": 0.40, "p_size": {"Small": 7},  # budget fallback as Frasier: Small p 8 = 812 > 800 tris
        "leader": 0.10, "trunk_top": None, "accent": "frost", "seed": 1010,
    },
    # CM2-G9d-c: HQ 3/4 species (plan docs/plans/CM2-G9d-c.md)
    "SerbianSpruce": {  # slender spire
        "needle": "NeedleLushSerbian", "core": "NeedleLushSerbianShade", "r": 0.70,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.10, "taper": 0.80, "hf": 0.34, "p": 8, "inner": 0.84,
        "droop": 0.10, "snow": 0.30, "p_size": {"Small": 7},
        "leader": 0.12, "trunk_top": None, "accent": "frost", "seed": 1111,
    },
    "NordmannFir": {  # full, glossy
        "needle": "NeedleLushNordmann", "core": "NeedleLushNordmannShade", "r": 1.0,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.10, "taper": 0.78, "hf": 0.34, "p": 10, "inner": 0.88,
        "droop": -0.02, "snow": 0.38, "leader": 0.10, "trunk_top": None, "accent": None, "seed": 1212,
    },
    "KoreanFir": {  # broad base, violet cones
        "needle": "NeedleLushKorean", "core": "NeedleLushKoreanShade", "r": 0.95,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.08, "taper": 0.66, "hf": 0.30, "p": 8, "inner": 0.80,
        "droop": -0.05, "snow": 0.45, "cone_key": "ConeViolet",
        "leader": 0.08, "trunk_top": None, "accent": "cones", "seed": 1313,
    },
    "SpanishFir": {  # stiff, blue-grey
        "needle": "NeedleLushPinsapo", "core": "NeedleLushPinsapoShade", "r": 0.90,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.12, "taper": 0.78, "hf": 0.36, "p": 11, "inner": 0.90,
        "droop": -0.08, "snow": 0.36, "leader": 0.10, "trunk_top": None, "accent": None, "seed": 1414,
    },
    "GoldenSpruce": {  # golden tips
        "needle": "NeedleLushGolden", "core": "NeedleLushGoldenShade", "r": 1.0,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.10, "taper": 0.80, "hf": 0.34, "p": 10, "inner": 0.86,
        "droop": 0.04, "snow": 0.30, "leader": 0.12, "trunk_top": None, "accent": None, "seed": 1515,
    },
    "BlueIceCypress": {  # column
        "needle": "NeedleLushIce", "core": "NeedleLushIceShade", "r": 0.62,
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.04, "taper": 0.85, "p": 8, "inner": 0.90,
        "hf": 0.24, "profile": 3.0,  # plan hf 0.42 / profile 2.6; G9d-c review (read as a bullet with a bare spire)
        "droop": -0.04, "snow": 0.28,  # plan 0.18; G9d-c review (thin bands on the upper tiers broke into shards)
        "leader": 0.04, "trunk_top": None, "accent": None, "seed": 1616,
    },
    "WeepingBlueAtlasCedar": {  # weeping, arched
        "needle": "NeedleLushAtlas", "core": "NeedleLushAtlasShade", "r": 0.85,
        "tiers": {"Small": 6, "Medium": 7, "Large": 8},
        "t": 0.12, "taper": 0.70, "hf": 0.42, "p": 9, "lean": 0.35, "core_h": 0.6,
        "inner": 0.80,  # plan 0.70; G9d-c review (deep notches made thin spiky points)
        "droop": 0.30,  # plan 0.40; G9d-c review (snow on the long hanging points read as grey shards)
        "snow": 0.16, "nod": 35,
        "leader": 0.14,  # plan 0.08; G9d-c Amendment 2 (the nodding leader carries the arch)
        "snow_on": False,  # G9d-c Amendment 2 (snow on hanging points always shards)
        "trunk_top": None, "accent": None, "seed": 1717,
    },
    "GiantNobleFir": {  # tall trunk, teal
        "needle": "NeedleLushGiantNoble", "core": "NeedleLushGiantNobleShade",
        "r": 0.95,  # plan 1.05; G9d-c Amendment 2 (new species stay within class R)
        "tiers": {"Small": 8, "Medium": 9, "Large": 10},
        "t": 0.16, "taper": 0.66, "hf": 0.28, "p": 7, "inner": 0.72,
        "droop": -0.06, "snow": 0.46, "leader": 0.06, "trunk_top": None, "accent": "frost", "seed": 1818,
    },
    "FrostcrownFir": {
        "needle": "NeedleLushSilver", "core": "NeedleLushSilverShade", "r": "abs",
        "tiers": {"Small": 8, "Medium": 9, "Large": 10}, "special": True,
        "t": 0.10, "taper": 0.75, "hf": 0.34, "p": 9, "inner": 0.78,
        "droop": 0.10, "snow": 0.24,  # plan 0.60; VIBE5 B3 rounds 2-3 (drooping points read white-dominant)
        "leader": 0.10, "trunk_top": None, "accent": "frost+topper", "seed": 505,
    },
    "HollyberrySpruce": {
        "needle": "NeedleLushHolly", "core": "NeedleLushHollyShade", "r": "abs",
        "tiers": {"Small": 8, "Medium": 9, "Large": 10}, "special": True,
        "t": 0.08, "taper": 0.82, "hf": 0.34, "p": 11, "inner": 0.86,
        "droop": 0.0, "snow": 0.32,  # plan 0.40; VIBE5 B3 round 2 (bands read striped, berries lost)
        "leader": 0.10, "trunk_top": None, "accent": "berries", "seed": 606,
    },
    # CM2-EVENTROBUX-m: three event specials (plan docs/plans/CM2-EVENTROBUX-m.md)
    "CandlelightFir": {  # deep green, cream candles with warm flames
        "needle": "NeedleLushCandle", "core": "NeedleLushCandleShade", "r": "abs",
        "tiers": {"Small": 8, "Medium": 9, "Large": 10}, "special": True,
        "t": 0.10, "taper": 0.80, "hf": 0.34, "p": 9, "inner": 0.80,
        "droop": 0.04, "snow": 0.22, "leader": 0.10, "trunk_top": None, "accent": "candles", "seed": 1919,
    },
    "StarlightSpruce": {  # slim teal, gold stars, sparkles, star topper
        "needle": "NeedleLushStar", "core": "NeedleLushStarShade", "r": "abs",
        "tiers": {"Small": 8, "Medium": 9, "Large": 10}, "special": True,
        "t": 0.08, "taper": 0.86, "hf": 0.32, "p": 10, "inner": 0.84,
        "droop": -0.04, "snow": 0.28, "leader": 0.10, "trunk_top": None, "accent": "stars+topper", "seed": 2020,
    },
    "SnowberryPine": {  # broad, soft, heavy snow, white berries under the tips
        "needle": "NeedleLushSnowberry", "core": "NeedleLushSnowberryShade", "r": "abs",
        "tiers": {"Small": 8, "Medium": 9, "Large": 10}, "special": True,
        "t": 0.10, "taper": 0.70, "hf": 0.36, "p": 7, "inner": 0.72, "profile": 1.3,
        "droop": 0.10, "snow": 0.50, "leader": 0.06, "trunk_top": None, "accent": "pearls", "seed": 2121,
    },
}

R_TOP = 0.15  # top ring radius of a tier, as a fraction of its rim radius
SNOW_OVER = 0.03  # snow band ends this fraction of the tier height above the next tier's base (plan 0.10; VIBE5 round 2)
SNOW_SCALE = 1.04
SNOW_LIFT = 0.06  # studs above the tier surface
FROST_DEPTH = 0.12  # frost underside depth, fraction of tier height
FROST_INNER = 0.88  # frost skirt narrows to this fraction of the rim radius
CORE_RATIO = 0.45
TOPPER_SIZE = 1.0  # star across (studs)
TOPPER_THICK = 0.3
TOPPER_LIFT = 0.45  # star centre above the leader tip
BERRY_R = 0.16
BERRY_CLUSTERS = (2, 2, 2, 2, 1, 1)  # clusters per tier, bottom tier first (tiers 1-6)
CONE_TIERS = 4  # accent "cones": on tiers n-5 .. n-2 (CM2-G9d-c)
CONES_PER_TIER = 2
CONE_RADIUS = 0.9  # plan 0.6; G9d-c review (cones sat under the next tier, only violet slivers showed)
LEAN_STEP = 0.8  # a tier's lean-side rim never passes the tier below (CM2-G9d-c)
# CM2-EVENTROBUX-m accents (candles, stars, pearls)
ACCENT_COUNTS = (3, 3, 3, 2, 2, 2, 1)  # candles / stars per tier, bottom tier first (tiers 1-7); plan (2, 2, 2, 2, 1, 1, 1), review round 3 (too few read from the front)
CANDLE_R, CANDLE_H, CANDLE_INSET = 0.09, 0.44, 0.30  # plan 0.07 / 0.32; review round 2 (candles too thin to read)
FLAME_R, FLAME_H = 0.075, 0.22  # plan 0.055 / 0.16; review round 2
STAR_SIZE, STAR_THICK, STAR_INSET = 0.52, 0.14, 0.28  # plan 0.36 / 0.10; review round 2 (stars lost at range)
STAR_LIFT = 0.22  # star centre above the ridge, x STAR_SIZE (plan 0.5: the lower points floated above the tier)
SPARKLE_R, SPARKLE_INSET = 0.09, 0.22  # plan R 0.07; review round 2
PEARL_INSET = 0.12
PEARL_LIFT = -1.2 * BERRY_R  # hang under the point tips, below the snow


def star_cone(part, key, R, r_top, depth, loc, twist, p, inner, droop, cap_bottom=True, rot=(0, 0, 0),
              cap_top=True):
    """Star-rimmed cone: a bottom ring of 2p vertices (points at radius R, lowered by
    droop x depth; notches at R x inner), a top ring of p vertices at r_top above the
    points, closed top (unless cap_top=False, for tops hidden inside the next tier) and
    (unless cap_bottom=False, for hidden bottoms) closed bottom."""
    K._check(part, key)
    verts = []
    for k in range(2 * p):
        a = twist + k * math.pi / p
        if k % 2 == 0:
            verts.append((R * math.cos(a), R * math.sin(a), -droop * depth))
        else:
            verts.append((R * inner * math.cos(a), R * inner * math.sin(a), 0.0))
    for j in range(p):
        a = twist + j * 2 * math.pi / p
        verts.append((r_top * math.cos(a), r_top * math.sin(a), depth))
    b = lambda k: k % (2 * p)  # noqa: E731
    t = lambda j: 2 * p + j % p  # noqa: E731
    faces = []
    for j in range(p):
        faces.append((b(2 * j), b(2 * j + 1), t(j)))
        faces.append((b(2 * j + 1), b(2 * j + 2), t(j + 1), t(j)))
    if cap_top:
        faces.append(tuple(t(j) for j in range(p)))
    if cap_bottom:
        faces.append(tuple(b(2 * j + 1) for j in reversed(range(p))))  # inner p-gon
        for j in range(p):
            faces.append((b(2 * j + 1), b(2 * j), b(2 * j - 1)))  # one ear per point
    obj = K._mesh_object("%s__%s" % (part, key), verts, faces)
    if cap_bottom:  # closed: let bmesh confirm outward normals; open bands keep the CCW winding above
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()
    return K._finish_shape(obj, part, key, loc, rot, 0)


def _tier_band(tier, f0, f1, scale, lift):
    """Star band hugging a tier's side surface between height fractions f0 and f1."""
    Ri, h, p, inner, droop = tier["R"], tier["h"], tier["p"], tier["inner"], tier["droop"]
    outer0 = Ri * (1 - (1 - R_TOP) * f0)
    notch0 = Ri * inner * (1 - f0) + Ri * R_TOP * math.cos(math.pi / p) * f0
    outer1 = Ri * (1 - (1 - R_TOP) * f1)
    depth = (f1 - f0) * h
    # tier point edge at f0 sits droop*h*(1-f0) below the notch line
    band_droop = droop * h * (1 - f0) / depth
    return {
        "R": outer0 * scale, "r_top": outer1 * scale, "depth": depth,
        "z": tier["z"] + f0 * h + lift, "inner": notch0 / outer0,
        "droop": band_droop, "twist": tier["twist"], "p": p, "x": tier["x"],
    }


def _ridge_point(tier, radius, angle, lift):
    """Point on the upper surface of a tier, along the ridge of the star point at angle."""
    Ri, h, droop = tier["R"], tier["h"], tier["droop"]
    f = (Ri - radius) / ((1 - R_TOP) * Ri)
    z = tier["z"] - droop * h + f * (1 + droop) * h + lift
    return (tier["x"] + radius * math.cos(angle), radius * math.sin(angle), z)


def _star(part, centre, size, thick, yaw=0.0):
    """Faceted 5-point gold star, upright; yaw 0 faces -Y, yaw turns it about Z (CM2-EVENTROBUX-m)."""
    outer, inner_r = size / 2, size / 2 * 0.45
    cx, cy, cz = centre
    cs, sn = math.cos(yaw), math.sin(yaw)

    def at(dx, dy, dz):
        return (cx + dx * cs - dy * sn, cy + dx * sn + dy * cs, cz + dz)

    verts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        r = outer if k % 2 == 0 else inner_r
        verts.append(at(r * math.cos(a), 0.0, r * math.sin(a)))
    verts.append(at(0.0, -thick / 2, 0.0))  # front apex
    verts.append(at(0.0, thick / 2, 0.0))  # back apex
    faces = []
    for k in range(10):
        faces.append((k, (k + 1) % 10, 10))
        faces.append(((k + 1) % 10, k, 11))
    K._check(part, "GoldAccent")
    obj = K._mesh_object("%s__GoldAccent" % part, verts, faces)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    K._finish_shape(obj, part, "GoldAccent", (0, 0, 0), (0, 0, 0), 0)


def _topper(centre):
    """Faceted 5-point gold star, upright, facing -Y, with a short gold stem."""
    _star("Topper", centre, TOPPER_SIZE, TOPPER_THICK)


def _clusters(tiers, p, counts):
    """(tier index, point angle) per accent, bottom tier first; golden-angle spread over the points."""
    golden = math.pi * (3 - math.sqrt(5))
    k = 0
    for i, count in enumerate(counts):
        tier = tiers[i]
        for _ in range(count):
            point = int(round(k * golden / (2 * math.pi / p) + i * 3)) % p
            yield i, tier["twist"] + point * 2 * math.pi / p
            k += 1


def _berry_clusters(tiers, p, counts, part, key, inset, lift):
    """Three-ball clusters along the tangent of a star point's ridge."""
    for i, angle in _clusters(tiers, p, counts):
        tier = tiers[i]
        cx, cy, cz = _ridge_point(tier, tier["R"] - inset, angle, lift)
        tx, ty = -math.sin(angle), math.cos(angle)  # tangent
        for m in range(3):
            a = m * 2 * math.pi / 3 + 0.5
            off_t, off_z = 0.15 * math.cos(a), 0.13 * math.sin(a)
            K.ball(part, key, BERRY_R, (cx + tx * off_t, cy + ty * off_t, cz + off_z), detail=0)


def build(species, size):
    sp = SPECIES[species]
    cls = SPECIAL_SIZES[size] if sp.get("special") else SIZES[size]
    H = cls["H"]
    R = cls["R"] if sp["r"] == "abs" else cls["R"] * sp["r"]
    n = sp["tiers"][size]
    p, inner, droop, taper = sp.get("p_size", {}).get(size, sp["p"]), sp["inner"], sp["droop"], sp["taper"]
    profile, lean, core_h = sp.get("profile", 1.0), sp.get("lean", 0.0), sp.get("core_h", 1.0)
    nod, snow_on = sp.get("nod", 0.0), sp.get("snow_on", True)
    accent = sp["accent"] or ""
    K.seed(sp["seed"] + list(SIZES).index(size))

    tip = H - (TOPPER_LIFT + TOPPER_SIZE / 2 if "topper" in accent else 0.0)
    leader_h = sp["leader"] * H
    crown_top = tip - 0.85 * leader_h  # leader base sinks 15% into the top tier
    h_guess = (crown_top - sp["t"] * H) * sp["hf"]
    base = sp["t"] * H + max(droop, 0.0) * h_guess  # bottom points end at t x H
    crown = crown_top - base
    h = sp["hf"] * crown
    step = (crown - h) / (n - 1)
    s_vis = step / h  # visible band of a tier, as a fraction of its height

    tiers = []
    for i in range(n):
        tiers.append({
            "R": R * (1 - taper * i**profile / (n - 1) ** profile), "h": h, "z": base + i * step,
            "x": lean * R * (i / (n - 1)) ** 3,
            "p": p, "inner": inner, "droop": droop,
            "twist": K._rng.uniform(0, 2 * math.pi / p),
        })
        if i > 0:
            prev = tiers[i - 1]
            tiers[i]["x"] = min(tiers[i]["x"], prev["x"] + LEAN_STEP * (prev["R"] - tiers[i]["R"]))

    # trunk and root flare
    trunk_top = (sp["trunk_top"] or 0.0) * H or base + 0.5 * crown
    K.cylinder("Trunk", "BarkBrown", 0.11 * R, trunk_top, (0, 0, trunk_top / 2), verts=6)
    K.cone("RootFlare", "BarkBrownShade", 0.2 * R, 0.11 * R, 0.04 * H, (0, 0, 0.02 * H), verts=6)
    # one dark core inside the whole crown
    K.cone("NeedlesCore", sp["core"], CORE_RATIO * R, 0.0, core_h * crown, (0, 0, base + core_h * crown / 2), verts=8)
    # needle tiers (tops hidden in the next tier, except the top one) and leader
    for i, tier in enumerate(tiers):
        star_cone("Needles", sp["needle"], tier["R"], R_TOP * tier["R"], tier["h"], (tier["x"], 0, tier["z"]),
                  tier["twist"], p, inner, droop, cap_top=i == n - 1)
    a = math.radians(nod)  # leader tilts toward +X about its base; nod 0 = upright
    leader_loc = (tiers[-1]["x"] + math.sin(a) * leader_h / 2, 0, tip - leader_h + math.cos(a) * leader_h / 2)
    K.cone("Leader", sp["needle"], 0.12 * R, 0.0, leader_h, leader_loc, rot=(0, nod, 0), verts=6)
    # snow band on every tier (its bottom lies inside the tier), unless snow_on is False
    for i, tier in enumerate(tiers if snow_on else []):
        s = _tier_band(tier, (1 - sp["snow"]) * s_vis, s_vis + SNOW_OVER, SNOW_SCALE, SNOW_LIFT)
        star_cone("Snow", "SnowWhite", s["R"], s["r_top"], s["depth"], (s["x"], 0, s["z"]), s["twist"], p,
                  s["inner"], s["droop"], cap_bottom=False, cap_top=i == n - 1)
    # accents
    if "frost" in accent:
        # silvery underside: the tier rim mirrored downwards (flipped about X)
        for tier in tiers:
            fd = FROST_DEPTH * tier["h"]
            star_cone("Frost", "NeedleFrost", tier["R"], FROST_INNER * tier["R"], fd, (tier["x"], 0, tier["z"]),
                      -tier["twist"],
                      p, inner, -droop * tier["h"] / fd, cap_bottom=False, rot=(180, 0, 0))
    if "topper" in accent:
        centre = (0, 0, tip + TOPPER_LIFT)
        K.cylinder("Topper", "GoldAccent", 0.06, TOPPER_LIFT + 0.1, (0, 0, tip - 0.1 + (TOPPER_LIFT + 0.1) / 2),
                   verts=6)
        _topper(centre)
    if "berries" in accent:
        _berry_clusters(tiers, p, BERRY_CLUSTERS, "Berries", "RoofRed", 0.32, BERRY_R * 0.7)
    if "pearls" in accent:  # CM2-EVENTROBUX-m: white berry clusters under the point tips
        _berry_clusters(tiers, p, sp.get("accent_counts", BERRY_CLUSTERS), "Pearls", "SnowberryWhite", PEARL_INSET,
                        PEARL_LIFT)
    if "candles" in accent:  # CM2-EVENTROBUX-m: cream candles upright on the tier tips, warm flame tips
        for i, angle in _clusters(tiers, p, sp.get("accent_counts", ACCENT_COUNTS)):
            bx, by, bz = _ridge_point(tiers[i], tiers[i]["R"] - CANDLE_INSET, angle, 0)
            K.cylinder("Candles", "FabricCream", CANDLE_R, CANDLE_H, (bx, by, bz + CANDLE_H / 2), verts=6)
            K.cone("Flames", "LightWarm", FLAME_R, 0.0, FLAME_H, (bx, by, bz + CANDLE_H + FLAME_H / 2), verts=4)
    if "stars" in accent:  # CM2-EVENTROBUX-m: small gold stars facing out, warm sparkle dots
        for i, angle in _clusters(tiers, p, sp.get("accent_counts", ACCENT_COUNTS)):
            centre = _ridge_point(tiers[i], tiers[i]["R"] - STAR_INSET, angle, STAR_LIFT * STAR_SIZE)
            _star("Stars", centre, STAR_SIZE, STAR_THICK, angle + math.pi / 2)
        for i in range(n - 2):
            angle = tiers[i]["twist"] + ((5 * i + p // 2) % p) * 2 * math.pi / p
            K.ball("Sparkles", "LightWarm", SPARKLE_R,
                   _ridge_point(tiers[i], tiers[i]["R"] - SPARKLE_INSET, angle, SPARKLE_R), detail=0)

    if "cones" in accent:
        for i in range(n - 1 - CONE_TIERS, n - 1):
            tier = tiers[i]
            k0 = (3 * i) % p
            for k in (k0, k0 + p // 2)[:CONES_PER_TIER]:
                angle = tier["twist"] + k * 2 * math.pi / p
                loc = _ridge_point(tier, CONE_RADIUS * tier["R"], angle, 0.17)
                K.cone("Cones", sp["cone_key"], 0.10, 0.05, 0.34, loc, verts=5)

    K.collider("Tree", (1.1 * R, 1.1 * R, H), (0, 0, H / 2))
    K.attachment("TreeBase", (0, 0, 0))
