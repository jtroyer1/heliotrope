"""VANITY. Everything a king could think of, in gold, and round it sand. Photographed three times from
the same spot: when it was new and there was nobody in it; when the lions had gone back to being sand
and there still was nobody in it; and when eight people had sat down. And the eight once more, walking.

    palace.py wide|tall|widebare|tallbare|widelate|talllate out.exr [width samples]
    palace.py walk out.exr [width samples]
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *

WALK = sys.argv[1] == "walk"
LATE = sys.argv[1].endswith("late"); GONE = LATE or sys.argv[1].endswith("bare")
sys.argv[1] = sys.argv[1].replace("late", "").replace("bare", "")
tall, OUT, SIZE, N = slate((1280, 1280), (1080, 1350)) if WALK else slate()
s = fresh(112)
D = np.random.RandomState(5)
FOV, EYE, HZ = (42.0, 9.5, 0.315) if not tall else (52.0, 11.0, 0.335)
K = 2 * math.tan(math.radians(FOV / 2)); ASP = SIZE[0] / SIZE[1]
# where in the picture a lion lies: across, down, how large, and which way it looks (right is positive)
LIONS = [(0.060, 0.800, 1.00, 0.95), (0.942, 0.800, 1.00, -0.95), (0.208, 0.690, 0.98, 0.86), (0.800, 0.690, 0.98, -0.86),
         (0.045, 0.570, 1.12, 0.95), (0.957, 0.570, 1.12, -0.95), (0.266, 0.480, 1.36, 0.80), (0.738, 0.480, 1.36, -0.80)] if not tall else \
        [(0.080, 0.900, 0.86, 0.90), (0.920, 0.900, 0.86, -0.90), (0.072, 0.690, 0.86, 0.85), (0.928, 0.690, 0.86, -0.85),
         (0.070, 0.515, 0.98, 0.80), (0.930, 0.515, 0.98, -0.80), (0.235, 0.412, 1.10, 0.70), (0.770, 0.412, 1.10, -0.70)]
# and where somebody will sit, in the order they come
SEATS = [(0.122, 0.945, 0.50), (0.872, 0.945, -0.50), (0.118, 0.640, 0.45), (0.886, 0.640, -0.45), (0.188, 0.545, 0.40), (0.820, 0.545, -0.40), (0.112, 0.468, 0.35), (0.892, 0.468, -0.35)] if not tall else \
        [(0.085, 0.605, 0.40), (0.915, 0.605, -0.40), (0.105, 0.790, 0.35), (0.895, 0.790, -0.35), (0.150, 0.458, 0.30), (0.850, 0.458, -0.30), (0.055, 0.425, 0.40), (0.945, 0.425, -0.40)]


def at(u, v, d): return Vector(((u - 0.5) * K * ASP * d, d, EYE + (HZ - v) * K * d))
def ease(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def turnz(a): return Matrix.Rotation(a, 4, "Z")


# ------------------------------------------------------------------------------------ the sand
def dunes(x, y, th, lam, seed, warp):
    """one family of them: long and lazy on the side the wind comes from, steep on the other"""
    a, b = x * math.cos(th) + y * math.sin(th), -x * math.sin(th) + y * math.cos(th)
    p = a / lam + warp * fbm(b / (lam * 1.7), a / (lam * 3.2), seed, 3, 0.42)
    k = np.floor(p); f = p - k; c = 0.70
    lee = np.clip((f - c) / (1 - c), 0, 1); wind = np.clip(f / c, 0, 1)
    h = np.where(f < c, 0.62 * wind ** 1.25 + 0.38 * wind ** 2.6 * (3 - 2 * wind) , (1 - lee) ** 1.40)
    big = np.clip(0.62 + 0.75 * fbm(b / (lam * 1.25), k * 3.31, seed + 4.0, 2), 0.10, 1.35)
    return h * big


def lie(x, y):
    x, y = np.asarray(x, float), np.asarray(y, float)
    out = np.maximum(np.abs(x) - 9.0 - y * 0.10, 0)
    h = 2.3 * dunes(x, y, 1.15, 26.0, 2.0, 0.62) * ease(16, 44, y) + 1.0 * fbm(x / 21.0, y / 26.0, 0.4, 2)
    h = h + 15.0 * dunes(x + 14.0, y, 1.02, 96.0, 5.0, 0.70) * ease(52, 150, y) + 26.0 * dunes(x, y, 0.80, 260.0, 9.0, 0.60) * ease(170, 420, y)
    h = h + 0.10 * out * np.exp(-out / 90.0)
    for a, b, r, zc, _ in sorted(PADS, key=lambda p: p[4]):        # (who sits down has the last word)
        d = np.sqrt((x - a) ** 2 + (y - b) ** 2) + 0.5 * fbm(x * 0.22, y * 0.22, 1.0, 2)
        h = h + (zc - h) * ease(r * 2.6, r, d)
    return h

PADS = []


def find(u, v):
    """what one would hit, looking there"""
    d = np.geomspace(8, 600, 9000); x = (u - 0.5) * K * ASP * d; z = EYE + (HZ - v) * K * d
    g = lie(x, d); i = np.argmax(z <= g)
    if z[i] > g[i]: sys.exit("nothing to stand on at %.2f %.2f" % (u, v))
    return x[i], d[i], g[i]


def seen(x, y, z):
    """the other way round: where in the picture that is"""
    return 0.5 + x / (K * ASP * y), HZ - (z - EYE) / (K * y)

if not WALK:
    # the near ones first: what is levelled for one of them is there when the next one is looked for
    PLINTH, RUG = [None] * 8, [None] * 8
    for v, kind, i in sorted([(-l[1], "lion", i) for i, l in enumerate(LIONS)] + [(-l[1], "seat", i) for i, l in enumerate(SEATS)]):
        L = LIONS[i] if kind == "lion" else SEATS[i]; x, y, z = find(L[0], L[1]); yaw = L[-1]
        k = L[2] if kind == "lion" else 1.15
        PADS.append((x, y, 2.9 * k if kind == "lion" else 2.5, z, (kind == "seat", v)))
        (PLINTH if kind == "lion" else RUG)[i] = (x, y, z, k, yaw)
    for L in (PLINTH, RUG): L[:] = [(x, y, float(lie(x, y)), k, yaw) for x, y, z, k, yaw in L]

# --------------------------------------------------------------------------------- materials
NOW = [0.0]                                                 # whose this is (see darkroom.py)
def far(m):
    """how far away it is, and whose"""
    m.write("air", m.math("SUBTRACT", 1.0, m.math("EXPONENT", m.math("MULTIPLY", m.node("CameraData", _out=1), -1 / 110.0)), clamp=True))
    m.write("who", m.attr("who", "OBJECT")); m.write("when", m.attr("when", "OBJECT")); return m

def plain(name, color, rough=0.7, scale=3.0, **kw):
    m = Mat(name, rough=rough, **kw); n = m.noise(m.where(), scale=scale, detail=6, rough=0.6)
    m.set(color=m.ramp(n, [(0.25, tuple(c * 0.68 for c in color)), (0.68, color)]), normal=m.bump(m.noise(m.where(), scale=scale * 9, detail=4), 0.16, 0.012)); return far(m)

sand = Mat("sand", rough=0.95, spec=0.15); o = sand.where()
big = sand.noise(o, scale=0.045, detail=5, rough=0.55); fine = sand.noise(o, scale=60.0, detail=2, rough=0.7)
xy = sand.node("SeparateXYZ", Vector=o); xx = xy; yy_ = sand.last.outputs[1]
sway = sand.noise(o, scale=0.16, detail=3, rough=0.5); sway2 = sand.noise(o, scale=0.9, detail=2, rough=0.5)
# the wind signs everything it does
ph = sand.math("ADD", sand.math("MULTIPLY", xx, 0.42 * TAU / 0.62), sand.math("MULTIPLY", yy_, 0.91 * TAU / 0.62))
ph = sand.math("ADD", ph, sand.math("ADD", sand.math("MULTIPLY", sway, 34.0), sand.math("MULTIPLY", sway2, 7.0)))
rip = sand.math("POWER", sand.math("MULTIPLY", sand.math("ADD", sand.math("SINE", ph), 1.0), 0.5), 1.5)
near = sand.step(75.0, 14.0, sand.node("CameraData", _out=1)); calm = sand.step(0.36, 0.55, sand.noise(o, scale=0.07, detail=3))
rip = sand.math("MULTIPLY", rip, sand.math("MULTIPLY", near, sand.math("ADD", 0.25, sand.math("MULTIPLY", calm, 0.75))))
grain = sand.mix(sand.math("MULTIPLY", fine, 0.30), sand.ramp(big, [(0.30, (0.60, 0.335, 0.135)), (0.55, (0.70, 0.42, 0.185)), (0.75, (0.78, 0.50, 0.245))]), (0.42, 0.20, 0.075))
sand.set(color=sand.mix(sand.math("MULTIPLY", rip, 0.16), grain, (0.86, 0.60, 0.33)), sheen=0.15,
         normal=sand.bump(sand.math("ADD", sand.math("MULTIPLY", rip, 1.0), sand.math("MULTIPLY", fine, 0.05)), 0.75, 0.055)); far(sand)

def metal(name, color, dirt, rough=0.20, size=9.0):
    """beaten by hand, by somebody who was paid for it, and never once touched since"""
    m = Mat(name, metal=1.0, rough=rough); o = m.where()
    dent = m.node("TexVoronoi", _out=0, feature="SMOOTH_F1", Vector=o, Scale=size, Smoothness=0.6); n = m.noise(o, scale=2.4, detail=5, rough=0.6)
    ao = m.node("AmbientOcclusion", _out=1, samples=6, Distance=0.22)
    m.set(color=m.mix(m.step(0.25, 0.85, ao), dirt, m.mix(m.math("MULTIPLY", n, 0.5), color, tuple(c * 0.72 for c in color))),
          rough=m.math("ADD", rough * 0.7, m.math("MULTIPLY", n, 0.20)), normal=m.bump(dent, 0.24, 0.035)); return far(m)
gold = metal("gold", (1.0, 0.63, 0.20), (0.20, 0.060, 0.012)); rose = metal("rose", (1.0, 0.50, 0.12), (0.22, 0.045, 0.010), 0.24, 14.0)
dull = metal("dull", (0.95, 0.60, 0.22), (0.20, 0.07, 0.02), 0.32, 1.3)
stone = plain("stone", (0.74, 0.60, 0.42), 0.8, 1.2); shade_ = plain("shade", (0.10, 0.055, 0.035), 0.9)
lapis = Mat("lapis", rough=0.16, coat=0.6); o = lapis.where(); n = lapis.noise(o, scale=5.0, detail=7, rough=0.65)
lapis.set(color=lapis.mix(lapis.step(0.66, 0.70, lapis.noise(o, scale=34.0, detail=3)), lapis.ramp(n, [(0.32, (0.006, 0.018, 0.13)), (0.60, (0.016, 0.055, 0.34)), (0.74, (0.13, 0.20, 0.48))]), (0.85, 0.55, 0.16))); far(lapis)
bark = plain("bark", (0.34, 0.21, 0.11), 0.95); clayware = plain("clayware", (0.60, 0.25, 0.10), 0.8); wood = plain("wood", (0.36, 0.19, 0.085), 0.6); straw = plain("straw", (0.76, 0.56, 0.26), 0.9, 9.0, sheen=0.3)
cream = plain("cream", (0.86, 0.78, 0.62), 0.9, sheen=0.4); dark = plain("dark", (0.045, 0.028, 0.022), 0.6); paper_ = plain("paper", (0.88, 0.82, 0.68), 0.9); orange = plain("orange", (0.95, 0.36, 0.03), 0.35, coat=0.4)
wool = plain("wool", (0.84, 0.77, 0.66), 1.0, 26.0, sheen=0.7); horn = plain("horn", (0.16, 0.10, 0.065), 0.5)
ROBES = [plain("robe%d" % i, c, 0.95, 5.0, sheen=0.45) for i, c in enumerate([(0.62, 0.09, 0.045), (0.035, 0.13, 0.52), (0.82, 0.46, 0.05), (0.06, 0.28, 0.17), (0.34, 0.09, 0.42), (0.84, 0.76, 0.62), (0.70, 0.17, 0.26), (0.02, 0.34, 0.40)])]
TRIMS = [plain("trim%d" % i, c, 0.95, 5.0, sheen=0.4) for i, c in enumerate([(0.90, 0.70, 0.34), (0.86, 0.80, 0.68), (0.48, 0.04, 0.06), (0.88, 0.66, 0.30), (0.86, 0.56, 0.12), (0.06, 0.16, 0.56), (0.92, 0.78, 0.50), (0.90, 0.42, 0.08)])]
SKIN = [far(Mat("skin%d" % i, color=c, rough=0.5)) for i, c in enumerate([(0.25, 0.115, 0.06), (0.62, 0.33, 0.18), (0.105, 0.048, 0.028), (0.74, 0.45, 0.30), (0.42, 0.21, 0.11), (0.16, 0.075, 0.042), (0.78, 0.50, 0.35), (0.33, 0.16, 0.085)])]
HAIR = [plain("hair%d" % i, c, 0.7) for i, c in enumerate([(0.66, 0.62, 0.56), (0.03, 0.012, 0.010), (0.012, 0.009, 0.008), (0.26, 0.085, 0.025), (0.02, 0.014, 0.012), (0.010, 0.008, 0.008), (0.16, 0.075, 0.03), (0.03, 0.018, 0.012)])]
fire = Mat("fire", color=(0, 0, 0), glow=(1.0, 0.60, 0.20), power=60.0); far(fire)
rug = Mat("rug", rough=0.97, sheen=0.5); g_ = rug.where("Generated"); gx = rug.node("SeparateXYZ", Vector=g_); gy = rug.last.outputs[1]; hue = rug.attr("hue", "OBJECT")
def tri(m, x, n): return m.math("PINGPONG", m.math("MULTIPLY", x, n), 0.5)
dia = rug.math("ADD", tri(rug, gx, 7.0), tri(rug, gy, 5.0)); edge = rug.math("MINIMUM", rug.math("MINIMUM", gx, rug.math("SUBTRACT", 1.0, gx)), rug.math("MULTIPLY", rug.math("MINIMUM", gy, rug.math("SUBTRACT", 1.0, gy)), 0.72))
ground_ = rug.node("HueSaturation", Hue=rug.math("ADD", 0.35, rug.math("MULTIPLY", hue, 0.3)), Saturation=1.0, Value=1.0, Fac=1.0, Color=(0.52, 0.055, 0.035, 1.0))
c_ = rug.mix(rug.math("GREATER_THAN", dia, 0.62), ground_, (0.86, 0.58, 0.20)); c_ = rug.mix(rug.math("LESS_THAN", rug.math("ABSOLUTE", rug.math("SUBTRACT", dia, 0.42)), 0.055), c_, (0.03, 0.055, 0.20)); c_ = rug.mix(rug.math("LESS_THAN", edge, 0.085), c_, rug.mix(rug.math("GREATER_THAN", tri(rug, rug.math("ADD", gx, gy), 19.0), 0.25), (0.05, 0.05, 0.16), (0.88, 0.70, 0.40)))
rug.set(color=c_, normal=rug.bump(rug.math("SINE", rug.math("MULTIPLY", gx, 420.0)), 0.2, 0.01)); far(rug)
def leafy(name, a, b, through=0.35):
    m = Mat(name, rough=0.5, sheen=0.2); c = m.mix(m.attr("hue"), a, b); m.set(color=c)
    out = [n for n in m.t.nodes if n.type == "OUTPUT_MATERIAL"][0]; tr = m.t.nodes.new("ShaderNodeBsdfTranslucent"); mx = m.t.nodes.new("ShaderNodeMixShader"); mx.inputs[0].default_value = through
    m.t.links.new(c, tr.inputs["Color"]); m.t.links.new(m.b.outputs[0], mx.inputs[1]); m.t.links.new(tr.outputs[0], mx.inputs[2]); m.t.links.new(mx.outputs[0], out.inputs[0]); return far(m)
palm_ = leafy("palmleaf", (0.055, 0.14, 0.022), (0.20, 0.34, 0.055)); grass = leafy("grass", (0.05, 0.16, 0.015), (0.24, 0.42, 0.045))
BLOOM = [leafy("bloom%d" % i, tuple(c * 0.7 for c in col), col, 0.25) for i, col in enumerate([(0.95, 0.10, 0.10), (1.0, 0.62, 0.04), (0.92, 0.88, 0.80), (0.55, 0.16, 0.78), (1.0, 0.30, 0.06)])]


def bring(T, name, me, mat, at_=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="amb", when=0.0):
    if mat is fire: group = "lamp"
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group); z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(at_) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    o["who"] = NOW[0]; o["when"] = when; return o


# ------------------------------------------------------------------------- what he had made
def petal(length, width, up, back, nu=16, nv=7, crease=0.22):
    """it starts at the origin and goes along +x; z is the side it shows"""
    u = np.linspace(0, 1, nu); v = np.linspace(-1, 1, nv); U, V = np.meshgrid(u, v, indexing="ij")
    w = np.sin(math.pi * np.clip(0.10 + 0.90 * u, 0, 1) ** 0.80) ** 0.75 * width * 0.5; w[-1] = width * 0.012
    a = up + (back - up) * u ** 1.4; x = np.concatenate([[0], np.cumsum(np.cos(a[:-1]))]) * length / (nu - 1); z = np.concatenate([[0], np.cumsum(np.sin(a[:-1]))]) * length / (nu - 1)
    Z = z[:, None] + crease * width * (V * V - 0.35 * np.cos(V * math.pi * 2.0)) * np.sin(math.pi * np.clip(U * 0.9 + 0.1, 0, 1))
    top = np.stack([x[:, None] * np.ones(nv), V * w[:, None], Z], -1).reshape(-1, 3); q = grid_quads(nu, nv); low = top - np.array([0, 0, 0.018])
    return np.vstack([top, low]), np.vstack([q, q[:, ::-1] + len(top)])


def lion():
    """it is lying down, and it has never once got up. For a mane it has the only thing I know how to draw"""
    E, B = egg, []
    B += [E((0, -0.34, 0.66), (0.40, 0.50, 0.50)), E((0, 0.28, 0.56), (0.37, 0.80, 0.41)), E((0, -0.10, 0.88), (0.24, 0.55, 0.22))]
    for g in (-1, 1):
        B += [E((0.27 * g, 0.92, 0.50), (0.25, 0.48, 0.45)), E((0.45 * g, 0.46, 0.15), (0.135, 0.36, 0.125)), E((0.46 * g, 0.14, 0.12), (0.125, 0.16, 0.10)), E((0.29 * g, -0.42, 0.60), (0.20, 0.33, 0.42)),
              (limb([(0.31 * g, -0.45, 0.40), (0.32 * g, -0.78, 0.19), (0.30 * g, -1.34, 0.14)], [0.185, 0.150, 0.125]), Matrix()), E((0.30 * g, -1.44, 0.135), (0.165, 0.22, 0.125))]
        B += [E(((0.30 + q * 0.082) * g, -1.60 + 0.02 * abs(q), 0.095), (0.050, 0.090, 0.072)) for q in (-1.5, -0.5, 0.5, 1.5)] + [E(((0.46 + q * 0.07) * g, 0.02, 0.075), (0.042, 0.075, 0.058)) for q in (-1, 0, 1)]
    B += [(limb([(0, -0.24, 0.80), (0, -0.46, 1.16), (0, -0.60, 1.46)], [0.38, 0.34, 0.27]), Matrix())]
    body = clay(B, 0.020, 8)
    F = [E((0, -0.70, 1.60), (0.275, 0.30, 0.30)), E((0, -0.99, 1.485), (0.165, 0.175, 0.125)), E((0, -0.965, 1.375), (0.115, 0.125, 0.080)), (limb([(0, -0.74, 1.80), (0, -0.96, 1.70), (0, -1.13, 1.575)], [0.115, 0.092, 0.070]), Matrix())]
    for g in (-1, 1): F += [E((0.135 * g, -0.925, 1.715), (0.105, 0.085, 0.048), (0.0, 0.25 * g, 0.0)), E((0.185 * g, -0.84, 1.50), (0.115, 0.14, 0.125)), E((0.075 * g, -1.10, 1.480), (0.082, 0.085, 0.072)), E((0.255 * g, -0.66, 1.865), (0.095, 0.055, 0.110))]
    face = clay(F, 0.011, 5)
    small = [(E((0, -1.175, 1.565), (0.070, 0.045, 0.042)), dark), (E((0, -1.135, 1.440), (0.095, 0.028, 0.010)), dark)]
    for g in (-1, 1): small += [(E((0.118 * g, -0.965, 1.640), (0.060, 0.036, 0.034), (0, 0.15 * g, 0)), lapis), (E((0.118 * g, -0.985, 1.640), (0.020, 0.024, 0.022)), dark)]
    V, Q, k = [], [], 0; C = np.array([0, -0.56, 1.58]); tip = -0.20
    for n, r0, l, w, up, back, y in ((19, 0.24, 0.74, 0.30, 0.05, -0.55, 0.10), (19, 0.24, 0.66, 0.28, 0.30, -0.25, 0.03), (15, 0.22, 0.50, 0.25, 0.62, 0.10, -0.06), (11, 0.20, 0.34, 0.20, 0.95, 0.55, -0.12)):
        for j in range(n):
            a = TAU * (j + 0.5 * (y in (0.03, -0.12))) / n + D.normal(0, 0.03); v, q = petal(l * D.uniform(0.94, 1.06), w, up + D.normal(0, 0.06), back + D.normal(0, 0.10))
            ex = np.array([math.cos(a), 0, math.sin(a)]); ez = np.array([0, -1.0, 0]); ey = np.cross(ez, ex); p = v[:, :1] * ex + v[:, 1:2] * ey + v[:, 2:] * ez + ex * r0 + np.array([0, y, 0])
            c, s_ = math.cos(tip), math.sin(tip); p = np.stack([p[:, 0], p[:, 1] * c - p[:, 2] * s_, p[:, 1] * s_ + p[:, 2] * c], -1) + C
            V.append(p); Q.append(q + k); k += len(p)
    mane = mesh("mane", np.concatenate(V), np.concatenate(Q))
    tail = tube(spline([(0, 1.34, 0.42), (0.34, 1.52, 0.17), (0.72, 1.18, 0.10), (0.80, 0.52, 0.09), (0.76, 0.16, 0.10)], 40), np.linspace(0.080, 0.045, 40), 12)
    return [(body, gold), (face, gold), (mane, rose), (tail, gold), (egg((0.75, 0.00, 0.13), (0.10, 0.22, 0.10))[0], None)] + [((me, M), m) for (me, M), m in small]


def heap(seed):
    """and this is what one of them is worth"""
    n, m = 90, 44; a = np.linspace(0, TAU, n, endpoint=False); q = np.linspace(0, 1, m); A, Q_ = np.meshgrid(a, q, indexing="ij"); x, y = np.cos(A) * Q_ * 1.75, np.sin(A) * Q_ * 2.35
    top = np.maximum(1.02 * (1 - Q_ ** 0.92) + 0.10 * fbm(x * 1.3, y * 1.3, seed, 4), 0) + 0.24 * np.exp(-((x + 0.3) ** 2 + (y - 0.9) ** 2) * 1.6); top = top - 0.9 * ease(0.72, 1.0, Q_)
    return mesh("heap", np.stack([x, y, top], -1).reshape(-1, 3), grid_quads(n, m, False).tolist() + [[(n - 1) * m + j, (n - 1) * m + j + 1, j + 1, j] for j in range(m - 1)])


ROSETTE = None
def plinth(T):
    """limestone, and round it a blue that came from very far away"""
    global ROSETTE
    if ROSETTE is None:
        v, q, k = [], [], 0
        for j in range(12):
            a = TAU * j / 12; p, f = petal(0.13, 0.055, 0.0, 0.0, 5, 3); c, z = math.cos(a), math.sin(a); r = p[:, 0] + 0.03
            v.append(np.stack([r * c - p[:, 1] * z, -p[:, 2] - 0.012, r * z + p[:, 1] * c], -1)); q.append(f + k); k += len(p)
        ROSETTE = mesh("rosette", np.concatenate(v), np.concatenate(q))
    bring(T, "foot", slab(2.75, 4.35, 2.2, 0.06), stone, (0, 0, -1.95)); bring(T, "block", slab(2.35, 3.95, 0.95, 0.03), stone, (0, 0, 0.25))
    bring(T, "band", slab(2.38, 3.98, 0.42, 0.01), lapis, (0, 0, 0.52)); bring(T, "top", slab(2.62, 4.22, 0.17, 0.05), stone, (0, 0, 1.20))
    for z in (0.49, 0.93): bring(T, "line", slab(2.42, 4.02, 0.045, 0.012), gold, (0, 0, z))
    for j in range(5): bring(T, "sun", ROSETTE, gold, (-0.88 + 0.44 * j, -1.99, 0.73))
    for g in (-1, 1): [bring(T, "sun", ROSETTE, gold, (1.19 * g, -1.60 + 0.46 * j, 0.73), (0, 0, g * math.pi / 2)) for j in range(8)]


# ------------------------------------------------------------------------------ who comes
def straw_hat(): return lathe(smooth_profile([(0.34, 0.03), (0.24, 0.055), (0.135, 0.075), (0.125, 0.15), (0.085, 0.215), (0.004, 0.225)], 30), 40)
def scarf(): return clay([egg((0, 0.022, 0.030), (0.112, 0.124, 0.124)), egg((0, 0.095, -0.090), (0.112, 0.070, 0.160)), egg((-0.090, 0.040, -0.085), (0.042, 0.072, 0.130)), egg((0.090, 0.040, -0.085), (0.042, 0.072, 0.130)), egg((0, 0.03, -0.20), (0.150, 0.110, 0.070))], 0.010, 4)
def turban(): return clay([egg((0, 0.015, 0.070), (0.128, 0.138, 0.078), (0.10, 0.12, 0)), egg((0, 0.015, 0.110), (0.108, 0.118, 0.070), (-0.12, -0.14, 0)), egg((0.02, 0.0, 0.150), (0.070, 0.080, 0.045))], 0.009, 3)
def ring_(r, d=0.03): return clay([(tube([(r * math.cos(a), r * math.sin(a), 0) for a in np.linspace(0, TAU, 30)], d, 9), Matrix())], 0.01, 2)


def goat(T):
    B = [egg((0, 0, 0.62), (0.175, 0.40, 0.205)), egg((0, -0.46, 0.98), (0.080, 0.165, 0.090), (0.35, 0, 0)), (limb([(0, -0.26, 0.70), (0, -0.40, 0.90)], [0.125, 0.085]), Matrix()), egg((0, 0.42, 0.74), (0.035, 0.075, 0.05), (-0.8, 0, 0))]
    for x in (-0.10, 0.10): B += [(limb([(x, y_, 0.55), (x * 1.1, y_ + 0.03, 0.28), (x, y_, 0.02)], [0.085, 0.050, 0.038]), Matrix()) for y_ in (-0.26, 0.28)] + [egg((x * 1.5, -0.38, 1.00), (0.085, 0.028, 0.038), (0, 0.4 * np.sign(x), 0))]
    bring(T, "goat", clay(B, 0.013, 4), wool); [bring(T, "horn", limb([(0.04 * g, -0.42, 1.05), (0.07 * g, -0.34, 1.17), (0.12 * g, -0.22, 1.17)], [0.024, 0.018, 0.006]), horn) for g in (-1, 1)]
    bring(T, "beard", egg((0, 0, 0), (1, 1, 1))[0], wool, (0, -0.56, 0.86), size=(0.028, 0.030, 0.075)); [bring(T, "eye", ball(0.014, 8, 6), dark, (0.066 * g, -0.52, 1.015)) for g in (-1, 1)]


def lamp(T, at_, power=95.0):
    """a clay bowl with a wick in it. It has been the same one for four thousand years"""
    M = T @ Matrix.Translation(at_)
    bring(M, "bowl", lathe(smooth_profile([(0.045, 0.0), (0.085, 0.020), (0.105, 0.055), (0.088, 0.075), (0.080, 0.060), (0.02, 0.045)], 20), 26), clayware); bring(M, "spout", limb([(0, -0.07, 0.050), (0, -0.135, 0.070)], [0.032, 0.020]), clayware)
    bring(M, "flame", lathe(smooth_profile([(0.002, 0.0), (0.020, 0.022), (0.021, 0.045), (0.009, 0.090), (0.001, 0.120)], 16), 12), fire, (0, -0.115, 0.070))
    p = M @ Vector((0, -0.115, 0.16)); point(p, power, (1.0, 0.62, 0.27), 0.035, "lamp")


SCALE = [1.0, 1.0, 1.03, 1.0, 1.0, 1.02, 1.0, 0.97]
def dress(T, i, pose):
    """what each of them looks like from a long way off"""
    kid = {1: 1.0, 6: 0.70}.get(i, 0.0)
    m = dict(skin=SKIN[i], shirt=ROBES[i], legs=ROBES[i], hair=HAIR[i], shoe=dark, hat=TRIMS[i])
    hat = {0: scarf, 3: straw_hat, 4: scarf, 5: turban, 7: scarf}.get(i); hat = hat() if hat else None
    if i == 3: m["hat"] = straw
    P = person(T, pose, lambda M, nm, me, mt, at_=(0, 0, 0), turn=(0, 0, 0), size=1.0: bring(M, nm, me, mt, at_, turn, size), m, SCALE[i], kid, hair={1: "plaits", 2: "bun", 6: "short", 3: "short"}.get(i, None), wear="robe" if i != 6 else "trousers", hat=hat)
    big = 1 + 0.42 * kid; H = P @ Matrix.Translation(pose["head"]) @ Matrix.Rotation(pose["turn"], 4, "Z") @ Matrix.Rotation(pose["nod"], 4, "X") @ Matrix.Scale(big, 4)
    c = Vector(pose["chest"]); bring(P, "sash", ring_(0.150, 0.026), TRIMS[i], (c.x * 0.6, c.y * 0.7, c.z - 0.22), size=(1.0, 0.86, 1.6))
    if i == 0: bring(H, "beard", clay([egg((0, -0.085, -0.095), (0.062, 0.050, 0.085)), egg((0, -0.080, -0.185), (0.038, 0.036, 0.085)), egg((0, -0.105, -0.045), (0.050, 0.022, 0.018))], 0.008, 3), HAIR[0])
    if i == 5: bring(H, "beard", clay([egg((0, -0.080, -0.090), (0.060, 0.044, 0.045)), egg((0, -0.104, -0.045), (0.046, 0.018, 0.014))], 0.008, 3), HAIR[5])
    if i == 6: bring(P, "neck", ring_(0.085, 0.034), TRIMS[6], (c.x, c.y, c.z + 0.15)); bring(P, "end", limb([(0.02, 0.09, c.z + 0.14), (0.05, 0.22, c.z + 0.02), (0.03, 0.30, c.z - 0.16)], [0.040, 0.045, 0.022]), TRIMS[6])
    if i == 7:
        # one, and one more, asleep
        B = P @ Matrix.Translation((c.x, c.y + 0.155, c.z - 0.02)); bring(B, "bundle", clay([egg((0, 0.05, 0), (0.150, 0.110, 0.190)), egg((0, -0.02, 0.10), (0.170, 0.075, 0.070))], 0.012, 4), TRIMS[7]); bring(B, "baby", ball(0.072, 20, 12), SKIN[7], (0.03, 0.070, 0.215)); bring(B, "cap", ball(0.078, 20, 12), cream, (0.032, 0.082, 0.232), size=(1, 1, 0.8))
    return P


def oranges(T):
    bring(T, "basket", lathe(smooth_profile([(0.14, 0), (0.22, 0.07), (0.255, 0.15), (0.235, 0.155), (0.19, 0.07)], 20), 30), straw)
    for q in range(9): r = 0.135 if q < 6 else 0.055; bring(T, "orange", ball(0.062, 14, 9), orange, (r * math.cos(q * 1.05 + 0.3), r * math.sin(q * 1.05 + 0.3), 0.15 + 0.055 * (q > 5)))


def lute(T):
    b = clay([egg((0, 0, 0), (0.155, 0.075, 0.200)), egg((0, 0, 0.16), (0.085, 0.045, 0.100))], 0.010, 3); bring(T, "lute", b, wood); bring(T, "board", lathe([(0.001, 0.0), (0.140, 0.0), (0.143, -0.01)], 30), straw, (0, -0.066, -0.01), (math.pi / 2, 0, 0), (1, 1.28, 1)); bring(T, "rose", lathe([(0.001, 0.0), (0.036, 0.0), (0.038, -0.008)], 18), dark, (0, -0.074, 0.02), (math.pi / 2, 0, 0))
    bring(T, "arm", limb([(0, -0.02, 0.20), (0, 0.0, 0.56), (0, 0.07, 0.66)], [0.024, 0.020, 0.020]), dark)


KNEES = ((-0.24, -0.46, 0.02), (0.20, -0.52, 0.02))
def settled(T, i):
    """sat down, at last. T is the middle of the rug"""
    bring(T, "rug", slab(2.55, 1.75, 0.035, 0.012), rug, (0, 0, 0))["hue"] = (i * 0.37) % 1.0
    for g in (-1, 1): [bring(T, "fringe", limb([(1.27 * g, -0.84 + q * 0.112, 0.02), (1.36 * g, -0.84 + q * 0.112 + D.normal(0, 0.012), 0.012)], [0.012, 0.006], 4, 5), cream) for q in range(16)]
    S = T @ Matrix.Translation((0, 0.32, 0.03)); bring(S, "cushion", ball(1.0, 28, 14), TRIMS[(i + 3) % 8], (0, 0.03, 0.055), size=(0.36, 0.32, 0.085))
    h = {0: 0.13, 1: 0.10}.get(i, 0.11); L = (-0.62, -0.30, 0.035)
    if i == 0: dress(S, i, sit(((-0.20, -0.42, 0.55), (0.27, -0.42, 0.82)), h, KNEES, turn=0.25, nod=0.02)); bring(S, "stick", limb([(0.30, -0.50, 0.0), (0.27, -0.44, 0.85), (0.25, -0.40, 1.22), (0.17, -0.40, 1.28), (0.12, -0.41, 1.22)], [0.017, 0.018, 0.017, 0.016, 0.015], 26), wood)
    if i == 1: dress(S, i, sit(((-0.20, -0.50, 0.42), (0.16, -0.52, 0.42)), h, ((-0.16, -0.42, 0.02), (0.15, -0.42, 0.02)), turn=-0.2, nod=0.08))
    if i == 2: dress(S, i, sit(((-0.42, -0.40, 0.42), (0.26, -0.42, 0.44)), h, KNEES, turn=-0.35, nod=0.0)); oranges(T @ Matrix.Translation((0.72, -0.10, 0.035))); bring(T, "orange", ball(0.062, 14, 9), orange, (-0.40, -0.13, 0.50))
    if i == 3: dress(S, i, sit(((-0.24, -0.38, 0.42), (0.42, -0.20, 0.52)), h, KNEES, turn=0.45, nod=0.0)); goat(T @ Matrix.Translation((1.12, 0.40, 0.0)) @ turnz(-0.75))
    if i == 4: dress(S, i, sit(((-0.02, -0.33, 0.50), (0.46, -0.30, 0.68)), h, KNEES, turn=0.30, nod=0.10, lean=0.03)); lute(S @ Matrix.Translation((-0.06, -0.27, 0.45)) @ Matrix.Rotation(1.18, 4, "Y"))
    if i == 5:
        dress(S, i, sit(((-0.17, -0.42, 0.40), (0.17, -0.42, 0.40)), h, KNEES, nod=0.30))
        for g in (-1, 1): bring(S, "page", slab(0.23, 0.30, 0.022, 0.006), paper_, (0.112 * g, -0.47, 0.41), (0.35, -0.16 * g, 0))
        for q in range(4): bring(T, "book", slab(0.34, 0.25, 0.065, 0.01), (lapis, ROBES[0], TRIMS[4], ROBES[3])[q], (0.80, -0.05, 0.035 + 0.066 * q), (0, 0, D.uniform(-0.4, 0.4)))
    if i == 6: dress(S, i, sit(((-0.32, 0.26, 0.10), (0.34, -0.46, 1.16)), h, ((-0.18, -0.62, 0.02), (0.18, -0.52, 0.02)), turn=0.25, nod=-0.35, back=0.10))
    if i == 7: dress(S, i, sit(((-0.22, -0.46, 0.40), (0.20, -0.46, 0.42)), h, KNEES, turn=-0.15, nod=0.05))
    lamp(T, L); bring(T, "loaf", ball(1.0, 16, 9), clayware, (0.24, -0.42, 0.085), (0, 0, 0.5), (0.15, 0.085, 0.055)); bring(T, "cup", lathe(smooth_profile([(0.035, 0), (0.048, 0.05), (0.052, 0.085), (0.044, 0.08), (0.03, 0.02)], 14), 18), lapis, (-0.20, -0.52, 0.035))


# ---------------------------------------------------------------- what grows when somebody stays
def palm(seed):
    r = np.random.RandomState(seed); top = np.array([0.6, 0.1, 5.2]); VV, QQ, HH, k = [], [], [], 0
    trunk = tube(spline([(0, 0, -0.4), (0.05, 0, 2.0), tuple(top)], 60), np.linspace(0.20, 0.125, 60), 14, relief=lambda S, T_, r_: 0.16 * (1 - (S * 4.2 % 1.0)) - 0.05)
    for j in range(24):
        a = j * 2.4 + r.normal(0, 0.1); e = r.uniform(0.0, 1.05); l_ = r.uniform(2.0, 2.7); u_ = np.linspace(0, 1, 34)
        spine = np.stack([np.cos(a) * u_ * l_ * math.cos(e * 0.6), np.sin(a) * u_ * l_ * math.cos(e * 0.6), l_ * (math.sin(e) * u_ - 0.95 * u_ ** 2.2)], -1) + top; sd = np.array([-math.sin(a), math.cos(a), 0])
        for g in (-1, 1):
            w = 0.56 * np.sin(math.pi * np.clip(u_ * 0.93 + 0.05, 0, 1)) ** 0.6; tip = spine + sd * (g * w)[:, None] + np.array([math.cos(a), math.sin(a), 0]) * (0.34 * w)[:, None] - np.array([0, 0, 1]) * (0.42 * w)[:, None]
            for q in range(33): VV += [spine[q], spine[q] + (spine[q + 1] - spine[q]) * 0.70, tip[q] + (tip[q + 1] - tip[q]) * 0.25, tip[q]]; QQ.append((k, k + 1, k + 2, k + 3)); HH += [0.25 + 0.6 * r.uniform()] * 4; k += 4
    dates = join([(ball(0.040, 9, 6), Matrix.Translation(tuple(top + np.array([math.cos(q * 2.4) * (0.12 + 0.012 * (q % 9)), math.sin(q * 2.4) * (0.12 + 0.012 * (q % 9)), -0.10 - 0.012 * q])))) for q in range(46)])
    return [(trunk, bark), (mesh("fronds", np.array(VV), np.array(QQ), hue=np.array(HH)), palm_), (dates, orange)]


def garden(x, y, yaw, seed, n=620, r1=3.1):
    """the ground, once it has been asked nicely"""
    r = np.random.RandomState(seed); G, GQ, GH, k = [], [], [], 0; F = [[[], [], 0, []] for _ in BLOOM]
    for _ in range(n):
        a, q = r.uniform(0, TAU), 1.25 + (r1 - 1.25) * r.uniform() ** 1.3; px, py = math.cos(a) * q * 1.25, math.sin(a) * q
        if abs(px) < 1.40 and abs(py) < 1.0: continue
        X, Y = x + px * math.cos(yaw) - py * math.sin(yaw), y + px * math.sin(yaw) + py * math.cos(yaw); Z = float(lie(X, Y)); h = r.uniform(0.16, 0.42) * (1.25 - 0.5 * q / r1)
        for _b in range(7):
            b = r.uniform(0, TAU); l_ = h * r.uniform(0.7, 1.2); w = 0.016; t = np.array([math.cos(b), math.sin(b)]); c = np.array([X, Y]) + r.normal(0, 0.05, 2); e = c + t * l_ * r.uniform(0.15, 0.5)
            G += [(c[0] - t[1] * w, c[1] + t[0] * w, Z - 0.02), (c[0] + t[1] * w, c[1] - t[0] * w, Z - 0.02), (e[0] + t[1] * w * 0.2, e[1] - t[0] * w * 0.2, Z + l_), (e[0] - t[1] * w * 0.2, e[1] + t[0] * w * 0.2, Z + l_)]; GQ.append((k, k + 1, k + 2, k + 3)); GH += [r.uniform(0, 0.5)] * 2 + [r.uniform(0.6, 1.0)] * 2; k += 4
        if r.uniform() < 0.62:
            f = F[int(r.randint(5))]; c = np.array([X, Y, Z + h * 0.95 + 0.03]); z = r.uniform(0.055, 0.105)
            for p in range(7): a = TAU * p / 7 + r.uniform(0, 0.4); d = np.array([math.cos(a), math.sin(a), 0]); o_ = np.array([-d[1], d[0], 0]); up = np.array([0, -0.25, 1.0]); f[0] += [c, c + d * z * 0.6 + o_ * z * 0.42 + up * z * 0.22, c + d * z * 1.15 + up * z * 0.16, c + d * z * 0.6 - o_ * z * 0.42 + up * z * 0.22]; f[1].append((f[2], f[2] + 1, f[2] + 2, f[2] + 3)); f[2] += 4; f[3] += [0.0, 0.8, 1.0, 0.8]
    I = Matrix(); bring(I, "grass", mesh("grass", np.array(G), np.array(GQ), hue=np.array(GH)), grass)
    for f, m in zip(F, BLOOM):
        if f[1]: bring(I, "flowers", mesh("flowers", np.array(f[0]), np.array(f[1]), hue=np.array(f[3])), m)


# ------------------------------------------------------------------------- the eight, walking
if WALK:
    # eight across, four steps down; everybody comes from the left and is on the way to the right
    W = 6; cell = 1.62; high = 2.45
    for i in range(8):
        for f in range(W):
            a = TAU * f / W; st = 0.27 * math.sin(a); lift = 0.05 * abs(math.cos(a)); T = Matrix.Translation(((i - 3.5) * cell, 0, ((W - 1) / 2 - f) * high + 0.03 + lift)) @ turnz(0.62)
            hands = ((-0.10, -0.36, 1.06), (0.12, -0.36, 1.06)); L = (0.01, -0.40, 1.08)
            if i == 0: hands = ((-0.14, -0.34, 1.06), (0.30, -0.36 - 0.5 * st, 0.98)); L = (-0.13, -0.37, 1.09)
            if i == 2: hands = ((-0.10, -0.38, 1.06), (0.24, 0.02, 1.76)); L = (-0.09, -0.42, 1.08)
            if i == 6: hands = ((-0.16, -0.40, 1.02), (0.24, 0.10 + 0.6 * st, 0.84)); L = (-0.15, -0.43, 1.04)
            dress(T, i, dict(walk(st, hands, lean=0.03), nod=0.04))
            z = SCALE[i] * (1 - 0.36 * {1: 1.0, 6: 0.70}.get(i, 0.0)); P = T @ Matrix.Scale(z, 4); lamp(P, L, 26.0)
            if i == 0: bring(P, "stick", limb([(0.32, -0.42 - 1.3 * st, 0.0), (0.30, -0.38 - 0.5 * st, 1.0), (0.29, -0.36 - 0.3 * st, 1.42), (0.20, -0.36 - 0.3 * st, 1.48), (0.15, -0.37 - 0.3 * st, 1.42)], [0.017, 0.018, 0.017, 0.016, 0.015], 26), wood)
            if i == 2: oranges(P @ Matrix.Translation((0.0, -0.05, 1.72)))
            if i == 3: goat(T @ Matrix.Translation((0.52, 0.34, 0.0)) @ Matrix.Scale(0.8, 4) @ Matrix.Rotation(0.05 * math.sin(a), 4, "X"))
            if i == 4: lute(P @ Matrix.Translation((0.04, 0.19, 1.16)) @ turnz(math.pi) @ Matrix.Rotation(0.5, 4, "Y"))
    groups = ("amb", "sun", "dusk", "lamp")
else:
    # ----------------------------------------------------------------------------- the ground
    RX, RY = (1700, 1250) if N > 30 else (950, 720)
    yy = np.geomspace(8.0, 900.0, RY); uu = np.linspace(-0.62, 0.62, RX); Y = np.broadcast_to(yy[:, None], (RY, RX)); X = uu[None] * K * ASP * Y
    bring(Matrix(), "sand", mesh("sand", np.stack([X, Y, lie(X, Y)], -1).reshape(-1, 3), grid_quads(RY, RX)[:, ::-1]), sand)

    PARTS = lion(); tuft = egg((0.75, 0.00, 0.13), (0.10, 0.22, 0.10))
    for i, (x, y, z, k, yaw) in enumerate(PLINTH):
        NOW[0] = 0.0; T = Matrix.Translation((x, y, z)) @ turnz(yaw) @ Matrix.Scale(k, 4); plinth(T); U = T @ Matrix.Translation((0, 0.10, 1.37)); NOW[0] = (17 + i) / 32.0
        if not GONE:
            for me, m in PARTS:
                if m is None: bring(U @ tuft[1], "tuft", tuft[0], rose)
                elif isinstance(me, tuple): bring(U @ me[1], "bit", me[0], m)
                else: bring(U, "lion", me, m)
        else:
            bring(U, "heap", heap(i * 3.7), sand, (0, -0.05, -0.02))
            for q in range(7):
                v, f = petal(0.62, 0.27, 0.1, -0.5); a, d = D.uniform(0, TAU), D.uniform(0.3, 1.5); bring(U, "petal", mesh("petal", v, f), rose, (math.cos(a) * d * 0.8, math.sin(a) * d * 1.1, 1.0 * (1 - d / 1.75) + 0.06), (D.normal(0, 0.35), 0.35 + D.normal(0, 0.3), a))
    if LATE:
        PALM = [palm(3), palm(8)]; WAYS = []; DENT = None
        for i, (x, y, z, k, yaw) in enumerate(RUG):
            NOW[0] = (1 + i) / 32.0; T = Matrix.Translation((x, y, z + 0.02)) @ turnz(yaw) @ Matrix.Scale(k * 1.12, 4); settled(T, i); garden(x, y, yaw, 40 + i)
            if i in (0, 1, 4, 5, 7):
                g = -1 if x < 0 else 1; a, b = x + (3.4 if i < 2 else 2.7) * g, y + 2.4; M = Matrix.Translation((a, b, float(lie(a, b)))) @ turnz(D.uniform(0, TAU)) @ Matrix.Scale(D.uniform(0.85, 1.05), 4); [bring(M, "palm", me, m) for me, m in PALM[i % 2]]
        NOW[0] = 0.0

    NOW[0] = 0.0
    # ------------------------------------------------------------------------- how they came
    for i, (x, y, z, k, yaw) in enumerate(RUG):
        g = -1 if x < 0 else 1; far_ = 46.0 if not tall else 40.0
        C = [(x + g * far_ * 0.62, y + far_), (x + g * far_ * 0.40 - 5 * math.sin(i), y + far_ * 0.62), (x + g * far_ * 0.17 + 5 * math.cos(i * 2.0), y + far_ * 0.30), (x + g * 1.2, y + 3.2), (x - g * 0.2, y + 0.3)]
        P = spline(C, 400); H = lie(P[:, 0], P[:, 1]); u, v = seen(P[:, 0], P[:, 1], H); show_ = []
        for q in range(0, 400, 4):
            # is there a dune in front of them, up to the hat?
            t = np.linspace(0.05, 0.97, 160); lx, ly, lz = P[q, 0] * t, P[q, 1] * t, EYE + (H[q] + 1.7 - EYE) * t; show_.append(bool(np.all(lie(lx, ly) <= lz + 0.05)))
        first = next((q for q in range(len(show_)) if all(show_[q:])), 0) * 4; first = min(first, 300); first = next((q for q in range(first, 400) if -0.02 < u[q] < 1.02), first)
        S_ = np.linspace(first, 399, 12).astype(int); WAY = [[round(float(u[q]), 4), round(float(v[q]), 4), round(float(P[q, 1]), 2)] for q in S_]
        if LATE:
            WAYS.append(WAY); step_ = 0; q = first; dist = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); total = dist[-1] - dist[first]; pace = 0.78; s0 = dist[first]
            if DENT is None:
                n_, m_ = 20, 9; a = np.linspace(0, TAU, n_, endpoint=False); r_ = np.linspace(0, 1, m_); A, R = np.meshgrid(a, r_, indexing="ij"); up = 0.055 * np.exp(-((R - 0.72) / 0.16) ** 2) - 0.10 * (1 - np.clip(R / 0.62, 0, 1) ** 2.2) * 0 + 0.012
                DENT = mesh("step", np.stack([np.cos(A) * R * 0.17, np.sin(A) * R * 0.30, up * (R < 0.99)], -1).reshape(-1, 3), grid_quads(n_, m_).tolist() + [[(n_ - 1) * m_ + j, (n_ - 1) * m_ + j + 1, j + 1, j] for j in range(m_ - 1)]); hollow = plain("hollow", (0.40, 0.205, 0.085), 1.0); pan = lathe([(0.001, 0.016), (0.62, 0.016)], 20)
            NOW[0] = (9 + i) / 32.0
            while s0 < dist[-1] - 1.6:
                q = int(np.searchsorted(dist, s0)); q = min(q, 398); d = P[q + 1] - P[q]; d /= np.linalg.norm(d) + 1e-9; o_ = np.array([-d[1], d[0]]) * (0.17 if step_ % 2 else -0.17); a, b = P[q] + o_; h0 = float(lie(a, b)); nx = float(lie(a + 0.3, b)) - h0, float(lie(a, b + 0.3)) - h0
                M = Matrix.Translation((a, b, h0 + 0.012)) @ Matrix(((1, 0, 0, 0), (0, 1, 0, 0), (nx[0] / 0.3, nx[1] / 0.3, 1, 0), (0, 0, 0, 1))) @ turnz(math.atan2(-d[0], d[1])); w_ = max((s0 - dist[first]) / total, 0.004)
                bring(M, "step", DENT, sand, when=w_); bring(M, "hollow", pan, hollow, size=(0.17, 0.30, 1.0), when=w_); s0 += pace; step_ += 1
            NOW[0] = 0.0
    if LATE: json.dump(dict(K=K, ASP=ASP, EYE=EYE, HZ=HZ, ways=WAYS, seats=[[round(float(c), 4) for c in seen(r[0], r[1], r[2])] + [round(r[1], 2)] for r in RUG], lions=[[round(float(c), 4) for c in seen(r[0], r[1], r[2] + 2.6)] + [round(r[1], 2)] for r in PLINTH]), open(OUT.replace(".exr", ".json"), "w"))

    # -------------------------------------------------------------------- what he had built
    def hanging(T, w, y_, z, h, n, seed):
        """gardens, one above the other, and somebody to water them"""
        r = np.random.RandomState(seed); c = r.uniform(-w / 2, w / 2, n // 60); x = c[r.randint(len(c), size=n)] + r.normal(0, 1.1, n); dz = np.abs(r.normal(0, 1.0, n)) * h * (0.20 + 0.45 * np.abs(np.sin(x * 0.9))) - 0.6
        P = np.stack([np.clip(x, -w / 2, w / 2), y_ - 0.35 * np.exp(-np.maximum(dz, 0)) - r.uniform(0, 0.5, n), z - dz], -1); d = r.normal(size=(n, 3)); e = np.cross(d, r.normal(size=(n, 3))); d /= np.linalg.norm(d, axis=1, keepdims=True); e /= np.linalg.norm(e, axis=1, keepdims=True); q = r.uniform(0.22, 0.48, n)[:, None]
        bring(T, "garden", mesh("garden", np.stack([P - d * q, P + e * q * 0.6, P + d * q, P - e * q * 0.6], 1).reshape(-1, 3), np.arange(n * 4).reshape(-1, 4), hue=np.repeat(r.uniform(0, 1, n), 4)), palm_)
    COLUMN = lathe(smooth_profile([(0.085, 0.0), (0.085, 0.02), (0.060, 0.045), (0.052, 0.40), (0.046, 0.78), (0.060, 0.84), (0.100, 0.93), (0.105, 0.955)], 40), 18); COLLAR = lathe([(0.052, 0.735), (0.062, 0.75), (0.062, 0.79), (0.052, 0.805)], 18)
    def storey(T, w, d_, h, n, seed):
        """pillars of cedar, as many as there are stars, or nearly"""
        bring(T, "inside", slab(w - 7, d_ - 7, h, 0.05), shade_); bring(T, "back", slab(w - 6.4, 0.6, h, 0.05), stone, (0, -d_ / 2 + 5.5, 0))
        for j in range(n): c = (-w / 2 + 1.4 + (w - 2.8) * j / (n - 1), -d_ / 2 + 1.2, 0); bring(T, "door", slab((w - 2.8) / n * 0.42, 0.3, h * 0.62, 0.05), shade_, (c[0] + (w - 2.8) / (n - 1) / 2, -d_ / 2 + 5.05, 0)) if j < n - 1 else None; bring(T, "column", COLUMN, stone, c, size=(h, h, h)); bring(T, "collar", COLLAR, gold, c, size=(h, h, h))
        for g in (-1, 1): [bring(T, "column", COLUMN, stone, (g * (w / 2 - 1.2), -d_ / 2 + 1.2 + (d_ - 2.4) * j / 5, 0), size=(h, h, h)) for j in range(1, 6)]
        bring(T, "roof", slab(w, d_, h * 0.10, 0.1), stone, (0, 0, h * 0.95)); bring(T, "band", slab(w * 1.004, d_ * 1.006, h * 0.085, 0.02), lapis, (0, 0, h * 1.045)); bring(T, "line", slab(w * 1.010, d_ * 1.014, h * 0.022, 0.02), gold, (0, 0, h * 1.13)); bring(T, "edge", slab(w * 1.006, d_ * 1.010, h * 0.055, 0.05), stone, (0, 0, h * 1.15))
        hanging(T, w - 1, -d_ / 2 - 0.4, h * 1.24, h, int(w * 42), seed)
    u, v, d = (0.155, 0.345, 270.0) if not tall else (0.480, 0.372, 270.0); p = at(u, v, d); kk = 0.86 if not tall else 0.50
    T = Matrix.Translation((p.x, d, p.z - 4)) @ turnz(0.26) @ Matrix.Scale(kk, 4); z = 0.0
    bring(T, "hill", slab(150, 90, 9, 1.0), stone, (0, 0, -8.5))
    for j, (w_, d_, h_, n_) in enumerate(((122, 66, 11.0, 27), (94, 50, 10.0, 21), (68, 38, 9.0, 15), (44, 26, 8.0, 11))): storey(T @ Matrix.Translation((0, 0, z)), w_, d_, h_, n_, 60 + j); z += h_ * 1.205
    # and on top of it the only thing I know how to draw, and this time it is as large as a house
    F = T @ Matrix.Translation((0, -4, z)); bring(F, "drum", lathe([(8.5, 0), (8.5, 2.0), (7.6, 2.4), (6.2, 6.0), (5.0, 8.5)], 40), stone); bring(F, "belt", lathe([(8.7, 0.8), (8.8, 1.1), (8.7, 1.4)], 40), gold); V, Q, k = [], [], 0; r = np.random.RandomState(9); C = np.array([0, -2.0, 19.0]); tip = -0.32
    for n_, r0, l_, w_, up, back, y_ in ((23, 6.2, 9.6, 3.5, 0.02, -0.35, 0.7), (23, 6.2, 8.6, 3.3, 0.28, -0.10, 0.2), (19, 5.8, 6.4, 2.9, 0.60, 0.20, -0.4)):
        for j in range(n_):
            a = TAU * (j + 0.5 * (y_ == 0.2)) / n_ + r.normal(0, 0.02); vv, q = petal(l_ * r.uniform(0.95, 1.05), w_, up + r.normal(0, 0.05), back + r.normal(0, 0.08), 12, 7); ex = np.array([math.cos(a), 0, math.sin(a)]); ez = np.array([0, -1.0, 0]); ey = np.cross(ez, ex)
            V.append(vv[:, :1] * ex + vv[:, 1:2] * ey + vv[:, 2:] * ez + ex * r0 + np.array([0, y_, 0])); Q.append(q + k); k += len(vv)
    G = F @ Matrix.Translation(C) @ Matrix.Rotation(tip, 4, "X"); bring(G, "flower", mesh("flower", np.concatenate(V), np.concatenate(Q)), gold)
    seeds = join([(ball(0.44, 8, 5), Matrix.Translation((7.0 * math.sqrt(j / 400) * math.cos(j * 2.39996), -1.2 - 1.0 * (1 - j / 400), 7.0 * math.sqrt(j / 400) * math.sin(j * 2.39996)))) for j in range(400)]); bring(G, "seeds", seeds, rose); bring(G, "disc", lathe([(0.001, 0), (7.2, 0), (7.6, -1.2), (6.0, -2.5)], 48), dull, (0, -1.0, 0), (math.pi / 2, 0, 0))
    # and four needles, so that everybody knows from how far away
    for g in (-1, 1):
        for q in (0, 1): V_ = T @ Matrix.Translation((g * (72 + 15 * q), -22 + 20 * q, -6)); bring(V_, "needle", mesh("needle", [(-2.6, -2.6, 0), (2.6, -2.6, 0), (2.6, 2.6, 0), (-2.6, 2.6, 0), (-1.7, -1.7, 44), (1.7, -1.7, 44), (1.7, 1.7, 44), (-1.7, 1.7, 44)], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], False), stone); bring(V_, "cap", mesh("cap", [(-1.75, -1.75, 44), (1.75, -1.75, 44), (1.75, 1.75, 44), (-1.75, 1.75, 44), (0, 0, 50)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], False), gold); bring(V_, "belt", slab(5.0, 5.0, 1.6, 0.05), lapis, (0, 0, 9)); bring(V_, "line", slab(5.15, 5.15, 0.4, 0.05), gold, (0, 0, 10.6))
    for j in range(15): bring(T, "stair", slab(24 - j * 0.5, 2.4, 1.0, 0.05), stone, (0, -60 + 1.9 * j, -8.8 + 0.62 * j))
    # things that nobody has looked at for a while
    D = np.random.RandomState(31)
    jar = [lathe(smooth_profile([(0.10, 0), (0.26, 0.20), (0.36, 0.55), (0.30, 0.85), (0.13, 1.02), (0.12, 1.14), (0.18, 1.22), (0.10, 1.20)], 40), 48), lathe(smooth_profile([(0.20, 0), (0.24, 0.05), (0.08, 0.16), (0.07, 0.36), (0.30, 0.52), (0.40, 0.78), (0.36, 0.80), (0.24, 0.56)], 40), 48)]; shield = lathe(smooth_profile([(0.70, 0.0), (0.72, 0.02), (0.60, 0.07), (0.40, 0.09), (0.22, 0.11), (0.16, 0.17), (0.001, 0.22)], 40), 60)
    for i, (x, y, z, k, yaw) in enumerate(PLINTH):
        T = Matrix.Translation((x, y, z)) @ turnz(yaw) @ Matrix.Scale(k, 4); g = 1 if x < 0 else -1
        for q in range(3): a, b = g * D.uniform(1.8, 2.7), D.uniform(-2.2, 0.8); bring(T, "jar", jar[(i + q) % 2], (gold, rose, lapis)[(i + q) % 3], (a, b, -0.22 + float(lie(*(T @ Vector((a, b, 0)))[:2])) - z), (D.normal(0, 0.16), D.normal(0, 0.16), 0), D.uniform(0.75, 1.15))
        bring(T, "shield", shield, gold, (g * 0.55, -2.32, 0.42), (1.22, 0, 0), 0.92)
    groups = ("amb", "sun", "dusk", "lamp")

# --------------------------------------------------------------------------------- the light
w = s.world; w.use_nodes = True; t = w.node_tree; bg = t.nodes["Background"]; co = t.nodes.new("ShaderNodeTexCoord"); sep = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(co.outputs["Generated"], sep.inputs[0])
rp = t.nodes.new("ShaderNodeValToRGB"); t.links.new(sep.outputs["Z"], rp.inputs[0]); STOPS = [(0.0, (1.0, 0.80, 0.55)), (0.10, (0.95, 0.88, 0.80)), (0.35, (0.55, 0.72, 0.95)), (1.0, (0.22, 0.42, 0.85))]
while len(rp.color_ramp.elements) < 4: rp.color_ramp.elements.new(0.5)
for e, (p, c) in zip(rp.color_ramp.elements, STOPS): e.position, e.color = p, (*c, 1)
t.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 0.75; w.lightgroup = "amb"
def sunlamp(way, power, angle, group):
    l = bpy.data.lights.new(group, "SUN"); l.energy, l.angle = power, angle; o = bpy.data.objects.new(group, l); bpy.context.scene.collection.objects.link(o); o.rotation_euler = Vector(way).to_track_quat("-Z", "Y").to_euler(); o.lightgroup = group
sunlamp((-0.62, -0.26, -0.78), 4.4, 0.015, "sun")
sunlamp((-0.93, -0.36, -0.235), 4.6, 0.035, "dusk")
# in the evening gold has something to look at
area((150, 60, 26) if not WALK else (14, 2, 3), (0, 20, 0) if not WALK else (0, 0, 0), 170 if not WALK else 9, 95000.0 if not WALK else 700.0, (1, 1, 1), "dusk", size_y=46 if not WALK else 6)
if WALK:
    c = bpy.data.cameras.new("eye"); c.type = "ORTHO"; o = bpy.data.objects.new("eye", c); s.collection.objects.link(o); up = 0.30; o.location = (0, -40, -0.15 + high / 2 + 40 * math.tan(up)); o.rotation_euler = (math.pi / 2 - up, 0, 0); s.camera = o; c.clip_end = 200
    SIZE = (SIZE[0], int(SIZE[0] * W * high * math.cos(up) / (8 * cell) / 2) * 2); c.ortho_scale = max(8 * cell, W * high * math.cos(up)); print("atlas", SIZE)
else: camera((0, 0, EYE), (0, 10, EYE), FOV, shift=(0, HZ - 0.5)); s.camera.data.clip_end = 4000
shoot(OUT, SIZE, N, groups=groups, numbers=("air", "who", "when") if not WALK else (), bounces=5, clear=True)
