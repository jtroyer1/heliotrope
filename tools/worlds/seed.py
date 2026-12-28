"""SEED. Under the ground. Something with roots has been left switched on.

Old roots come down round the machine and hold it. Between them run its other roots,
braided copper, and where a plant would have put a seed there is a lamp."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *

tall, OUT, SIZE, N = slate()
s = fresh(11)
R = np.random.RandomState(23)

# ------------------------------------------------------------------------ surfaces
bark = Mat("bark", rough=0.55)
uv = bark.node("CombineXYZ", X=bark.math("MULTIPLY", bark.attr("along"), 1.0), Y=bark.math("MULTIPLY", bark.attr("round"), 7.0), Z=bark.attr("who"))
fib = bark.noise(bark.stretch(uv, (1.4, 3.2, 1.0)), scale=3.0, detail=9, rough=0.62, distort=0.35)
fine = bark.noise(bark.stretch(uv, (9.0, 16.0, 1.0)), scale=3.0, detail=6, rough=0.6)
tone = bark.ramp(fib, [(0.30, (0.012, 0.0065, 0.004)), (0.52, (0.052, 0.027, 0.014)), (0.72, (0.13, 0.072, 0.036))])
bark.set(color=tone, rough=bark.ramp(fine, [(0.3, 0.34), (0.7, 0.72)]), coat=0.25, coat_rough=0.32,
         normal=bark.bump(fine, 0.35, 0.02, normal=bark.bump(fib, 0.9, 0.06)))
# the sap shows where the bark has split: long thin seams, and only here and there
split = bark.noise(bark.stretch(uv, (0.42, 0.85, 1.0)), scale=2.0, detail=3.5, rough=0.5, distort=0.6)
where_ = bark.ramp(bark.noise(bark.stretch(uv, (0.8, 0.5, 1.0)), scale=1.6, detail=2), [(0.50, 0.0), (0.64, 1.0)])
seam = bark.ramp(bark.math("ABSOLUTE", bark.math("SUBTRACT", split, 0.5)), [(0.0, 1.0), (0.003, 0.8), (0.009, 0.0)])
crack = bark.math("MULTIPLY", bark.math("MULTIPLY", seam, where_), bark.attr("sap"))
bark.set(glow=(1, 1, 1), power=bark.math("MULTIPLY", crack, 14.0))
bark.write("phase", bark.attr("phase"))

copper = Mat("copper", color=(0.72, 0.30, 0.13), metal=1.0, rough=0.24).write("phase", 0.0)
brass = Mat("brass", color=(0.80, 0.50, 0.17), metal=1.0, rough=0.20).write("phase", 0.0)
black = Mat("bakelite", color=(0.012, 0.010, 0.010), rough=0.22, coat=0.6).write("phase", 0.0)
glass = Mat("glass", color=(1.0, 0.985, 0.96), rough=0.0, glass=1.0, ior=1.20)
glass.write("phase", glass.attr("lamp", "OBJECT"))
wire = Mat("filament", color=(0, 0, 0), glow=(1, 1, 1), power=260.0)
soil = Mat("soil", rough=0.95)
o = soil.where()
lump = soil.noise(o, scale=0.8, detail=12, rough=0.66)
grit = soil.noise(o, scale=9.0, detail=8, rough=0.7)
soil.set(color=soil.mix(lump, (0.008, 0.0045, 0.003), (0.055, 0.030, 0.017)), normal=soil.bump(grit, 0.8, 0.05, normal=soil.bump(lump, 1.0, 0.35)))
soil.write("phase", 0.0)
stone = Mat("stone", color=(0.075, 0.058, 0.046), rough=0.5, coat=0.3)
stone.set(normal=stone.bump(stone.noise(stone.where(), scale=4.0, detail=8), 0.5, 0.06)).write("phase", 0.0)


# --------------------------------------------------------------------------- roots
count = [0]


def root(ctrl, r0, r1, sap=1.0, start=0.0, span=1.0, n=None, gnarl=0.35):
    """thick at the machine, thin at the far end. `phase` is how far the light has to come"""
    p = spline(ctrl, n or 420)
    k = count[0] = count[0] + 1
    u = np.linspace(0, 1, len(p))
    p = p + np.stack([fbm(u * 5 + k, k * 3.1, q * 9.7, 3) for q in range(3)], -1) * (0.10 + 0.16 * u[:, None]) * np.minimum(u * 8, 1)[:, None]
    r = r0 + (r1 - r0) * u ** 0.72
    r = r * (1 + 0.16 * fbm(u * 9, k * 1.7, 0.3, 3))

    def relief(S, T, rr):
        c, d = np.cos(T), np.sin(T)
        twist = S * 0.55 + k
        cc, dd = np.cos(T + twist), np.sin(T + twist)
        ridge = 1 - np.abs(fbm(cc * 1.7 + k, dd * 1.7, S * 0.42 / max(r0, 0.05) * 0.3, 3)) * 2.0
        return gnarl * (0.55 * np.clip(ridge, -1, 1) - 0.25) + 0.10 * fbm(c * 2.2, d * 2.2 + k, S * 2.4, 3)
    me = tube(p, r, around=56 if r0 > 0.12 else 22, relief=relief, phase=start + span * u, sap=np.full(len(p), sap) * np.minimum(u * 6 + 0.2, 1) * (1 - 0.6 * u), who=np.full(len(p), k * 1.37))
    put("root", me, bark, group="sap")
    return p


def cable(ctrl, r, strands=5, start=0.0):
    """braided copper: strands that go round each other"""
    p = spline(ctrl, 900)
    a, b = frames(p)
    s_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    for k in range(strands):
        t = s_ / (r * 9.0) * TAU + TAU * k / strands
        q = p + (np.cos(t)[:, None] * a + np.sin(t)[:, None] * b) * r * 0.62
        put("strand", tube(q, r * 0.46, around=9), copper, group="base")
    return p


def lamp(at, axis, size, k):
    """a filament lamp the shape of a seed"""
    q = Vector(axis).to_track_quat("Z", "Y").to_euler()
    pr = smooth_profile([(0.16, 0.0), (0.17, 0.10), (0.26, 0.26), (0.42, 0.55), (0.46, 0.86), (0.36, 1.18), (0.17, 1.40), (0.05, 1.50), (0.001, 1.515)], 60)
    g = put("glass", lathe(pr, 56), glass, at, q, size, "lamps")
    g["lamp"] = float(R.uniform(0.02, 1.0))
    g.visible_shadow = False
    inner = pr * np.array([0.965, 0.985]) + np.array([0, 0.012])
    i = put("inside", lathe(inner, 56), glass, at, q, size, "lamps"); i["lamp"] = g["lamp"]; i.visible_shadow = False
    sock = [(0.001, -0.62), (0.07, -0.62), (0.09, -0.55), (0.19, -0.50)] + [(0.205 + 0.018 * math.sin(j * 1.25), -0.48 + j * 0.022) for j in range(20)] + [(0.215, -0.02), (0.20, 0.03), (0.16, 0.05)]
    put("socket", lathe(sock, 40), brass, at, q, size, "base")
    put("neck", lathe([(0.12, -0.80), (0.15, -0.76), (0.15, -0.60), (0.10, -0.55)], 32), black, at, q, size, "base")
    # the wire goes up and down six times
    pts = []
    for j in range(13):
        a = TAU * j / 12
        pts.append((0.16 * math.cos(a), 0.16 * math.sin(a), 0.42 if j % 2 else 1.02))
    put("wire", tube(spline(pts, 260), 0.0085, around=6), wire, at, q, size, "lamps")
    put("stem", tube([(0, 0, 0), (0, 0, 0.2), (0, 0, 0.44)], [0.05, 0.035, 0.012], around=12), glass, at, q, size, "lamps")["lamp"] = g["lamp"]
    for a in (0.0, math.pi): put("lead", tube(spline([(0.03 * math.cos(a), 0.03 * math.sin(a), 0.1), (0.05 * math.cos(a), 0.05 * math.sin(a), 0.3), (0.16 * math.cos(a), 0.16 * math.sin(a), 0.42)], 20), 0.006, around=6), copper, at, q, size, "base")
    c = Vector(at) + Vector(axis).normalized() * size * 0.75
    point(c, 26.0 * size * size, radius=0.14 * size, group="lamps")


# ---------------------------------------------------------------------- the picture
# x to the right, z up, and y away from you. The machine stands at the origin
camera((0, -13.0, 0.6), (0, 0, 0.35), 40, focus=12.4, fstop=1.4)
H = 13.0 * math.tan(math.radians(20))                  # half the height of what is seen where the machine is
W = H * SIZE[0] / SIZE[1]

# the ground, cut open: a wall of earth a long way behind
nu, nv = 260, 380
X, Z = np.meshgrid(np.linspace(-19, 19, nv), np.linspace(-9, 11, nu))
bowl = -0.030 * X ** 2 - 0.02 * Z ** 2
Y = 8.6 + bowl + 1.7 * fbm(X * 0.16, Z * 0.16, 3.0, 5) + 0.35 * fbm(X * 1.1, Z * 1.1, 9.0, 4)
put("earth", mesh("earth", np.stack([X, Y, Z], -1).reshape(-1, 3), grid_quads(nu, nv)), soil, group="base")
for k in range(120):
    x, z = R.uniform(-13, 13), R.uniform(-7, 7)
    y = 8.6 - 0.030 * x * x - 0.02 * z * z + 1.7 * float(fbm(x * 0.16, z * 0.16, 3.0, 5)) - 0.05
    me = ball(1.0, 24, 14)
    v = np.empty(len(me.vertices) * 3, dtype=np.float32); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
    v *= (1 + 0.35 * fbm(v[:, 0] * 1.2 + k, v[:, 1] * 1.2, v[:, 2] * 1.2, 3))[:, None] * np.array([1.2, 0.8, 0.85])
    me.vertices.foreach_set("co", v.ravel()); me.update()
    put("stone", me, stone, (x, y, z), tuple(R.uniform(0, 6, 3)), float(R.uniform(0.07, 0.42) ** 1.2), "base")

ends = []
if not tall:
    big = []
    # from where on the machine, which way, how far and how thick. None of them is the same
    for x0, z0, y0, dx, dz, bow, r in [
            (1.7, 3.5, 1.6, 7.6, 1.9, 0.9, 0.34), (1.9, 2.5, 0.4, 7.4, -0.9, 1.3, 0.52), (2.0, 1.6, 1.8, 6.8, 2.4, -0.8, 0.24), (2.2, 0.5, -0.1, 7.6, -1.3, 0.8, 0.40),
            (2.6, -0.9, 1.0, 6.6, -2.6, 0.9, 0.56), (2.6, -1.4, 2.4, 7.2, 1.0, -1.2, 0.26), (3.2, -2.9, 0.2, 5.6, -2.2, 0.5, 0.44), (1.2, 4.4, 2.6, 5.2, 1.6, 0.4, 0.30)]:
        for sgn in (-1, 1):
            j = lambda q: R.uniform(-q, q)
            x, z, y = x0 + j(0.25), z0 + j(0.45), y0 + j(0.5)
            ex, ez = dx + j(0.8), dz + j(0.9)
            c = [(sgn * (x - 1.8), y + 1.8, z * 0.7), (sgn * x, y + 0.2, z), (sgn * (x + ex * 0.24), y - 0.7 + j(0.5), z + ez * 0.08 + bow * 0.75 + j(0.25)),
                 (sgn * (x + ex * 0.50), y - 0.9 + j(0.9), z + ez * 0.42 + bow * 0.55 + j(0.45)), (sgn * (x + ex * 0.76), y - 0.4 + j(1.2), z + ez * 0.85 + j(0.5)), (sgn * (x + ex * 1.15), y + j(1.0), z + ez * 1.45 + j(0.6))]
            big.append((sgn, root(c, r * R.uniform(0.85, 1.15), 0.035, gnarl=0.42), r))
    for sgn, p, r in big:
        for j in range(4):
            i = int(len(p) * (0.14 + 0.18 * j + R.uniform(0, 0.09)))
            a = p[i]; d = p[min(i + 12, len(p) - 1)] - a; d /= np.linalg.norm(d) + 1e-9
            L = R.uniform(1.2, 2.9)
            down = -abs(R.normal(0.75, 0.5)) if R.uniform() < 0.75 else R.uniform(0.3, 0.9)
            side = np.array([sgn * R.uniform(-0.1, 0.5), R.uniform(-0.8, 0.4), down])
            q = [a, a + d * 0.34 * L + side * 0.12 * L, a + d * 0.58 * L + side * 0.45 * L + R.normal(0, 0.10, 3), a + d * 0.66 * L + side * 0.95 * L]
            u0 = i / len(p)
            qq = root(q, r * 0.36 * (1 - 0.4 * u0), 0.010, start=u0, span=0.45, n=190)
            for h in range(4):
                i2 = int(len(qq) * (0.22 + 0.18 * h)); b = qq[i2]
                e = b + np.array([sgn * R.uniform(-0.5, 0.8), R.uniform(-0.5, 0.4), R.uniform(-1.0, 0.35)]) * R.uniform(0.6, 1.2)
                root([b, (b + e) / 2 + R.normal(0, 0.13, 3), e], 0.022, 0.003, sap=0.0, start=u0 + 0.3, span=0.3, n=70, gnarl=0.2)
    # the machine's own roots, and what grows on them
    spots = [(-3.55, -1.6, 2.45, 0.60), (-5.35, -0.8, 3.05, 0.46), (-4.65, -2.0, 0.75, 0.74), (-6.6, -0.4, 1.35, 0.48), (-5.35, -1.7, -1.35, 0.66), (-7.5, -0.6, -0.9, 0.42), (-6.55, -2.4, -3.0, 0.86), (-7.7, 1.0, 3.5, 0.40),
             (3.60, -1.4, 2.70, 0.60), (4.85, -1.9, 1.05, 0.74), (6.3, -0.4, 3.05, 0.44), (5.1, -1.0, -0.95, 0.52), (7.0, -0.7, 0.85, 0.46), (6.05, -2.4, -2.35, 0.86), (7.9, 0.2, -1.05, 0.40), (7.6, 1.0, 3.6, 0.38),
             (-1.7, 2.2, 4.0, 0.36), (2.0, 2.4, 4.15, 0.34)]
else:
    W0 = W
    for k in range(16):
        x0 = (k / 15 * 2 - 1) * W0 * 1.25
        y0 = R.uniform(0.4, 3.4)
        c = [(x0 * 0.55, y0 + 0.6, 5.6), (x0 * 0.75 + R.uniform(-0.5, 0.5), y0, 3.6), (x0 + R.uniform(-0.6, 0.6), y0 - 0.6, 1.6), (x0 * 1.15 + R.uniform(-0.4, 0.4), y0 - 0.3, -0.6), (x0 * 1.3, y0, -3.4), (x0 * 1.4, y0, -6.0)]
        p = root(c, R.uniform(0.20, 0.34), 0.05)
        for j in range(4):
            i = int(len(p) * (0.12 + 0.18 * j)); a = p[i]
            e = a + np.array([R.uniform(-1.6, 1.6), R.uniform(-0.8, 0.4), R.uniform(-1.6, 0.2)])
            root([a, (a * 0.6 + e * 0.4) + R.normal(0, 0.25, 3), e], 0.085, 0.010, start=i / len(p), span=0.4, n=150)
    spots = [(-2.5, -0.6, 3.6, 0.50), (-1.2, 0.4, 4.0, 0.42), (0.5, 0.8, 3.9, 0.40), (1.9, 0.0, 3.5, 0.50), (-3.0, -0.6, 1.9, 0.52), (3.0, -0.6, 2.0, 0.50), (-3.2, -0.8, 0.0, 0.50), (3.2, -0.8, 0.2, 0.52), (-3.4, -0.6, -2.0, 0.5), (3.4, -0.6, -2.2, 0.5)]

for k, (x, y, z, size) in enumerate(spots):
    sgn = -1 if x < 0 else 1
    neck = np.array([x, y, z + size * 0.80])
    lean = np.array([R.uniform(-0.10, 0.10), R.uniform(-0.10, 0.10), -1.0])
    j = lambda q: R.uniform(-q, q)
    top = 7.0 if not tall else 6.4
    c = [(x + sgn * j(1.6) + j(0.8), y + 1.5 + j(0.5), top), (x + j(0.7), y + 0.9 + j(0.5), (z + top) * 0.5 + 0.9)]
    if k % 3 == 1:                                           # some of it was simply left lying over a root
        c += [(x + sgn * 0.75, y + 0.2, z + size + 1.35), (x + sgn * 0.42, y - 0.1, z + size + 0.62)]
    c += [tuple(neck - lean * 0.75), tuple(neck - lean * 0.22), tuple(neck)]
    cable(c, 0.046 * (0.7 + size * 0.5))
    lamp((x, y, z), lean, size, k)
if not tall:                                                 # and two long loops from one side to nowhere
    for sgn in (-1, 1):
        cable([(sgn * 2.4, 1.2, 4.9), (sgn * 3.6, -0.6, 3.6), (sgn * 5.6, -1.4, 2.35), (sgn * 7.4, -0.9, 2.9), (sgn * 9.4, 0.4, 5.0)], 0.062)
        cable([(sgn * 3.0, 0.8, -0.4), (sgn * 4.1, -1.2, -1.9), (sgn * 5.9, -1.9, -2.75), (sgn * 7.8, -1.2, -1.7), (sgn * 10.0, 0.0, 0.6)], 0.075)

# ---------------------------------------------------------------------------- light
# an ember under the machine, and it is all behind you: everything is an edge
area((0, 3.4, -4.6), (0, 1.0, 2.5), 5.0, 800, group="base", size_y=2.0)
for sgn in (-1, 1):
    area((sgn * 3.2, 5.6, 0.2), (sgn * 5.6, -1, 0.4), 2.2, 420, group="base")
    area((sgn * 7.6, 5.2, -2.8), (sgn * 5.4, -1, 0.6), 1.8, 260, group="base")
    area((sgn * 6.5, 4.5, 6.5), (sgn * 5.0, -1, 0.5), 1.6, 220, (0.70, 0.82, 1.0), "base")
    area((sgn * 9, -9, 7), (sgn * 4, 2, 0), 3.0, 70, (0.55, 0.72, 1.0), "base")
shoot(OUT, SIZE, N, groups=("base", "sap", "lamps"), numbers=("phase",), bounces=6)
