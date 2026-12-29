"""People, for the places that have some. Everybody is made of the same clay and stands differently.

    person(place, sit(...), look(shirt=..., trousers=..., hair=...))
"""
from studio import *

SKINS = [(0.72, 0.42, 0.27), (0.20, 0.095, 0.05), (0.80, 0.52, 0.37), (0.42, 0.21, 0.11), (0.60, 0.33, 0.20), (0.12, 0.055, 0.032)]


def clay(parts, voxel=0.013, rounds=5):
    """limbs that grow together"""
    me = join([p if isinstance(p, tuple) else (p, Matrix()) for p in parts])
    o = put("clay", me)
    r = o.modifiers.new("r", "REMESH"); r.mode = "VOXEL"; r.voxel_size = voxel
    k = o.modifiers.new("s", "SMOOTH"); k.factor = 0.6; k.iterations = rounds
    out = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    out.polygons.foreach_set("use_smooth", np.ones(len(out.polygons), dtype=bool))
    return out


def limb(pts, r, n=18, around=14):
    return tube(spline(pts, n), np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(r)), r), around=around)


def egg(at, size, turn=(0, 0, 0), seg=26, rings=16):
    from mathutils import Euler
    return (ball(1.0, seg, rings), Matrix.Translation(at) @ Euler(turn).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1)))


def bend(a, b, l1, l2, way):
    """where the elbow goes, or the knee"""
    a, b, way = np.array(a, float), np.array(b, float), np.array(way, float)
    d = b - a; L = np.linalg.norm(d); L = min(L, (l1 + l2) * 0.999); d /= np.linalg.norm(d) + 1e-9
    b = a + d * L
    x = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
    way = way - d * np.dot(way, d); way /= np.linalg.norm(way) + 1e-9
    return a + d * x + way * math.sqrt(max(l1 * l1 - x * x, 0)), b


# ------------------------------------------------------------------ ways to stand about
def stand(hands=((-0.24, -0.02, 0.80), (0.24, -0.02, 0.80)), feet=((-0.09, 0, 0), (0.10, -0.03, 0)), lean=0.0, turn=0.0, nod=0.0):
    return dict(hip=(0, 0, 0.90), chest=(lean * 0.5, -0.01, 1.30), head=(lean * 0.9, -0.02, 1.585), hands=hands, feet=feet, knees=(0, -1, 0), elbows=(0, 0.7, -0.6), turn=turn, nod=nod)


def sit(hands=((-0.16, -0.36, 0.50), (0.16, -0.36, 0.50)), high=0.45, feet=((-0.10, -0.44, 0), (0.11, -0.46, 0)), lean=0.0, turn=0.0, nod=0.0, back=0.0):
    return dict(hip=(0, 0, high + 0.10), chest=(lean * 0.5, back, high + 0.49), head=(lean * 0.9, back - 0.03, high + 0.775), hands=hands, feet=feet, knees=(0, -0.3, 1), elbows=(0, 0.8, -0.5), turn=turn, nod=nod)


def walk(step=0.26, hands=((-0.22, -0.20, 0.86), (0.22, 0.16, 0.84)), lean=0.0, turn=0.0, nod=0.0):
    return dict(hip=(0, 0, 0.88), chest=(0, -0.05 - lean, 1.28), head=(0, -0.09 - 1.6 * lean, 1.565), hands=hands, feet=((-0.08, step, 0.05), (0.09, -step, 0)), knees=(0, -1, 0.1), elbows=(0, 0.8, -0.4), turn=turn, nod=nod)


def person(T, pose, put_, mats, size=1.0, child=0.0, hair="short", wear="trousers", hat=None):
    """T where; put_(matrix, name, mesh, material); mats: skin, shirt, legs, hair, shoe[, hat]"""
    P = T @ Matrix.Scale(size * (1 - 0.36 * child), 4)
    big = 1 + 0.42 * child                      # a child has a grown-up's head
    hip, chest, head = (np.array(pose[k], float) for k in ("hip", "chest", "head"))
    up = chest + np.array([0, 0.005, 0.135])
    sh = [chest + np.array([0.178 * g, 0.01, 0.085]) for g in (-1, 1)]
    hj = [hip + np.array([0.085 * g, 0, -0.02]) for g in (-1, 1)]
    arms, legs, hands, feet = [], [], [], []
    for g, s, h in zip((-1, 1), sh, pose["hands"]):
        e, h = bend(s, h, 0.285, 0.265, np.array(pose["elbows"]) + np.array([0.55 * g, 0, 0]))
        arms.append(limb([tuple(s), tuple(e), tuple(e + (h - e) * 0.93)], [0.066, 0.052, 0.040], 22))
        d = (h - e) / (np.linalg.norm(h - e) + 1e-9)
        hands += [egg(tuple(h + d * 0.035), (0.042, 0.036, 0.050)), (limb([tuple(e + (h - e) * 0.85), tuple(h), tuple(h + d * 0.03)], [0.030, 0.030, 0.034]), Matrix())]
    for g, s, f in zip((-1, 1), hj, pose["feet"]):
        a = np.array(f, float) + np.array([0, 0.03, 0.085])
        k, a = bend(s, a, 0.44, 0.42, np.array(pose["knees"]) + np.array([0.12 * g, 0, 0]))
        legs.append(limb([tuple(s), tuple(k), tuple(a)], [0.100, 0.070, 0.050], 24))
        feet.append(egg((a[0], a[1] - 0.055, a[2] - 0.045), (0.052, 0.125, 0.048)))
    trunk = limb([tuple(hip + np.array([0, 0, 0.0])), tuple(hip * 0.55 + chest * 0.45), tuple(chest + np.array([0, 0, 0.02])), tuple(up)], [0.138, 0.128, 0.150, 0.066], 26)
    put_(P, "shirt", clay([trunk, egg(tuple(chest + np.array([0, 0.0, 0.05])), (0.215, 0.120, 0.105))] + arms), mats["shirt"])
    if wear == "trousers": put_(P, "legs", clay([egg(tuple(hip), (0.165, 0.130, 0.125))] + legs), mats["legs"])
    elif wear == "robe" and hip[2] < 0.40:
        # on the ground, with the legs crossed somewhere underneath
        put_(P, "skirt", clay([egg(tuple(hip), (0.185, 0.165, 0.140)), egg((0, -0.19, 0.095), (0.355, 0.265, 0.105)), egg((0, -0.10, 0.16), (0.24, 0.20, 0.115))] + [egg((0.285 * g, -0.27, 0.115), (0.150, 0.165, 0.105), (0, 0, 0.5 * g)) for g in (-1, 1)], 0.014, 7), mats["legs"])
    else:
        # a skirt or a robe, down to where the knees or the feet are
        kn = [bend(s, np.array(f, float) + np.array([0, 0.03, 0.085]), 0.44, 0.42, np.array(pose["knees"]))[0] for s, f in zip(hj, pose["feet"])]
        low = 0.40 if wear == "skirt" else 0.10
        ends = [np.array(f, float) * (1 - low) + k * low if wear != "skirt" else k * 1.04 for k, f in zip(kn, pose["feet"])]
        mid = (kn[0] + kn[1]) / 2; end = (ends[0] + ends[1]) / 2
        put_(P, "skirt", clay([egg(tuple(hip), (0.165, 0.130, 0.125)), limb([tuple(hip), tuple(mid), tuple(end)], [0.150, 0.190, 0.225], 24, 22)] + [limb([tuple(h), tuple(k), tuple(e)], [0.11, 0.115, 0.12]) for h, k, e in zip(hj, kn, ends)]), mats["legs"])
        if wear == "skirt": put_(P, "shins", clay([limb([tuple(k), tuple(np.array(f, float) + np.array([0, 0.03, 0.08]))], [0.056, 0.044]) for k, f in zip(kn, pose["feet"])]), mats["skin"])
    H = Matrix.Translation(head) @ Matrix.Rotation(pose["turn"], 4, "Z") @ Matrix.Rotation(pose["nod"], 4, "X") @ Matrix.Scale(big, 4)
    face = [egg((0, 0.0, 0.0), (0.086, 0.104, 0.118)), egg((0, -0.040, -0.055), (0.062, 0.062, 0.060)), egg((0, -0.108, -0.012), (0.014, 0.020, 0.020)), egg((-0.086, 0.012, -0.010), (0.014, 0.024, 0.030)), egg((0.086, 0.012, -0.010), (0.014, 0.024, 0.030))]
    put_(P @ H, "face", clay(face, 0.008, 4), mats["skin"])
    neck = limb([tuple(up - np.array([0, 0, 0.05])), tuple((up + head) / 2), tuple(head - np.array([0, 0, 0.03]))], [0.056, 0.050, 0.052])
    put_(P, "hands", clay([neck] + hands), mats["skin"])
    for g in (-1, 1): put_(P @ H, "eye", ball(1.0, 10, 6), mats["shoe"], (0.033 * g, -0.093, 0.012), size=(0.009, 0.006, 0.012))
    put_(P, "shoes", join(feet), mats["shoe"])
    if hair:
        r = np.random.RandomState(int(abs(P[0][3] * 991)) % 9999)
        cap = [egg((0, 0.018, 0.030), (0.098, 0.108, 0.112)), egg((0, -0.050, 0.085), (0.072, 0.050, 0.036))]
        if hair == "long": cap += [egg((0, 0.060, -0.070), (0.100, 0.066, 0.150)), egg((-0.075, 0.010, -0.050), (0.034, 0.060, 0.110)), egg((0.075, 0.010, -0.050), (0.034, 0.060, 0.110))]
        if hair == "bun": cap += [egg((0, 0.085, 0.115), (0.052, 0.050, 0.050))]
        if hair == "curls": cap += [egg(tuple(np.array([0, 0.03, 0.04]) + d / np.linalg.norm(d) * 0.098), (0.040, 0.040, 0.040)) for d in r.normal(size=(34, 3)) * np.array([1, 1, 1]) + np.array([0, 0.5, 0.75])]
        if hair == "plaits": cap += [(limb([(0.085 * g, 0.03, -0.02), (0.125 * g, 0.05, -0.12), (0.115 * g, 0.03, -0.25)], [0.032, 0.026, 0.014]), Matrix()) for g in (-1, 1)]
        # and no hair where the face is
        me = clay(cap, 0.009, 3)
        put_(P @ H, "hair", me, mats["hair"])
    if hat: put_(P @ H, "hat", hat, mats.get("hat", mats["shirt"]))
    return P
