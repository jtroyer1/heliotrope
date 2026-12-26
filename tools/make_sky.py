#!/usr/bin/env python3
"""HELIOTROPE - paints what is out there.

One galaxy, seen from straight above, and the maps of nine planets and a moon.
All of it is made up by code, except where the land is on the Earth: that part
is as it is (tools/sky/land.json, from Natural Earth, which belongs to everybody).

    python3 tools/make_sky.py              both pictures
    python3 tools/make_sky.py galaxy       only that one
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "assets", "art")
TAU = 2 * np.pi


def tile(h, w, cells, seed, octaves=5, fall=0.55):
    """soft noise that joins up with itself, 0 .. 1. cells = (down, across) of the coarsest grain"""
    r = np.random.default_rng(seed)
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        cy, cx = cells[0] << o, cells[1] << o
        if cy > h or cx > w:
            break
        g = r.standard_normal((cy, cx))
        y = np.arange(h) / h * cy
        x = np.arange(w) / w * cx
        yy, xx = np.meshgrid(y, x, indexing="ij")
        out += amp * ndi.map_coordinates(g, [yy, xx], order=3, mode="grid-wrap")
        amp *= fall
    return ndi.uniform_filter(np.clip((out - out.mean()) / out.std() * 0.22 + 0.5, 0, 1), 1)


def pick(img, v, u):
    """read a joined-up picture at (0..1, 0..1)"""
    h, w = img.shape
    return ndi.map_coordinates(img, [(v % 1.0) * h, (u % 1.0) * w], order=1, mode="grid-wrap")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(x, stops):
    xs = [s[0] for s in stops]
    return np.stack([np.interp(x, xs, [s[1][k] for s in stops]) for k in range(3)], -1)


# ------------------------------------------------------------------ the galaxy
def galaxy(n=1024):
    y, x = np.mgrid[0:n, 0:n]
    x = (x + 0.5) / n * 2 - 1
    y = (y + 0.5) / n * 2 - 1
    r = np.hypot(x, y) + 1e-6
    th = np.arctan2(y, x)
    u = np.log(r / 0.10)
    wind = u / np.tan(np.radians(17.5))              # how tightly it is wound
    # grain that is drawn out along the arms, as if it had been stirred
    A = tile(512, 1024, (3, 9), 11, 6, 0.62)
    B = tile(512, 1024, (4, 16), 12, 6, 0.66)
    C = tile(1024, 1024, (12, 12), 13, 6, 0.62)
    ph = th + wind
    warp = (pick(A, u * 0.22, ph / TAU) - 0.5) * 1.05 + (pick(C, y * 0.5, x * 0.5) - 0.5) * 0.42
    f = ph + warp
    arm2 = (0.5 + 0.5 * np.cos(2 * f)) ** 3.2
    arm4 = (0.5 + 0.5 * np.cos(4 * f + 1.1 + 0.8 * u)) ** 3.0
    wisps = pick(B, u * 0.34, (ph + 0.6 * warp) / TAU)
    clump = pick(C, y * 0.75 + 0.3, x * 0.75)
    arms = (arm2 * (1.0 - 0.25 * smooth(0.45, 0.8, r)) + 0.55 * arm4 * smooth(0.18, 0.55, r)) * (0.30 + 1.5 * wisps ** 1.6) * (0.45 + 1.1 * clump)
    edge = 1.0 - smooth(0.62, 0.985, r + 0.10 * (clump - 0.5))
    inner = smooth(0.05, 0.19, r)

    # gold in the middle, then rose, magenta, violet, and a cold blue on the way out
    hue = ramp(np.clip(r + 0.10 * (wisps - 0.5) + 0.05 * (clump - 0.5), 0, 1), [
        (0.00, (1.00, 0.78, 0.42)), (0.12, (1.00, 0.62, 0.34)), (0.22, (1.00, 0.36, 0.44)), (0.34, (0.92, 0.24, 0.80)),
        (0.48, (0.50, 0.30, 1.00)), (0.64, (0.22, 0.48, 1.00)), (0.80, (0.16, 0.78, 1.00)), (1.00, (0.20, 0.95, 0.90))])
    disc = np.exp(-r / 0.30) * 0.42 * (0.7 + 0.6 * clump)
    img = hue * (disc * edge)[..., None] * 0.9
    img += hue * (arms * inner * edge * (0.66 + 1.10 * np.exp(-r / 0.42)))[..., None] * 1.25
    # the hottest part of an arm is nearly white
    hot = np.clip(arms * inner * edge - 0.62, 0, None)
    img += (0.55 * hue + 0.45) * (hot * 1.5 * np.exp(-r / 0.55))[..., None]

    # dust lies along the inside of every arm, and it eats blue first
    lane = (0.5 + 0.5 * np.cos(2 * (f - 0.42))) ** 9 * (0.25 + 1.5 * pick(A, u * 0.5 + 0.4, (ph + warp) / TAU * 2) ** 1.5)
    lane += 0.45 * (0.5 + 0.5 * np.cos(4 * (f - 0.30) + 1.1 + 0.8 * u)) ** 10 * wisps * smooth(0.2, 0.5, r)
    lane *= smooth(0.055, 0.15, r) * (1.0 - smooth(0.60, 0.95, r))
    img *= np.exp(-lane[..., None] * np.array([1.7, 2.7, 2.5]))

    # the middle: a great many old stars, a little longer than it is wide
    ca, sa = np.cos(0.5), np.sin(0.5)
    bx, by = x * ca + y * sa, -x * sa + y * ca
    rb = np.hypot(bx * 0.74, by * 1.12)
    core = 2.6 * np.exp(-(rb / 0.045) ** 0.85) + 0.75 * np.exp(-(rb / 0.115) ** 1.25)
    img += core[..., None] * np.array([1.0, 0.80, 0.50])
    img += (3.0 * np.exp(-(r / 0.018) ** 1.3))[..., None] * np.array([1.0, 0.94, 0.82])

    # where stars are being born it glows pink; where they just were, blue
    rng = np.random.default_rng(7)
    lay = [np.zeros((n, n)) for _ in range(3)]
    score = arm2 * inner * edge * smooth(0.13, 0.24, r) + 0.35 * arm4 * edge * smooth(0.3, 0.5, r)
    score = (score * (0.3 + clump)).ravel()
    p = score / score.sum()
    for kind, count, lo, hi in [(0, 230, 1.6, 4.6), (1, 420, 0.9, 2.6), (2, 900, 0.45, 1.05)]:
        at = rng.choice(n * n, count, p=p)
        for a in at:
            s = lo + (hi - lo) * rng.random() ** 3
            cy, cx = divmod(int(a), n)
            m = int(s * 5) + 2
            y0, y1, x0, x1 = max(cy - m, 0), min(cy + m + 1, n), max(cx - m, 0), min(cx + m + 1, n)
            gy, gx = np.mgrid[y0:y1, x0:x1]
            d = np.hypot(gy - cy, gx - cx) / s
            lay[kind][y0:y1, x0:x1] += (0.45 + 0.8 * rng.random()) * (np.exp(-d * d * 0.7) + 0.16 * np.exp(-d * 0.9))
    img += lay[0][..., None] * np.array([1.0, 0.16, 0.48]) * 0.95
    img += lay[1][..., None] * np.array([0.42, 0.72, 1.0]) * 0.70
    img += lay[2][..., None] * np.array([0.95, 0.92, 1.0]) * 0.85
    fade = 1.0 - smooth(0.90, 1.0, r)
    img *= fade[..., None]
    out = np.sqrt(np.clip(img / 4.0, 0, 1))          # the shader squares it again and multiplies by four
    Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, "galaxy.png"), optimize=True)


# ------------------------------------------------------------------ the maps
PW, PH = 512, 256
ORDER = ["mercury", "venus", "earth", "mars", "jupiter", "saturn", "uranus", "neptune", "pluto", "moon", "clouds", "lights"]
LON, LAT = np.meshgrid((np.arange(PW) + 0.5) / PW * TAU, np.pi / 2 - (np.arange(PH) + 0.5) / PH * np.pi)
BALL = np.stack([np.cos(LAT) * np.cos(LON), np.sin(LAT), np.cos(LAT) * np.sin(LON)], -1)


def solid(freq, seed, octaves=6, fall=0.55, stretch=1.0):
    """noise on the ball itself, so there is no seam and no pinch at the poles. 0 .. 1"""
    r = np.random.default_rng(seed)
    out = np.zeros((PH, PW))
    amp = 1.0
    for o in range(octaves):
        g = r.standard_normal((32, 32, 32))
        q = BALL * np.array([1.0, stretch, 1.0]) * freq * 2 ** o + r.random(3) * 32
        out += amp * ndi.map_coordinates(g, [q[..., 0], q[..., 1], q[..., 2]], order=3 if o < 3 else 1, mode="grid-wrap")
        amp *= fall
    return np.clip((out - out.mean()) / out.std() * 0.22 + 0.5, 0, 1)


def craters(n, seed, big, small):
    """how high the ground is, after a very long time of being hit"""
    r = np.random.default_rng(seed)
    h = np.zeros((PH, PW))
    for k in range(n):
        v = r.standard_normal(3)
        v /= np.linalg.norm(v)
        s = small + (big - small) * r.random() ** 7
        d = np.arccos(np.clip(BALL @ v, -1, 1)) / s
        h += np.where(d < 1.0, -0.8 * (1 - d * d) * 0.7, 0) + 0.8 * np.exp(-((d - 1.0) / 0.16) ** 2) * (0.6 + 0.4 * r.random())
    return h


def relief(h, k):
    """light from the left, so that hills are hills"""
    dx = np.gradient(ndi.gaussian_filter(h, 0.7, mode=("nearest", "wrap")), axis=1) / np.maximum(np.cos(LAT), 0.25)
    dy = np.gradient(ndi.gaussian_filter(h, 0.7, mode=("nearest", "wrap")), axis=0)
    return np.clip(1.0 + k * (dx * 0.9 + dy * 0.45), 0.35, 1.7)


def col(*c):
    return np.array(c, float) / 255.0


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def spot(lon, lat, w, h):
    d = np.angle(np.exp(1j * (LON - np.radians(lon))))
    return np.hypot(d * np.cos(np.radians(lat)) / np.radians(w), (LAT - np.radians(lat)) / np.radians(h))


def bands(stops, wob, amt):
    q = np.degrees(LAT) + wob * amt
    return ramp(q, [(s[0], tuple(v / 255.0 for v in s[1])) for s in sorted(stops)])


def mercury():
    g = solid(2.0, 21)
    c = lerp(col(92, 78, 68), col(206, 178, 150), g)
    h = craters(420, 22, 0.20, 0.022)
    for lon, lat, s in [(70, 24, 0.10), (200, -34, 0.08), (300, 8, 0.07)]:      # the young ones still have rays
        d = spot(lon, lat, 40, 40)
        a = np.arctan2(LAT - np.radians(lat), np.angle(np.exp(1j * (LON - np.radians(lon)))))
        ray = (0.5 + 0.5 * np.sin(a * 11 + 3 * np.sin(a * 5))) ** 3
        c = lerp(c, col(250, 232, 210), np.clip(np.exp(-d * 2.4) * ray * 0.8 + np.exp(-(d * 9) ** 2), 0, 1))
    return c * relief(h + 0.5 * g, 0.75)[..., None]


def venus():
    w = solid(1.3, 31, 5)
    q = np.degrees(LAT) + 9 * np.cos(LON * 2 - np.abs(LAT) * 3.2) + 26 * (w - 0.5)       # clouds in the shape of a Y lying down
    s = 0.5 + 0.5 * np.sin(q * 0.15 + 5 * solid(1.1, 32, 5, stretch=3.4))
    c = lerp(col(196, 132, 58), col(255, 236, 172), 0.25 + 0.75 * s)
    return lerp(c, col(255, 246, 214), 0.5 * smooth(0.55, 0.9, solid(1.8, 33, 5, stretch=4.0)))


def land():
    k = 4
    im = Image.new("L", (PW * k, PH * k), 0)
    d = ImageDraw.Draw(im)
    for poly in json.load(open(os.path.join(HERE, "sky", "land.json"))):
        for i, ring in enumerate(poly):
            lon = np.array([p[0] for p in ring], float)
            lat = np.array([p[1] for p in ring], float)
            pole = np.ptp(lon) > 350                       # (the one at the bottom goes all the way round)
            # a few places lie on both sides of the line where today becomes tomorrow
            if np.ptp(lon) > 180 and not pole: lon = np.where(lon < 0, lon + 360, lon)
            for off in ([0] if lon.max() <= 180 else [0, -360]):
                d.polygon([((x + off + 180) / 360 * PW * k, (90 - y) / 180 * PH * k) for x, y in zip(lon, lat)], fill=0 if i else 255)
    return np.asarray(im.resize((PW, PH), Image.LANCZOS), float) / 255.0


def earth():
    m = land()
    n = solid(3.2, 41)
    lat = np.degrees(LAT)
    # wet in the middle, dry on either side of it, then green again, then white
    dry = np.exp(-((np.abs(lat + 2) - 24) / 9.5) ** 2) * 0.95 + 0.7 * (n - 0.55)
    lon = np.degrees(LON) - 180
    dry += 0.55 * np.exp(-((lat - 24) / 12) ** 2 - ((lon - 20) / 34) ** 2)                # the Sahara, and on to Arabia
    dry += 0.55 * np.exp(-((lat + 25) / 9) ** 2 - ((lon - 133) / 17) ** 2)                # and the middle of Australia
    dry += 0.45 * np.exp(-((lat - 42) / 6) ** 2 - ((lon - 95) / 22) ** 2)                 # and the Gobi
    dry -= 0.75 * np.exp(-((lat + 5) / 10) ** 2 - ((lon + 62) / 14) ** 2) + 0.5 * np.exp(-((lat - 20) / 9) ** 2 - ((lon - 100) / 14) ** 2)
    dry -= 0.45 * np.exp(-((lat - 33) / 9) ** 2 - ((lon + 83) / 11) ** 2) + 0.5 * np.exp(-((lat - 28) / 7) ** 2 - ((lon - 113) / 9) ** 2)
    green = lerp(col(26, 92, 36), col(74, 130, 48), n)
    ground = lerp(green, lerp(col(196, 148, 84), col(228, 190, 124), n), smooth(0.35, 0.75, dry))
    cold = smooth(50, 68, np.abs(lat) + 14 * (n - 0.5))
    ground = lerp(ground, col(120, 122, 92), 0.6 * cold)
    ice = smooth(66, 74, np.abs(lat) + 16 * (n - 0.5) + 14 * np.exp(-((lat - 73) / 12) ** 2 - ((lon + 41) / 17) ** 2) + np.where(lat < -58, 12, 0))
    ground = lerp(ground, col(244, 248, 255), ice)
    shelf = np.clip(ndi.gaussian_filter(m, 5, mode=("nearest", "wrap")) * 1.6, 0, 1)
    sea = lerp(col(6, 34, 104), col(26, 116, 178), shelf * 0.8 + 0.12 * n)
    sea = lerp(sea, col(238, 246, 255), smooth(74, 80, lat + 10 * (n - 0.5)))
    return lerp(sea, ground * (0.82 + 0.36 * n)[..., None], m)


def clouds():
    """what the weather is doing. Not a colour: how much of it there is"""
    w = solid(1.6, 43, 5)
    sw = solid(2.4, 44, 6, 0.62, stretch=1.7)
    lat = np.degrees(LAT)
    belt = 0.55 * np.exp(-((lat - 6) / 7) ** 2) + 0.75 * np.exp(-((np.abs(lat) - 54) / 15) ** 2) - 0.25 * np.exp(-((np.abs(lat) - 24) / 9) ** 2)
    v = np.clip((sw * 0.75 + 0.5 * w + 0.30 * belt - 0.62) * 3.0, 0, 1)
    for lon, la, s in [(212, 22, 9), (330, -18, 7), (96, 16, 7), (30, 46, 12)]:            # and a few of them are turning
        d = np.angle(np.exp(1j * (LON - np.radians(lon)))) * np.cos(np.radians(la))
        e = LAT - np.radians(la)
        rr = np.hypot(d, e) / np.radians(s)
        a = np.arctan2(e, d) * (1 if la > 0 else -1)
        v = np.maximum(v, np.clip(np.exp(-rr * 1.05) * 1.7 * (0.5 + 0.5 * np.cos(a * 2 + np.log(rr + 0.03) * 4.2)) * smooth(0.06, 0.16, rr), 0, 1))
    return np.repeat((v ** 0.9)[..., None], 3, -1)


def lights():
    """and where there are people, at night"""
    m = land()
    lat, lon = np.degrees(LAT), np.degrees(LON) - 180
    where = np.zeros((PH, PW))
    for lo, la, w, h, k in [(-80, 39, 11, 7, 1.0), (-97, 35, 12, 9, .5), (-119, 36, 3, 7, .8), (-46, -22, 5, 5, .8), (-58, -34, 4, 3, .6), (-99, 20, 5, 4, .7), (10, 49, 13, 7, 1.1), (37, 55, 9, 6, .6), (31, 29, 2, 4, 1.2),
                             (50, 26, 8, 6, .7), (78, 23, 9, 9, 1.0), (115, 32, 9, 9, 1.1), (137, 36, 5, 4, 1.4), (127, 36, 3, 3, 1.3), (107, -7, 6, 3, 1.0), (103, 13, 6, 7, .6), (28, -27, 4, 4, .7), (5, 7, 7, 4, .6), (149, -34, 4, 5, .8), (175, -38, 3, 4, .3), (72, 33, 6, 4, .6)]:
        where += k * np.exp(-((lon - lo) / w) ** 2 - ((lat - la) / h) ** 2)
    r = np.random.default_rng(5)
    dots = ndi.gaussian_filter((r.random((PH, PW)) < 0.16 * np.clip(where, 0, 1.4)) * (0.4 + r.random((PH, PW)) ** 2 * 2), 0.55) * 1.7
    coast = np.clip(1.0 - np.abs(ndi.gaussian_filter(m, 2) - 0.5) * 2, 0, 1)
    v = np.clip(dots * m * (0.7 + 0.7 * coast), 0, 1)
    return v[..., None] * np.array([1.0, 0.82, 0.48])


def mars():
    n = solid(1.5, 51)
    f = solid(4.0, 52)
    c = lerp(col(148, 58, 28), col(238, 142, 78), 0.25 * f + 0.85 * n)
    dark = smooth(0.52, 0.70, solid(1.25, 53, 5)) * np.exp(-((np.degrees(LAT) + 14) / 34) ** 2)
    c = lerp(c, col(82, 40, 34), dark * 0.85)
    h = craters(190, 54, 0.13, 0.02) * 0.6 + n
    # the longest canyon there is, and four mountains nobody has climbed
    d = np.abs(np.degrees(LAT) + 9 - 4 * np.sin(LON * 3.1) - 2 * (f - 0.5)) / 2.1
    cut = np.exp(-d * d) * smooth(150, 166, np.degrees(LON)) * (1 - smooth(214, 232, np.degrees(LON)))
    c = lerp(c, col(66, 24, 18), cut * 0.9)
    for lon, lat, s in [(98, 18, 5.6), (128, 11, 3.2), (120, 1, 3.2), (112, -9, 3.2)]:
        q = spot(lon, lat, s, s)
        c = lerp(c, col(250, 186, 128), np.exp(-(q * 1.0) ** 2) * 0.7)
        c = lerp(c, col(120, 48, 30), np.exp(-(q * 3.6) ** 2))
    c = c * relief(h, 0.5)[..., None]
    cap = np.maximum(smooth(76, 81, np.degrees(LAT) + 9 * (f - 0.5)), smooth(80, 85, -np.degrees(LAT) + 8 * (f - 0.5)))
    return lerp(c, col(255, 246, 240), cap)


def jupiter():
    w = solid(2.2, 61, 5, 0.6, stretch=1.0)
    fine = solid(2.6, 62, 6, 0.62, stretch=7.0)
    wob = (w - 0.5) * 2
    edge = np.sin(LON * 13 + 6 * w) * 0.8 + np.sin(LON * 29 + 9 * fine) * 0.5
    c = bands([(-90, (120, 110, 116)), (-62, (150, 132, 124)), (-52, (204, 178, 150)), (-46, (168, 120, 92)), (-40, (226, 204, 174)), (-34, (196, 148, 112)), (-28, (240, 224, 198)),
               (-22, (232, 208, 176)), (-19, (158, 86, 52)), (-13, (190, 112, 70)), (-8, (146, 74, 44)), (-5.5, (244, 230, 206)), (0, (252, 240, 220)), (5, (240, 214, 176)),
               (7, (150, 74, 40)), (12, (184, 100, 58)), (17, (160, 90, 56)), (20, (238, 218, 188)), (26, (228, 196, 154)), (30, (188, 134, 96)), (34, (232, 212, 182)), (42, (180, 142, 114)),
               (50, (206, 180, 154)), (60, (152, 134, 126)), (90, (118, 110, 118))], wob * 1.6 + edge * 0.9, 1.0)
    c *= (0.86 + 0.30 * fine)[..., None]
    # festoons, trailing off the edge of the belt
    fest = np.exp(-((np.degrees(LAT) - 3.0 - 2.6 * np.sin(LON * 11)) / 1.4) ** 2) * (0.5 + 0.5 * np.sin(LON * 11 + 1.2)) ** 2
    c = lerp(c, col(112, 116, 140), fest * 0.55)
    # it has been raining there since 1831, at least
    q = spot(228, -21.5, 12.5, 7.2)
    a = np.arctan2((LAT - np.radians(-21.5)) / np.radians(7.2), np.angle(np.exp(1j * (LON - np.radians(228)))) / np.radians(12.5))
    c = lerp(c, col(250, 232, 206), np.exp(-((q - 1.22) / 0.20) ** 2) * 0.85)
    swirl = 0.5 + 0.5 * np.sin(q * 9.0 - a * 2 + 5 * w)
    c = lerp(c, lerp(col(206, 74, 38), col(238, 124, 74), swirl), 1 - smooth(0.90, 1.08, q))
    for k in range(9):
        q = spot(20 + k * 37 + 9 * np.sin(k * 3.0), -33.5, 2.6, 2.0)
        c = lerp(c, col(255, 246, 228), 1 - smooth(0.7, 1.1, q))
    return c


def saturn():
    fine = solid(2.0, 71, 5, 0.6, stretch=9.0)
    c = bands([(-90, (150, 132, 100)), (-60, (196, 170, 120)), (-40, (222, 194, 138)), (-28, (206, 170, 112)), (-16, (236, 208, 150)), (-6, (250, 230, 178)), (6, (252, 234, 186)), (14, (230, 196, 134)),
               (24, (244, 218, 162)), (36, (214, 184, 128)), (50, (228, 202, 150)), (66, (190, 176, 140)), (78, (150, 156, 146)), (90, (120, 132, 132))], (fine - 0.5) * 7, 1.0)
    # there is a hexagon at the top of it. Nobody knows why it is a hexagon
    ang = LON
    hexa = np.degrees(LAT) - 76.5 - 1.6 * np.cos(ang * 6)
    c = lerp(c, col(104, 122, 128), np.exp(-(hexa / 1.3) ** 2) * 0.8)
    return c * (0.94 + 0.12 * fine)[..., None]


def uranus():
    f = solid(1.6, 81, 4, stretch=6.0)
    c = bands([(-90, (96, 190, 206)), (-45, (124, 220, 226)), (0, (146, 234, 232)), (40, (170, 244, 238)), (62, (206, 252, 244)), (90, (226, 255, 248))], (f - 0.5) * 6, 1.0)
    q = spot(130, 32, 5, 2.4)
    return lerp(c, col(250, 255, 255), np.exp(-q * q) * 0.6)


def neptune():
    f = solid(1.9, 91, 6, stretch=6.5)
    w = solid(1.5, 92, 4)
    c = bands([(-90, (22, 40, 128)), (-55, (34, 66, 190)), (-30, (46, 96, 232)), (-10, (62, 128, 255)), (14, (52, 104, 244)), (36, (40, 82, 214)), (90, (24, 44, 140))], (f - 0.5) * 10 + (w - 0.5) * 8, 1.0)
    q = spot(200, -22, 13, 6.5)
    c = lerp(c, col(14, 26, 98), (1 - smooth(0.6, 1.15, q)) * 0.85)
    wisp = smooth(0.66, 0.86, f) * np.exp(-((np.abs(np.degrees(LAT)) - 27) / 13) ** 2)
    c = lerp(c, col(236, 246, 255), np.clip(wisp * 0.9 + np.exp(-((q - 1.18) / 0.16) ** 2) * (np.degrees(LAT) < -24) * 0.8, 0, 1))
    return c


def pluto():
    n = solid(1.7, 101)
    c = lerp(col(150, 110, 84), col(232, 208, 184), n)
    c = lerp(c, col(66, 32, 26), smooth(0.45, 0.65, solid(1.1, 102, 4)) * np.exp(-((np.degrees(LAT) + 12) / 17) ** 2) * 0.95)
    # it has a heart, and that is not something anybody made up either
    x = np.degrees(np.angle(np.exp(1j * (LON - np.radians(180))))) / 25.0
    y = (np.degrees(LAT) - 14) / 25.0
    h = (x * x + y * y - 0.62) ** 3 - 1.35 * x * x * y ** 3
    c = lerp(c, col(255, 246, 228), 1 - smooth(-0.02, 0.02, h))
    return c * relief(craters(120, 103, 0.12, 0.02) * 0.5 * (h > 0.02) + n * 0.6, 0.5)[..., None]


def moon():
    n = solid(1.9, 111)
    c = lerp(col(150, 150, 156), col(232, 230, 226), n)
    sea = smooth(0.50, 0.64, solid(1.15, 112, 4))
    c = lerp(c, col(86, 88, 98), sea * 0.8)
    return c * relief(craters(460, 113, 0.15, 0.02) * (1 - 0.7 * sea) + 0.3 * n, 0.8)[..., None]


def planets():
    sheet = np.zeros((PH * 3, PW * 4, 3))
    for k, name in enumerate(ORDER):
        v, u = divmod(k, 4)
        sheet[v * PH:(v + 1) * PH, u * PW:(u + 1) * PW] = np.clip(globals()[name](), 0, 1)
    # five bits and a bit are plenty for something that never stands still
    out = np.round(sheet * 63) / 63
    Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, "planets.png"), optimize=True)


if __name__ == "__main__":
    want = sys.argv[1:] or ["galaxy", "planets"]
    for w in want:
        globals()[w]()
        print(w, os.path.getsize(os.path.join(OUT, w + ".png")) // 1024, "kB")
