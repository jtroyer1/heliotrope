"""STORM. The open sea, and something has moved in front of the sun. One lighthouse, one small boat.

    sea.py wide|tall|widesky|tallsky out.exr [width samples]        (sky: only the clouds, half as large)
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *

SKY = sys.argv[1].endswith("sky")
sys.argv[1] = sys.argv[1].replace("sky", "")
tall, OUT, SIZE, N = slate()
s = fresh(71)
D = np.random.RandomState(5)
FOV, EYE = (44.0, 6.4) if not tall else (54.0, 6.4)
HZ = 0.57 if not tall else 0.60                        # how far down the horizon is
K = 2 * math.tan(math.radians(FOV / 2)); ASP = SIZE[0] / SIZE[1]
SUN = (0.5, 0.33, 0.37) if not tall else (0.5, 0.40, 0.285)          # where, and how large (in heights)


def at(u, v, d): return Vector(((u - 0.5) * K * ASP * d, d, EYE + (HZ - v) * K * d))


def bring(T, name, me, mat, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="key"):
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group)
    z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    return o


# ------------------------------------------------------------------------- what light there is
w = s.world; w.use_nodes = True; t = w.node_tree; bg = t.nodes["Background"]
co = t.nodes.new("ShaderNodeTexCoord"); sep = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(co.outputs["Generated"], sep.inputs[0])
rp = t.nodes.new("ShaderNodeValToRGB"); t.links.new(sep.outputs["Z"], rp.inputs[0])
STOPS = [(0.0, 0.42), (0.06, 0.34), (0.20, 0.14), (0.55, 0.055), (1.0, 0.04)]
while len(rp.color_ramp.elements) < len(STOPS): rp.color_ramp.elements.new(0.5)
for e, (p, c) in zip(rp.color_ramp.elements, STOPS): e.position, e.color = p, (c, c, c, 1)
t.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 0.55
w.lightgroup = "key"
FAR = 900.0
ring = Mat("ring", color=(0, 0, 0), glow=(1, 1, 1), power=26.0 if not SKY else 60.0)
R = SUN[2] * K * FAR; c = at(SUN[0], SUN[1], FAR)
th = np.linspace(0, TAU, 160, endpoint=False)
v = np.concatenate([np.stack([c.x + r * np.cos(th), np.full(160, FAR), c.z + r * np.sin(th)], -1) for r in (R * 1.0, R * 1.055)])
o = put("ring", mesh("ring", v, grid_quads(2, 160, wrap=True)), ring, group="rim"); o.visible_camera = False
camera((0, 0, EYE), (0, 10, EYE), FOV, shift=(0, HZ - 0.5))

if SKY:
    # ------------------------------------------------------------------ the roof comes down
    tiers = [vapour("tier%d" % i, (0.90, 0.92, 0.95), a, (1, 1, 1), 0.0, eaten=1.35, forward=0.45) for i, a in enumerate((9.0, 7.0, 5.0))]
    HEAPS = [puffs(3, 74, 1.35), puffs(11, 60, 1.0), puffs(23, 90, 1.9, tall_=0.55), puffs(37, 46, 0.8), puffs(41, 84, 1.6, tall_=0.60)]
    C = [[cloud(h, m, 0.16, 120 if i < 1 else 90) for h in HEAPS] for i, m in enumerate(tiers)]
    def lay(u, v, d, k, tier, i, flat=0.62, over=False):
        drift(C[tier][i], Matrix.Translation(at(u, v, d)) @ Matrix.Rotation(D.uniform(-0.5, 0.5), 4, "Z") @ Matrix.Diagonal((k, k, k * flat * (-1 if over else 1), 1)))
    if not tall:
        roof = [(-0.02, 0.05, 90, 26), (0.13, -0.01, 105, 27), (0.27, 0.02, 130, 27), (0.42, -0.06, 120, 26), (0.58, -0.05, 125, 27), (0.73, 0.01, 135, 28), (0.88, -0.01, 105, 27), (1.03, 0.06, 90, 26), (0.05, 0.17, 150, 30), (0.95, 0.18, 155, 30), (0.22, 0.13, 190, 26), (0.79, 0.12, 195, 27)]
        bands = [(-0.04, 0.36, 210, 50, 0, 0.62), (0.13, 0.40, 250, 44, 4, 0.60), (0.04, 0.47, 290, 52, 0, 0.70), (0.26, 0.455, 330, 44, 1, 0.75), (0.365, 0.35, 340, 24, 4, 0.34), (0.90, 0.345, 230, 46, 4, 0.55), (1.03, 0.42, 250, 50, 0, 0.66), (0.93, 0.48, 310, 50, 1, 0.80), (0.68, 0.475, 340, 38, 4, 0.60), (0.61, 0.26, 340, 22, 2, 0.32)]
        low = [(u, 0.548 + 0.014 * (i % 3), 370 + 40 * (i % 3), (38, 58, 30, 66, 44, 34, 62, 40, 54)[i]) for i, u in enumerate(np.linspace(0.0, 1.0, 9))]
        L = [(0.10, 0.12, 118), (0.20, 0.27, 235), (0.03, 0.40, 290), (0.24, 0.50, 350)]
    else:
        roof = [(-0.05, 0.05, 90, 20), (0.18, -0.02, 105, 22), (0.42, 0.01, 130, 24), (0.62, 0.00, 125, 24), (0.85, -0.01, 105, 22), (1.05, 0.06, 90, 20), (0.05, 0.14, 150, 22), (0.96, 0.15, 155, 22)]
        bands = [(0.00, 0.33, 210, 38, 0, 0.62), (0.13, 0.43, 250, 34, 4, 0.60), (0.02, 0.50, 290, 40, 1, 0.75), (0.94, 0.36, 230, 36, 4, 0.55), (1.0, 0.47, 270, 40, 0, 0.70), (0.30, 0.25, 330, 20, 2, 0.34), (0.74, 0.23, 330, 18, 4, 0.32)]
        low = [(u, 0.578 + 0.014 * (i % 3), 370 + 40 * (i % 3), (34, 50, 28, 40, 52, 30, 46)[i]) for i, u in enumerate(np.linspace(0.0, 1.0, 7))]
        L = [(0.14, 0.08, 118), (0.06, 0.26, 200), (0.10, 0.44, 290), (0.22, 0.54, 350)]
    for i, (u, v, d, k) in enumerate(roof): lay(u, v, d, k, 0 if d < 115 else 1, (0, 4, 1, 2, 3)[i % 5], 0.70, True)
    for u, v, d, k, i, f in bands: lay(u, v, d, k, 1, i, f)
    for i, (u, v, d, k) in enumerate(low): lay(u, v, d, k, 2, (2, 0, 4)[i % 3], 0.50)
    for g, side in (("zapl", 0), ("zapr", 1)):
        for u, v, d in L: point(at(1 - u if side else u, v, d), 210 * d * d, (1, 1, 1), 0.06 * d, g)
    c_ = s.cycles; c_.volume_bounces = 4; c_.volume_step_rate = 2.5
    shoot(OUT, (SIZE[0] // 4 * 2, SIZE[1] // 4 * 2), N, groups=("key", "rim", "zapl", "zapr"), bounces=5, clear=True)
    sys.exit()

for g, x in (("zapl", -1), ("zapr", 1)):
    # the flash is a whole piece of sky
    p = Mat("flash" + g, color=(0, 0, 0), glow=(1, 1, 1), power=5.0)
    o = put("flash", ball(1.0, 24, 12), p, tuple(at(0.5 + 0.40 * x, 0.12, 420)), size=(120, 50, 70), group=g); o.visible_camera = False
    area((x * 90, 40, 150), (0, 60, 0), 90, 5.0e5, (1, 1, 1), g)


def solid(name, **kw): return Mat(name, **kw).write("wave", 0.0)


# ------------------------------------------------------------------------------- the sea
TILE = 130.0
me = bpy.data.meshes.new("o"); o = put("o", me); m = o.modifiers.new("o", "OCEAN")
m.geometry_mode = "GENERATE"; m.resolution = m.viewport_resolution = 26; m.spatial_size = int(TILE); m.repeat_x = m.repeat_y = 1
q = [float(x) for x in os.environ.get("SEA", "5.0 14 2 2.0").split()]
m.wave_scale = q[0]; m.wave_scale_min = 0.02; m.choppiness = 1.45; m.wind_velocity = q[1]; m.wave_alignment = 0.9; m.wave_direction = math.radians(118); m.damping = 0.35
m.use_foam = True; m.foam_layer_name = "foam"; m.foam_coverage = 0.10; m.random_seed = int(q[2]); m.time = q[3]
WAVE = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
k = len(WAVE.vertices); co = np.empty(k * 3, np.float32); WAVE.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
print("wave: %d points, %.1f .. %.1f high, tile %.1f .. %.1f, foam %s" % (k, co[:, 2].min(), co[:, 2].max(), co[:, 0].min(), co[:, 0].max(), [a.name for a in WAVE.attributes]))
WAVE.polygons.foreach_set("use_smooth", np.ones(len(WAVE.polygons), dtype=bool))

water = Mat("water", color=(0.004, 0.012, 0.018), rough=0.10, ior=1.33, spec=0.5)
p = water.where(); water.node("SeparateXYZ", Vector=p); z = water.last.outputs[2]
up = water.step(-0.6, 4.6, z)
n1 = water.noise(water.stretch(p, (0.9, 2.2, 1.0)), scale=1.1, detail=6, rough=0.62)
n2 = water.noise(water.stretch(p, (0.55, 3.4, 1.0)), scale=0.55, detail=7, rough=0.66)
fo = water.attr("foam")
white = water.step(0.42, 0.95, water.math("ADD", water.math("MULTIPLY", fo, 1.5), water.math("ADD", water.math("MULTIPLY", water.math("SUBTRACT", n2, 0.5), 1.35), water.math("MULTIPLY", up, 0.26))))
lace = water.step(0.50, 0.62, water.noise(water.stretch(p, (1.0, 1.6, 1.0)), scale=2.6, detail=5, rough=0.7))
white = water.math("MULTIPLY", white, water.math("ADD", 0.35, water.math("MULTIPLY", 0.65, lace)))
water.set(color=water.mix(white, water.mix(up, (0.0035, 0.009, 0.015), (0.020, 0.070, 0.080)), (0.62, 0.66, 0.70)), rough=water.math("ADD", 0.08, water.math("MULTIPLY", white, 0.80)))
h = water.math("ADD", water.math("MULTIPLY", n1, 0.42), water.math("MULTIPLY", white, 0.10))
water.set(normal=water.bump(h, 0.60, 0.55))
# where it is thin, the light comes through
water.set(glow=(0.45, 0.95, 1.0), power=water.math("MULTIPLY", water.math("POWER", up, 3.0), 0.030))
water.write("wave", 1.0)
WAVE.materials.append(water.m)
OFF = (18.0, 12.0) if not tall else (0.0, 30.0)
for i in range(-7, 8):
    for j in range(0, 11):
        x, y = OFF[0] + i * TILE, OFF[1] + (j + 0.5) * TILE - 40.0
        if abs(x) - TILE > 0.62 * ASP * (y + TILE): continue
        put("sea", WAVE, None, (x, y, 0.0), group="key")


def surface(x, y, r=1.3):
    """how high the water stands there, and which way it leans"""
    lo = co[:, :2].min(0); size = TILE
    q = np.array([(x - OFF[0] - lo[0]) % size + lo[0], (y - OFF[1] + 40.0 - 0.5 * TILE - lo[1]) % size + lo[1]])
    d = np.hypot(co[:, 0] - q[0], co[:, 1] - q[1]); a = d < r
    if a.sum() < 6: return -9.0, Vector((0, 0, 1))
    A = np.c_[co[a, 0] - q[0], co[a, 1] - q[1], np.ones(a.sum())]; f = np.linalg.lstsq(A, co[a, 2], rcond=None)[0]
    return float(f[2]), Vector((-f[0], -f[1], 1.0)).normalized()


def drops(P, r, name, mat, group="key"):
    """a lot of very small balls"""
    g = (1 + 5 ** 0.5) / 2; I = np.array([(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]) / math.hypot(1, g)
    F = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    n = len(P); v = (np.asarray(P)[:, None, :] + np.asarray(r)[:, None, None] * I[None]).reshape(-1, 3)
    return put(name, mesh(name, v, (F[None] + 12 * np.arange(n)[:, None, None]).reshape(-1, 3)), mat, group=group)


# ------------------------------------------------------------------ a rock, and who lives on it
LU, LV, LD = (0.768, 0.575, 128.0) if not tall else (0.905, 0.605, 150.0)
base = at(LU, HZ, LD); base.z = 0.0
r_ = np.random.RandomState(3); parts = []
for i in range(58):
    a = r_.uniform(0, TAU); q = r_.uniform(0, 1) ** 0.6; rr = 17.0 * q
    hh = 9.5 * (1 - q ** 1.7) + r_.uniform(-0.8, 1.6); sx, sy = r_.uniform(2.6, 6.2, 2) * (1.1 - 0.4 * q)
    parts.append((slab(sx * 1.5, sy * 1.5, hh + 5, 0.5, 2), Matrix.Translation((rr * math.cos(a), rr * 0.75 * math.sin(a), -5)) @ Matrix.Rotation(r_.uniform(0, 3), 4, "Z") @ Matrix.Rotation(r_.uniform(-0.22, 0.22), 4, "X") @ Matrix.Rotation(r_.uniform(-0.22, 0.22), 4, "Y")))
rock = join(parts); o = put("r", rock); m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = 0.24
rock = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
k = len(rock.vertices); c_ = np.empty(k * 3, np.float32); rock.vertices.foreach_get("co", c_); c_ = c_.reshape(-1, 3)
nn = np.empty(k * 3, np.float32); rock.vertices.foreach_get("normal", nn); nn = nn.reshape(-1, 3)
c_ += nn * (0.55 * (1 - 2 * np.abs(fbm(c_[:, 0] * 0.30, c_[:, 1] * 0.30, c_[:, 2] * 0.75, 5, 0.55)))[:, None])
rock.vertices.foreach_set("co", c_.ravel().astype(np.float32)); rock.update(); rock.polygons.foreach_set("use_smooth", np.ones(len(rock.polygons), dtype=bool))
stone = solid("stone", color=(0.050, 0.052, 0.056), rough=0.42, coat=0.6, coat_rough=0.15)
stone.set(normal=stone.bump(stone.noise(stone.stretch(stone.where(), (1, 1, 2.2)), scale=1.6, detail=8, rough=0.65), 0.8, 0.35))
T = Matrix.Translation(base); bring(T, "rock", rock, stone)
chalk = solid("chalk", color=(0.68, 0.68, 0.66), rough=0.6); tar = solid("tar", color=(0.085, 0.080, 0.080), rough=0.45, coat=0.4)
band = solid("band", color=(0.22, 0.045, 0.040), rough=0.55); lit = solid("lit", color=(0, 0, 0), glow=(1, 1, 1), power=16.0); lens = solid("lens", color=(0, 0, 0), glow=(1, 1, 1), power=60.0)
TH, Z0 = 25.0, 8.4; T = Matrix.Translation(base + Vector((1.5, 0, Z0)))
def girth(z): return 3.35 - 1.25 * (z / TH) ** 0.75 + 0.9 * math.exp(-z / 1.6)
for i in range(7):
    a, b = TH * i / 7, TH * (i + 1) / 7
    bring(T, "drum", lathe([(girth(z), z) for z in np.linspace(a, b, 10)], 56), chalk if i % 2 == 0 else band)
bring(T, "gallery", lathe([(2.1, TH - 0.9), (3.05, TH - 0.1), (3.15, TH + 0.25), (0.01, TH + 0.26)], 56), tar)
for z, rr in ((TH + 0.75, 0.035), (TH + 1.25, 0.050)):
    a = np.linspace(0, TAU, 60); bring(T, "rail", tube(np.stack([3.05 * np.cos(a), 3.05 * np.sin(a), np.full(60, z)], -1), rr, 6), tar)
for a in np.linspace(0, TAU, 26, endpoint=False): bring(T, "post", tube([(3.05 * math.cos(a), 3.05 * math.sin(a), TH + 0.2), (3.05 * math.cos(a), 3.05 * math.sin(a), TH + 1.25)], 0.030, 5), tar)
bring(T, "sill", lathe([(1.75, TH + 0.2), (1.75, TH + 1.05), (1.55, TH + 1.1)], 40), chalk)
for a in np.linspace(0, TAU, 12, endpoint=False): bring(T, "bar", tube([(1.62 * math.cos(a), 1.62 * math.sin(a), TH + 1.0), (1.62 * math.cos(a), 1.62 * math.sin(a), TH + 3.9)], 0.055, 5), tar)
bring(T, "cap", lathe([(2.05, TH + 3.8), (1.98, TH + 4.05), (1.35, TH + 4.9), (0.35, TH + 5.5), (0.30, TH + 5.9), (0.45, TH + 6.15), (0.28, TH + 6.45), (0.05, TH + 6.6), (0.03, TH + 8.6), (0.001, TH + 8.6)], 40), tar)
bring(T, "lens", ball(1.0, 24, 14), lens, (0, 0, TH + 2.5), size=(0.62, 0.62, 1.10), group="lamp")
LAMP = T @ Vector((0, 0, TH + 2.5)); point(tuple(LAMP), 26000, (1, 1, 1), 0.7, "lamp")
for i, (a, z) in enumerate(((-1.95, 5.0), (-1.25, 11.0), (-1.75, 17.5))):
    rr = girth(z); bring(T, "pane", slab(0.62, 0.10, 1.15, 0.03), lit, ((rr - 0.02) * math.cos(a), (rr - 0.02) * math.sin(a), z), (0, 0, a + math.pi / 2), group="lamp")
bring(T, "door", slab(1.25, 0.16, 2.4, 0.05), tar, (girth(1.0) * math.cos(-1.4), girth(1.0) * math.sin(-1.4), 0.4), (0, 0, -1.4 + math.pi / 2))
H = Matrix.Translation(base + Vector((-7.6, -1.5, 7.2))) @ Matrix.Rotation(0.18, 4, "Z")
bring(H, "house", slab(7.0, 5.0, 3.3, 0.06), chalk)
bring(H, "roof", mesh("roof", [(-3.9, -3.0, 3.1), (3.9, -3.0, 3.1), (3.9, 0, 5.7), (-3.9, 0, 5.7), (-3.9, 3.0, 3.1), (3.9, 3.0, 3.1)], [(0, 1, 2, 3), (3, 2, 5, 4)], smooth=False), tar)
for x in (-3.5, 3.5): bring(H, "gable", mesh("gable", [(x, -2.5, 3.2), (x, 2.5, 3.2), (x, 0, 5.5)], [(0, 1, 2)], smooth=False), chalk)
bring(H, "chimney", slab(0.8, 0.8, 2.2, 0.05), band, (2.3, 0.4, 4.6))
for x in (-2.0, 0.1): bring(H, "pane", slab(0.95, 0.08, 1.2, 0.03), lit, (x, -2.52, 1.15), group="lamp"); point(tuple(H @ Vector((x, -3.4, 1.7))), 240, (1, 1, 1), 0.3, "lamp")
for i in range(12): bring(Matrix.Translation(base + Vector((-3.4 + 0.42 * i, -3.6 - 0.16 * i, 7.9 - 0.42 * i))), "step", slab(1.5, 1.0, 0.35, 0.05), stone)

# where it hits the rock the sea goes straight up
mist = solid("mist", color=(0.80, 0.82, 0.84), rough=0.9, sss=0.5, sss_radius=(1, 1, 1), sss_scale=0.3)
P, Rr = [], []
for x, y, up_, wide_, n in ((-17.0, -6.0, 18.0, 5.5, 60000), (-10.5, -12.0, 8.0, 5.0, 26000), (13.5, -9.0, 11.0, 5.5, 34000), (2.0, -14.0, 5.0, 7.0, 20000)):
    q = r_.uniform(0, 1, n); a = r_.normal(0, 0.30, n) - 0.16; sp = np.sqrt(2 * 9.8 * up_) * r_.uniform(0.35, 1.0, n) ** 0.6; tt = r_.uniform(0.12, 1.25, n) * sp / 9.8
    px = x + r_.normal(0, wide_ * 0.35, n) + np.sin(a) * sp * tt; pz = np.cos(a) * sp * tt - 4.9 * tt ** 2; py = y + r_.normal(0, 1.4, n)
    # it goes up in ropes
    f = fbm(px * 0.30, pz * 0.24 - np.abs(px - x) * 0.10, x, 5, 0.62) + r_.uniform(-0.18, 0.18, n); ok = (pz > -0.5) & (f > -0.42 + 0.038 * pz)
    P.append(np.stack([px, py, pz], -1)[ok]); Rr.append((0.018 + 0.125 * r_.uniform(0, 1, n) ** 2.2 * (1.2 - 0.7 * np.clip(pz / up_, 0, 1)))[ok])
P = np.concatenate(P) + np.array(base); drops(P, np.concatenate(Rr), "spray", mist)
n = 60000; a = r_.uniform(0, TAU, n); q = r_.normal(1.0, 0.09, n) + 0.10 * fbm(np.cos(a) * 3, np.sin(a) * 3, 2.0, 3)
drops(np.stack([base.x + 20.0 * q * np.cos(a), base.y + 15.0 * q * np.sin(a), 0.2 + np.abs(r_.normal(0, 1.0, n)) * (1 + fbm(np.cos(a) * 5, np.sin(a) * 5, 7.0, 3))], -1), 0.03 + 0.17 * r_.uniform(0, 1, n) ** 2, "surf", mist)

# ------------------------------------------------------------------- somebody is out there in it
best = None
for u in (np.linspace(0.105, 0.155, 11) if not tall else np.linspace(0.075, 0.105, 7)):
    for d in np.linspace(17, 30, 40) if not tall else np.linspace(44, 78, 50):
        x = float(at(u, HZ, d).x); z, n = surface(x, d)
        v = HZ + (EYE - z) / (K * d)
        # high up on the shoulder of a wave that leans towards us, and not in front of the words
        if not (0.865 < v < 0.925 if not tall else 0.655 < v < 0.72): continue
        score = z - 0.6 * n.y + 0.4 * abs(n.x)
        if best is None or score > best[0]: best = (score, x, d, z, n, u, v)
print("boat:", [round(float(q), 2) if not isinstance(q, Vector) else tuple(round(a, 2) for a in q) for q in best])
_, bx, by, bz, bn, _, _ = best
yaw = 0.45; f = Vector((math.cos(yaw), math.sin(yaw), 0)); f = (f - bn * f.dot(bn)).normalized(); side = bn.cross(f)
B = Matrix.Translation((bx, by, bz - 0.16)) @ Matrix((( f.x, side.x, bn.x, 0), (f.y, side.y, bn.y, 0), (f.z, side.z, bn.z, 0), (0, 0, 0, 1))) @ Matrix.Rotation(-0.16, 4, "Y") @ Matrix.Rotation(0.12, 4, "X")
def afloat(name, **kw): return Mat(name, **kw).write("wave", 1.0)
paint = afloat("paint", color=(0.62, 0.60, 0.55), rough=0.45, coat=0.5); wood = afloat("wood", color=(0.20, 0.105, 0.045), rough=0.5, coat=0.4)
L_, nu, nv = 4.7, 60, 34                                 # five planks a side, each over the edge of the one below
U = np.linspace(0, 1, nu); V = []
for u in U:
    beam = 0.86 * (math.sin(math.pi * (0.10 + 0.80 * u) ** 1.0)) ** 0.62 * (1 - 0.10 * u); sheer = 0.62 + 0.34 * (2 * u - 1) ** 2 * (1.25 if u > 0.5 else 0.7); keel = 0.10 * (2 * u - 1) ** 4 * 2.2
    for a in np.linspace(-1, 1, nv):
        q = abs(a); st = (q * 5) % 1.0
        V.append(((u - 0.5) * L_ * (1 + 0.05 * q * (2 * u - 1)), math.copysign(1, a) * beam * (q ** 0.62) * (1 + 0.020 * (1 - st)), keel + (sheer - keel) * q ** 1.75))
hull = mesh("hull", V, grid_quads(nu, nv)); o = bring(B, "hull", hull, paint); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = 0.045
V = np.array(V).reshape(nu, nv, 3)
for g in (0, -1): bring(B, "gunwale", tube(V[:, g], 0.042, 8), wood)
bring(B, "stem", tube([V[-1, nv // 2], (V[-1, nv // 2] + V[-1, 0]) / 2, V[-1, 0] * [1, 0, 1] + [0.04, 0, 0.10]], 0.05, 8), wood)
for x, ww in ((-1.35, 1.05), (0.15, 1.45), (1.35, 0.98)): bring(B, "bench", slab(0.30, ww, 0.05, 0.012), wood, (x, 0, 0.40))
def oar(at_, turn): 
    bring(B, "oar", tube([(-1.35, 0, 0), (1.5, 0, 0)], 0.030, 8), wood, at_, turn); bring(B, "blade", ball(1.0, 16, 8), wood, tuple(Vector(at_) + (Matrix.Rotation(turn[2], 3, "Z") @ Matrix.Rotation(turn[1], 3, "Y")) @ Vector((1.75, 0, 0))), turn, (0.36, 0.085, 0.022))
oar((-0.15, -0.95, 0.80), (0, 0.32, -1.25)); oar((-0.2, 0.80, 0.72), (0, 0.10, 0.75))
oil = afloat("oil", color=(0.78, 0.42, 0.035), rough=0.32, coat=0.7, sss=0.1, sss_radius=(1, 0.5, 0.1), sss_scale=0.05)
M = dict(skin=afloat("skin", color=SKINS[2], rough=0.5, sss=0.3, sss_radius=(1, 0.3, 0.15), sss_scale=0.02), shirt=oil, legs=oil, hair=afloat("hair", color=(0.05, 0.03, 0.02), rough=0.6), shoe=afloat("boot", color=(0.02, 0.02, 0.022), rough=0.35, coat=0.5))
southwester = lathe([(0.001, 0.150), (0.060, 0.145), (0.102, 0.110), (0.118, 0.050), (0.120, 0.035), (0.215, -0.010), (0.222, -0.022), (0.118, 0.018)], 40)
k = len(southwester.vertices); q = np.empty(k * 3, np.float32); southwester.vertices.foreach_get("co", q); q = q.reshape(-1, 3); br = np.clip((np.hypot(q[:, 0], q[:, 1]) - 0.125) / 0.09, 0, 1)
q[:, 1] += br * np.clip(q[:, 1], 0, 1) * 0.75; q[:, 2] -= br * np.clip(q[:, 1], 0, 1) * 0.55; q[:, 1] += 0.012; q[:, 2] += 0.030; southwester.vertices.foreach_set("co", q.ravel()); southwester.update()
pose = sit(hands=((-0.30, -0.42, 1.42), (0.34, -0.20, 0.52)), high=0.42, feet=((-0.13, -0.46, 0.05), (0.13, -0.50, 0.05)), lean=-0.05, turn=-0.10, nod=-0.16)
PT = B @ Matrix.Translation((0.05, 0.0, 0.02)) @ Matrix.Rotation(math.pi / 2 - 0.25, 4, "Z")
def dress(T_, name, me, mat, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, **_): return bring(T_, name, me, mat, at, turn, size)
person(PT, pose, dress, M, 1.12, hair=None, wear="skirt", hat=southwester)
# the lamp they hold up
Z = PT @ Matrix.Scale(1.12, 4); hand_ = Z @ Vector((-0.30, -0.45, 1.40))
glow = afloat("glow", color=(0, 0, 0), glow=(1, 1, 1), power=42.0); brass = afloat("brass", color=(0.42, 0.26, 0.09), metal=1.0, rough=0.3)
LT = Matrix.Translation(hand_ + Vector((0, 0, -0.40)))
bring(LT, "flame", ball(1.0, 16, 10), glow, (0, 0, 0.02), size=(0.055, 0.055, 0.085), group="lamp")
bring(LT, "foot", lathe([(0.001, -0.16), (0.095, -0.16), (0.10, -0.12), (0.075, -0.09), (0.001, -0.09)], 24), brass); bring(LT, "top", lathe([(0.10, 0.13), (0.085, 0.17), (0.035, 0.22), (0.001, 0.23)], 24), brass)
for a in np.linspace(0, TAU, 5)[:4]: bring(LT, "wire", tube([(0.088 * math.cos(a), 0.088 * math.sin(a), -0.10), (0.105 * math.cos(a), 0.105 * math.sin(a), 0.02), (0.088 * math.cos(a), 0.088 * math.sin(a), 0.14)], 0.007, 5), brass)
bring(LT, "loop", tube([(-0.07, 0, 0.18), (-0.04, 0, 0.33), (0, 0, 0.39), (0.04, 0, 0.33), (0.07, 0, 0.18)], 0.008, 6), brass)
point(tuple(LT @ Vector((0, -0.02, 0.02))), 260, (1, 1, 1), 0.05, "lamp")
# and what the bow throws up
bow = B @ Vector((L_ / 2, 0, 0.2)); n = 2600; a = r_.uniform(-1.2, 1.2, n); sp = r_.uniform(0.6, 4.6, n); tt = r_.uniform(0.05, 0.75, n)
drops(np.stack([bow.x - 0.2 + np.cos(a) * sp * tt * 0.5 + r_.normal(0, 0.12, n), bow.y + np.sin(a) * sp * tt * 0.7 + r_.normal(0, 0.12, n), bow.z - 0.35 + sp * tt * 1.1 - 4.9 * tt ** 2 + r_.normal(0, 0.08, n)], -1), r_.uniform(0.004, 0.028, n), "splash", afloat("drop", color=(0.80, 0.82, 0.84), rough=0.4))
for nm, q in (("lighthouse lamp", LAMP), ("lantern", LT @ Vector((0, 0, 0.02)))):
    d = q.y; print(nm, "at u %.4f v %.4f" % (q.x / (K * ASP * d) + 0.5, HZ - (q.z - EYE) / (K * d)))
shoot(OUT, SIZE, N, groups=("key", "rim", "zapl", "zapr", "lamp"), numbers=("wave",), bounces=5, clear=True)
