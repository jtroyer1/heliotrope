"""The yes-man of SYCOPHANCY, as a thing on the table: a bust on a brass foot that runs along a
slot, with the face the whole audience wears, two white gloves on springs, and a hat.

    yes_man.py out.bin        (then tools/parts/pack.gd makes it into meshes the game can load)

He is modelled here because a lapel is a lapel. One unit is one unit of the table: the ball is 0.54.
Every vertex carries its colour, how much light gets to it, how glossy it is and whether it is metal.
"""
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "worlds"))
from studio import *
from mask import grin, hand, smooth
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt

fresh(5)
#         colour (linear), gloss, metal
GILT = ((0.95, 0.60, 0.22), 1.6, 1.0)
CLOTH = ((0.020, 0.012, 0.022), 0.35, 0.0)
SATIN = ((0.030, 0.018, 0.034), 1.5, 0.0)
SHIRT = ((0.80, 0.76, 0.70), 0.35, 0.0)
SILK = ((0.62, 0.02, 0.05), 1.5, 0.0)
GLOVE = ((0.93, 0.91, 0.88), 0.25, 0.0)
CHINA = ((0.94, 0.90, 0.83), 2.3, 0.0)
STEEL = ((0.72, 0.74, 0.78), 1.6, 1.0)
parts = {}


def add(part, me, look, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, spots=None):
    """me, looking like that, in this place"""
    m = Matrix.Translation(Vector(at)) @ Euler(turn).to_matrix().to_4x4() @ (Matrix.Diagonal((*size, 1)) if isinstance(size, tuple) else Matrix.Scale(size, 4))
    q = me.copy(); q.transform(m)
    # whichever way round it was made: out is out
    q.calc_loop_triangles()
    a = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get("co", a); a = a.reshape(-1, 3); a = a - a.mean(0)
    i = np.empty(len(q.loop_triangles) * 3, np.int32); q.loop_triangles.foreach_get("vertices", i); i = i.reshape(-1, 3)
    if np.sum(a[i[:, 0]] * np.cross(a[i[:, 1]], a[i[:, 2]])) < 0: q.flip_normals()
    q.calc_loop_triangles()
    co = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    tri = np.empty(len(q.loop_triangles) * 3, np.int32); q.loop_triangles.foreach_get("vertices", tri)
    lp = np.empty(len(q.loop_triangles) * 3, np.int32); q.loop_triangles.foreach_get("loops", lp)
    nn = np.empty(len(q.loops) * 3, np.float32); q.corner_normals.foreach_get("vector", nn); nn = nn.reshape(-1, 3)[lp]
    key = np.concatenate([tri[:, None], np.round(nn * 50).astype(np.int32)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v, n = co[tri[first]], nn[first]
    col = np.tile(np.array(look[0], np.float32), (len(v), 1)); gl = np.full(len(v), look[1], np.float32); mt = np.full(len(v), look[2], np.float32)
    # where on the mask a point is: its eyes and its mouth are drawn there by the shader, as sharp as they come
    at_ = np.full((len(v), 2), -9.0, np.float32) if spots is None else spots(tri[first]).astype(np.float32)
    parts.setdefault(part, []).append((v, n, inv.reshape(-1, 3), col, gl, mt, at_))
    bpy.data.meshes.remove(q)


# ---------------------------------------------------------------- the foot he runs on
def turned(profile, around, knurl=0, deep=0.0, zone=(0, 0)):
    pr = np.asarray(profile, float); th = np.linspace(0, TAU, around, endpoint=False)
    r = pr[:, 0:1] * (1 + (deep * np.abs(np.cos(th * knurl / 2)) ** 0.7 * ((pr[:, 1:2] >= zone[0]) & (pr[:, 1:2] <= zone[1])) if knurl else 0))
    v = np.stack([r * np.cos(th), r * np.sin(th), np.broadcast_to(pr[:, 1:2], r.shape if r.ndim > 1 and r.shape[1] > 1 else (len(pr), around))], -1)
    return mesh("turned", v.reshape(-1, 3), grid_quads(len(pr), around, wrap=True)[:, ::-1])

foot = [(0.05, 0.022), (0.395, 0.022), (0.415, 0.030), (0.42, 0.045), (0.42, 0.078), (0.41, 0.092), (0.385, 0.098), (0.375, 0.099), (0.372, 0.108), (0.36, 0.114), (0.30, 0.118),
        (0.245, 0.126), (0.19, 0.146), (0.145, 0.176), (0.112, 0.21), (0.092, 0.25), (0.084, 0.29), (0.10, 0.300), (0.106, 0.312), (0.10, 0.324), (0.080, 0.330), (0.070, 0.36), (0.066, 0.40), (0.001, 0.40)]
add("base", turned(foot, 120, 40, 0.035, (0.040, 0.082)), GILT)
add("base", turned([(0.055, -0.34), (0.055, 0.03)], 20), STEEL)

# ------------------------------------------------------------ and the evening he is dressed for
def chest():
    nz, na = 40, 72
    ctrl = [(0.105, 0.34), (0.145, 0.355), (0.185, 0.40), (0.205, 0.46), (0.232, 0.53), (0.262, 0.60), (0.268, 0.66), (0.235, 0.715), (0.165, 0.750), (0.105, 0.770), (0.085, 0.79), (0.082, 0.83)]
    pr = smooth_profile(ctrl, nz); th = np.linspace(0, TAU, na, endpoint=False)
    broad = 1 + 0.36 * smooth(0.50, 0.64, pr[:, 1]) * smooth(0.80, 0.70, pr[:, 1])
    x = pr[:, 0:1] * np.cos(th) * broad[:, None]
    y = pr[:, 0:1] * np.sin(th) * 0.86
    # he sticks it out
    y -= 0.045 * np.exp(-((pr[:, 1:2] - 0.62) / 0.11) ** 2) * np.maximum(-np.sin(th), 0)
    v = np.stack([x, y, np.broadcast_to(pr[:, 1:2], x.shape)], -1)
    return mesh("chest", v.reshape(-1, 3), grid_quads(nz, na, wrap=True)[:, ::-1])

CHEST = chest()
add("body", CHEST, CLOTH)
_v = [v.co.copy() for v in CHEST.vertices]
skin = BVHTree.FromPolygons(_v, [tuple(p.vertices) for p in CHEST.polygons])

def applique(outline, lift, thick, look, puff=0.0, step=0.024):
    """a piece of cloth, cut out flat and laid on the front of him"""
    o = np.asarray(outline, float); edge = []
    for a, b in zip(o, np.roll(o, -1, 0)):
        k = max(int(np.linalg.norm(b - a) / step), 1); edge += [a + (b - a) * i / k for i in range(k)]
    edge = np.array(edge); lo, hi = edge.min(0), edge.max(0)
    g = np.stack(np.meshgrid(np.arange(lo[0], hi[0], step), np.arange(lo[1], hi[1], step)), -1).reshape(-1, 2)
    def inside(p):
        a, b = edge, np.roll(edge, -1, 0); c = np.zeros(len(p), bool)
        for q, r in zip(a, b):
            hit = ((q[1] > p[:, 1]) != (r[1] > p[:, 1])) & (p[:, 0] < (r[0] - q[0]) * (p[:, 1] - q[1]) / (r[1] - q[1] + 1e-12) + q[0]); c ^= hit
        return c
    far = lambda p: np.min(np.linalg.norm(p[:, None] - edge[None], axis=2), 1)
    g = g[inside(g)]; g = g[far(g) > step * 0.55] if len(g) else g
    pts = [Vector(p) for p in np.vstack([edge, g])]; n = len(edge)
    v2, _, f2, *_ = delaunay_2d_cdt(pts, [], [list(range(n))], 1, 1e-6)
    v2 = np.array([tuple(p) for p in v2]); d = np.minimum(far(v2) / 0.05, 1.0)
    top, low = [], []
    for (x, z), q in zip(v2, d):
        at, nn, *_ = skin.ray_cast(Vector((x, -2, z)), Vector((0, 1, 0)))
        if at is None: at, nn = Vector((x, 0, z)), Vector((0, -1, 0))
        if nn.y > 0: nn = -nn
        top.append(at + nn * (lift + thick + puff * math.sqrt(q * (2 - q)))); low.append(at + nn * (lift - 0.02))
    m = len(top); F = [tuple(f) for f in f2]
    rim = [(i, (i + 1) % n, (i + 1) % n + m, i + m) for i in range(n)]
    me = mesh("cloth", np.array([tuple(p) for p in top + low]), F + rim, smooth=True)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.9: e.smooth = False
    bm.to_mesh(me); bm.free()
    add("body", me, look)

applique([(0.0, 0.425), (0.040, 0.50), (0.080, 0.60), (0.108, 0.705), (0.082, 0.748), (0.0, 0.757), (-0.082, 0.748), (-0.108, 0.705), (-0.080, 0.60), (-0.040, 0.50)], 0.002, 0.004, SHIRT)
for s in (1, -1):
    applique([(s * x, z) for x, z in [(0.006, 0.405), (0.052, 0.47), (0.098, 0.545), (0.150, 0.612), (0.196, 0.640), (0.166, 0.668), (0.182, 0.692), (0.138, 0.735), (0.098, 0.752), (0.096, 0.705), (0.066, 0.60), (0.032, 0.51)]], 0.008, 0.008, SATIN, 0.006)
    # a handkerchief, in case somebody is moved
applique([(0.176, 0.590), (0.232, 0.598), (0.226, 0.622), (0.214, 0.650), (0.204, 0.628), (0.192, 0.655), (0.182, 0.625)], 0.010, 0.006, SILK, 0.006)
for z in (0.50, 0.565, 0.63):
    at, nn, *_ = skin.ray_cast(Vector((0, -2, z)), Vector((0, 1, 0)))
    add("body", ball(0.0135, 16, 10), GILT, at + Vector((0, -0.012, 0)))

def bow():
    """two lumps of silk and a knot"""
    nu, nv = 30, 22; u = np.linspace(-1, 1, nu); th = np.linspace(0, TAU, nv, endpoint=False)
    a = np.abs(u); half = (0.030 + 0.060 * smooth(0.10, 0.85, a)) * np.sqrt(np.clip(1 - np.clip((a - 0.86) / 0.14, 0, 1) ** 2, 0, 1)) + 1e-4
    deep = (0.028 + 0.016 * np.sin(np.clip(a, 0, 1) * math.pi)) * np.sqrt(np.clip(1 - np.clip((a - 0.86) / 0.14, 0, 1) ** 2, 0, 1)) + 1e-4
    fold = 1 + 0.16 * np.cos(th * 3) * smooth(0.9, 0.2, a)[:, None]
    v = np.stack([np.broadcast_to(u[:, None] * 0.155, (nu, nv)), deep[:, None] * np.cos(th) * fold, half[:, None] * np.sin(th) * fold], -1)
    return mesh("bow", v.reshape(-1, 3), grid_quads(nu, nv, wrap=True))

add("body", bow(), SILK, (0, -0.150, 0.738), (0.25, 0, 0))
add("body", ball(1.0, 20, 14), SILK, (0, -0.176, 0.735), (0.25, 0, 0), (0.030, 0.026, 0.036))
add("body", turned([(0.092, 0.0), (0.104, 0.004), (0.106, 0.05), (0.098, 0.062), (0.080, 0.060)], 48), SHIRT, (0, 0, 0.752))

# ------------------------------------------------------------------------- the face
HEAD, Z = 0.335, 1.215
MASK = grin(64, 104)
flat = np.empty(len(MASK.vertices) * 3, np.float32); MASK.vertices.foreach_get("co", flat); flat = flat.reshape(-1, 3)[:, [0, 2]]
add("head", MASK, CHINA, (0, -0.03, Z), size=HEAD, spots=lambda src: flat[src])
t = np.linspace(0, TAU, 81); chin = 1 - 0.20 * smooth(0.1, 1.0, -np.sin(t))
add("head", tube(np.stack([np.cos(t) * chin, np.full(81, 0.03), np.sin(t) * 1.30], -1) * HEAD, 0.021, 10, cap=False), GILT, (0, -0.03, Z))
add("head", ball(1.0, 32, 20), CLOTH, (0, 0.075, Z + 0.005), size=(HEAD * 0.93, HEAD * 0.70, HEAD * 1.24))

# -------------------------------------------------------------------------- the hat
hat = [(0.001, 0.0), (0.262, 0.0), (0.285, 0.006), (0.292, 0.018), (0.286, 0.028), (0.262, 0.030), (0.215, 0.026), (0.196, 0.032), (0.188, 0.050), (0.184, 0.12), (0.188, 0.20), (0.200, 0.262), (0.206, 0.285), (0.203, 0.298), (0.190, 0.304), (0.15, 0.300), (0.001, 0.296)]
def brim(profile, around, curl):
    pr = np.asarray(profile, float); th = np.linspace(0, TAU, around, endpoint=False)
    x, y = pr[:, 0:1] * np.cos(th), pr[:, 0:1] * np.sin(th) * 1.06
    z = pr[:, 1:2] + curl * smooth(0.20, 0.29, pr[:, 0:1]) * np.cos(th) ** 2 * (pr[:, 1:2] < 0.04)
    return mesh("hat", np.stack([x, y, z], -1).reshape(-1, 3), grid_quads(len(pr), around, wrap=True)[:, ::-1])
add("hat", brim(hat, 72, 0.050), SATIN)
add("hat", turned([(0.186, 0.040), (0.196, 0.044), (0.1935, 0.066), (0.1925, 0.088), (0.196, 0.092), (0.187, 0.096)], 72), SILK, size=(1, 1.06, 1))
add("hat", ball(0.02, 18, 12), GILT, (0.0, -0.212, 0.068), size=(1, 0.5, 1))

# ------------------------------------------------------------------------ the gloves
HAND = hand(0.062)
CUFF = turned([(0.052, -0.022), (0.070, -0.020), (0.074, 0.0), (0.070, 0.022), (0.052, 0.024)], 36)
def helix(r, turns, l, wire):
    a = np.linspace(0, TAU * turns, int(turns * 14)); x = np.linspace(0, l, len(a))
    return tube(np.stack([x, r * np.cos(a), r * np.sin(a)], -1), wire, 5)
for name, s in (("arm_r", 1), ("arm_l", -1)):
    add(name, ball(0.052, 24, 14), GILT)
    add(name, tube([(0, 0, 0), (s * 0.15, 0, 0), (s * 0.30, 0, 0)], 0.016, 12), STEEL)
    c = helix(0.036, 8, 0.24, 0.0085)
    add(name, c, STEEL, (s * 0.045, 0, 0), size=(s * 1.0, 1.0, 1.0) if s < 0 else 1.0)
    add(name, CUFF, GILT, (s * 0.315, 0, 0), (0, math.pi / 2 * s, 0))
    # held up, with the palm to whoever is playing
    add(name, HAND, GLOVE, (s * 0.355, -0.01, 0.055), (0.0, s * 0.42, 0.0), (-0.34 * s, 0.34, 0.34))

# ----------------------------------------------------- how much light gets into the corners
rnd = np.random.RandomState(4)
def shade(v, n, tree, rays=72, reach=0.45):
    d = rnd.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
    out = np.empty(len(v), np.float32)
    for i in range(len(v)):
        w = d * np.sign(d @ n[i])[:, None]; w = w + n[i]; w /= np.linalg.norm(w, axis=1)[:, None]
        o = Vector(v[i] + n[i] * 0.004); hit = 0.0
        for q in w:
            at = tree.ray_cast(o, Vector(q), reach)
            if at[0] is not None: hit += 1 - 0.6 * at[3] / reach
        out[i] = 1 - hit / rays
    return out

PLACE = {"base": (0, 0, 0), "body": (0, 0, 0), "head": (0, 0, 0), "hat": (0, -0.012, Z + 0.392), "arm_r": (0.300, -0.01, 0.655), "arm_l": (-0.300, -0.01, 0.655)}
whole = {}
for k, bits in parts.items():
    v = np.concatenate([b[0] for b in bits]); n = np.concatenate([b[1] for b in bits]); at = 0; f = []
    for b in bits: f.append(b[2] + at); at += len(b[0])
    whole[k] = [v, n, np.concatenate(f), np.concatenate([b[3] for b in bits]), np.concatenate([b[4] for b in bits]), np.concatenate([b[5] for b in bits]), np.concatenate([b[6] for b in bits])]
def tree_of(names):
    V, F, at = [], [], 0
    for k in names:
        v = whole[k][0] + np.array(PLACE[k]); V.append(v); F.append(whole[k][2] + at); at += len(v)
    return BVHTree.FromPolygons([tuple(p) for p in np.concatenate(V)], [tuple(int(x) for x in t) for t in np.concatenate(F)])
still = tree_of(["base", "body", "head"])
import struct
o = open(sys.argv[1], "wb"); o.write(struct.pack("<I", len(whole)))
turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], -1).astype("<f4").tobytes()       # up is up, over there too
for k, (v, n, f, c, g, m, q) in whole.items():
    ao = shade(v + np.array(PLACE[k]), n, still if k in ("base", "body", "head") else tree_of([k]))
    name = k.encode(); x, y, z = PLACE[k]
    o.write(struct.pack("<I", len(name)) + name + struct.pack("<3f", x, z, -y) + struct.pack("<II", len(v), f.size))
    o.write(turn(v) + turn(n) + np.concatenate([c, ao[:, None]], 1).astype("<f4").tobytes() + np.stack([g, m], -1).astype("<f4").tobytes() + q.astype("<f4").tobytes() + f[:, ::-1].astype("<i4").tobytes())
    print("%-6s %5d points %5d triangles, light %.2f .. %.2f" % (k, len(v), len(f), ao.min(), ao.max()))
o.close()
