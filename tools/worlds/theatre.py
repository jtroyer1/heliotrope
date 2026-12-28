"""SYCOPHANCY. A theatre in which everybody has the same face, and loves you.

    theatre.py wide out.exr           the boxes left and right, with nothing in the middle
    theatre.py gloves out.exr         only their gloves (so that the game can make them clap)
    theatre.py curtain out.exr        one half of the curtain, by itself
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *
from mask import grin, hand, smooth

KIND = sys.argv[1]
if KIND == "curtain": SIZE = (1024, 1152)
elif KIND == "tallgloves": SIZE = (1080, 1350)
else: SIZE = None
if SIZE:
    full = SIZE
    w = int(sys.argv[3]) if len(sys.argv) > 3 else full[0]
    SIZE = (w, round(w * full[1] / full[0] / 2) * 2); OUT = sys.argv[2]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 96
    tall = KIND.startswith("tall")
else: tall, OUT, SIZE, N = slate()
GLOVES = KIND.endswith("gloves")
s = fresh(17)
R = np.random.RandomState(77)

# ------------------------------------------------------------------------ surfaces
gilt = Mat("gilt", metal=1.0)
o = gilt.where()
dirt = gilt.noise(o, scale=2.6, detail=9, rough=0.65)
gilt.set(color=gilt.ramp(dirt, [(0.30, (0.36, 0.17, 0.045)), (0.55, (0.86, 0.52, 0.17)), (0.8, (1.0, 0.72, 0.32))]), rough=gilt.ramp(dirt, [(0.3, 0.42), (0.7, 0.20)]),
         normal=gilt.bump(gilt.noise(o, scale=26, detail=5), 0.18, 0.01))
velvet = Mat("velvet", color=(0.125, 0.0025, 0.009), rough=0.85, sheen=1.0, sheen_rough=0.32, sheen_tint=(1.0, 0.16, 0.20), spec=0.2)
nap = velvet.noise(velvet.where(), scale=1.1, detail=5)
velvet.set(color=velvet.mix(nap, (0.075, 0.0012, 0.005), (0.185, 0.005, 0.014)))
wall = Mat("wall", color=(0.045, 0.004, 0.008), rough=0.8, sheen=0.4)
black = Mat("black", color=(0.006, 0.004, 0.006), rough=0.8, sheen=0.35, sheen_rough=0.4)
shirt = Mat("shirt", color=(0.72, 0.68, 0.62), rough=0.6)
glove = Mat("glove", color=(0.86, 0.84, 0.80), rough=0.62, sheen=0.35)
china = Mat("china", rough=0.16, coat=0.9, coat_rough=0.04)
hole, blush = china.attr("hole"), china.attr("blush")
skin = china.mix(blush, (0.84, 0.79, 0.71), (0.72, 0.085, 0.075))
china.set(color=china.mix(hole, skin, (0.004, 0.002, 0.003)), rough=china.mix(hole, (0.16,) * 3, (0.8,) * 3), sss=0.12, sss_radius=(0.4, 0.15, 0.1), sss_scale=0.05)
globe = Mat("globe", color=(0.9, 0.85, 0.75), rough=0.3, glow=(1.0, 0.72, 0.40), power=9.0)
fringe = Mat("fringe", color=(0.86, 0.50, 0.14), metal=0.75, rough=0.36)
for m in (gilt, velvet, wall, black, shirt, globe, fringe): m.write("head", 0.0)
china.write("head", china.attr("who", "OBJECT"))
glove.write("hand", glove.attr("hand", "OBJECT"))
glove.write("head", glove.attr("who", "OBJECT"))


# ---------------------------------------------------------------------- velvet, hung
def folds(x, z, k, amp, pull=0.0, seed=0.0):
    """how far cloth stands out from where it hangs"""
    bend = 0.35 * fbm(z * 0.18 + seed, x * 0.10, seed, 2)
    a = x * k + bend + 0.9 * np.sin(x * k * 0.23 + seed) + 0.25 * fbm(x * 0.9 + seed, z * 0.12, 2.0, 3)
    w = np.cos(a)
    w = np.sign(w) * np.abs(w) ** 0.72
    return amp * (w + 0.30 * np.cos(a * 2.0 + 0.9 + 0.5 * np.sin(z * 0.3 + x)) + 0.10 * np.cos(a * 5.1 + z * 0.7) * (0.4 + 0.6 * np.abs(np.sin(a * 0.5))))


def drape(x0, x1, z0, z1, amp, k, seed, at, turn=0.0, nu=520, nv=220, tie=None):
    """a hanging curtain between x0 and x1; tie = (height, how far it is pulled aside, side)"""
    u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv))
    x, z = x0 + (x1 - x0) * u, z1 + (z0 - z1) * v
    y = -folds(x, z, k, amp, seed=seed)
    if tie:
        h, much, side = tie
        g = np.exp(-((z - h) / ((z1 - z0) * 0.30)) ** 2) * much + np.clip((h - z) / (z1 - z0), 0, 1) * much * 0.6
        pivot = x0 if side < 0 else x1
        x = pivot + (x - pivot) * (1 - g)
        y = y * (1 - 0.55 * g)
    me = mesh("drape", np.stack([x, y, z], -1).reshape(-1, 3), grid_quads(nv, nu))
    return put("drape", me, velvet, at, (0, 0, turn), group="base")


def tassels(line, n, drop, at=(0, 0, 0), turn=0.0, thick=0.020):
    """a fringe: twisted threads along a line of points"""
    p = spline(line, n)
    V, Q = [], []
    prof = np.array([(1.0, 0.0), (1.0, -0.12), (1.35, -0.18), (0.95, -0.26), (0.85, -0.6), (0.95, -1.0), (0.2, -1.03)])
    th = np.linspace(0, TAU, 7, endpoint=False)
    for i, q in enumerate(p):
        L = drop * (1 + 0.05 * math.sin(i * 1.7))
        r = prof[:, 0] * thick
        v = np.stack([q[0] + r[:, None] * np.cos(th), q[1] + r[:, None] * np.sin(th), np.broadcast_to(q[2] + prof[:, 1:2] * L, (7, 7))], -1).reshape(-1, 3)
        V.append(v); Q.append(grid_quads(7, 7, wrap=True)[:, ::-1] + 49 * i)
    put("fringe", mesh("fringe", np.concatenate(V), np.concatenate(Q)), fringe, at, (0, 0, turn), group="base")
    put("cord", tube(p, thick * 1.9, around=10), gilt, at, (0, 0, turn), group="base")


if KIND == "curtain":
    # one half, square on, so that the game can push it together
    camera((0, -30, 0), (0, 0, 0), 2 * math.degrees(math.atan(5.0 / 30)))
    hw = 5.0 * SIZE[0] / SIZE[1]
    u, v = np.meshgrid(np.linspace(-hw * 1.02, hw * 1.02, 1500), np.linspace(5.4, -5.4, 500))
    y = -folds(u, v, 3.55, 0.30, seed=4.0)
    put("cloth", mesh("cloth", np.stack([u, y, v], -1).reshape(-1, 3), grid_quads(500, 1500)), velvet, group="base")
    # gold on the edge that moves: a braid, and leaves up beside it
    zz = np.linspace(5.4, -5.4, 700)
    e = hw * 0.965
    for q, r in ((0.0, 0.050), (-0.62, 0.030)):
        yy = -folds(np.full(700, e + q), zz, 3.55, 0.30, seed=4.0) - 0.05
        for st in range(3):
            a = zz * 7.0 + TAU * st / 3
            put("braid", tube(np.stack([e + q + np.cos(a) * r * 0.55, yy + np.sin(a) * r * 0.55, zz], -1), r * 0.62, around=8), gilt, group="base")
    for i in range(27):
        z = 5.2 - i * 0.40
        for sgn in (-1, 1):
            t = np.linspace(0, 1, 26)
            px = e - 0.31 + sgn * (0.05 + 0.20 * np.sin(t * math.pi * 0.62)); pz = z + 0.34 * t
            py = -folds(px, pz, 3.55, 0.30, seed=4.0) - 0.035
            put("leaf", tube(np.stack([px, py, pz], -1), 0.052 * np.sin(np.clip(t * 1.05, 0, 1) * math.pi) ** 0.8 + 0.006, around=10), gilt, group="base")
        put("bead", ball(0.040, 16, 10), gilt, (e - 0.31, float(-folds(np.array([e - 0.31]), np.array([z]), 3.55, 0.30, seed=4.0)[0]) - 0.05, z), group="base")
    area((-6, -9, -11), (0, 0, -1), 5.0, 1500, (1.0, 0.72, 0.5), "base")
    area((-9, -10, 9), (0, 0, 1), 4.0, 900, (1.0, 0.8, 0.66), "base")
    area((hw + 5, -3.0, 2), (hw - 2, 0, 0), 3.0, 700, (0.72, 0.88, 1.0), "day")
    shoot(OUT, SIZE, N, groups=("base", "day"), bounces=4)
    sys.exit()


# ----------------------------------------------------------------------- one face
FACE = grin()
RIM = tube(np.stack([np.cos(np.linspace(0, TAU, 161)) * (1 - 0.20 * smooth(0.1, 1.0, -np.sin(np.linspace(0, TAU, 161)))), np.full(161, 0.03), np.sin(np.linspace(0, TAU, 161)) * 1.30], -1), 0.052, around=12, cap=False)
HOOD = ball(1.0, 40, 24)
BODY = lathe(smooth_profile([(1.02, -2.9), (1.12, -2.0), (1.22, -1.35), (1.02, -0.95), (0.50, -0.72), (0.40, -0.45), (0.38, 0.0)], 40), 48)


HAND = hand()
CUFF = lathe(smooth_profile([(0.17, -0.42), (0.26, -0.40), (0.27, -0.30), (0.19, -0.24)], 16), 28)
people = [0]


def admirer(at, size, yaw, nod=0.0, tilt=0.0):
    people[0] += 1
    who = (people[0] * 0.381966) % 1.0 * 0.9 + 0.1
    root = put("one of them", None)
    parts = []
    head = put("head", None, parent=root); head.rotation_euler = (nod, tilt, 0)
    for me, m, a, t, z in ((FACE, china, (0, 0, 0), (0, 0, 0), 1), (RIM, gilt, (0, 0, 0), (0, 0, 0), 1), (HOOD, black, (0, 0.62, 0.05), (0, 0, 0), (1.0, 0.78, 1.32))):
        q = put("part", me, m, a, t, z, "base", head); q["who"] = who; parts.append(q)
    b = put("body", BODY, black, (0, 0.62, -0.95), (0, 0, 0), (1.25, 0.72, 1.0), "base", root); parts.append(b)
    f = put("front", ball(1.0, 28, 16), shirt, (0, -0.02, -2.35), (0, 0, 0), (0.36, 0.30, 0.95), "base", root); parts.append(f)
    for sgn in (-1, 1): parts.append(put("bow", ball(1.0, 20, 12), gilt, (0.17 * sgn, -0.30, -1.62), (0, 0.5 * sgn, 0), (0.20, 0.09, 0.13), "base", root))
    for sgn in (-1, 1):
        # palms toward each other
        h = put("hand", HAND, glove, (sgn * 0.44, -1.05, -1.62 + 0.05 * sgn), (0.12, sgn * -0.22, sgn * -1.20), (0.92 * -sgn, 0.92, 0.92), "base", root)
        h["hand"] = 0.25 if sgn < 0 else 0.75; h["who"] = who
        c = put("cuff", CUFF, shirt, (sgn * 0.44, -1.05, -1.62 + 0.05 * sgn), (0.12, sgn * -0.22, sgn * -1.20), 0.92, "base", root)
        h.hide_render = not GLOVES; c.hide_render = GLOVES
        sl = put("sleeve", tube(spline([(sgn * 1.05, 0.35, -2.0), (sgn * 1.20, -0.35, -2.6), (sgn * 0.60, -0.98, -2.12)], 40), np.linspace(0.34, 0.24, 40), around=20), black, group="base", parent=root); parts.append(sl)
    root.location = at; root.rotation_euler = (0, 0, yaw); root.scale = (size,) * 3
    return root


# --------------------------------------------------------------------- the boxes
def sweep(path, out, profile, mat, at, turn, scale=1.0):
    """a moulding: profile (out, up) carried along a flat path"""
    p, o_ = np.asarray(path), np.asarray(out)
    pr = np.asarray(profile, dtype=float)
    v = np.zeros((len(p), len(pr), 3))
    v[..., 0] = p[:, 0:1] + o_[:, 0:1] * pr[:, 0]; v[..., 1] = p[:, 1:2] + o_[:, 1:2] * pr[:, 0]; v[..., 2] = pr[:, 1]
    return put("moulding", mesh("moulding", v.reshape(-1, 3), grid_quads(len(p), len(pr))), mat, at, (0, 0, turn), scale, "base")


def rounded(n, r0, r1):
    a = np.linspace(-1, 1, n) * math.pi / 2
    return np.cos(a) * r0, np.sin(a) * r1


BW = 3.3                                      # how wide one is
TIER = 3.15                                   # and how high
arc_a = np.linspace(-math.pi / 2, math.pi / 2, 120)
PATH = np.concatenate([[[-BW / 2, 0.0]], np.stack([np.sin(arc_a) * (BW / 2 - 0.22), -np.cos(arc_a) * 1.02], -1), [[BW / 2, 0.0]]])
NORM = np.concatenate([[[0, -1.0]], np.stack([np.sin(arc_a) * 0.62, -np.cos(arc_a)], -1), [[0, -1.0]]]); NORM /= np.linalg.norm(NORM, axis=1, keepdims=True)
S_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(PATH, axis=0), axis=1))])
LEN = S_[-1]


def on_front(t, out=0.0):
    t = t * LEN
    return np.array([np.interp(t, S_, PATH[:, 0]) + np.interp(t, S_, NORM[:, 0]) * out, np.interp(t, S_, PATH[:, 1]) + np.interp(t, S_, NORM[:, 1]) * out])


def rose(r=0.13, petals=9):
    parts = []
    from mathutils import Matrix as M_
    for ring, (n_, rr, sz) in enumerate(((petals, 0.62, 0.42), (6, 0.32, 0.30))):
        for i in range(n_):
            a = TAU * i / n_ + ring * 0.3
            parts.append((ball(1.0, 14, 9), M_.Translation((math.cos(a) * rr * r, -0.02 - 0.02 * ring, math.sin(a) * rr * r)) @ M_.Rotation(-a, 4, "Y") @ M_.Diagonal((sz * r, 0.030, sz * r * 0.62, 1))))
    parts.append((ball(1.0, 16, 10), M_.Translation((0, -0.05, 0)) @ M_.Diagonal((0.20 * r, 0.035, 0.20 * r, 1))))
    return join(parts)


ROSE = rose()
BALUSTER = lathe(smooth_profile([(0.050, 0.0), (0.058, 0.04), (0.030, 0.08), (0.040, 0.16), (0.066, 0.28), (0.058, 0.38), (0.026, 0.50), (0.040, 0.545), (0.050, 0.58)], 30), 18)
bump = lambda n, a, b, y0, y1: [(a + b * math.sin(math.pi * i / (n - 1)), y0 + (y1 - y0) * i / (n - 1)) for i in range(n)]


def box(at, turn, seats, lit=1.0):
    T = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z")
    w = lambda x, y, z: tuple(T @ Vector((x, y, z)))
    # from below: a curved belly, an egg-and-dart, the panel, the rail and the cushion on it
    sweep(PATH, NORM, [(-1.0, -0.62), (-0.55, -0.60), (-0.20, -0.46), (0.00, -0.22), (0.06, -0.10), (0.06, -0.06)], gilt, at, turn)
    sweep(PATH, NORM, bump(9, 0.05, 0.075, -0.075, 0.075), gilt, at, turn)
    sweep(PATH, NORM, [(0.045, 0.07), (0.030, 0.10), (0.030, 0.66), (0.045, 0.69)], wall, at, turn)
    sweep(PATH, NORM, bump(9, 0.05, 0.060, 0.66, 0.78), gilt, at, turn)
    cush = np.array([(*(PATH[i] + NORM[i] * 0.02), 0.855) for i in range(len(PATH))])
    c = put("cushion", tube(cush, 0.105, around=18), velvet, at, (0, 0, turn), group="base")
    V, Q = [], []
    bb = ball(0.034, 10, 7); vb = np.empty(len(bb.vertices) * 3, dtype=np.float32); bb.vertices.foreach_get("co", vb); vb = vb.reshape(-1, 3)
    qb = np.empty(len(bb.loops), dtype=np.int32); bb.loops.foreach_get("vertex_index", qb); qb = qb.reshape(-1, 4)
    k = 0
    for i in range(48):
        p = on_front((i + 0.5) / 48, 0.115); V.append(vb + np.array([*p, 0.0])); Q.append(qb + k * len(vb)); k += 1
    # swags from rose to rose
    m = 5
    for i in range(m):
        t0, t1 = (i + 0.12) / m, (i + 0.88) / m
        for j in range(17):
            u = j / 16; p = on_front(t0 + (t1 - t0) * u, 0.075); V.append(vb * (0.9 + 0.5 * math.sin(math.pi * u)) + np.array([*p, 0.56 - 0.30 * math.sin(math.pi * u)])); Q.append(qb + k * len(vb)); k += 1
    put("beads", mesh("beads", np.concatenate(V), np.concatenate(Q)), gilt, at, (0, 0, turn), group="base")
    for i in range(m + 1):
        t = i / m * 0.98 + 0.01; p = on_front(t, 0.05); nx, ny = np.interp(t * LEN, S_, NORM[:, 0]), np.interp(t * LEN, S_, NORM[:, 1])
        put("rose", ROSE, gilt, w(p[0], p[1], 0.56), (0, 0, turn + math.atan2(nx, -ny)), 1.15, "base")
    # behind it: red walls, a lamp, and drapes tied back
    back = put("back", mesh("back", [(-BW / 2, 0.0, -0.1), (-BW / 2 + 0.35, 1.9, -0.1), (BW / 2 - 0.35, 1.9, -0.1), (BW / 2, 0.0, -0.1), (-BW / 2, 0.0, TIER), (-BW / 2 + 0.35, 1.9, TIER), (BW / 2 - 0.35, 1.9, TIER), (BW / 2, 0.0, TIER)],
                    [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (0, 3, 2, 1), (4, 5, 6, 7)], smooth=False), wall, at, (0, 0, turn), group="base")
    sd = float(R.uniform(0, 50))
    drape(-BW / 2 + 0.14, -0.25, 0.5, TIER - 0.42, 0.085, 13.0, sd, at, turn, 200, 90, tie=(1.15, 0.62, -1))
    drape(0.25, BW / 2 - 0.14, 0.5, TIER - 0.42, 0.085, 13.0, sd + 9, at, turn, 200, 90, tie=(1.15, 0.62, 1))
    # a scalloped edge with a fringe
    xs = np.linspace(-BW / 2 + 0.10, BW / 2 - 0.10, 260)
    zz = np.linspace(0, 1, 26)
    X, Z = np.meshgrid(xs, zz)
    scal = 0.42 + 0.20 * np.abs(np.sin((X / BW + 0.5) * math.pi * 3)) ** 0.8
    Yv = -0.16 - 0.055 * np.cos(X * 21.0 + 2.0 * np.sin(X * 3.0)) * (0.3 + 0.7 * Z)
    put("valance", mesh("valance", np.stack([X, Yv, TIER - 0.30 - scal * Z], -1).reshape(-1, 3), grid_quads(26, 260)), velvet, at, (0, 0, turn), group="base")
    line = np.stack([xs[::6], Yv[-1][::6] - 0.02, (TIER - 0.30 - scal[-1])[::6]], -1)
    T3 = [w(*q) for q in line]
    tassels(T3, 74, 0.13, thick=0.012)
    l = point(w(0, 0.9, TIER - 0.55), 16 * lit, (1.0, 0.62, 0.34), 0.12, "base")
    for (x, y, z, sz, yw) in seats:
        admirer(w(x, y, z), sz, turn + yw, R.uniform(-0.10, 0.12), R.uniform(-0.13, 0.13))


COLUMN = lathe(smooth_profile([(0.20, 0.0), (0.20, 0.06), (0.15, 0.10), (0.125, 0.16)], 14), 40)


def column(at, h):
    def flute(S, T, r): return 0.10 * np.abs(np.cos(T * 7)) - 0.05
    put("shaft", tube([(0, 0, 0.1), (0, 0, h * 0.5), (0, 0, h - 0.1)], [0.125, 0.128, 0.108], around=112, relief=flute), gilt, at, group="base")
    put("foot", COLUMN, gilt, at, group="base")
    put("head", lathe(smooth_profile([(0.11, h - 0.46), (0.15, h - 0.42), (0.12, h - 0.38), (0.17, h - 0.26), (0.25, h - 0.13), (0.23, h - 0.08), (0.26, h - 0.05), (0.26, h)], 30), 40), gilt, at, group="base")
    for i in range(8):
        a = TAU * i / 8
        t = np.linspace(0, 1, 20)
        rr = 0.13 + 0.15 * t ** 2; zz = h - 0.40 + 0.30 * np.sin(t * math.pi * 0.72)
        put("acanthus", tube(np.stack([np.cos(a) * rr, np.sin(a) * rr, zz], -1), 0.045 * np.sin(np.clip(t + 0.12, 0, 1) * math.pi) ** 0.7 + 0.004, around=9), gilt, at, group="base")


def sconce(at, turn):
    T = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z")
    w = lambda x, y, z: tuple(T @ Vector((x, y, z)))
    for sgn in (-1, 1):
        put("arm", tube([w(*q) for q in spline([(0, 0, 0), (0.10 * sgn, -0.16, -0.12), (0.24 * sgn, -0.24, -0.02), (0.24 * sgn, -0.24, 0.10)], 40)], 0.018, around=9), gilt, group="base")
        put("cup", lathe([(0.03, 0.08), (0.07, 0.10), (0.075, 0.13), (0.03, 0.14)], 20), gilt, w(0.24 * sgn, -0.24, 0), group="base")
        put("globe", ball(0.105, 28, 16), globe, w(0.24 * sgn, -0.24, 0.225), group="base")
        point(w(0.24 * sgn, -0.42, 0.24), 7.0, (1.0, 0.66, 0.36), 0.10, "base")


three = [(-0.78, -0.10, 1.62, 0.40, 0.10), (0.02, -0.42, 1.68, 0.42, 0.0), (0.80, -0.10, 1.60, 0.40, -0.12)]
two = [(-0.52, -0.30, 1.66, 0.43, 0.06), (0.52, -0.28, 1.62, 0.43, -0.06)]
if not tall:
    camera((0, -14.0, 2.6), (0, 0, 2.6), 40)
    for sgn in (-1, 1):
        P0, P1 = np.array([sgn * 9.9, -3.9]), np.array([sgn * 3.9, 5.4])
        d = (P1 - P0) / np.linalg.norm(P1 - P0)
        face_ = math.atan2(d[1], d[0]) if sgn < 0 else math.atan2(-d[1], -d[0])
        for c in range(4):
            p = P0 + d * (BW * (c - 0.35))
            for tier in range(4):
                z = -4.45 + tier * TIER
                box((p[0], p[1], z), face_, three if (c + tier) % 2 else two)
            q = P0 + d * (BW * (c + 0.15))
            nrm = np.array([-d[1], d[0]]) * (1 if sgn > 0 else -1)
            nrm = np.array([math.sin(face_), -math.cos(face_)])
            for tier in range(4):
                z = -4.45 + tier * TIER
                column((q[0] + nrm[0] * 0.12, q[1] + nrm[1] * 0.12, z), TIER)
                sconce((q[0] + nrm[0] * 0.26, q[1] + nrm[1] * 0.26, z + 1.75), face_)
    top, SPAN = 7.75, 11.0
else:
    camera((0, -14.0, 1.2), (0, 0, 1.2), 40)
    for sgn in (-1, 1):
        P0, P1 = np.array([sgn * 4.3, -3.4]), np.array([sgn * 2.6, 6.5])
        d = (P1 - P0) / np.linalg.norm(P1 - P0)
        face_ = math.atan2(d[1], d[0]) * 0.5 if sgn < 0 else math.atan2(-d[1], -d[0]) * 0.5
        for c in range(2):
            p = P0 + d * (BW * (c * 1.6 - 0.1))
            for tier in range(4):
                z = -6.2 + tier * TIER
                box((p[0] + sgn * 0.2, p[1], z), face_, two)
                column((p[0] - sgn * 1.62, p[1] - 0.3, z), TIER)
                sconce((p[0] - sgn * 1.62, p[1] - 0.45, z + 1.75), face_)
    top, SPAN = 6.6, 5.2

# ------------------------------------------------------- what hangs over all of it
def swag(x0, x1, z, sag, y, seed):
    nu_, nv_ = 260, 150
    u, v = np.meshgrid(np.linspace(0, 1, nu_), np.linspace(0, 1, nv_))
    hang = np.sin(np.pi * u) ** 0.85
    x = x0 + (x1 - x0) * u
    zz = z - (0.25 + 0.05 * np.sin(u * 9 + seed)) * v - sag * hang * v ** 1.15
    ridge = np.cos(v * (22 + 3 * math.sin(seed)) + 2.2 * (u - 0.5) ** 2 * 9 + 0.8 * fbm(u * 3 + seed, v * 2, seed, 2))
    yy = y - 0.50 * hang * np.sin(np.pi * np.clip(v * 0.9, 0, 1)) - 0.085 * ridge * hang ** 0.5
    put("swag", mesh("swag", np.stack([x, yy, zz], -1).reshape(-1, 3), grid_quads(nv_, nu_)), velvet, group="base")
    e = np.stack([x[-1], yy[-1] - 0.03, zz[-1]], -1)[::6]
    tassels(e, int(abs(x1 - x0) * 24), 0.24, thick=0.022)


n = 6 if not tall else 3
for row, (yy, zz, sag, off) in enumerate(((1.4, top + 1.0, 1.25, 0.5), (0.7, top + 1.15, 1.00, 0.0))):
    wd = 2 * SPAN / n
    for i in range(-1, n + 1):
        x0 = -SPAN + wd * (i + off)
        swag(x0, x0 + wd, zz, sag, yy, i * 1.7 + row * 5)
for i in range(n + 1):
    x = -SPAN + 2 * SPAN / n * i
    put("cord", tube([(x, 0.5, top + 1.4), (x, 0.32, top + 0.5), (x, 0.30, top - 0.15)], 0.035, around=9), gilt, group="base")
    put("knob", lathe(smooth_profile([(0.02, 0.0), (0.12, 0.05), (0.15, 0.16), (0.09, 0.28), (0.05, 0.34)], 24), 28), gilt, (x, 0.30, top - 0.45), group="base")
    tassels([(x + 0.10 * math.cos(a), 0.30 + 0.10 * math.sin(a), top - 0.42) for a in np.linspace(0, TAU, 12)], 26, 0.55, thick=0.016)

# ---------------------------------------------------------------------------- light
sx = 1 if not tall else 0.5
area((0, -11, 13), (0, 2, 2), 7.0, 420, (1.0, 0.80, 0.62), "base")
for sgn in (-1, 1):
    # two followspots that cannot leave them alone, and the morning, from where the stage is
    spot((-sgn * 9 * sx, -9, 9), (sgn * 6.0 * sx, 1.5, 2.6), 0.62, 5200, (1.0, 0.86, 0.66), "spot", 0.35, 0.25)
    area((sgn * 0.6 * sx, 6.5, 1.8), (sgn * 7 * sx, -2, 2.6), 5.0, 1500, (0.70, 0.88, 1.0), "day")
if GLOVES:
    for o_ in bpy.context.scene.objects:
        if o_.type == "MESH" and o_.data != HAND: o_.is_holdout = True
shoot(OUT, SIZE, N, groups=("base", "spot", "day"), numbers=("head", "hand"), bounces=4, clear=True)
