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
    # Godot should leave it a picture, and not make a texture of it (src/plates.gd)
    if not os.path.exists(f + ".import") or 'importer="image"' not in open(f + ".import").read():
        open(f + ".import", "w").write('[remap]\n\nimporter="image"\ntype="Image"\n')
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
    "lake": [("base", "base", "rgb", 0.5), ("near", "near", "grey", 3.0), ("far", "far", "grey", 3.0), ("home", "home", "grey", 3.0), ("wave", "#wave", "number", 1.0)],
    "lakefly": [("fly", "fly", "grey", 1.5)],
    "clouds": [("key", "key", "grey", 0.4), ("rim", "rim", "grey", 0.15), ("air", "air", "grey", 0.08), ("cover", "@soft", "grey", 1.0)],
    "dreams": [("things", "moonlit", "rgb", 2.0), ("shine", "lamps", "grey", 6.0), ("there", "@alpha", "grey", 1.0)],
    "sleeper": [("moon", "moonlit", "grey", 2.0), ("disc", "@alpha", "grey", 1.0)],
    "sea": [("key", "key", "grey", 0.16), ("rim", "rim", "grey", 0.6), ("zapl", "zapl", "grey", 60.0), ("zapr", "zapr", "grey", 60.0), ("lamp", "lamp", "grey", 6.0)],
    "field": [("day", "amb", "rgb", 0.4), ("sun", "back", "grey", 0.8), ("you", "you", "grey", 0.6), ("alpha", "@alpha", "grey", 1.0)],
    "fieldaway": [("base", "amb", "rgb", 0.4), ("dawn", "back", "grey", 0.8)],
    "stairs": [("key", "key", "grey", 1.2), ("rim", "rim", "grey", 1.2), ("lamp", "lamp", "grey", 6.0)],
    "valley": [("base", "amb", "rgb", 0.5), ("sun", "sun", "grey", 1.2), ("lamp", "lamp", "grey", 3.0)],
    "valleyfull": [("things", "amb", "rgb", 0.5), ("shine", "sun", "grey", 1.2)],
    "palace": [("base", "amb", "rgb", 0.6), ("sun", "sun", "grey", 1.6), ("dusk", "dusk", "grey", 1.6)],
    "palacebare": [("bare", "amb", "rgb", 0.6), ("bsun", "sun", "grey", 1.6), ("bdusk", "dusk", "grey", 1.6)],
    "palacelate": [("things", "amb", "rgb", 0.6), ("shine", "sun", "grey", 1.6), ("gloam", "dusk", "grey", 1.6), ("lamp", "lamp", "grey", 4.0)],
    "walk": [("walk", "amb", "rgb", 0.6), ("noon", "sun", "grey", 1.6), ("low", "dusk", "grey", 1.6), ("own", "lamp", "grey", 4.0)],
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
        if src == "@soft":
            # nothing about a cloud is certain, but it should not be made of sand either
            a = np.clip(f.p["alpha"], 0, 1); a = pyoidn.denoise(np.ascontiguousarray(np.repeat(a[..., None], 3, -1)), hdr=False)[..., 0]
            keep(prefix + name, Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)), 92, folder=folder); continue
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
    if kind == "sea":
        # the sky was photographed on another night, and a good deal smaller. The sea stands in front of it
        import cv2
        f, g = Film(files[0]), Film(files[1]); a = np.clip(f.p["alpha"], 0, 1); size = a.shape[::-1]
        clear = lambda x: pyoidn.denoise(np.ascontiguousarray(np.repeat(x[..., None], 3, -1)), hdr=False)[..., 0]
        big = lambda x: np.maximum(cv2.resize(x, size, interpolation=cv2.INTER_CUBIC), 0)
        for name, src, how, top in PRINTS[kind]:
            x = lum(f.light(src))
            if "Combined_" + src in g.p: x = x + big(lum(g.light(src))) * (1 - a)
            print("%-10s brightest %.2f, 999 in 1000 under %.2f, middle %.4f" % (name, x.max(), np.percentile(x, 99.9), np.median(x)), end="   ")
            keep(pre + name, Image.fromarray(enc(x, top)), 84, folder=folder)
        cover = a + np.clip(big(clear(np.clip(g.p["alpha"], 0, 1))), 0, 1) * (1 - a)
        keep(pre + "cover", Image.fromarray((np.clip(cover, 0, 1) * 255).round().astype(np.uint8)), 90, folder=folder)
        # how much of it is water, and so how far it may go up and down
        w = cv2.GaussianBlur(np.clip(f.number("wave"), 0, 1) * a, (0, 0), size[0] / 700.0)
        w = cv2.resize(w, (size[0] // 2, size[1] // 2), interpolation=cv2.INTER_AREA)
        keep(pre + "wave", Image.fromarray((np.clip(w, 0, 1) * 255).round().astype(np.uint8)), 92, folder=folder)
        sys.exit()
    if kind == "field":
        # what is far away is a little soft, and everybody has their own moment
        import cv2
        f, g = Film(files[0]), Film(files[1]); k = f.albedo.shape[1] / 2048.0 * (1.0 if way == "w" else 1.6)
        far = lambda x: np.clip((x - 0.10) / 0.55, 0, 1)
        def soft(x, m):
            a, b = cv2.GaussianBlur(x, (0, 0), 1.1 * k), cv2.GaussianBlur(x, (0, 0), 2.3 * k)
            m = cv2.GaussianBlur(far(m), (0, 0), 3 * k); m = m if x.ndim == 2 else m[..., None]
            return np.where(m < 0.5, x + (a - x) * m * 2, a + (b - a) * (m * 2 - 1))
        for film, which in ((f, "field"), (g, "fieldaway")):
            mist = np.clip(film.number("mist"), 0, 1)
            for name, src, how, top in PRINTS[which]:
                x = np.clip(film.p["alpha"], 0, 1) if src == "@alpha" else film.light(src)
                if how == "grey" and x.ndim == 3: x = lum(x)
                x = np.maximum(soft(x, mist), 0)
                print("%-10s brightest %.2f, 999 in 1000 under %.2f, middle %.4f" % (name, x.max(), np.percentile(x, 99.9), np.median(x)), end="   ")
                if src == "@alpha": keep(pre + name, Image.fromarray((np.clip(x, 0, 1) * 255).round().astype(np.uint8)), 85, folder=folder)
                else: keep(pre + name, Image.fromarray(enc(x, top)), 82, folder=folder)
        h, w = f.albedo.shape[:2]; small = (w // 2, h // 2)
        when = cv2.medianBlur((np.clip(f.number("when"), 0, 1) * 250).round().astype(np.uint8), 5)
        # whatever stands next to a flower turns with that one: they are a little wider from behind
        _, near = cv2.distanceTransformWithLabels((when == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        names = np.zeros(near.max() + 1, np.uint8); names[near[when > 0]] = when[when > 0]; when = names[near]
        keep(pre + "when", Image.fromarray(cv2.resize(when, small, interpolation=cv2.INTER_NEAREST)), 90, folder=folder)
        keep(pre + "mist", Image.fromarray((np.clip(cv2.resize(np.clip(f.number("mist"), 0, 1), small, interpolation=cv2.INTER_AREA), 0, 1) * 255).astype(np.uint8)), 80, folder=folder)
        sys.exit()
    if kind == "valley":
        # once with nobody in it, and once with everybody. The second picture only holds what is different
        import cv2
        f, g = Film(files[0]), Film(files[1]); h, w = f.albedo.shape[:2]; k = w / (2048.0 if way == "w" else 1280.0); small = (w // 2, h // 2)
        both = lambda z: np.sqrt(lum(z.light("amb")) + lum(z.light("sun")))
        id_ = whole(g.number("who")); d = np.abs(both(f) - both(g)) > 0.055
        far, lab = cv2.distanceTransformWithLabels((id_ == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        table = np.zeros(lab.max() + 1, np.uint8); table[lab[id_ > 0]] = id_[id_ > 0]
        d = cv2.morphologyEx((d & (far < 70 * k)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); m = max(3, int(round(4 * k)) * 2 + 1)
        d = cv2.dilate(((d > 0) | (id_ > 0)).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (m, m)))
        ids = np.where(d > 0, table[lab], 0).astype(np.uint8); near = cv2.dilate(d, np.ones((9, 9), np.uint8))
        for film, which in ((f, "valley"), (g, "valleyfull")):
            for name, src, how, top in PRINTS[which]:
                x = film.light(src); x = lum(x) if how == "grey" else x; there = np.clip(f.p["alpha"], 0, 1) > 0.5
                print("%-10s brightest %.2f, 999 in 1000 under %.2f, middle %.4f" % (name, x.max(), np.percentile(x[there], 99.9), np.median(x[there])), end="   ")
                if film is g: x = x * (near if x.ndim == 2 else near[..., None])
                keep(pre + name, Image.fromarray(enc(x, top)), 76 if name != "lamp" else 70, folder=folder)
        keep(pre + "alpha", Image.fromarray((np.clip(f.p["alpha"], 0, 1) * 255).round().astype(np.uint8)), 85, folder=folder)
        keep(pre + "mist", Image.fromarray((np.clip(cv2.resize(np.clip(f.number("mist"), 0, 1), small, interpolation=cv2.INTER_AREA), 0, 1) * 255).astype(np.uint8)), 80, folder=folder)
        keep(pre + "who", Image.fromarray(ids), lossless=True, folder=folder)
        sys.exit()
    if kind == "walk":
        # eight of them and six steps: whoever is on the way is cut out of this. They belong to the palace
        f = Film(files[0]); pre = pre.replace("walk_", "palace_")
        for name, src, how, top in PRINTS["walk"]:
            x = f.light(src); x = lum(x) if how == "grey" else x; print("%-10s brightest %.2f, 999 in 1000 under %.2f" % (name, x.max(), np.percentile(x, 99.9)), end="   ")
            keep(pre + name, Image.fromarray(enc(x, top)), 82, folder=folder)
        keep(pre + "there", Image.fromarray((np.clip(f.p["alpha"], 0, 1) * 255).round().astype(np.uint8)), 88, folder=folder)
        sys.exit()
    if kind == "palace":
        # three photographs of the same sand: with lions, without them, and with somebody there
        import cv2
        A, M, B = (Film(x) for x in files); h, w = A.albedo.shape[:2]; k = w / (2048.0 if way == "w" else 1280.0); small = (w // 2, h // 2)
        both = lambda z: np.sqrt(lum(z.light("amb")) + lum(z.light("sun")) + 0.4 * lum(z.light("dusk")))
        a, m, b = both(A), both(M), both(B); round_ = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(r * k) * 2 + 1,) * 2)
        wa, wm, wb = (whole(z.number("who"), 32) for z in (A, M, B)); when = np.clip(B.number("when"), 0, 1)
        def zone(ids, d, reach, grow):
            """everything that is different belongs to the nearest one that could have done it"""
            far, lab = cv2.distanceTransformWithLabels((ids == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
            t = np.zeros(lab.max() + 1, np.uint8); t[lab[ids > 0]] = ids[ids > 0]; tw = np.zeros(lab.max() + 1, np.float32); tw[lab[ids > 0]] = when[ids > 0]
            d = cv2.morphologyEx((d & (far < reach * k)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); d = cv2.dilate(((d > 0) | (ids > 0)).astype(np.uint8), round_(grow))
            return np.where(d > 0, t[lab], 0).astype(np.uint8), tw[lab]
        lion, _ = zone(np.where(wa >= 17, wa, np.where(wm >= 17, wm, 0)), np.abs(a - m) > 0.05, 170, 4)
        seat, at_ = zone(np.where(wb <= 16, wb, 0), np.abs(b - m) > 0.05, 90, 3); lion = np.where(lion > 0, lion - 16, 0)
        print("lions", np.unique(lion), "seats", np.unique(seat))
        near = cv2.dilate(((lion > 0) | (seat > 0)).astype(np.uint8), np.ones((9, 9), np.uint8)); under = cv2.dilate(((lion > 0) & (seat > 0)).astype(np.uint8), np.ones((9, 9), np.uint8))
        for film, which, mask in ((A, "palace", None), (M, "palacebare", under), (B, "palacelate", near)):
            for name, src, how, top in PRINTS[which]:
                x = film.light(src); x = lum(x) if how == "grey" else x; there = np.clip(film.p["alpha"], 0, 1) > 0.5
                print("%-7s brightest %.2f, 999 in 1000 under %.2f, middle %.4f" % (name, x.max(), np.percentile(x[there], 99.9), np.median(x[there])), end="   ")
                if mask is not None and name != "lamp": x = x * (mask if x.ndim == 2 else mask[..., None])
                if film is M: x = cv2.resize(x, small, interpolation=cv2.INTER_AREA)
                keep(pre + name, Image.fromarray(enc(x, top)), 76 if name != "lamp" else 70, folder=folder)
        keep(pre + "alpha", Image.fromarray((np.clip(A.p["alpha"], 0, 1) * 255).round().astype(np.uint8)), 85, folder=folder)
        for n, z in (("mist", A), ("mistb", M)): keep(pre + n, Image.fromarray((np.clip(cv2.resize(np.clip(z.number("air"), 0, 1), small, interpolation=cv2.INTER_AREA), 0, 1) * 255).round().astype(np.uint8)), 88, folder=folder)
        keep(pre + "whose", Image.fromarray(np.stack([lion, seat, (np.where(seat > 8, at_, 0) * 255).round().astype(np.uint8)], -1).astype(np.uint8)), lossless=True, folder=folder)
        sys.exit()
    f = develop(kind, files[0], pre, folder=folder)
    if kind == "babel":
        g = develop("babelfree", files[1], pre, folder=folder)
        a, b = whole(f.number("who")), whole(g.number("who"))
        keep(pre + "who", Image.fromarray(np.where(b > 0, b, a) * 16 + hung(whole(f.number("storey")))), lossless=True, folder=folder)
    if kind == "theatre": develop("gloves", files[1], pre, folder=folder)
    if kind == "lake": develop("lakefly", files[1], pre, folder=folder)
    if kind == "stairs":
        # what was not the same the second time, piece by piece
        import cv2
        g = Film(files[1]); a, b = lum(f.light()), lum(g.light())
        d = (np.abs(np.sqrt(a) - np.sqrt(b)) > 0.045).astype(np.uint8); k = max(3, a.shape[1] // 300)
        d = cv2.morphologyEx(d, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); d = cv2.dilate(d, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (4 * k + 1,) * 2))
        n, lab, st, _ = cv2.connectedComponentsWithStats(d); ids = np.zeros(lab.shape, np.uint8); m = 0
        for i in sorted(range(1, n), key=lambda i: -st[i][4]):
            if st[i][4] < 60 * k * k or m >= 15: continue
            m += 1; ids[lab == i] = m; print("wrong thing", m, "at", st[i][:4] / np.array([a.shape[1], a.shape[0]] * 2))
        ids = cv2.resize(ids, (ids.shape[1] // 2, ids.shape[0] // 2), interpolation=cv2.INTER_NEAREST)
        keep(pre + "which", Image.fromarray(ids), lossless=True, folder=folder)
        near = cv2.dilate((cv2.resize(ids, a.shape[::-1], interpolation=cv2.INTER_NEAREST) > 0).astype(np.uint8), np.ones((9, 9), np.uint8))
        for name, src, how, top in PRINTS[kind]:
            keep(pre + name + "b", Image.fromarray(enc(lum(g.light(src)) * near, top)), 84, folder=folder)
    if kind == "clouds":
        develop("dreams", files[1], pre, folder=folder)
        develop("sleeper", files[2], pre, folder=folder)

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
