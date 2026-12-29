"""HALLUCINATION. A house in which every wall is somebody's floor (after M. C. Escher, who was
always right about it). It was photographed twice from the same spot, and the second time a few
things are not as they were: a hand has too many fingers, the clock has thirteen hours, and the
way out is spelled some other way. The game changes them over while nobody is looking.

    stairs.py wide|tall|widewrong|tallwrong out.exr [width samples]
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *

WRONG = sys.argv[1].endswith("wrong")
sys.argv[1] = sys.argv[1].replace("wrong", "")
tall, OUT, SIZE, N = slate()
s = fresh(81)
R, H, L = (11.0, 7.6, 27.0) if not tall else (6.3, 7.6, 25.0)      # half as wide, half as high, and this deep


def on(wall, x, y, z=0.0, yaw=0.0):
    """a place on one of the floors: across, away from us, and up from there"""
    X, U, O = {"floor": ((1, 0, 0), (0, 0, 1), (0, 0, -H)), "ceiling": ((-1, 0, 0), (0, 0, -1), (0, 0, H)), "left": ((0, 0, -1), (1, 0, 0), (-R, 0, 0)),
               "right": ((0, 0, 1), (-1, 0, 0), (R, 0, 0)), "far": ((1, 0, 0), (0, -1, 0), (0, L, 0))}[wall]
    X, U = Vector(X), Vector(U); Y = U.cross(X)
    M = Matrix((X, Y, U)).transposed().to_4x4(); M.translation = Vector(O)
    return M @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z")


def bring(T, name, me, mat, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="key"):
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group)
    z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    return o


# --------------------------------------------------------------------- what it is built of
def edged(m, r=0.035, normal=None):
    """nothing here has an edge like a knife"""
    kw = dict(samples=4, Radius=r)
    if normal is not None: kw["Normal"] = normal
    return m.node("Bevel", **kw)


plaster = Mat("plaster", rough=0.85); o = plaster.where("Object"); n1 = plaster.noise(o, scale=0.7, detail=6, rough=0.6)
plaster.set(color=plaster.ramp(n1, [(0.30, (0.44, 0.43, 0.41)), (0.70, (0.66, 0.65, 0.62))]), normal=edged(plaster, 0.04, plaster.bump(plaster.noise(o, scale=14, detail=5), 0.10, 0.02)))
stone = Mat("stone", rough=0.55); o = stone.where("Object"); n1 = stone.noise(o, scale=1.8, detail=8, rough=0.65)
stone.set(color=stone.ramp(n1, [(0.30, (0.48, 0.47, 0.45)), (0.70, (0.80, 0.79, 0.76))]), normal=edged(stone, 0.045))
marble = Mat("marble", rough=0.28, sss=0.12, sss_radius=(0.5, 0.45, 0.4), sss_scale=0.08); o = marble.where("Object")
marble.set(color=marble.ramp(marble.node("TexNoise", Vector=o, Scale=1.6, Detail=9.0, Roughness=0.62, Distortion=1.6), [(0.44, (0.80, 0.78, 0.75)), (0.505, (0.40, 0.39, 0.39)), (0.54, (0.82, 0.80, 0.77))]))
brass = Mat("brass", color=(0.90, 0.66, 0.30), metal=1.0, rough=0.22)
dark = Mat("dark", color=(0.012, 0.012, 0.014), rough=0.35)
wood = Mat("wood", rough=0.4, coat=0.3); wood.set(color=wood.ramp(wood.noise(wood.stretch(wood.where(), (1, 1, 9)), scale=2.0, detail=6), [(0.3, (0.055, 0.032, 0.022)), (0.7, (0.16, 0.090, 0.055))]))
ivory = Mat("ivory", color=(0.62, 0.59, 0.54), rough=0.6, sheen=0.3); cloth = Mat("cloth", color=(0.30, 0.29, 0.28), rough=0.9, sheen=0.5); pale = Mat("pale", color=(0.86, 0.85, 0.82), rough=0.45)
lit = lambda n, p: Mat(n, color=(0, 0, 0), glow=(1, 1, 1), power=p)
beyond, tube_, panel = lit("beyond", 1.6), lit("tube", 14.0), lit("panel", 5.0)
tiles = Mat("tiles", rough=0.16); o = tiles.where("Object")
f_ = tiles.math("MULTIPLY", tiles.node("TexChecker", _out=1, Vector=o, Scale=0.5), 1.0)
tiles.set(color=tiles.mix(f_, tiles.ramp(tiles.noise(o, scale=0.9, detail=8, distort=1.2), [(0.42, (0.62, 0.61, 0.58)), (0.52, (0.80, 0.79, 0.76))]), (0.030, 0.031, 0.034)))

# what the others walk on is laid with something quieter: there is writing in front of it
quiet = Mat("quiet", rough=0.34); o = quiet.where("Object")
quiet.set(color=quiet.mix(quiet.node("TexChecker", _out=1, Vector=o, Scale=0.5), quiet.ramp(quiet.noise(o, scale=0.9, detail=8, distort=1.2), [(0.42, (0.30, 0.295, 0.285)), (0.52, (0.42, 0.415, 0.40))]), (0.105, 0.105, 0.110)))


def pierced(outline, holes=(), deep=0.5):
    """a flat thing with holes in it: its front is at y=0, its back at y=deep"""
    from mathutils.geometry import tessellate_polygon
    loops = [list(outline)] + [list(h) for h in holes]
    flat = [p for l in loops for p in l]; n = len(flat)
    V = [(x, 0, z) for x, z in flat] + [(x, deep, z) for x, z in flat]; F = []
    for a, b, c in tessellate_polygon([[Vector((x, z, 0)) for x, z in l] for l in loops]):
        (ax, az), (bx, bz), (cx, cz) = flat[a], flat[b], flat[c]
        if (bz - az) * (cx - ax) - (bx - ax) * (cz - az) > 0: b, c = c, b
        F += [(a, b, c), (a + n, c + n, b + n)]
    k = 0
    for l in loops:
        m = len(l)
        for i in range(m): F.append((k + i, k + (i + 1) % m, k + (i + 1) % m + n, k + i + n))
        k += m
    return mesh("pierced", V, F, smooth=False)


def arch(cx, z0, w, spring, n=34):
    a = np.linspace(math.pi, 0, n)
    return [(cx - w / 2, z0)] + [(cx + math.cos(q) * w / 2, z0 + spring + math.sin(q) * w / 2) for q in a] + [(cx + w / 2, z0)]


def flight(T, n, w=2.3, rise=0.36, run=0.46, rails=(True, True), thick=0.62):
    """so many steps, going away and up. Whoever comes from underneath sees another one"""
    pts = [(0, 0)]
    for i in range(n): pts += [(i * run, (i + 1) * rise), ((i + 1) * run, (i + 1) * rise)]
    pts += [(n * run, n * rise - thick), (run * 0.9, -0.0)]
    me = pierced(pts, (), w); me.transform(Matrix.Translation((-w / 2, 0, 0)) @ Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
    bring(T, "steps", me, stone)
    for g, on_ in zip((-1, 1), rails):
        if not on_: continue
        q = [(0, -0.05), (0, 1.10), (n * run, n * rise + 1.10 - rise * 0.2), (n * run, n * rise - thick - 0.10), (run * 0.9, -0.05)]
        me = pierced(q, (), 0.26); me.transform(Matrix.Translation((g * (w / 2 + 0.13) - 0.13, 0, 0)) @ Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
        bring(T, "side", me, plaster)
        a, b = np.array((g * (w / 2 + 0.13), -0.05, 1.20)), np.array((g * (w / 2 + 0.13), n * run + 0.05, n * rise + 1.20 - rise * 0.2))
        bring(T, "rail", tube([tuple(a), tuple((a + b) / 2), tuple(b)], 0.075, 14), brass)
    return T @ Matrix.Translation((0, n * run, n * rise))


def landing(T, sx, sy, walls="", thick=0.5):
    """a place to stop, and which sides of it have a wall (l, r, b)"""
    bring(T, "landing", slab(sx, sy, thick, 0.0), stone, (0, sy / 2, -thick))
    for c, at, d in (("l", (-sx / 2 - 0.13, sy / 2), (0.26, sy)), ("r", (sx / 2 + 0.13, sy / 2), (0.26, sy)), ("b", (0, sy + 0.13), (sx + 0.52, 0.26))):
        if c in walls: bring(T, "wall", slab(*d, 1.10 + thick, 0.0), plaster, (*at, -thick)); bring(T, "cap", slab(d[0] + 0.10, d[1] + 0.10, 0.12, 0.03), stone, (*at, 1.10))


def arcade(T, n, w=3.0, h=4.6, deep=0.9, light=beyond, hole=0.62):
    """arches in a row. There is light behind them, and nobody has asked where that is from"""
    W_ = n * w; hs = [arch((i - (n - 1) / 2) * w, 0.0, w * hole, h * 0.42) for i in range(n)]
    # (the holes go down to the floor, so they are bites out of the outline)
    out = [(-W_ / 2, 0)]
    for q in hs: out += q
    out += [(W_ / 2, 0), (W_ / 2, h), (-W_ / 2, h)]
    bring(T, "arcade", pierced(out, (), deep), plaster)
    bring(T, "cornice", slab(W_ + 0.2, deep + 0.30, 0.24, 0.04), stone, (0, deep / 2, h))
    for i in range(n + 1): bring(T, "foot", slab(w * (1 - hole) + 0.12 if 0 < i < n else w * (1 - hole) / 2 + 0.12, deep + 0.16, 0.34, 0.03), stone, ((i - n / 2) * w + (0 if 0 < i < n else (0.25 * w * (1 - hole)) * (1 if i == 0 else -1)), deep / 2, 0))
    if light: bring(T, "beyond", mesh("b", [(-W_ / 2, 0, 0), (W_ / 2, 0, 0), (W_ / 2, 0, h * 0.86), (-W_ / 2, 0, h * 0.86)], [(0, 1, 2, 3)], smooth=False), light, (0, deep + 1.4, 0), group="lamp")


def letters(t, size, deep=0.03, font="Jost.ttf", bold=0.022):
    c = bpy.data.curves.new("t", "FONT"); c.body = t; c.font = bpy.data.fonts.load(typeface(font)); c.size = size; c.extrude = deep; c.align_x, c.align_y = "CENTER", "CENTER"
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    # a thin letter that has been written a few times over is a bold one
    if bold > 0: me = join([(me, Matrix.Translation((math.cos(a) * size * bold, math.sin(a) * size * bold, 0.0004 * k))) for k, a in enumerate(np.linspace(0, TAU, 13)[:-1])])
    me.transform(Matrix.Rotation(math.pi / 2, 4, "X"))                       # upright, and looking at us
    return me


# ------------------------------------------------------------------------------- the things
def way_out(T, word, wrong, arrow=1):
    """EXIT. Or something like it"""
    bring(T, "box", slab(2.5, 0.24, 0.96, 0.05), dark, (0, 0.13, -0.48))
    bring(T, "panel", slab(2.34, 0.02, 0.80, 0.0), panel, (0, 0.0, -0.40), group="lamp")
    bring(T, "word", letters(wrong if WRONG else word, 0.74, 0.012), dark, (-0.20 * arrow, -0.03, 0.02))
    g = arrow * (-1 if WRONG else 1)
    bring(T, "arrow", mesh("arrow", [(-0.20, 0, -0.045), (0.02, 0, -0.045), (0.02, 0, -0.15), (0.22, 0, 0.0), (0.02, 0, 0.15), (0.02, 0, 0.045), (-0.20, 0, 0.045)], [(0, 1, 2, 3, 4, 5, 6)], smooth=False), dark, (0.88 * arrow, -0.032, 0.0), size=(g, 1, 1))
    for x in (-0.9, 0.9): bring(T, "chain", tube([(x, 0.13, 0.45), (x, 0.13, 1.4), (x, 0.13, 2.6)], 0.022, 8), brass)


def clock(T, r=1.7):
    """it has never been wrong. It says so itself"""
    bring(T, "rim", lathe(smooth_profile([(r * 1.10, 0.0), (r * 1.14, 0.12), (r * 1.08, 0.26), (r * 0.99, 0.24), (r * 0.98, 0.10)], 30), 120), brass, turn=(math.pi / 2, 0, 0))
    bring(T, "face", lathe([(0.001, 0.10), (r, 0.10)], 90), pale, turn=(math.pi / 2, 0, 0))
    hours = [str(i) for i in range(1, 13)] if not WRONG else ["1", "2", "4", "4", "5", "8", "7", "7", "9", "01", "11", "12", "13"]
    n = len(hours)
    for i, t in enumerate(hours):
        a = TAU * (i + 1) / n
        bring(T, "hour", letters(t, r * 0.32, 0.01, "Limelight.ttf", 0.0), dark, (math.sin(a) * r * 0.78, -0.12, math.cos(a) * r * 0.78), (0, a * (1.0 if WRONG and i % 3 == 0 else 0.0), 0))
    for i in range(60 if not WRONG else 71):
        a = TAU * i / (60 if not WRONG else 71); bring(T, "tick", slab(0.022, 0.01, 0.08, 0.0), dark, (math.sin(a) * r * 0.945, -0.115, math.cos(a) * r * 0.945), (0, a, 0))
    for a, l, w in ([(-1.047, 0.50, 0.090), (1.047, 0.74, 0.060)] if not WRONG else [(-1.047, 0.50, 0.090), (1.047, 0.74, 0.060), (2.75, 0.62, 0.070)]):
        bring(T, "arm", mesh("arm", [(-w, 0, -0.16), (w, 0, -0.16), (w * 1.2, 0, l * r * 0.62), (0, 0, l * r), (-w * 1.2, 0, l * r * 0.62)], [(0, 1, 2, 3, 4)], smooth=False), dark, (0, -0.16, 0), (0, a, 0))
    bring(T, "pin", ball(0.10, 24, 12), brass, (0, -0.16, 0))


def giving_hand(fingers=4, voxel=0.028):
    """an open hand, its palm toward us. (How many fingers it has is a matter of opinion)"""
    wide_ = 0.42 + 0.062 * (fingers - 4)
    p = [egg((0, 0.02, 0.02), (wide_, 0.150, 0.50)), egg((0, 0.0, -0.32), (wide_ * 0.84, 0.165, 0.26)), egg((0.25, -0.08, -0.17), (0.17, 0.150, 0.33), (0, -0.40, 0)), egg((-wide_ * 0.68, -0.05, -0.14), (0.14, 0.130, 0.36)),
         egg((0, -0.015, 0.34), (wide_ * 0.98, 0.135, 0.13))]
    xs = np.linspace(wide_ - 0.115, -wide_ + 0.105, fingers)
    for i, x in enumerate(xs):
        q = i / (fingers - 1); long_ = 0.90 - 0.24 * abs(q - 0.36) ** 1.2 * 1.7 - 0.16 * q ** 3; z0 = 0.40 - 0.10 * q ** 2; r = (0.112 if fingers <= 4 else 0.098) * (1 - 0.10 * q)
        sp = (0.5 - q) * 0.34; c = 0.06 + 0.10 * q
        P = [(x, 0.0, z0 - 0.12), (x + sp * 0.30, -0.02, z0 + long_ * 0.30), (x + sp * 0.62, -0.02 - c * 0.6, z0 + long_ * 0.64), (x + sp * 0.86, -0.03 - c * 1.7, z0 + long_)]
        p.append((limb(P, [r * 1.08, r * 0.98, r * 1.08, r * 0.92, r * 0.98, r * 0.86, r * 0.64], 34, 18), Matrix()))
        p.append(egg(P[-1], (r * 0.66, r * 0.60, r * 0.66)))
    p += [(limb([(0.22, -0.06, -0.30), (0.45, -0.13, -0.06), (0.62, -0.20, 0.20), (0.70, -0.24, 0.44)], [0.150, 0.150, 0.125, 0.132, 0.112, 0.070], 34, 18), Matrix()), egg((0.70, -0.24, 0.44), (0.074, 0.066, 0.074))]
    p.append((limb([(0, 0.03, -0.30), (0, 0.05, -0.75), (0, 0.06, -1.30)], [0.235, 0.215, 0.245], 26, 26), Matrix.Diagonal((1.12, 0.86, 1, 1))))
    return clay(p, voxel, 5)


def statue(T, size):
    bring(T, "plinth", join([(slab(1.7, 1.7, 0.30, 0.04), Matrix()), (slab(1.35, 1.35, 1.30, 0.03), Matrix.Translation((0, 0, 0.30))), (slab(1.6, 1.6, 0.20, 0.05), Matrix.Translation((0, 0, 1.60)))]), stone, size=size)
    bring(T, "hand", giving_hand(6 if WRONG else 4), marble, (0, 0, (1.80 + 1.52) * size), (0.0, 0, -0.18), size=1.25 * size)
    bring(T, "cuff", lathe(smooth_profile([(0.42, 0.0), (0.46, 0.10), (0.36, 0.22), (0.33, 0.34)], 24), 48), brass, (0, 0.05 * size, 1.80 * size), size=size)


def tea(T):
    """a table for one. It is set for whoever comes"""
    n = 5 if WRONG else 4
    bring(T, "top", lathe(smooth_profile([(0.001, 1.60), (1.10, 1.60), (1.16, 1.655), (1.10, 1.71), (0.001, 1.71)], 40), 90), wood)
    for i in range(n):
        a = TAU * (i + 0.5) / n + 0.3; c_, s_ = math.cos(a), math.sin(a)
        bring(T, "leg", tube(spline([(c_ * 0.62, s_ * 0.62, 1.62), (c_ * 0.86, s_ * 0.86, 1.15), (c_ * 0.62, s_ * 0.62, 0.45), (c_ * 0.88, s_ * 0.88, 0.02)], 30), np.interp(np.linspace(0, 1, 30), [0, 0.35, 0.8, 1], [0.085, 0.075, 0.045, 0.085]), 14), wood)
    P = T @ Matrix.Translation((-0.10, 0, 1.71)) @ Matrix.Rotation(-0.2, 4, "Z")
    bring(P, "pot", lathe(smooth_profile([(0.001, 0.0), (0.24, 0.0), (0.27, 0.05), (0.45, 0.26), (0.47, 0.44), (0.33, 0.66), (0.22, 0.70), (0.24, 0.73), (0.20, 0.79), (0.06, 0.86), (0.045, 0.90), (0.075, 0.95), (0.001, 1.01)], 70), 72), marble)
    spout = lambda g: tube(spline([(0.38 * g, 0, 0.24), (0.64 * g, 0, 0.30), (0.74 * g, 0, 0.54), (0.92 * g, 0, 0.74)], 28), np.interp(np.linspace(0, 1, 28), [0, 0.5, 1], [0.13, 0.075, 0.058]), 18)
    bring(P, "spout", spout(1), marble)
    if WRONG: bring(P, "spout", spout(-1), marble)
    else: bring(P, "ear", tube(spline([(-0.40, 0, 0.58), (-0.70, 0, 0.62), (-0.76, 0, 0.36), (-0.44, 0, 0.20)], 28), 0.050, 14), marble)
    for x, y in ((0.62, -0.55), (-0.62, -0.62)):
        C = T @ Matrix.Translation((x, y, 1.71))
        bring(C, "saucer", lathe(smooth_profile([(0.001, 0.02), (0.16, 0.02), (0.27, 0.07), (0.28, 0.085), (0.16, 0.045), (0.001, 0.045)], 30), 48), marble)
        bring(C, "cup", lathe(smooth_profile([(0.001, 0.05), (0.08, 0.05), (0.16, 0.16), (0.185, 0.29), (0.172, 0.29), (0.14, 0.16), (0.001, 0.085)], 30), 48), marble)
        bring(C, "ear", tube(spline([(0.17, 0, 0.25), (0.27, 0, 0.24), (0.26, 0, 0.15), (0.15, 0, 0.13)], 16), 0.020, 10), marble)


def someone(T, pose, size=1.55, wear="robe", two=0):
    put_ = lambda P, n_, me, mt, p=(0, 0, 0), turn=(0, 0, 0), size=1.0: bring(P, n_, me, mt, p, turn, size)
    m = dict(skin=ivory, shirt=cloth, legs=cloth, hair=ivory, shoe=dark)
    P = person(T, pose, put_, m, size, hair=None, wear=wear)
    if two:                                                                  # it remembers that there was a head
        for g in ((0.17, -0.17), (-0.17,))[two - 1]:
            q = np.array(pose["head"]) + np.array([g, 0.02, 0.0])
            bring(P, "face", clay([egg((0, 0, 0), (0.086, 0.104, 0.118)), egg((0, -0.040, -0.055), (0.062, 0.062, 0.060)), egg((0, -0.108, -0.012), (0.014, 0.020, 0.020)), (limb([(-g * 0.55, 0.02, -0.20), (0, 0, -0.05)], [0.05, 0.05]), Matrix())], 0.010, 4), ivory, tuple(q))


# ------------------------------------------------------------------------------- the house
def surface(wall, x0, x1, y0, y1, mat, holes=()):
    T = on(wall, 0, 0)
    me = pierced([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], holes, 0.4); me.transform(Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))))
    bring(T, wall, me, mat)


surface("floor", -R, R, -4, L, tiles); surface("ceiling", -R, R, -4, L, plaster)
surface("left", -H, H, -4, L, quiet); surface("right", -H, H, -4, L, quiet)
surface("far", -R, R, -H, H, plaster)


def over(wall, x, y, n, way, who=None, step_=4, size=1.75, two=0, rise=0.36, run=0.46):
    """a flight across what we see, open on our side, with somebody on it; way 1 to the left, -1 to the right"""
    T = on(wall, x, y, 0, way * math.pi / 2)
    a_ = flight(T, n, 2.1, rise, run, (way < 0, way > 0)); landing(a_, 2.1, 2.2, "l" if way < 0 else "r")
    if who: someone(on(wall, x - way * (step_ + 0.5) * run, y - 0.35, (step_ + 1) * rise, way * math.pi / 2 + (math.pi if who == "down" else 0)), walk(0.24), size, two=two)


def globe(wall, x, y, h=2.3):
    T = on(wall, x, y); bring(T, "post", tube([(0, 0, 0), (0, 0, h * 0.5), (0, 0, h)], 0.045, 10), brass); bring(T, "globe", ball(0.24, 24, 14), tube_, (0, 0, h + 0.2), group="lamp"); point(tuple(T @ Vector((0, 0, h + 0.2))), 60, (1, 1, 1), 0.24, "lamp")


if not tall:
    # on the left wall, which is somebody's floor
    over("left", 5.2, 17.6, 11, 1, "up", 6, two=1 if WRONG else 0)
    over("left", -5.6, 20.4, 9, -1, "down", 5)
    arcade(on("left", 0, 25.4, 0, 0), 5, 3.0, 4.8)
    # on the right wall as well
    over("right", 6.4, 18.4, 12, 1, "up", 7, two=2 if WRONG else 0)
    over("right", -4.4, 21.0, 9, -1, "down", 4)
    arcade(on("right", 0, 25.4, 0, 0), 5, 3.0, 4.8)
    # and overhead
    if not WRONG: over("ceiling", 7.4, 19.0, 8, 1, "up", 4)
    else: over("ceiling", 7.4, 19.0, 8, 1); someone(on("ceiling", 7.4 - 4.5 * 0.46, 18.65, 5 * 0.36 + 1.4, math.pi / 2), sit(hands=((-0.30, -0.30, 1.0), (0.30, -0.30, 1.0))), 1.75)      # nobody holds this one
    over("ceiling", -2.6, 22.0, 9, 1)
    arcade(on("ceiling", 0, 25.8, 0, 0), 7, 3.1, 4.0, light=None)
    # the one everybody knows
    over("floor", -8.8, 22.6, 12, -1, "up", 8)
    over("floor", 9.4, 23.4, 14, 1, "down", 9)
    arcade(on("floor", 0, 25.6, 0, 0), 7, 3.1, 5.0)
    clock(Matrix.Translation((-9.0, 13.0, 4.9)) @ Matrix.Rotation(0.42, 4, "Z"), 1.22)
    way_out(Matrix.Translation((8.9, 12.4, 4.55)) @ Matrix.Rotation(-0.42, 4, "Z"), "EXIT", "EIXT", 1)
    way_out(on("left", -0.6, 23.6, 5.6, 0) @ Matrix.Scale(0.8, 4), "EXIT", "EXLT", -1)
    statue(on("floor", 8.4, 13.4, 0, -0.45), 1.22)
    tea(on("floor", -8.5, 13.9, 0, 0.2) @ Matrix.Scale(1.25, 4))
    someone(on("floor", -5.6, 17.0, 0, 0.5), stand(), 1.75)
    for w_ in (("left", -1.4, 13.5), ("left", 2.2, 21), ("right", 0.6, 14.0), ("right", -6.4, 17), ("ceiling", 4.6, 15), ("ceiling", -6.4, 15)): globe(*w_)
else:
    over("left", 5.6, 15.6, 9, 1, "up", 5, two=1 if WRONG else 0)
    over("left", -3.4, 19.0, 7, -1, "down", 4)
    over("right", 3.0, 16.6, 9, 1, "up", 5)
    over("right", -5.4, 19.4, 8, -1, "down", 4)
    over("ceiling", 2.6, 17.0, 7, 1, "up", 3)
    over("floor", -5.4, 20.6, 10, -1, "up", 8)
    for w_ in ("left", "right"): arcade(on(w_, 0, 23.6, 0, 0), 5, 3.0, 4.2)
    arcade(on("floor", 0, 23.8, 0, 0), 4, 3.1, 5.0)
    clock(Matrix.Translation((-4.35, 11.6, 5.75)) @ Matrix.Rotation(0.30, 4, "Z"), 0.95)
    way_out(Matrix.Translation((4.55, 11.0, 5.55)) @ Matrix.Rotation(-0.35, 4, "Z") @ Matrix.Scale(0.72, 4), "EXIT", "EIXT", 1)
    statue(on("right", 3.1, 12.4, 0, -0.45), 0.62)
    tea(on("left", -2.6, 12.2, 0, 0.2) @ Matrix.Scale(0.85, 4))
    for w_ in (("left", 2.4, 13.5, 1.2), ("right", 2.6, 14.0, 1.2), ("right", -3.4, 17, 1.4), ("ceiling", 0.6, 15), ("left", -3.0, 14, 1.2)): globe(*w_)

# ------------------------------------------------------------------------------- the light
# two of them, small and hard, from opposite corners: every shadow of the one is full of the other
spot((R * 0.62, 2.0, H * 0.80), (-R * 0.55, 18.0, -H * 0.30), 1.75, 16000, (1, 1, 1), "key", 0.7, 0.16)
spot((-R * 0.60, 3.0, -H * 0.80), (R * 0.60, 18.0, H * 0.35), 1.75, 11000, (1, 1, 1), "rim", 0.7, 0.16)
sky(s.world, (0.5, 0.5, 0.5), 0.02); s.world.lightgroup = "key"
cam = camera((0, -2.0, 0.4), (1.2, 20, -1.0), 55 if not tall else 58)
cam.rotation_euler.rotate_axis("Z", math.radians(4.0))
shoot(OUT, SIZE, N, groups=("key", "rim", "lamp"), bounces=5)
