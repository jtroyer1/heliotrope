"""One small word in many languages. The list lives in src/tongues.gd, where the
game reads it; this lets the tools read the same one, and print it properly."""
import json, os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
_src = open(os.path.join(ROOT, "src", "tongues.gd"), encoding="utf-8").read()
WE = [json.loads(x.strip().rstrip(",")) for x in _src.split("const WE")[1].split("\n]")[0].splitlines()[1:]]
STONE = re.search(r'const STONE := "(.+?)"', _src)[1]
OURS = {"jost": "Jost.ttf", "limelight": "Limelight.ttf"}


def voice_id(w):
    return "we_" + w[0].lower().replace(" ", "")


def font(face, size, folder, weight=520):
    p = os.path.join(ROOT, "assets/fonts", OURS[face]) if face in OURS else os.path.join(folder, face + ".ttf")
    f = ImageFont.truetype(p, size, layout_engine=ImageFont.Layout.RAQM)
    try:
        f.set_variation_by_axes([weight if b"eight" in a["name"] else 100 for a in f.get_variation_axes()])
    except OSError:
        pass
    return f


def draw(text, face, w, h, folder, fill=0.80, tall=0.62):
    """a word in the middle of a w x h picture, as large as fits; 0..1"""
    size = 200
    f = font(face, size, folder)
    x0, y0, x1, y1 = f.getbbox(text, anchor="ls")
    k = min(w * fill / (x1 - x0), h * tall / (y1 - y0), h * 0.62 / (size * 0.72))
    f = font(face, max(8, int(size * k)), folder)
    x0, y0, x1, y1 = f.getbbox(text, anchor="ls")
    im = Image.new("L", (w, h), 0)
    ImageDraw.Draw(im).text(((w - x1 - x0) / 2, (h - y1 - y0) / 2), text, font=f, fill=255, anchor="ls")
    return np.asarray(im, np.float32) / 255.0


if __name__ == "__main__":
    print(len(WE), "words;", ", ".join(w[0] for w in WE))
