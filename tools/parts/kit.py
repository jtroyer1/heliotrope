"""What everything that is modelled for the table has in common. One unit is one unit of the table:
the ball is 0.54 across. Every vertex carries its colour, how much light gets to it, how glossy it
is and whether it is metal.

    from kit import *                 a look is ((red, green, blue) linear, gloss, metal)
    add("head", ball(0.3), CHINA)     part by part; whatever moves by itself is a part
    save("out.bin", {"head": (0, 0, 1)})       tools/parts/pack.gd makes meshes of that
"""
import math, os, struct, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "worlds"))
from studio import *
from mask import smooth
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

GILT = ((0.95, 0.60, 0.22), 1.6, 1.0)
STEEL = ((0.72, 0.74, 0.78), 1.6, 1.0)
parts = {}


def add(part, me, look, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, paint=None, normals=None, closed=True, uv2=None):
    """me, looking like that, in this place. paint: a colour for every vertex (or a function of
    where they are and which way they look); normals: which way each is to look, if not its own"""
    m = Matrix.Translation(Vector(at)) @ Euler(turn).to_matrix().to_4x4() @ (Matrix.Diagonal((*size, 1)) if isinstance(size, tuple) else Matrix.Scale(size, 4))
    q = me.copy(); q.transform(m); q.calc_loop_triangles()
    a = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get("co", a); a = a.reshape(-1, 3); a = a - a.mean(0)
    i = np.empty(len(q.loop_triangles) * 3, np.int32); q.loop_triangles.foreach_get("vertices", i); i = i.reshape(-1, 3)
    # whichever way round it was made: out is out
    if closed and np.sum(a[i[:, 0]] * np.cross(a[i[:, 1]], a[i[:, 2]])) < 0: q.flip_normals(); q.calc_loop_triangles()
    co = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    tri = np.empty(len(q.loop_triangles) * 3, np.int32); q.loop_triangles.foreach_get("vertices", tri)
    lp = np.empty(len(q.loop_triangles) * 3, np.int32); q.loop_triangles.foreach_get("loops", lp)
    if normals is None: nn = np.empty(len(q.loops) * 3, np.float32); q.corner_normals.foreach_get("vector", nn); nn = nn.reshape(-1, 3)[lp]
    else: nn = (np.asarray(normals, np.float32) @ np.array(m.to_3x3().inverted_safe()))[tri]; nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
    key = np.concatenate([tri[:, None], np.round(nn * 50).astype(np.int32)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v, n = co[tri[first]], nn[first]
    if paint is None: col = np.tile(np.array(look[0], np.float32), (len(v), 1))
    else: col = np.asarray(paint(v, n) if callable(paint) else np.asarray(paint)[tri[first]], np.float32)
    gl = np.full(len(v), look[1], np.float32); mt = np.full(len(v), look[2], np.float32)
    at_ = np.full((len(v), 2), -9.0, np.float32) if uv2 is None else np.asarray(uv2)[tri[first]].astype(np.float32)
    parts.setdefault(part, []).append((v, n, inv.reshape(-1, 3), col, gl, mt, at_))
    bpy.data.meshes.remove(q)


def turned(profile, around, knurl=0, deep=0.0, zone=(0, 0)):
    pr = np.asarray(profile, float); th = np.linspace(0, TAU, around, endpoint=False)
    r = pr[:, 0:1] * (1 + (deep * np.abs(np.cos(th * knurl / 2)) ** 0.7 * ((pr[:, 1:2] >= zone[0]) & (pr[:, 1:2] <= zone[1])) if knurl else 0))
    v = np.stack([r * np.cos(th), r * np.sin(th), np.broadcast_to(pr[:, 1:2], r.shape if r.ndim > 1 and r.shape[1] > 1 else (len(pr), around))], -1)
    return mesh("turned", v.reshape(-1, 3), grid_quads(len(pr), around, wrap=True)[:, ::-1])


def blades(P, up, high, wide, seed, lean=0.35):
    """grass: thin things with three sides and a point, so that there is no wrong side to see them from"""
    r = np.random.RandomState(seed); n_ = len(P); a = r.uniform(0, TAU, n_); h = high * r.uniform(0.55, 1.25, n_)
    d = np.stack([np.cos(a), np.sin(a), np.zeros(n_)], 1) * (lean * r.uniform(0.2, 1.0, n_))[:, None] + up
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    V = np.empty((n_, 4, 3)); b = r.uniform(0, TAU, n_)
    for k in range(3): V[:, k] = P + np.stack([np.cos(b + k * TAU / 3), np.sin(b + k * TAU / 3), np.zeros(n_)], 1) * wide
    V[:, 3] = P + d * h[:, None]
    f = np.array([[0, 1, 3], [1, 2, 3], [2, 0, 3]]); F = (np.arange(n_)[:, None, None] * 4 + f[None]).reshape(-1, 3)
    return mesh("blades", V.reshape(-1, 3), F.tolist(), smooth=True), V.reshape(-1, 3)


def petals(P, out, size, seed, wild=0.5):
    """leaves and blossom. Two sides each, and all of them look away from the middle of their cloud:
    that is what makes it a cloud"""
    r = np.random.RandomState(seed); n_ = len(P)
    d = out + r.normal(0, wild, (n_, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    t = np.cross(d, r.normal(0, 1, (n_, 3))); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9; b = np.cross(d, t); z = (size * r.uniform(0.6, 1.3, n_))[:, None]
    q = lambda u, v, w: P + b * u * z + t * v * z + d * w * z
    V = np.stack([q(-0.5, 0, 0), q(0.0, 0.40, 0.10), q(0.5, 0, -0.05), q(0.0, -0.40, 0.10)], 1).reshape(-1, 3)
    F = np.arange(n_)[:, None] * 4 + np.array([[0, 1, 2, 3]])
    both = np.concatenate([V, V]); N = np.repeat(out, 4, 0) * 0.8 + np.repeat(d, 4, 0) * 0.2
    return mesh("petals", both, np.concatenate([F, F[:, ::-1] + len(V)]), smooth=True), np.concatenate([N, N])


rnd = np.random.RandomState(4)
def shade(v, n, tree, rays=72, reach=0.45):
    """how much light gets into the corners"""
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


def save(path, place={}, together=(), rays=72, reach=0.45):
    """place: the point each part turns about. together: parts that stand in each other's light"""
    whole = {}
    for k, bits in parts.items():
        v = np.concatenate([b[0] for b in bits]); n = np.concatenate([b[1] for b in bits]); at = 0; f = []
        for b in bits: f.append(b[2] + at); at += len(b[0])
        whole[k] = [v, n, np.concatenate(f)] + [np.concatenate([b[j] for b in bits]) for j in (3, 4, 5, 6)]
    here = lambda k: np.array(place.get(k, (0, 0, 0)), float)
    def tree_of(names):
        V, F, at = [], [], 0
        for k in names: v = whole[k][0] + here(k); V.append(v); F.append(whole[k][2] + at); at += len(v)
        return BVHTree.FromPolygons([tuple(p) for p in np.concatenate(V)], [tuple(int(x) for x in t) for t in np.concatenate(F)])
    still = tree_of(together) if together else None
    turn = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], -1).astype("<f4").tobytes()       # up is up, over there too
    with open(path, "wb") as o:
        o.write(struct.pack("<I", len(whole)))
        for k, (v, n, f, c, g, m, q) in whole.items():
            ao = shade(v + here(k), n, still if k in together else tree_of([k]), rays, reach)
            name = k.encode(); x, y, z = here(k)
            o.write(struct.pack("<I", len(name)) + name + struct.pack("<3f", x, z, -y) + struct.pack("<II", len(v), f.size))
            o.write(turn(v) + turn(n) + np.concatenate([c, ao[:, None]], 1).astype("<f4").tobytes() + np.stack([g, m], -1).astype("<f4").tobytes() + q.astype("<f4").tobytes() + f[:, ::-1].astype("<i4").tobytes())
            print("%-6s %5d points %5d triangles, light %.2f .. %.2f" % (k, len(v), len(f), ao.min(), ao.max()))
