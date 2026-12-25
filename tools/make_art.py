#!/usr/bin/env python3
"""HELIOTROPE - prints the playfield.

Everything on the table is drawn by code: signed-distance ink and inserts, an
id map that tells the shader which lamp sits behind which pixel, baked
occlusion under the walls, and seven full-table engravings, one per level.

    godot --headless --path . --script tools/dump_layout.gd
    python3 tools/make_art.py                      (--quick: not the engravings)
    PREVIEW=/tmp python3 tools/make_art.py         also saves contact sheets there
"""
import json, math, os, sys
import numpy as np
import skia
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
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
text(cv, "THE HOURS", (0, 4.72), tiny, paint(1.0))
text(cv, "THOUGHTS", (0, 18.42), tiny, paint(1.0))
text(cv, "KNOCK", (0, 12.45), tiny, paint(1.0))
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
# the seven hours: a moon that fills, then a sun
for i in range(7):
    c = lamps["HOUR_%d" % (i + 1)]["p"]
    r = 0.15
    if i < 6:
        cv.drawPath(circ(c, r), paint(1.0))
        ph = (i + 0.4) / 5.6
        lit = skia.Path()
        x, y = px(c)
        lit.addCircle(x, y, r * 0.86 * S)
        cv.save()
        cv.clipPath(lit, doAntiAlias=True)
        xoff = (1 - ph) * 2.05 * r
        cv.drawPath(circ((c[0] + xoff - 0.0, c[1]), r * (1.0 + 0.25 * (1 - ph))), paint(0.0))
        cv.restore()
    else:
        cv.drawPath(circ(c, 0.085), paint(1.0))
        for k in range(12):
            a = k / 12 * math.tau
            cv.drawPath(path([(c[0] + math.cos(a) * 0.115, c[1] + math.sin(a) * 0.115), (c[0] + math.cos(a) * 0.17, c[1] + math.sin(a) * 0.17)]), paint(1.0, 0.026))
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
ao = 1.0 - 0.62 * np.exp(-d / 0.16) - 0.25 * np.exp(-d / 0.7)
# under the ramps
s_r = surface()
cv = s_r.getCanvas()
for r in L["rails"][:2]:
    seg = [q for q in r if q[2] > 0.25 and q[1] > 13.0 and abs(q[0]) < 4.4]
    if len(seg) > 2:
        cv.drawPath(path([(q[0], q[1]) for q in seg]), paint(1.0, 1.0))
rm = ndi.gaussian_filter(half(grab(s_r)), 9)
ao *= 1.0 - 0.45 * rm
ao = np.clip(ao, 0, 1)


def to8(a):
    return np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)


base = np.dstack([to8(np.maximum(ink_sdf, let_sdf)), to8(ins_sdf), to8(fill), to8(ao)])
Image.fromarray(base, "RGBA").save(os.path.join(OUT, "pf_base.png"), optimize=True)
idt = np.dstack([ids[::SS, ::SS], kind[::SS, ::SS], np.zeros((H, W), np.uint8)])
Image.fromarray(idt, "RGB").save(os.path.join(OUT, "pf_ids.png"), optimize=True)

if "--quick" in sys.argv:
    sys.exit()

# =========================================================== the seven engravings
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


JOBS = [("seed", roots), ("word", words), ("pattern", penrose), ("memory", rings), ("dream", flow), ("storm", storm), ("dawn", dawn), ("stars", stars)]
FLOOR = half(INSIDE.astype(np.float32))


def job(i):
    """each engraving has its own dice, so they can be cut side by side"""
    global rng
    rng = np.random.default_rng([1986, i])
    m = half(JOBS[i][1]()) * FLOOR
    print("  ", JOBS[i][0], flush=True)
    return m


if __name__ == "__main__":
    import multiprocessing as mp
    with mp.get_context("fork").Pool(min(4, os.cpu_count() or 1)) as pool:
        M = pool.map(job, range(len(JOBS)), chunksize=1)
Image.fromarray(np.dstack([to8(m) for m in M[:4]]), "RGBA").save(os.path.join(OUT, "pf_motif_a.png"), optimize=True)
Image.fromarray(np.dstack([to8(m) for m in M[4:]]), "RGBA").save(os.path.join(OUT, "pf_motif_b.png"), optimize=True)
if os.environ.get("PREVIEW"):
    P = os.environ["PREVIEW"]
    Image.fromarray(np.concatenate([to8(m)[::2, ::2] for m in M], axis=1)).save(os.path.join(P, "preview_motifs.png"))
    Image.fromarray(np.concatenate([to8(x) for x in (ink_sdf, ins_sdf, fill, ao, let_sdf)], axis=1)).resize((5 * 768, 1152)).save(os.path.join(P, "preview_base.png"))
print("done")
