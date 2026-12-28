"""WORD. Where the letters wait.

Every sign that ever said something has been left here in the rain, one letter of each.
They stand in the dark on both sides, and whenever somebody says a word a few come on."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *
import cv2
from PIL import Image, ImageDraw, ImageFont

tall, OUT, SIZE, N = slate()
s = fresh(5)
R = np.random.RandomState(41)

# ------------------------------------------------------------------------ surfaces
def painted(name, c, chips=(0.10, 0.075, 0.06)):
    m = Mat(name, rough=0.4)
    o = m.where()
    wear = m.noise(o, scale=3.2, detail=11, rough=0.68)
    mask = m.ramp(wear, [(0.40, 1.0), (0.455, 0.0)])
    m.set(color=m.mix(mask, c, chips), rough=m.ramp(m.noise(o, scale=7.0, detail=6), [(0.3, 0.22), (0.75, 0.62)]), metal=m.math("MULTIPLY", mask, 0.7), coat=0.35, coat_rough=0.18,
          normal=m.bump(mask, 0.35, 0.02, normal=m.bump(m.noise(o, scale=22, detail=6), 0.10, 0.01)))
    return m.write("phase", m.attr("letter", "OBJECT"))

steel = painted("steel", (0.030, 0.060, 0.052))
cream = painted("cream", (0.46, 0.42, 0.30))
green = painted("green", (0.016, 0.17, 0.095))
inner = painted("face", (0.10, 0.12, 0.10))
bulb_a = Mat("bulb a", color=(0.7, 0.7, 0.68), rough=0.06, glow=(1, 1, 1), power=16.0); bulb_a.write("phase", bulb_a.attr("bulb"))
bulb_b = Mat("bulb b", color=(0.7, 0.7, 0.68), rough=0.06, glow=(1, 1, 1), power=16.0); bulb_b.write("phase", bulb_b.attr("bulb"))
neon = Mat("neon", color=(0.9, 0.9, 0.9), rough=0.1, glow=(1, 1, 1), power=11.0); neon.write("phase", neon.attr("letter", "OBJECT"))
wet = Mat("wet", rough=0.2)
o = wet.where()
pool = wet.noise(o, scale=0.30, detail=5, rough=0.55, distort=0.3)
flat_ = wet.ramp(pool, [(0.44, 1.0), (0.56, 0.0)])
stones = wet.noise(o, scale=16, detail=9, rough=0.7)
wet.set(color=wet.mix(flat_, (0.020, 0.024, 0.022), (0.008, 0.011, 0.010)), rough=wet.mix(flat_, (0.36, 0.36, 0.36), (0.035, 0.035, 0.035)), coat=0.5, coat_rough=0.05,
        normal=wet.bump(wet.math("MULTIPLY", stones, wet.math("SUBTRACT", 1.0, flat_)), 0.55, 0.02, normal=wet.bump(wet.noise(o, scale=3.0, detail=3), 0.05, 0.02)))
wet.write("phase", 0.0)


# ------------------------------------------------------------------------- letters
def outline(ch, font, px=420):
    """the shape of a letter as loops of points (one unit is the height of a capital), and where its middle runs"""
    f = ImageFont.truetype(typeface(font), px)
    im = Image.new("L", (px * 2, px * 2), 0)
    ImageDraw.Draw(im).text((px * 0.4, px * 0.35), ch, font=f, fill=255)
    a = np.array(im)
    ys, xs = np.nonzero(a > 128)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    a = cv2.GaussianBlur(a[max(y0 - 8, 0):y1 + 9, max(x0 - 8, 0):x1 + 9], (0, 0), 1.2)
    k = 1.0 / px * 1.36
    h, w = a.shape
    to = lambda p: np.stack([(p[:, 0] - w / 2) * k, (h - 8 - p[:, 1]) * k], -1)
    loops, tree = cv2.findContours((a > 127).astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    out = []
    for c in loops:
        c = c[:, 0, :].astype(float)
        if len(c) < 24: continue
        n = max(int(len(c) / 3.2), 12)
        # smooth the staircase
        g = np.exp(-0.5 * (np.arange(-6, 7) / 2.6) ** 2); g /= g.sum()
        c = np.stack([np.convolve(np.concatenate([c[-6:, q], c[:, q], c[:6, q]]), g, "valid") for q in (0, 1)], -1)
        out.append(to(c[np.linspace(0, len(c), n, endpoint=False).astype(int)]))
    d = cv2.distanceTransform((a > 127).astype(np.uint8), cv2.DIST_L2, 5)
    return out, d, to, k


def fill(loops, z0, z1, mat, name, letter, group="base", bevel=0.0):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "2D"; cu.fill_mode = "BOTH"
    cu.extrude = (z1 - z0) / 2
    cu.bevel_depth = bevel; cu.bevel_resolution = 2
    for l in loops:
        sp = cu.splines.new("POLY"); sp.points.add(len(l) - 1)
        co = np.zeros((len(l), 4), dtype=np.float32); co[:, :2] = l; co[:, 3] = 1
        sp.points.foreach_set("co", co.ravel()); sp.use_cyclic_u = True
    o = put(name, cu, mat, group=group); o["letter"] = letter
    o.location.z = (z0 + z1) / 2
    return o


def rim(loops, z0, z1, t, mat, name, letter):
    """the tin that stands up round the edge"""
    out = []
    for l in loops:
        n = len(l)
        d = np.roll(l, -1, 0) - np.roll(l, 1, 0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
        nn = np.stack([d[:, 1], -d[:, 0]], -1)
        prof = [(-t / 2, z0), (t / 2, z0), (t / 2, z1 - t * 0.4), (t * 0.25, z1), (-t * 0.25, z1), (-t / 2, z1 - t * 0.4)]
        v = np.stack([np.concatenate([l + nn * a, np.full((n, 1), b)], 1) for a, b in prof], 1)
        q = grid_quads(n + 1, 6, wrap=True); q = np.where(q >= n * 6, q - n * 6, q)
        ob = put(name, mesh(name, v.reshape(-1, 3), q), mat, group="base"); ob["letter"] = letter
        out.append(ob)
    return out


count = [0]


def sign(ch, font, at, size, yaw, lean=0.0, roll=0.0, skin=None, lights="a", deep=0.24, step=0.112, sunk=0.0):
    """one letter, standing on the ground (or sunk into it a little)"""
    count[0] += 1
    who = (count[0] * 0.381966) % 1.0 * 0.96 + 0.02
    loops, d, to, k = outline(ch, font)
    root = put("letter", None)
    parts = [fill(loops, -deep, -deep * 0.45, skin or green, "back", who), *rim(loops, -deep, 0.02, 0.022, skin or green, "rim", who), fill(loops, -deep * 0.45, -deep * 0.40, inner, "face", who)]
    if lights in "ab":
        # lamps down the middle of every stroke, and two abreast where there is room
        rng = np.random.RandomState(count[0])
        half = np.percentile(d[d > 0], 97)
        want = d.copy()
        lap = -cv2.Laplacian(cv2.GaussianBlur(d, (0, 0), 2.0), cv2.CV_32F, ksize=5)
        score = lap / (lap.max() + 1e-6) + rng.uniform(0, 0.02, lap.shape)
        score[d < min(0.045 / k, d.max() * 0.55)] = 0
        pts = []
        s2 = cv2.dilate(score, np.ones((3, 3)))
        idx = np.argwhere(score > 0.20)
        idx = idx[np.argsort(-score[idx[:, 0], idx[:, 1]])]
        grid = {}
        r = step / k
        for y, x in idx:
            c = (int(x // r), int(y // r))
            if all((x - q[0]) ** 2 + (y - q[1]) ** 2 > r * r for a in (-1, 0, 1) for b in (-1, 0, 1) for q in grid.get((c[0] + a, c[1] + b), ())):
                grid.setdefault(c, []).append((x, y)); pts.append((x, y))
        P = to(np.array(pts, dtype=float))
        order = np.argsort(P[:, 0] * 0.35 - P[:, 1])
        me = ball(0.034, 14, 9)
        nv = len(me.vertices); v0 = np.empty(nv * 3, dtype=np.float32); me.vertices.foreach_get("co", v0); v0 = v0.reshape(-1, 3)
        q0 = np.empty(len(me.loops), dtype=np.int32); me.loops.foreach_get("vertex_index", q0); q0 = q0.reshape(-1, 4)
        V = np.concatenate([v0 + np.array([*P[i], -deep * 0.40 + 0.030]) for i in order]); Q = np.concatenate([q0 + nv * j for j in range(len(order))])
        ph = np.repeat(np.linspace(0, 1, len(order), endpoint=False) * 0.08 + who * 0.9, nv)
        b = put("bulbs", mesh("bulbs", V, Q, bulb=ph), bulb_a if lights == "a" else bulb_b, group=lights); b["letter"] = who
        parts.append(b)
        cups = lathe([(0.052, 0.0), (0.050, 0.010), (0.034, 0.016)], 14)
        v1 = np.empty(len(cups.vertices) * 3, dtype=np.float32); cups.vertices.foreach_get("co", v1); v1 = v1.reshape(-1, 3)
        q1 = np.empty(len(cups.loops), dtype=np.int32); cups.loops.foreach_get("vertex_index", q1); q1 = q1.reshape(-1, 4)
        V = np.concatenate([v1 + np.array([*P[i], -deep * 0.40]) for i in order]); Q = np.concatenate([q1 + len(v1) * j for j in range(len(order))])
        c = put("cups", mesh("cups", V, Q), cream, group="base"); c["letter"] = who; parts.append(c)
    if lights == "n":
        for l in loops:
            c = l.mean(0)
            d_ = np.roll(l, -1, 0) - np.roll(l, 1, 0); d_ /= np.linalg.norm(d_, axis=1, keepdims=True) + 1e-9
            nn = np.stack([d_[:, 1], -d_[:, 0]], -1)
            q = np.concatenate([l + nn * 0.045, np.full((len(l), 1), 0.045)], 1)
            t = put("neon", tube(q, 0.017, around=10), neon, group="neon"); t["letter"] = who; parts.append(t)
    for p in parts: p.parent = root
    root.rotation_euler = (math.pi / 2 - lean, roll, yaw)
    root.rotation_mode = "XYZ"
    root.scale = (size,) * 3
    root.location = (at[0], at[1], at[2] - sunk * size)
    return root


# ---------------------------------------------------------------------- the picture
camera((0, -13.0, 4.4), (0, 0, 3.1), 40, focus=12.4, fstop=1.6)
nu = 200
put("ground", mesh("ground", np.stack([*np.meshgrid(np.linspace(-40, 40, nu), np.linspace(-14, 60, nu)), np.zeros((nu, nu))], -1).reshape(-1, 3), grid_quads(nu, nu)[:, ::-1]), wet, group="base")
J, LM = "Jost.ttf", "Limelight.ttf"
iron = painted("iron", (0.030, 0.036, 0.036))


def pole(a, b, r=0.045):
    put("pole", tube([a, tuple((np.array(a) + np.array(b)) / 2), b], r, around=12), iron, group="base")


def scaffold(xs, y, zs, dy=0.5):
    """what the ones higher up are hung on"""
    for x in xs:
        for q in (0, dy): pole((x, y + q, 0), (x, y + q, zs[-1] + 0.5))
        for z in zs: pole((x, y, z), (x, y + dy, z), 0.03)
    for z in zs:
        for q in (0, dy): pole((xs[0] - 0.3, y + q, z), (xs[-1] + 0.3, y + q, z), 0.038)
    for a, b in zip(xs[:-1], xs[1:]): pole((a, y + dy, zs[0]), (b, y + dy, zs[-1]), 0.028)


# letter, font, where (z is the shelf it stands on), size, turned, leaning back, tilted, paint, what lights it
if not tall:
    scaffold((-9.2, -7.0, -4.9, -3.0), 1.55, (2.75, 5.55))
    scaffold((3.0, 4.9, 7.0, 9.2), 1.55, (2.75, 5.55))
    scaffold((-13.5, -10.0, -6.4, -3.2), 6.2, (4.2, 8.0))
    scaffold((3.2, 6.4, 10.0, 13.5), 6.2, (4.2, 8.0))
    L = [("H", LM, (-5.25, -0.7, 0), 2.75, 0.30, 0.05, 0.03, green, "a"), ("E", LM, (-7.05, -1.3, 0), 2.45, 0.40, 0.10, -0.06, cream, "n"), ("L", LM, (-5.75, -3.7, 0), 1.35, 0.55, 0.30, 0.16, steel, "b"), ("Ω", LM, (-4.55, -4.4, 0), 0.95, 0.40, 0.62, -0.3, green, "a"),
         ("你", "sc.ttf", (-4.05, 1.4, 2.80), 2.35, 0.20, 0.0, 0.02, steel, "b"), ("ह", "deva.ttf", (-6.45, 1.3, 2.80), 2.15, 0.28, 0.0, -0.03, green, "a"), ("گ".replace("گ", "س"), "arabic.ttf", (-8.8, 1.3, 2.80), 2.3, 0.32, 0.0, 0.02, cream, "n"),
         ("Ա", "armenian.ttf", (-3.75, 1.4, 5.60), 2.1, 0.14, 0.0, 0.03, green, "a"), ("გ", "georgian.ttf", (-6.0, 1.4, 5.60), 2.1, 0.22, 0.0, 0.0, steel, "b"), ("П", J, (-8.2, 1.4, 5.60), 1.9, 0.3, 0.0, -0.04, green, "a"),
         ("ও", "bengali.ttf", (-11.6, 6.0, 4.25), 3.2, 0.3, 0.0, 0.0, green, "n"), ("ሰ", "ethiopic.ttf", (-8.3, 6.0, 0.0), 3.6, 0.2, 0.0, 0.0, steel, "b"), ("ก", "thai.ttf", (-4.6, 6.0, 4.25), 3.2, 0.12, 0.0, 0.0, cream, "n") if False else ("A", LM, (-4.7, 6.0, 4.25), 3.0, 0.12, 0.0, 0.0, cream, "n"),
         ("Y", LM, (5.15, -0.7, 0), 2.7, -0.28, 0.05, -0.03, green, "a"), ("O", LM, (7.0, -1.2, 0), 2.5, -0.40, 0.10, 0.05, cream, "n"), ("U", LM, (5.8, -3.6, 0), 1.45, -0.55, 0.26, -0.12, green, "b"), ("?", LM, (4.45, -4.3, 0), 1.0, -0.45, 0.60, 0.3, steel, "a"),
         ("こ", "jp.ttf", (4.05, 1.4, 2.80), 2.35, -0.20, 0.0, -0.02, cream, "n"), ("ש", "hebrew.ttf", (6.4, 1.3, 2.80), 2.2, -0.28, 0.0, 0.03, green, "b"), ("வ", "tamil.ttf", (8.8, 1.3, 2.80), 2.2, -0.32, 0.0, 0.0, steel, "a"),
         ("안", "kr.ttf", (3.75, 1.4, 5.60), 2.1, -0.14, 0.0, 0.03, green, "a"), ("&", LM, (6.0, 1.4, 5.60), 2.0, -0.22, 0.0, -0.04, steel, "b"), ("ส", "thai.ttf", (8.3, 1.4, 5.60), 1.9, -0.3, 0.0, 0.0, green, "n"),
         ("R", LM, (4.7, 6.0, 4.25), 3.0, -0.12, 0.0, 0.0, steel, "b"), ("ß", J, (8.2, 6.0, 0.0), 3.4, -0.2, 0.0, 0.0, green, "a"), ("Σ".replace("Σ", "Ω"), LM, (11.5, 6.0, 4.25), 3.0, -0.3, 0.0, 0.0, green, "a"),
         ("!", LM, (-1.6, 9.0, 0), 5.2, 0.05, 0.0, 0.0, steel, "b"), ("Ñ", LM, (1.4, 10.0, 0), 5.2, -0.05, 0.0, 0.0, green, "a")]
else:
    scaffold((-3.6, -1.2, 1.2, 3.6), 1.55, (4.35, 6.35))
    L = [("H", LM, (-2.95, 1.2, 4.40), 1.62, 0.18, 0.0, 0.02, green, "a"), ("你", "sc.ttf", (-0.95, 1.4, 4.40), 1.6, 0.06, 0.0, -0.02, steel, "b"), ("こ", "jp.ttf", (0.95, 1.4, 4.40), 1.6, -0.06, 0.0, 0.02, cream, "n"), ("Y", LM, (2.95, 1.2, 4.40), 1.62, -0.18, 0.0, -0.02, green, "a"),
         ("Ա", "armenian.ttf", (-2.5, 1.4, 6.40), 1.4, 0.14, 0.0, 0.0, cream, "n"), ("ש", "hebrew.ttf", (0.0, 1.4, 6.40), 1.4, 0.0, 0.0, 0.0, green, "b"), ("안", "kr.ttf", (2.5, 1.4, 6.40), 1.4, -0.14, 0.0, 0.0, steel, "a"),
         ("E", LM, (-3.0, -0.4, 2.05), 1.75, 0.35, 0.0, -0.03, cream, "n"), ("O", LM, (3.05, -0.4, 2.05), 1.75, -0.35, 0.0, 0.03, green, "a"), ("L", LM, (-2.95, -1.0, 0), 1.8, 0.4, 0.06, 0.04, steel, "b"), ("U", LM, (3.0, -1.0, 0), 1.8, -0.4, 0.06, -0.04, cream, "n")]
    scaffold((-3.9, -2.2), 0.1, (2.0, 4.2))
    scaffold((2.2, 3.9), 0.1, (2.0, 4.2))
for ch, font, at, size, yaw, lean, roll, skin, kind in L:
    sign(ch, font, at, size, yaw, lean, roll, skin, kind, sunk=0.02 if lean > 0.02 else 0.0)

# ---------------------------------------------------------------------------- light
for o_ in (area((-9, 17, 12), (-3, 2, 2), 7.0, 1900, (0.75, 1.0, 0.92), "base"), area((10, 15, 11), (4, 2, 2), 6.0, 1300, (0.75, 1.0, 0.92), "base"), area((0, -12, 10), (0, 2, 1), 6.0, 160, (0.8, 1.0, 0.95), "base")):
    o_.visible_glossy = False                    # you would see them in the puddles
shoot(OUT, SIZE, N, groups=("base", "a", "b", "neon"), numbers=("phase",), bounces=5)
