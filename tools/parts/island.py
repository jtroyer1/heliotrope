"""DREAM: a piece of ground that has come loose, and hangs over the table. There is room on it for a
table of its own (the wire, the two small flippers and what is painted on the wood are made by the
game, src/isle.gd). What is modelled here is the ground, what grows on it, and what is underneath.

    island.py out.bin

The middle of its round end is at nought, and nought is as high as the wood is."""
from kit import *

fresh(11)
R = 2.35
# ---------------------------------------------------------------- the edge of the wood
arc = [(math.cos(a) * (R + 0.10), math.sin(a) * (R + 0.10)) for a in np.radians(np.linspace(-35, 215, 90))]
low = [(1.62, -1.92), (1.30, -2.30), (1.12, -2.58), (0.80, -2.78), (0.40, -2.84), (0.0, -2.85)]
EDGE = np.array([(-x, y) for x, y in low[:-1]] + low + arc)
EDGE = EDGE[np.argsort(np.arctan2(EDGE[:, 1] + 0.2, EDGE[:, 0]))]
MID = np.array([0.0, -0.2])
def reach(a):
    """how far the wood goes that way, from the middle"""
    A = np.arctan2(EDGE[:, 1] - MID[1], EDGE[:, 0]); r = np.hypot(EDGE[:, 0], EDGE[:, 1] - MID[1]); o = np.argsort(A); A, r = A[o], r[o]
    return np.interp((a + math.pi) % TAU - math.pi, np.concatenate([A - TAU, A, A + TAU]), np.tile(r, 3))

# -------------------------------------------------------------------------- the ground
def margin(a):
    """a strip of meadow round the wood: narrow in front, and wide at the back where the tree is"""
    return 0.24 + 0.30 * np.clip(np.sin(a), 0, 1) ** 1.5 + 0.05 * np.sin(a * 5 + 1) + 0.05 * np.sin(a * 11 + 2)

def ground():
    nt, na = 62, 144; t = np.linspace(0, 1, nt); a = np.linspace(-math.pi, math.pi, na, endpoint=False); T_, A = np.meshgrid(t, a, indexing="ij")
    K = [0, 0.05, 0.14, 0.19, 0.24, 0.34, 0.48, 0.62, 0.76, 0.88, 1.0]
    out = np.interp(T_, K, [0, 0, 1, 1.03, 1.0, 0.88, 0.66, 0.44, 0.24, 0.10, 0.0]); z = np.interp(T_, K, [-0.10, -0.08, -0.06, -0.14, -0.30, -0.62, -1.06, -1.52, -2.02, -2.42, -2.62])
    r0 = reach(A); r1 = r0 + margin(A)
    r = np.where(T_ < 0.05, r0 * 0.82, np.where(T_ < 0.14, r0 * 0.82 + (r1 - r0 * 0.82) * (T_ - 0.05) / 0.09, r1 * out))
    ca, sa = np.cos(A), np.sin(A); deep = smooth(0.14, 0.30, T_)
    # layers, cracks that run down, and lumps
    lump = 0.30 * fbm(ca * 1.7 + 3, sa * 1.7, z * 0.9, 5); crack = -0.34 * np.exp(-(np.abs(perlin(ca * 4.2 + 9, sa * 4.2, z * 0.55)) * 7.0) ** 1.2); bed = 0.10 * np.abs(np.sin(z * 9.0 + 2.4 * fbm(ca * 2, sa * 2, z, 3)))
    r = r * (1 + deep * (lump + crack * 0.55 + bed)); z = z + deep * 0.22 * fbm(ca * 3 + 5, sa * 3, r, 4) - 0.55 * smooth(0.45, 1.0, T_) * np.abs(fbm(ca * 5 + 1, sa * 5, 2.0, 3)) + (1 - deep) * (T_ > 0.05) * 0.05 * fbm(ca * r * 2.2, sa * r * 2.2, 1.0, 3)
    return mesh("ground", np.stack([ca * r, sa * r + MID[1], z], -1).reshape(-1, 3), grid_quads(nt, na, wrap=True))

def earth(v, n):
    up = smooth(0.35, 0.75, n[:, 2]) * smooth(-0.42, -0.16, v[:, 2])
    s = 0.5 + 0.5 * np.sin(v[:, 2] * 15 + 3.0 * fbm(v[:, 0] * 1.2, v[:, 1] * 1.2, v[:, 2], 3)); k = smooth(-0.35, 0.35, fbm(v[:, 0] * 3, v[:, 1] * 3, v[:, 2] * 3, 4))
    deep = smooth(-0.3, -2.4, v[:, 2])
    stone = np.array([0.105, 0.066, 0.110])[None] * (1 - s[:, None]) + np.array([0.30, 0.20, 0.27])[None] * s[:, None]
    stone = stone * (0.55 + 0.7 * k[:, None]) * (1 - 0.35 * deep[:, None]) + np.array([0.02, 0.03, 0.10])[None] * deep[:, None]
    grass = np.array([0.060, 0.200, 0.085])[None] * (0.6 + 0.8 * k[:, None])
    soil = np.array([0.075, 0.040, 0.030])[None]; b = smooth(-0.62, -0.30, v[:, 2])[:, None] * 0.8
    stone = stone * (1 - b) + soil * b
    return stone * (1 - up[:, None]) + grass * up[:, None]

G = ground(); add("rock", G, ((0, 0, 0), 0.25, 0.0), paint=earth)
under = BVHTree.FromPolygons([v.co.copy() for v in G.vertices], [tuple(p.vertices) for p in G.polygons])
def sit_on(x, y, up=2.0):
    at = under.ray_cast(Vector((x, y, up)), Vector((0, 0, -1))); return at[0].z if at[0] is not None else -0.1

r = np.random.RandomState(2)
# ------------------------------------------------------------------------- the meadow
n_ = 4300; a = r.uniform(-math.pi, math.pi, n_); w = margin(a); k = r.uniform(0.06, 1.03, n_) ** 0.8
q = reach(a) + 0.03 + w * k; P = np.stack([np.cos(a) * q, np.sin(a) * q + MID[1], np.zeros(n_)], 1)
P[:, 2] = [sit_on(x, y) for x, y, _ in P]; P = P[P[:, 2] > -0.35]
edge_ = (np.hypot(P[:, 0], P[:, 1] - MID[1]) - reach(np.arctan2(P[:, 1] - MID[1], P[:, 0]))) / margin(np.arctan2(P[:, 1] - MID[1], P[:, 0]))
out = np.stack([P[:, 0], P[:, 1], np.zeros(len(P))], 1); out /= np.linalg.norm(out, axis=1, keepdims=True)
# (short near the wood, so that it hides nothing; over the edge it hangs down)
g, V = blades(P, np.array([0, 0, 1.0])[None] * (1 - 0.9 * smooth(0.75, 1.0, edge_))[:, None] + out * (0.9 * smooth(0.55, 1.0, edge_))[:, None], 0.05 + 0.15 * smooth(0.0, 0.6, edge_), 0.017, 5)
h = np.tile([0, 0, 0, 1.0], len(P)); hue = np.repeat(r.uniform(0, 1, len(P)), 4)
c = np.array([0.030, 0.115, 0.050])[None] * (1 - h[:, None]) + (np.array([0.18, 0.50, 0.17])[None] * (1 - hue[:, None]) + np.array([0.10, 0.52, 0.34])[None] * hue[:, None]) * h[:, None]
add("rock", g, ((0, 0, 0), 0.35, 0.0), paint=c, normals=np.repeat(np.array([[0, 0, 1.0]]) + out * 0.35, 4, 0), closed=False)
# flowers that are open at night
for i in range(52):
    a_ = r.uniform(-math.pi, math.pi); q_ = reach(a_) + 0.05 + margin(a_) * r.uniform(0.25, 0.92); x, y = math.cos(a_) * q_, math.sin(a_) * q_ + MID[1]; z = sit_on(x, y)
    if z < -0.3: continue
    s = r.uniform(0.045, 0.085); h_ = r.uniform(0.07, 0.17); col = [(0.95, 0.90, 1.0), (1.0, 0.50, 0.82), (0.62, 0.60, 1.0), (1.0, 0.86, 0.50)][r.randint(4)]
    th = np.linspace(0, TAU, 6)[:-1] + r.uniform(0, 1); F = [ball(1.0, 7, 4)]
    for t in th: add("rock", F[0], (col, 0.6, 0.0), (x + math.cos(t) * s * 0.62, y + math.sin(t) * s * 0.62, z + h_ + 0.012), (0, 0, t), (s * 0.60, s * 0.36, s * 0.16))
    add("rock", F[0], ((1.0, 0.62, 0.10), 0.8, 0.0), (x, y, z + h_ + 0.018), (0, 0, 0), (s * 0.30, s * 0.30, s * 0.26))
    add("rock", tube([(x, y, z - 0.02), (x + 0.01, y, z + h_ * 0.5), (x, y, z + h_)], 0.008, 5), ((0.05, 0.22, 0.09), 0.3, 0.0))

# ---------------------------------------------------------------------------- the tree
tx, ty = -2.02, 1.98; tz = sit_on(tx, ty)
trunk = spline([(tx, ty, tz - 0.12), (tx + 0.03, ty, tz + 0.18), (tx - 0.10, ty + 0.04, tz + 0.52), (tx + 0.08, ty + 0.02, tz + 0.86), (tx + 0.02, ty + 0.05, tz + 1.16)], 40)
bark = ((0.17, 0.085, 0.075), 0.3, 0.0); wd = np.interp(np.linspace(0, 1, 40), [0, 0.10, 0.4, 1], [0.190, 0.105, 0.080, 0.040])
add("tree", tube(trunk, wd, 14, lambda s, t, r: 0.10 * np.sin(t * 5 + s * 3)), bark)
for i, (b0, to) in enumerate([(18, (-0.62, -0.10, 0.78)), (24, (0.58, 0.05, 1.02)), (30, (-0.30, 0.24, 1.36)), (34, (0.30, -0.10, 1.42)), (12, (0.46, 0.20, 0.62))]):
    p = trunk[b0]; e = np.array([tx, ty, tz]) + to; add("tree", tube(spline([p, p + (e - p) * 0.5 + np.array([0, 0, -0.05]), e], 14), np.linspace(0.045, 0.014, 14), 8), bark)
heads = [((-0.62, -0.10, 0.86), 0.40), ((0.58, 0.05, 1.10), 0.40), ((-0.26, 0.24, 1.42), 0.44), ((0.26, -0.08, 1.52), 0.42), ((0.46, 0.20, 0.72), 0.26), ((0.02, 0.02, 1.16), 0.42)]
for i, (at, s) in enumerate(heads):
    m = int(640 * (s / 0.42) ** 2); d = r.normal(size=(m, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); at = np.array(at) + (tx, ty, tz)
    b = at + d * np.array([1.0, 0.95, 0.74]) * s * (r.uniform(0.55, 1.05, m)[:, None]) * (1 + 0.18 * perlin(d[:, 0] * 3 + i, d[:, 1] * 3, d[:, 2] * 3))[:, None]
    p, N = petals(b, d, 0.105, 20 + i, 0.55); u = np.tile(np.repeat(r.uniform(0, 1, m), 4), 2); hi = np.tile(np.repeat(smooth(-0.5, 0.8, d[:, 2]), 4), 2)
    c = np.array([0.62, 0.13, 0.40])[None] * (1 - hi[:, None]) + np.array([1.0, 0.58, 0.80])[None] * hi[:, None]; c = c * (0.8 + 0.35 * u[:, None]); c[u > 0.93] = (1.0, 0.92, 0.96)
    add("tree", p, ((0, 0, 0), 0.35, 0.0), paint=np.clip(c, 0, 1), normals=N, closed=False)
# some of it has come down
P = np.stack([r.uniform(-2.9, -0.9, 70), r.uniform(1.0, 2.9, 70), np.zeros(70)], 1); P = P[np.hypot(P[:, 0], P[:, 1]) > R + 0.16]; P[:, 2] = [sit_on(x, y) + 0.07 for x, y, _ in P]; P = P[P[:, 2] > -0.2]
p, N = petals(P, np.tile([0, 0, 1.0], (len(P), 1)), 0.075, 40, 0.3); add("rock", p, ((1.0, 0.62, 0.82), 0.35, 0.0), normals=N, closed=False)

# ----------------------------------------------------------- a lamp, in case somebody comes home late
lx, ly = 2.10, 1.86; lz = sit_on(lx, ly)
add("rock", turned([(0.105, -0.05), (0.105, 0.03), (0.085, 0.05), (0.050, 0.075), (0.036, 0.13), (0.028, 0.20), (0.024, 0.62), (0.030, 0.64), (0.030, 0.66), (0.022, 0.68), (0.022, 0.82), (0.050, 0.86), (0.060, 0.875), (0.001, 0.876)], 24), ((0.035, 0.030, 0.045), 1.1, 0.0), (lx, ly, lz))
for k in range(4):
    t = k * TAU / 4 + 0.4; add("rock", tube([(lx + math.cos(t) * 0.055, ly + math.sin(t) * 0.055, lz + 0.87), (lx + math.cos(t) * 0.105, ly + math.sin(t) * 0.105, lz + 1.10)], 0.009, 6), ((0.035, 0.030, 0.045), 1.1, 0.0))
add("rock", turned([(0.125, 1.095), (0.135, 1.105), (0.120, 1.125), (0.060, 1.20), (0.022, 1.225), (0.022, 1.25), (0.030, 1.27), (0.001, 1.30)], 24), ((0.035, 0.030, 0.045), 1.1, 0.0), (lx, ly, lz))
add("lamp", ball(0.078, 24, 16), ((1.0, 0.80, 0.46), 0.8, 0.0), (lx, ly, lz + 0.98), size=(1, 1, 1.15))

# ------------------------------------------------------------- what the ground was grown over
def crystal(h_, w_, seed):
    s = np.random.RandomState(seed); t = np.linspace(0, TAU, 6, endpoint=False) + s.uniform(0, 1); R_ = w_ * s.uniform(0.85, 1.12, 6)
    V = [(math.cos(u) * q * k, math.sin(u) * q * k, z) for k, z in ((0.75, 0.0), (1.0, h_ * 0.32), (0.92, h_ * 0.74)) for u, q in zip(t, R_)] + [(w_ * 0.12, 0, h_), (0, 0, 0)]
    F = [(i + 6 * j, (i + 1) % 6 + 6 * j, (i + 1) % 6 + 6 * (j + 1), i + 6 * (j + 1)) for j in (0, 1) for i in range(6)] + [(12 + i, 12 + (i + 1) % 6, 18) for i in range(6)] + [((i + 1) % 6, i, 19) for i in range(6)]
    return mesh("gem", np.array(V), F, smooth=False)
P = [v.co.copy() for v in G.vertices]; Nn = [v.normal.copy() for v in G.vertices]
spots_ = [i for i in range(len(P)) if -1.9 < P[i].z < -0.55 and P[i].y < 0.8 and Nn[i].z < 0.25]
for c_ in range(9):
    i = spots_[r.randint(len(spots_))]; col = [(0.10, 0.80, 0.95), (0.95, 0.25, 0.75), (0.42, 0.36, 1.0)][c_ % 3]
    for k in range(5):
        d = (Nn[i] + Vector(r.normal(0, 0.42, 3)) + Vector((0, -0.25, -0.35))).normalized(); e = d.to_track_quat("Z", "Y").to_euler(); h_ = r.uniform(0.18, 0.46)
        add("gem", crystal(h_, h_ * 0.20, c_ * 7 + k), (col, 2.3, 0.0), P[i] - d * 0.05, tuple(e))
# roots
for i in range(13):
    a_ = r.uniform(-math.pi, 0.25) if i < 10 else r.uniform(0, math.pi); q_ = (reach(np.array([a_]))[0] + margin(np.array([a_]))[0]) * r.uniform(0.78, 0.98)
    p0 = np.array([math.cos(a_) * q_, math.sin(a_) * q_ + MID[1], -0.34]); l_ = r.uniform(0.5, 1.25); C = [p0]
    for k in range(1, 6): C.append(p0 + np.array([math.cos(a_) * -0.07 * k + r.uniform(-0.07, 0.07), math.sin(a_) * -0.05 * k + r.uniform(-0.07, 0.07), -l_ * k / 5]))
    add("rock", tube(spline(C, 26), np.linspace(0.030, 0.006, 26), 6), ((0.16, 0.090, 0.060), 0.3, 0.0))

# ------------------------------------------------------ and in the middle of the table, a toadstool
CAP = [(0.001, 0.500), (0.080, 0.494), (0.160, 0.468), (0.240, 0.410), (0.300, 0.330), (0.330, 0.250), (0.334, 0.205), (0.322, 0.178), (0.290, 0.172), (0.200, 0.196), (0.090, 0.206), (0.001, 0.206)]
add("bud", turned(smooth_profile(CAP, 44), 60), ((0.80, 0.045, 0.10), 1.9, 0.0))
add("bud", turned(smooth_profile([(0.150, 0.0), (0.140, 0.03), (0.105, 0.09), (0.098, 0.15), (0.108, 0.24)], 14), 32), ((0.90, 0.84, 0.74), 0.5, 0.0))
prof = np.array(smooth_profile(CAP, 200))
for i in range(17):
    k = int([14, 34, 58, 78][i % 4]); t = i * 2.399963; x, z = prof[k]; nx, nz = -(prof[k + 2] - prof[k - 2])[1], (prof[k + 2] - prof[k - 2])[0]; e = Vector((abs(nx) * math.cos(t), abs(nx) * math.sin(t), abs(nz))).normalized().to_track_quat("Z", "Y").to_euler()
    s = r.uniform(0.026, 0.050); add("bud", ball(1.0, 14, 8), ((0.97, 0.94, 0.88), 1.0, 0.0), (x * math.cos(t), x * math.sin(t), z), tuple(e), (s, s, 0.012))

save(sys.argv[1], {"tree": (0, 0, 0), "bud": (0, 0, 0)}, together=("rock", "gem"), rays=40, reach=0.7)
