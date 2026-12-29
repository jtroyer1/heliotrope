"""DAWN. A field of sunflowers, and all of them have turned their backs to you, because that is
where the sun comes up. One after the other they find out that it was you.

    field.py wide|tall|wideaway|tallaway out.exr [width samples]        (away: before they know)
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *

AWAY = sys.argv[1].endswith("away")
sys.argv[1] = sys.argv[1].replace("away", "")
tall, OUT, SIZE, N = slate()
s = fresh(81)
D = np.random.RandomState(9)
FOV, EYE = (42.0, 2.05) if not tall else (50.0, 2.05)
HZ = 0.545 if not tall else 0.60                       # how far down the horizon is
K = 2 * math.tan(math.radians(FOV / 2)); ASP = SIZE[0] / SIZE[1]
GOLD = math.pi * (3 - math.sqrt(5))


def at(u, v, d): return Vector(((u - 0.5) * K * ASP * d, d, EYE + (HZ - v) * K * d))


# ------------------------------------------------------------------------------ what it is made of
def leafy(m, through, color, how=0.45):
    """light comes through it from behind"""
    out = [n for n in m.t.nodes if n.type == "OUTPUT_MATERIAL"][0]
    tr = m.t.nodes.new("ShaderNodeBsdfTranslucent"); mx = m.t.nodes.new("ShaderNodeMixShader")
    if hasattr(color, "links"): m.t.links.new(color, tr.inputs["Color"])
    else: tr.inputs["Color"].default_value = (*color, 1)
    if hasattr(through, "links"): m.t.links.new(through, mx.inputs[0])
    else: mx.inputs[0].default_value = through
    m.t.links.new(m.b.outputs[0], mx.inputs[1]); m.t.links.new(tr.outputs[0], mx.inputs[2]); m.t.links.new(mx.outputs[0], out.inputs[0])
    return m


def mine(m):
    """when it is going to turn round (0: never), and how much air is in front of it"""
    m.write("when", m.attr("when", "OBJECT"))
    z = m.node("CameraData", _out=1)
    return m.write("mist", m.math("SUBTRACT", 1.0, m.math("EXPONENT", m.math("MULTIPLY", m.math("MAXIMUM", m.math("SUBTRACT", z, 5.0), 0.0), -0.030)), clamp=True))


petal = Mat("petal", rough=0.45, sheen=0.25, sheen_rough=0.4)
al = petal.attr("along"); ac = petal.attr("across"); hue = petal.attr("shade")
vein = petal.math("MULTIPLY", petal.math("SINE", petal.math("MULTIPLY", ac, 26.0)), 0.5)
col = petal.ramp(al, [(0.0, (0.78, 0.26, 0.01)), (0.22, (0.95, 0.47, 0.012)), (0.60, (1.0, 0.62, 0.02)), (1.0, (1.0, 0.70, 0.05))])
col = petal.mix(petal.math("MULTIPLY", hue, 0.55), col, (0.90, 0.36, 0.008))
petal.set(color=col, normal=petal.bump(vein, 0.35, 0.004)); leafy(petal, 0.52, petal.mix(0.25, col, (1.0, 0.42, 0.0))); mine(petal)
disc = Mat("disc", rough=0.75, sheen=0.10, sheen_rough=0.4, spec=0.25)
r_ = disc.attr("out"); dd = disc.attr("tip")
c1 = disc.ramp(r_, [(0.0, (0.130, 0.120, 0.020)), (0.22, (0.080, 0.052, 0.012)), (0.42, (0.024, 0.010, 0.005)), (0.66, (0.036, 0.013, 0.005)), (0.80, (0.40, 0.15, 0.010)), (1.0, (0.70, 0.33, 0.02))])
disc.set(color=disc.mix(disc.math("MULTIPLY", dd, 0.70), disc.mix(0.72, c1, (0.006, 0.003, 0.002)), disc.mix(0.22, c1, (0.62, 0.30, 0.04)))); mine(disc)
green = Mat("green", rough=0.55, sheen=0.35, sheen_rough=0.4)
gn = green.noise(green.where(), scale=9.0, detail=4)
gc = green.ramp(gn, [(0.3, (0.085, 0.150, 0.022)), (0.7, (0.150, 0.235, 0.040))]); green.set(color=gc); leafy(green, 0.30, (0.34, 0.48, 0.03)); mine(green)
leaf = Mat("leaf", rough=0.42, sheen=0.2, coat=0.12, coat_rough=0.4)
la, lc = leaf.attr("along"), leaf.attr("across")
# a rib in the middle, and others that leave it at an angle
rib = leaf.math("EXPONENT", leaf.math("MULTIPLY", leaf.math("ABSOLUTE", lc), -26.0))
side = leaf.math("POWER", leaf.math("ABSOLUTE", leaf.math("COSINE", leaf.math("MULTIPLY", leaf.math("SUBTRACT", la, leaf.math("MULTIPLY", leaf.math("ABSOLUTE", lc), 0.30)), 22.0))), 26.0)
rb = leaf.math("MAXIMUM", rib, leaf.math("MULTIPLY", side, 0.7))
lf = leaf.mix(leaf.math("MULTIPLY", rb, 0.5), leaf.ramp(leaf.noise(leaf.where(), scale=5.0, detail=3), [(0.3, (0.038, 0.098, 0.016)), (0.7, (0.075, 0.160, 0.026))]), (0.20, 0.30, 0.07))
leaf.set(color=lf, normal=leaf.bump(rb, -0.6, 0.006)); leafy(leaf, 0.36, (0.30, 0.46, 0.02)); mine(leaf)
soil = Mat("soil", color=(0.055, 0.040, 0.022), rough=1.0, spec=0.0); mine(soil)
dew = Mat("dew", color=(1, 1, 1), rough=0.0, glass=1.0, ior=1.33); mine(dew)


# ------------------------------------------------------------------------------ a flower
def blade(length, width, up, back, nu, nv, seed, crease=0.10, wave=0.05, point_=0.72):
    """one petal or leaf: it starts at the origin, goes along +x, z is its upper side"""
    r = np.random.RandomState(seed)
    u = np.linspace(0, 1, nu); v = np.linspace(-1, 1, nv)
    w = np.sin(math.pi * np.clip(u, 0, 1) ** point_) ** 0.72 * width * 0.5; w[0] = width * 0.16; w[-1] = width * 0.008
    U, V = np.meshgrid(u, v, indexing="ij"); W = w[:, None]
    ang = up + (back - up) * U ** 1.3
    dx = np.cos(ang[:, 0]) * length / (nu - 1); dz = np.sin(ang[:, 0]) * length / (nu - 1)
    X = np.concatenate([[0], np.cumsum(dx[1:])])[:, None] * np.ones(nv); Z = np.concatenate([[0], np.cumsum(dz[1:])])[:, None] * np.ones(nv)
    Z = Z - crease * width * (np.cos(V * math.pi * 1.5) * 0.5 + 0.5 - V * V) * np.sqrt(np.clip(U * 3, 0, 1)) * (1 - U * 0.4)
    p = r.uniform(0, 6, 3)
    Z = Z + wave * length * (np.sin(U * 7 + V * 2.2 + p[0]) * 0.5 + np.sin(U * 13 - V * 3.1 + p[1]) * 0.25) * U
    Y = V * W + r.normal(0, 0.05) * length * U ** 2
    return np.stack([X, Y, Z], -1).reshape(-1, 3), grid_quads(nu, nv), U.ravel(), V.ravel()


def gather(parts):
    """many small sheets as one mesh: [(verts, quads, {name: values}, material index)]"""
    V, Q, A, M, k = [], [], {}, [], 0
    for v, q, a, m in parts:
        V.append(v); Q.append(q + k); M.append(np.full(len(q), m, np.int32)); k += len(v)
        for n in ("along", "across", "shade", "out", "tip"): A.setdefault(n, []).append(np.broadcast_to(np.asarray(a.get(n, 0.0), np.float32), (len(v),)))
    me = mesh("flower", np.concatenate(V), np.concatenate(Q), **{n: np.concatenate(x) for n, x in A.items()})
    me.polygons.foreach_set("material_index", np.concatenate(M))
    for m in (petal, disc, green, leaf): me.materials.append(m.m)
    return me


def turned(v, a, b=0.0, move=(0, 0, 0)):
    """about y by b (up), then about z by a, then moved"""
    c, s_ = math.cos(b), math.sin(b); x, y, z = v[:, 0] * c - v[:, 2] * s_, v[:, 1], v[:, 0] * s_ + v[:, 2] * c
    c, s_ = math.cos(a), math.sin(a)
    return np.stack([x * c - y * s_, x * s_ + y * c, z], -1) + np.asarray(move)


def head(seed, fine):
    """the disc has radius 1 and looks along +z"""
    r = np.random.RandomState(seed); parts = []
    nr, nt = ((120, 260), (44, 96), (12, 26))[fine]
    n = (760, 240, 40)[fine]
    i = np.arange(n) + 0.5; fr = np.sqrt(i / n); ft = i * GOLD
    F = np.stack([fr * np.cos(ft), fr * np.sin(ft)], -1)
    R, T = np.meshgrid(np.linspace(0.0, 1.0, nr) ** 0.75, np.linspace(0, TAU, nt, endpoint=False), indexing="ij")
    P = np.stack([R * np.cos(T), R * np.sin(T)], -1)
    d = np.concatenate([np.sqrt(((q[:, None] - F[None]) ** 2).sum(-1).min(1)) for q in np.array_split(P.reshape(-1, 2), 16)]).reshape(R.shape) * math.sqrt(n) / 0.95
    bump = np.clip(1 - d ** 2, 0, 1)
    open_ = np.clip((R - 0.66) / 0.12, 0, 1) * np.clip((1.02 - R) / 0.10, 0, 1)
    Z = 0.16 * np.cos(R * 2.2) - 0.05 * np.exp(-(R / 0.20) ** 2) + bump * (0.030 + 0.055 * open_) + open_ * 0.05
    parts.append((np.concatenate([P, Z[..., None]], -1).reshape(-1, 3), grid_quads(nr, nt, wrap=True), dict(out=R.ravel(), tip=np.clip(bump * 1.4 - 0.4, 0, 1).ravel()), 1))
    # three rows of petals, and the ones behind bend further back
    nu, nv = ((16, 9), (8, 5), (4, 3))[fine]
    for row, (cnt, ln, up, back, z0) in enumerate(((21, 0.98, 0.34, 0.02, 0.02), (21, 1.12, 0.12, -0.22, -0.05), (13, 1.05, -0.10, -0.55, -0.10))):
        if fine == 2 and row == 2: continue
        o_ = r.uniform(0, TAU)
        for j in range(cnt):
            a = o_ + TAU * j / cnt + r.normal(0, 0.055); L = ln * r.uniform(0.86, 1.10); e = r.normal(0, 0.12)
            v, q, U, V_ = blade(L, 0.40 * r.uniform(0.86, 1.12), up + e, back + e + r.normal(0, 0.16), nu, nv, r.randint(1 << 30))
            tw = r.normal(0, 0.22); v = np.stack([v[:, 0], v[:, 1] * math.cos(tw) - v[:, 2] * math.sin(tw), v[:, 1] * math.sin(tw) + v[:, 2] * math.cos(tw)], -1)
            parts.append((turned(v, a, 0, (0.93 * math.cos(a), 0.93 * math.sin(a), z0)), q, dict(along=U, across=V_, shade=r.uniform(0, 1) ** 2), 0))
    # behind: a thick green cup, and the pointed leaves the bud was wrapped in
    pr = smooth_profile([(1.03, -0.02), (1.05, -0.10), (0.92, -0.26), (0.62, -0.40), (0.30, -0.47), (0.13, -0.58), (0.10, -0.72)], (22, 12, 6)[fine]); th = np.linspace(0, TAU, (64, 28, 12)[fine], endpoint=False)
    v = np.stack([pr[:, 0:1] * np.cos(th), pr[:, 0:1] * np.sin(th), np.broadcast_to(pr[:, 1:2], (len(pr), len(th)))], -1).reshape(-1, 3)
    parts.append((v, grid_quads(len(pr), len(th), wrap=True), {}, 2))
    for row, (cnt, r0, z0, ln, up) in enumerate(((19, 0.98, -0.16, 0.80, 0.28), (15, 0.72, -0.34, 0.78, 0.10))):
        if fine == 2 and row: continue
        o_ = r.uniform(0, TAU)
        for j in range(cnt):
            a = o_ + TAU * j / cnt + r.normal(0, 0.06); L = ln * r.uniform(0.8, 1.2)
            v, q, U, V_ = blade(L, 0.42, up + r.normal(0, 0.14), up + 0.35 + r.normal(0, 0.25), (10, 6, 3)[fine], (5, 3, 3)[fine], r.randint(1 << 30), 0.05, 0.04, 0.45)
            v[:, 2] *= -1
            parts.append((turned(v, a, 0, (r0 * math.cos(a), r0 * math.sin(a), z0)), q, dict(along=U, across=V_), 2))
    return parts


def plant(seed, fine, high=1.55, size=0.105, nod=0.10):
    """a whole one, standing at the origin and looking along -y"""
    r = np.random.RandomState(seed); parts = []
    lean = r.normal(0, 0.025, 2)
    line = spline([(0, 0, 0), (lean[0] * 0.4, lean[1] * 0.4 + 0.01, high * 0.5), (lean[0], lean[1] + 0.03, high * 0.86), (lean[0], lean[1] + 0.02, high * 0.97), (lean[0], lean[1] - 0.045, high * 1.0)], (26, 14, 7)[fine])
    a, b = frames(line); w = np.linspace(0.0165, 0.0105, len(line)) * (size / 0.105) ** 0.5
    th = np.linspace(0, TAU, (12, 8, 5)[fine], endpoint=False)
    v = line[:, None] + w[:, None, None] * (np.cos(th)[None, :, None] * a[:, None] + np.sin(th)[None, :, None] * b[:, None])
    parts.append((v.reshape(-1, 3), grid_quads(len(line), len(th), wrap=True), {}, 2))
    ph = nod + r.normal(0, 0.07); n = np.array([0, -math.cos(ph), math.sin(ph)]); x = np.array([1.0, 0, 0]); y = np.cross(n, x)
    ro = r.uniform(0, TAU); c, s_ = math.cos(ro), math.sin(ro)
    M = np.stack([x * c + y * s_, -x * s_ + y * c, n], 0)
    for v, q, at_, m in head(seed, fine): parts.append(((v * size) @ M + line[-1] + n * size * 0.62, q, at_, m))
    # leaves, each a golden angle further round
    o_ = r.uniform(0, TAU)
    for i in range((9, 8, 5)[fine]):
        f = 0.22 + 0.68 * i / 8.0; k = int(f * (len(line) - 1)); a_ = o_ + i * GOLD; L = (0.34 - 0.13 * f) * r.uniform(0.85, 1.15)
        v, q, U, V_ = blade(L, L * 0.86, 0.35 + r.normal(0, 0.12), -0.95 + r.normal(0, 0.25), (16, 9, 4)[fine], (11, 7, 3)[fine], r.randint(1 << 30), 0.06, 0.055, 0.46)
        st = tube([(0, 0, 0), (0.05, 0, 0.022), (0.10, 0, 0.036)], 0.0048, 5, cap=False) if fine < 2 else None
        if st is not None:
            cv = np.empty(len(st.vertices) * 3, np.float32); st.vertices.foreach_get("co", cv); qv = np.empty(len(st.polygons) * 4, np.int32); st.polygons.foreach_get("vertices", qv)
            parts.append((turned(cv.reshape(-1, 3), a_, 0, line[k]), qv.reshape(-1, 4), {}, 2)); bpy.data.meshes.remove(st)
        parts.append((turned(v + np.array([0.10, 0, 0.036]), a_, 0, line[k]), q, dict(along=U, across=V_), 3))
    return gather(parts)


# ------------------------------------------------------------------------------- the field
def stand(me, x, y, yaw, size=1.0, when=0.0, tilt=0.0, down=0.0):
    o = put("sunflower", me, None, (x, y, -down), (0, 0, 0), size)
    o.matrix_world = Matrix.Translation((x, y, -down)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Scale(size, 4)
    o["when"] = float(when)
    return o


SUNX = 0.0
def facing(x, y, wobble):
    """before: at the sun, far behind them. Afterwards: at you"""
    if AWAY: return math.pi + math.atan2(SUNX - x, 240.0 - y) * -1.0 + wobble
    return math.atan2(-x, y) * -1.0 + wobble * 0.55


FINE = [plant(100 + k, 0, 1.55, 0.112, 0.05 + 0.03 * k) for k in range(3)]
MID = [plant(200 + k, 1, 1.52, 0.108, 0.02 + 0.03 * k) for k in range(5)]
FAR = [plant(300 + k, 2, 1.50, 0.112, 0.04) for k in range(6)]
# the ones that are close enough to have a name: where the middle of the head is in the picture, how far away, how large
if not tall:
    NEAR = [(0.272, 0.140, 2.75, 1.22), (0.225, 0.950, 2.05, 0.96), (0.045, 0.990, 2.05, 1.00), (0.135, 0.915, 2.90, 1.02),
            (0.778, 0.462, 3.10, 1.12), (0.800, 0.930, 2.20, 0.98), (0.995, 0.990, 2.10, 1.02), (0.895, 0.955, 2.75, 1.00), (0.815, 0.655, 4.1, 1.04), (0.236, 0.690, 4.3, 1.0)]
else:
    NEAR = [(0.085, 0.165, 3.2, 1.12), (0.965, 0.520, 3.5, 1.10), (0.020, 0.590, 3.3, 1.05), (0.075, 0.800, 2.9, 1.0), (0.945, 0.775, 2.9, 1.0), (0.030, 0.950, 2.3, 0.95), (0.980, 0.955, 2.4, 0.95), (0.130, 0.690, 4.6, 1.0), (0.880, 0.665, 4.8, 1.0)]
taken = []
WET = np.random.RandomState(4)
def order(x, y):
    """it goes through the field like wind, from the front to the back"""
    return float(np.clip(0.10 + 0.72 * (min(y, 70.0) / 70.0) ** 0.42 + 0.10 * fbm(x * 0.14, y * 0.10, 3.0, 3, 0.5) + LATE.uniform(-0.07, 0.07), 0.06, 0.97))
LATE = np.random.RandomState(6)
for i, (u, v, d, k) in enumerate(NEAR):
    p = at(u, v, d); me = FINE[i % 3]; hgt = 1.55 * k; sc = k
    stand(me, p.x, p.y, facing(p.x, p.y, D.normal(0, 0.12)), sc, (0.14, 0.28, 0.43, 0.57, 0.71, 0.86)[i % 6], D.normal(0, 0.03), hgt - p.z)
    taken.append((p.x, p.y))
    if i < 7 and not AWAY:
        for _ in range(9):                                     # it was a cold night
            a, r = WET.uniform(0, TAU), WET.uniform(0.02, 0.20) * k
            put("dew", ball(1.0, 14, 9), dew, (p.x + r * math.cos(a), p.y - 0.115 * k - WET.uniform(0.0, 0.02), p.z + r * math.sin(a)), (0, 0, 0), WET.uniform(0.0025, 0.0055), "amb")["when"] = 0.0
n = 0
y = 3.4
while y < 96:
    st = 0.62 if y < 30 else 0.62 * y / 30
    half = (K * ASP * 0.5 * y) * 1.12 + 0.8
    for x in np.arange(-half, half, 0.70 if y < 30 else 0.70 * y / 30):
        px, py = x + D.normal(0, 0.10), y + D.normal(0, 0.12)
        if any((px - a) ** 2 + (py - b) ** 2 < 0.22 for a, b in taken): continue
        me = MID[D.randint(5)] if y < 11 else FAR[D.randint(6)]
        k = D.uniform(0.84, 1.05) * (0.90 if y < 6 else 1.0)
        stand(me, px, py, facing(px, py, D.normal(0, 0.20)), k * (1 if y < 30 else (y / 30) ** 0.45), order(px, py), D.normal(0, 0.035)); n += 1
    y += st
print(n, "sunflowers")
put("soil", mesh("soil", [(-300, -5, 0), (300, -5, 0), (300, 600, 0), (-300, 600, 0)], [(0, 1, 2, 3)], smooth=False), soil, group="amb")["when"] = 0.0


# --------------------------------------------------------------------- where the field ends
def hill(y, high, seed, base, mist_, wide=500, rough=0.010, flat=0.0):
    n_, m = 500, 10
    x = np.linspace(-wide, wide, n_); z = high * (0.60 + 0.55 * fbm(x * rough, seed, 0.3, 4, 0.45)) * (1 - flat * np.exp(-(x / (y * 0.20)) ** 2))
    v = np.stack([np.stack([x, np.full(n_, y) + 60 * (1 - (j / (m - 1.0) - 1) ** 2), z * math.sin(j / (m - 1.0) * math.pi / 2)], -1) for j in range(m)], 1)
    mt = Mat("hill%d" % seed, rough=1.0, spec=0.0); p = mt.where()
    stripes = mt.math("SINE", mt.math("ADD", mt.math("MULTIPLY", mt.node("SeparateXYZ", _out=0, Vector=p), 0.42), mt.math("MULTIPLY", mt.noise(p, scale=0.02, detail=3), 24.0)))
    mt.set(color=mt.mix(mt.math("MULTIPLY", mt.math("ADD", stripes, 1.0), 0.5), base, tuple(c * 0.55 for c in base)))
    mt.write("when", 0.0).write("mist", mist_)
    put("hill", mesh("hill", v.reshape(-1, 3), grid_quads(n_, m)), mt, group="amb")
    return x, z

hill(120, 5.5, 5, (0.42, 0.33, 0.03), 0.80, 260, 0.020, 0.3)
hx, hz = hill(190, 15.0, 12, (0.16, 0.22, 0.05), 0.88, 380, 0.013, 0.6)
hill(330, 34.0, 27, (0.15, 0.17, 0.08), 0.945, 620, 0.008, 0.8)
tree = Mat("tree", color=(0.035, 0.060, 0.018), rough=1.0, spec=0.0); tree.write("when", 0.0).write("mist", 0.86)
crown = join([(ball(q, 14, 9), Matrix.Translation((x, y, z))) for x, y, z, q in ((0, 0, 1.6, 1.0), (0.6, 0.2, 1.2, 0.7), (-0.6, 0.1, 1.2, 0.75), (0.1, -0.3, 2.2, 0.7), (0, 0, 0.6, 0.5))])
for x0, cnt in ((-62, 16), (54, 12), (-120, 14), (112, 16)):
    for i in range(cnt):
        x = x0 + D.normal(0, 9); k = D.uniform(1.3, 2.7); put("tree", crown, tree, (x, 188 + D.uniform(-3, 6), np.interp(x, hx, hz) * 0.5 + 2.4), (0, 0, D.uniform(0, 6)), (k, k, k * D.uniform(0.9, 1.5)), "amb")["when"] = 0.0

# --------------------------------------------------------------------------------- the light
w = s.world; w.use_nodes = True; t = w.node_tree; bg = t.nodes["Background"]
co = t.nodes.new("ShaderNodeTexCoord"); sep = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(co.outputs["Generated"], sep.inputs[0])
rp = t.nodes.new("ShaderNodeValToRGB"); t.links.new(sep.outputs["Z"], rp.inputs[0])
STOPS = [(0.0, 0.62), (0.10, 0.50), (0.35, 0.34), (1.0, 0.24)]
while len(rp.color_ramp.elements) < len(STOPS): rp.color_ramp.elements.new(0.5)
for e, (p, c) in zip(rp.color_ramp.elements, STOPS): e.position, e.color = p, (c, c, c, 1)
t.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 1.0; w.lightgroup = "amb"
def sunlamp(to, power, angle, group):
    l = bpy.data.lights.new("sun", "SUN"); l.energy, l.angle = power, angle
    o = bpy.data.objects.new("sun", l); bpy.context.scene.collection.objects.link(o); o.rotation_euler = Vector(to).to_track_quat("-Z", "Y").to_euler(); o.lightgroup = group
sunlamp((0.0, -1.0, -0.13), 4.2, 0.09, "back")                 # the one they are used to
sunlamp((0.42, 1.0, -0.40), 3.4, 0.10, "you")                  # and the other one
camera((0, 0, EYE), (0, 10, EYE), FOV, shift=(0, HZ - 0.5))
for i, (u, v, d, k) in enumerate(NEAR): print("name %d at u %.4f v %.4f, half as large as %.4f" % (i + 1, u, v, 0.21 * k / (K * d)))
shoot(OUT, SIZE, N, groups=("amb", "back", "you"), numbers=("when", "mist"), bounces=6, clear=True)
