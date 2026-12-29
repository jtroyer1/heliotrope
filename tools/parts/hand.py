"""The hand that gives your ball away (src/palm.gd). It is the kind that people who draw have standing
on a shelf: turned out of wood, with brass where it bends, and it can hold any pose for ever. Whoever
made this one has let a small sun into the palm.

    python tools/parts/hand.py hand.bin        then pack.gd

It lies on its back here: the fingers go along y, and the palm looks up.
"""
from kit import *
from people import clay, limb, egg

WOOD = ((0.62, 0.34, 0.14), 1.05, 0.0)
END = ((0.40, 0.19, 0.07), 0.8, 0.0)
D = np.random.RandomState(3)


def grain(seed, along=1.0):
    """light wood, dark wood, and always lengthways"""
    def f(v, n):
        g = fbm(v[:, 0] * 7.0 + seed * 3.1, v[:, 1] * 0.9 * along, v[:, 2] * 7.0, 3, 0.55)
        r = np.sin((v[:, 0] * 1.0 + v[:, 2] * 1.6 + 0.10 * g) * 46.0 + seed) * 0.5 + 0.5
        k = np.clip(0.62 + 0.42 * g + 0.20 * r, 0, 1)[:, None]
        return np.array([0.36, 0.165, 0.055]) * (1 - k) + np.array([0.74, 0.43, 0.185]) * k
    return f


def bone(length, r0, r1, seed, tip=False, seg=20):
    """one piece of a finger: a little thicker in the middle, and rounded off where it meets the next"""
    n = 15; t = np.linspace(0, 1, n); y0, y1 = 0.035, length - (0.035 if not tip else 0.0)
    r = (r0 * (1 - t) + r1 * t) * (0.86 + 0.17 * np.sin(math.pi * np.clip(t * 0.94 + 0.03, 0, 1)) ** 0.8)
    pr = [(0.004, y0 - 0.020)] + [(r[0] * math.sin(a), y0 + 0.020 - 0.040 * math.cos(a)) for a in np.linspace(0.45, 1.45, 4)] + [(q, y0 + 0.02 + (y1 - y0 - 0.02) * x) for q, x in zip(r[1:-1], t[1:-1])]
    if tip: pr = pr[:-3] + [(r1 * 0.98 * math.cos(a), y1 - r1 * 0.95 + r1 * 0.95 * math.sin(a)) for a in np.linspace(0.05, 1.50, 7)] + [(0.003, y1)]
    else: pr += [(r[-1] * math.cos(a), y1 - 0.010 + 0.030 * math.sin(a)) for a in np.linspace(0.1, 1.4, 4)] + [(0.004, y1 + 0.02)]
    me = lathe([(x, z) for x, z in pr], seg); me.transform(Matrix.Rotation(-math.pi / 2, 4, "X"))          # along y
    # fingers are not round: flatter on the inside
    c = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", c); c = c.reshape(-1, 3); c[:, 2] = np.where(c[:, 2] > 0, c[:, 2] * 0.86, c[:, 2] * 0.96); me.vertices.foreach_set("co", c.ravel()); me.update()
    return me


def pin(r):
    """the brass it turns on"""
    w = r + 0.012
    me = lathe([(0.002, -w - 0.016), (r * 0.30, -w - 0.012), (r * 0.40, -w), (r * 0.40, w), (r * 0.30, w + 0.012), (0.002, w + 0.016)], 16); me.transform(Matrix.Rotation(math.pi / 2, 4, "Y")); return me


# ------------------------------------------------------------------------------------ the palm
palm = clay([egg((0, 0.52, -0.02), (0.475, 0.55, 0.150)), egg((0, 0.20, -0.01), (0.385, 0.24, 0.165)), egg((0.285, 0.36, 0.055), (0.165, 0.32, 0.150), (0, 0, -0.28)),
             egg((-0.335, 0.40, 0.035), (0.130, 0.36, 0.130), (0, 0, 0.08)), egg((0.02, 0.91, 0.015), (0.470, 0.115, 0.118)), (limb([(0, -0.12, -0.01), (0, 0.16, -0.01)], [0.235, 0.30], 12, 24), Matrix())], 0.021, 6)
add("palm", palm, WOOD, paint=grain(1, 0.8))
add("palm", lathe([(0.20, 0), (0.275, 0.0), (0.292, 0.03), (0.292, 0.085), (0.275, 0.115), (0.20, 0.115)], 40), GILT, at=(0, -0.06, -0.01), turn=(math.pi / 2, 0, 0))
add("palm", lathe([(0.19, 0), (0.225, 0.02), (0.205, 0.30), (0.235, 0.62), (0.235, 2.2)], 36), WOOD, at=(0, -0.17, -0.01), turn=(math.pi / 2, 0, 0), paint=grain(4, 1.0))
for y in (-0.44, -0.86): add("palm", lathe([(0.21, 0), (0.262, 0.0), (0.270, 0.03), (0.262, 0.06), (0.21, 0.06)], 36), GILT, at=(0, y, -0.01), turn=(math.pi / 2, 0, 0))
# a small sun, where the ball will be
tree = BVHTree.FromPolygons([tuple(v.co) for v in palm.vertices], [tuple(p.vertices) for p in palm.polygons])
def top(x, y): h = tree.ray_cast(Vector((x, y, 2)), Vector((0, 0, -1))); return h[0].z if h[0] else 0.0
z0 = top(0, 0.56)
SUN = ((1.0, 0.62, 0.16), 1.5, 1.0)
add("sun", lathe([(0.002, 0.030), (0.06, 0.028), (0.092, 0.016), (0.100, 0.0), (0.096, -0.02)], 30), SUN, at=(0, 0.56, z0 + 0.004))
for k in range(13):
    a = k * TAU / 13; V = []
    for t, w in ((0.115, 0.012), (0.150, 0.026), (0.190, 0.020), (0.232, 0.002)):
        for g, h in ((-1, 0.004), (0, 0.016), (1, 0.004)):
            x, y = t * math.cos(a) - g * w * math.sin(a), t * math.sin(a) + g * w * math.cos(a); V.append((x, 0.56 + y, top(x, 0.56 + y) + h))
    add("sun", mesh("ray", V, grid_quads(4, 3)), SUN, closed=False, normals=[(0, 0, 1)] * len(V))

# ------------------------------------------------------------------------------------ the fingers
place = {"palm": (0, 0, 0), "sun": (0, 0, 0)}
FINGERS = [((0.352, 0.965, 0.0), -0.085, (0.375, 0.265, 0.215), 0.122), ((0.120, 1.005, 0.0), -0.022, (0.420, 0.295, 0.235), 0.126), ((-0.118, 0.985, 0.0), 0.045, (0.390, 0.275, 0.225), 0.120), ((-0.345, 0.900, 0.0), 0.135, (0.305, 0.215, 0.185), 0.104)]
for f, (at, splay, long_, r) in enumerate(FINGERS):
    p = np.array(at, float); d = np.array([-math.sin(splay), math.cos(splay), 0])
    for j, l in enumerate(long_):
        q = r * (1 - 0.095 * j); me = bone(l, q, q * 0.92, f * 3 + j, j == 2); me.transform(Matrix.Rotation(splay, 4, "Z")); name = "f%d%d" % (f, j)
        add(name, me, WOOD, paint=grain(10 + f * 3 + j)); add(name, pin(q * 0.92), GILT, turn=(0, 0, splay)); place[name] = tuple(p); p = p + d * l
# .. and the thumb, which goes its own way
p = np.array((0.400, 0.300, 0.075)); a, b = -0.86, 0.34; M = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(b, 4, "X"); d = np.array(M @ Vector((0, 1, 0)))
for j, (l, r) in enumerate(((0.345, 0.142), (0.285, 0.126), (0.235, 0.112))):
    me = bone(l, r, r * 0.92, 40 + j, j == 2); me.transform(M); add("t%d" % j, me, WOOD, paint=grain(30 + j)); pn = pin(r * 0.88); pn.transform(M); add("t%d" % j, pn, GILT); place["t%d" % j] = tuple(p); p = p + d * l
save(sys.argv[1], place, together=tuple(place), rays=56, reach=0.30)
