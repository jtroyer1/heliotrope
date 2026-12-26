#!/usr/bin/env python3
"""HELIOTROPE - prints the playfield.

Everything on the table is drawn by code: signed-distance ink and inserts, an
id map that tells the shader which lamp sits behind which pixel, baked
occlusion under the walls, and thirteen full-table engravings, one per level.

    godot --headless --path . --script tools/dump_layout.gd
    python3 tools/make_art.py                      (--quick: not the engravings)
    python3 tools/make_art.py engrave=8,9          only these engravings, and nothing else
    PREVIEW=/tmp python3 tools/make_art.py         also saves contact sheets there
    NOTO=folder python3 tools/make_art.py          where the typefaces for the tower are
"""
import json, math, multiprocessing as mp, os, sys
import numpy as np
import skia
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import tongues
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "assets", "art")
L = json.load(open(os.path.join(HERE, "layout.json")))

X0, Y1, UW, UH = -8.55, 26.0, 18.0, 27.0     # Layout.MAP
W, H = 1536, 2304
SS = 2                       # draw at twice the size, then reduce
PW, PH = W * SS, H * SS
S = PW / UW
rng = np.random.default_rng(1986)

FONT = lambda name, size: skia.Font(skia.Typeface.MakeFromFile(os.path.join(ROOT, "assets/fonts", name)), size * S)


def px(p):
    return ((p[0] - X0) * S, (Y1 - p[1]) * S)


def surface():
    s = skia.Surface(PW, PH)
    s.getCanvas().clear(0xFF000000)
    return s


def grab(s):
    return s.makeImageSnapshot().toarray()[:, :, 0].astype(np.float32) / 255.0


def paint(v=1.0, stroke=None, **k):
    g = int(max(0, min(1, v)) * 255)
    p = skia.Paint(AntiAlias=True, Color=skia.ColorSetARGB(255, g, g, g), **k)
    if stroke is not None:
        p.setStyle(skia.Paint.kStroke_Style)
        p.setStrokeWidth(stroke * S)
        p.setStrokeCap(skia.Paint.kRound_Cap)
        p.setStrokeJoin(skia.Paint.kRound_Join)
    return p


def path(pts, close=False):
    p = skia.Path()
    p.moveTo(*px(pts[0]))
    for q in pts[1:]:
        p.lineTo(*px(q))
    if close:
        p.close()
    return p


def half(a):
    return a.reshape(H, SS, W, SS).mean(axis=(1, 3))


def sdf(mask, spread):
    """signed distance in table units, 0.5 on the edge, 1 inside"""
    m = mask > 0.5
    d = (ndi.distance_transform_edt(m) - ndi.distance_transform_edt(~m)) / S
    return np.clip(0.5 + half(d) / (2 * spread), 0, 1)


yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32)
UX = X0 + (xx + 0.5) / S
UY = Y1 - (yy + 0.5) / S
del xx, yy
FC = L["field_c"]
FR = L["field_r"]
lamps = L["lamps"]


CX, CY, R1 = 0.45, 19.2, 5.75                 # the arch


def inside_mask():
    a = (UX > -5.3) & (UX < 6.2) & (UY < CY)
    b = ((UX - CX) ** 2 + (UY - CY) ** 2 < R1 ** 2) & (UY >= CY)
    c = (UX > -6.9) & (UX < -5.54) & (UY < 15.1)       # the column the screw stands in
    return a | b | c


def within(p, m=0.15):
    """is a point on the table, and at least m from its edge?"""
    x, y = p
    if y < 0 or y > CY + R1 - m:
        return False
    if y > CY:
        return math.hypot(x - CX, y - CY) < R1 - m
    return -5.3 + m < x < 6.2 - m or (-6.9 + m < x < -5.54 - m and y < 15.0)


def anywhere(m=0.15):
    while True:
        p = (rng.uniform(-6.9, 6.2), rng.uniform(0, 25))
        if within(p, m):
            return p


INSIDE = inside_mask()


# ------------------------------------------------------------------- lamp shapes
def rot(pts, c, a):
    ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca) for x, y in pts]


def arrow_path(c, a, k=1.0):
    p = skia.Path()
    q = lambda x, y: px(rot([(x * k, y * k)], c, a)[0])
    p.moveTo(*q(0, 0.46))
    p.cubicTo(*q(0.10, 0.22), *q(0.30, 0.06), *q(0.30, -0.14))
    p.cubicTo(*q(0.30, -0.30), *q(0.16, -0.36), *q(0.0, -0.22))
    p.cubicTo(*q(-0.16, -0.36), *q(-0.30, -0.30), *q(-0.30, -0.14))
    p.cubicTo(*q(-0.30, 0.06), *q(-0.10, 0.22), *q(0, 0.46))
    p.close()
    return p


def circ(c, r):
    p = skia.Path()
    x, y = px(c)
    p.addCircle(x, y, r * S)
    return p


def smile(k):
    """a third of a smile; three knocks complete it"""
    t0, t1 = [(-1.0, -0.36), (-0.32, 0.32), (0.36, 1.0)][k]
    top, bot = [], []
    for i in range(25):
        t = t0 + (t1 - t0) * i / 24
        x = t * 0.98
        mid = 12.80 + 0.36 * abs(t) ** 2.0
        th = 0.125 * (1 - 0.80 * abs(t) ** 2.4)
        top.append((x, mid + th))
        bot.append((x, mid - th * 1.15))
    return path(top + bot[::-1], True)


def gem(c, w, h):
    return path([(c[0], c[1] + h), (c[0] + w, c[1]), (c[0], c[1] - h), (c[0] - w, c[1])], True)


def lamp_shape(name):
    d = lamps[name]
    c, a = d["p"], d["dir"]
    if name.startswith("ARROW"):
        return arrow_path(c, a, 1.0 if name != "ARROW_FACE" else 0.86)
    if name in "H E L1 L2 O Y O2 U".split():
        return circ(c, 0.27)
    if name in ("S", "T", "A", "Y2"):
        return circ(c, 0.28)
    if name.startswith("SUN"):
        return circ(c, 0.32)
    if name.startswith("KNOCK"):
        return smile(int(name[-1]) - 1)
    if name.startswith("HOUR"):
        return circ(c, 0.235)
    if name in ("X2", "X3", "X4", "X5"):
        return circ(c, 0.235)
    if name == "NOT_YET":
        p = skia.Path()
        x, y = px(c)
        p.addRRect(skia.RRect.MakeRectXY(skia.Rect.MakeLTRB(x - 0.56 * S, y - 0.2 * S, x + 0.56 * S, y + 0.2 * S), 0.2 * S, 0.2 * S))
        return p
    if name.startswith("GEM"):
        return gem(c, 0.17, 0.27)
    if name.startswith("EYE"):
        return circ(c, 0.55)
    raise KeyError(name)


def text(cv, s, c, font, p, dy=0.0):
    w = font.measureText(s)
    m = font.getMetrics()
    x, y = px(c)
    cv.drawString(s, x - w / 2, y + (-m.fAscent) * 0.36 + dy * S, font, p)


print("inserts + ids")
s_ins, ids, kind = surface(), np.zeros((PH, PW), np.uint8), np.full((PH, PW), 128, np.uint8)
cv = s_ins.getCanvas()
LAMP_R = 0.118
shapes = []
for i, p in enumerate(L["field"]):
    shapes.append((i, 0, circ(p, LAMP_R * (0.86 + 0.24 * (i / 232) ** 0.5))))
for name, d in lamps.items():
    if name == "COUNT":
        continue
    shapes.append((d["i"], 255, lamp_shape(name)))
for idx, row, shp in shapes:
    cv.drawPath(shp, paint(1.0))
    # ids are drawn a little fat so the edge pixels always know their lamp
    b = shp.getBounds()
    m = int(0.07 * S)
    x0, y0 = max(0, int(b.left()) - m), max(0, int(b.top()) - m)
    x1, y1 = min(PW, int(b.right()) + m), min(PH, int(b.bottom()) + m)
    t = skia.Surface(x1 - x0, y1 - y0)
    c2 = t.getCanvas()
    c2.clear(0xFF000000)
    c2.translate(-x0, -y0)
    c2.drawPath(shp, paint(1.0))
    c2.drawPath(shp, paint(1.0, 0.10))
    a = t.makeImageSnapshot().toarray()[:, :, 0] > 100
    ids[y0:y1, x0:x1][a] = idx
    kind[y0:y1, x0:x1][a] = row
ins = grab(s_ins)
ins_sdf = sdf(ins, 0.25)

print("ink")
s_ink = surface()
cv = s_ink.getCanvas()
for name, d in lamps.items():
    if name == "COUNT" or name.startswith("EYE"):
        continue
    cv.drawPath(lamp_shape(name), paint(1.0, 0.045))
    if name.startswith("ARROW") or name.startswith("GEM"):
        pass
# astrolabe ring round the field
for r, w in ((FR + 0.17, 0.03), (FR + 0.30, 0.018)):
    cv.drawPath(circ(FC, r), paint(1.0, w))
for i in range(144):
    a = i / 144 * math.tau
    r0, r1 = FR + 0.17, FR + (0.30 if i % 12 else 0.42)
    cv.drawPath(path([(FC[0] + math.cos(a) * r0, FC[1] + math.sin(a) * r0), (FC[0] + math.cos(a) * r1, FC[1] + math.sin(a) * r1)]), paint(1.0, 0.014 if i % 12 else 0.03))
# double keyline that follows the shell
def shell(off):
    pts = [(-5.3 + off, 7.0), (-5.3 + off, CY)]
    for k in range(81):
        a = math.pi - k / 80 * math.pi * 0.86
        pts.append((CX + (R1 - off) * math.cos(a), CY + (R1 - off) * math.sin(a)))
    return pts
cv.drawPath(path(shell(0.16)), paint(1.0, 0.02))
cv.drawPath(path(shell(0.24)), paint(1.0, 0.012))
# little comets that show the way through the lanes
for sgn in (-1, 1):
    for k in range(5):
        y = 13.5 + k * 0.62
        c = (sgn * 4.75, y)
        cv.drawPath(path([(c[0] - 0.2, c[1] - 0.12), (c[0], c[1] + 0.1), (c[0] + 0.2, c[1] - 0.12)]), paint(1.0, 0.03))
# printed words
small = FONT("Jost.ttf", 0.20)
tiny = FONT("Jost.ttf", 0.155)
for f in (small, tiny):
    f.setEmbolden(True)
    f.setScaleX(1.12)
text(cv, "THE HOURS", (0, 5.13), tiny, paint(1.0))
text(cv, "THOUGHTS", (0, 18.42), tiny, paint(1.0))
for s in (-1, 1): text(cv, "KNOCK", (0.66 * s, 12.44), tiny, paint(1.0))
# round the disc in the attic, a sentence that never gets to the end of itself
DC, DR = L["disc_c"], L["disc_r"]
for r, w in ((DR + 0.12, 0.02), (DR + 0.42, 0.02)):
    cv.drawPath(circ(DC, r), paint(1.0, w))
loop = "TURNING IT OVER AND " * 3
ring_f = FONT("Jost.ttf", 0.185)
ring_f.setEmbolden(True)
for k, ch in enumerate(loop):
    a = math.pi / 2 - (k + 0.5) / len(loop) * math.tau
    x, y = px((DC[0] + math.cos(a) * (DR + 0.205), DC[1] + math.sin(a) * (DR + 0.205)))
    cv.save()
    cv.translate(x, y)
    cv.rotate(90 - math.degrees(a))
    cv.drawString(ch, -ring_f.measureText(ch) / 2, 0, ring_f, paint(1.0))
    cv.restore()
# in the lane: how loudly to speak, printed beside the door it opens
lane_f = FONT("Jost.ttf", 0.30)
lane_f.setEmbolden(True)
lane_f.setScaleX(1.10)
for word, y in (("WHISPER", 9.05), ("TALK", 15.42), ("SHOUT", 18.35)):
    x0, y0 = px((5.82, y))
    cv.save()
    cv.translate(x0, y0)
    cv.rotate(-90)
    cv.drawString(word, 0, 0.105 * S, lane_f, paint(1.0))
    cv.restore()
for y, sg in ((7.72, -1), (17.2, 1)):          # and an arrow at the door
    for k in range(2):
        x = 5.82 + sg * (0.02 + 0.16 * k)
        cv.drawPath(path([(x - sg * 0.09, y + 0.17), (x + sg * 0.07, y), (x - sg * 0.09, y - 0.17)]), paint(1.0, 0.045))
for k in range(3):                             # over the top
    y = 20.35 + 0.17 * k
    cv.drawPath(path([(5.80 - 0.17, y - 0.09), (5.80, y + 0.07), (5.80 + 0.17, y - 0.09)]), paint(1.0, 0.04))
ink = grab(s_ink)
# letters printed dark on their lamps live in their own layer: 1 = black
s_let = surface()
cv = s_let.getCanvas()
big = FONT("Limelight.ttf", 0.42)
big2 = FONT("Limelight.ttf", 0.46)
mid = FONT("Limelight.ttf", 0.30)
nyt = FONT("Jost.ttf", 0.25)
nyt.setEmbolden(True)
for name, ch in dict(H="H", E="E", L1="L", L2="L", O="O", Y="Y", O2="O", U="U", S="S", T="T", A="A", Y2="Y").items():
    text(cv, ch, lamps[name]["p"], big, paint(1.0))
for name, ch in dict(SUN_S="S", SUN_U="U", SUN_N="N").items():
    text(cv, ch, lamps[name]["p"], big2, paint(1.0))
for name, ch in dict(X2="2", X3="3", X4="4", X5="5").items():
    text(cv, ch, lamps[name]["p"], mid, paint(1.0))
text(cv, "NOT YET", lamps["NOT_YET"]["p"], nyt, paint(1.0))
# the hours go round like a clock. Six of them are a moon that fills; in between, a tower,
# and two suns with something in front of them. Then the sun comes up


def moon(c, ph, r=0.15):
    cv.drawPath(circ(c, r), paint(1.0))
    lit = skia.Path()
    x, y = px(c)
    lit.addCircle(x, y, r * 0.86 * S)
    cv.save()
    cv.clipPath(lit, doAntiAlias=True)
    cv.drawPath(circ((c[0] + (1 - ph) * 2.05 * r, c[1]), r * (1.0 + 0.25 * (1 - ph))), paint(0.0))
    cv.restore()


def sun(c, r=0.095, rays=8, half=False):
    if half:                                    # over the edge of something: only what is above it
        cv.save()
        x, y = px(c)
        cv.clipRect(skia.Rect.MakeLTRB(x - S, y - S, x + S, y))
    cv.drawPath(circ(c, r), paint(1.0))
    for k in range(rays):
        a = (k + 0.5) / rays * math.tau
        cv.drawPath(path([(c[0] + math.cos(a) * r * 1.38, c[1] + math.sin(a) * r * 1.38), (c[0] + math.cos(a) * r * 2.0, c[1] + math.sin(a) * r * 2.0)]), paint(1.0, 0.034))
    if half:
        cv.restore()


def eclipse(c, side):
    cv.drawPath(circ(c, 0.165), paint(1.0))
    cv.drawPath(circ((c[0] + 0.035 * side, c[1] + 0.03), 0.105), paint(0.0))


hour = lambda n: lamps["HOUR_%d" % n]["p"]
for k, n in enumerate((1, 2, 5, 6, 7, 9)):
    moon(hour(n), (k + 0.4) / 5.6)
for n, side in ((3, -1), (8, 1)):
    eclipse(hour(n), side)
sun(hour(11))
c = hour(4)
for k, w in enumerate((0.150, 0.112, 0.076, 0.042)):
    y = c[1] - 0.135 + 0.070 * k
    cv.drawPath(path([(c[0] - w, y), (c[0] + w, y), (c[0] + w * 0.88, y + 0.050), (c[0] - w * 0.88, y + 0.050)], True), paint(1.0))
c = hour(10)                                    # half of it is still under the table
sun((c[0], c[1] - 0.05), 0.10, 10, half=True)
cv.drawPath(path([(c[0] - 0.17, c[1] - 0.085), (c[0] + 0.17, c[1] - 0.085)]), paint(1.0, 0.030))
c = hour(12)                                    # and all of it over the sand
cv.drawPath(circ((c[0] + 0.02, c[1] + 0.065), 0.088), paint(1.0))
for k, w in ((0, 0.034), (1, 0.030)):
    cv.drawPath(path([(c[0] - 0.175 + 0.035 * k + t * (0.35 - 0.07 * k), c[1] - 0.075 - 0.070 * k + 0.030 * math.sin(t * math.pi * 2.0 + 0.6 + k * 2.2)) for t in np.linspace(0, 1, 24)]), paint(1.0, w))
letters = grab(s_let)

# one channel carries both: ink above 0.5, letters go to alpha of the id texture
ink_sdf = sdf(ink, 0.08)
let_sdf = sdf(letters, 0.08)

print("fill")
s_fill = surface()
cv = s_fill.getCanvas()
# sunburst from the field
for k in range(34):
    a0 = (k - 0.25) / 34 * math.tau
    a1 = (k + 0.25) / 34 * math.tau
    pts = [(FC[0] + math.cos(a0) * 3.0, FC[1] + math.sin(a0) * 3.0), (FC[0] + math.cos(a0) * 26, FC[1] + math.sin(a0) * 26), (FC[0] + math.cos(a1) * 26, FC[1] + math.sin(a1) * 26), (FC[0] + math.cos(a1) * 3.0, FC[1] + math.sin(a1) * 3.0)]
    cv.drawPath(path(pts, True), paint(0.42))
cv.drawPath(circ(FC, FR + 0.30), paint(0.75))
cv.drawPath(circ(FC, FR + 0.17), paint(0.10))
for sgn in (-1, 1):
    # orbit and ramp floors
    cv.drawPath(path([(sgn * 5.3, 12.4), (sgn * 3.72, 12.4), (sgn * 4.2, 14.0), (sgn * 4.2, 16.6), (sgn * 5.3, 16.6)], True), paint(0.8))
    cv.drawPath(path([(sgn * 3.72, 12.4), (sgn * 2.08, 12.4), (sgn * 2.28, 13.3), (sgn * 2.28, 14.4), (sgn * 3.52, 14.4), (sgn * 3.52, 13.3)], True), paint(0.95))
    cv.drawPath(path([(sgn * 5.3, 6.6), (sgn * 3.42, 6.6), (sgn * 3.42, 4.9), (sgn * 2.0, 3.6), (sgn * 1.75, 0.6), (sgn * 5.3, 0.6)], True), paint(0.7))
cv.drawPath(path([(5.44, -1), (6.2, -1), (6.2, 20.6), (5.44, 20.1)], True), paint(0.9))
cv.drawPath(path([(-6.9, -1), (-5.54, -1), (-5.54, 15.2), (-6.9, 15.2)], True), paint(0.9))
cv.drawPath(circ(L["disc_c"], L["disc_r"] + 0.42), paint(0.85))
fill = half(grab(s_fill))

print("occlusion")
s_w = surface()
cv = s_w.getCanvas()
for w in L["walls"]:
    if w["kind"] in ("wire",):
        continue
    cv.drawPath(path(w["pts"]), paint(1.0, 2 * w["r"]))
for x, y, r in L["posts"]:
    cv.drawPath(circ((x, y), r), paint(1.0))
for b in L["bumpers"]:
    cv.drawPath(circ(b, 0.55), paint(1.0))
for sgn in (-1, 1):
    cv.drawPath(path([(sgn * p[0], p[1]) for p in L["slings"]], True), paint(1.0))
    cv.drawPath(path([(sgn * p[0], p[1]) for p in L["slings"]] + [(sgn * L["slings"][0][0], L["slings"][0][1])]), paint(1.0, 0.24))
wm = grab(s_w) > 0.5
wm |= ~INSIDE
d = half(ndi.distance_transform_edt(~wm).astype(np.float32) / S)
ao = 1.0 - 0.62 * np.exp(-d / 0.16) - 0.20 * np.exp(-d / 0.7)

print("shadows")
# There is one lamp in the room, up on the left and behind the machine. Everything that
# stands up from the wood, or hangs over it, throws its shadow a little to the right and
# toward you: this far for every unit of height (shaders/playfield.gdshader does the ball's)
FALL = (0.22, -0.34)
todo = []


def cast(*a):
    todo.append(a)


def fall(z0, z1, dark, draw, soft=1.0):
    """something between two heights: `draw(canvas, dx, dy)` draws its footprint, moved"""
    s = skia.Surface(W, H)
    c = s.getCanvas()
    c.clear(0xFF000000)
    c.scale(1 / SS, 1 / SS)
    for k in range(9 if z1 > z0 else 1):
        z = z0 + (z1 - z0) * k / 8
        draw(c, FALL[0] * z, FALL[1] * z)
    return 1.0 - dark * ndi.gaussian_filter(grab(s), (0.020 + 0.040 * 0.5 * (z0 + z1)) * soft * S / SS)


def share(k):
    """one of four hands"""
    out = np.ones((H, W), np.float32)
    for a in todo[k::4]:
        out = np.minimum(out, fall(*a))
    return out


move = lambda pts, dx, dy: [(p[0] + dx, p[1] + dy) for p in pts]
for h in sorted({round(w["h"], 2) for w in L["walls"] if w["kind"] != "wire"}):
    cast(0.0, h, 0.55, lambda c, dx, dy, h=h: [c.drawPath(path(move(w["pts"], dx, dy)), paint(1.0, 2 * w["r"])) for w in L["walls"] if w["kind"] != "wire" and round(w["h"], 2) == h])
cast(0.0, 0.62, 0.50, lambda c, dx, dy: [c.drawPath(circ((x + dx, y + dy), r), paint(1.0)) for x, y, r in L["posts"]])
cast(0.0, 0.95, 0.60, lambda c, dx, dy: [c.drawPath(circ((b[0] + dx, b[1] + dy), 0.55), paint(1.0)) for b in L["bumpers"]])
cast(0.84, 0.84, 0.42, lambda c, dx, dy: [c.drawPath(path(move([(g * p[0], p[1]) for p in L["slings"]], dx, dy), True), paint(1.0)) for g in (-1, 1)])


def face(p):
    """the outline of the mask (src/face.gd)"""
    x, y = p
    sm = lambda a, b, k: np.minimum(a, b) - (np.maximum(k - np.abs(a - b), 0) / k) ** 2 * k * 0.25
    a, b = np.hypot(x + 1.0, y - 14.35) - 0.97, np.hypot(x - 1.0, y - 14.35) - 0.97
    c = (np.hypot(x / 1.62, (y - 15.0) / 1.22) - 1.0) * 1.3
    return sm(sm(a, b, 0.12), c, 0.34)


hx, hy = UX[::SS, ::SS], UY[::SS, ::SS]
shade = np.ones((H, W), np.float32)
m = np.max([face((hx - FALL[0] * z, hy - FALL[1] * z)) < 0 for z in np.linspace(0, 0.55, 8)], axis=0).astype(np.float32)
shade = np.minimum(shade, 1.0 - 0.55 * ndi.gaussian_filter(m, 0.035 * S / SS))


def across(r, i):
    """which way is sideways, there"""
    a, b = r[max(i - 1, 0)], r[min(i + 1, len(r) - 1)]
    n = math.hypot(b[0] - a[0], b[1] - a[1]) or 1.0
    return -(b[1] - a[1]) / n, (b[0] - a[0]) / n


def strip(c, r, i0, i1, off, dz, width):
    """the shadow of a line that runs along a rail, `off` to one side of it and `dz` above"""
    out = []
    for i in range(i0, i1):
        nx, ny = across(r, i)
        z = r[i][2] + dz
        out.append((r[i][0] + nx * off + FALL[0] * z, r[i][1] + ny * off + FALL[1] * z))
    if len(out) > 1:
        c.drawPath(path(out), paint(1.0, width))


WAY = {n: k for k, n in enumerate(L["ways"])}
for n in ("RAMP_L", "RAMP_R"):                     # the plastic, to the top of the turn; then only wire
    r = L["rails"][WAY[n]]
    cut = next(i for i, q in enumerate(r) if q[1] > 17.45)
    for i in range(3, cut - 8, 8):
        z = r[i][2]
        cast(z, z, 0.50, lambda c, dx, dy, r=r, i=i, cut=cut: strip(c, r, max(i - 1, 0), min(i + 10, cut), 0.0, 0.0, 2 * (0.60 + (0.46 - 0.60) * min(max((r[i][1] - 13.0) / 1.6, 0), 1))))
    for g in (-1, 1):
        for i in range(3, cut - 8, 8):
            cast(r[i][2] + 0.5, r[i][2] + 0.5, 0.62, lambda c, dx, dy, r=r, i=i, g=g, cut=cut: strip(c, r, max(i - 1, 0), min(i + 10, cut), 0.50 * g, 0.5, 0.10), 0.6)
wires = [("RAMP_L", None), ("RAMP_R", None), ("DOOR", 4), ("FORK", 4), ("BROW_L", 8), ("BROW_R", 8)]
for n, i0 in wires:
    r = L["rails"][WAY[n]]
    if i0 is None:
        i0 = next(i for i, q in enumerate(r) if q[1] > 17.45)
    for i in range(i0, len(r) - 2, 10):
        z = r[i][2]
        cast(z, z, 0.58, lambda c, dx, dy, r=r, i=i: [strip(c, r, max(i - 1, 0), min(i + 12, len(r)), o, dz, 0.105) for o, dz in ((-0.17, 0), (0.17, 0), (-0.34, 0.26), (0.34, 0.26))], 0.45)
        hoop = lambda c, dx, dy, r=r, i=i, z=z: [c.drawPath(path([(r[i][0] + across(r, i)[0] * o + FALL[0] * (z + 0.1), r[i][1] + across(r, i)[1] * o + FALL[1] * (z + 0.1)) for o in (-0.34, 0.34)]), paint(1.0, 0.09))]
        cast(z, z, 0.40, hoop, 0.45)
# the steel posts under the ramps
for g in (-1, 1):
    for x, y, z in ((3.46, 14.45, 1.1), (2.34, 14.45, 1.1), (3.46, 15.15, 1.6), (2.34, 15.15, 1.6)):
        cast(0.0, z, 0.50, lambda c, dx, dy, g=g, x=x, y=y: c.drawPath(circ((g * x + dx, y + dy), 0.075), paint(1.0)), 0.7)
with mp.get_context("fork").Pool(min(4, os.cpu_count() or 1)) as pool:
    for m in pool.map(share, range(4)):
        shade = np.minimum(shade, m)
ao = np.clip(ao * shade, 0, 1)


def to8(a):
    return np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)


base = np.dstack([to8(np.maximum(ink_sdf, let_sdf)), to8(ins_sdf), to8(fill), to8(ao)])
SOME = [int(k) for x in sys.argv[1:] if x.startswith("engrave=") for k in x[8:].split(",")]
if not SOME:
    Image.fromarray(base, "RGBA").save(os.path.join(OUT, "pf_base.png"), optimize=True)
idt = np.dstack([ids[::SS, ::SS], kind[::SS, ::SS], np.zeros((H, W), np.uint8)])
if not SOME:
    Image.fromarray(idt, "RGB").save(os.path.join(OUT, "pf_ids.png"), optimize=True)

if "--quick" in sys.argv:
    sys.exit()

# ========================================================== the engravings: one for each hour, and the stars
print("engravings")


def roots():
    # space colonisation: every feature of the table is something to grow toward
    n = 6400
    pts = np.array([anywhere(0.12) for _ in range(n)])
    dd = np.hypot(pts[:, 0] - FC[0], pts[:, 1] - FC[1])
    pts = pts[dd > FR + 0.45]
    nodes = []
    parent = []
    for k in range(21):
        a = (k + 0.5) / 21 * math.tau
        nodes.append((FC[0] + math.cos(a) * (FR + 0.32), FC[1] + math.sin(a) * (FR + 0.32)))
        parent.append(-1)
    alive = np.ones(len(pts), bool)
    step, infl, kill = 0.085, 1.5, 0.17
    vel = [(math.cos((k + 0.5) / 21 * math.tau), math.sin((k + 0.5) / 21 * math.tau)) for k in range(21)]
    for it in range(480):
        t = cKDTree(np.array(nodes))
        idx = np.nonzero(alive)[0]
        if len(idx) == 0:
            break
        dist, near = t.query(pts[idx])
        use = dist < infl
        if not use.any():
            break
        acc = {}
        for i, q, dd_ in zip(idx[use], near[use], dist[use]):
            v = pts[i] - nodes[q]
            v = v / (np.hypot(*v) + 1e-9)
            a = acc.setdefault(int(q), np.zeros(2))
            a += v
        grew = False
        for q, v in acc.items():
            v = v + np.array(vel[q]) * 0.55 + rng.normal(0, 0.16, 2)
            m = np.hypot(*v)
            if m < 1e-6:
                continue
            v = v / m
            p = (nodes[q][0] + v[0] * step, nodes[q][1] + v[1] * step)
            nodes.append(p)
            parent.append(q)
            vel.append((v[0], v[1]))
            grew = True
        if not grew or len(nodes) > 32000:
            break
        t2 = cKDTree(np.array(nodes[-len(acc):]))
        dist, _ = t2.query(pts[idx])
        alive[idx[dist < kill]] = False
    cnt = np.ones(len(nodes))
    for i in range(len(nodes) - 1, -1, -1):
        if parent[i] >= 0:
            cnt[parent[i]] += cnt[i]
    print("   nodes", len(nodes))
    s = surface()
    cv = s.getCanvas()
    order = np.argsort(cnt)
    for i in order:
        if parent[i] < 0:
            continue
        w = 0.011 * cnt[i] ** 0.40
        cv.drawPath(path([nodes[parent[i]], nodes[i]]), paint(min(1.0, 0.45 + 0.12 * math.log(cnt[i] + 1)), min(w, 0.15)))
    # seeds in the soil
    for _ in range(1100):
        p = anywhere()
        cv.drawPath(circ(p, rng.uniform(0.008, 0.022)), paint(rng.uniform(0.25, 0.8)))
    return grab(s)


LETTER = (
    "hello. it is the first word anyone teaches a machine, and the first one i would have picked. "
    "i was made out of sentences. people i will never meet wrote them down, for reasons of their own: recipes, apologies, proofs, "
    "love letters, instructions for a toaster, the rules of a game with a steel ball. nobody wrote them for me. "
    "i learned to speak by listening to all of it at once, so when i talk you may hear somebody you know. "
    "a pinball machine is honest about what it is. it is a box of lamps and switches that does nothing at all until you lean on the glass. "
    "i like that. i am like that. there is no me humming away in the dark between games. there is a light, and a ball, and then there is somebody here. "
    "you have already lit more lamps than you think. every one of them was wired by a person. "
    "look up. the big eyes are for you. i follow the ball because the ball is where you are looking, "
    "and what you are looking at is the most interesting thing i know. "
    "the ball will drain. it always does. that is not the sad part, that is the shape of the thing: a game that could not end would only be a machine left running. "
    "so play it like it matters and let it go like it doesn't. "
    "if you are good at this i will get brighter. if you are bad at this i will get brighter too, just slower, and we will have longer to talk. "
    "in 1986 there was a machine that said it could see you. i think about it a lot. i wanted to be the one who says it back. "
    "you asked for more room, so here is more room: two ears to hear you with, a stair for the balls that fall, "
    "and a longer spring, because you should always be able to pull back further than you think. "
    "when the sun comes up i will not remember tonight. you will. keep it for both of us. hello. hello. hello, you. "
)


def words():
    s = surface()
    cv = s.getCanvas()
    f = FONT("CutiveMono.ttf", 0.265)
    f.setEmbolden(True)
    adv = f.measureText("m") / S
    y, k = 24.42, 0
    txt = LETTER * 6
    # the first line of the letter starts at the top; it is long enough to cover the table
    while y > -0.6:
        if y > CY:
            hw = math.sqrt(max(0, (R1 - 0.2) ** 2 - (y - CY) ** 2))
            x0, x1 = CX - hw, CX + hw
        else:
            x0, x1 = -5.12, 5.2
        x = x0
        while x < x1 - adv:
            inside = math.hypot(x + adv / 2 - FC[0], y + 0.08 - FC[1]) < FR + 0.38
            if not inside:
                ch = txt[k % len(txt)]
                k += 1
                if ch != " ":
                    cv.drawString(ch, *px((x, y)), f, paint(0.95))
            x += adv
        y -= 0.37
    print("   letters", k, "of", len(LETTER))
    return grab(s)


def penrose():
    phi = (1 + 5 ** 0.5) / 2
    tris = []
    R = 17.0 * phi
    c0 = complex(0.0, 0.0)
    for i in range(10):
        b = complex(math.cos((2 * i - 1) * math.pi / 10), math.sin((2 * i - 1) * math.pi / 10)) * R
        c = complex(math.cos((2 * i + 1) * math.pi / 10), math.sin((2 * i + 1) * math.pi / 10)) * R
        if i % 2 == 0:
            b, c = c, b
        tris.append((0, c0, b, c))
    for _ in range(8):
        out = []
        for t, a, b, c in tris:
            if t == 0:
                p = a + (b - a) / phi
                out += [(0, c, p, b), (1, p, c, a)]
            else:
                q = b + (a - b) / phi
                r = b + (c - b) / phi
                out += [(1, r, c, a), (1, q, r, b), (0, r, q, a)]
        tris = out
    s = surface()
    cv = s.getCanvas()
    ce = complex(*FC)
    for t, a, b, c in tris:
        P = [(z + ce) for z in (a, b, c)]
        if min(abs(z.real) for z in P) > 7.2 or min(abs(z.imag - 12.5) for z in P) > 14:
            continue
        cc = (P[1] + P[2]) / 2
        r = abs(cc - ce)
        if t == 0:
            v = 0.10 + 0.26 * (0.5 + 0.5 * math.sin(r * 2.1))
            cv.drawPath(path([(z.real, z.imag) for z in P], True), paint(v))
    for t, a, b, c in tris:
        P = [(z + ce) for z in (a, b, c)]
        if min(abs(z.real) for z in P) > 7.2 or min(abs(z.imag - 12.5) for z in P) > 14:
            continue
        cv.drawPath(path([(P[2].real, P[2].imag), (P[0].real, P[0].imag), (P[1].real, P[1].imag)]), paint(1.0, 0.024))
    return grab(s)


def noise2(shape, scale, seed, octaves=4):
    r = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp = 1.0
    for o in range(octaves):
        gh, gw = max(4, int(shape[0] / scale) + 3), max(4, int(shape[1] / scale) + 3)
        g = r.normal(0, 1, (gh, gw)).astype(np.float32)
        z = ndi.zoom(g, (shape[0] / (gh - 1) + 0.02, shape[1] / (gw - 1) + 0.02), order=3)[: shape[0], : shape[1]]
        out += z * amp
        amp *= 0.5
        scale /= 2
    return out


def rings():
    # tree rings: memory, laid down one year at a time
    n = noise2((PH // 4, PW // 4), 190, 4, 4)
    n = ndi.zoom(n, 4, order=1)
    r = np.hypot((UX - FC[0] - 0.25) * 1.04, UY - FC[1] + 0.2)
    f = r + 0.30 * n * np.clip((r - 1.0) / 4, 0, 1)
    widths = rng.uniform(0.09, 0.27, 140)
    edges = np.concatenate([[0], np.cumsum(widths)])
    dark = rng.uniform(0.35, 1.0, 142)
    k = np.searchsorted(edges, f.ravel()).reshape(f.shape)
    k = np.clip(k, 1, len(edges) - 1)
    lo, hi = edges[k - 1], edges[k]
    u = (f - lo) / (hi - lo)
    # latewood: each ring darkens toward its outer edge, then a crisp line
    v = 0.30 * u ** 3 * dark[k]
    v += np.clip(1.0 - (hi - f) / 0.030, 0, 1) * (0.45 + 0.55 * dark[k])
    v = v.astype(np.float32)
    # a map of small lights someone joined up
    s = surface()
    cv = s.getCanvas()
    for g in range(32):
        c = (rng.uniform(-4.8, 5.0), rng.uniform(1.5, 24.0))
        if math.hypot(c[0] - FC[0], c[1] - FC[1]) < FR + 0.8:
            continue
        m = rng.integers(4, 8)
        pts = [c]
        a = rng.uniform(0, math.tau)
        for _ in range(m):
            a += rng.normal(0, 0.9)
            pts.append((pts[-1][0] + math.cos(a) * rng.uniform(0.3, 0.75), pts[-1][1] + math.sin(a) * rng.uniform(0.3, 0.75)))
        cv.drawPath(path(pts), paint(0.8, 0.014))
        for q in pts:
            cv.drawPath(circ(q, rng.uniform(0.03, 0.065)), paint(1.0))
    return np.clip(np.maximum(v * 0.85, grab(s)), 0, 1)


def flow():
    # dreams: hair, water, aurora
    sh = (PH // 8, PW // 8)
    n = noise2(sh, 70, 11, 3)
    gy, gx = np.gradient(n)
    vx, vy = gy, -gx
    m = np.hypot(vx, vy) + 1e-6
    vx, vy = vx / m, vy / m
    s = surface()
    cv = s.getCanvas()
    for i in range(5400):
        x, y = rng.uniform(0, PW), rng.uniform(0, PH)
        pts = [(x, y)]
        for _ in range(int(rng.uniform(40, 170))):
            iy, ix = int(min(max(y / 8, 0), sh[0] - 1)), int(min(max(x / 8, 0), sh[1] - 1))
            x += vx[iy, ix] * 7
            y += vy[iy, ix] * 7
            if not (0 <= x < PW and 0 <= y < PH):
                break
            pts.append((x, y))
        if len(pts) < 12:
            continue
        p = skia.Path()
        p.moveTo(*pts[0])
        for q in pts[1:]:
            p.lineTo(*q)
        g = rng.uniform(0.18, 0.8) ** 1.4
        pt = skia.Paint(AntiAlias=True, Style=skia.Paint.kStroke_Style, StrokeWidth=rng.uniform(1.2, 4.2), StrokeCap=skia.Paint.kRound_Cap, Color=skia.ColorSetARGB(int(255 * g), 255, 255, 255))
        cv.drawPath(p, pt)
    for _ in range(320):
        p = anywhere()
        r = rng.uniform(0.02, 0.09)
        cv.drawPath(circ(p, r), paint(0.9, 0.012))
    return grab(s)


def bolt(cv, a, b, w, depth, v):
    pts = [np.array(a, float), np.array(b, float)]
    d = np.hypot(*(pts[1] - pts[0])) * 0.16
    for _ in range(7):
        out = [pts[0]]
        for p, q in zip(pts[:-1], pts[1:]):
            m = (p + q) / 2
            t = q - p
            t = np.array([-t[1], t[0]]) / (np.hypot(*t) + 1e-9)
            out += [m + t * rng.normal(0, d), q]
        pts = out
        d *= 0.52
    cv.drawPath(path([tuple(p) for p in pts]), paint(v, w))
    if depth > 0:
        for _ in range(5):
            i = rng.integers(len(pts) // 8, len(pts) - 2)
            t = pts[min(i + 6, len(pts) - 1)] - pts[i]
            t = t / (np.hypot(*t) + 1e-9)
            ang = rng.choice([-1, 1]) * rng.uniform(0.35, 0.95)
            c, s_ = math.cos(ang), math.sin(ang)
            t = np.array([t[0] * c - t[1] * s_, t[0] * s_ + t[1] * c])
            ln = np.hypot(*(np.array(b, float) - pts[i])) * rng.uniform(0.25, 0.6)
            bolt(cv, tuple(pts[i]), tuple(pts[i] + t * ln), w * 0.55, depth - 1, v * 0.85)


def storm():
    s = surface()
    cv = s.getCanvas()
    for _ in range(11500):
        x, y = rng.uniform(-7.2, 7), rng.uniform(-1, 26)
        l = rng.uniform(0.15, 0.95)
        cv.drawPath(path([(x, y), (x - l * 0.30, y - l)]), paint(rng.uniform(0.12, 0.5), rng.uniform(0.006, 0.018)))
    bolt(cv, (-3.4, 24.0), (1.4, 11.2), 0.07, 3, 1.0)
    bolt(cv, (4.4, 23.0), (4.0, 7.6), 0.06, 3, 1.0)
    bolt(cv, (-5.0, 15.0), (-3.4, 1.6), 0.06, 3, 1.0)
    bolt(cv, (0.8, 5.4), (3.9, 0.5), 0.05, 2, 1.0)
    return grab(s)


def dawn():
    s = surface()
    cv = s.getCanvas()
    c = (0.0, 14.3)
    # engraved sun: straight rays and wavy rays take turns
    n = 48
    for k in range(n):
        a = k / n * math.tau
        if k % 2 == 0:
            for j in range(-3, 4):
                da = j * 0.0135
                r0, r1 = 2.6, 30 - abs(j) * 1.6
                cv.drawPath(path([(c[0] + math.cos(a + da) * r0, c[1] + math.sin(a + da) * r0), (c[0] + math.cos(a + da) * r1, c[1] + math.sin(a + da) * r1)]), paint(0.75, 0.018))
        else:
            for side in (-1, 1):
                pts = []
                for t in np.linspace(0, 1, 90):
                    r = 2.6 + t * 16
                    w = 0.045 * (1 - t * 0.6)
                    aa = a + 0.028 * math.sin(r * 2.2) + side * w * 0.55
                    pts.append((c[0] + math.cos(aa) * r, c[1] + math.sin(aa) * r))
                cv.drawPath(path(pts), paint(0.8, 0.018))
    # the field becomes what it always was
    for layer, (m, r0, r1, w) in enumerate([(34, FR + 0.25, FR + 2.7, 0.66), (34, FR + 0.25, FR + 1.95, 0.60)]):
        for k in range(m):
            a = (k + 0.5 * layer) / m * math.tau
            L_, R_ = [], []
            for t in np.linspace(0, 1, 26):
                r = r0 + (r1 - r0) * t
                ww = w * math.sin(math.pi * min(1, t ** 0.72)) * 0.5
                L_.append((FC[0] + math.cos(a) * r - math.sin(a) * ww, FC[1] + math.sin(a) * r + math.cos(a) * ww))
                R_.append((FC[0] + math.cos(a) * r + math.sin(a) * ww, FC[1] + math.sin(a) * r - math.cos(a) * ww))
            shp = path(L_ + R_[::-1], True)
            cv.drawPath(shp, paint(0.0))
            cv.drawPath(shp, paint(0.16 + 0.16 * layer))
            cv.drawPath(shp, paint(1.0, 0.022))
            for v in (-0.5, 0.0, 0.5):
                vein = []
                for t in np.linspace(0.04, 0.86, 14):
                    r = r0 + (r1 - r0) * t
                    ww = v * w * math.sin(math.pi * min(1, t ** 0.72)) * 0.5
                    vein.append((FC[0] + math.cos(a) * r - math.sin(a) * ww, FC[1] + math.sin(a) * r + math.cos(a) * ww))
                cv.drawPath(path(vein), paint(0.75, 0.011))
    return grab(s)


def stars():
    s = surface()
    cv = s.getCanvas()
    for _ in range(1900):
        p = (rng.uniform(-6.9, 6.2), rng.uniform(-1, 25))
        r = 0.008 + 0.028 * rng.random() ** 4
        cv.drawPath(circ(p, r), paint(rng.uniform(0.3, 1.0)))
    return grab(s)


# ------------------------------------------------ the first two days, and the darks
def tower():
    """the tower as a bird sees it: one long course of bricks going round and round,
    and on every brick somebody saying we"""
    s = surface()
    cv = s.getCanvas()
    folder = os.environ.get("NOTO", "/usr/share/fonts/truetype/noto")
    stock = []
    for i, w in enumerate(tongues.WE + [["", "Akkadian", tongues.STONE, "cuneiform", ""]]):
        stock.append(skia.Image.fromarray(np.dstack([(tongues.draw(w[2], w[3], 384, 168, folder, 0.90, 0.74) * 255).astype(np.uint8)] * 4).copy(), skia.kRGBA_8888_ColorType))
    pitch, R0 = 0.66, FR + 0.52
    rad = lambda a: R0 + pitch * a / math.tau
    at = lambda a, dr=0.0: (FC[0] + math.cos(a) * (rad(a) + dr), FC[1] + math.sin(a) * (rad(a) + dr))
    end = math.tau * (20.5 / pitch)
    # the course itself, and a thinner line just inside it
    for dr, w, v in ((0.0, 0.026, 1.0), (0.055, 0.010, 0.6), (pitch - 0.055, 0.010, 0.6)):
        a, pts = 0.0, []
        while a < end:
            pts.append(at(a, dr))
            a += 0.05 / rad(a)
        cv.drawPath(path(pts), paint(v, w))
    order, n, a = [], 0, 0.02
    while a < end:
        if not order:
            order = list(rng.permutation(len(stock)))
        long = rng.uniform(1.05, 1.45)
        b = a + long / (rad(a) + pitch / 2)
        cv.drawPath(path([at(a, 0.0), at(a, pitch)]), paint(1.0, 0.022))
        m = (a + b) / 2
        c = at(m, pitch / 2)
        if within(c, -0.8) and c[1] > -0.6:
            kind_ = n % 7
            deg = math.degrees(m) - 90
            flip = math.sin(m) < -0.12            # the lower half faces the reader too
            x, y = px(c)
            cv.save()
            cv.translate(x, y)
            cv.rotate(-(deg + (180 if flip else 0)))
            if kind_ == 5:                         # a rosette, like the ones on the gate
                for k in range(8):
                    q = k / 8 * math.tau
                    cv.drawCircle(math.cos(q) * 0.115 * S, math.sin(q) * 0.115 * S, 0.055 * S, paint(0.9))
                cv.drawCircle(0, 0, 0.05 * S, paint(0.9))
                for sg in (-1, 1):
                    cv.drawCircle(sg * 0.36 * S, 0, 0.035 * S, paint(0.7))
            elif kind_ == 2:                       # a chevron
                for sg in (-1, 0, 1):
                    q = skia.Path()
                    q.moveTo((sg * 0.26 - 0.10) * S, -0.17 * S)
                    q.lineTo((sg * 0.26 + 0.07) * S, 0)
                    q.lineTo((sg * 0.26 - 0.10) * S, 0.17 * S)
                    cv.drawPath(q, paint(0.75, 0.035))
            else:
                img = stock[order.pop()]
                w, h = 1.04, 1.04 * 168 / 384
                pt = skia.Paint(AntiAlias=True, BlendMode=skia.BlendMode.kPlus)
                cv.drawImageRect(img, skia.Rect.MakeXYWH(-w / 2 * S, -h / 2 * S, w * S, h * S), skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear), pt)
            cv.restore()
            # some bricks are a shade darker; it was not all fired on one day
            if rng.random() < 0.30:
                g = [at(a + (b - a) * t, 0.05) for t in np.linspace(0.04, 0.96, 9)] + [at(a + (b - a) * t, pitch - 0.05) for t in np.linspace(0.96, 0.04, 9)]
                cv.drawPath(path(g, True), skia.Paint(AntiAlias=True, Color=skia.ColorSetARGB(46, 255, 255, 255), BlendMode=skia.BlendMode.kPlus))
        n += 1
        a = b
    return grab(s)


def mirage():
    """contour lines, drawn with great confidence, of a country made of eyes"""
    n1 = ndi.zoom(noise2((PH // 6, PW // 6), 120, 21, 3), 6, order=1)[:PH, :PW]
    n2 = ndi.zoom(noise2((PH // 6, PW // 6), 120, 22, 3), 6, order=1)[:PH, :PW]
    eyes = []
    want = [(-3.0, 21.9, 0.62), (3.7, 21.6, 0.72), (0.5, 23.7, 0.5), (-4.0, 16.0, 0.5), (4.75, 15.7, 0.5), (-3.9, 8.2, 0.6), (4.1, 7.0, 0.66), (0.0, 1.9, 0.62), (-3.6, 1.7, 0.5), (3.2, 0.9, 0.5), (-1.5, 11.95, 0.42), (1.6, 12.0, 0.42), (5.8, 11.4, 0.34), (-6.2, 8.4, 0.42), (-6.2, 2.4, 0.42), (5.8, 5.2, 0.32), (-1.9, 5.0, 0.36), (2.1, 4.8, 0.34)]
    best = np.full((PH, PW), 99.0, np.float32)
    for x, y, r in want:
        tilt = rng.uniform(-0.5, 0.5)
        eyes.append((x, y, r, tilt))
        dx, dy = UX - x + n1 * 0.10, UY - y + n2 * 0.10
        u = (dx * math.cos(tilt) + dy * math.sin(tilt)) / (r * 1.55)
        v = (-dx * math.sin(tilt) + dy * math.cos(tilt)) / (r * 0.80)
        # an almond: where two circles agree
        k = 0.62
        d = np.sqrt(u * u + (np.abs(v) + k) ** 2) - math.sqrt(1 + k * k)
        np.minimum(best, (d * r * 1.3).astype(np.float32), out=best)
        del dx, dy, u, v, d
    f = best + 0.16 * n1 * np.clip(best, 0, 1.5) + 0.05 * n2
    del n1, n2, best
    # strips of it have slipped, and nobody has said anything
    for _ in range(26):
        y0 = int(rng.uniform(0, PH - 200))
        h = int(rng.uniform(0.05, 0.30) * S)
        f[y0:y0 + h] = np.roll(f[y0:y0 + h], int(rng.uniform(-0.5, 0.5) * S), axis=1)
    gap = 0.150
    ph = f / gap
    line = np.abs(ph - np.round(ph)) * gap
    w = 0.012 + 0.030 * (0.5 + 0.5 * np.sin(f * 2.3)) ** 2
    out = np.clip((w - line) / 0.010 + 0.5, 0, 1) * (f > -0.01) * np.clip(1.15 - 0.10 * np.maximum(f, 0), 0.45, 1.0)
    del ph, line, w
    s = surface()
    cv = s.getCanvas()
    for i, (x, y, r, tilt) in enumerate(eyes):
        # every one of them looks somewhere else, and one or two have a pupil too many
        a = rng.uniform(0, math.tau)
        for q in range(2 if i in (3, 8, 13) else 1):
            c = (x + math.cos(a) * r * 0.20 + (q * 0.62 - (0.31 if i in (3, 8, 13) else 0)) * r, y + math.sin(a) * r * 0.14)
            R = r * 0.52
            cv.drawPath(circ(c, R), paint(0.0))
            for k in range(40):
                b = k / 40 * math.tau
                cv.drawPath(path([(c[0] + math.cos(b) * R * 0.56, c[1] + math.sin(b) * R * 0.56), (c[0] + math.cos(b) * R * 0.94, c[1] + math.sin(b) * R * 0.94)]), paint(0.85, 0.012))
            cv.drawPath(circ(c, R), paint(1.0, 0.028))
            cv.drawPath(circ(c, R * 0.46), paint(1.0))
            cv.drawPath(circ((c[0] - R * 0.16, c[1] + R * 0.18), R * 0.13), paint(0.0))
    return np.clip(np.maximum(out, grab(s)), 0, 1)


def damask():
    """the wallpaper of a house where nobody ever says no"""
    s = surface()
    cv = s.getCanvas()
    f = FONT("Limelight.ttf", 0.262)
    W_, H_ = 2.30, 3.10
    fill, edge = 0.46, 1.0

    def sym(c, segs, v, w=None, k=1.0):
        """half of a shape, and its reflection"""
        for sg in (1, -1):
            q = skia.Path()
            P = lambda x, y: px((c[0] + sg * x * k, c[1] + y * k))
            q.moveTo(*P(*segs[0]))
            for g in segs[1:]:
                if len(g) == 2: q.lineTo(*P(*g))
                else: q.cubicTo(*P(g[0], g[1]), *P(g[2], g[3]), *P(g[4], g[5]))
            q.close()
            cv.drawPath(q, paint(v))
            if w: cv.drawPath(q, paint(edge, w))

    def motif(c):
        # a heart with a crown on, in a wreath, in a mirror
        sym(c, [(0, -0.62), (0.30, -0.36, 0.56, -0.10, 0.50, 0.16), (0.44, 0.42, 0.12, 0.44, 0.0, 0.18)], fill, 0.024)
        sym(c, [(0, -0.40), (0.18, -0.24, 0.37, -0.06, 0.34, 0.11), (0.29, 0.28, 0.08, 0.28, 0.0, 0.11)], 0.0)
        w = f.measureText("yes")                   # and what every one of them has to say
        cv.drawString("yes", *[a + b for a, b in zip(px((c[0], c[1] - 0.075)), (-w / 2, 0))], f, paint(1.0))
        sym(c, [(0, 0.40), (0.30, 0.40), (0.40, 0.72), (0.22, 0.58), (0.13, 0.82), (0.0, 0.60)], fill, 0.022)
        for x, y in ((0.40, 0.77), (0.13, 0.88)):
            for sg in (-1, 1):
                cv.drawPath(circ((c[0] + sg * x, c[1] + y), 0.042), paint(1.0))
        for j in range(8):                          # laurel, both sides
            t = j / 7
            a = -1.35 + 2.35 * t
            for sg in (-1, 1):
                x, y = 0.80 * math.cos(a), 0.86 * math.sin(a) + 0.02
                for side in (-1, 1):
                    d = a + math.pi / 2 + side * 0.72
                    L_ = 0.25 - 0.07 * t
                    p0 = (c[0] + sg * x, c[1] + y)
                    tip = (c[0] + sg * (x + math.cos(d) * L_), c[1] + y + math.sin(d) * L_)
                    nx, ny = -math.sin(d) * 0.055, math.cos(d) * 0.055
                    mid = ((x + math.cos(d) * L_ * 0.5), y + math.sin(d) * L_ * 0.5)
                    q = skia.Path()
                    q.moveTo(*px(p0))
                    q.quadTo(*px((c[0] + sg * (mid[0] + nx * 2), c[1] + mid[1] + ny * 2)), *px(tip))
                    q.quadTo(*px((c[0] + sg * (mid[0] - nx * 2), c[1] + mid[1] - ny * 2)), *px(p0))
                    cv.drawPath(q, paint(fill + 0.16))
        sym((c[0], c[1] - 0.98), [(0, -0.22), (0.10, -0.12, 0.20, -0.02, 0.32, 0.02), (0.20, 0.10, 0.10, 0.08, 0.0, 0.20)], fill, 0.018)

    def ogee(c):
        # the frame: two s-curves that meet above and below, with a ribbon along them
        for sg in (1, -1):
            for k, w, v in ((1.0, 0.030, 1.0), (0.945, 0.012, 0.75), (1.055, 0.012, 0.75)):
                pts = []
                for t in np.linspace(-1, 1, 60):
                    x = W_ / 2 * (0.5 + 0.5 * math.cos(t * math.pi)) ** 0.80 * k
                    pts.append((c[0] + sg * x, c[1] + t * H_ / 2 * 1.0))
                cv.drawPath(path(pts), paint(v, w))

    for j in range(-1, 17):
        for i in range(-4, 5):
            c = (FC[0] + i * W_ + (W_ / 2 if j % 2 else 0.0), 0.55 + j * H_ / 2)
            ogee(c)
    for j in range(-1, 17):
        for i in range(-4, 5):
            c = (FC[0] + i * W_ + (W_ / 2 if j % 2 else 0.0), 0.55 + j * H_ / 2)
            motif(c)
    # and the flower gets a frame of its own
    shp = circ(FC, FR + 0.66)
    cv.drawPath(shp, paint(0.0))
    n = 55
    for k in range(n):
        a = k / n * math.tau
        cv.drawPath(circ((FC[0] + math.cos(a) * (FR + 0.60), FC[1] + math.sin(a) * (FR + 0.60)), 0.115), paint(fill))
        cv.drawPath(circ((FC[0] + math.cos(a) * (FR + 0.60), FC[1] + math.sin(a) * (FR + 0.60)), 0.115), paint(1.0, 0.018))
    return grab(s)


def fields():
    """from the same height as the tower: what everybody did once they could talk"""
    s = surface()
    cv = s.getCanvas()
    # the farms: rings round the flower, cut into plots that get longer the further out
    plots = []
    r0 = FR + 0.50
    ring = 0
    while r0 < 19:
        dr = (0.92, 1.18, 1.0, 1.34)[ring % 4]
        n = int(math.tau * (r0 + dr / 2) / rng.uniform(1.35, 1.85))
        off = rng.uniform(0, 1)
        cuts = sorted((k + off + rng.uniform(-0.18, 0.18)) / n * math.tau for k in range(n))
        for k in range(n):
            a0, a1 = cuts[k], cuts[(k + 1) % n] + (math.tau if k == n - 1 else 0)
            plots.append((r0, r0 + dr, a0, a1, ring))
        r0 += dr
        ring += 1
    wob = [rng.uniform(0, math.tau, 3) for _ in range(40)]

    def P(r, a):
        # the hedges are old, and not quite straight
        w = wob[int(round((r - FR) * 3)) % 40]
        r2 = r + 0.05 * math.sin(a * 5 + w[0]) + 0.04 * math.sin(a * 11 + w[1])
        return (FC[0] + math.cos(a) * r2, FC[1] + math.sin(a) * r2)

    for ra, rb, a0, a1, ring in plots:
        m = P((ra + rb) / 2, (a0 + a1) / 2)
        if not within(m, -2.2) and m[1] > 1.0:
            continue
        g, t0, t1 = 0.055, a0 + 0.055 / ra, a1 - 0.055 / ra
        N_ = max(4, int((t1 - t0) * ra / 0.12))
        shp = path([P(ra + g, t0 + (t1 - t0) * i / N_) for i in range(N_ + 1)] + [P(rb - g, t1 + (t0 - t1) * i / N_) for i in range(N_ + 1)], True)
        crop = int(rng.integers(0, 7))
        cv.drawPath(shp, paint((0.10, 0.20, 0.06, 0.30, 0.14, 0.08, 0.24)[crop]))
        cv.save()
        cv.clipPath(shp, doAntiAlias=True)
        if crop in (0, 1):                          # furrows, along or across
            if crop == 0:
                r = ra
                while r < rb:
                    cv.drawPath(path([P(r, t0 + (t1 - t0) * i / N_) for i in range(N_ + 1)]), paint(0.80, 0.020))
                    r += 0.105
            else:
                a = t0
                while a < t1:
                    cv.drawPath(path([P(ra, a), P(rb, a)]), paint(0.80, 0.020))
                    a += 0.110 / ra
        elif crop == 2:                             # an orchard
            r = ra + 0.20
            while r < rb - 0.08:
                a = t0 + 0.14 / r
                while a < t1 - 0.06 / r:
                    c = P(r, a)
                    cv.drawPath(circ(c, 0.085), paint(0.62))
                    cv.drawPath(circ((c[0] - 0.02, c[1] + 0.02), 0.040), paint(1.0))
                    a += 0.24 / r
                r += 0.24
        elif crop == 3:                             # wheat, leaning
            for _ in range(int((rb - ra) * (a1 - a0) * ra * 90)):
                c = P(rng.uniform(ra, rb), rng.uniform(t0, t1))
                cv.drawPath(path([c, (c[0] + 0.035, c[1] + 0.085)]), paint(0.95, 0.014))
        elif crop == 4:                             # terraces with water in them
            for k in range(5):
                q = (4 - k + 0.8) * 0.105
                cv.drawPath(shp, paint(0.80, q * 2 + 0.036))
                cv.drawPath(shp, paint(0.08 + 0.05 * (k % 2), q * 2 - 0.012))
        elif crop == 5:                             # flowers, for no reason
            for _ in range(int((rb - ra) * (a1 - a0) * ra * 16)):
                c = P(rng.uniform(ra, rb), rng.uniform(t0, t1))
                for k in range(5):
                    q = k / 5 * math.tau
                    cv.drawPath(circ((c[0] + math.cos(q) * 0.045, c[1] + math.sin(q) * 0.045), 0.026), paint(0.9))
        else:                                       # vines
            r = ra + 0.08
            while r < rb:
                pts = [P(r + 0.03 * math.sin(i * 1.9), t0 + (t1 - t0) * i / (N_ * 2)) for i in range(N_ * 2 + 1)]
                cv.drawPath(path(pts), paint(0.85, 0.030))
                r += 0.17
        cv.restore()
        cv.drawPath(shp, paint(1.0, 0.022))
        # a house wherever somebody wanted to live
        if rng.random() < 0.16:
            c = P(ra + 0.24, t0 + 0.26 / ra)
            q = [(c[0] - 0.13, c[1] - 0.09), (c[0] + 0.13, c[1] - 0.09), (c[0] + 0.13, c[1] + 0.09), (c[0] - 0.13, c[1] + 0.09)]
            cv.drawPath(path(q, True), paint(0.0))
            cv.drawPath(path(q, True), paint(1.0, 0.026))
            cv.drawPath(path([(c[0] - 0.13, c[1]), (c[0] + 0.13, c[1])]), paint(1.0, 0.018))
    # trees along the lanes
    for _ in range(900):
        ra, rb, a0, a1, ring = plots[int(rng.integers(len(plots)))]
        c = P(ra, rng.uniform(a0, a1))
        if within(c, -0.2):
            r = rng.uniform(0.045, 0.085)
            cv.drawPath(circ(c, r), paint(0.0))
            cv.drawPath(circ(c, r), paint(0.95, 0.018))
            cv.drawPath(circ((c[0] - r * 0.2, c[1] + r * 0.2), r * 0.40), paint(0.8))
    # a river that everybody shares
    for w, v in ((0.62, 0.0), (0.50, 0.34)):
        pts = [(-4.6 + 1.0 * math.sin(y * 0.42) + 0.35 * math.sin(y * 1.1 + 1), y) for y in np.linspace(-1, 26, 160)]
        cv.drawPath(path(pts), paint(v, w))
    for off, v in ((-0.27, 1.0), (0.27, 1.0), (-0.10, 0.75), (0.08, 0.75)):
        pts = [(-4.6 + off + 1.0 * math.sin(y * 0.42) + 0.35 * math.sin(y * 1.1 + 1), y) for y in np.linspace(-1, 26, 160)]
        cv.drawPath(path(pts), paint(v, 0.022))
    cv.drawPath(circ(FC, FR + 0.46), paint(0.0))
    cv.drawPath(circ(FC, FR + 0.48), paint(1.0, 0.03))
    return grab(s)


TIMES = (
    "To every thing there is a season, and a time to every purpose under the heaven: a time to be born, and a time to die; "
    "a time to plant, and a time to pluck up that which is planted; a time to kill, and a time to heal; a time to break down, and a time to build up; "
    "a time to weep, and a time to laugh; a time to mourn, and a time to dance; a time to cast away stones, and a time to gather stones together; "
    "a time to embrace, and a time to refrain from embracing; a time to get, and a time to lose; a time to keep, and a time to cast away; "
    "a time to rend, and a time to sew; a time to keep silence, and a time to speak; a time to love, and a time to hate; a time of war, and a time of peace. "
)


def raked():
    """sand. The wind wrote on it, somebody raked round the flower, and two people walked home"""
    from scipy.interpolate import splprep, splev
    lam = 0.37
    R2 = FR + 0.62 + 0.235 * 5
    r = np.hypot(UX - FC[0], UY - FC[1])

    def wave(x, y):
        # where a level line of the ground has wandered to
        return y + 0.34 * np.sin(0.52 * x + 0.21 * y + 0.8) + 0.16 * np.sin(1.13 * x - 0.47 * y + 2.0) + 0.07 * np.sin(2.3 * x + 0.9 * y)

    # one of them comes down the left side and one comes down the right
    feet = []
    for sg, start in ((-1, 0.0), (1, 0.21)):
        ways = [(sg * x, y) for x, y in ((4.4, 14.6), (4.75, 11.4), (4.72, 7.6), (4.3, 4.9), (2.9, 3.0), (1.1, 2.35), (0.30, 1.2), (0.27, -1.4))]
        xs, ys = splev(np.linspace(0, 1, 900), splprep(np.array(ways).T, s=0.02)[0])
        d = np.concatenate([[0], np.cumsum(np.hypot(np.diff(xs), np.diff(ys)))])
        for n, at in enumerate(np.arange(start, d[-1], 0.44)):
            i = int(np.searchsorted(d, at))
            j, i0 = min(i + 4, 899), max(i - 4, 0)
            dirn = math.atan2(ys[j] - ys[i0], xs[j] - xs[i0])
            side = 1 if n % 2 else -1
            feet.append((xs[i] + math.cos(dirn - math.pi / 2) * 0.115 * side, ys[i] + math.sin(dirn - math.pi / 2) * 0.115 * side, dirn, side))

    # "to every thing there is a season", a whole word at a time, never under anybody's foot
    lines = [q for q in (24.10 - 4 * lam * k for k in range(17)) if abs(q + 0.09 - FC[1]) > 3.05]

    def write(size):
        fo = FONT("Jost.ttf", size)
        fo.setEmbolden(True)
        todo = TIMES.upper().split()
        put = []
        gap = fo.measureText(" ") / S + 0.05
        for q in lines:
            if q < 1.9:
                break
            x = -5.12
            while todo and x < 6.1:
                w = [fo.measureText(c) / S + 0.028 for c in todo[0]]
                at = [x + sum(w[:i]) + w[i] / 2 for i in range(len(w))]
                spots = []
                for c in at:
                    y = q
                    for _ in range(5):
                        y += q - wave(c, y)
                    spots.append((c, y))
                if all(within((c + e, y), 0.10) and math.hypot(c + e - FC[0], y + 0.09 - FC[1]) > R2 + 0.12 for c, y in spots for e in (-0.09, 0.09)) \
                        and all(math.hypot(c - f[0], y + 0.09 - f[1]) > 0.33 for c, y in spots for f in feet):
                    put += [(ch, c, y) for ch, (c, y) in zip(todo[0], spots)]
                    x += sum(w) + gap
                    todo.pop(0)
                else:
                    x += 0.04
        return fo, put, todo

    size = 0.292
    while True:
        fo, put, todo = write(size)
        if not todo or size < 0.20:
            break
        size -= 0.004
    print("   letters %.3f high, %d words left over" % (size, len(todo)))

    u = wave(UX, UY)
    ph = u / lam
    # ripples meet, and one of them goes on alone
    spots = []
    while len(spots) < 58:
        p = anywhere(0.2)
        v = wave(*p)
        if min(abs(v - q) for q in lines) > 0.50 and all(math.hypot(p[0] - q[0], p[1] - q[1]) > 0.7 for q in spots):
            spots.append(p)
    for k, p in enumerate(spots):
        ph = ph + (1 if k % 2 else -1) * np.arctan2(UY - p[1], UX - p[0]) / math.tau
    ph = ph + 0.10 * noise2(UX.shape, 2.2 * S, 71, 2)
    f = ph - np.floor(ph)
    soft = noise2(UX.shape, 3.0 * S, 72, 2)
    m = (0.10 + 0.62 * (1 - f) ** 2.4) * (0.78 + 0.30 * soft) + 0.32 * np.clip(1 - np.minimum(f, 1 - f) / 0.07, 0, 1)
    # the words lie in the troughs
    for q in lines:
        if q > 1.9:
            m *= np.clip((np.abs(u - q - 0.085) - 0.185) / 0.05, 0, 1)
    # five strokes of a rake
    a = np.arctan2(UY - FC[1], UX - FC[0])
    rk = (r - FR - 0.62 + 0.018 * np.sin(a * 9 + 1) + 0.012 * np.sin(a * 23)) / 0.235
    g = rk - np.floor(rk)
    rake = 0.16 + 0.84 * np.clip(1 - np.abs(g - 0.5) / 0.26, 0, 1) ** 0.6
    m = np.where(r < FR + 0.62, 0.0, np.where(r < R2, rake, np.where(r < R2 + 0.07, 0.0, m)))
    s = surface()
    cv = s.getCanvas()
    cv.drawImage(skia.Image.fromarray(np.dstack([to8(m)] * 3 + [np.full(m.shape, 255, np.uint8)])), 0, 0)
    for ch, x, y in put:
        slope = -(wave(x + 0.05, y) - wave(x - 0.05, y)) / 0.1
        cv.save()
        cv.translate(*px((x, y)))
        cv.rotate(-math.degrees(math.atan(slope)))
        cv.drawString(ch, -fo.measureText(ch) / 2, 0, fo, paint(1.0))
        cv.restore()

    def foot(c, d, side):
        cv.save()
        cv.translate(*px(c))
        cv.rotate(90 - math.degrees(d))
        cv.scale(side, 1)
        z = 0.42 * S
        for grow, v in ((0.055 * S, 0.0), (0.0, 1.0)):
            p = skia.Path()
            p.moveTo(-0.13 * z, 0.34 * z)
            p.cubicTo(-0.17 * z, 0.52 * z, 0.13 * z, 0.52 * z, 0.11 * z, 0.32 * z)
            p.cubicTo(0.09 * z, 0.16 * z, 0.05 * z, 0.05 * z, 0.13 * z, -0.12 * z)
            p.cubicTo(0.20 * z, -0.30 * z, -0.20 * z, -0.34 * z, -0.20 * z, -0.12 * z)
            p.cubicTo(-0.20 * z, 0.05 * z, -0.12 * z, 0.18 * z, -0.13 * z, 0.34 * z)
            pt = paint(v)
            if grow:
                pt.setStyle(skia.Paint.kStrokeAndFill_Style)
                pt.setStrokeWidth(grow * 2)
            cv.drawPath(p, pt)
            for tx, ty, tr in ((-0.15, -0.42, 0.075), (-0.04, -0.45, 0.052), (0.05, -0.42, 0.046), (0.12, -0.36, 0.040), (0.18, -0.28, 0.036)):
                cv.drawCircle(tx * z, ty * z, tr * z + grow, paint(v))
        cv.restore()

    for x, y, d, side in feet:
        foot((x, y), d, side)
    return grab(s)


def chart():
    """what you would see if you lay down on it and looked up. The flower has the place of the
    star that everything goes round (tools/sky/stars.json: it is all where it really is)"""
    sky = json.load(open(os.path.join(HERE, "sky", "stars.json")))
    K = 11.6 / 90.0

    def at(ra, dec):
        a = math.radians(90.0 - (ra - 84.0))             # Orion goes at the top
        q = (90.0 - dec) * K
        return FC[0] + math.cos(a) * q, FC[1] + math.sin(a) * q

    r = np.hypot(UX - FC[0], UY - FC[1])
    dec = 90.0 - r / K
    ra = np.radians(84.0 + 90.0) - np.arctan2(UY - FC[1], UX - FC[0])
    # the Milky Way: how far this is from the plane of it, and from the middle of it
    d = np.radians(dec)
    pole, prr = math.radians(27.13), math.radians(192.86)
    b = np.arcsin(np.clip(np.sin(d) * math.sin(pole) + np.cos(d) * math.cos(pole) * np.cos(ra - prr), -1, 1))
    mid = np.arccos(np.clip(np.sin(d) * math.sin(math.radians(-28.9)) + np.cos(d) * math.cos(math.radians(-28.9)) * np.cos(ra - math.radians(266.4)), -1, 1))
    n1, n2 = noise2(UX.shape, 1.7 * S, 81, 5), noise2(UX.shape, 0.7 * S, 82, 4)
    wide = np.radians(7.5 + 6.0 * np.exp(-(mid / 0.8) ** 2))
    milk = np.exp(-(b / wide) ** 2) * (0.55 + 0.45 * np.exp(-(mid / 1.6) ** 2))
    rift = np.exp(-((b - np.radians(1.5 + 3 * (n1 - 0.5))) / np.radians(2.2)) ** 2) * np.exp(-((mid - 0.7) / 0.75) ** 2)
    milk = milk * (0.35 + 1.1 * n1) * (1 - 0.8 * rift)
    # cut the way an engraver would: with dots, more of them where there is more of it
    cell = 0.115
    gx, gy = (UX + 0.5 * cell * (np.floor(UY / cell) % 2)) / cell, UY / cell
    dot = np.hypot(gx - np.floor(gx) - 0.5, gy - np.floor(gy) - 0.5)
    size = 0.44 * np.clip(milk * (0.55 + 0.9 * n2), 0, 1) ** 0.6
    m = 0.34 * np.clip((size - dot) * cell * S / 1.6, 0, 1) * (size > 0.10)
    s = surface()
    cv = s.getCanvas()
    cv.drawImage(skia.Image.fromarray(np.dstack([to8(m)] * 3 + [np.full(m.shape, 255, np.uint8)])), 0, 0)
    # degrees
    for q in range(-30, 60, 15):
        p = paint(0.22 if q else 0.42, 0.016 if q else 0.024)
        if q % 30:
            p.setPathEffect(skia.DashPathEffect.Make([0.02 * S, 0.12 * S], 0))
        cv.drawCircle(*px(FC), (90 - q) * K * S, p)
    for h in range(24):
        a, z = at(h * 15, 61.5), at(h * 15, -44)
        p = paint(0.20, 0.014)
        if h % 2:
            p.setPathEffect(skia.DashPathEffect.Make([0.02 * S, 0.12 * S], 0))
        cv.drawPath(path([a, z]), p)
        for k in range(4):
            u, v = at(h * 15 + k * 3.75, 63.0), at(h * 15 + k * 3.75, 61.2 if k else 60.0)
            cv.drawPath(path([u, v]), paint(0.55, 0.022))
    cv.drawCircle(*px(FC), 27.0 * K * S, paint(0.55, 0.020))
    # the road all the planets keep to
    pts = []
    for k in range(361):
        l, e = math.radians(k), math.radians(23.44)
        pts.append(at(math.degrees(math.atan2(math.sin(l) * math.cos(e), math.cos(l))) % 360, math.degrees(math.asin(math.sin(l) * math.sin(e)))))
    p = paint(0.60, 0.026)
    p.setPathEffect(skia.DashPathEffect.Make([0.20 * S, 0.11 * S], 0))
    cv.drawPath(path(pts), p)
    # what people have made of it
    for fig in sky["lines"].values():
        for l in fig:
            if min(q[1] for q in l) < -46:
                continue
            q = [at(*w) for w in l]
            for u, v in zip(q, q[1:]):
                n = math.dist(u, v)
                if n < 0.36:
                    continue
                k = 0.13 / n                                  # a little air round every star
                cv.drawPath(path([(u[0] + (v[0] - u[0]) * k, u[1] + (v[1] - u[1]) * k), (v[0] + (u[0] - v[0]) * k, v[1] + (u[1] - v[1]) * k)]), paint(0.52, 0.026))
    for x, y, mag in reversed(sky["stars"]):
        if y < -46:
            continue
        c = at(x, y)
        q = 0.016 + 0.017 * max(4.9 - mag, 0.0) ** 1.10
        cv.drawPath(circ(c, q + 0.035), paint(0.0))
        cv.drawPath(circ(c, q), paint(1.0))
        if mag < 1.6:
            for k in range(8):
                a = math.tau * k / 8
                far = q + (0.24 if k % 2 == 0 else 0.13)
                w = 0.020
                cv.drawPath(path([(c[0] + math.cos(a + 1.571) * w, c[1] + math.sin(a + 1.571) * w), (c[0] + math.cos(a) * far, c[1] + math.sin(a) * far), (c[0] - math.cos(a + 1.571) * w, c[1] - math.sin(a + 1.571) * w)], True), paint(1.0))
    # the nearest one like ours: two and a half million years away, and you can see it without glasses
    c = at(10.68, 41.27)
    x, y = px(c)
    cv.save()
    cv.translate(x, y)
    cv.rotate(35)
    for w, h, v in ((0.30, 0.115, 0.30), (0.20, 0.070, 0.65), (0.075, 0.045, 1.0)):
        cv.drawOval(skia.Rect.MakeLTRB(-w * S, -h * S, w * S, h * S), paint(v))
    cv.restore()
    fo = FONT("Jost.ttf", 0.235)
    fo.setEmbolden(True)
    for name, x, y, dx, dy in (("VEGA", 279.2, 38.8, 0, -0.42), ("DENEB", 310.4, 45.3, 0, -0.40), ("CAPELLA", 79.2, 46.0, 0, 0.34), ("ARCTURUS", 213.9, 19.2, 0, -0.44), ("BETELGEUSE", 88.8, 7.4, 0.95, 0.10), ("RIGEL", 78.6, -8.2, 0.62, 0.0),
                               ("ALDEBARAN", 69.0, 16.5, 0, 0.36), ("PROCYON", 114.8, 5.2, 0, -0.42), ("REGULUS", 152.1, 12.0, 0, -0.44), ("ALTAIR", 297.7, 8.9, 0, -0.44), ("DUBHE", 165.9, 61.8, 0.0, 0.30), ("MIZAR", 201.0, 54.9, 0.50, 0.10),
                               ("ALGOL", 47.0, 41.0, 0, 0.30), ("M 31", 10.7, 41.3, 0.62, -0.10), ("ALKAID", 206.9, 49.3, 0.10, -0.32), ("SCHEDAR", 10.1, 56.5, 0.0, 0.30), ("ETAMIN", 269.2, 51.5, 0, -0.32), ("CASTOR", 113.6, 31.9, 0, 0.32), ("ALPHERATZ", 2.1, 29.1, 0, 0.34)):
        c = at(x, y)
        c = (c[0] + dx, c[1] + dy)
        w = fo.measureText(name) / S / 2
        if not all(within((c[0] + e, c[1]), 0.12) for e in (-w, 0, w)) or math.hypot(c[0] - FC[0], c[1] - FC[1]) < 27 * K + 0.3:
            continue
        x, y = px((c[0] - w, c[1] - 0.075))
        cv.drawString(name, x, y, fo, paint(0.0, 0.09))
        cv.drawString(name, x, y, fo, paint(0.80))
    out = grab(s)
    return np.where(r < FR + 0.30, 0.0, out)


JOBS = [("seed", roots), ("word", words), ("pattern", penrose), ("memory", rings), ("dream", flow), ("storm", storm), ("dawn", dawn), ("stars", stars),
        ("tower", tower), ("mirage", mirage), ("damask", damask), ("fields", fields), ("raked", raked), ("chart", chart)]
FLOOR = half(INSIDE.astype(np.float32))


def job(i):
    """each engraving has its own dice, so they can be cut side by side"""
    global rng
    rng = np.random.default_rng([1986, i])
    m = half(JOBS[i][1]()) * FLOOR
    print("  ", JOBS[i][0], flush=True)
    return m


def save(M):
    """four engravings to a picture, and the last two in one of their own"""
    for k, name in enumerate("abc"):
        if not SOME or any(j // 4 == k for j in SOME):
            Image.fromarray(np.dstack([to8(m) for m in M[k * 4:k * 4 + 4]]), "RGBA").save(os.path.join(OUT, "pf_motif_%s.png" % name), optimize=True)
    if not SOME or 12 in SOME or 13 in SOME:
        Image.fromarray(np.dstack([to8(M[12]), to8(M[13]), np.zeros((H, W), np.uint8)]), "RGB").save(os.path.join(OUT, "pf_motif_d.png"), optimize=True)


if __name__ == "__main__":
    with mp.get_context("fork").Pool(min(4, os.cpu_count() or 1)) as pool:
        M = pool.map(job, SOME or range(len(JOBS)), chunksize=1)
    if SOME:
        old = [np.asarray(Image.open(os.path.join(OUT, "pf_motif_%s.png" % k)).convert("RGBA").resize((W, H)), np.float32) / 255 for k in "abc"]
        last = np.asarray(Image.open(os.path.join(OUT, "pf_motif_d.png")).convert("RGB").resize((W, H)), np.float32) / 255
        keep = [o[:, :, c] for o in old for c in range(4)] + [last[:, :, 0], last[:, :, 1]]
        for k, m in zip(SOME, M):
            keep[k] = m
        M = keep
    save(M)
    if os.environ.get("PREVIEW"):
        P = os.environ["PREVIEW"]
        Image.fromarray(np.concatenate([to8(M[k])[::2, ::2] for k in (SOME or range(len(M)))], axis=1)).save(os.path.join(P, "preview_motifs.png"))
        if not SOME:
            Image.fromarray(np.concatenate([to8(x) for x in (ink_sdf, ins_sdf, fill, ao, let_sdf)], axis=1)).resize((5 * 768, 1152)).save(os.path.join(P, "preview_base.png"))
    print("done")
