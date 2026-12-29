"""What the rendered worlds have in common: clay, lamps, a camera and a clapperboard.

The places behind the table in the first five hours are photographs of things that
are not there. Every one of them is built by a script in this folder and lit and
photographed by Cycles (Blender as a Python module). No models were downloaded.

    python tools/worlds/seed.py wide out.exr [width samples]     then darkroom.py
"""
import math, os, random, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector

TAU = math.tau


def typeface(name):
    """Jost and Limelight are in assets/fonts. The signs in other scripts are Noto fonts, which are not
    included: put them in a folder under the names used here, and say in WORLD_FONTS where that is"""
    for d in (os.environ.get("WORLD_FONTS", ""), os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fonts")):
        if d and os.path.exists(os.path.join(d, name)): return os.path.join(d, name)
    sys.exit(name + " is missing. It is one of the Noto fonts: put it in a folder, and say where in WORLD_FONTS")


# ------------------------------------------------------------------ the empty room
def fresh(seed):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(seed)
    np.random.seed(seed)
    w = bpy.data.worlds.new("night")
    bpy.context.scene.world = w
    sky(w, (0, 0, 0), 0)
    return bpy.context.scene


def sky(w, color, strength):
    w.use_nodes = True
    b = w.node_tree.nodes["Background"]
    b.inputs[0].default_value = (*color, 1)
    b.inputs[1].default_value = strength


def rgb(hex_):
    """a screen colour, as light"""
    c = [int(hex_[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


# ----------------------------------------------------------------------- materials
class Mat:
    """a principled surface, and a short way to say what goes into it"""

    def __init__(self, name, color=(0.5, 0.5, 0.5), metal=0.0, rough=0.5, **more):
        self.m = bpy.data.materials.new(name)
        self.m.use_nodes = True
        self.t = self.m.node_tree
        self.b = self.t.nodes["Principled BSDF"]
        self.set(color=color, metal=metal, rough=rough, **more)

    KEYS = dict(color="Base Color", metal="Metallic", rough="Roughness", coat="Coat Weight", coat_rough="Coat Roughness", sheen="Sheen Weight",
                sheen_rough="Sheen Roughness", sheen_tint="Sheen Tint", glass="Transmission Weight", ior="IOR", sss="Subsurface Weight",
                sss_radius="Subsurface Radius", sss_scale="Subsurface Scale", glow="Emission Color", power="Emission Strength", normal="Normal",
                aniso="Anisotropic", alpha="Alpha", film="Thin Film Thickness", film_ior="Thin Film IOR", spec="Specular IOR Level")

    def set(self, **kw):
        for k, v in kw.items():
            s = self.b.inputs[self.KEYS[k]]
            if hasattr(v, "links"): self.t.links.new(v, s)
            else: s.default_value = (*v, 1) if isinstance(v, tuple) and len(v) == 3 and s.type == "RGBA" else v
        return self

    def node(self, kind, _out=0, **kw):
        """add a node; inputs by name (or _0, _1 .. by number), settings as they are called. Gives back an output"""
        n = self.t.nodes.new("ShaderNode" + kind)
        for k, v in kw.items():
            if k.startswith("_"): s = n.inputs[int(k[1:])]
            elif k in n.inputs: s = n.inputs[k]
            else:
                setattr(n, k, v)
                continue
            if hasattr(v, "links"): self.t.links.new(v, s)
            else: s.default_value = v
        self.last = n
        return n.outputs[_out]

    def math(self, op, a, b=0.0, c=0.0, clamp=False):
        return self.node("Math", operation=op, use_clamp=clamp, _0=a, _1=b, _2=c)

    def step(self, a, b, x):
        """0 below a, 1 above b, and no corner on the way"""
        return self.node("MapRange", interpolation_type="SMOOTHSTEP", _0=x, _1=a, _2=b, _3=0.0, _4=1.0)

    def ramp(self, x, stops, mode="LINEAR"):
        out = self.node("ValToRGB", _0=x)
        r = self.last.color_ramp
        r.interpolation = mode
        while len(r.elements) < len(stops): r.elements.new(0.5)
        for e, (p, c) in zip(r.elements, stops):
            e.position = p
            e.color = (*c, 1) if isinstance(c, tuple) else (c, c, c, 1)
        return out

    def attr(self, name, kind="GEOMETRY", out="Fac"):
        n = self.t.nodes.new("ShaderNodeAttribute")
        n.attribute_name = name
        n.attribute_type = kind
        return n.outputs[out]

    def where(self, kind="Object"):
        n = self.t.nodes.new("ShaderNodeTexCoord")
        return n.outputs[kind]

    def noise(self, at=None, scale=5.0, detail=4.0, rough=0.5, distort=0.0, out=0):
        kw = dict(Scale=scale, Detail=detail, Roughness=rough, Distortion=distort)
        if at is not None: kw["Vector"] = at
        return self.node("TexNoise", _out=out, **kw)

    def stretch(self, v, s):
        return self.node("Mapping", Vector=v, Scale=s)

    def bump(self, height, strength=0.5, distance=0.02, normal=None):
        kw = dict(Strength=strength, Distance=distance, Height=height)
        if normal is not None: kw["Normal"] = normal
        return self.node("Bump", **kw)

    def mix(self, f, a, b):
        self.node("Mix", data_type="RGBA")
        n = self.last
        for s, v in ((n.inputs[0], f), (n.inputs[6], a), (n.inputs[7], b)):
            if hasattr(v, "links"): self.t.links.new(v, s)
            else: s.default_value = (*v, 1) if isinstance(v, tuple) and len(v) == 3 else v
        return n.outputs[2]

    def write(self, name, value):
        """a number that is not light, for the shader that will move the light later"""
        n = self.t.nodes.new("ShaderNodeOutputAOV")
        n.aov_name = name
        if hasattr(value, "links"): self.t.links.new(value, n.inputs["Value"])
        else: n.inputs["Value"].default_value = value
        return self


# ------------------------------------------------------------------------ geometry
def put(name, data, mat=None, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, group="", parent=None):
    o = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(o)
    if mat is not None:
        m = mat.m if isinstance(mat, Mat) else mat
        if hasattr(data, "materials") and len(data.materials) == 0: data.materials.append(m)
    o.location = at
    o.rotation_euler = turn
    o.scale = (size,) * 3 if isinstance(size, (int, float)) else size
    if group: o.lightgroup = group
    if parent is not None: o.parent = parent
    return o


def mesh(name, verts, quads, smooth=True, **attrs):
    """verts (n,3), quads (m,4) or a list of polygons; float attributes per vertex"""
    me = bpy.data.meshes.new(name)
    verts = np.asarray(verts, dtype=np.float32)
    if isinstance(quads, np.ndarray):
        m, k = quads.shape
        me.vertices.add(len(verts)); me.loops.add(m * k); me.polygons.add(m)
        me.vertices.foreach_set("co", verts.ravel())
        me.loops.foreach_set("vertex_index", quads.astype(np.int32).ravel())
        me.polygons.foreach_set("loop_start", np.arange(0, m * k, k, dtype=np.int32))
    else:
        me.from_pydata([tuple(v) for v in verts.tolist()], [], quads)
    me.update(calc_edges=True)
    if smooth: me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
    for k, v in attrs.items():
        a = me.attributes.new(k, "FLOAT", "POINT")
        a.data.foreach_set("value", np.asarray(v, dtype=np.float32).ravel())
    me.validate()
    return me


def grid_quads(nu, nv, wrap=False):
    """quads of a (nu x nv) sheet of vertices, row by row; wrap closes it along v"""
    i, j = np.meshgrid(np.arange(nu - 1), np.arange(nv if wrap else nv - 1), indexing="ij")
    j2 = (j + 1) % nv
    return np.stack([i * nv + j, i * nv + j2, (i + 1) * nv + j2, (i + 1) * nv + j], -1).reshape(-1, 4)


def spline(ctrl, n):
    """a smooth line through some points (centripetal enough for roots and cables)"""
    p = np.asarray(ctrl, dtype=float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    seg = len(p) - 3
    t = np.linspace(0, seg - 1e-6, n)
    i = t.astype(int)
    f = (t - i)[:, None]
    a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    q = 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3)
    # even steps
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    u = np.linspace(0, s[-1], n)
    return np.stack([np.interp(u, s, q[:, k]) for k in range(p.shape[1])], -1)


def frames(p):
    """two directions across a line that do not twist on the way"""
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    up = np.array([0, 0, 1.0]) if abs(t[0][2]) < 0.9 else np.array([1.0, 0, 0])
    n = np.cross(t[0], up); n /= np.linalg.norm(n)
    ns = [n]
    for k in range(1, len(p)):
        v = np.cross(t[k - 1], t[k]); s = np.linalg.norm(v)
        n = ns[-1]
        if s > 1e-8:
            v /= s; a = math.atan2(s, float(np.dot(t[k - 1], t[k])))
            n = n * math.cos(a) + np.cross(v, n) * math.sin(a) + v * np.dot(v, n) * (1 - math.cos(a))
        ns.append(n / np.linalg.norm(n))
    ns = np.array(ns)
    return ns, np.cross(t, ns)


def tube(p, r, around=16, relief=None, cap=True, **attrs):
    """a tube along p with radius r (one per point), and a skin: relief(along, around) in units of r"""
    p = np.asarray(p, dtype=float)
    n = len(p)
    r = np.broadcast_to(np.asarray(r, dtype=float), (n,))
    a, b = frames(p)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    th = np.linspace(0, TAU, around, endpoint=False)
    S, T = np.meshgrid(s, th, indexing="ij")
    R = r[:, None] * (1.0 + (relief(S, T, r[:, None]) if relief else 0.0))
    v = p[:, None, :] + R[..., None] * (np.cos(T)[..., None] * a[:, None, :] + np.sin(T)[..., None] * b[:, None, :])
    q = grid_quads(n, around, wrap=True)
    A = {k: np.broadcast_to(np.asarray(x, dtype=float).reshape(n, -1), (n, around)) for k, x in attrs.items()}
    A["along"] = S
    A["round"] = T / TAU
    v = v.reshape(-1, 3)
    if cap:
        # both ends closed with one more ring drawn to a point
        for e, ring in ((p[0], range(around)), (p[-1], range((n - 1) * around, n * around))):
            k = len(v)
            v = np.vstack([v, np.repeat(e[None], around, 0)])
            ring = np.array(list(ring))
            new = np.arange(k, k + around)
            f = np.stack([ring, np.roll(ring, -1), np.roll(new, -1), new], -1)
            q = np.vstack([q, f[:, ::-1] if e is p[0] else f])
            A = {x: np.concatenate([y.reshape(-1), y.reshape(-1)[ring]]) for x, y in A.items()}
    return mesh("tube", v, q, **A)


def lathe(profile, around=64, **attrs):
    """profile: (r, z) from bottom to top"""
    pr = np.asarray(profile, dtype=float)
    th = np.linspace(0, TAU, around, endpoint=False)
    v = np.stack([pr[:, 0:1] * np.cos(th), pr[:, 0:1] * np.sin(th), np.broadcast_to(pr[:, 1:2], (len(pr), around))], -1)
    return mesh("lathe", v.reshape(-1, 3), grid_quads(len(pr), around, wrap=True)[:, ::-1], **attrs)


def smooth_profile(ctrl, n=64):
    return spline(np.asarray(ctrl, dtype=float), n)


def ball(r=1.0, seg=48, rings=24):
    a = np.linspace(-math.pi / 2, math.pi / 2, rings)
    return lathe(np.stack([np.maximum(np.cos(a), 1e-4) * r, np.sin(a) * r], -1), seg)


def slab(sx, sy, sz, edge=0.02, seg=3):
    """a box with its edges taken off, standing on the ground"""
    me = bpy.data.meshes.new("slab")
    x, y = sx / 2, sy / 2
    me.from_pydata([(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0), (-x, -y, sz), (x, -y, sz), (x, y, sz), (-x, y, sz)], [],
                   [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    if edge > 0:
        import bmesh
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=edge, segments=seg, profile=0.5, affect="EDGES")
        bm.to_mesh(me); bm.free()
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
        me.shade_smooth()
        try: me.set_sharp_from_angle(angle=math.radians(50))
        except Exception: pass
    return me


def join(parts):
    """several meshes with matrices, as one: [(mesh, Matrix)]"""
    import bmesh
    bm = bmesh.new()
    for me, mx in parts:
        c = me.copy(); c.transform(mx); bm.from_mesh(c); bpy.data.meshes.remove(c)
    out = bpy.data.meshes.new("joined")
    bm.to_mesh(out); bm.free()
    out.polygons.foreach_set("use_smooth", np.ones(len(out.polygons), dtype=bool))
    return out


# --------------------------------------------------------------------------- noise
_P = np.random.RandomState(7).permutation(256)
_P = np.concatenate([_P, _P, _P])
_G = np.random.RandomState(8).normal(size=(256, 3)); _G /= np.linalg.norm(_G, axis=1, keepdims=True)


def perlin(x, y, z):
    x, y, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z, float))
    xi, yi, zi = (np.floor(q).astype(int) for q in (x, y, z))
    xf, yf, zf = x - xi, y - yi, z - zi
    u, v, w = (q * q * q * (q * (q * 6 - 15) + 10) for q in (xf, yf, zf))
    out = 0
    for i in (0, 1):
        for j in (0, 1):
            for k in (0, 1):
                g = _G[_P[_P[_P[(xi + i) & 255] + ((yi + j) & 255)] + ((zi + k) & 255)]]
                d = g[..., 0] * (xf - i) + g[..., 1] * (yf - j) + g[..., 2] * (zf - k)
                out = out + d * (u if i else 1 - u) * (v if j else 1 - v) * (w if k else 1 - w)
    return out * 1.6


def fbm(x, y, z, octaves=4, gain=0.5):
    s, a = 0, 1.0
    for _ in range(octaves):
        s = s + a * perlin(x, y, z)
        x, y, z, a = np.asarray(x) * 2.03 + 11.3, np.asarray(y) * 2.03 + 5.1, np.asarray(z) * 2.03 + 7.7, a * gain
    return s


# -------------------------------------------------------------------------- clouds
def puffs(seed, n=74, wide_=1.25, small=3, tall_=0.72):
    """balls of all sizes in a heap: flat underneath, and on top it boils. Not a cloud yet"""
    r = np.random.RandomState(seed); parts = []; big = []
    for i in range(n):
        q = r.uniform(-1, 1) * wide_; h = (1 - (abs(q) / wide_) ** 1.6) * r.uniform(0, 1) ** 0.8 * tall_
        k = r.uniform(0.16, 0.34) * (1.05 - 0.5 * abs(q) / wide_); p = np.array((q, r.uniform(-0.34, 0.34) * (1 - 0.4 * abs(q) / wide_), h))
        parts.append((ball(k, 20, 12), Matrix.Translation(p))); big.append((p, k))
    for i in range(n * small):
        c, k = big[r.randint(len(big))]; d = r.normal(size=3); d[2] = abs(d[2]); d /= np.linalg.norm(d)
        parts.append((ball(r.uniform(0.06, 0.15), 14, 8), Matrix.Translation(c + d * k * 0.95)))
    me = join(parts); o = put("heap", me)
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = 0.03
    out = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    k = len(out.vertices); co = np.empty(k * 3, np.float32); out.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    co[:, 2] = np.where(co[:, 2] < -0.06, -0.06 + (co[:, 2] + 0.06) * 0.25, co[:, 2])
    out.vertices.foreach_set("co", co.ravel()); out.update()
    return out


def vapour(name, color=(0.985, 0.975, 0.99), thick=14.0, haze=(0, 0, 0), glow=0.0, frays=5.0, eaten=1.25, forward=0.3, power=0.0):
    """what clouds are made of. Far ones also carry some of the air in front of them (haze, glow)"""
    q = Mat.__new__(Mat); q.m = bpy.data.materials.new(name); q.m.use_nodes = True; q.t = q.m.node_tree
    for n in list(q.t.nodes): q.t.nodes.remove(n)
    o = q.t.nodes.new("ShaderNodeOutputMaterial"); v = q.t.nodes.new("ShaderNodeVolumePrincipled"); q.t.links.new(v.outputs[0], o.inputs["Volume"])
    at = q.t.nodes.new("ShaderNodeAttribute"); at.attribute_name = "density"
    n = q.noise(q.where("Object"), scale=frays, detail=6, rough=0.62)
    d = q.math("SUBTRACT", q.math("MULTIPLY", at.outputs["Fac"], 2.2), q.math("MULTIPLY", n, eaten))
    d = q.math("MULTIPLY", q.math("MINIMUM", q.math("MAXIMUM", d, 0.0), 1.0), thick)
    v.inputs["Density Attribute"].default_value = ""
    q.t.links.new(d, v.inputs["Density"])
    v.inputs["Color"].default_value = (*color, 1); v.inputs["Anisotropy"].default_value = forward
    if glow > 0:
        v.inputs["Emission Color"].default_value = (*haze, 1); q.t.links.new(q.math("MULTIPLY", d, glow), v.inputs["Emission Strength"])
    return q


def cloud(heap, stuff, band=0.16, voxels=150):
    """a heap turned into weather: something that can be put in many places at once"""
    c = bpy.data.collections.new("cloud")
    src = bpy.data.objects.new("heap", heap); src.hide_render = True; c.objects.link(src)
    v = bpy.data.volumes.new("cloud"); o = bpy.data.objects.new("cloud", v); c.objects.link(o)
    m = o.modifiers.new("m", "MESH_TO_VOLUME"); m.object = src; m.density = 1.0; m.interior_band_width = band; m.resolution_mode = "VOXEL_AMOUNT"; m.voxel_amount = voxels
    v.materials.append(stuff.m)
    return c


def drift(c, T):
    e = bpy.data.objects.new("drift", None); e.instance_type = "COLLECTION"; e.instance_collection = c
    bpy.context.scene.collection.objects.link(e); e.matrix_world = T
    return e


# ------------------------------------------------------------------ light and camera
def area(at, to, size, power, color=(1, 1, 1), group="", spread=math.pi, shape="DISK", size_y=None):
    l = bpy.data.lights.new("area", "AREA")
    l.energy, l.color, l.spread = power, color, spread
    l.shape = "ELLIPSE" if size_y else shape
    l.size = size
    if size_y: l.size_y = size_y
    o = bpy.data.objects.new("area", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = at
    o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    if group: o.lightgroup = group
    return o


def spot(at, to, angle, power, color=(1, 1, 1), group="", blend=0.3, radius=0.1):
    l = bpy.data.lights.new("spot", "SPOT")
    l.energy, l.color, l.spot_size, l.spot_blend, l.shadow_soft_size = power, color, angle, blend, radius
    o = bpy.data.objects.new("spot", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = at
    o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    if group: o.lightgroup = group
    return o


def point(at, power, color=(1, 1, 1), radius=0.05, group=""):
    l = bpy.data.lights.new("point", "POINT")
    l.energy, l.color, l.shadow_soft_size = power, color, radius
    o = bpy.data.objects.new("point", l)
    bpy.context.scene.collection.objects.link(o)
    o.location = at
    if group: o.lightgroup = group
    return o


def camera(at, to, fov, focus=None, fstop=2.0, shift=(0, 0)):
    """fov is up and down, in degrees, whatever the shape of the picture"""
    c = bpy.data.cameras.new("eye")
    c.sensor_fit = "VERTICAL"
    c.angle_y = math.radians(fov)
    c.shift_x, c.shift_y = shift
    c.clip_end = 1000
    o = bpy.data.objects.new("eye", c)
    bpy.context.scene.collection.objects.link(o)
    o.location = at
    o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    if focus:
        c.dof.use_dof = True
        c.dof.focus_distance = focus
        c.dof.aperture_fstop = fstop
    bpy.context.scene.camera = o
    return o


# ------------------------------------------------------------------------- the shot
def shoot(out, size, samples, groups=(), numbers=(), bounces=6, clear=False, exposure=1.0):
    """one photograph, with every group of lamps on its own strip of film"""
    import time
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    c = s.cycles
    c.device = "CPU"
    c.samples = samples
    c.use_adaptive_sampling = True
    c.adaptive_threshold = 0.02
    c.use_denoising = False
    c.max_bounces, c.diffuse_bounces, c.glossy_bounces, c.transmission_bounces = bounces, min(bounces, 3), min(bounces, 5), bounces
    c.caustics_reflective = c.caustics_refractive = False
    c.sample_clamp_indirect = 6.0
    c.film_exposure = exposure
    s.render.film_transparent = clear
    s.render.resolution_x, s.render.resolution_y = size
    s.render.resolution_percentage = 100
    s.render.threads_mode = "AUTO"
    vl = s.view_layers[0]
    vl.cycles.denoising_store_passes = True
    vl.use_pass_z = True
    for g in groups: vl.lightgroups.add(name=g)
    for n in numbers:
        a = vl.aovs.add(); a.name = n; a.type = "VALUE"
    im = s.render.image_settings
    if hasattr(im, "media_type"): im.media_type = "MULTI_LAYER_IMAGE"
    im.file_format = "OPEN_EXR_MULTILAYER"
    im.color_depth = "16"
    im.exr_codec = "ZIP"
    s.render.filepath = out
    t = time.time()
    bpy.ops.render.render(write_still=True)
    print("shot %s %dx%d %d samples: %.0f s" % (out, *size, samples, time.time() - t), flush=True)


def slate(size_wide=(2048, 1152), size_tall=(1080, 1350)):
    """what was asked for on the command line: (tall?, file, size, samples)"""
    tall = sys.argv[1] == "tall"
    out = sys.argv[2]
    full = size_tall if tall else size_wide
    w = int(sys.argv[3]) if len(sys.argv) > 3 else full[0]
    n = int(sys.argv[4]) if len(sys.argv) > 4 else 160
    return tall, out, (w, round(w * full[1] / full[0] / 2) * 2), n
