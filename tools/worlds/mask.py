"""The face everybody has in SYCOPHANCY, and the glove they clap with. The audience wears it, and so does the yes-man."""
from studio import *


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grin(nr=150, nt=260):
    """it was made once and it was thought to be enough"""
    rho, th = np.meshgrid(np.linspace(0, 1, nr) ** 0.85, np.linspace(0, TAU, nt, endpoint=False), indexing="ij")
    chin = 1 - 0.20 * smooth(0.1, 1.0, -np.sin(th))
    x, y = rho * np.cos(th) * chin, rho * np.sin(th) * 1.30
    r2 = np.clip(rho ** 2, 0, 1)
    z = 0.80 * np.sqrt(np.clip(1 - r2 ** 1.12, 0, 1))
    ax = np.abs(x)
    g = lambda a, b, sa, sb, k: k * np.exp(-((ax - a) / sa) ** 2 - ((y - b) / sb) ** 2)
    z += 0.21 * np.exp(-(x / (0.10 + 0.05 * smooth(0.3, -0.15, y))) ** 2) * smooth(0.46, -0.06, y) * smooth(-0.24, -0.13, y)       # nose
    z += g(0.11, -0.13, 0.055, 0.05, 0.055)
    z += g(0.52, -0.17, 0.22, 0.17, 0.10) + g(0.36, 0.45, 0.24, 0.055, 0.055) - g(0.38, 0.17, 0.19, 0.12, 0.05) + g(0.0, -1.02, 0.20, 0.13, 0.06)
    # eyes pressed shut with delight
    ex = (ax - 0.385) / 0.215
    c = 0.130 + 0.105 * (1 - ex ** 2)
    t = 0.050 * np.clip(1 - ex ** 2, 0, 1) ** 0.55
    eye = np.where(np.abs(ex) < 1, 1 - np.abs(y - c) / np.maximum(t, 1e-3), -1)
    # and a mouth with nothing in it
    mx = x / (0.60 - 0.05 * smooth(-0.4, -0.7, y))
    top = -0.445 + 0.185 * mx ** 2
    low = -0.445 - 0.385 * np.clip(1 - np.abs(mx) ** 2.1, 0, 1) ** 0.62 + 0.185 * mx ** 2
    mid, half = (top + low) / 2, np.maximum((top - low) / 2, 1e-3)
    mouth = np.where(np.abs(mx) < 1, (1 - np.abs(y - mid) / half) * np.minimum(half / 0.10, 1), -1)
    lip = np.exp(-((mouth - 0.0) / 0.20) ** 2)
    z += 0.030 * lip * (np.abs(mx) < 1.05) + 0.020 * np.exp(-(eye / 0.6) ** 2) * (np.abs(ex) < 1.0)
    inside = np.maximum(smooth(0.0, 0.30, eye), smooth(0.02, 0.20, mouth))
    z -= 0.26 * inside
    blush_ = np.clip(np.exp(-((ax - 0.60) / 0.15) ** 2 - ((y + 0.14) / 0.14) ** 2) * 0.85, 0, 1)
    edge = smooth(0.94, 1.0, rho)
    z -= 0.05 * edge
    v = np.stack([x, -z, y], -1).reshape(-1, 3)
    return mesh("grin", v, grid_quads(nr, nt, wrap=True)[:, ::-1], hole=smooth(0.12, 0.35, inside), blush=blush_)


def hand(fine=0.030):
    """a white glove: soft lumps that run into each other"""
    mb = bpy.data.metaballs.new("glove")
    mb.resolution = fine; mb.render_resolution = fine; mb.threshold = 0.25
    def lump(a, b, r0, r1, n):
        for k in range(n):
            t = k / max(n - 1, 1)
            e = mb.elements.new(); e.co = tuple(np.array(a) * (1 - t) + np.array(b) * t); e.radius = (r0 * (1 - t) + r1 * t) * 1.62
    for x, L, lean in ((-0.20, 0.44, -0.10), (-0.065, 0.52, -0.03), (0.070, 0.49, 0.05), (0.195, 0.38, 0.16)):
        lump((x, 0, 0.36), (x + lean * L * 1.4, -0.05, 0.36 + L), 0.082, 0.066, 11)
    lump((-0.17, 0, 0.06), (-0.17, 0, 0.34), 0.135, 0.125, 5); lump((0.0, 0.02, 0.0), (0.0, 0.0, 0.36), 0.155, 0.140, 6); lump((0.15, 0, 0.06), (0.16, 0, 0.33), 0.130, 0.120, 5)
    lump((-0.22, -0.03, 0.08), (-0.47, -0.10, 0.42), 0.105, 0.072, 9)
    lump((0, 0, -0.30), (0, 0, 0.0), 0.150, 0.150, 5)
    ob = bpy.data.objects.new("glove", mb); bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
    return me
