"""MEMORY. A lake, just after sunset. People write or draw something they would like to keep
on a paper lantern, light it and let it go. There is somebody on the jetty who still is.

    lake.py wide|tall|widefly|tallfly out.exr [width samples]        (fly: only the ones in the air)
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import *
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FLY = sys.argv[1].endswith("fly")
sys.argv[1] = sys.argv[1].replace("fly", "")
tall, OUT, SIZE, N = slate()
s = fresh(61)
D = np.random.RandomState(12)
EYE = 1.75


def bring(T, name, me, mat, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="base"):
    o = put(name, me, mat, (0, 0, 0), (0, 0, 0), 1.0, group)
    z = size if not isinstance(size, (int, float)) else (size,) * 3
    o.matrix_world = T @ Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*z, 1))
    return o


# ------------------------------------------------------------------------- the last light
w = s.world; w.use_nodes = True; t = w.node_tree
bg = t.nodes["Background"]
co = t.nodes.new("ShaderNodeTexCoord"); sep = t.nodes.new("ShaderNodeSeparateXYZ"); t.links.new(co.outputs["Generated"], sep.inputs[0])
rp = t.nodes.new("ShaderNodeValToRGB"); t.links.new(sep.outputs["Z"], rp.inputs[0])
STOPS = [(0.0, (0.190, 0.078, 0.050)), (0.022, (0.150, 0.078, 0.078)), (0.075, (0.050, 0.052, 0.100)), (0.20, (0.014, 0.024, 0.066)), (0.55, (0.004, 0.009, 0.030)), (1.0, (0.002, 0.004, 0.016))]
while len(rp.color_ramp.elements) < len(STOPS): rp.color_ramp.elements.new(0.5)
for e, (p, c) in zip(rp.color_ramp.elements, STOPS): e.position, e.color = p, (*c, 1)
t.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 1.0
w.lightgroup = "base"

# -------------------------------------------------------------------------- the water
water = Mat("water", color=(0.0015, 0.004, 0.012), rough=0.035, ior=1.33, spec=0.62)
o = water.where()
n1 = water.noise(water.stretch(o, (0.50, 1.10, 1)), scale=1.0, detail=5, rough=0.55)
n2 = water.noise(water.stretch(o, (2.6, 5.0, 1)), scale=1.0, detail=4, rough=0.5)
far = water.node("CameraData", _out=1)
calm = water.math("DIVIDE", 1.0, water.math("ADD", 1.0, water.math("MULTIPLY", far, 0.035)))
h = water.math("ADD", water.math("MULTIPLY", n1, 0.10), water.math("MULTIPLY", n2, 0.020))
b = water.node("Bump", Strength=0.55, Distance=1.0, Height=h)
water.t.links.new(calm, water.last.inputs["Strength"])
water.set(normal=b).write("wave", calm)
put("water", mesh("water", [(-400, -20, 0), (400, -20, 0), (400, 600, 0), (-400, 600, 0)], [(0, 1, 2, 3)], smooth=False), water, group="base")


def still(name, **kw): return Mat(name, **kw).write("wave", 0.0)


# ------------------------------------------------------------------ mountains, and a shore
def ridge(y, high, rough, seed, haze, k, width=520):
    n, m = 700, 14
    x = np.linspace(-width, width, n)
    z = high * (0.42 + 0.62 * np.abs(fbm(x * rough, seed, 0.5, 6, 0.52)) + 0.35 * fbm(x * rough * 0.3, seed + 9.0, 2.0, 2))
    z *= 0.45 + 0.55 * np.clip(np.abs(x) / (y * 0.42), 0, 1) ** 1.2             # open in the middle
    v = np.stack([np.stack([x, np.full(n, y) + 6 * np.sin(x * 0.05), z * (1 - j / (m - 1)) - 0.2], -1) for j in range(m)], 1)
    mt = still("ridge%d" % seed, color=(0, 0, 0), rough=1.0, spec=0.0, glow=haze, power=k)
    p = mt.where(); mt.node("SeparateXYZ", Vector=p); zz = mt.last.outputs[2]
    mt.set(power=mt.math("MULTIPLY", k, mt.math("ADD", 0.60, mt.math("MULTIPLY", 0.75, mt.math("POWER", mt.math("SUBTRACT", 1.0, mt.math("DIVIDE", zz, high * 1.3), clamp=True), 2.2)))))
    put("ridge", mesh("ridge", v.reshape(-1, 3), grid_quads(n, m)), mt, group="base")

ridge(480, 88, 0.012, 3, (0.115, 0.070, 0.100), 0.62, 900)
ridge(330, 52, 0.016, 14, (0.050, 0.044, 0.085), 0.60, 640)
ridge(200, 24, 0.030, 27, (0.018, 0.022, 0.050), 0.72, 400)

pine = still("pine", color=(0.004, 0.007, 0.012), rough=1.0, spec=0.0, glow=(0.010, 0.014, 0.034), power=0.40)
def fir(seed):
    r = np.random.RandomState(seed); parts = []
    for i in range(9):
        z0 = 0.10 + 0.098 * i; rr = 0.20 * (1 - i / 9.6) * r.uniform(0.85, 1.15)
        pr = [(rr, z0), (rr * 0.42, z0 + 0.09), (0.005, z0 + 0.19)]
        a = 18; th = np.linspace(0, TAU, a, endpoint=False)
        jag = 1 - 0.32 * (np.arange(a) % 2) + r.uniform(-0.12, 0.12, a)
        v = np.concatenate([np.stack([np.cos(th) * q * jag, np.sin(th) * q * jag, np.full(a, z) - 0.03 * (np.arange(a) % 2 == 0) * (z == z0)], -1) for q, z in pr])
        parts.append((mesh("skirt", v, grid_quads(3, a, wrap=True)), Matrix()))
    parts.append((tube([(0, 0, 0), (0, 0, 0.3), (0, 0, 0.6)], 0.014, 6), Matrix()))
    return join(parts)
FIRS = [fir(k) for k in range(4)]
land = still("land", color=(0.005, 0.008, 0.012), rough=1.0, spec=0.0, glow=(0.008, 0.012, 0.028), power=0.35)
def shore(x0, x1, y, up, seed, n):
    r = np.random.RandomState(seed); m = 160
    x = np.linspace(x0, x1, m); e = np.clip(np.minimum(np.linspace(0, 1, m), np.linspace(1, 0, m)) * 7, 0, 1)
    top = up * (0.55 + 0.45 * fbm(x * 0.09, seed, 0.3, 3)) * np.sqrt(e)
    rows = [np.stack([x, y - 2.2 * np.sqrt(e) + 0.5 * fbm(x * 0.4, 3, seed, 2), np.full(m, -0.05)], -1), np.stack([x, np.full(m, y), top], -1), np.stack([x, np.full(m, y + 8), top * 1.2], -1), np.stack([x, np.full(m, y + 16), np.full(m, -0.3)], -1)]
    put("shore", mesh("shore", np.concatenate(rows), grid_quads(4, m)), land, group="base")
    for i in range(n):
        q = r.uniform(0.03, 0.97); k = int(q * (m - 1)); hh = r.uniform(3.2, 7.8)
        put("fir", FIRS[i % 4], pine, (x[k] + r.uniform(-1, 1), y + r.uniform(0, 7), top[k] - 0.2), (r.uniform(-0.03, 0.03), r.uniform(-0.03, 0.03), r.uniform(0, 6)), hh, "base")

# ------------------------------------------------------------ what one draws on such a thing
INK = 512
def drawing(k):
    im = Image.new("L", (INK, int(INK * 1.32)), 255); d = ImageDraw.Draw(im); L = lambda pts, w=16: d.line([tuple(p) for p in pts], fill=0, width=w, joint="curve")
    def dot(x, y, r, f=0): d.ellipse((x - r, y - r, x + r, y + r), fill=f)
    def ring(x, y, r, w=14): d.ellipse((x - r, y - r, x + r, y + r), outline=0, width=w)
    if k == 0:                                             # a house
        d.polygon([(90, 330), (256, 170), (422, 330)], fill=0); d.rectangle((128, 320, 384, 520), fill=0); d.rectangle((330, 180, 366, 270), fill=0)
        for x in (165, 290): d.rectangle((x, 360, x + 56, 416), fill=255)
        d.rectangle((228, 430, 284, 520), fill=255); L([(348, 160), (362, 130), (340, 100), (360, 70)], 10); L([(60, 522), (452, 522)], 12)
    if k == 1:                                             # a bicycle
        ring(140, 420, 82); ring(372, 420, 82); L([(140, 420), (212, 300), (330, 300), (256, 420), (140, 420)], 14); L([(256, 420), (212, 300), (198, 270)], 14); L([(170, 266), (228, 266)], 18); L([(372, 420), (330, 300), (318, 250), (352, 236)], 14)
        d.polygon([(330, 210), (300, 160), (360, 160)], fill=0); [dot(300 + 20 * i, 145 - 14 * (i % 2), 14) for i in range(4)]
    if k == 2:                                             # a dog
        d.ellipse((130, 300, 370, 420), fill=0); d.ellipse((320, 200, 430, 310), fill=0); d.polygon([(340, 300), (300, 340), (380, 380), (410, 300)], fill=0); d.rounded_rectangle((400, 250, 462, 290), 18, fill=0); d.polygon([(330, 220), (300, 300), (352, 280)], fill=0)
        for x in (150, 190, 310, 345): d.rounded_rectangle((x, 380, x + 28, 520), 10, fill=0)
        L([(140, 330), (92, 290), (80, 230)], 22); dot(395, 245, 8, 255)
    if k == 3:                                             # somebody big and somebody small
        for x, y, z in ((190, 200, 1.0), (338, 330, 0.62)):
            dot(x, y, int(46 * z)); d.polygon([(x - 44 * z, y + 56 * z), (x + 44 * z, y + 56 * z), (x + 72 * z, y + 230 * z), (x - 72 * z, y + 230 * z)], fill=0)
            for g in (-1, 1): d.rectangle((x + g * 26 * z - 14 * z, y + 220 * z, x + g * 26 * z + 14 * z, y + 330 * z), fill=0)
        L([(214, 280), (262, 350), (322, 382)], 20); L([(166, 280), (120, 360), (124, 410)], 20)
    if k == 4:                                             # a kite
        d.polygon([(280, 110), (390, 230), (290, 390), (180, 250)], fill=0); L([(280, 110), (290, 390)], 0 or 6); q = [(290 - 40 * math.sin(i * 0.9) - 9 * i, 390 + 16 * i) for i in range(11)]; L(q, 9)
        for i in (3, 6, 9): d.polygon([(q[i][0] - 24, q[i][1] - 13), (q[i][0] + 24, q[i][1] + 13), (q[i][0] + 24, q[i][1] - 13), (q[i][0] - 24, q[i][1] + 13)], fill=0)
        d.line([(280, 110), (290, 390)], fill=255, width=5); d.line([(180, 250), (390, 230)], fill=255, width=5)
    if k == 5:                                             # a cat
        d.ellipse((160, 290, 350, 520), fill=0); dot(256, 240, 70); d.polygon([(190, 220), (192, 130), (246, 180)], fill=0); d.polygon([(322, 220), (320, 130), (266, 180)], fill=0); L([(330, 480), (420, 470), (430, 380), (400, 330)], 26)
        [dot(x, 236, 9, 255) for x in (232, 282)]
    if k == 6:                                             # a boat
        d.polygon([(90, 420), (430, 420), (370, 510), (150, 510)], fill=0); L([(256, 420), (256, 130)], 12); d.polygon([(270, 140), (270, 395), (420, 395)], fill=0); d.polygon([(242, 180), (242, 395), (120, 395)], fill=0)
    if k == 7:                                             # a cup of something hot
        d.rounded_rectangle((130, 320, 340, 500), 40, fill=0); d.arc((310, 345, 420, 455), -90, 90, fill=0, width=24); L([(100, 518), (370, 518)], 16)
        for x in (185, 240, 295): L([(x, 290), (x + 16, 255), (x - 10, 215), (x + 8, 170)], 13)
    if k == 8:                                             # a key
        ring(256, 210, 74, 34); L([(256, 280), (256, 520)], 30); L([(256, 500), (330, 500)], 28); L([(256, 430), (310, 430)], 28)
    if k == 9:                                             # a tree with a swing
        L([(200, 520), (210, 380), (230, 260)], 44); [dot(230 + 90 * math.cos(a), 200 + 62 * math.sin(a), 74) for a in np.linspace(0, TAU, 8)]; L([(330, 250), (330, 450)], 6); L([(392, 240), (392, 450)], 6); L([(318, 452), (404, 452)], 16); L([(230, 250), (410, 236)], 18)
    if k == 10:                                            # a heart, not a very good one
        a = np.linspace(0, TAU, 80); d.polygon([(256 + 9.6 * 16 * math.sin(q) ** 3, 300 - 9.6 * (13 * math.cos(q) - 5 * math.cos(2 * q) - 2 * math.cos(3 * q) - math.cos(4 * q))) for q in a], fill=0)
    if k == 11:                                            # what the machine said first
        ft = ImageFont.truetype(typeface("Jost.ttf"), 150)
        for y, wd in ((200, "HEL"), (360, "LO")): d.text((256, y), wd, font=ft, fill=0, anchor="mm")
        L([(150, 460), (362, 452)], 12)
    if k == 12:                                            # an umbrella
        d.pieslice((90, 150, 422, 482), 180, 360, fill=0); [d.ellipse((90 + 83 * i, 290, 173 + 83 * i, 344), fill=255) for i in range(4)]; L([(256, 300), (256, 490), (226, 516), (196, 490)], 14)
    if k == 13:                                            # a fish
        d.ellipse((120, 270, 360, 420), fill=0); d.polygon([(340, 345), (440, 260), (430, 430)], fill=0); dot(180, 330, 12, 255); [ring(90 - 12 * i, 250 - 50 * i, 12 + 4 * i, 7) for i in range(3)]
    return im.filter(ImageFilter.GaussianBlur(2.2))

inks = []
for k in range(14):
    px = np.asarray(drawing(k), dtype=np.float32)[::-1] / 255
    img = bpy.data.images.new("ink%d" % k, px.shape[1], px.shape[0], float_buffer=True, is_data=True)
    img.pixels.foreach_set(np.stack([px, px, px, np.ones_like(px)], -1).ravel()); inks.append(img)

papers = []
for k in range(14):
    m = still("paper%d" % k, color=(0.32, 0.26, 0.18), rough=0.9)
    tx = m.t.nodes.new("ShaderNodeTexImage"); tx.image = inks[k]; tx.extension = "EXTEND"
    uv = m.where("UV"); m.t.links.new(uv, tx.inputs[0])
    m.node("SeparateXYZ", Vector=uv); u, v = m.last.outputs[0], m.last.outputs[1]
    fire = m.math("ADD", m.math("POWER", m.math("SUBTRACT", u, 0.5), 2.0), m.math("MULTIPLY", 0.42, m.math("POWER", m.math("SUBTRACT", v, 0.24), 2.0)))
    lit = m.math("ADD", 0.10, m.math("EXPONENT", m.math("MULTIPLY", -9.0, fire)))
    fib = m.math("ADD", 0.80, m.math("MULTIPLY", 0.40, m.noise(m.stretch(m.where(), (8, 8, 1.4)), scale=6.0, detail=5)))
    wood_ = m.math("MULTIPLY", m.step(0.0, 0.045, u), m.step(0.0, 0.045, m.math("SUBTRACT", 1.0, u)))
    e = m.math("MULTIPLY", m.math("MULTIPLY", lit, fib), m.math("MULTIPLY", m.math("ADD", 0.07, m.math("MULTIPLY", 0.93, tx.outputs[0])), m.math("ADD", 0.12, m.math("MULTIPLY", 0.88, wood_))))
    m.set(glow=(1.0, 1.0, 1.0), power=m.math("MULTIPLY", e, 1.55)); papers.append(m)

pinewood = still("pinewood", color=(0.23, 0.12, 0.055), rough=0.55)
def box(k):
    """four walls of paper, a little wider at the top"""
    V, Q, U = [], [], []
    for a in range(4):
        c, s_ = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2); n = 9
        for i in range(n):
            for j in range(n):
                x, z = i / (n - 1) - 0.5, j / (n - 1); ww = 0.92 + 0.10 * z; y = -0.5 * ww + 0.018 * math.sin(x * math.pi + math.pi / 2) * math.sin(z * math.pi)
                V.append((c * x * ww - s_ * y, s_ * x * ww + c * y, 0.05 + z * 1.30)); U.append((x + 0.5, z))
        b_ = a * n * n
        Q += [(b_ + i * n + j, b_ + (i + 1) * n + j, b_ + (i + 1) * n + j + 1, b_ + i * n + j + 1) for i in range(n - 1) for j in range(n - 1)]
    me = mesh("box", V, np.array(Q)); uv = me.uv_layers.new(name="UVMap")
    li = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li)
    uv.data.foreach_set("uv", np.array(U, dtype=np.float32)[li].ravel())
    return me
BOX = box(0)
RAFT = join([(slab(1.30, 1.30, 0.075, 0.02), Matrix.Translation((0, 0, -0.03)))] + [(slab(0.05, 0.05, 1.40, 0.008), Matrix.Translation((0.485 * a, 0.485 * b_, 0.0))) for a in (-1, 1) for b_ in (-1, 1)] + [(slab(1.05, 0.05, 0.05, 0.008), Matrix.Translation((0, 0.49 * a, 1.33))) for a in (-1, 1)] + [(slab(0.05, 1.05, 0.05, 0.008), Matrix.Translation((0.49 * a, 0, 1.33))) for a in (-1, 1)])
BOXES = []
for m in papers:
    q = BOX.copy(); q.materials.append(m.m); BOXES.append(q)

def lantern(x, y, k, size, turn, group, tilt=0.0):
    T = Matrix.Translation((x, y, 0.015)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y") @ Matrix.Scale(size, 4)
    bring(T, "paper", BOXES[k % 14], None, group=group); bring(T, "raft", RAFT, pinewood, group=group)
    p = T @ Vector((0, 0, 1.42)); point(tuple(p), 10 * size ** 2, (1, 1, 1), 0.08, group)
    p = T @ Vector((0, -0.95, 0.30)); point(tuple(p), 5 * size ** 2, (1, 1, 1), 0.10, group)

if not tall:
    near = [(-2.62, 4.75, 3, 0.50, 0.28), (-3.95, 6.2, 0, 0.50, 0.62), (-2.60, 7.2, 5, 0.48, -0.25), (2.56, 5.0, 1, 0.50, -0.42), (-5.2, 8.8, 9, 0.50, 0.42), (-3.3, 10.0, 4, 0.50, 0.12)]
else:
    near = [(-1.75, 6.4, 3, 0.50, 0.28), (1.80, 6.6, 1, 0.50, -0.34), (-2.2, 9.0, 0, 0.50, 0.5), (2.3, 9.6, 5, 0.50, -0.2), (-1.35, 11.2, 9, 0.50, 0.1), (1.5, 12.0, 4, 0.50, 0.3)]
for x, y, k, z, tn in near: lantern(x, y, k, z, tn, "near", D.uniform(-0.05, 0.05))
taken = [(x, y) for x, y, *_ in near]
for i in range(900):
    if len(taken) > (74 if not tall else 60): break
    y = 11 + 66 * D.uniform(0, 1) ** 1.7; x = D.uniform(-0.62, 0.62) * y * (1.0 if not tall else 0.62)
    if any((x - a) ** 2 + ((y - b_) * 0.6) ** 2 < 1.9 for a, b_ in taken): continue
    if not tall and x > 2.0 and y < 13: continue
    taken.append((x, y)); lantern(x, y, int(D.randint(14)), D.uniform(0.42, 0.55), D.uniform(-0.8, 0.8), "far", D.uniform(-0.06, 0.06))

# --------------------------------------------------------------- and the ones that can fly
def flying():
    """by themselves, on black: the shader lets them go up"""
    sky(s.world, (0, 0, 0), 0)
    sail = Mat("sail", color=(0, 0, 0), rough=0.9, spec=0.0)
    sail.node("SeparateXYZ", Vector=sail.where()); z = sail.last.outputs[2]
    seam = sail.noise(sail.stretch(sail.where(), (7, 7, 0.8)), scale=2.0, detail=4)
    sail.set(glow=(1, 1, 1), power=sail.math("MULTIPLY", sail.math("ADD", 0.75, sail.math("MULTIPLY", 0.5, seam)), sail.math("ADD", 0.075, sail.math("MULTIPLY", 1.15, sail.math("EXPONENT", sail.math("MULTIPLY", z, -2.6))))))
    khom = lathe(smooth_profile([(0.30, 0.0), (0.40, 0.35), (0.50, 0.85), (0.46, 1.18), (0.26, 1.36), (0.02, 1.40)], 40), 40)
    rim = Mat("rim", color=(0, 0, 0), rough=0.6, glow=(1, 1, 1), power=0.10); flame = Mat("flame", color=(0, 0, 0), glow=(1, 1, 1), power=5.0)
    hoop = tube(np.stack([0.30 * np.cos(np.linspace(0, TAU, 40)), 0.30 * np.sin(np.linspace(0, TAU, 40)), np.zeros(40)], -1), 0.012, 6, cap=False)
    seen = []
    while len(seen) < (26 if not tall else 24):
        d = 7 + 34 * D.uniform(0, 1) ** 1.3
        u, v = D.uniform(-0.98, 0.98), D.uniform(0.10, 0.90)
        big = 1.4 * 0.8 / d
        if any(math.hypot((u - a) * 1.2, v - b_) < 0.10 + big + c for a, b_, c in seen): continue
        seen.append((u, v, big))
        T = Matrix.Translation((d * u * (0.648 if not tall else 0.323), d, EYE + d * (v - 0.5) * 2 * 0.364)) @ Matrix.Rotation(D.uniform(-0.20, 0.20), 4, "Y") @ Matrix.Rotation(D.uniform(-0.16, 0.10), 4, "X") @ Matrix.Rotation(D.uniform(0, 6), 4, "Z") @ Matrix.Scale(D.uniform(0.66, 0.9), 4)
        bring(T, "sail", khom, sail, group="fly"); bring(T, "rim", hoop, rim, group="fly"); bring(T, "flame", ball(1.0, 14, 9), flame, (0, 0, 0.05), size=(0.05, 0.05, 0.10), group="fly")
    camera((0, 0, EYE), (0, 10, EYE), 40)
    shoot(OUT, (SIZE[0] // 2, SIZE[1] // 2), N, groups=("fly",), bounces=2)


if FLY:
    bpy.data.batch_remove([o_ for o_ in bpy.data.objects])
    flying(); sys.exit()

# ------------------------------------------------------- a house with the light on, far away
if not tall: HX, HY = -14.2, 52
else: HX, HY = -11.8, 50
shore(HX - 62, HX + 13, HY + 2, 1.6, 5, 60)
shore(14 if not tall else 9, 90, 62, 2.0, 9, 64)
wallw = still("wallw", color=(0.10, 0.055, 0.035), rough=0.8); roof = still("roof", color=(0.030, 0.026, 0.034), rough=0.7)
pane = still("pane", color=(0, 0, 0), glow=(1, 1, 1), power=7.0)
T = Matrix.Translation((HX, HY + 0.5, 0.75)) @ Matrix.Rotation(0.30, 4, "Z")
bring(T, "wall", slab(6.4, 4.6, 3.0, 0.03), wallw)
for q in (-1, 1): bring(T, "roof", slab(7.4, 3.5, 0.16, 0.02), roof, (0, q * 1.32, 2.86 + 0.95), (-q * 0.74, 0, 0))
bring(T, "gable", mesh("gable", [(-3.2, -2.3, 3), (-3.2, 2.3, 3), (-3.2, 0, 5.0), (3.2, -2.3, 3), (3.2, 2.3, 3), (3.2, 0, 5.0)], [(0, 1, 2), (3, 5, 4)], smooth=False), wallw)
bring(T, "chimney", slab(0.62, 0.62, 2.1, 0.02), wallw, (1.7, 0.7, 4.0))
for x in (-2.1, 0.0, 2.1):
    bring(T, "pane", slab(0.95, 0.05, 1.15, 0.0), pane, (x, -2.33, 1.05), group="home")
    bring(T, "cross", join([(slab(0.05, 0.06, 1.15, 0.0), Matrix()), (slab(0.95, 0.06, 0.05, 0.0), Matrix.Translation((0, 0, 0.55)))]), roof, (x, -2.37, 1.05))
p = T @ Vector((0, -4.0, 1.6)); point(tuple(p), 260, (1, 1, 1), 0.3, "home")

# ------------------------------------------------------------------------------- the jetty
plank = still("plank", rough=0.55, coat=0.35, coat_rough=0.25)
o = plank.where(); g = plank.noise(plank.stretch(o, (1.2, 14, 6)), scale=3.0, detail=7, rough=0.6)
plank.set(color=plank.ramp(g, [(0.30, (0.030, 0.019, 0.014)), (0.70, (0.115, 0.072, 0.050))]), normal=plank.bump(g, 0.5, 0.012))
JY, JX = (8.4, 2.50) if not tall else (13.5, 1.75)
J = Matrix.Translation((JX, JY, 0)) @ Matrix.Rotation(-0.26, 4, "Z")
r = np.random.RandomState(6)
for i in range(46): bring(J, "plank", slab(0.205, 1.55, 0.045, 0.008), plank, (0.11 + 0.222 * i, r.uniform(-0.02, 0.02), 0.50 + r.uniform(-0.006, 0.006)), (0, 0, r.uniform(-0.012, 0.012)))
for q in (-0.62, 0.62): bring(J, "beam", slab(10.6, 0.10, 0.13, 0.01), plank, (5.2, q, 0.37))
for i in range(6):
    for q in (-0.70, 0.70): bring(J, "pile", tube([(0, 0, -0.5), (0.01, 0, 0.3), (0.0, 0.01, 0.95 if i % 2 == 0 else 0.62)], 0.075, 14), plank, (0.16 + 1.7 * i, q, 0))
cloth = lambda n_, c: still(n_, color=c, rough=0.85, sheen=0.5, sheen_rough=0.4)
sk = [still("skin%d" % i, color=c, rough=0.45, sss=0.15, sss_radius=(0.4, 0.15, 0.08), sss_scale=0.03) for i, c in enumerate(SKINS)]
hairs = still("hairs", color=(0.045, 0.030, 0.026), rough=0.55); grey_ = still("grey", color=(0.62, 0.60, 0.58), rough=0.6); shoe = still("shoe", color=(0.02, 0.02, 0.024), rough=0.5)
bp = lambda P, n_, me, mt, at=(0, 0, 0), turn=(0, 0, 0), size=1.0: bring(P, n_, me, mt, at, turn, size)
# they sit on the edge of it with their feet over the water, and look at the lights
A = J @ Matrix.Translation((0.55, -0.62, 0.545))
person(A @ Matrix.Translation((0.52, 0, -0.45)), sit(hands=((-0.12, -0.40, 0.62), (0.18, -0.30, 0.52)), feet=((-0.10, -0.40, -0.03), (0.12, -0.38, -0.05)), lean=-0.10, turn=-0.35, nod=0.10, back=0.03), bp, dict(skin=sk[0], shirt=cloth("coat", (0.10, 0.045, 0.040)), legs=cloth("cord", (0.045, 0.042, 0.055)), hair=grey_, shoe=shoe), 1.0, 0.0, "bun")
person(A @ Matrix.Translation((0.0, 0, -0.29)), sit(hands=((-0.24, -0.46, 0.86), (0.10, -0.40, 0.62)), feet=((-0.10, -0.42, 0.10), (0.12, -0.46, 0.02)), lean=0.12, turn=0.55, nod=0.0), bp, dict(skin=sk[0], shirt=cloth("jumper", (0.36, 0.10, 0.030)), legs=cloth("jeans", (0.030, 0.050, 0.13)), hair=hairs, shoe=shoe), 1.0, 0.75, "short")
# one lantern is not in the water yet
L_ = J @ Matrix.Translation((1.85, -0.35, 0.56)) @ Matrix.Rotation(0.25, 4, "Z") @ Matrix.Scale(0.36, 4)
bring(L_, "paper", BOXES[2], None, group="home"); bring(L_, "raft", RAFT, pinewood, group="home")
for q in ((0, 0, 1.45), (-1.0, -0.5, 0.6), (0, -1.0, 0.5)): point(tuple(L_ @ Vector(q)), 5.5, (1, 1, 1), 0.08, "home")

# --------------------------------------------------------------------------- reeds, up close
reed = still("reed", color=(0.020, 0.028, 0.016), rough=0.7); tail_ = still("tail", color=(0.055, 0.026, 0.012), rough=0.9)
for cx, cy, n in (((-2.95, 3.3, 34), (3.05, 3.6, 30), (-6.2, 7.6, 40), (6.6, 9.0, 40)) if not tall else ((-1.55, 4.3, 26), (1.62, 4.4, 26))):
    for i in range(n):
        x, y = cx + D.normal() * 0.34, cy + D.normal() * 0.28; hh = D.uniform(0.7, 1.75) * (0.75 if cy < 5 else 1.0); l = D.normal(size=2) * 0.16
        b_ = spline([(x, y, -0.05), (x + l[0] * 0.3, y + l[1] * 0.3, hh * 0.55), (x + l[0] * 1.5, y + l[1], hh)], 16)
        put("blade", tube(b_, np.linspace(0.011, 0.002, 16), 6), reed, group="base")
        if i % 6 == 0: put("bulrush", tube(np.stack([b_[-4], (b_[-4] + b_[-2]) / 2, b_[-2]]), 0.026, 12), tail_, group="base")

# the horizon is higher where the window is: there is a table in front of the rest
camera((0, 0, EYE), (0, 10, EYE), 40, shift=(0, -0.055)) if not tall else camera((0, 0, EYE + 0.5), (0, 10, EYE + 0.5), 44, shift=(0, -0.10))
shoot(OUT, SIZE, N, groups=("base", "near", "far", "home"), numbers=("wave",), bounces=5)
