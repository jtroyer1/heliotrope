"""PATTERN. An arcade with no end to it.

Every arch is the same distance from the last, as far as the eye can tell: each stands a
third further away than the one before. So when the picture is made a third larger it is
the same picture, and you can walk down this for as long as you like."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *

STEP = 1.34                                                    # how much further away the next one is
tall, OUT, SIZE, N = slate()
s = fresh(3)
R = np.random.RandomState(9)

lacquer = Mat("lacquer", color=(0.020, 0.012, 0.045), rough=0.12, coat=1.0, coat_rough=0.04)
o = lacquer.where()
lacquer.set(normal=lacquer.bump(lacquer.noise(o, scale=1.2, detail=2), 0.03, 0.05)).write("phase", lacquer.attr("arch", "OBJECT"))
gold = Mat("gold", color=(0.92, 0.60, 0.26), metal=1.0, rough=0.16).write("phase", 0.0)
gold.write("phase", gold.attr("arch", "OBJECT"))
chrome = Mat("chrome", color=(0.92, 0.92, 0.95), metal=1.0, rough=0.03)
chrome.write("phase", chrome.attr("arch", "OBJECT"))
tubes = {}
for g in "abc":
    m = tubes[g] = Mat("neon " + g, color=(0.9, 0.9, 0.9), rough=0.2, glow=(1, 1, 1), power=9.0)
    m.write("phase", m.attr("arch", "OBJECT"))
floor = Mat("floor", rough=0.07, coat=1.0, coat_rough=0.03)
o = floor.where("Object")


def paving(m):
    """scales, the way a sunflower or a fish does it, laid out in even steps for the eye: rows get deeper with distance"""
    sep = m.node("SeparateXYZ", Vector=m.node("NewGeometry"))
    x, y = m.last.outputs[0], m.last.outputs[1]
    d = m.math("SUBTRACT", y, -CAM)                            # how far from the eye
    v = m.math("DIVIDE", m.math("LOGARITHM", d, math.e), math.log(STEP) / 4)
    row = m.math("FLOOR", v)
    odd = m.math("MULTIPLY", m.math("MODULO", row, 2.0), 0.5)
    fx = m.math("SUBTRACT", m.math("FRACT", m.math("ADD", m.math("DIVIDE", x, 0.92), odd)), 0.5)
    fy = m.math("FRACT", v)
    r = m.math("SQRT", m.math("ADD", m.math("MULTIPLY", fx, fx), m.math("MULTIPLY", m.math("MULTIPLY", fy, fy), 0.36)))
    ring = m.math("ABSOLUTE", m.math("SUBTRACT", m.math("FRACT", m.math("MULTIPLY", r, 5.2)), 0.5))
    return ring


CAM = 11.0
line = floor.ramp(paving(floor), [(0.0, 1.0), (0.05, 1.0), (0.09, 0.0)])
floor.set(color=floor.mix(line, (0.008, 0.005, 0.020), (0.75, 0.46, 0.20)), metal=line, rough=floor.mix(line, (0.055, 0.055, 0.055), (0.22, 0.22, 0.22)))
floor.write("phase", 0.0)

H = 3.1                                                        # where the round part begins
W = 4.25                                                       # half the width of the way through


def arc(w, h, n=96):
    """up one side, over, and down the other"""
    a = np.linspace(math.pi, 0, n)
    left = np.stack([np.full(24, -w), np.linspace(0, h, 24, endpoint=False)], -1)
    top = np.stack([np.cos(a) * w, h + np.sin(a) * w], -1)
    right = np.stack([np.full(24, w), np.linspace(h, 0, 25)[1:]], -1)
    return np.concatenate([left, top, right])


def band(w0, w1, h, y0, y1, mat, k, edge=0.03):
    """an arch with a square section: from w0 to w1, from y0 to y1"""
    a, b = arc(w0, h), arc(w1, h)
    n = len(a)
    e = edge
    da, db = arc(w0 + e, h), arc(w1 - e, h)
    prof = [(da, y0), (db, y0), (b, y0 + e), (b, y1 - e), (db, y1), (da, y1), (a, y1 - e), (a, y0 + e)]
    v = np.stack([np.stack([p[:, 0], np.full(n, y), p[:, 1]], -1) for p, y in prof], 1)
    ob = put("arch", mesh("arch", v.reshape(-1, 3), grid_quads(n, 8, wrap=True)), mat, group="base")
    ob["arch"] = k
    return ob


def neon(w, h, y, r, g, k):
    p = arc(w, h, 80)
    ob = put("neon", tube(np.concatenate([p[:, :1], np.full((len(p), 1), y), p[:, 1:]], 1), r, around=12), tubes[g], group=g)
    ob["arch"] = k


camera((0, -CAM, 2.55), (0, 0, 2.55), 40, shift=(0, 0.02))
g = np.geomspace(1.2, 400, 160)
xs = np.linspace(-60, 60, 160)
put("floor", mesh("floor", np.stack([*np.meshgrid(xs, g - CAM), np.zeros((160, 160))], -1).reshape(-1, 3), grid_quads(160, 160)[:, ::-1]), floor, group="base")

n = 15
for i in range(-2, n):
    d = 7.4 * STEP ** i                                        # from the eye
    z = d / 7.4                                                # everything along the way is as much longer
    y = d - CAM
    k = (i + 3) / (n + 3)
    deep = 0.34 * z
    band(W, W + 0.62, H, y, y + deep, lacquer, k)
    band(W + 0.62, W + 0.72, H, y - 0.10 * z, y + deep * 0.5, gold, k, 0.02)
    band(W + 0.72, W + 9.0, H, y + deep * 0.25, y + deep * 0.6, lacquer, k)
    for w, gg, r in ((W + 0.12, "a", 0.040), (W + 0.31, "b", 0.034), (W + 0.50, "c", 0.040)):
        neon(w, H, y - 0.06 * z, r, gg, k)
    for sgn in (-1, 1):
        # a ball on a stand, between this one and the next
        dd = d * STEP ** 0.5
        yy = dd - CAM
        b = put("ball", ball(0.66, 96, 48), chrome, (sgn * (W + 0.05), yy, 1.72)); b["arch"] = k; b.lightgroup = "base"
        st = put("stand", lathe([(0.62, 0.0), (0.62, 0.06), (0.54, 0.10), (0.30, 0.16), (0.20, 0.36), (0.17, 0.72), (0.24, 0.92), (0.40, 1.02), (0.42, 1.08), (0.36, 1.12), (0.001, 1.13)], 64), gold, (sgn * (W + 0.05), yy, 0)); st["arch"] = k; st.lightgroup = "base"
        ring = put("ring", tube(np.stack([0.74 * np.cos(np.linspace(0, TAU, 65)), 0.74 * np.sin(np.linspace(0, TAU, 65)), np.zeros(65)], -1), 0.022, around=8, cap=False), tubes["b" if i % 2 else "c"], (sgn * (W + 0.05), yy, 1.72), (0.45, 0.35 * sgn, 0), group="b" if i % 2 else "c"); ring["arch"] = k

# somewhere down there, a light
l = area((0, 330, 9), (0, 0, 2), 30, 900000, (1, 1, 1), "base"); l.visible_camera = False
area((0, -9, 9), (0, 6, 1), 5.0, 90, (0.7, 0.7, 1.0), "base").visible_glossy = False
shoot(OUT, SIZE, N, groups=("base", "a", "b", "c"), numbers=("phase",), bounces=7)
