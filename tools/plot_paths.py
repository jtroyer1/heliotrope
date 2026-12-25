#!/usr/bin/env python3
"""Draws what tests/paths.gd wrote: the table's outline and where the balls went."""
import json, math, sys
from PIL import Image, ImageDraw
src, dst = sys.argv[1], sys.argv[2]
x0, y0, x1, y1 = [float(v) for v in (sys.argv[3].split(",") if len(sys.argv) > 3 else "-9.2,-1.2,9.4,25.6".split(","))]
K = float(sys.argv[4]) if len(sys.argv) > 4 else 42
d = json.load(open(src))
im = Image.new("RGB", (int((x1 - x0) * K), int((y1 - y0) * K)), (14, 12, 22))
g = ImageDraw.Draw(im)
P = lambda p: ((p[0] - x0) * K, (y1 - p[1]) * K)
col = [(200, 200, 210), (160, 120, 80), (220, 120, 120), (120, 220, 160), (240, 200, 90), (250, 160, 60), (160, 160, 240), (90, 200, 220), (250, 90, 90)]
for p in d["prims"]:
    c = col[p["mat"]]
    if p["shape"] == 0:
        g.line([P(p["a"]), P(p["b"])], fill=c, width=max(1, int(2 * p["r"] * K)))
    elif p["shape"] == 3:
        a = P(p["a"]); r = p["r"] * K
        g.ellipse([a[0] - r, a[1] - r, a[0] + r, a[1] + r], outline=c, width=2)
    else:
        pts = [P((p["a"][0] + math.cos(t) * p["r"], p["a"][1] + math.sin(t) * p["r"])) for t in [p["a0"] + (p["a1"] - p["a0"]) * k / 60 for k in range(61)]]
        g.line(pts, fill=c, width=2)
for r in d["rails"]:
    g.line([P(q) for q in r], fill=(70, 70, 120), width=1)
n = len(d["runs"])
for i, r in enumerate(d["runs"]):
    u = i / max(n - 1, 1)
    c = (int(80 + 175 * u), int(230 - 120 * abs(u - .5) * 2), int(255 - 200 * u))
    g.line([P(q) for q in r["path"]], fill=c, width=2)
    g.text((6, 6 + 12 * i), "%.2f  %s" % (r["v"], " ".join("%s@%s" % tuple(s) for s in r["sw"][:7])), fill=c)
im.save(dst)
