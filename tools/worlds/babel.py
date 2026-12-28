"""BABEL. The same tower twice, from the inside, photographed from the same spot.

Once as the company has it: one room, two hundred and thirty-eight times. And once as it
is when everybody has been let go: a ruin with gardens hanging out of it, open to the sky.
The game knows which bit of the picture belongs to whom, and lets them out one by one.

    babel.py wide|tall|widefree|tallfree out.exr [width samples]
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *

FREE = sys.argv[1].endswith("free")
sys.argv[1] = sys.argv[1].replace("free", "")
tall, OUT, SIZE, N = slate()
s = fresh(31)
D = np.random.RandomState(4)

RAD, COLS, H, FLOORS = 12.0, 34, 1.75, 7
STEP = TAU / COLS
W = 2 * RAD * math.tan(STEP / 2)
EYE = 1.35
# who lives where: (which room along, which storey). As in babylon.gd: bees, rain, singing, kites, whales, doors, goldfish, trees
PLACES = [(-4, 1), (3, 1), (-5, 0), (2, 4), (-4, 4), (4, 0), (-5, 2), (3, 2)] if not tall else [(-2, 5), (1, 4), (-3, 4), (1, 6), (-2, 6), (2, 5), (-3, 2), (2, 3)]
who = {p: i for i, p in enumerate(PLACES)}


def cell(c, f):
    a = (c + 0.5) * STEP
    return Matrix.Translation((math.sin(a) * RAD, math.cos(a) * RAD, f * H + H * (c + 0.5) / COLS)) @ Matrix.Rotation(-a, 4, "Z")


def bring(T, name, me, mat, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="base", mine=0.0, storey=0.0):
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group)
    z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    o["who"], o["storey"] = mine, storey
    return o


mats = []


def M_(name, **kw):
    m = Mat(name, **kw)
    m.write("who", m.attr("who", "OBJECT")).write("storey", m.attr("storey", "OBJECT"))
    mats.append(m)
    return m


def clay(parts, voxel=0.016, rounds=6):
    """limbs that grow together"""
    me = join([(p, Matrix()) if not isinstance(p, tuple) else p for p in parts])
    o = put("clay", me)
    r = o.modifiers.new("r", "REMESH"); r.mode = "VOXEL"; r.voxel_size = voxel
    k = o.modifiers.new("s", "SMOOTH"); k.factor = 0.6; k.iterations = rounds
    out = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    out.polygons.foreach_set("use_smooth", np.ones(len(out.polygons), dtype=bool))
    return out


def limb(pts, r): return tube(spline(pts, 18), np.interp(np.linspace(0, 1, 18), np.linspace(0, 1, len(r)), r), around=14)


def sheet(x0, x1, z0, z1): return mesh("sheet", [(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1)], [(0, 1, 2, 3)], smooth=False)


def ring_floor(mat, prof, f0, f1, group="base", per=6):
    """one long slab, wound up"""
    n = int((f1 - f0) * COLS * per)
    u = np.linspace(f0, f1, n)
    a = u * TAU
    pr = np.array(prof)
    r = RAD + pr[:, 0]
    v = np.stack([np.sin(a)[:, None] * r, np.cos(a)[:, None] * r, (u * H)[:, None] + pr[:, 1]], -1)
    me = mesh("winding", v.reshape(-1, 3), grid_quads(n, len(pr), wrap=True), storey=np.repeat((np.floor(u + 1e-6) + 1) / 16, len(pr)))
    return put("winding", me, mat, group=group)


camera((0, -8.5, EYE), (0, 0, EYE), 40, shift=(0, 0.24)) if not tall else camera((0, -9.5, EYE), (0, 0, EYE), 41, shift=(0, 0.27))
if not FREE:
    # ------------------------------------------------------------------ the company
    concrete = Mat("concrete", rough=0.7)
    o = concrete.where()
    g = concrete.noise(o, scale=1.6, detail=8)
    concrete.set(color=concrete.ramp(g, [(0.3, (0.40, 0.42, 0.44)), (0.7, (0.60, 0.62, 0.64))]), normal=concrete.bump(concrete.noise(o, scale=30, detail=4), 0.10, 0.005))
    concrete.write("storey", concrete.attr("storey")).write("who", 0.0)
    wall = M_("wall", color=(0.50, 0.52, 0.55), rough=0.75)
    trim = M_("trim", color=(0.66, 0.68, 0.70), rough=0.45)
    steel = M_("steel", color=(0.55, 0.57, 0.60), metal=1.0, rough=0.28)
    desk = M_("desk", color=(0.62, 0.64, 0.66), rough=0.35, coat=0.4)
    suit = M_("suit", color=(0.075, 0.085, 0.10), rough=0.75, sheen=0.4)
    skin = M_("skin", color=(0.42, 0.43, 0.45), rough=0.45, coat=0.2)
    panel = M_("panel", color=(0.9, 0.9, 0.9), glow=(0.92, 0.97, 1.0), power=5.0)
    shell = M_("shell", color=(0.05, 0.055, 0.06), rough=0.3)
    # the same thing on every screen
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new("L", (256, 160), 0); d = ImageDraw.Draw(im)
    ft = ImageFont.truetype(typeface("Jost.ttf"), 118)
    try: ft.set_variation_by_axes([700])
    except Exception: pass
    d.text((128, 76), "WE", font=ft, fill=255, anchor="mm")
    px = np.asarray(im, dtype=np.float32)[::-1] / 255
    img = bpy.data.images.new("we", 256, 160, float_buffer=True)
    img.pixels.foreach_set(np.stack([px * 0.9 + 0.10] * 3 + [np.ones_like(px)], -1).ravel())
    screen = M_("screen", color=(0, 0, 0), rough=0.2)
    tx = screen.t.nodes.new("ShaderNodeTexImage"); tx.image = img
    uv = screen.t.nodes.new("ShaderNodeTexCoord"); screen.t.links.new(uv.outputs["UV"], tx.inputs[0])
    screen.set(glow=tx.outputs[0], power=5.5)

    ring_floor(concrete, [(-0.42, -0.02), (-0.44, -0.06), (-0.44, -0.20), (-0.42, -0.24), (2.4, -0.24), (2.4, -0.02)], -0.36, FLOORS + 0.36)
    ring_floor(concrete, [(-0.44, 0.0), (-0.46, 0.015), (-0.46, 0.05), (-0.44, 0.065), (-0.36, 0.065), (-0.34, 0.05), (-0.34, 0.0)], -0.36, FLOORS + 0.36)
    fin = slab(0.17, 0.62, H - 0.20, 0.02)
    back = join([(sheet(-W / 2, W / 2, 0, H), Matrix.Translation((0, 1.9, 0))), (sheet(-0.95, 0.95, 0, H), Matrix.Translation((-W / 2 + 0.02, 0.95, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z")), (sheet(-0.95, 0.95, 0, H), Matrix.Translation((W / 2 - 0.02, 0.95, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "Z"))])
    lampp = mesh("panel", [(-0.62, -0.42, 0), (0.62, -0.42, 0), (0.62, 0.42, 0), (-0.62, 0.42, 0)], [(0, 3, 2, 1)], smooth=False)
    table = join([(slab(1.36, 0.62, 0.045, 0.012), Matrix.Translation((0, 0, 0.50))), (slab(0.05, 0.56, 0.50, 0.01), Matrix.Translation((-0.62, 0, 0))), (slab(0.05, 0.56, 0.50, 0.01), Matrix.Translation((0.62, 0, 0)))])
    case_ = join([(slab(1.02, 0.05, 0.64, 0.015), Matrix.Translation((0, 0, 0.62))), (slab(0.10, 0.06, 0.12, 0.01), Matrix.Translation((0, 0.02, 0.53)))])
    glass = mesh("glass", [(-0.48, -0.03, 0.65), (0.48, -0.03, 0.65), (0.48, -0.03, 1.23), (-0.48, -0.03, 1.23)], [(0, 1, 2, 3)], smooth=False)
    u_ = glass.uv_layers.new(name="UVMap")
    for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))): u_.data[i].uv = q
    rail = join([(tube([(-W / 2, 0, 0.42), (0, 0, 0.42), (W / 2, 0, 0.42)], 0.018, around=10), Matrix()), (tube([(-W / 2, 0, 0.24), (0, 0, 0.24), (W / 2, 0, 0.24)], 0.010, around=8), Matrix())] + [(tube([(x, 0, 0), (x, 0, 0.21), (x, 0, 0.42)], 0.012, around=8), Matrix()) for x in (-W / 2, 0.0)])
    # nobody in particular, from behind
    jacket = clay([limb([(0, 0, 0.44), (0, 0, 0.60), (0, 0.01, 0.76), (0, 0.02, 0.86)], [0.13, 0.12, 0.145, 0.07]), limb([(-0.14, 0, 0.80), (-0.215, 0.05, 0.62), (-0.14, 0.24, 0.56)], [0.056, 0.048, 0.038]), limb([(0.14, 0, 0.80), (0.215, 0.05, 0.62), (0.14, 0.24, 0.56)], [0.056, 0.048, 0.038]),
                   limb([(-0.06, 0.02, 0.44), (-0.08, 0.28, 0.44), (-0.08, 0.30, 0.10)], [0.075, 0.062, 0.045]), limb([(0.06, 0.02, 0.44), (0.08, 0.28, 0.44), (0.08, 0.30, 0.10)], [0.075, 0.062, 0.045])])
    skull = clay([(ball(0.108, 28, 18), Matrix.Translation((0, 0.02, 1.03)) @ Matrix.Diagonal((0.92, 1.0, 1.16, 1))), limb([(0, 0.02, 0.84), (0, 0.02, 0.96)], [0.045, 0.045]), (ball(0.032, 14, 8), Matrix.Translation((-0.14, 0.26, 0.56))), (ball(0.032, 14, 8), Matrix.Translation((0.14, 0.26, 0.56)))])
    seat = join([(slab(0.34, 0.32, 0.05, 0.02), Matrix.Translation((0, 0, 0.36))), (slab(0.32, 0.04, 0.34, 0.02), Matrix.Translation((0, -0.17, 0.44))), (tube([(0, 0, 0.0), (0, 0, 0.2), (0, 0, 0.36)], 0.022, around=8), Matrix())])
    for f in range(0, FLOORS):
        for c in range(-9, 9):
            T = cell(c, f)
            st = (f + 1) / 16
            mine = (who[(c, f)] + 1) / 16 if (c, f) in who else 0.0
            bring(T @ Matrix.Translation((-W / 2, 0.08, 0)), "fin", fin, trim, storey=st)
            bring(T, "back", back, wall, mine=mine, storey=st)
            bring(T, "panel", lampp, panel, (0, 0.95, H - 0.255), group="office", mine=mine, storey=st)
            bring(T, "desk", table, desk, (0, 1.32, 0), mine=mine, storey=st)
            bring(T, "case", case_, shell, (0, 1.42, 0), mine=mine, storey=st)
            bring(T, "screen", glass, screen, (0, 1.42, 0), group="screen", mine=mine, storey=st)
            bring(T, "jacket", jacket, suit, (0, 0.76, 0.02), mine=mine, storey=st)
            bring(T, "head", skull, skin, (0, 0.76, 0.02), mine=mine, storey=st)
            bring(T, "seat", seat, shell, (0, 0.76, 0.02), mine=mine, storey=st)
            bring(T, "rail", rail, steel, (0, -0.36, 0.05), storey=st)
    shine = Mat("shine", color=(0.10, 0.105, 0.115), rough=0.10, coat=1.0, coat_rough=0.03).write("who", 0.0).write("storey", 1 / 16)
    put("lobby", lathe([(RAD + 3, -0.45), (6.0, -0.42), (0.01, -0.42)], 90), shine, group="base")
    sky(s.world, (0.80, 0.88, 1.0), 0.10)
    area((0, 2, FLOORS * H + 9), (0, 1, 0), 18, 5200, (0.86, 0.93, 1.0), "base")
    area((0, -10, 10), (0, 10, 5), 8, 260, (0.86, 0.93, 1.0), "base")
    shoot(OUT, SIZE, N, groups=("base", "office", "screen"), numbers=("who", "storey"), bounces=5, clear=True)
    sys.exit()

# ------------------------------------------------------------------ and afterwards
brick = Mat("brick", rough=0.88)
o = brick.where()
sep = brick.node("SeparateXYZ", Vector=o)
sx, sy, sz = sep, brick.last.outputs[1], brick.last.outputs[2]
flat = brick.node("CombineXYZ", X=brick.math("ADD", sx, sy), Y=sz)
br = brick.t.nodes.new("ShaderNodeTexBrick")
brick.t.links.new(flat, br.inputs["Vector"])
for k, v in {"Scale": 5.2, "Mortar Size": 0.018, "Mortar Smooth": 0.3, "Bias": 0.0, "Brick Width": 0.5, "Row Height": 0.21}.items(): br.inputs[k].default_value = v
br.inputs["Color1"].default_value = (0.62, 0.23, 0.095, 1); br.inputs["Color2"].default_value = (0.78, 0.40, 0.18, 1); br.inputs["Mortar"].default_value = (0.62, 0.50, 0.36, 1)
wn = brick.noise(o, scale=1.7, detail=9, rough=0.62)
plaster = brick.ramp(wn, [(0.50, 0.0), (0.56, 1.0)])
stain = brick.ramp(brick.noise(o, scale=5, detail=6), [(0.3, 0.62), (0.7, 1.12)])
col = brick.mix(plaster, br.outputs["Color"], (0.86, 0.68, 0.44))
mul = brick.t.nodes.new("ShaderNodeVectorMath"); mul.operation = "SCALE"; brick.t.links.new(col, mul.inputs[0]); brick.t.links.new(stain, mul.inputs["Scale"])
hgt = brick.math("ADD", brick.math("MULTIPLY", br.outputs["Fac"], -0.7), brick.math("ADD", brick.math("MULTIPLY", plaster, 0.9), brick.math("MULTIPLY", brick.noise(o, scale=40, detail=4), 0.25)))
brick.set(color=mul.outputs[0], normal=brick.bump(hgt, 0.8, 0.018))
brick.write("who", brick.attr("who", "OBJECT")).write("storey", 0.0)


def paint(name, c, rough=0.6, **kw):
    m = Mat(name, color=c, rough=rough, **kw)
    m.write("who", m.attr("who", "OBJECT")).write("storey", 0.0)
    return m


def cloth(name, c): return paint(name, c, 0.8, sheen=0.5, sheen_rough=0.4)


leaf = Mat("leaf", rough=0.45, sss=0.25, sss_radius=(0.3, 0.6, 0.1), sss_scale=0.03)
leaf.set(color=leaf.ramp(leaf.attr("hue"), [(0.0, (0.030, 0.125, 0.018)), (0.5, (0.105, 0.30, 0.030)), (0.82, (0.30, 0.46, 0.055)), (0.9, (0.85, 0.14, 0.26)), (1.0, (1.0, 0.52, 0.62))]))
leaf.write("who", leaf.attr("who", "OBJECT")).write("storey", 0.0)
wood = paint("wood", (0.33, 0.16, 0.065), 0.55); straw = paint("straw", (0.78, 0.50, 0.17), 0.8); brass = paint("brass", (0.95, 0.62, 0.22), 0.16, metal=1.0)
white = paint("white", (0.86, 0.82, 0.74), 0.55); dark = paint("dark", (0.03, 0.025, 0.03), 0.4)
water = paint("water", (0.72, 0.93, 1.0), 0.02, glass=1.0, ior=1.33); glass = paint("glass", (0.95, 1.0, 1.0), 0.0, glass=1.0, ior=1.45)
bulb = paint("bulb", (1, 0.8, 0.5), 0.3, glow=(1.0, 0.66, 0.30), power=26.0)
WALLS = [rgb(x) for x in ("f2a93b", "2f6fd0", "b8364a", "5fb98a", "1f9fb5", "e0559b", "ef7f3a", "8fbf4d", "e8cf8a", "7a5bb5")]
plasters = [paint("plaster%d" % i, tuple(0.75 * x for x in c), 0.85) for i, c in enumerate(WALLS)]
SKINS = [paint("skin%d" % i, c, 0.45, sss=0.2, sss_radius=(0.4, 0.15, 0.08), sss_scale=0.03) for i, c in enumerate(((0.72, 0.42, 0.27), (0.20, 0.095, 0.05), (0.80, 0.52, 0.37), (0.42, 0.21, 0.11)))]
HUES = ["ffb91f", "3f8fff", "ff4636", "35c56e", "1fb0c9", "ff4fa8", "ff7d1f", "86cf3e"]
shirts = [cloth("shirt%d" % i, rgb(h)) for i, h in enumerate(HUES)]
trousers = [cloth("trousers%d" % i, rgb(h)) for i, h in enumerate(("2b3f7a", "7a2b3c", "2c2c34", "d9c08a"))]


def leaves(P, Nrm, size, hue, seed=0):
    """a leaf for every point, folded a little, facing about where it is told"""
    r = np.random.RandomState(seed)
    n = len(P)
    d = Nrm + r.normal(0, 0.55, (n, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    t = np.cross(d, r.normal(0, 1, (n, 3)) + np.array([0, 0, -1.2])); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    b = np.cross(d, t)
    z = (np.broadcast_to(size, (n,)) * r.uniform(0.6, 1.25, n))[:, None]
    q = lambda u, v, w: P + b * u * z + t * v * z + d * w * z
    V = np.stack([q(0, 0, 0), q(0.42, 0.34, 0.10), q(1.0, 0, -0.06), q(0.42, -0.34, 0.10), q(0.45, 0, 0.0)], 1).reshape(-1, 3)
    k = np.arange(n)[:, None] * 5
    Q = np.concatenate([k + np.array([[0, 1, 4]]), k + np.array([[1, 2, 4]]), k + np.array([[2, 3, 4]]), k + np.array([[3, 0, 4]])])
    return mesh("leaves", V, Q, hue=np.repeat(np.clip(np.broadcast_to(hue, (n,)) + r.uniform(-0.12, 0.12, n), 0, 1), 5))


def ivy(T, x0, x1, z, drop, n, seed, blossom=0.0, out=-0.10, mine=0.0):
    """what hangs over a ledge"""
    r = np.random.RandomState(seed)
    P, Q, U = [], [], []
    for i in range(n):
        x = r.uniform(x0, x1); L = drop * r.uniform(0.35, 1.0) ** 1.2; m = max(int(L * 30), 5)
        t = np.linspace(0, 1, m)
        px = x + 0.10 * np.sin(t * 5 + r.uniform(0, 6)) * t + r.normal(0, 0.012, m)
        py = out - 0.05 * np.sin(t * math.pi) + r.normal(0, 0.02, m); pz = z + 0.05 - L * t
        P.append(np.stack([px, py, pz], -1)); Q.append(np.tile([0, -1.0, 0.25], (m, 1)))
        U.append(np.where(r.uniform(size=m) < blossom, 0.97, r.uniform(0.15, 0.75)))
    # and a bush on top of it
    m = n * 14
    a = r.uniform(0, math.pi, m); rr = np.sqrt(r.uniform(0, 1, m)) * 0.13
    P.append(np.stack([r.uniform(x0, x1, m), out + 0.10 + np.cos(a) * rr * 1.2, z + 0.02 + np.sin(a) * rr], -1)); Q.append(np.stack([np.zeros(m), np.cos(a) - 0.4, np.sin(a) + 0.4], -1)); U.append(np.where(r.uniform(size=m) < blossom, 0.97, r.uniform(0.2, 0.8, m)))
    bring(T, "ivy", leaves(np.concatenate(P), np.concatenate(Q), 0.075, np.concatenate(U), seed), leaf, mine=mine)


def archway(hw=0.86, spring=0.86, top=H - 0.02, deep=0.62):
    """a wall with a round hole in it"""
    n = 40
    a = np.linspace(math.pi, 0, n)
    inn = np.concatenate([np.stack([np.full(10, -hw), np.linspace(0, spring, 10, endpoint=False)], -1), np.stack([np.cos(a) * hw, spring + np.sin(a) * min(hw, top - spring - 0.10)], -1), np.stack([np.full(10, hw), np.linspace(spring, 0, 11)[1:]], -1)])
    x, z = inn[:, 0], inn[:, 1]
    k = np.minimum((W / 2) / np.maximum(np.abs(x), 1e-6), np.where(z > spring * 0.5, (top - spring * 0.5) / np.maximum(z - spring * 0.5, 1e-6), 1e9))
    outp = np.stack([np.clip(x * k, -W / 2, W / 2), np.where(z > spring * 0.5, np.clip(spring * 0.5 + (z - spring * 0.5) * k, 0, top), z)], -1)
    m = len(inn); rows = []
    for t in np.linspace(0, 1, 9): rows.append(np.stack([outp[:, 0] * (1 - t) + inn[:, 0] * t, np.zeros(m), outp[:, 1] * (1 - t) + inn[:, 1] * t], -1))
    for y in np.linspace(0, deep, 7)[1:]: rows.append(np.stack([inn[:, 0], np.full(m, y), inn[:, 1]], -1))
    return mesh("arch", np.concatenate(rows), grid_quads(len(rows), m))


ARCH = archway()
ROOM = join([(sheet(-W / 2, W / 2, 0, H), Matrix.Translation((0, 1.8, 0))), (sheet(-0.6, 0.6, 0, H), Matrix.Translation((-W / 2 + 0.03, 1.2, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z")), (sheet(-0.6, 0.6, 0, H), Matrix.Translation((W / 2 - 0.03, 1.2, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "Z"))])
ROOMS = []
for m_ in plasters:
    r_ = ROOM.copy(); r_.materials.append(m_.m); ROOMS.append(r_)
LEDGE = slab(W + 0.02, 0.62, 0.13, 0.03)
FLOOR = slab(W, 2.3, 0.10, 0.0)
STONE = slab(0.30, 0.26, 0.14, 0.03)


def someone(T, i, at, turn, pose, mine, size=1.0, hair=0):
    """hands: where the two hands are. Everybody stands differently"""
    lh, rh, lean = pose
    sh = lambda sgn: (0.125 * sgn, 0, 0.83)
    el = lambda a, b, sgn: tuple((np.array(a) + np.array(b)) / 2 + np.array([0.05 * sgn, 0.03, -0.07]))
    top = clay([limb([(0, 0, 0.50), (0, 0, 0.62), (0, 0, 0.77), (0, 0, 0.88)], [0.105, 0.095, 0.120, 0.055])] + [limb([sh(g), el(sh(g), h, g), tuple(np.array(h) * 0.96 + np.array(sh(g)) * 0.04)], [0.050, 0.043, 0.034]) for g, h in ((-1, lh), (1, rh))])
    legs = clay([limb([(-0.05, 0, 0.53), (-0.065, -0.01, 0.28), (-0.07, 0, 0.04)], [0.078, 0.056, 0.046]), limb([(0.05, 0, 0.53), (0.075, -0.02, 0.28), (0.085, -0.02, 0.04)], [0.078, 0.056, 0.046])])
    bare = clay([(ball(0.105, 28, 18), Matrix.Translation((0, -0.012, 1.02)) @ Matrix.Diagonal((0.90, 0.98, 1.14, 1))), limb([(0, 0, 0.85), (0, 0, 0.95)], [0.042, 0.042]), (ball(0.018, 10, 6), Matrix.Translation((0, -0.118, 1.01)))] + [(ball(0.036, 14, 8), Matrix.Translation(h)) for h in (lh, rh)])
    P = T @ Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(lean, 4, "Y") @ Matrix.Scale(size, 4)
    bring(P, "shirt", top, shirts[i % 8], mine=mine); bring(P, "trousers", legs, trousers[(i * 7 + 1) % 4], mine=mine); bring(P, "skin", bare, SKINS[(i * 5 + 1) % 4], mine=mine)
    for g in (-1, 1): bring(P, "shoe", ball(1.0, 18, 10), dark, (0.075 * g, -0.045, 0.03), size=(0.048, 0.095, 0.035), mine=mine)
    hr = [(0.112, 0.112, 0.118), (0.118, 0.112, 0.135), (0.10, 0.11, 0.11)][hair % 3]
    bring(P, "hair", ball(1.0, 26, 16), dark if hair != 2 else wood, (0, 0.030, 1.055), size=hr, mine=mine)
    if hair == 1: bring(P, "bun", ball(0.058, 18, 10), dark, (0, 0.05, 1.20), mine=mine)
    return P


def pot(T, at, r, seed, blossom=0.3, mine=0.0, tallness=0.35):
    bring(T, "pot", lathe(smooth_profile([(0.62, 0.0), (0.80, 0.5), (0.95, 0.95), (1.05, 1.0), (1.05, 1.18), (0.92, 1.2), (0.85, 1.0), (0.01, 0.98)], 30), 30), paint("pot", (0.62, 0.21, 0.08), 0.7), at, size=r, mine=mine)
    rr = np.random.RandomState(seed); m = 150
    d = rr.normal(size=(m, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); d[:, 2] = np.abs(d[:, 2])
    P = np.array(at) + np.array([0, 0, r * 1.2]) + d * np.array([1.5 * r, 1.5 * r, tallness]) * rr.uniform(0.3, 1.0, (m, 1))
    bring(T, "plant", leaves(P, d, 0.075, np.where(rr.uniform(size=m) < blossom, 0.96, rr.uniform(0.1, 0.8, m)), seed), leaf, mine=mine)


def lamp(T, at, power=9.0, mine=0.0):
    bring(T, "bulb", ball(0.035, 18, 12), bulb, at, group="lamps", mine=mine)
    p = T @ Vector(at); point(tuple(p), power, (1.0, 0.62, 0.30), 0.05, "lamps")


def kite(T, at, hue, size, turn, tail, mine):
    sail = mesh("kite", [(0, 0, 0.62), (0.40, 0.02, 0.12), (0, 0.06, -0.62), (-0.40, 0.02, 0.12), (0, -0.05, 0.12)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], smooth=False)
    K = T @ Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Y") @ Matrix.Rotation(0.35, 4, "X") @ Matrix.Scale(size, 4)
    bring(K, "sail", sail, shirts[hue], mine=mine)
    for a, b in (((0, 0.03, 0.62), (0, 0.07, -0.62)), ((-0.40, 0.05, 0.12), (0.40, 0.05, 0.12))): bring(K, "stick", tube([a, tuple((np.array(a) + np.array(b)) / 2), b], 0.012, around=6), wood, mine=mine)
    t = np.linspace(0, 1, 60)
    p = np.stack([0.16 * np.sin(t * 9) * t + 0.25 * t * tail, 0.05 * np.cos(t * 7), -0.62 - 1.5 * t], -1)
    bring(K, "tail", tube(p, 0.010, around=5), white, mine=mine)
    for i in range(5):
        q = p[10 + i * 11]
        for g in (-1, 1): bring(K, "bow", ball(1.0, 10, 6), shirts[(hue + 1 + i) % 8], (q[0] + 0.05 * g, q[1], q[2]), (0, 0.6 * g, 0), (0.06, 0.02, 0.035), mine=mine)
    return K


def whale():
    """long, and pleased with itself"""
    n, m = 90, 48
    t = np.linspace(0, 1, n); th = np.linspace(0, TAU, m, endpoint=False)
    r = 0.30 * np.sin(np.clip(t * 1.12 + 0.02, 0, 1) ** 0.62 * math.pi) ** 0.8 * (1 - 0.35 * t) + 0.028 * (t > 0.7)
    spine = np.stack([1.05 - 2.1 * t, 0 * t, 0.10 * np.sin(t * math.pi) + 0.42 * np.clip(t - 0.62, 0, 1) ** 1.4 * 1.6], -1)
    V = np.stack([np.repeat(spine[:, 0:1], m, 1), r[:, None] * np.cos(th) * 0.92, spine[:, 2:3] + r[:, None] * np.sin(th) * np.where(np.sin(th) < 0, 1.05, 0.86)], -1)
    belly = np.clip(-np.sin(th) * 1.6 - 0.25, 0, 1)[None] * np.clip(1.15 - t[:, None] * 1.3, 0, 1)
    body = mesh("whale", V.reshape(-1, 3), grid_quads(n, m, wrap=True), belly=belly, th=np.repeat(th[None], n, 0))
    fl = lambda pts, thick: mesh("fin", np.array(pts), [(0, 1, 2, 3)])
    tail = clay([limb([(-1.02, 0, 0.40), (-1.28, 0.22, 0.52), (-1.34, 0.46, 0.50)], [0.05, 0.065, 0.02]), limb([(-1.02, 0, 0.40), (-1.28, -0.22, 0.52), (-1.34, -0.46, 0.50)], [0.05, 0.065, 0.02])], 0.02)
    fins = clay([limb([(0.40, -0.24, -0.02), (0.20, -0.44, -0.16), (-0.05, -0.56, -0.20)], [0.05, 0.07, 0.02]), limb([(0.40, 0.24, -0.02), (0.20, 0.44, -0.16), (-0.05, 0.56, -0.20)], [0.05, 0.07, 0.02])], 0.02)
    return body, tail, fins


def rooms(c, f, mine):
    """one of the eight, with what they were not going to mention"""
    T = cell(c, f); i = who[(c, f)]
    if i == 0:                                                                  # bees
        coil = lambda S, T_, r: 0.0
        for x, y, z, k in ((-0.42, 0.25, 0.0, 1.0), (0.02, 0.62, 0.0, 1.25), (0.52, 0.30, 0.0, 0.85)):
            t = np.linspace(0, 1, 15)
            for j, u in enumerate(t[:-1]):
                rr = 0.24 * k * math.sqrt(max(1 - (u * 0.98) ** 2.3, 0.02))
                a = np.linspace(0, TAU, 41)
                bring(T, "coil", tube(np.stack([np.cos(a) * rr, np.sin(a) * rr, np.zeros(41)], -1), 0.024 * k, around=8, cap=False), straw, (x, y, z + 0.16 + u * 0.50 * k), mine=mine)
            bring(T, "door", ball(1.0, 16, 10), dark, (x, y - 0.235 * k, z + 0.23), size=(0.05, 0.02, 0.04), mine=mine)
            bring(T, "stool", slab(0.52 * k, 0.5 * k, 0.05, 0.01), wood, (x, y, z + 0.09), mine=mine)
        r = np.random.RandomState(8)
        for j in range(26):
            p = (r.uniform(-0.95, 1.05), r.uniform(-1.0, 0.2), r.uniform(0.35, 1.75))
            bring(T, "bee", ball(1.0, 12, 8), shirts[0] if j % 3 else dark, p, (0, 0, r.uniform(0, 6)), (0.034, 0.024, 0.024), mine=mine)
            for g in (-1, 1): bring(T, "wing", ball(1.0, 10, 6), white, (p[0], p[1] + 0.02 * g, p[2] + 0.028), (0.5 * g, 0, 0), (0.018, 0.030, 0.006), mine=mine)
        someone(T, 0, (0.72, -0.12, 0), -0.5, ((-0.32, -0.20, 0.90), (0.30, -0.16, 0.98), 0.0), mine, 1.0, 1)
        pot(T, (-0.78, -0.18, 0), 0.10, 3, 0.8, mine)
    if i == 1:                                                                  # rain
        P = someone(T, 1, (0.0, 0.05, 0), 0.15, ((-0.10, -0.12, 0.86), (0.10, -0.12, 0.92), 0.0), mine, 1.0, 0)
        g_ = np.linspace(0, 1, 26); a = np.linspace(0, TAU, 97)
        G, A = np.meshgrid(g_, a, indexing="ij")
        dip = 0.05 * np.abs(np.cos(A * 4)) * G ** 2
        r_ = 0.62 * np.sin(G * 1.35) / math.sin(1.35)
        V = np.stack([np.cos(A) * r_ * (1 - dip), np.sin(A) * r_ * (1 - dip), 0.30 * np.cos(G * 1.45) - dip * 0.9], -1)
        bring(P, "umbrella", mesh("umbrella", V.reshape(-1, 3), grid_quads(26, 97)), shirts[2], (0.10, -0.12, 1.16), (0.10, 0.12, 0), mine=mine)
        bring(P, "stick", tube([(0.10, -0.12, 0.72), (0.10, -0.12, 1.1), (0.13, -0.13, 1.50)], 0.011, around=8), dark, mine=mine)
        bring(T, "puddle", lathe([(0.92, 0.0), (0.90, 0.012), (0.01, 0.016)], 48), paint("puddle", (0.05, 0.16, 0.36), 0.03, coat=1.0, coat_rough=0.0), (0, 0.45, 0.0), size=(1.0, 0.75, 1.0), mine=mine)
        r = np.random.RandomState(5)
        for j in range(9): bring(T, "ring", tube(np.stack([np.cos(np.linspace(0, TAU, 40)), np.sin(np.linspace(0, TAU, 40)), np.zeros(40)], -1), 0.05, around=6, cap=False), water, (r.uniform(-0.6, 0.6), r.uniform(0.1, 0.9), 0.02), size=r.uniform(0.05, 0.14), mine=mine)
        for g in (-1, 1): bring(P, "boot", limb([(0.075 * g, 0, 0.02), (0.075 * g, 0, 0.12), (0.075 * g, 0, 0.22)], [0.062, 0.058, 0.064]), shirts[0], mine=mine)
    if i == 2:                                                                  # singing
        bring(T, "crate", slab(0.46, 0.42, 0.40, 0.02), wood, (-0.42, 0.42, 0), (0, 0, 0.3), mine=mine)
        bring(T, "disc", lathe([(0.19, 0.0), (0.19, 0.012), (0.01, 0.014)], 40), dark, (-0.42, 0.42, 0.43), mine=mine)
        t = np.linspace(0, 1, 50); a = np.linspace(0, TAU, 97)
        TT, AA = np.meshgrid(t, a, indexing="ij")
        rr = 0.022 + 0.40 * TT ** 2.6 * (1 + 0.10 * np.abs(np.sin(AA * 5)) * TT)
        horn = mesh("horn", np.stack([np.cos(AA) * rr, np.sin(AA) * rr, TT * 0.86], -1).reshape(-1, 3), grid_quads(50, 97))
        bring(T, "horn", horn, brass, (-0.62, 0.55, 0.52), (0.98, 0.30, 0.35), mine=mine)
        bring(T, "neck", tube(spline([(-0.30, 0.42, 0.44), (-0.40, 0.52, 0.60), (-0.62, 0.55, 0.52)], 30), 0.022, around=10), brass, mine=mine)
        someone(T, 2, (0.38, -0.10, 0), 0.10, ((-0.42, -0.10, 1.12), (0.42, -0.06, 1.16), 0.05), mine, 1.06, 2)
        for j in range(5):
            q = (0.62 + 0.16 * j - 0.03 * j * j, -0.45 - 0.12 * j, 1.05 + 0.21 * j)
            bring(T, "note", ball(1.0, 14, 9), dark, q, (0, 0.4, 0), (0.050, 0.03, 0.036), mine=mine)
            bring(T, "stem", tube([(q[0] + 0.043, q[1], q[2]), (q[0] + 0.043, q[1], q[2] + 0.09), (q[0] + 0.043, q[1], q[2] + 0.18)], 0.008, around=6), dark, mine=mine)
    if i == 3:                                                                  # kites
        P = someone(T, 3, (-0.12, -0.15, 0), 0.25, ((-0.18, -0.20, 0.98), (0.26, -0.16, 1.20), -0.04), mine, 1.0, 0)
        hand = P @ Vector((0.26, -0.16, 1.20))
        for at, h, z, tn, tl in (((-0.85, -1.2, 1.75), 3, 0.92, 0.35, 0.8), ((1.05, -1.5, 1.95), 0, 1.0, -0.30, -0.7), ((2.35, -1.2, 2.25), 2, 0.85, 0.15, 0.6)) if not tall else (((-0.75, -1.0, 0.95), 3, 0.62, 0.35, 0.8), ((0.35, -1.2, 1.35), 0, 0.66, -0.30, -0.7), ((1.35, -1.0, 1.05), 2, 0.60, 0.15, 0.6)):
            kite(T, at, h, z, tn, tl, mine)
            k = T @ Vector(at)
            line = spline([tuple(hand), tuple((hand + k) / 2 + Vector((0, 0, -0.18))), tuple(k)], 40)
            o_ = put("line", tube(line, 0.006, around=5), white, group="base"); o_["who"] = mine
        kite(T, (0.62, 0.75, 0.80), 5, 0.62, 0.5, 0.0, mine)
    if i == 4:                                                                  # a whale
        body, tail, fins = whale()
        blue = Mat("blue", rough=0.35, coat=0.5, coat_rough=0.1); blue.set(color=blue.mix(blue.attr("belly"), (0.015, 0.16, 0.34), (0.70, 0.84, 0.86)))
        blue.write("who", blue.attr("who", "OBJECT")).write("storey", 0.0)
        K = T @ Matrix.Translation((0.35, -0.95, 1.02)) @ Matrix.Rotation(0.22, 4, "Z") @ Matrix.Rotation(-0.10, 4, "Y") @ Matrix.Scale(1.28, 4)
        for me in (body, tail, fins): bring(K, "whale", me, blue, mine=mine)
        for g in (-1, 1): bring(K, "eye", ball(0.026, 14, 9), dark, (0.70, 0.225 * g, 0.03), mine=mine)
        for j in range(5): bring(K, "spout", ball(0.030 - 0.003 * j, 12, 8), water, (0.62 + 0.10 * math.sin(j * 2.2), 0.05 * math.cos(j * 3), 0.40 + 0.09 * j), mine=mine)
        someone(T, 4, (-0.62, -0.08, 0), -0.9, ((-0.20, -0.22, 0.98), (0.34, -0.24, 1.10), 0.0), mine, 0.98, 1)
    if i == 5:                                                                  # doors
        for x, y, tn, h in ((-0.60, 0.55, 0.30, 5), (0.62, 0.50, -0.38, 1), (0.05, 0.95, 0.06, 0)):
            D_ = T @ Matrix.Translation((x, y, 0.02)) @ Matrix.Rotation(tn, 4, "Z")
            bring(D_, "frame", join([(slab(0.07, 0.10, 1.26, 0.01), Matrix.Translation((-0.31, 0, 0))), (slab(0.07, 0.10, 1.26, 0.01), Matrix.Translation((0.31, 0, 0))), (slab(0.69, 0.10, 0.07, 0.01), Matrix.Translation((0, 0, 1.24)))]), white, mine=mine)
            bring(D_, "door", slab(0.54, 0.05, 1.22, 0.008), shirts[h], (0, -0.02, 0), mine=mine)
            for z in (0.12, 0.66):
                for g in (-1, 1): bring(D_, "panel", slab(0.18, 0.03, 0.42, 0.012), shirts[h], (0.115 * g, -0.05, z), mine=mine)
            bring(D_, "knob", ball(0.028, 14, 9), brass, (0.20, -0.09, 0.60), mine=mine)
        someone(T, 5, (0.02, -0.12, 0), math.pi - 0.5, ((-0.16, -0.16, 0.66), (0.24, -0.26, 0.98), 0.0), mine, 1.0, 2)
        for j, h in enumerate((5, 0, 1)):
            bring(T, "tin", lathe([(0.075, 0), (0.075, 0.14), (0.065, 0.14), (0.065, 0.11), (0.001, 0.11)], 28), brass, (-0.30 + 0.20 * j, -0.32, 0), mine=mine); bring(T, "paint", lathe([(0.066, 0.0), (0.001, 0.004)], 24), shirts[h], (-0.30 + 0.20 * j, -0.32, 0.125), mine=mine)
    if i == 6:                                                                  # goldfish
        bring(T, "stand", lathe(smooth_profile([(0.30, 0.0), (0.12, 0.08), (0.10, 0.22), (0.26, 0.32)], 24), 40), wood, (-0.30, 0.10, 0), mine=mine)
        prof = np.array([(0.02, 0.02)] + [(0.46 * math.cos(a), 0.44 + 0.44 * math.sin(a)) for a in np.linspace(-1.35, 0.95, 40)])
        inner = np.array([(q[0] - 0.02, q[1]) for q in prof[::-1]])
        bring(T, "bowl", lathe(np.concatenate([prof, inner]), 72), glass, (-0.30, 0.10, 0.31), mine=mine)
        bring(T, "water", lathe([(0.02, 0.03)] + [(0.435 * math.cos(a), 0.44 + 0.42 * math.sin(a)) for a in np.linspace(-1.33, 0.55, 30)] + [(0.001, 0.66)], 64), water, (-0.30, 0.10, 0.31), mine=mine)
        for (x, y, z, tn, k) in ((-0.44, -0.02, 0.78, 0.4, 1.0), (-0.14, 0.12, 0.92, 2.7, 0.85), (-0.34, 0.22, 0.60, 1.2, 0.75)):
            F = T @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(tn, 4, "Z") @ Matrix.Scale(k, 4)
            bring(F, "fish", ball(1.0, 24, 14), shirts[6], size=(0.12, 0.05, 0.072), mine=mine)
            for g in (-1, 0, 1): bring(F, "tail", ball(1.0, 14, 8), shirts[2], (-0.165, 0.02 * g, 0.045 * g), (0, 0.7 * g, 0.3 * g), (0.085, 0.008, 0.032), mine=mine)
            bring(F, "fin", ball(1.0, 12, 8), shirts[0], (0.0, 0, 0.075), (0, -0.4, 0), (0.05, 0.006, 0.030), mine=mine)
            for g in (-1, 1): bring(F, "eye", ball(0.013, 8, 6), dark, (0.082, 0.038 * g, 0.018), mine=mine)
        someone(T, 6, (0.52, -0.02, 0), -0.75, ((-0.26, -0.24, 0.82), (0.18, -0.24, 0.92), 0.12), mine, 1.0, 0)
    if i == 7:                                                                  # a tree
        trunk = [(0.10, 0.45, 0.0), (0.02, 0.30, 0.55), (-0.10, 0.0, 1.05), (-0.02, -0.40, 1.55), (0.10, -0.62, 2.05)]
        bring(T, "trunk", tube(spline(trunk, 60), np.linspace(0.13, 0.05, 60), around=24, relief=lambda S, A, r: 0.10 * np.sin(A * 7 + S * 6) + 0.12 * fbm(np.cos(A) * 2, np.sin(A) * 2, S * 5, 3)), wood, mine=mine)
        r = np.random.RandomState(12); P, Q, U = [], [], []
        for j in range(15):
            b0 = spline(trunk, 60)[r.randint(26, 60)]; e = b0 + np.array([r.uniform(-0.95, 0.95), r.uniform(-0.65, 0.25), r.uniform(0.15, 0.95)])
            bring(T, "branch", tube(spline([tuple(b0), tuple((b0 + e) / 2 + np.array([0, 0, 0.10])), tuple(e)], 24), np.linspace(0.034, 0.010, 24), around=8), wood, mine=mine)
            m = 260; d = r.normal(size=(m, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
            P.append(e + d * r.uniform(0.3, 1.0, (m, 1)) ** 0.5 * np.array([0.40, 0.36, 0.28])); Q.append(d + np.array([0, -0.2, 0.4])); U.append(np.where(r.uniform(size=m) < 0.24, 0.97, r.uniform(0.1, 0.8, m)))
        bring(T, "crown", leaves(np.concatenate(P), np.concatenate(Q), 0.085, np.concatenate(U), 77), leaf, mine=mine)
        someone(T, 7, (0.62, -0.14, 0), -0.35, ((-0.28, -0.22, 0.62), (0.16, -0.26, 0.66), 0.06), mine, 0.98, 2)
        bring(T, "can", lathe(smooth_profile([(0.08, 0), (0.09, 0.10), (0.06, 0.16)], 14), 24), brass, (0.42, -0.40, 0.52), (0.4, -0.5, 0), mine=mine)
    lamp(T, (0.0, 1.1, 1.30), 16.0, mine)


def ruin(c):
    """how many storeys are still standing here"""
    if tall: return {-1: 5, 0: 5, -2: 7, 1: 7, -3: 6, 2: 7}.get(c, 7)
    return {-5: 6, -4: 5, -3: 3, -2: 2, -1: 1, 0: 1, 1: 2, 2: 5, 3: 6, 4: 5}.get(c, 6)


k = 0
for c in range(-9, 9):
    top = ruin(c)
    for f in range(0, min(top, FLOORS)):
        T = cell(c, f); k += 1
        mine = (who[(c, f)] + 1) / 16 if (c, f) in who else 0.0
        bring(T, "arch", ARCH, brick); bring(T, "ledge", LEDGE, brick, (0, -0.05, -0.13)); bring(T, "floor", FLOOR, wood, (0, 1.0, -0.10))
        hue = who[(c, f)] if mine else int(D.randint(10))
        bring(T, "room", ROOMS[hue], None, mine=mine)
        if mine: rooms(c, f, mine)
        else:
            lamp(T, (D.uniform(-0.3, 0.3), 1.0, 1.30), D.uniform(5, 13))
            pick = D.randint(5)
            if pick == 0:                                                       # washing
                y = -0.12; z = 1.18
                bring(T, "line", tube([(-0.85, y, z + 0.04), (0, y, z - 0.03), (0.85, y, z + 0.04)], 0.006, around=6), white)
                for j in range(5):
                    x0 = -0.72 + 0.30 * j; ww = 0.23; hh = D.uniform(0.28, 0.46)
                    U_, V_ = np.meshgrid(np.linspace(0, 1, 16), np.linspace(0, 1, 16))
                    bring(T, "shirt", mesh("wash", np.stack([x0 + ww * U_, y + 0.035 * np.sin(U_ * 7 + j) * V_, z - 0.01 - hh * V_], -1).reshape(-1, 3), grid_quads(16, 16)), (shirts + [white, white])[D.randint(10)])
            elif pick == 1: pot(T, (-0.5, -0.12, 0), 0.13, k, 0.5); pot(T, (0.45, -0.10, 0), 0.10, k + 50, 0.9)
            elif pick == 2:
                someone(T, int(D.randint(8)), (D.uniform(-0.4, 0.4), 0.0, 0), D.uniform(-0.7, 0.7), ((-0.22, -0.22, 0.56), (0.22, -0.22, 0.56), 0.0), 0.0, D.uniform(0.9, 1.05), int(D.randint(3)))
            elif pick == 3:
                for g in (-1, 1):
                    U_, V_ = np.meshgrid(np.linspace(0, 1, 60), np.linspace(0, 1, 20))
                    x = g * (0.84 - 0.42 * U_ * (1 - 0.55 * np.sin(V_ * 2.2)))
                    bring(T, "curtain", mesh("curtain", np.stack([x, 0.20 + 0.035 * np.sin(U_ * 34), 1.60 - 1.55 * V_], -1).reshape(-1, 3), grid_quads(20, 60)), shirts[int(D.randint(8))])
        if D.uniform() < 0.62 or f == top - 1: ivy(T, -W / 2, W / 2, 0.0, D.uniform(0.35, 1.25), int(D.randint(10, 26)), k + 300, 0.25 if D.uniform() < 0.5 else 0.0, out=-0.36)
    # broken off above
    T = cell(c, top)
    for j in range(26):
        x = D.uniform(-W / 2, W / 2); z = D.uniform(0, 0.42) * (0.3 + abs(math.sin(x * 2.3 + c)))
        bring(T, "stone", STONE, brick, (x, D.uniform(-0.1, 0.45), z - 0.05), (0, 0, D.uniform(-0.25, 0.25)), D.uniform(0.7, 1.2))
    ivy(T, -W / 2, W / 2, 0.02, D.uniform(0.5, 1.4), 26, c + 900, 0.35, out=-0.36)

# the ground: paving, grass between it
grass = Mat("grass", rough=0.9); o = grass.where()
grass.set(color=grass.ramp(grass.noise(o, scale=0.8, detail=9, rough=0.7), [(0.35, (0.10, 0.20, 0.03)), (0.55, (0.24, 0.34, 0.06)), (0.68, (0.66, 0.50, 0.26))]), normal=grass.bump(grass.noise(o, scale=20, detail=5), 0.8, 0.03)).write("who", 0.0).write("storey", 0.0)
put("ground", lathe([(RAD + 3, -0.35), (6.0, -0.28), (0.01, -0.28)], 90), grass, group="base")
sky(s.world, (0.50, 0.70, 1.0), 1.05)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 5.2; sun.color = (1.0, 0.80, 0.55); sun.angle = math.radians(1.2)
so = put("sun", sun); so.lightgroup = "base"; so.rotation_euler = (Vector((0.18, 0.62, -0.62))).to_track_quat("-Z", "Y").to_euler()
area((0, 9, 2.0), (0, 14, 6), 9, 700, (1.0, 0.78, 0.5), "base").visible_camera = False
shoot(OUT, SIZE, N, groups=("base", "lamps"), numbers=("who", "storey"), bounces=6, clear=True)
