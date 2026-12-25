#!/usr/bin/env python3
"""The lettering that is painted on things: the back of the third eye, and what the
tower has to say about itself. One picture, white on black; the shaders pick the paint.

    python3 tools/make_signs.py
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "assets", "fonts")
OUT = os.path.join(HERE, "..", "assets", "art", "signs.png")
SS = 3
W, H = 1024, 1024
rng = np.random.default_rng(3)


def font(name, size, weight=700):
    f = ImageFont.truetype(os.path.join(FONTS, name + ".ttf"), int(size * SS))
    try:
        f.set_variation_by_axes([weight if b"eight" in a["name"] else 100 for a in f.get_variation_axes()])
    except OSError:
        pass
    return f


sheet = Image.new("L", (W * SS, H * SS), 0)
draw = ImageDraw.Draw(sheet)


def line(x, y, words, name, size, weight=700, fill=255, track=0.0, stencil=0.0):
    """centred on x, sitting on y; `stencil` leaves the bridges a real stencil needs"""
    f = font(name, size, weight)
    wide = [f.getlength(c) + track * size * SS for c in words]
    at = x * SS - (sum(wide) - track * size * SS) / 2
    for c, w in zip(words, wide):
        draw.text((at, y * SS), c, font=f, fill=fill, anchor="ls")
        if stencil and c in "PABDOQRG0689":
            mid = at + (w - track * size * SS) * (0.5 if c in "OQ0A" else 0.42)
            g = stencil * size * SS / 2
            draw.rectangle((mid - g, (y - size) * SS, mid + g, (y + size * 0.1) * SS), fill=0)
        at += w


# 0,0 .. 512,256: the back of the third eye, sprayed through a stencil in a hurry
line(256, 122, "PAINTED", "Jost", 70, 820, track=0.05, stencil=0.085)
line(256, 188, "ON", "Jost", 70, 820, track=0.05, stencil=0.085)
line(256, 58, "PROP No. 3", "Jost", 21, 600, track=0.10)
# 512,0 .. 1024,256: what stands on the roof of the tower
line(768, 170, "BABEL", "Jost", 136, 800, track=0.045)
# 0,256 .. 512,512: what is written on every brick of it
line(240, 432, "WE", "Jost", 150, 780, track=0.02)
line(425, 372, "\u00ae", "Jost", 74, 600)
# 512,256 .. 1024,512: what is stamped on everything else
line(768, 446, "OK", "Jost", 176, 800, track=0.03)


a = np.asarray(sheet.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
part = a[:256, :512]
haze = ndi.gaussian_filter(part, 5.0) * 0.22                         # overspray
speck = ndi.gaussian_filter(rng.random(part.shape), 1.1)
speck = (speck - speck.min()) / (speck.max() - speck.min())
part = np.maximum(part * np.clip(1.25 - 0.9 * (speck > 0.66) - 0.25 * speck, 0, 1), haze)
a[:256, :512] = part
Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L").save(OUT, optimize=True)
print("signs.png written")
