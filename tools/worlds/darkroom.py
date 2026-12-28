"""Develops what Cycles photographed: cleans the grain off every strip of film (one per
group of lamps) and prints them as the pictures the shaders in shaders/world light again.

    python tools/worlds/darkroom.py seed wide in.exr [out folder]      (needs pyoidn, OpenEXR, Pillow, opencv)
"""
import os, sys
import numpy as np
import OpenEXR
import pyoidn
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))


def load(path):
    f = OpenEXR.File(path, separate_channels=True)
    out = {}
    for part in f.parts:
        for name, ch in part.channels.items():
            layer, _, c = name.rpartition(".")
            layer = layer.split(".", 1)[-1]
            out.setdefault(layer, {})[c] = np.asarray(ch.pixels, dtype=np.float32)
    def stack(d):
        ks = list(d)
        if set("RGB") <= set(ks): return np.stack([d[k] for k in "RGB"], -1)
        if set("XYZ") <= set(ks): return np.stack([d[k] for k in "XYZ"], -1)
        return d[ks[0]]
    res = {k: stack(d) for k, d in out.items()}
    if "A" in out.get("Combined", {}): res["alpha"] = out["Combined"]["A"]
    return res


class Film:
    def __init__(self, path):
        self.p = load(path)
        self.albedo = np.clip(np.ascontiguousarray(self.p["Denoising Albedo"]), 0, 1)
        self.normal = np.ascontiguousarray(self.p["Denoising Normal"])

    def light(self, group=None):
        """one strip, without its grain"""
        k = "Combined" if group is None else "Combined_" + group
        x = np.nan_to_num(np.ascontiguousarray(self.p[k]), nan=0, posinf=0)
        return np.maximum(pyoidn.denoise(x, albedo=self.albedo, normal=self.normal, hdr=True), 0)

    def number(self, name):
        return np.nan_to_num(self.p[name])

    @property
    def names(self): return list(self.p)


def lum(x): return x @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)


def enc(x, top):
    """light as a number from 0 to 255, with most of the numbers spent in the dark"""
    y = np.sqrt(np.clip(x / top, 0, 1)) * 255
    return np.clip(y + np.random.RandomState(1).uniform(-0.5, 0.5, y.shape), 0, 255).round().astype(np.uint8)


def show(x, exposure=1.0):
    """for looking at, here"""
    m = x.max(-1, keepdims=True) * exposure
    y = x * exposure / np.maximum(m, 1e-6) * (1 - np.exp(-m * 1.2))
    y = np.where(y <= 0.0031308, y * 12.92, 1.055 * np.power(np.maximum(y, 1e-9), 1 / 2.4) - 0.055)
    return Image.fromarray((np.clip(y, 0, 1) * 255).astype(np.uint8))


def keep(name, img, q=88, lossless=False, folder=None):
    folder = folder or os.path.join(HERE, "..", "..", "assets", "worlds")
    os.makedirs(folder, exist_ok=True)
    f = os.path.join(folder, name + ".webp")
    img.save(f, "WEBP", quality=q, method=6, lossless=lossless, exact=True, alpha_quality=100)
    print("%-22s %5d kB  %s" % (os.path.basename(f), os.path.getsize(f) // 1024, img.size))


# ------------------------------------------------------------------------- printing
# what the game needs of every place: name, where it comes from, colour or grey, and how
# bright the brightest number is (the shader multiplies by the same: shaders/world/plate.gdshaderinc)
PRINTS = {
    "seed": [("base", "base", "rgb", 0.5), ("sap", "sap", "grey", 6.0), ("lamps", "lamps", "grey", 6.0), ("phase", "#phase", "number", 1.0)],
    "word": [("base", "base", "rgb", 0.35), ("a", "a", "grey", 9.0), ("b", "b", "grey", 9.0), ("neon", "neon", "grey", 9.0), ("phase", "#phase", "number", 1.0)],
    "theatre": [("base", "base", "rgb", 2.0), ("spot", "spot", "rgb", 2.0), ("day", "day", "rgb", 2.0), ("alpha", "@alpha", "grey", 1.0)],
    "gloves": [("gloves", None, "rgb", 2.0), ("side", "@side", "number", 1.0)],
    "curtain": [("curtain", "base", "rgb", 0.6)],
    "babel": [("grey", "base", "grey", 1.0), ("office", "office", "grey", 4.0), ("screen", "screen", "grey", 6.0)],
    "babelfree": [("free", "base", "rgb", 2.0), ("glow", "lamps", "grey", 4.0), ("alpha", "@alpha", "grey", 1.0)],
    "arcade": [("base", "base", "rgb", 1.0), ("a", "a", "grey", 9.0), ("b", "b", "grey", 9.0), ("c", "c", "grey", 9.0), ("phase", "#phase", "number", 1.0)],
}


def whole(x, n=16):
    """numbers that were averaged at an edge go to the nearest neighbour that is sure of itself"""
    import cv2
    v = np.rint(x * n)
    sure = np.abs(x * n - v) < 0.02
    same = np.zeros(v.shape, dtype=np.int32)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)): same += np.roll(v, (dy, dx), (0, 1)) == v
    sure &= same >= 2
    _, lab = cv2.distanceTransformWithLabels((~sure).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    table = np.zeros(lab.max() + 1); table[lab[sure]] = v[sure]
    return table[lab].astype(np.uint8)


def hung(st):
    """a lamp belongs to the floor it hangs from, and not to the one it shines on. When that goes, so does the lamp"""
    import cv2
    out = st.copy()
    for k in range(1, int(st.max())):
        n, lab, stats, _ = cv2.connectedComponentsWithStats((st == k).astype(np.uint8), connectivity=4)
        for i in range(1, n):
            x, y, w, h, area = stats[i]
            if area > st.size * 0.01: continue
            a = np.s_[max(y - 3, 0):y + h + 3, max(x - 3, 0):x + w + 3]
            me = (lab[a] == i).astype(np.uint8)
            rim = st[a][(cv2.dilate(me, np.ones((5, 5), np.uint8)) > 0) & (me == 0)]
            if len(rim) and np.mean(rim == k + 1) > 0.6: out[a][me > 0] = k + 1
    return out


def develop(kind, exr, prefix, q=84, folder=None):
    f = Film(exr)
    for name, src, how, top in PRINTS[kind]:
        if src == "@alpha": keep(prefix + name, Image.fromarray((np.clip(f.p["alpha"], 0, 1) * 255).round().astype(np.uint8)), 90, folder=folder); continue
        if src == "@side":
            # whose left and whose right, and how much of it is there: both in one number
            a = np.clip(f.p["alpha"], 0, 1); right = f.number("hand") / np.maximum(a, 0.05) > 0.5
            keep(prefix + name, Image.fromarray((a * 120 + right * 128 * (a > 0.02)).astype(np.uint8)), lossless=True, folder=folder); continue
        if src and src[0] == "#":
            keep(prefix + name, Image.fromarray((np.clip(f.number(src[1:]), 0, 1) * 255).round().astype(np.uint8)), lossless=True, folder=folder); continue
        x = f.light(src)
        if how == "grey": x = lum(x)
        print("%-10s brightest %.2f, 999 in 1000 under %.2f, middle %.4f" % (name, x.max(), np.percentile(x, 99.9), np.median(x)), end="   ")
        keep(prefix + name, Image.fromarray(enc(x, top)), q, folder=folder)
    return f


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "print":
    # darkroom.py print seed seed_wide.exr w [folder]           -> seed_w_base.webp, seed_w_sap.webp ...
    # darkroom.py print babel babel_wide.exr,babel_widefree.exr w
    kind, files, way = sys.argv[2], sys.argv[3].split(","), sys.argv[4]
    folder = sys.argv[5] if len(sys.argv) > 5 else None
    pre = "%s_%s_" % (kind, way) if kind != "curtain" else ""
    f = develop(kind, files[0], pre, folder=folder)
    if kind == "babel":
        g = develop("babelfree", files[1], pre, folder=folder)
        a, b = whole(f.number("who")), whole(g.number("who"))
        keep(pre + "who", Image.fromarray(np.where(b > 0, b, a) * 16 + hung(whole(f.number("storey")))), lossless=True, folder=folder)
    if kind == "theatre": develop("gloves", files[1], pre, folder=folder)

if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "look":
    # darkroom.py look in.exr out.png [exposure]: every strip next to the others
    f = Film(sys.argv[2])
    ex = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
    print([(k, v.shape) for k, v in f.p.items()])
    tiles = [show(f.light(), ex)]
    for k in f.names:
        if k.startswith("Combined_"): tiles.append(show(f.light(k[9:]), ex))
    known = {"Combined", "alpha", "Denoising Albedo", "Denoising Normal", "Denoising Depth", "Depth", "Noisy Image"}
    for k in f.names:
        if k not in known and not k.startswith("Combined_") and f.p[k].ndim == 2:
            tiles.append(Image.fromarray((np.clip(f.number(k), 0, 1) * 255).astype(np.uint8)).convert("RGB"))
    n = 2 if len(tiles) > 1 else 1
    w, h = tiles[0].size
    o = Image.new("RGB", (w * n, h * ((len(tiles) + n - 1) // n)))
    for i, t in enumerate(tiles): o.paste(t, ((i % n) * w, (i // n) * h))
    o.save(sys.argv[3])
