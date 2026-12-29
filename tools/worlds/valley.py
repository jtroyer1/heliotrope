"""ABUNDANCE. A valley with seven houses in it, and no two of them would agree about roofs. When you
come it lies under a cloud. Whoever is given light gets a hole in the cloud; whoever is given bread
lays a table outside; and then somebody has time.

    valley.py wide|tall|widefull|tallfull out.exr [width samples]      (full: everybody has everything)
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *

FULL = sys.argv[1].endswith("full")
sys.argv[1] = sys.argv[1].replace("full", "")
tall, OUT, SIZE, N = slate()
s = fresh(111)
D = np.random.RandomState(12)
FOV, EYE, HZ = (40.0, 20.0, 0.335) if not tall else (50.0, 21.0, 0.36)
K = 2 * math.tan(math.radians(FOV / 2)); ASP = SIZE[0] / SIZE[1]
# where in the picture each of them lives, how large, and which way it looks
SITES = [(0.095, 0.915, 0.76, 0.35), (0.080, 0.165, 1.55, 0.45), (0.248, 0.190, 1.60, 0.25), (0.768, 0.185, 1.50, -0.25), (0.918, 0.185, 1.50, -0.45), (0.775, 0.590, 0.92, -0.50), (0.890, 0.800, 0.74, -0.30)] if not tall else \
        [(0.085, 0.690, 0.95, 0.5), (0.105, 0.500, 1.15, 0.4), (0.345, 0.335, 1.50, 0.2), (0.530, 0.320, 1.55, 0.0), (0.715, 0.335, 1.50, -0.2), (0.925, 0.485, 1.15, -0.4), (0.930, 0.680, 0.95, -0.5)]


def at(u, v, d): return Vector(((u - 0.5) * K * ASP * d, d, EYE + (HZ - v) * K * d))
def ease(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)


# ------------------------------------------------------------------------------------ the land
def lie(x, y):
    """before anybody dug it over"""
    x, y = np.asarray(x, float), np.asarray(y, float)
    c = x + 5.0 * np.sin(y / 36.0 + 0.5) + 5.0 * fbm(y / 44.0, x / 90.0, 0.7, 2)
    out = np.sqrt(c * c + 30.0)
    h = 0.46 * np.maximum(out - 9.0, 0) + 0.004 * np.maximum(out - 14.0, 0) ** 2 * np.exp(-out / 90.0)
    h = h + 5.0 * fbm(x / 34.0, y / 40.0, 2.0, 3, 0.45) * ease(6, 26, out)
    for a, b, rx, ry, k in (SPURS): h = h + k * np.exp(-((x - a) / rx) ** 2 - ((y - b) / ry) ** 2)
    if tall: h = h + 0.55 * np.maximum(y - 62.0, 0) * np.exp(-np.maximum(y - 150, 0) / 200)
    # everybody has levelled a piece for the house, and the steps go round it
    for a, b, r, zc in PADS:
        d = np.sqrt((x - a) ** 2 + ((y - b) * 0.9) ** 2) + 1.2 * fbm(x * 0.25, y * 0.25, 1.0, 2)
        h = h + (zc - h) * ease(r * 2.3, r, d)
    return h

PADS = []
SPURS = ((-52, 118, 30, 24, 24.0), (-22, 104, 15, 16, 9.0), (56, 122, 30, 24, 25.0), (30, 112, 14, 18, 14.0), (34, 58, 12, 11, 4.0)) if not tall else ((-46, 96, 24, 20, 8.0), (46, 96, 24, 20, 8.0))


def dug(h, y):
    """.. and afterwards: a step, and how far along it one is"""
    T = 1.9 * np.maximum(y / 60.0, 1.0) ** 0.62
    k = h / T; f = k - np.floor(k); wall = 0.20
    z = T * (np.floor(k) + ease(1 - wall, 1.0, f) + 0.09 * np.exp(-((f - 0.035) / 0.028) ** 2))
    return np.where(h > 0.25, z, np.minimum(h, 0.25) * 0.4), f, np.floor(k), T


def ground(x, y):
    h = lie(x, y); z, f, L, T = dug(h, y)
    yard = np.zeros_like(np.asarray(z, float))
    for a, b, r, zc in PADS:
        d = np.sqrt((x - a) ** 2 + ((y - b) * 0.9) ** 2) + 0.5 * fbm(np.asarray(x) * 0.5, np.asarray(y) * 0.5, 1.0, 2)
        yard = np.maximum(yard, ease(r * 1.05, r * 0.92, d))
    return z, f, L, T, yard


def find(u, v):
    """what one would hit, looking there"""
    d = np.geomspace(20, 420, 4000); x = (u - 0.5) * K * ASP * d; z = EYE + (HZ - v) * K * d
    g = lie(x, d); i = np.argmax(z <= g)
    if z[i] > g[i]: sys.exit("nothing to stand on at %.2f %.2f" % (u, v))
    return x[i], d[i]


HOME = []
for i, (u, v, k, yaw) in enumerate(SITES):
    x, y = find(u, v); T_ = 1.9 * max(y / 60.0, 1.0) ** 0.62; r = (6.4, 6.0, 6.6, 6.4, 7.0, 5.6, 7.0)[i] * k
    HOME.append([x, y, float(T_ * (np.floor(lie(x, y) / T_) + 0.30)), k, yaw, r])
for i, h in enumerate(HOME):
    PADS.append((h[0], h[1], h[5], h[2])); T_ = 1.9 * max(h[1] / 60.0, 1.0) ** 0.62
    h[2] = float(dug(np.array(h[2]), np.array(h[1]))[0]); x, y, zc = h[:3]
    print("house %d stands %.0f away, %.0f to the side, %.0f up" % (i, y, x, zc))

# --------------------------------------------------------------------------------- materials
def far(m):
    """how much air there is in front of it"""
    z = m.node("CameraData", _out=1)
    m.write("mist", m.math("SUBTRACT", 1.0, m.math("EXPONENT", m.math("MULTIPLY", m.math("MAXIMUM", m.math("SUBTRACT", z, 30.0), 0.0), -0.0052)), clamp=True))
    m.write("who", m.attr("who", "OBJECT")); return m

def leafy(m, through, color):
    """light comes through it from behind"""
    out = [n for n in m.t.nodes if n.type == "OUTPUT_MATERIAL"][0]
    tr = m.t.nodes.new("ShaderNodeBsdfTranslucent"); mx = m.t.nodes.new("ShaderNodeMixShader"); mx.inputs[0].default_value = through
    if hasattr(color, "links"): m.t.links.new(color, tr.inputs["Color"])
    else: tr.inputs["Color"].default_value = (*color, 1)
    m.t.links.new(m.b.outputs[0], mx.inputs[1]); m.t.links.new(tr.outputs[0], mx.inputs[2]); m.t.links.new(mx.outputs[0], out.inputs[0]); return m

def plain(name, color, rough=0.7, **kw):
    """painted, and a while ago"""
    m = Mat(name, rough=rough, **kw); n = m.noise(m.where(), scale=2.2, detail=6, rough=0.6)
    m.set(color=m.ramp(n, [(0.25, tuple(c * 0.70 for c in color)), (0.65, color)]), normal=m.bump(m.noise(m.where(), scale=18, detail=4), 0.14, 0.02)); return far(m)

#        water              young rice            ripe                  lavender              beans                 flowers               grass
CROPS = [(0.05, 0.075, 0.06), (0.16, 0.33, 0.030), (0.62, 0.40, 0.055), (0.24, 0.13, 0.40), (0.06, 0.17, 0.025), (0.60, 0.13, 0.055), (0.11, 0.22, 0.030)]
land = Mat("land", rough=0.9, spec=0.2); o = land.where()
ki, fl, st, yd, rw = (land.attr(q) for q in ("kind", "f", "steep", "yard", "row"))
crop = land.ramp(ki, [(max(0, (i - 0.5) / 7), c) for i, c in enumerate(CROPS)], "CONSTANT")
n1 = land.noise(o, scale=0.35, detail=6, rough=0.6); n2 = land.noise(o, scale=3.0, detail=5, rough=0.65)
rows = land.math("MULTIPLY", land.math("ADD", land.math("SINE", land.math("MULTIPLY", rw, 9.5)), 1.0), 0.5)
crop = land.mix(land.math("MULTIPLY", rows, 0.62), crop, land.mix(0.80, crop, (0.075, 0.050, 0.022)))
crop = land.mix(land.math("MULTIPLY", n1, 0.35), crop, land.mix(0.55, crop, (0.02, 0.045, 0.008)))
stone = land.ramp(land.node("TexVoronoi", _out=0, Vector=land.stretch(o, (1, 1, 2.1)), Scale=2.4), [(0.0, (0.34, 0.29, 0.20)), (0.45, (0.26, 0.22, 0.145)), (0.66, (0.095, 0.095, 0.050))])
grassy = land.ramp(n2, [(0.30, (0.045, 0.11, 0.014)), (0.72, (0.13, 0.24, 0.035))])
wall = land.mix(land.step(0.36, 0.52, land.noise(o, scale=0.22, detail=5, rough=0.62)), stone, grassy)
path = land.ramp(n2, [(0.3, (0.34, 0.25, 0.15)), (0.7, (0.52, 0.41, 0.27))])
c_ = land.mix(st, crop, wall); c_ = land.mix(land.step(0.02, 0.055, fl), land.mix(st, grassy, c_), c_); c_ = land.mix(yd, c_, land.mix(land.step(0.52, 0.60, n1), path, grassy))
wet = land.math("MULTIPLY", land.math("LESS_THAN", ki, 0.5 / 7), land.math("MULTIPLY", land.math("SUBTRACT", 1.0, st), land.math("SUBTRACT", 1.0, yd)))
wet = land.math("MULTIPLY", wet, land.step(0.07, 0.085, fl))
land.set(color=c_, rough=land.math("SUBTRACT", 0.92, land.math("MULTIPLY", wet, 0.87)), spec=land.math("ADD", 0.15, land.math("MULTIPLY", wet, 0.6)),
         normal=land.bump(land.math("MULTIPLY", land.math("ADD", land.math("MULTIPLY", n2, 0.8), land.math("MULTIPLY", rows, 0.55)), land.math("SUBTRACT", 1.0, wet)), 0.55, 0.22)); far(land)
grow_ = Mat("crops", rough=0.6, sheen=0.3); ki = grow_.attr("kind"); tip = grow_.attr("tip"); hue = grow_.attr("hue")
base = grow_.ramp(ki, [(0.0, (0.16, 0.30, 0.03)), (0.5 / 7, (0.12, 0.30, 0.022)), (1.5 / 7, (0.55, 0.36, 0.06)), (2.5 / 7, (0.10, 0.19, 0.05)), (3.5 / 7, (0.06, 0.20, 0.02)), (4.5 / 7, (0.09, 0.22, 0.02)), (5.5 / 7, (0.10, 0.24, 0.025))], "CONSTANT")
tops = grow_.ramp(ki, [(0.0, (0.28, 0.48, 0.05)), (0.5 / 7, (0.30, 0.55, 0.05)), (1.5 / 7, (0.95, 0.66, 0.16)), (2.5 / 7, (0.42, 0.22, 0.75)), (3.5 / 7, (0.14, 0.34, 0.04)), (4.5 / 7, (0.95, 0.16, 0.05)), (5.5 / 7, (0.26, 0.42, 0.06))], "CONSTANT")
petal_ = grow_.mix(grow_.math("GREATER_THAN", hue, 0.55), (0.95, 0.14, 0.05), grow_.mix(grow_.math("GREATER_THAN", hue, 0.80), (0.98, 0.62, 0.08), (0.90, 0.40, 0.55)))
isf = grow_.math("MULTIPLY", grow_.math("GREATER_THAN", ki, 4.5 / 7), grow_.math("LESS_THAN", ki, 5.5 / 7))
c_ = grow_.mix(grow_.step(0.25, 0.75, tip), base, grow_.mix(isf, tops, petal_)); c_ = grow_.mix(grow_.math("MULTIPLY", hue, 0.35), c_, grow_.mix(0.5, c_, (0.30, 0.34, 0.03)))
grow_.set(color=c_); leafy(grow_, 0.40, c_); far(grow_)
bark = plain("bark", (0.16, 0.105, 0.065), 0.9)
LEAF = {}
for nm, a, b in (("round", (0.045, 0.125, 0.012), (0.14, 0.29, 0.025)), ("olive", (0.12, 0.17, 0.075), (0.26, 0.33, 0.17)), ("dark", (0.016, 0.050, 0.010), (0.050, 0.115, 0.022)), ("blossom", (0.62, 0.30, 0.38), (0.95, 0.70, 0.74)), ("palm", (0.06, 0.15, 0.018), (0.20, 0.34, 0.035)), ("orange", (0.85, 0.28, 0.01), (0.95, 0.40, 0.02)), ("pink", (0.70, 0.035, 0.22), (0.95, 0.10, 0.38))):
    m = Mat("leaf_" + nm, rough=0.5, sheen=0.2); h = m.attr("hue"); c = m.mix(h, a, b); m.set(color=c); LEAF[nm] = far(leafy(m, 0.35, c))

white = plain("white", (0.86, 0.84, 0.80), 0.75); blue = plain("blue", (0.030, 0.14, 0.52), 0.35, coat=0.5); wood = plain("wood", (0.33, 0.19, 0.095), 0.7); pale = plain("pale", (0.58, 0.42, 0.25), 0.75)
mud = plain("mud", (0.52, 0.27, 0.13), 0.95); red = plain("red", (0.52, 0.055, 0.035), 0.55); felt = plain("felt", (0.80, 0.76, 0.66), 0.95, sheen=0.4); coral = plain("coral", (0.80, 0.33, 0.22), 0.8); grey = plain("grey", (0.42, 0.41, 0.39), 0.85)
cream = plain("cream", (0.90, 0.80, 0.60), 0.5, coat=0.3); green_ = plain("green", (0.05, 0.22, 0.10), 0.5); dark = plain("dark", (0.05, 0.035, 0.025), 0.6); gilt = Mat("gilt", color=(0.95, 0.62, 0.22), metal=1.0, rough=0.25); far(gilt)
thatch = Mat("thatch", rough=0.95, sheen=0.4); g = thatch.attr("along"); a_ = thatch.attr("round")
straw = thatch.noise(thatch.stretch(thatch.where("Object"), (9, 9, 0.9)), scale=2.6, detail=5, rough=0.7)
layer = thatch.math("FRACT", thatch.math("MULTIPLY", g, 2.1))
thatch.set(color=thatch.mix(thatch.step(0.80, 1.0, layer), thatch.ramp(straw, [(0.28, (0.16, 0.095, 0.035)), (0.70, (0.58, 0.40, 0.17))]), (0.06, 0.035, 0.014)), normal=thatch.bump(thatch.math("ADD", straw, thatch.math("MULTIPLY", layer, -0.8)), 0.9, 0.12)); far(thatch)
brick = Mat("brick", rough=0.85); o = brick.where("Object")
bk = brick.node("TexBrick", Vector=brick.node("CombineXYZ", X=brick.math("ADD", brick.node("SeparateXYZ", _out=0, Vector=o), brick.node("SeparateXYZ", _out=1, Vector=o)), Y=brick.node("SeparateXYZ", _out=2, Vector=o)), Scale=2.3, Color1=(0.42, 0.095, 0.045, 1), Color2=(0.58, 0.17, 0.075, 1), Mortar=(0.55, 0.50, 0.43, 1))
brick.set(color=bk, normal=brick.bump(bk, 0.4, 0.02)); far(brick)
tile = Mat("tile", rough=0.6, coat=0.15); o = tile.where("Generated")
tile.set(color=tile.ramp(tile.noise(tile.where("Object"), scale=5, detail=5), [(0.3, (0.10, 0.11, 0.14)), (0.7, (0.24, 0.25, 0.30))])); far(tile)
glass = Mat("glass", color=(0.02, 0.03, 0.04), rough=0.05, coat=1.0); far(glass)
lit = Mat("lit", color=(0.12, 0.08, 0.04), rough=0.3, glow=(1.0, 0.62, 0.26), power=5.0); far(lit)
band = Mat("band", rough=0.9); a_ = band.attr("round"); al = band.attr("along")
zz = band.math("PINGPONG", band.math("MULTIPLY", a_, 26.0), 0.5); band.set(color=band.mix(band.math("GREATER_THAN", band.math("ADD", zz, band.math("MULTIPLY", al, 0.0)), 0.25), (0.62, 0.075, 0.035), (0.90, 0.52, 0.10))); far(band)
stripe = Mat("stripe", rough=0.45, coat=0.5, sheen=0.2); a_ = stripe.attr("round"); w_ = stripe.math("GREATER_THAN", stripe.math("FRACT", stripe.math("MULTIPLY", a_, 9.0)), 0.5)
stripe.set(color=stripe.mix(w_, (0.92, 0.86, 0.72), (0.72, 0.075, 0.045)), normal=stripe.bump(stripe.math("ABSOLUTE", stripe.math("SINE", stripe.math("MULTIPLY", a_, 9.0 * TAU))), 0.4, 0.10)); far(stripe)
cloth = plain("cloth", (0.92, 0.90, 0.85), 0.9, sheen=0.3); crust = plain("crust", (0.62, 0.30, 0.085), 0.6); fruit = plain("fruit", (0.85, 0.28, 0.03), 0.35, coat=0.4); leafg = plain("salad", (0.12, 0.34, 0.03), 0.6); wine = plain("jug", (0.10, 0.18, 0.36), 0.25, coat=0.8)
SHIRT = [plain("shirt%d" % i, c, 0.9, sheen=0.4) for i, c in enumerate([(0.75, 0.10, 0.06), (0.05, 0.22, 0.52), (0.88, 0.60, 0.08), (0.88, 0.86, 0.80), (0.10, 0.42, 0.26), (0.55, 0.13, 0.42), (0.92, 0.38, 0.16), (0.16, 0.50, 0.62)])]
LEGS = [plain("legs%d" % i, c, 0.9) for i, c in enumerate([(0.05, 0.07, 0.15), (0.24, 0.17, 0.11), (0.10, 0.10, 0.10), (0.42, 0.36, 0.27), (0.42, 0.06, 0.05)])]
SKIN = [far(Mat("skin%d" % i, color=c, rough=0.5, sss=0.0)) for i, c in enumerate(SKINS)]
HAIR = [plain("hair%d" % i, c, 0.6) for i, c in enumerate([(0.012, 0.009, 0.008), (0.05, 0.022, 0.010), (0.30, 0.15, 0.05), (0.62, 0.60, 0.57), (0.018, 0.012, 0.010)])]
NOW = [0.0]                                                 # who is being furnished, and with what (see darkroom.py)


def bring(T, name, me, mat, at_=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="amb"):
    if mat is lit: group = "lamp"
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group); z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(at_) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    o["who"] = NOW[0]; return o


# ----------------------------------------------------------------------------------- the ground
RX, RY = (1500, 1150) if N > 30 else (900, 700)
yy = np.geomspace(17.0, 430.0, RY); uu = np.linspace(-0.62, 0.62, RX)
Y = np.broadcast_to(yy[:, None], (RY, RX)); X = uu[None] * K * ASP * Y
Z, F, L, T, YD = ground(X, Y)
cell = np.floor((Y + 7.0 * np.sin(L * 2.1) + X * 0.2) / (13.0 + 6.0 * np.abs(np.sin(L * 5.3))) + L * 0.37)
h_ = np.abs(np.sin(L * 127.1 + cell * 311.7 + (X > 0) * 74.7) * 43758.5453) % 1.0
KIND = np.select([h_ < 0.34, h_ < 0.54, h_ < 0.68, h_ < 0.77, h_ < 0.86, h_ < 0.92], [0, 1, 2, 3, 4, 5], 6)
KIND = np.where(lie(X, Y) < 0.9, 6, KIND)
gz = np.hypot(np.gradient(Z, axis=0) / np.gradient(Y, axis=0), np.gradient(Z, axis=1) / np.maximum(np.gradient(X, axis=1), 1e-6))
Z = Z - 0.16 * T * (KIND == 0) * (F > 0.08) * (F < 0.80) * (1 - YD)          # water lies a little lower than the edge of the field
bring(Matrix(), "land", mesh("land", np.stack([X, Y, Z], -1).reshape(-1, 3), grid_quads(RY, RX)[:, ::-1], kind=(KIND / 7.0).ravel(), f=F.ravel(), steep=ease(0.75, 1.15, gz).ravel(), yard=YD.ravel(), row=(F * T * 2.6).ravel()), land)


def crops(n, near, far_):
    """what grows on it. (Every blade; but only as far as one can see blades)"""
    d = np.exp(D.uniform(math.log(near), math.log(far_), n)); x = D.uniform(-0.60, 0.60, n) * K * ASP * d
    h = lie(x, d); z, f, L_, T_, yd = ground(x, d)
    ce = np.floor((d + 7.0 * np.sin(L_ * 2.1) + x * 0.2) / (13.0 + 6.0 * np.abs(np.sin(L_ * 5.3))) + L_ * 0.37)
    hh = np.abs(np.sin(L_ * 127.1 + ce * 311.7 + (x > 0) * 74.7) * 43758.5453) % 1.0
    kd = np.select([hh < 0.34, hh < 0.54, hh < 0.68, hh < 0.77, hh < 0.86, hh < 0.92], [0, 1, 2, 3, 4, 5], 6); kd = np.where(h < 0.9, 6, kd)
    # in rows, where it was sown in rows
    rows_ = np.sin(f * T_ * 2.6 * 9.5)
    ok = (yd < 0.25) & (f < 0.80) & (f > 0.06) & ((rows_ < 0.15) | (kd == 6) | (kd == 2) | (kd == 5)) & ((kd != 0) | (D.uniform(size=n) < 0.5))
    # .. and along the top of every wall some grass
    top = (yd < 0.25) & (f > 0.80) & (D.uniform(size=n) < 0.55); ok |= top; kd = np.where(top, 6, kd)
    x, d, z, kd = x[ok], d[ok], z[ok], kd[ok]; m = len(x); B = 6
    high = np.array([0.34, 0.50, 0.78, 0.62, 0.42, 0.55, 0.30])[kd] * np.maximum(d / 42.0, 1.0) ** 0.55 * D.uniform(0.7, 1.25, m)
    P = np.repeat(np.stack([x, d, z - 0.02 - 0.16 * 1.9 * (kd == 0)], -1), B, 0); H = np.repeat(high, B); kk = np.repeat(kd, B); q = m * B
    a = D.uniform(0, TAU, q); lean = D.uniform(0.10, 0.55, q); wd = (0.030 + 0.030 * (kk == 4) + 0.018 * (kk == 3)) * np.maximum(P[:, 1] / 40.0, 1.0) * D.uniform(0.7, 1.4, q)
    dr = np.stack([np.cos(a), np.sin(a), np.zeros(q)], -1); sd = np.stack([-np.sin(a), np.cos(a), np.zeros(q)], -1)
    P = P + dr * (0.12 * D.uniform(0, 1, q))[:, None]; up = np.array([0, 0, 1.0])
    mid = P + up * (H * 0.55)[:, None] + dr * (H * lean * 0.35)[:, None]; end = P + up * (H * (1 - 0.35 * lean))[:, None] + dr * (H * lean)[:, None]
    e = np.where(kk == 5, 1.9, np.where(kk == 3, 1.3, np.where(kk == 2, 1.1, 0.12)))[:, None]; w = wd[:, None]
    V = np.stack([P - sd * w * 0.5, P + sd * w * 0.5, mid - sd * w * 0.6, mid + sd * w * 0.6, end - sd * w * 0.5 * e, end + sd * w * 0.5 * e], 1)
    Q = (np.arange(q)[:, None, None] * 6 + np.array([[0, 1, 3, 2], [2, 3, 5, 4]])[None]).reshape(-1, 4)
    print("%d blades" % q)
    return mesh("crops", V.reshape(-1, 3), Q, kind=np.repeat(kk / 7.0, 6), tip=np.tile([0, 0, 0.45, 0.45, 1, 1], q), hue=np.repeat(D.uniform(0, 1, q), 6))

for n_, a, b in ((150000, 22, 60), (130000, 60, 150)) if N > 30 else ((40000, 22, 60), (40000, 60, 150)): bring(Matrix(), "crops", crops(n_, a, b), grow_)


# ------------------------------------------------------------------------------------- the trees
def leaves(C, R, n, size, seed, flat=1.0, long_=1.0):
    """a cloud of leaves round some points"""
    r = np.random.RandomState(seed); C = np.asarray(C, float); i = r.randint(len(C), size=n); d = r.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    P = C[i] + d * (np.asarray(R)[i] * r.uniform(0.55, 1.05, n) ** 0.6)[:, None] * np.array([1, 1, flat])
    t = np.cross(d + r.normal(0, 0.5, (n, 3)), r.normal(size=(n, 3))); t /= np.linalg.norm(t, axis=1, keepdims=True); b = np.cross(d + r.normal(0, 0.35, (n, 3)), t); b /= np.linalg.norm(b, axis=1, keepdims=True); z = (size * r.uniform(0.7, 1.35, n))[:, None]
    V = np.stack([P - t * z * long_, P + b * z * 0.55, P + t * z * long_, P - b * z * 0.55], 1).reshape(-1, 3)
    return V, np.arange(n * 4).reshape(-1, 4), np.repeat(np.clip(0.5 + 0.5 * d[:, 2] + r.normal(0, 0.22, n), 0, 1), 4)


def tree(kind, seed):
    r = np.random.RandomState(seed); parts = []; C = []; R = []
    if kind == "cypress":
        h = 7.0; C = [(0, 0, z) for z in np.linspace(0.7, h * 0.95, 16)]; R = [0.72 * math.sin(math.pi * min(1, (z / h) * 0.92 + 0.10)) ** 0.7 + 0.06 for _, _, z in C]
        parts.append(tube([(0, 0, -0.5), (0, 0, 2.0)], 0.16, 8)); V, Q, H = leaves(C, R, 5200, 0.13, seed, 1.0, 1.6); leaf_ = "dark"
    elif kind == "palm":
        top = np.array([0.5, 0.1, 6.4]); parts.append(tube(spline([(0, 0, -0.4), (0.05, 0, 2.4), tuple(top)], 26), np.linspace(0.20, 0.12, 26), 10, relief=lambda S, T_, r_: 0.10 * np.abs(np.sin(S * 9))))
        VV, QQ, HH, k = [], [], [], 0
        for j in range(17):
            a = j * 2.4 + r.normal(0, 0.1); e = r.uniform(0.10, 0.9); l_ = r.uniform(2.3, 3.0); u_ = np.linspace(0, 1, 22)
            spine = np.stack([np.cos(a) * u_ * l_ * math.cos(e * 0.6), np.sin(a) * u_ * l_ * math.cos(e * 0.6), l_ * (math.sin(e) * u_ - 0.95 * u_ ** 2.2)], -1) + top; sd = np.array([-math.sin(a), math.cos(a), 0])
            for g in (-1, 1):
                w = 0.62 * np.sin(math.pi * np.clip(u_ * 0.93 + 0.05, 0, 1)) ** 0.6; tip = spine + sd * (g * w)[:, None] + np.array([math.cos(a), math.sin(a), 0]) * (0.34 * w)[:, None] - np.array([0, 0, 1]) * (0.42 * w)[:, None]
                for q in range(21): VV += [spine[q], spine[q] + (spine[q + 1] - spine[q]) * 0.62, tip[q] + (tip[q + 1] - tip[q]) * 0.40, tip[q]]; QQ.append((k, k + 1, k + 2, k + 3)); HH += [0.3 + 0.5 * r.uniform()] * 4; k += 4
        V, Q, H = np.array(VV), np.array(QQ), np.array(HH); leaf_ = "palm"
    else:
        h = {"round": 1.7, "olive": 1.5, "blossom": 1.6, "orange": 1.5}[kind]
        parts.append(limb([(0, 0, -0.5), (r.normal(0, 0.1), r.normal(0, 0.1), h * 0.6), (r.normal(0, 0.12), 0, h * 1.35)], [0.20, 0.14, 0.09]))
        for j in range(9):
            a = j * 2.4; q = r.uniform(0.35, 1.05); z = h * 1.35 + 0.95 * (1 - (q / 1.15) ** 2) * r.uniform(0.6, 1.4); C.append((math.cos(a) * q * 1.25, math.sin(a) * q * 1.25, z)); R.append(r.uniform(0.55, 0.85)); parts.append(limb([(0, 0, h * 0.8), (C[-1][0] * 0.5, C[-1][1] * 0.5, (h * 0.8 + z) / 2 + 0.1), C[-1]], [0.075, 0.05, 0.025], 10, 7))
        V, Q, H = leaves(C, R, 6200, 0.105 if kind != "olive" else 0.085, seed, 0.85, 1.25 if kind != "olive" else 1.9); leaf_ = "round" if kind == "orange" else kind
    trunk = join([p if isinstance(p, tuple) else (p, Matrix()) for p in parts]); out = [(trunk, bark), (mesh("leaves", V, Q, hue=H), LEAF[leaf_])]
    if kind == "orange":
        c = np.array(C)[r.randint(len(C), size=46)] + (lambda d: d / np.linalg.norm(d, axis=1, keepdims=True) * 0.72)(r.normal(size=(46, 3)))
        out.append((join([(ball(0.075, 10, 7), Matrix.Translation(tuple(q))) for q in c]), LEAF["orange"]))
    return out

FOREST = {k: [tree(k, 40 + i * 7 + j) for j in range(n)] for i, (k, n) in enumerate((("round", 3), ("olive", 2), ("cypress", 2), ("blossom", 2), ("orange", 2), ("palm", 2)))}
def plant(kind, x, y, k=1.0, z=None):
    if z is None: z = float(ground(np.array(x), np.array(y))[0])
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(D.uniform(0, TAU), 4, "Z") @ Matrix.Rotation(D.normal(0, 0.05), 4, "X") @ Matrix.Scale(k, 4)
    for me, m in FOREST[kind][D.randint(len(FOREST[kind]))]: bring(M, kind, me, m)

n = 0
for _ in range(5200):
    d = math.exp(D.uniform(math.log(24), math.log(330))); x = D.uniform(-0.56, 0.56) * K * ASP * d
    if float(lie(x, d)) < 0.6 and D.uniform() < 0.6: continue
    if any(math.hypot(x - a, y_ - d) < r * 1.05 for a, y_, r, _ in PADS): continue
    # they stand together, as trees do
    c = float(fbm(x / 22.0, d / 26.0, 6.0, 2)); near = min(d / 60.0, 1.0)
    if c < 0.10 + 0.24 * (1 - near) and D.uniform() > 0.035 + 0.05 * near: continue
    # nobody stands in front of a house
    if any(abs((x / d) - (a / y_)) < r * 1.45 / y_ and d < y_ and d > y_ * 0.50 for a, y_, r, _ in PADS): continue
    plant(D.choice(["round", "round", "olive", "olive", "cypress", "blossom", "orange"]), x, d, D.uniform(0.75, 1.25) * max(d / 62.0, 1.0) ** 0.55); n += 1
print(n, "trees")


# ------------------------------------------------------------------------------------ the houses
def box(T, m, at_, size, edge=0.05): return bring(T, "box", slab(*size, min(edge, min(size) * 0.45)), m, at_)
def window(T, at_, w=0.7, h=0.95, turn=0.0, frame=white, bars=True, shutters=None):
    W = T @ Matrix.Translation(at_) @ Matrix.Rotation(turn, 4, "Z")
    box(W, frame, (0, 0.02, -0.06), (w + 0.18, 0.12, h + 0.16), 0.02); bring(W, "pane", slab(w, 0.03, h, 0.0), lit, (0, -0.05, 0.02))
    if bars: box(W, frame, (0, -0.075, 0.02), (0.05, 0.04, h), 0.0); box(W, frame, (0, -0.075, h * 0.52), (w, 0.04, 0.05), 0.0)
    if shutters:
        for g in (-1, 1): bring(W, "shutter", slab(w * 0.52, 0.05, h + 0.06, 0.01), shutters, (g * (w * 0.80 + 0.06), -0.07, -0.02), (0, 0, g * 0.25))
def door(T, at_, w=1.0, h=2.0, m=blue, turn=0.0):
    W = T @ Matrix.Translation(at_) @ Matrix.Rotation(turn, 4, "Z"); box(W, white, (0, 0.03, 0), (w + 0.24, 0.12, h + 0.12), 0.02); box(W, m, (0, -0.05, 0), (w, 0.08, h), 0.02); bring(W, "knob", ball(0.05, 10, 7), gilt, (w * 0.36, -0.12, h * 0.48))
def lamp(T, at_, power=26.0):
    bring(T, "lamp", ball(0.13, 14, 9), lit, at_); q = T @ Vector(at_); point(q, power * T.to_scale()[0] ** 2, (1.0, 0.66, 0.32), 0.16, "lamp")
def bush(T, at_, kind, r=0.7, n=900, seed=1, flat=0.9, size=0.085):
    V, Q, H = leaves([(0, 0, r * 0.7), (r * 0.5, 0, r * 0.5), (-r * 0.5, 0.1, r * 0.55)], [r * 0.7] * 3, n, size, seed, flat); bring(T, "bush", mesh("bush", V, Q, hue=H), LEAF[kind], at_)
def gable(T, m, at_, w, d_, h, over=0.35, thick=0.16):
    """a roof with two sides, the ridge along x"""
    for g in (-1, 1):
        l_ = math.hypot(d_ / 2 + over, h * (1 + 2 * over / d_)); bring(T, "roof", slab(w + 2 * over, l_, thick, 0.03), m, (at_[0], at_[1] + g * (d_ / 4 + over / 2), at_[2] + h / 2 - h * over / d_), (-g * math.atan2(h, d_ / 2), 0, 0))
def ends(T, m, at_, w, d_, h):
    bring(T, "gable", mesh("g", [(-w / 2, -d_ / 2, 0), (-w / 2, d_ / 2, 0), (-w / 2, 0, h), (w / 2, -d_ / 2, 0), (w / 2, d_ / 2, 0), (w / 2, 0, h)], [(0, 2, 1), (3, 4, 5)], smooth=False), m, at_)


def island(T):
    box(T, white, (0, 0, -1.0), (6.0, 4.6, 4.2), 0.16); box(T, white, (1.1, 0.6, 3.1), (3.2, 3.2, 2.3), 0.16); box(T, white, (-1.5, -0.2, 3.1), (2.8, 4.0, 0.45), 0.10)
    bring(T, "drum", lathe([(1.30, 0), (1.30, 0.35), (1.24, 0.42)], 40), white, (1.1, 0.6, 5.4)); bring(T, "dome", lathe(smooth_profile([(1.25, 0), (1.20, 0.55), (0.85, 1.05), (0.02, 1.28)], 26), 44), blue, (1.1, 0.6, 5.75)); bring(T, "tip", ball(0.10, 10, 8), gilt, (1.1, 0.6, 7.1))
    door(T, (0.2, -2.32, 0)); window(T, (-1.75, -2.32, 1.15), shutters=blue); window(T, (1.95, -2.32, 1.15), shutters=blue); window(T, (1.1, -1.02, 3.85), 0.6, 0.8, shutters=blue)
    for i in range(9): box(T, white, (-3.55, 1.6 - i * 0.42, -0.5), (1.1, 0.46, 0.5 + 3.6 * (1 - i / 9.0)), 0.04)
    bush(T, (-2.7, -2.5, 0.2), "pink", 0.85, 1500, 3); bush(T, (-2.5, -2.45, 1.7), "pink", 0.75, 1200, 4); bush(T, (3.0, -2.3, 0), "pink", 0.55, 700, 5)
    lamp(T, (0.95, -2.6, 2.35))
def yurt(T):
    bring(T, "wall", lathe([(3.0, 0), (3.05, 0.9), (2.96, 1.9), (2.90, 1.98)], 72), felt); r = lathe(smooth_profile([(3.05, 1.90), (2.2, 2.62), (1.1, 3.18), (0.55, 3.30)], 30), 72); bring(T, "roof", r, felt)
    for z, w in ((0.30, 0.26), (1.55, 0.30)): bring(T, "band", tube([(math.cos(a) * 3.05, math.sin(a) * 3.05, z) for a in np.linspace(0, TAU, 90)], w * 0.5, 6, cap=False, round=np.linspace(0, 1, 90)), band, size=(1.0, 1.0, 1.0))
    bring(T, "crown", lathe([(0.62, 3.26), (0.66, 3.42), (0.50, 3.50), (0.48, 3.30)], 30), red)
    for i in range(16): a = i * TAU / 16; bring(T, "rope", tube([(math.cos(a) * 0.6, math.sin(a) * 0.6, 3.36), (math.cos(a) * 1.7, math.sin(a) * 1.7, 2.93), (math.cos(a) * 3.06, math.sin(a) * 3.06, 1.98)], 0.030, 6), red)
    box(T, red, (0, -3.02, 0), (1.5, 0.30, 2.05), 0.05); bring(T, "leaf", slab(1.06, 0.1, 1.66, 0.02), lit, (0, -3.16, 0.10)); box(T, gilt, (0, -3.20, 0.9), (1.10, 0.08, 0.08), 0.0); box(T, gilt, (0, -3.20, 0.10), (0.08, 0.08, 1.66), 0.0)
    lamp(T, (1.05, -3.3, 1.75))
def stilts(T):
    for x in (-2.3, 0, 2.3):
        for y in (-1.7, 1.7): bring(T, "post", tube([(x, y, -1.5), (x, y, 2.2)], 0.13, 10), wood)
    box(T, pale, (0, -0.3, 1.9), (6.2, 5.4, 0.18), 0.03); box(T, wood, (0.3, 0.5, 2.08), (4.4, 3.0, 2.1), 0.04)
    for i in range(15): bring(T, "cane", tube([(-1.9 + i * 0.30, -1.02, 2.1), (-1.9 + i * 0.30, -1.02, 4.15)], 0.075, 8), pale)
    u_ = np.linspace(-1, 1, 25)[:, None] * np.ones(17); v_ = np.ones(25)[:, None] * np.linspace(-1, 1, 17)       # its ridge hangs a little, like a boat
    zz = 4.0 + 2.9 * (1 - np.abs(v_) ** 1.25) + 0.75 * u_ ** 2 * (1 - 0.6 * np.abs(v_)) - 0.25 * np.abs(v_) ** 4; V = np.stack([u_ * (3.5 + 0.55 * (1 - np.abs(v_))), 0.5 + v_ * 2.75, zz], -1)
    me = mesh("roof", V.reshape(-1, 3), grid_quads(25, 17), along=(np.abs(v_) * 2.6).ravel(), round=u_.ravel() * 0.5); o = bring(T, "roof", me, thatch); q = o.modifiers.new("s", "SOLIDIFY"); q.thickness = -0.28
    for i in range(7): box(T, pale, (-2.0, -3.1 - 0.30 * i, 1.75 - 0.30 * i), (1.1, 0.34, 0.09), 0.02)
    for x in (-3.0, -1.2, 0.3, 1.8, 3.0): bring(T, "rail", tube([(x, -2.9, 2.05), (x, -2.9, 2.95)], 0.05, 8), wood)
    bring(T, "rail", tube([(-1.2, -2.9, 2.95), (3.0, -2.9, 2.95)], 0.05, 8), wood); door(T, (-0.6, -1.12, 2.08), 0.9, 1.75, red); window(T, (1.35, -1.12, 2.85), 0.9, 0.7, frame=wood); lamp(T, (0.4, -2.5, 3.65)); lamp(T, (2.7, -2.7, 3.55), 14)
def block(T):
    box(T, coral, (0, 0, -1.5), (6.0, 5.0, 12.9), 0.08); box(T, white, (0, 0, 11.35), (6.3, 5.3, 0.30), 0.04)
    for f in range(4):
        for j, x in enumerate((-1.95, 0.0, 1.95)):
            z = 0.75 + f * 2.75
            if f == 0 and j == 1: continue
            window(T, (x, -2.52, z), 1.0, 1.25)
            if (f + j) % 2 == 1 and f: box(T, white, (x, -2.95, z - 0.42), (1.7, 0.95, 0.12), 0.02); [bring(T, "bar", tube([(x + q, -3.38, z - 0.35), (x + q, -3.38, z + 0.42)], 0.022, 6), dark) for q in np.linspace(-0.8, 0.8, 9)]; box(T, dark, (x, -3.38, z + 0.40), (1.72, 0.05, 0.05), 0.0); bush(T, (x + 0.2, -3.2, z - 0.32), ("round", "pink", "orange")[(f + j) % 3], 0.40, 420, f * 9 + j, 0.8, 0.07)
            for q in (0,): window(T, (3.02, -1.1 + 2.2 * (j % 2), z), 0.9, 1.2, math.pi / 2) if j < 2 else window(T, (-3.02, 0.0, z), 0.9, 1.2, -math.pi / 2)
    door(T, (0, -2.52, 0), 1.3, 2.1, green_); bring(T, "tank", lathe([(0.75, 0), (0.75, 1.1), (0.0, 1.35)], 26), grey, (1.7, 1.1, 11.9)); lamp(T, (0.95, -2.8, 2.3))
    for g in (-2.2, 1.0): bring(T, "pole", tube([(g, -1.6, 11.6), (g, -1.6, 13.4)], 0.04, 6), dark)
    bring(T, "line", tube(spline([(-2.2, -1.6, 13.3), (-0.6, -1.6, 13.05), (1.0, -1.6, 13.3)], 20), 0.012, 5), dark)
    for i in range(6): bring(T, "wash", slab(0.40, 0.03, 0.62 + 0.2 * (i % 2), 0.01), SHIRT[(i * 3) % 8], (-1.85 + i * 0.52, -1.6, 12.35 - 0.1 * (i % 2)), (0.12 * math.sin(i * 2.0), 0, 0))
def huts(T):
    for x, y, r, k in ((-1.7, 0.2, 2.0, 1.0), (2.1, -0.5, 1.6, 0.86), (0.6, 2.6, 1.7, 0.9)):
        H = T @ Matrix.Translation((x, y, 0)); bring(H, "wall", lathe([(r, -1), (r * 1.01, 1.0), (r * 0.98, 2.3 * k)], 46), mud); bring(H, "paint", lathe([(r * 1.02, 0.35), (r * 1.022, 0.62)], 46), cream); bring(H, "paint", lathe([(r * 1.018, 0.80), (r * 1.018, 0.90)], 46), red)
        pr = smooth_profile([(r * 1.52, 1.75 * k), (r * 1.42, 2.05 * k), (r * 0.80, 3.35 * k), (0.10, 4.75 * k)], 40); bring(H, "roof", lathe(pr, 60, along=np.linspace(2.6, 0, 40)[:, None] * np.ones(60), round=np.ones(40)[:, None] * np.linspace(0, 1, 60)), thatch); bring(H, "knot", lathe([(0.16, 4.62 * k), (0.12, 4.95 * k), (0.02, 5.25 * k)], 12), thatch if False else pale)
        if y < 1: a = -math.pi / 2 + (0.15 if x < 0 else -0.15); bring(H, "door", slab(0.95, 0.10, 1.75 * k, 0.03), lit, (math.cos(a) * r, math.sin(a) * r, 0.05), (0, 0, a + math.pi / 2)); box(H, wood, (math.cos(a) * r * 1.01, math.sin(a) * r * 1.01, 1.74 * k), (1.2, 0.22, 0.14), 0.02)
    lamp(T, (0.35, -1.5, 1.6)); [bring(T, "pot", lathe(smooth_profile([(0.12, 0), (0.30, 0.18), (0.26, 0.42), (0.13, 0.52), (0.17, 0.60)], 18), 24), mud, (x, y, 0), size=q) for x, y, q in ((-3.9, -1.2, 1.2), (-3.5, -1.7, 0.8), (3.9, -1.6, 1.0))]
def cottage(T):
    box(T, brick, (0, 0, -1.2), (6.6, 4.6, 4.3), 0.03); ends(T, brick, (0, 0, 3.1), 6.6, 4.6, 2.3); gable(T, tile, (0, 0, 3.1), 6.6, 4.6, 2.3)
    for i in range(11):
        for g in (-1, 1): bring(T, "course", slab(7.32, 0.07, 0.05, 0.0), dark, (0, g * (0.25 + i * 0.235), 3.1 + 2.3 * (1 - (0.25 + i * 0.235) / 2.3) + 0.15), (-g * math.pi / 4, 0, 0))
    box(T, brick, (2.1, 0.6, 3.6), (0.95, 0.80, 3.1), 0.02); box(T, white, (2.1, 0.6, 6.7), (1.10, 0.95, 0.14), 0.02); [bring(T, "pot", lathe([(0.15, 0), (0.12, 0.42)], 14), mud, (2.1 + q, 0.6, 6.8)) for q in (-0.24, 0.24)]
    door(T, (-0.2, -2.32, 0), 1.0, 2.05, green_); window(T, (-2.1, -2.32, 1.0), 1.1, 1.1); window(T, (1.85, -2.32, 1.0), 1.3, 1.1); window(T, (-3.32, 0, 1.0), 0.9, 1.1, -math.pi / 2); box(T, white, (-0.2, -2.75, 2.25), (1.7, 0.95, 0.10), 0.02)
    D_ = T @ Matrix.Translation((-1.3, -1.45, 3.9)); box(D_, white, (0, 0, -0.5), (1.3, 1.3, 1.4), 0.03); window(D_, (0, -0.68, 0.05), 0.75, 0.7); ends(D_ @ Matrix.Rotation(math.pi / 2, 4, "Z"), white, (0, 0, 0.9), 1.3, 1.3, 0.6); gable(D_ @ Matrix.Rotation(math.pi / 2, 4, "Z"), tile, (0, 0, 0.9), 1.3, 1.3, 0.6, 0.16, 0.08)
    for x in (-3.0, -1.2, 0.9, 2.9): bush(T, (x, -2.75, 0), ("round", "pink", "blossom", "round")[int(x + 3) % 4], 0.45, 620, int(x * 7) % 97, 0.8, 0.07)
    lamp(T, (0.55, -2.6, 1.95))
def airship(T):
    n_ = 44; x = np.linspace(-1, 1, n_); r = 1.95 * np.sqrt(np.clip(1 - np.abs(x) ** 2.4, 0.0004, 1)) * (1 - 0.12 * x); E = T @ Matrix.Translation((0, 0.4, 5.3))
    bring(E, "hull", tube(np.stack([x * 5.4, 0 * x, 0 * x], -1), r, 72), stripe)
    for a in (0, math.pi / 2, math.pi, -math.pi / 2): bring(E @ Matrix.Rotation(a, 4, "X"), "fin", mesh("fin", [(3.4, 0, 1.0), (5.3, 0, 0.5), (6.1, 0, 2.1), (5.0, 0, 2.2), (3.4, 0.10, 1.0), (5.3, 0.10, 0.5), (6.1, 0.10, 2.1), (5.0, 0.10, 2.2)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], smooth=False), red)
    box(T, wood, (-0.4, 0.4, 1.25), (4.6, 1.7, 1.55), 0.25); box(T, gilt, (-0.4, 0.4, 2.75), (4.8, 1.8, 0.10), 0.03)
    for i in range(5): bring(T, "port", lathe([(0.30, 0), (0.30, 0.08), (0.24, 0.10)], 22), gilt, (-2.1 + i * 0.85, -0.44, 2.1), (math.pi / 2, 0, 0)); bring(T, "pane", ball(0.24, 16, 9), lit, (-2.1 + i * 0.85, -0.44, 2.1), size=(1, 0.3, 1))
    for q in (-2.2, -0.8, 0.6, 1.6):
        for g in (-1, 1): bring(T, "rope", tube([(q, 0.4 + g * 0.8, 2.8), (q * 1.25, 0.4 + g * 1.65, 4.4)], 0.025, 5), dark)
    bring(T, "hub", ball(0.16, 12, 8), gilt, (2.15, 0.4, 2.0)); [bring(T, "blade", slab(0.06, 0.22, 1.15, 0.02), wood, (2.15, 0.4, 2.0), (a, 0, 0)) for a in (0.5, 0.5 + math.pi)]
    for x_, y_ in ((-4.6, -2.0), (4.9, -1.6), (-4.2, 2.8)): bring(T, "line", tube([(x_ * 0.75, 0.4 + 0.3 * y_, 4.2), (x_, y_, 0)], 0.020, 5), dark); bring(T, "peg", tube([(x_, y_, -0.2), (x_ * 1.02, y_, 0.35)], 0.06, 7), wood)
    for i in range(4): box(T, pale, (-1.7, -0.75 - 0.32 * i, 0.98 - 0.30 * i), (0.9, 0.34, 0.08), 0.02)
    box(T, wood, (-1.7, 0.4, 0.0), (0.3, 0.3, 1.3), 0.02); box(T, wood, (1.2, 0.4, 0.0), (0.3, 0.3, 1.3), 0.02); lamp(T, (-2.9, -0.5, 2.5)); lamp(T, (2.2, -0.6, 2.7), 12)

BUILD = [island, yurt, stilts, cottage, huts, block, airship]
YARD = [(1.2, -4.7), (-0.6, -5.2), (2.2, -5.0), (0.6, -4.9), (0.2, -4.4), (-0.4, -4.6), (0.4, -3.5)]             # where the table goes


# ------------------------------------------------------------------------- bread, and then time
def who(i, r):
    return dict(shirt=SHIRT[(i * 3 + r) % 8], legs=LEGS[(i + r * 2) % 5], skin=SKIN[(i * 5 + r) % 6], hair=HAIR[(i * 2 + r) % 5], shoe=dark, hat=pale)
def somebody(T, pose, i, **kw): person(T, pose, lambda P, nm, me, m, at_=(0, 0, 0), turn=(0, 0, 0), size=1.0: bring(P, nm, me, m, at_, turn, size), who(i, i // 5), hair=("short", "long", "bun", "curls", "plaits")[(i * 7 + i // 3) % 5], **kw)
def turnz(a): return Matrix.Rotation(a, 4, "Z")
def supper(T, i):
    """there is enough for whoever comes by"""
    box(T, cloth, (0, 0, 0.72), (3.5, 1.05, 0.07), 0.02); r = np.random.RandomState(70 + i)
    for g in (-1, 1): bring(T, "drop", slab(3.5, 0.02, 0.34, 0.0), cloth, (0, g * 0.53, 0.42)); box(T, wood, (0, g * 0.98, 0.40), (3.2, 0.34, 0.07), 0.02); [box(T, wood, (q, g * 0.98, 0), (0.09, 0.28, 0.42), 0.01) for q in (-1.4, 1.4)]
    for q in (-1.5, 1.5): box(T, wood, (q, 0, 0), (0.10, 0.8, 0.72), 0.01)
    for q in range(4): bring(T, "loaf", ball(1.0, 16, 9), crust, (-1.35 + q * 0.86 + r.normal(0, 0.06), r.uniform(-0.18, 0.18), 0.86), (0, 0, r.uniform(-0.6, 0.6)), (0.26, 0.135, 0.115))
    bring(T, "bowl", lathe(smooth_profile([(0.08, 0), (0.24, 0.06), (0.30, 0.18)], 12), 26), wine, (0.42, -0.10, 0.79)); [bring(T, "fruit", ball(0.075, 12, 8), fruit, (0.42 + 0.13 * math.cos(q * 1.05), -0.10 + 0.13 * math.sin(q * 1.05), 0.98 + 0.05 * (q % 2))) for q in range(6)]; bring(T, "fruit", ball(0.08, 12, 8), fruit, (0.42, -0.10, 1.08))
    bring(T, "salad", ball(1.0, 16, 9), leafg, (-0.52, 0.14, 0.84), size=(0.24, 0.20, 0.10)); [bring(T, "jug", lathe(smooth_profile([(0.08, 0), (0.12, 0.12), (0.07, 0.26), (0.09, 0.34)], 14), 20), wine, (q, 0.28, 0.79)) for q in (-1.05, 1.15)]
    for q in range(6): bring(T, "plate", lathe([(0.02, 0.01), (0.13, 0.015), (0.16, 0.035)], 22), cream, (-1.25 + (q % 3) * 1.2, (-0.36, 0.36)[q // 3], 0.79))
    for q, (x, g) in enumerate(((-1.15, 1), (0.0, 1), (1.15, 1), (-0.62, -1), (0.75, -1))):
        if q == 4 and i % 2: continue
        P = T @ Matrix.Translation((x, g * 0.98, 0)) @ turnz(0.0 if g > 0 else math.pi)
        hands = (((-0.20, -0.46, 0.86), (0.20, -0.46, 0.86)), ((-0.30, -0.10, 1.35), (0.20, -0.50, 0.90)), ((-0.18, -0.50, 0.92), (0.10, -0.22, 1.12)))[(q + i) % 3]
        somebody(P, sit(hands, 0.45, turn=(-0.4, 0.5, -0.6, 0.35, -0.3)[q], nod=-0.05), i * 5 + q, child=1.0 if (q + i) % 5 == 4 else 0.0)
    somebody(T @ Matrix.Translation((-2.35, -0.1, 0)) @ turnz(1.35), stand(((-0.16, -0.42, 1.10), (0.16, -0.42, 1.10)), nod=0.1), i * 5 + 4, wear="skirt" if i % 2 else "trousers"); bring(T, "tray", slab(0.5, 0.34, 0.04, 0.01), wood, (-1.85, 0.0, 1.10), (0, 0, 1.35)); bring(T, "pie", lathe([(0.15, 0), (0.17, 0.07), (0.02, 0.11)], 20), crust, (-1.85, 0.0, 1.14))
def kite(T, a, b, m, m2, size=1.0, seed=0):
    """from this hand up to there"""
    q = b - a; n_ = 24; bring(Matrix(), "string", tube([tuple(a + q * t - Vector((0, 0, q.length * 0.10 * math.sin(math.pi * t)))) for t in np.linspace(0, 1, n_)], 0.012 * size, 4), cloth)
    W = Matrix.Translation(b) @ turnz(0.3 - seed) @ Matrix.Rotation(-0.7, 4, "X") @ Matrix.Rotation(0.35, 4, "Y") @ Matrix.Scale(size, 4)
    for g, c in ((-1, m), (1, m2)): bring(W, "kite", mesh("k", [(0, 0, -1.0), (g * 0.72, 0.10, 0.25), (0, -0.10, 0.95), (0, -0.14, 0.2)], [(0, 1, 3), (1, 2, 3)], smooth=False), c)
    tl = spline([(0, 0, -1.0), (0.25, 0.1, -1.8), (-0.25, 0.1, -2.6), (0.2, 0.2, -3.4)], 30); bring(W, "tail", tube(tl, 0.02, 5), cloth); [bring(W, "bow", slab(0.30, 0.03, 0.13, 0.02), (m, m2)[k % 2], tuple(tl[4 + k * 5]), (0, 0.4 * (-1) ** k, 0)) for k in range(5)]
def leisure(T, i):
    k = T.to_scale()[0]
    if i == 0:                                                # on the roof somebody has put a record on
        R = T @ Matrix.Translation((-1.5, -0.6, 3.55)); somebody(R @ Matrix.Translation((-0.42, 0, 0)) @ turnz(1.2), stand(((-0.45, -0.25, 1.62), (0.30, -0.45, 1.25)), ((-0.12, 0.10, 0.0), (0.12, -0.16, 0.05)), 0.10), 41); somebody(R @ Matrix.Translation((0.42, 0.05, 0)) @ turnz(-1.2), stand(((-0.30, -0.45, 1.25), (0.45, -0.25, 1.62)), ((-0.12, -0.14, 0.05), (0.12, 0.10, 0)), -0.10), 43, wear="skirt")
    if i == 1: P = T @ Matrix.Translation((3.6, -3.2, 0)) @ turnz(0.4); somebody(P, stand(((-0.16, -0.34, 1.35), (0.18, -0.38, 1.45)), lean=-0.06, nod=-0.35), 46, child=1.0); kite(T, P @ Vector((0, -0.25, 0.92)), T @ Vector((5.6, -2.5, 8.6) if not tall else (2.5, -2.0, 8.6)), SHIRT[0], SHIRT[2], k * 1.15)
    if i == 2: P = T @ Matrix.Translation((2.45, -3.0, 1.72)); somebody(P, sit(((-0.10, -0.40, 0.62), (0.14, -0.42, 0.66)), 0.36, ((-0.12, -0.36, -0.42), (0.12, -0.38, -0.36)), nod=0.2), 48, hat=lathe([(0.27, -0.02), (0.14, 0.09), (0.03, 0.20)], 22)); bring(P, "rod", tube(spline([(0, -0.42, 0.66), (0.35, -1.7, 1.55), (0.6, -2.9, 1.75)], 18), np.linspace(0.024, 0.008, 18), 6), pale); bring(P, "line", tube([(0.6, -2.9, 1.75), (0.62, -2.95, -1.6)], 0.007, 4), cloth)
    if i == 5:
        R = T @ Matrix.Translation((1.35, -1.75, 11.65)); bring(R, "seat", slab(0.6, 0.95, 0.05, 0.02), SHIRT[1], (0, 0, 0.32), (0.12, 0, 0)); bring(R, "back", slab(0.6, 0.05, 0.85, 0.02), SHIRT[1], (0, 0.45, 0.32), (-0.65, 0, 0)); somebody(R @ Matrix.Translation((0, 0.12, -0.08)), sit(((-0.20, -0.34, 0.72), (0.20, -0.34, 0.72)), 0.42, ((-0.10, -0.95, 0.30), (0.10, -0.95, 0.34)), back=0.16), 52); bring(R, "book", slab(0.34, 0.03, 0.24, 0.01), cream, (0, -0.40, 0.66), (0.5, 0, 0))
        bring(R, "shade", lathe([(1.25, 0), (0.7, 0.26), (0.02, 0.42)], 8), SHIRT[2], (0.2, 0.5, 1.95)); bring(R, "pole", tube([(0.2, 0.5, 0), (0.2, 0.5, 2.3)], 0.035, 6), pale)
    if i == 4:
        for q, (x, y, a) in enumerate(((3.4, -3.8, 1.0), (5.0, -2.9, -2.2), (-4.6, -3.2, 0.9))): somebody(T @ Matrix.Translation((x, y, 0)) @ turnz(a), walk(0.30, ((-0.42, -0.10, 1.15), (0.40, 0.05, 1.05)), 0.05), 55 + q, child=1.0)
        bring(T, "ball", ball(0.20, 18, 12), cream, (4.1, -4.1, 0.65))
    if i == 3:
        a, b = T @ Vector((3.9, -3.6, 0)), T @ Vector((6.1, -2.3, 0)); [plant("orange", q.x, q.y, 1.0 * k, q.z) for q in (a, b)]; n_ = 26; t_ = np.linspace(0, 1, n_); A, B = np.array(a), np.array(b); up = np.array([0, 0, 1.0]); L_ = A[None] + (B - A)[None] * t_[:, None] + up * (1.45 - 0.75 * np.sin(math.pi * t_) ** 0.8)[:, None] * k; sd = np.cross(B - A, up); sd /= np.linalg.norm(sd); w = (0.40 * np.sin(math.pi * np.clip(t_, 0.02, 0.98)) ** 0.5)[:, None] * k
        V = np.stack([L_ + sd * w * g + up * 0.16 * k * abs(g) ** 2 for g in np.linspace(-1, 1, 7)], 1); bring(Matrix(), "hammock", mesh("h", V.reshape(-1, 3), grid_quads(n_, 7)), SHIRT[6])
        c = L_[n_ // 2]; M = Matrix.Translation(tuple(c + up * 0.02)) @ turnz(math.atan2(*(B - A)[[1, 0]])) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Scale(k, 4) @ Matrix.Rotation(-math.pi / 2 + 0.22, 4, "X") @ Matrix.Translation((0, -0.10, -0.80)); somebody(M, stand(((-0.30, 0.02, 1.62), (0.10, -0.22, 1.20)), ((-0.07, 0, 0.05), (0.12, -0.05, 0.05))), 58, hat=lathe([(0.25, 0.0), (0.12, 0.05), (0.10, 0.13), (0.01, 0.15)], 20))
    if i == 6:
        W = T @ Matrix.Translation((3.3, -1.7, 0)); [bring(W, "leg", tube([(0, 0, 1.15), (0.42 * math.cos(q), 0.42 * math.sin(q), 0)], 0.028, 6), wood) for q in (0.3, 2.4, 4.5)]; bring(W, "scope", tube([(0.28, 0.5, 0.92), (0, 0, 1.18), (-0.34, -0.62, 1.52)], [0.055, 0.075, 0.095], 14), gilt); somebody(W @ Matrix.Translation((0.36, 0.72, 0)) @ turnz(-0.5), stand(((-0.10, -0.34, 1.30), (0.14, -0.30, 1.34)), nod=-0.25), 61, child=1.0); somebody(W @ Matrix.Translation((1.05, 0.55, 0)) @ turnz(-0.7), stand(((-0.24, -0.02, 0.80), (0.38, -0.35, 1.62)), nod=-0.3), 62)


for i, (x, y, z, k, yaw, _) in enumerate(HOME):
    D = np.random.RandomState(500 + i); T = Matrix.Translation((x, y, z)) @ turnz(yaw * 0.9) @ Matrix.Scale(k, 4); NOW[0] = 0.0; BUILD[i](T)
    if i == 2: [plant("palm", x + a * k, y + b * k, k * 1.05, z) for a, b in ((-5.4, 1.5), (5.2, 2.6))]
    if i in (0, 3, 6): [plant(q, x + a * k, y + b * k, k, z) for q, a, b in (("cypress", -4.9, 2.6), ("olive", 5.0, 3.0))]
    if FULL:
        NOW[0] = (i * 2 + 1) / 16.0; supper(T @ Matrix.Translation((*YARD[i], 0)) @ turnz(-yaw * 0.75), i)
        NOW[0] = (i * 2 + 2) / 16.0; leisure(T, i)
    NOW[0] = 0.0


# ------------------------------------------------------------------------- the end of the valley
def ridge(y, high, seed, color, wide, rough, sharp=1.0, dip=0.0, mist=0.9):
    n_, m = 900, 40; x = np.linspace(-wide, wide, n_); q = np.linspace(0, 1, m); a = fbm(x * rough, seed, 0.3, 6, 0.5)
    crest = high * (0.62 + 0.30 * a) * (1 - dip * np.exp(-(x / (y * 0.16)) ** 2))
    X_ = x[:, None] * np.ones(m); Y_ = y - 0.9 * high * (1 - q)[None] * np.ones(n_)[:, None]; Z_ = np.maximum(crest, 0)[:, None] * q[None] ** 1.15 + 0.07 * high * fbm(X_ * rough * 6, q[None] * 3.0, seed, 5, 0.6) * np.sin(math.pi * np.clip(q, 0, 1))[None]
    mt = Mat("ridge%d" % seed, rough=1.0, spec=0.0); o = mt.where(); mt.set(color=mt.ramp(mt.noise(o, scale=0.03, detail=7, rough=0.6), [(0.35, tuple(c * 0.55 for c in color)), (0.65, color)]), normal=mt.bump(mt.noise(o, scale=0.06, detail=8, rough=0.65), 1.0, 9.0)); mt.write("mist", mist); mt.write("who", 0.0)
    bring(Matrix(), "ridge", mesh("ridge", np.stack([X_, Y_, Z_], -1).reshape(-1, 3), grid_quads(n_, m)), mt)
ridge(520, 105.0, 3, (0.13, 0.24, 0.07), 700, 0.0060, 1.0, 0.45, 0.80); ridge(700, 185.0, 8, (0.15, 0.20, 0.14), 950, 0.0052, 1.2, 0.25, 0.88); ridge(940, 270.0, 15, (0.30, 0.32, 0.34), 1250, 0.0048, 1.5, 0.10, 0.93)

# --------------------------------------------------------------------------------- the light
w = s.world; w.use_nodes = True; t = w.node_tree; bg = t.nodes["Background"]; co = t.nodes.new("ShaderNodeTexCoord"); sep = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(co.outputs["Generated"], sep.inputs[0])
rp = t.nodes.new("ShaderNodeValToRGB"); t.links.new(sep.outputs["Z"], rp.inputs[0]); STOPS = [(0.0, (0.78, 0.82, 0.86)), (0.25, (0.66, 0.76, 0.92)), (1.0, (0.42, 0.60, 0.95))]
while len(rp.color_ramp.elements) < 3: rp.color_ramp.elements.new(0.5)
for e, (p, c) in zip(rp.color_ramp.elements, STOPS): e.position, e.color = p, (*c, 1)
t.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 0.9; w.lightgroup = "amb"
l = bpy.data.lights.new("sun", "SUN"); l.energy, l.angle, l.color = 4.2, 0.02, (1.0, 0.93, 0.80); o = bpy.data.objects.new("sun", l); bpy.context.scene.collection.objects.link(o)
o.rotation_euler = Vector((0.30, 0.52, -0.80)).to_track_quat("-Z", "Y").to_euler(); o.lightgroup = "sun"
camera((0, 0, EYE), (0, 10, EYE), FOV, shift=(0, HZ - 0.5)); s.camera.data.clip_end = 4000
json.dump(dict(K=K, ASP=ASP, EYE=EYE, HZ=HZ, home=[[*h[:3], h[3]] for h in HOME]), open(OUT.replace(".exr", ".json"), "w"))
shoot(OUT, SIZE, N, groups=("amb", "sun", "lamp"), numbers=("mist", "who"), bounces=5, clear=True)
