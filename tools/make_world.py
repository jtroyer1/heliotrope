#!/usr/bin/env python3
"""Textures for the worlds behind the table: tiling noise, a wall of hellos, and
the word on every brick of the tower.

  python3 tools/make_world.py [folder with Noto fonts] [bricks]      bricks: only those
"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art")
FONTS = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/truetype/noto"
rng = np.random.default_rng(233)
import tongues

# ------------------------------------------------------ one word on every brick
BW, BH = 512, 224
sheet = np.zeros((9 * BH, 4 * BW), np.float32)
for i, w in enumerate(tongues.WE + [["", "Akkadian", tongues.STONE, "cuneiform", ""]]):
    r, c = divmod(i, 4)
    sheet[r * BH:(r + 1) * BH, c * BW:(c + 1) * BW] = tongues.draw(w[2], w[3], BW, BH, FONTS)
Image.fromarray((sheet * 255).astype(np.uint8), "L").save(os.path.join(OUT, "we.png"), optimize=True)
print("we.png written;", len(tongues.WE), "words")
if "bricks" in sys.argv: sys.exit()

# ---------------------------------------------------------------- tiling noise
N = 256


def perlin(freq):
    g = rng.uniform(0, 2 * np.pi, (freq, freq))
    gx, gy = np.cos(g), np.sin(g)
    y, x = np.mgrid[0:N, 0:N] * freq / N
    xi, yi = x.astype(int), y.astype(int)
    xf, yf = x - xi, y - yi
    s = lambda t: t * t * t * (t * (t * 6 - 15) + 10)

    def d(ix, iy, fx, fy):
        a, b = ix % freq, iy % freq
        return gx[b, a] * fx + gy[b, a] * fy
    n00 = d(xi, yi, xf, yf); n10 = d(xi + 1, yi, xf - 1, yf)
    n01 = d(xi, yi + 1, xf, yf - 1); n11 = d(xi + 1, yi + 1, xf - 1, yf - 1)
    u, v = s(xf), s(yf)
    return (n00 * (1 - u) + n10 * u) * (1 - v) + (n01 * (1 - u) + n11 * u) * v


def fbm(f0, octs):
    a = sum(perlin(f0 * 2 ** o) * 0.5 ** o for o in range(octs))
    lo, hi = np.percentile(a, [0.3, 99.7])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def worley(n):
    p = rng.uniform(0, 1, (n, 2))
    y, x = np.mgrid[0:N, 0:N] / N
    best = np.full((N, N), 9.0)
    for q in p:
        dx = np.abs(x - q[0]); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(y - q[1]); dy = np.minimum(dy, 1 - dy)
        best = np.minimum(best, np.hypot(dx, dy))
    return np.clip(best / np.percentile(best, 99.5), 0, 1)


img = np.stack([fbm(4, 5), fbm(5, 5), worley(40), rng.uniform(0, 1, (N, N))], -1)
Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "noise.png"))

# -------------------------------------------------------------- hello, everybody
A = 1024
ROWS = 16
RH = A // ROWS
HELLO = [
    ("hello", "sans"), ("hola", "sans"), ("你好", "jp"), ("bonjour", "sans"), ("नमस्ते", "deva"), ("hallo", "sans"),
    ("привет", "sans"), ("سلام", "arabic"), ("ciao", "sans"), ("こんにちは", "jp"), ("olá", "sans"), ("안녕", "kr"),
    ("γειά σου", "sans"), ("שלום", "hebrew"), ("merhaba", "sans"), ("สวัสดี", "thai"), ("hej", "sans"), ("xin chào", "sans"),
    ("வணக்கம்", "tamil"), ("jambo", "sans"), ("გამარჯობა", "georgian"), ("salut", "sans"), ("ሰላም", "ethiopic"), ("cześć", "sans"),
    ("নমস্কার", "bengali"), ("aloha", "sans"), ("բարև", "armenian"), ("ahoj", "sans"), ("مرحبا", "arabic"), ("sawubona", "sans"),
    ("здраво", "sans"), ("moi", "sans"), ("ᎣᏏᏲ", "cherokee"), ("kia ora", "sans"), ("szia", "sans"), ("やあ", "jp"),
    ("dia dhuit", "sans"), ("selam", "sans"), ("вітаю", "sans"), ("halló", "sans"), ("kamusta", "sans"), ("labas", "sans"),
    ("여보세요", "kr"), ("tere", "sans"), ("sveiki", "sans"), ("halo", "sans"), ("saluton", "sans"), ("hei", "sans"),
    ("yá'át'ééh", "sans"), ("bawo ni", "sans"), ("salaam", "sans"), ("hoi", "sans"), ("bula", "sans"), ("你好嗎", "jp"),
    ("mhoro", "sans"), ("здравей", "sans"), ("demat", "sans"), ("talofa", "sans"), ("oi", "sans"), ("hi", "sans"),
]


def font(name, size):
    f = ImageFont.truetype(os.path.join(FONTS, name + ".ttf"), size, layout_engine=ImageFont.Layout.RAQM)
    try:
        f.set_variation_by_axes([450 if b"eight" in a["name"] else 100 for a in f.get_variation_axes()])
    except OSError:
        pass
    return f


glyph = Image.new("L", (A, A), 0)
ident = Image.new("L", (A, A), 0)
dg, di = ImageDraw.Draw(glyph), ImageDraw.Draw(ident)
order = list(range(len(HELLO)))
k = 0
for r in range(ROWS):
    size = [46, 38, 52, 34][r % 4]
    words, width = [], 0
    while True:
        if k % len(HELLO) == 0:
            rng.shuffle(order)
        w, fn = HELLO[order[k % len(HELLO)]]
        f = font(fn, size)
        L = f.getlength(w)
        if width + L + 24 * (len(words) + 1) > A:
            break
        words.append((w, f, L)); width += L
        k += 1
    gap = (A - width) / len(words)
    x = gap * 0.5 + rng.uniform(0, A)
    for w, f, L in words:
        v = int(rng.integers(20, 255))
        for off in (-A, 0, A):
            xx = (x % A) + off
            dg.text((xx, r * RH + RH * 0.70), w, font=f, fill=255, anchor="ls")
            di.rectangle((xx - gap * 0.5, r * RH, xx + L + gap * 0.5, (r + 1) * RH), fill=v)
        x += L + gap
Image.merge("LA", (glyph, ident)).save(os.path.join(OUT, "hello.png"))
print("noise.png, hello.png written;", k, "words")
