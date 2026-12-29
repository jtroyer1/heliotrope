"""DREAM. Above the clouds, where nothing has to be true: a bed that has learned to walk, a
whale with a village on its back, a door without a house, somebody small who fishes for
stars. And a moon that sleeps, like whoever is dreaming this.

    clouds.py wide|tall|widethings|tallthings|moon out.exr [width samples]
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *
from mask import smooth

WAY = sys.argv[1]
THINGS, MOON = WAY.endswith("things"), WAY == "moon"
sys.argv[1] = "tall" if WAY.startswith("tall") else "wide"
tall, OUT, SIZE, N = slate()
s = fresh(71)
D = np.random.RandomState(9)
HZ = 0.52 if not tall else 0.46
FOV = 40


def at(u, v, d):
    """what is seen there in the picture (across, down), that far away"""
    k = 2 * math.tan(math.radians(FOV / 2))
    return Vector((d * (u - 0.5) * k * SIZE[0] / SIZE[1], d, d * (HZ - v) * k))


def bring(T, name, me, mat, p=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="moonlit"):
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group)
    z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(p) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    return o


def misty(name, **kw):
    """further away is paler. How much paler, the shader is told"""
    m = Mat(name, **kw)
    d = m.node("CameraData", _out=1)
    return m.write("mist", m.math("SUBTRACT", 1.0, m.math("EXPONENT", m.math("MULTIPLY", d, -0.0115))))


# ------------------------------------------------------------------------- a moon, asleep
if MOON:
    n, m = 620, 900
    rho, th = np.meshgrid(np.sin(np.linspace(0, math.pi / 2, n)), np.linspace(0, TAU, m, endpoint=False), indexing="ij")
    x, y = rho * np.cos(th), rho * np.sin(th)
    z = np.sqrt(np.clip(1 - rho ** 2, 0, 1)); base = z.copy()
    ax = np.abs(x); g = lambda a, b, sa, sb, k: k * np.exp(-((ax - a) / sa) ** 2 - ((y - b) / sb) ** 2)
    f = smooth(0.98, 0.72, rho)                                                   # the face ends where the edge is
    d = g(0.40, -0.14, 0.17, 0.15, 0.075) + g(0.0, -0.66, 0.17, 0.12, 0.075) - g(0.30, 0.13, 0.17, 0.10, 0.075) + g(0.30, 0.31, 0.20, 0.060, 0.045)
    d += 0.200 * np.exp(-(x / (0.070 + 0.050 * smooth(0.25, -0.12, y))) ** 2) * smooth(0.36, -0.06, y) * smooth(-0.20, -0.10, y)      # nose
    d += g(0.085, -0.115, 0.045, 0.042, 0.050)
    # lids, quite shut
    ex, ey = (ax - 0.30) / 0.160, (y - 0.105 + 0.050 * ((ax - 0.30) / 0.16) ** 2 * 0)
    lid = np.clip(1 - ex ** 2 - ((y - 0.115) / 0.100) ** 2, 0, 1)
    d += 0.095 * np.sqrt(lid)
    seam = 0.048 + 0.045 * ex ** 2
    on = smooth(1.08, 0.90, np.abs(ex))
    d -= 0.040 * np.exp(-((y - seam) / 0.012) ** 2) * on
    d += 0.022 * np.exp(-((y - seam - 0.130 + 0.05 * ex ** 2) / 0.018) ** 2) * on                                                      # a crease above
    # a mouth that is about to say something, and does not
    mx = x / 0.200; line = -0.375 + 0.050 * mx ** 2
    mo = smooth(1.05, 0.55, np.abs(mx))
    d += 0.050 * np.exp(-((y - line - 0.034 - 0.012 * np.exp(-((np.abs(mx) - 0.30) / 0.22) ** 2)) / 0.028) ** 2) * mo + 0.062 * np.exp(-((y - line + 0.040) / 0.034) ** 2) * smooth(0.95, 0.35, np.abs(mx))
    d -= 0.046 * np.exp(-((y - line) / 0.010) ** 2) * smooth(1.12, 0.95, np.abs(mx))
    d -= g(0.225, -0.325, 0.022, 0.026, 0.028)
    d *= f
    # it has been hit by a few things, a long time ago
    r = np.random.RandomState(3)
    for i in range(150):
        a, q = r.uniform(0, TAU), math.sqrt(r.uniform(0.0, 1.0)); cx, cy = q * math.cos(a), q * math.sin(a)
        rr = 0.012 + 0.075 * r.uniform() ** 3.2
        if q < 0.80 and rr > 0.026 and not (cy > 0.42 or abs(cx) > 0.60): continue
        k = np.hypot(x - cx, y - cy) / rr
        if np.min(k) > 1.6: continue
        d += rr * 0.24 * (np.exp(-((k - 1.0) / 0.20) ** 2) - 1.25 * smooth(1.0, 0.45, k))
    d += 0.0060 * fbm(x * 9, y * 9, 1.0, 5) + 0.018 * fbm(x * 2.1, y * 2.1, 4.0, 3)
    r_ = 1 + d * 0.62
    v = np.stack([x * r_, -z * r_, y * r_], -1)
    rock = Mat("rock", color=(0.74, 0.71, 0.68), rough=0.95)
    o = rock.where()
    rock.set(color=rock.ramp(rock.noise(o, scale=2.4, detail=7, rough=0.58), [(0.36, (0.44, 0.42, 0.44)), (0.60, (0.86, 0.83, 0.79))]), normal=rock.bump(rock.noise(o, scale=26, detail=6), 0.16, 0.02))
    put("moon", mesh("moon", v.reshape(-1, 3), grid_quads(n, m, wrap=True)[:, ::-1]), rock, group="moonlit")
    # lashes
    ink = Mat("ink", color=(0.05, 0.035, 0.06), rough=0.6)
    for gg in (-1, 1):
        for i in range(11):
            e = -0.90 + 1.80 * i / 10; px, py = 0.30 + 0.160 * e, 0.040 + 0.045 * e ** 2
            pz = math.sqrt(1 - px * px - py * py); nrm = np.array([px, py, pz]); L = 0.060 + 0.018 * (1 - abs(e))
            a = nrm * 1.030; tip = nrm * 1.075 + np.array([0.040 * e, -L, 0]); mid = nrm * 1.075 + np.array([0.012 * e, -L * 0.55, 0])
            q = lambda w: (gg * w[0], -w[2], w[1])
            put("lash", tube(spline([q(a), q(mid), q(tip)], 14), np.linspace(0.0080, 0.0014, 14), 8), ink, group="moonlit")
    sky(s.world, (0.16, 0.12, 0.30), 0.35)
    area((-3.8, -3.6, 3.4), (0, 0, 0), 2.2, 620, (1.0, 0.94, 0.86), "moonlit")
    area((4.0, -1.0, -2.2), (0, 0, 0), 2.6, 70, (0.75, 0.50, 1.0), "moonlit")
    camera((0, -9.0, 0), (0, 0, 0), math.degrees(2 * math.atan(1.12 / 9.0)))
    w = int(sys.argv[3]) if len(sys.argv) > 3 else 640
    shoot(OUT, (w, w), N, groups=("moonlit",), bounces=3, clear=True)
    sys.exit()

# ----------------------------------------------------------------------------- the light
sky(s.world, (0.20, 0.115, 0.40), 0.55)
s.world.lightgroup = "moonlit" if THINGS else "air"
sun = bpy.data.lights.new("moon", "SUN"); sun.energy, sun.color, sun.angle = 2.6, (0.80, 0.80, 1.0), 0.05
so = bpy.data.objects.new("moon", sun); bpy.context.scene.collection.objects.link(so); so.lightgroup = "moonlit" if THINGS else "key"
so.rotation_euler = (Vector((0.55, 0.62, -0.62))).to_track_quat("-Z", "Y").to_euler()
rim = bpy.data.lights.new("rim", "SUN"); rim.energy, rim.color, rim.angle = 1.5, (1.0, 0.34, 0.72), 0.3
ro = bpy.data.objects.new("rim", rim); bpy.context.scene.collection.objects.link(ro); ro.lightgroup = "moonlit" if THINGS else "rim"
ro.rotation_euler = (Vector((-0.80, -0.52, -0.16))).to_track_quat("-Z", "Y").to_euler()
camera((0, 0, 0), (0, 10, 0), FOV, shift=(0, (HZ - 0.5)))

if not THINGS:
    # ------------------------------------------------------------------- a sea of clouds
    AIR = (0.30, 0.16, 0.52)
    tiers = [vapour("tier%d" % i, tuple(np.array((0.985, 0.97, 0.99)) * (1 - 0.32 * k)), 14.0 * (1 - 0.35 * k), AIR, 0.020 * k) for i, k in enumerate((0.0, 0.25, 0.55, 0.9))]
    HEAPS = [puffs(3, 74, 1.25), puffs(11, 60, 0.95), puffs(23, 88, 1.6), puffs(37, 46, 0.8), puffs(41, 80, 1.1)]
    C = [[cloud(h, m, 0.16, 130 if i < 2 else 90) for h in HEAPS] for i, m in enumerate(tiers)]
    floor = Mat("floor", color=(0.62, 0.52, 0.80), rough=1.0, spec=0.0, sss=1.0, sss_radius=(1, 1, 1), sss_scale=1.0)
    n = 500
    U, V = np.meshgrid(np.linspace(-1, 1, n), np.linspace(0, 1, n), indexing="ij")
    Y = 6 + 330 * V ** 2.1; X = U * (9 + Y * 0.80)
    Z = -6.6 + 1.1 * fbm(X * 0.09, Y * 0.09, 1.0, 3) + 0.35 * fbm(X * 0.5, Y * 0.5, 3.0, 3)
    put("floor", mesh("floor", np.stack([X, Y, Z], -1).reshape(-1, 3), grid_quads(n, n)), floor, group="air")
    row = 0
    for d in (12.5, 17, 23, 31, 42, 58, 82, 118, 170, 245):
        k = 2.0 + d * 0.062; w_ = 0.5 * d * 1.40; x = -w_ + D.uniform(0, 2)
        tier = 0 if d < 30 else 1 if d < 70 else 2 if d < 150 else 3
        while x < w_:
            i = D.randint(5); kk = k * D.uniform(0.8, 1.25)
            z = -5.9 + D.uniform(-0.5, 0.5) + 0.006 * d
            drift(C[tier][i], Matrix.Translation((x, d * D.uniform(0.93, 1.07), z)) @ Matrix.Rotation(D.uniform(-0.5, 0.5) + math.pi * (row % 2), 4, "Z") @ Matrix.Diagonal((kk, kk, kk * D.uniform(0.75, 1.05), 1)))
            x += kk * D.uniform(1.3, 1.95); row += 1
    # some of them are mountains
    for u, d, k in ((0.055, 62, 11.5), (0.215, 90, 12.0), (0.945, 58, 10.0), (0.800, 96, 14.0), (0.64, 130, 15.0), (0.40, 140, 16.0)) if not tall else ((0.04, 62, 9.0), (0.94, 66, 10.0), (0.25, 120, 14.0), (0.72, 130, 15.0)):
        drift(C[1 if d < 80 else 2][row % 5], Matrix.Translation((at(u, HZ, d).x, d, -5.2)) @ Matrix.Rotation(0.5 * (row % 3 - 1), 4, "Z") @ Matrix.Diagonal((k, k, k * 1.25, 1))); row += 1
    # and a few that got up. Not where there is something to read
    ups = [(0.32, 0.27, 90, 7.0, 2), (0.60, 0.16, 100, 11, 2), (0.955, 0.33, 95, 8.0, 2), (0.70, 0.40, 130, 12, 3), (0.02, 0.43, 120, 14, 3), (0.27, 0.465, 150, 15, 3), (0.80, 0.465, 160, 17, 3)] if not tall else [(0.03, 0.05, 90, 7, 2), (0.96, 0.17, 95, 8, 2), (0.10, 0.27, 120, 10, 3), (0.90, 0.33, 130, 12, 3), (0.5, 0.10, 130, 13, 3)]
    for i, (u, v, d, k, r_) in enumerate(ups): drift(C[r_][(i * 3 + 1) % 5], Matrix.Translation(at(u, v, d)) @ Matrix.Rotation(0.4 * (i % 3 - 1), 4, "Z") @ Matrix.Diagonal((k, k, k * 0.85, 1)))
    c_ = s.cycles; c_.volume_bounces = 4; c_.volume_step_rate = 2.5
    # there is nothing sharp in it
    shoot(OUT, (SIZE[0] // 4 * 2, SIZE[1] // 4 * 2), N, groups=("key", "rim", "air"), bounces=5, clear=True)
    sys.exit()

# ------------------------------------------------------------------ what one meets up here
wood = misty("wood", rough=0.45, coat=0.4, coat_rough=0.2); o = wood.where(); g_ = wood.noise(wood.stretch(o, (2, 2, 12)), scale=2.0, detail=6)
wood.set(color=wood.ramp(g_, [(0.3, (0.13, 0.055, 0.045)), (0.7, (0.30, 0.13, 0.085))]))
brass = misty("brass", color=(0.95, 0.62, 0.24), metal=1.0, rough=0.16)
linen = misty("linen", color=(0.90, 0.88, 0.86), rough=0.85, sheen=0.4); dark = misty("dark", color=(0.025, 0.018, 0.035), rough=0.5)
glowing = misty("glowing", color=(0, 0, 0), glow=(1, 1, 1), power=7.0); white = misty("white", color=(0.86, 0.82, 0.78), rough=0.5)
SK = [misty("skin%d" % i, color=c, rough=0.45, sss=0.15, sss_radius=(0.4, 0.15, 0.08), sss_scale=0.03) for i, c in enumerate(SKINS)]
cloth = lambda n_, c: misty(n_, color=c, rough=0.85, sheen=0.5, sheen_rough=0.4)
SH = [cloth("c%d" % i, rgb(h)) for i, h in enumerate(("ff5fa2", "7be8d0", "ffd04a", "8a6bff", "ff7d5a", "4fb0ff", "f4e9ff"))]
hairs = misty("hairs", color=(0.055, 0.028, 0.022), rough=0.5)
bp = lambda P, n_, me, mt, p=(0, 0, 0), turn=(0, 0, 0), size=1.0: bring(P, n_, me, mt, p, turn, size)


def turned(pr, n_=40, around=28): return lathe(smooth_profile(pr, n_), around)


def bed(T):
    """it has had enough of standing in a room"""
    L, W = 2.3, 1.25
    for x, h in ((-L / 2, 1.05), (L / 2, 0.72)):
        for y in (-W / 2, W / 2):
            bring(T, "post", turned([(0.050, -0.10), (0.060, 0.05), (0.040, 0.16), (0.055, 0.30), (0.036, 0.42), (0.042, h - 0.12), (0.055, h - 0.04), (0.030, h)]), brass, (x, y, 0)); bring(T, "knob", ball(0.078, 24, 14), brass, (x, y, h + 0.055))
        for q in np.linspace(-0.42, 0.42, 7): bring(T, "bar", tube([(x, W * q, 0.05), (x, W * q, h * 0.55), (x, W * q, h * (0.88 + 0.16 * math.cos(q * 3.4)))], 0.018, 10), brass)
        a = np.linspace(-0.5, 0.5, 30); bring(T, "arch", tube(np.stack([np.full(30, x), a * W, h * (0.88 + 0.16 * np.cos(a * 3.4))], -1), 0.030, 12), brass)
    bring(T, "frame", slab(L, W, 0.16, 0.03), wood, (0, 0, -0.06)); bring(T, "mattress", slab(L - 0.08, W - 0.04, 0.24, 0.08, 6), linen, (0, 0, 0.09))
    bring(T, "pillow", clay([egg((0, 0, 0), (0.23, 0.42, 0.115)), egg((0.0, 0.30, 0), (0.18, 0.14, 0.10)), egg((0, -0.30, 0), (0.18, 0.14, 0.10))], 0.02, 6), linen, (-0.80, 0, 0.43))
    # a quilt with a sleeper under it
    n_, m_ = 230, 150
    X, Y = np.meshgrid(np.linspace(-0.62, L / 2 + 0.06, n_), np.linspace(-0.86, 0.86, m_), indexing="ij")
    body = 0.20 * np.exp(-((Y - 0.02 - 0.05 * np.sin(X * 3)) / 0.21) ** 2) * smooth(1.05, 0.7, X) * (0.75 + 0.25 * np.exp(-((X + 0.35) / 0.25) ** 2)) + 0.09 * np.exp(-((Y - 0.02) / 0.13) ** 2 - ((X - 0.93) / 0.10) ** 2)
    cx, cy = (X + 0.62) / 0.215, (Y + 0.86) / 0.215
    puff = 0.030 * np.clip(np.sin(math.pi * (cx % 1)) * np.sin(math.pi * (cy % 1)), 0, 1) ** 0.45
    top = 0.345 + body + puff + 0.010 * fbm(X * 3, Y * 3, 2.0, 3)
    over = np.clip(np.abs(Y) - 0.60, 0, None); Yb = np.sign(Y) * (np.minimum(np.abs(Y), 0.60) + 0.30 * over); fall = np.where(over > 0, over * 1.15 + 0.03 * np.sin(X * 14) * over * 4, 0)
    over2 = np.clip(X - L / 2 + 0.06, 0, None)
    hue = (np.floor(cx) * 5 + np.floor(cy) * 3 + (np.floor(cx) * np.floor(cy)) % 4) % 7 / 7 + 0.07
    q_ = misty("quilt", rough=0.9, sheen=0.6); q_.set(color=q_.ramp(q_.attr("hue"), [((i + 0.02) / 7, rgb(h)) for i, h in enumerate(("e94f8a", "5cc7b4", "f3c14b", "6b52d9", "f2704f", "3d8fe0", "efe4f7"))], "CONSTANT"), normal=q_.bump(q_.noise(q_.where(), scale=90, detail=3), 0.12, 0.004))
    bring(T, "quilt", mesh("quilt", np.stack([X - over2 * 0.4, Yb, top - fall - over2 * 1.5], -1).reshape(-1, 3), grid_quads(n_, m_), hue=hue), q_)
    bring(T, "sheet", clay([egg((0, 0, 0), (0.075, 0.60, 0.045))], 0.02, 3), linen, (-0.60, 0, 0.40))
    H = T @ Matrix.Translation((-0.76, 0.02, 0.60)) @ Matrix.Rotation(-math.pi / 2, 4, "Z") @ Matrix.Rotation(-1.15, 4, "X") @ Matrix.Scale(1.18, 4)
    bring(H, "face", clay([egg((0, 0, 0), (0.098, 0.106, 0.118)), egg((0, -0.040, -0.055), (0.066, 0.062, 0.060)), egg((0, -0.110, -0.012), (0.014, 0.018, 0.016)), egg((-0.095, 0.012, -0.01), (0.014, 0.024, 0.030)), egg((0.095, 0.012, -0.01), (0.014, 0.024, 0.030))], 0.008, 4), SK[4])
    for g in (-1, 1): bring(H, "lid", tube(spline([(0.020 * g, -0.103, 0.010), (0.038 * g, -0.104, 0.003), (0.056 * g, -0.092, 0.010)], 10), 0.0035, 6), dark)
    bring(H, "hair", clay([egg((0, 0.02, 0.035), (0.108, 0.112, 0.112)), egg((-0.03, -0.05, 0.095), (0.075, 0.050, 0.036)), egg((0.05, 0.0, 0.12), (0.05, 0.05, 0.04))], 0.009, 3), hairs)
    # and off it goes
    foot = [((-L / 2, -W / 2), 0.62, 0.18), ((-L / 2, W / 2), -0.70, 0.0), ((L / 2, -W / 2), -0.62, 0.0), ((L / 2, W / 2), 0.66, 0.30)]
    for (x, y), st, up in foot:
        kn = (x + st * 0.62 + 0.10, y * 1.12, -1.10 + up * 0.5); an = (x + st, y * 1.16, -2.30 + up)
        bring(T, "leg", tube(spline([(x, y, 0.02), (x + st * 0.35, y * 1.06, -0.55), kn, (x + st * 0.86, y * 1.14, -1.75 + up * 0.8), an], 60), np.interp(np.linspace(0, 1, 60), [0, 0.12, 0.45, 0.50, 0.56, 0.95, 1.0], [0.062, 0.050, 0.044, 0.066, 0.044, 0.034, 0.052]), 16), brass)
        bring(T, "shoe", clay([egg((0.05, 0, 0), (0.15, 0.085, 0.060)), egg((-0.05, 0, 0.045), (0.075, 0.065, 0.070))], 0.014, 3), SH[0], (an[0] + 0.03, an[1], an[2] - 0.02), (0, 0.45 if up else 0.0, 0))
    bring(T, "lamp", ball(0.055, 16, 10), glowing, (-L / 2, -W / 2, 1.30), group="lamps"); p = T @ Vector((-L / 2 + 0.10, -W / 2 - 0.12, 1.36)); point(tuple(p), 26, (1, 1, 1), 0.06, "lamps")


def whale(T):
    n_, m_ = 150, 90
    t = np.linspace(0, 1, n_); th = np.linspace(0, TAU, m_, endpoint=False)
    r = 0.33 * np.sin(np.clip(t * 1.10 + 0.03, 0, 1) ** 0.60 * math.pi) ** 0.78 * (1 - 0.34 * t) + 0.030 * (t > 0.72)
    sp = np.stack([1.05 - 2.1 * t, 0 * t, 0.06 * np.sin(t * math.pi) + 0.46 * np.clip(t - 0.60, 0, 1) ** 1.5 * 1.8], -1)
    dn = np.clip(-np.sin(th), 0, 1)[None]
    groove = 0.016 * np.cos(th * 34)[None] * smooth(0.25, 0.6, dn) * smooth(0.02, 0.10, t)[:, None] * smooth(0.62, 0.42, t)[:, None]
    R = r[:, None] + groove
    V = np.stack([np.repeat(sp[:, 0:1], m_, 1), R * np.cos(th) * 0.95, sp[:, 2:3] + R * np.sin(th) * np.where(np.sin(th) < 0, 1.12, 0.80)], -1)
    belly = np.clip(-np.sin(th) * 1.7 - 0.10, 0, 1)[None] * np.clip(1.25 - t[:, None] * 1.4, 0, 1)
    skin = misty("whale", rough=0.42, coat=0.4, coat_rough=0.15); sp_ = skin.noise(skin.where(), scale=9, detail=6)
    skin.set(color=skin.mix(skin.attr("belly"), skin.ramp(sp_, [(0.35, (0.055, 0.050, 0.17)), (0.62, (0.12, 0.13, 0.34))]), (0.72, 0.70, 0.86)))
    bring(T, "whale", mesh("whale", V.reshape(-1, 3), grid_quads(n_, m_, wrap=True), belly=belly), skin)
    f = lambda *l: clay([limb(list(l), [0.055, 0.075, 0.018], 20, 14)], 0.014, 5)
    for g in (-1, 1):
        bring(T, "fluke", f((-0.97, 0.01 * g, 0.185), (-1.20, 0.24 * g, 0.330), (-1.30, 0.54 * g, 0.285)), skin); bring(T, "fin", f((0.38, 0.26 * g, -0.10), (0.12, 0.48 * g, -0.30), (-0.16, 0.60 * g, -0.42)), skin)
        bring(T, "eye", ball(0.024, 16, 10), dark, (0.70, 0.268 * g, 0.020)); bring(T, "white", ball(0.030, 16, 10), white, (0.70, 0.258 * g, 0.020))
        bring(T, "smile", tube(spline([(1.02, 0.03 * g, -0.03), (0.88, 0.200 * g, -0.075), (0.70, 0.288 * g, -0.075), (0.58, 0.318 * g, -0.03)], 24), 0.007, 8), dark)
    # people live there. They have never been told that it is a whale
    r_ = np.random.RandomState(5)
    turf = misty("turf", color=(0.10, 0.30, 0.16), rough=0.9)
    bring(T, "turf", ball(1.0, 60, 30), turf, (0.02, 0, 0.215), size=(0.62, 0.215, 0.085))
    for i, (x, y, h, k) in enumerate(((-0.40, 0.02, 0.13, 0), (-0.27, -0.09, 0.11, 2), (-0.24, 0.09, 0.15, 4), (-0.10, 0.0, 0.17, 6), (0.04, -0.10, 0.12, 1), (0.08, 0.09, 0.14, 0), (0.22, -0.02, 0.13, 2), (0.33, 0.07, 0.10, 4), (0.35, -0.08, 0.11, 6))):
        z = 0.268 + 0.03 * (1 - (x / 0.6) ** 2); w = 0.095
        H = T @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(r_.uniform(-0.3, 0.3), 4, "Z")
        bring(H, "wall", slab(w, w * 0.9, h, 0.004), SH[k] if k != 6 else white)
        bring(H, "roof", mesh("roof", [(-0.056, -0.052, h), (0.056, -0.052, h), (0.056, 0.052, h), (-0.056, 0.052, h), (-0.056, 0, h + 0.062), (0.056, 0, h + 0.062)], [(0, 1, 5, 4), (2, 3, 4, 5), (0, 4, 3), (1, 2, 5)], smooth=False), SH[4] if k != 4 else SH[3])
        for wx in (-0.022, 0.022):
            for wz in ((0.5,) if h < 0.12 else (0.34, 0.68)): bring(H, "pane", slab(0.018, 0.004, 0.024, 0.0), glowing, (wx, -w * 0.45 - 0.002, h * wz), group="lamps")
    bring(T, "tower", lathe([(0.052, 0.0), (0.036, 0.30), (0.046, 0.305), (0.046, 0.32), (0.030, 0.322), (0.030, 0.365), (0.040, 0.368), (0.002, 0.41)], 30), white, (-0.02, 0.10, 0.27)); bring(T, "light", ball(0.026, 14, 9), glowing, (-0.02, 0.10, 0.612), size=1.15, group="lamps")
    for q in ((-0.2, -0.45, 0.55), (0.2, -0.45, 0.52)): point(tuple(T @ Vector(q)), 0.035 * T.median_scale ** 2, (1, 1, 1), 0.1, "lamps")


def leaves_(P, Nrm, size, seed):
    r = np.random.RandomState(seed); n_ = len(P)
    d = Nrm + r.normal(0, 0.5, (n_, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    t = np.cross(d, r.normal(0, 1, (n_, 3))); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9; b = np.cross(d, t); z = (size * r.uniform(0.6, 1.3, n_))[:, None]
    q = lambda u, v, w: P + b * u * z + t * v * z + d * w * z
    V = np.stack([q(0, 0, 0), q(0.42, 0.34, 0.10), q(1.0, 0, -0.06), q(0.42, -0.34, 0.10)], 1).reshape(-1, 3)
    return mesh("leaves", V, np.arange(n_)[:, None] * 4 + np.array([[0, 1, 2, 3]]), hue=np.repeat(r.uniform(0, 1, n_), 4))


def rock(seed, flat=0.0):
    """a piece of ground, and what was under it"""
    n_, m_ = 90, 140; t = np.linspace(0, 1, n_); th = np.linspace(0, TAU, m_, endpoint=False)
    T_, A = np.meshgrid(t, th, indexing="ij")
    prof = np.interp(T_, [0, 0.10, 0.20, 0.45, 0.75, 1.0], [0.0, 0.86, 1.0, 0.70, 0.30, 0.02]); zz = np.interp(T_, [0, 0.10, 0.20, 0.45, 0.75, 1.0], [0.05, 0.035, -0.02, -0.40, -0.86, -1.25])
    k = 1 + (0.20 * fbm(np.cos(A) * 1.6 + seed, np.sin(A) * 1.6, zz * 1.5, 5) - 0.16 * np.abs(perlin(np.cos(A) * 5 + seed, np.sin(A) * 5, zz * 4))) * smooth(0.05, 0.3, T_)
    return mesh("rock", np.stack([np.cos(A) * prof * k, np.sin(A) * prof * k, zz + 0.05 * fbm(np.cos(A) * prof * 3, np.sin(A) * prof * 3, seed, 3)], -1).reshape(-1, 3), grid_quads(n_, m_, wrap=True), top=smooth(0.24, 0.12, T_))


stone = misty("stone", rough=0.9); o = stone.where(); ns = stone.noise(o, scale=3.5, detail=8, rough=0.6)
stone.set(color=stone.mix(stone.attr("top"), stone.ramp(ns, [(0.3, (0.10, 0.065, 0.13)), (0.7, (0.30, 0.20, 0.30))]), (0.12, 0.32, 0.17)), normal=stone.bump(ns, 0.7, 0.05))
grass = misty("grass", rough=0.7); grass.set(color=grass.ramp(grass.attr("hue"), [(0.0, (0.05, 0.22, 0.12)), (0.75, (0.16, 0.46, 0.22)), (0.88, (0.95, 0.42, 0.75)), (1.0, (1.0, 0.86, 0.95))]))


def door(T):
    """it is open. There is nothing behind it but light"""
    r = np.random.RandomState(8)
    bring(T, "rock", rock(2.0), stone, size=(1.35, 1.0, 1.1))
    a = r.uniform(0, TAU, 1500); q = np.sqrt(r.uniform(0, 1, 1500)); P = np.stack([np.cos(a) * q * 1.18, np.sin(a) * q * 0.86, np.full(1500, 0.05)], -1); P = P[~((np.abs(P[:, 0]) < 0.30) & (P[:, 1] < 0.10))]
    bring(T, "grass", leaves_(P, np.tile([0, -0.5, 1.0], (len(P), 1)), 0.10, 3), grass)
    F = T @ Matrix.Translation((0, 0.12, 0.03))
    bring(F, "frame", join([(slab(0.10, 0.18, 1.90, 0.015), Matrix.Translation((-0.48, 0, 0))), (slab(0.10, 0.18, 1.90, 0.015), Matrix.Translation((0.48, 0, 0))), (slab(1.10, 0.22, 0.12, 0.02), Matrix.Translation((0, 0, 1.88))), (slab(1.20, 0.26, 0.05, 0.015), Matrix.Translation((0, 0, 1.99)))]), white)
    bring(F, "light", slab(0.86, 0.01, 1.86, 0.0), glowing, (0, 0.05, 0.0), group="lamps")
    Dn = F @ Matrix.Translation((0.43, -0.08, 0.01)) @ Matrix.Rotation(1.02, 4, "Z")
    bring(Dn, "leaf", slab(0.84, 0.055, 1.84, 0.012), SH[0], (-0.42, 0, 0))
    for z_, h_ in ((0.14, 0.62), (0.94, 0.72)):
        for g in (-1, 1): bring(Dn, "panel", slab(0.27, 0.075, h_, 0.02), SH[0], (-0.42 + 0.19 * g, 0, z_))
    bring(Dn, "knob", ball(0.038, 18, 12), brass, (-0.76, -0.06, 0.90))
    for i in range(5): bring(T, "step", slab(0.86 - 0.02 * i, 0.30, 0.10, 0.02), white, (0.02 * i, -0.42 - 0.29 * i, 0.0 - 0.115 * i))
    p = F @ Vector((0, -0.55, 1.05)); area(tuple(p), tuple(F @ Vector((0, -3, 0.1))), 0.75, 60, (1, 1, 1), "lamps")
    bring(T, "mail", join([(slab(0.05, 0.05, 0.72, 0.005), Matrix()), (slab(0.17, 0.30, 0.16, 0.03), Matrix.Translation((0, 0, 0.70)))]), SH[1], (0.92, -0.28, 0.02), (0, 0, 0.35))


def boat(T):
    """nobody has ever caught one"""
    n_, m_ = 60, 26; t = np.linspace(-1, 1, n_); a = np.linspace(-math.pi / 2, math.pi / 2, m_)
    wd = 0.44 * (1 - np.abs(t) ** 2.4) + 0.012
    hull = lambda k: np.stack([np.repeat(t[:, None] * 1.15 * k, m_, 1), wd[:, None] * np.sin(a) * k, -0.36 * k * np.cos(a) ** 0.7 * (1 - 0.35 * np.abs(t[:, None]) ** 3) + 0.17 * np.abs(t[:, None]) ** 2.4 + 0.0], -1).reshape(-1, 3)
    bring(T, "hull", mesh("hull", hull(1.0), grid_quads(n_, m_)), SH[5]); bring(T, "in", mesh("hull", hull(0.95), grid_quads(n_, m_)), wood, (0, 0, 0.012))
    for g in (-1, 1): bring(T, "edge", tube(np.stack([t * 1.15, wd * g, 0.17 * np.abs(t) ** 2.4 + 0.006], -1), 0.022, 10), white)
    for x in (-0.45, 0.30): bring(T, "seat", slab(0.20, 0.74, 0.035, 0.01), wood, (x, 0, -0.05))
    person(T @ Matrix.Translation((-0.42, 0, -0.52)) @ Matrix.Rotation(1.25, 4, "Z"), sit(hands=((-0.08, -0.40, 0.72), (0.10, -0.34, 0.66)), high=0.50, feet=((-0.12, -0.42, 0.14), (0.12, -0.44, 0.14)), nod=-0.15, turn=0.1), bp, dict(skin=SK[2], shirt=SH[2], legs=SH[3], hair=hairs, shoe=dark), 0.95, 0.8, "plaits")
    a0, a1 = Vector((-0.10, -0.05, 0.12)), Vector((1.55, -0.40, 1.15))
    bring(T, "rod", tube(spline([tuple(a0), tuple((a0 + a1) / 2 + Vector((0, 0, 0.14))), tuple(a1)], 24), np.linspace(0.018, 0.006, 24), 8), wood)
    bring(T, "line", tube(spline([tuple(a1), (1.58, -0.42, 0.4), (1.60, -0.44, -0.30)], 20), 0.0045, 5), white)
    st = []
    for i in range(10): q = i * math.pi / 5; rr = 0.16 if i % 2 == 0 else 0.072; st.append((rr * math.sin(q), 0, rr * math.cos(q)))
    bring(T, "star", mesh("star", st + [(0, -0.05, 0), (0, 0.05, 0)], [(i, (i + 1) % 10, 10) for i in range(10)] + [((i + 1) % 10, i, 11) for i in range(10)], smooth=False), glowing, (1.60, -0.44, -0.42), (0, 0.2, 0), group="lamps"); point(tuple(T @ Vector((1.55, -0.75, -0.40))), 5, (1, 1, 1), 0.05, "lamps")
    # a cat has come along. It is here for the fish
    C_ = T @ Matrix.Translation((0.62, 0.02, -0.02)) @ Matrix.Rotation(-1.1, 4, "Z")
    bring(C_, "cat", clay([egg((0, 0.04, 0.13), (0.085, 0.105, 0.140)), egg((0, -0.02, 0.31), (0.075, 0.072, 0.068)), limb([(-0.035, -0.06, 0.16), (-0.04, -0.09, 0.02)], [0.030, 0.028]), limb([(0.035, -0.06, 0.16), (0.04, -0.09, 0.02)], [0.030, 0.028]), limb([(0.0, 0.13, 0.04), (0.13, 0.17, 0.06), (0.17, 0.10, 0.20), (0.13, 0.08, 0.30)], [0.026, 0.024, 0.022, 0.018])] + [limb([(0.045 * g, -0.015, 0.355), (0.052 * g, -0.012, 0.415)], [0.028, 0.004]) for g in (-1, 1)], 0.010, 3), dark)


def fish(T, c):
    bring(T, "fish", clay([egg((0, 0, 0), (0.125, 0.050, 0.074)), egg((0.06, 0, 0.0), (0.070, 0.046, 0.058))], 0.010, 3), SH[c])
    for g in (-1, 0, 1): bring(T, "tail", ball(1.0, 16, 9), SH[(c + 2) % 5], (-0.185, 0.02 * g, 0.045 * g), (0, 0.7 * g, 0.3 * g), (0.100, 0.007, 0.034))
    bring(T, "fin", ball(1.0, 14, 8), SH[2], (0.0, 0, 0.082), (0, -0.4, 0), (0.060, 0.006, 0.032))
    for g in (-1, 1): bring(T, "eye", ball(0.014, 10, 7), dark, (0.092, 0.036 * g, 0.018))


def stairs(T, turns=3.6, high=26):
    n_ = 120; r_ = 2.0
    for i in range(n_):
        a = i / n_ * turns * TAU; z_ = i / n_ * high
        bring(T, "step", slab(1.7, 0.62, 0.12, 0.02), white, (math.cos(a) * r_, math.sin(a) * r_, z_), (0, 0, a))
    a = np.linspace(0, turns * TAU, 400)
    for rr in (1.2, 2.8): bring(T, "hand", tube(np.stack([np.cos(a) * rr, np.sin(a) * rr, a / (turns * TAU) * high + 0.95], -1), 0.055, 8), brass)


if not tall:
    bed(Matrix.Translation(at(0.150, 0.655, 11.5)) @ Matrix.Rotation(-0.42, 4, "Z") @ Matrix.Rotation(-0.06, 4, "Y") @ Matrix.Scale(0.92, 4))
    whale(Matrix.Translation(at(0.855, 0.125, 26)) @ Matrix.Rotation(-0.42, 4, "Z") @ Matrix.Rotation(-0.10, 4, "Y") @ Matrix.Scale(3.6, 4))
    door(Matrix.Translation(at(0.872, 0.800, 11.5)) @ Matrix.Rotation(-0.30, 4, "Z") @ Matrix.Scale(0.98, 4))
    boat(Matrix.Translation(at(0.733, 0.520, 8.8)) @ Matrix.Rotation(0.30, 4, "Z") @ Matrix.Rotation(0.05, 4, "Y") @ Matrix.Scale(0.42, 4))
    stairs(Matrix.Translation(at(0.292, 0.56, 62)), 3.4, 25)
    school = [(0.338, 0.120), (0.362, 0.085), (0.330, 0.185), (0.705, 0.205), (0.735, 0.245), (0.722, 0.300), (0.752, 0.330), (0.045, 0.900), (0.070, 0.945)]
else:
    bed(Matrix.Translation(at(0.085, 0.330, 19)) @ Matrix.Rotation(-0.30, 4, "Z") @ Matrix.Scale(0.62, 4))
    whale(Matrix.Translation(at(0.150, 0.075, 26)) @ Matrix.Rotation(-0.30, 4, "Z") @ Matrix.Rotation(-0.10, 4, "Y") @ Matrix.Scale(1.9, 4))
    door(Matrix.Translation(at(0.930, 0.400, 19)) @ Matrix.Rotation(-0.35, 4, "Z") @ Matrix.Scale(0.62, 4))
    boat(Matrix.Translation(at(0.070, 0.560, 12)) @ Matrix.Rotation(0.30, 4, "Z") @ Matrix.Scale(0.45, 4))
    stairs(Matrix.Translation(at(0.965, 0.40, 70)), 3.4, 22)
    school = [(0.90, 0.250), (0.935, 0.275), (0.885, 0.295), (0.08, 0.200), (0.045, 0.225)]
for i, (u, v) in enumerate(school): fish(Matrix.Translation(at(u, v, 9 + (i * 3) % 5)) @ Matrix.Rotation(math.pi * (u < 0.5) + D.uniform(-0.6, 0.6), 4, "Z") @ Matrix.Rotation(D.uniform(-0.3, 0.3), 4, "Y") @ Matrix.Scale(1.35 if not tall else 0.9, 4), (4, 4, 0, 4, 2)[i % 5])
shoot(OUT, SIZE, N, groups=("moonlit", "lamps"), numbers=("mist",), bounces=6, clear=True)
