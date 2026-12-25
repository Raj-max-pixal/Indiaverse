"""Builds MAZINDI people from the CC0 MakeHuman base mesh.
needs Blender's Python module (pip install bpy pillow scipy opencv-python-headless).
usage: python build_characters.py <makehuman>/makehuman/data <asset data> <out dir> [name ...]
<asset data> is the data folder of the MakeHuman 1.1.1 release: skins, hair, eyebrows, clothes and shoes,
all released as CC0 by the MakeHuman community. Shirts, veshti, sari and kurta are cut and draped here; every bone keeps an identity rest
rotation, so gameplay code can pose limbs with plain model-space rotations."""
import io, json, os, re, sys
import numpy as np
from PIL import Image, ImageFilter
from glb import Glb

DATA, MH, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
V, VT, FACES = [], [], {}
g = None
for l in open(f"{DATA}/3dobjs/base.obj"):
    if l.startswith("v "): V.append([float(x) for x in l.split()[1:4]])
    elif l.startswith("vt "): VT.append([float(x) for x in l.split()[1:3]])
    elif l.startswith("g "): g = l[2:].strip()
    elif l.startswith("f "):
        q = [tuple(int(x) - 1 for x in c.split("/")[:2]) for c in l.split()[1:]]
        for i in range(1, len(q) - 1): FACES.setdefault(g, []).append((q[0], q[i], q[i + 1]))
V = np.array(V); VT = np.array(VT)
TRI = {k: np.array(f)[:, :, 0] for k, f in FACES.items() if not k.startswith("joint")}
TUV = {k: np.array(f)[:, :, 1] for k, f in FACES.items() if not k.startswith("joint")}

BONES = [("hips", None, "root"), ("spine", "hips", "spine04"), ("chest", "spine", "spine02"), ("neck", "chest", "neck01"), ("head", "neck", "head")]
for s in "LR":
    BONES += [(f"shoulder.{s}", "chest", f"clavicle.{s}"), (f"upperarm.{s}", f"shoulder.{s}", f"upperarm01.{s}"),
              (f"forearm.{s}", f"upperarm.{s}", f"lowerarm01.{s}"), (f"hand.{s}", f"forearm.{s}", f"wrist.{s}"),
              (f"fingersA.{s}", f"hand.{s}", f"finger3-1.{s}"), (f"fingersB.{s}", f"fingersA.{s}", f"finger3-2.{s}"),
              (f"thumb.{s}", f"hand.{s}", f"finger1-2.{s}"), (f"thigh.{s}", "hips", f"upperleg01.{s}"),
              (f"shin.{s}", f"thigh.{s}", f"lowerleg01.{s}"), (f"foot.{s}", f"shin.{s}", f"foot.{s}"), (f"toe.{s}", f"foot.{s}", f"toe2-1.{s}")]
NAMES = [b[0] for b in BONES]; BI = {n: i for i, n in enumerate(NAMES)}

def bone_of(n):
    s = n[-2:] if n[-2:] in (".L", ".R") else ""; b = n[:-2] if s else n
    if b in ("root", "pelvis"): return "hips"
    if b in ("spine05", "spine04"): return "spine"
    if b in ("spine03", "spine02", "spine01", "breast"): return "chest"
    if b.startswith("neck"): return "neck"
    if b in ("clavicle", "shoulder01"): return "shoulder" + s
    if b.startswith("upperarm"): return "upperarm" + s
    if b.startswith("lowerarm"): return "forearm" + s
    if b == "wrist" or b.startswith("metacarpal"): return "hand" + s
    if b.startswith("finger1"): return ("hand" if b.endswith("-1") else "thumb") + s
    if b.startswith("finger"): return ("fingersA" if b.endswith("-1") else "fingersB") + s
    if b.startswith("upperleg"): return "thigh" + s
    if b.startswith("lowerleg"): return "shin" + s
    if b == "foot": return "foot" + s
    if b.startswith("toe"): return "toe" + s
    return "head"

W = np.zeros((len(V), len(BONES)))
for n, l in json.load(open(f"{DATA}/rigs/default_weights.mhw"))["weights"].items():
    a = np.array(l); W[a[:, 0].astype(int), BI[bone_of(n)]] += a[:, 1]
W[W.sum(1) == 0, 0] = 1; W /= W.sum(1, keepdims=True)
RIG = json.load(open(f"{DATA}/rigs/default.mhskel"))

def target(v, rel, w):
    p = f"{DATA}/targets/{rel}.target"
    a = np.array([[float(x) for x in l.split()] for l in open(p) if l.strip() and l[0] != "#"])
    if len(a): v[a[:, 0].astype(int)] += a[:, 1:] * w

def normals(v, tri):
    n = np.zeros_like(v); fn = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    for k in range(3): np.add.at(n, tri[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

class Part:
    """Triangle soup with attributes; supports clean cuts along a scalar field."""
    def __init__(s, pos, nrm, uv, w, tri, col=None):
        s.pos, s.nrm, s.uv, s.w, s.tri = pos, nrm, uv, w, tri
        s.col = np.ones((len(pos), 4)) if col is None else col
    def copy(s): return Part(*[x.copy() for x in (s.pos, s.nrm, s.uv, s.w, s.tri, s.col)])
    def cut(s, f):
        """keep f >= 0"""
        A = np.hstack([s.pos, s.nrm, s.uv, s.w, s.col]); extra = []; out = []; cache = {}
        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in cache:
                a, b = k; t = f[a] / (f[a] - f[b]); extra.append(A[a] * (1 - t) + A[b] * t); cache[k] = len(A) + len(extra) - 1
            return cache[k]
        for t in s.tri:
            k = f[t] >= 0
            if k.all(): out.append(t); continue
            if not k.any(): continue
            poly = []
            for i in range(3):
                a, b = t[i], t[(i + 1) % 3]
                if f[a] >= 0: poly.append(a)
                if (f[a] >= 0) != (f[b] >= 0): poly.append(mid(a, b))
            for i in range(1, len(poly) - 1): out.append([poly[0], poly[i], poly[i + 1]])
        A = np.vstack([A] + ([np.array(extra)] if extra else [])); nb = s.w.shape[1]
        r = Part(A[:, :3], A[:, 3:6], A[:, 6:8], A[:, 8:8 + nb], np.array(out, int).reshape(-1, 3), A[:, 8 + nb:]); return r.compact()
    def compact(s):
        u, inv = np.unique(s.tri, return_inverse=True)
        return Part(s.pos[u], s.nrm[u], s.uv[u], s.w[u], inv.reshape(-1, 3), s.col[u])
    def push(s, d): s.pos = s.pos + s.nrm * (d[:, None] if isinstance(d, np.ndarray) else d); return s
    def tint(s, c): s.col[:, :3] = c; return s
    def renorm(s): s.nrm = weld_normals(s.pos, s.tri); return s

def weld_normals(pos, tri):
    _, inv = np.unique(np.round(pos, 4), axis=0, return_inverse=True); inv = inv.ravel()
    fn = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]); n = np.zeros((inv.max() + 1, 3))
    for k in range(3): np.add.at(n, inv[tri[:, k]], fn)
    return (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9))[inv]

def join(ps):
    ps = [p for p in ps if len(p.tri)]; o = 0; t = []
    for p in ps: t.append(p.tri + o); o += len(p.pos)
    return Part(*[np.vstack([getattr(p, k) for p in ps]) for k in ("pos", "nrm", "uv", "w")], np.vstack(t), np.vstack([p.col for p in ps]))

def group(v, n, name):
    t, u = TRI[name], TUV[name]
    key, inv = np.unique(np.stack([t.ravel(), u.ravel()], 1), axis=0, return_inverse=True)
    uv = VT[key[:, 1]].copy(); uv[:, 1] = 1 - uv[:, 1]
    p = Part(v[key[:, 0]], n[key[:, 0]], uv, W[key[:, 0]], inv.reshape(-1, 3)); p.src = key[:, 0]; return p

def rigid(pos, tri, bone, uv=None, col=(1, 1, 1)):
    w = np.zeros((len(pos), len(BONES))); w[:, BI[bone]] = 1
    p = Part(pos, np.zeros_like(pos), np.zeros((len(pos), 2)) if uv is None else uv, w, tri)
    p.nrm = weld_normals(pos, tri); return p.tint(col)

def ellipsoid(c, r, bone, col=(1, 1, 1), n=14, power=1.):
    th, ph = np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, np.pi, n // 2 + 1))
    f = lambda x: np.sign(x) * np.abs(x) ** power
    p = np.stack([f(np.cos(th)) * f(np.sin(ph)) * r[0] + c[0], f(np.cos(ph)) * r[1] + c[1], f(np.sin(th)) * f(np.sin(ph)) * r[2] + c[2]], -1)
    h, w = th.shape; i = np.arange(h * w).reshape(h, w); a, b, d, e = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
    tri = np.concatenate([np.stack([a, b, d], -1).reshape(-1, 3), np.stack([a, d, e], -1).reshape(-1, 3)])
    return rigid(p.reshape(-1, 3), tri, bone, np.stack([th, ph], -1).reshape(-1, 2), col)

def tube(pts, rad, bone, col, n=8):
    pts = np.array(pts, float); a = np.linspace(0, 2 * np.pi, n + 1); P = []
    for q, r in zip(pts, rad): P.append(np.stack([q[0] + np.cos(a) * r, np.full(n + 1, q[1]), q[2] + np.sin(a) * r], 1))
    P = np.array(P); h, w = P.shape[:2]; i = np.arange(h * w).reshape(h, w); a, b, d, e = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
    tri = np.concatenate([np.stack([a, b, d], -1).reshape(-1, 3), np.stack([a, d, e], -1).reshape(-1, 3)])
    return rigid(P.reshape(-1, 3), tri, bone, None, col)

def box(c, r, bone, col): return ellipsoid(c, r, bone, col, 20, .35)

def eyes(v):
    pos, uv, tri = [], [], []; ref = []; sc = [1, 1, 1]; on = False
    for l in open(f"{DATA}/eyes/low-poly/low-poly.mhclo"):
        q = l.split()
        if not q or q[0] == "#": continue
        if q[0] in ("x_scale", "y_scale", "z_scale"):
            k = "xyz".index(q[0][0]); sc[k] = abs(v[int(q[1])][k] - v[int(q[2])][k]) / float(q[3])
        elif q[0] == "verts": on = True
        elif on:
            if len(q) == 9: ref.append([float(x) for x in q])
            elif len(q) == 1 and q[0].isdigit(): ref.append([int(q[0])] * 3 + [1, 0, 0, 0, 0, 0])
            else: on = False
    for r in ref: pos.append(sum(v[int(r[k])] * r[3 + k] for k in range(3)) + np.array(r[6:]) * sc)
    vt = []; keys = {}; P = []; U = []
    for l in open(f"{DATA}/eyes/low-poly/low-poly.obj"):
        if l.startswith("vt "): vt.append([float(x) for x in l.split()[1:3]])
        elif l.startswith("f "):
            q = []
            for c in l.split()[1:]:
                k = tuple(int(x) - 1 for x in c.split("/")[:2])
                if k not in keys: keys[k] = len(P); P.append(pos[k[0]]); U.append([vt[k[1]][0], 1 - vt[k[1]][1]])
                q.append(keys[k])
            for i in range(1, len(q) - 1): tri.append([q[0], q[i], q[i + 1]])
    return rigid(np.array(P), np.array(tri), "head", np.array(U))

def jpg(im, q=88): b = io.BytesIO(); im.save(b, "JPEG", quality=q); return b.getvalue()
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def bake_skin(v, J, kind, size=1024):
    """Rasterise the body in UV space and colour texels by where they are on the body."""
    t, u = TRI["body"], TUV["body"]; P = np.zeros((size, size, 3)); M = np.zeros((size, size), bool)
    for ti, ui in zip(t, u):
        q = VT[ui] * size; q[:, 1] = size - q[:, 1]
        x0, y0 = np.floor(q.min(0)).astype(int) - 1; x1, y1 = np.ceil(q.max(0)).astype(int) + 1
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, size), min(y1, size)
        gx, gy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-9: continue
        a = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
        b = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d; c = 1 - a - b
        k = (a > -.08) & (b > -.08) & (c > -.08); yy, xx = gy[k].astype(int), gx[k].astype(int)
        P[yy, xx] = a[k][:, None] * v[ti[0]] + b[k][:, None] * v[ti[1]] + c[k][:, None] * v[ti[2]]; M[yy, xx] = True
    rng = np.random.default_rng(4); x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]
    noise = lambda s: np.asarray(Image.fromarray((rng.random((size // s, size // s)) * 255).astype("u1")).resize((size, size), 3)) / 255. - .5
    col = np.ones((size, size, 3)) * np.array([.86, .66, .52]) if kind != "f" else np.ones((size, size, 3)) * np.array([.90, .71, .57])
    col *= (1 + .10 * noise(64) + .07 * noise(16) + .05 * noise(3))[..., None]
    eye = v[TRI["helper-l-eye"].ravel()].mean(0); ex, ey = abs(eye[0]), eye[1]; front = z > J["head"][2] + .3
    def mix(m, c): col[:] = col * (1 - m[..., None]) + np.array(c) * m[..., None]
    # eye sockets, brows, lips, beard shadow
    mix(.35 * np.exp(-(((x - ex) / .26) ** 2 + ((y - ey + .03) / .20) ** 2)) * front, (.42, .27, .21))
    arc = ey + (.27 if kind != "f" else .30) - .35 * (x - ex) ** 2 + .04 * (x - ex); th = (.055 if kind != "f" else .03) * (1.25 - .6 * smooth(0, .4, x - ex + .1))
    brow = np.exp(-((y - arc) / np.maximum(th, .01)) ** 2) * smooth(.10, .16, x) * (1 - smooth(ex + .20, ex + .30, x)) * front
    mix(np.clip(brow * (1 + noise(2)), 0, 1) * .92, (.07, .05, .045))
    lid = np.exp(-(((x - ex) / .19) ** 2 + ((y - ey - .035) / .035) ** 2) ** 2) * front; mix(lid * (.45 if kind != "f" else .85), (.09, .06, .05))
    up, lo = v[TRI["helper-upper-teeth"].ravel()], v[TRI["helper-lower-teeth"].ravel()]; my = (up[:, 1].min() + lo[:, 1].max()) / 2 + .02
    mz = up[:, 2].max()
    lip = np.exp(-(((x) / .27) ** 2 + ((y - my) / (.105 - .06 * np.clip(x / .3, 0, 1))) ** 2) ** 3) * (z > mz - .1)
    mix(lip * .75, (.60, .33, .30) if kind != "f" else (.68, .24, .24))
    if kind != "f":
        beard = smooth(J["neck"][1] + .55, my - .5, y) * (1 - smooth(my + .15, my + .75, y - .9 * np.clip(x - .35, 0, 1))) * (z > J["head"][2] - .1) * (y > my - 1.) * (1 - lip)
        mix(np.clip(beard * (.30 if kind == "m" else .5) * (1 + 1.4 * noise(2)), 0, 1), (.20, .14, .12))
        if kind == "m2":
            mu = np.exp(-(((x) / .34) ** 2 + ((y - my - .165 + .22 * x) / .075) ** 2) ** 2) * (z > mz - .15); mix(np.clip(mu * (1 + noise(2)), 0, 1) * .95, (.06, .045, .04))
    else:
        mix(smooth(.045, .03, np.hypot(x, y - ey - .36)) * (z > mz), (.62, .04, .06))   # pottu
    scalp = smooth(0, .15, hairline(P, J, eye, kind)); mix(scalp * .9, (.06, .05, .045))
    mean = col[M].mean(0); col[~M] = mean; im = (np.clip(col, 0, 1) * 255).astype("u1")
    return Image.fromarray(im)

def hairline(P, J, eye, kind):
    x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]; hz = J["head"][2]
    top = eye[1] + .62 - .25 * x                                   # forehead line
    side = eye[1] + (.28 if kind != "f" else .05)                  # temple line
    back = eye[1] - (.55 if kind != "f" else .75)                   # nape line
    t = smooth(hz + .95, hz + .55, z); line = top * (1 - t) + side * t
    t2 = smooth(hz + .38, hz + .02, z); line = line * (1 - t2) + back * t2
    return y - line

def weave(size=256):
    y, x = np.mgrid[0:size, 0:size]; r = np.random.default_rng(1)
    a = .90 + .05 * np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2) + .03 * (r.random((size, size)) - .5)
    return Image.fromarray((np.repeat(np.clip(a, 0, 1)[..., None], 3, 2) * 255).astype("u1"))
def strands(size=256):
    r = np.random.default_rng(6); a = np.repeat(r.random((1, size)), size, 0); a = (a + np.roll(a, 1, 1)) / 2; y = np.arange(size)[:, None] / size
    a = .35 + .65 * np.clip(a * (1 + .25 * np.sin(y * 2 * np.pi + np.arange(size)[None] * .4)), 0, 1); return Image.fromarray((np.repeat(a[..., None], 3, 2) * 255).astype("u1"))
def check(size=256):
    y, x = np.mgrid[0:size, 0:size]; a = np.asarray(weave(size)) / 255.
    s = lambda k: ((k % 64) < 10) * .34 + (((k + 20) % 64) < 3) * .25
    return Image.fromarray((np.clip(a * (1 - s(x)[..., None]) * (1 - s(y)[..., None]), 0, 1) * 255).astype("u1"))
def motif(size=512, step=128, big=1., dark=False):
    """Woven or block-printed little flowers, every second row shifted."""
    y, x = np.mgrid[0:size, 0:size].astype("f4"); a = np.asarray(weave(size)).astype("f4")[..., 0] / 255.; row = np.floor(y / step); u = (x + row % 2 * step / 2) % step - step / 2; w = y % step - step / 2; r = np.hypot(u, w) / big; t = np.arctan2(w, u)
    m = (r < 13 + 9 * np.cos(5 * t)) & (r > 4) | (np.abs(r - 30) < 2.2) & (np.cos(10 * t) > -.2); a = a * .82; a = np.where(m, a * .55 if dark else np.minimum(a * 1.32, 1), a); return Image.fromarray((np.repeat(np.clip(a, 0, 1)[..., None], 3, 2) * 255).astype("u1"))
def denim(size=256):
    y, x = np.mgrid[0:size, 0:size]; r = np.random.default_rng(2)
    a = .82 + .10 * np.sin((x + y) * np.pi / 4) + .12 * (r.random((size, size)) - .5)
    return Image.fromarray((np.repeat(np.clip(a, 0, 1)[..., None], 3, 2) * 255).astype("u1"))

def blur(a, n=3):
    for _ in range(n):
        for x in (0, 1): a = (np.roll(a, 1, x) + 2 * a + np.roll(a, -1, x)) / 4
    return a
def cloth(name, q, body, img, puff, pin_y, loose=lambda c: 1., size=1024):
    """Drapes one garment over the body with Blender's cloth simulation, then bakes the folds.
    Returns the garment on its own texture page, its colour picture and its normal map."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; S = .1; up = lambda a: np.stack([a[:, 0], -a[:, 2], a[:, 1]], 1) * S
    def obj(nm, pos, tri, uv=None):
        _, first, inv = np.unique(np.round(pos, 4), axis=0, return_index=True, return_inverse=True); t = inv.ravel()[tri]; ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
        me = bpy.data.meshes.new(nm); me.from_pydata(up(pos[first]).tolist(), [], t[ok].tolist()); 
        if uv is not None: me.uv_layers.new(name="weave").data.foreach_set("uv", uv[tri[ok]].astype("f4").ravel())
        me.validate(); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); o = bpy.data.objects.new(nm, me); sc.collection.objects.link(o); return o, first, tri[ok]
    def only(o):
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    low, first, lt = obj("low", q.pos, q.tri, q.uv)
    b, _, _ = obj("body", body.pos, body.tri); only(b); m = b.modifiers.new("c", "COLLISION"); b.collision.thickness_outer = .003; b.collision.cloth_friction = 12
    hi = low.copy(); hi.data = low.data.copy(); hi.name = "hi"; sc.collection.objects.link(hi); only(hi)
    m = hi.modifiers.new("s", "SUBSURF"); m.levels = 1; m.subdivision_type = "SIMPLE"; bpy.ops.object.modifier_apply(modifier="s")
    n = len(hi.data.vertices); co = np.zeros(n * 3); hi.data.vertices.foreach_get("co", co); co = co.reshape(-1, 3); z = co[:, 2] / S; g = hi.vertex_groups.new(name="pin"); edge = z.max()
    for i in range(n): g.add([i], float(np.clip(pin_y(co[i] / S), 0, 1)), "REPLACE")
    m = hi.modifiers.new("cloth", "CLOTH"); c = m.settings; c.quality = 6; c.mass = .25; c.tension_stiffness = c.compression_stiffness = 12; c.shear_stiffness = 4; c.bending_stiffness = .12; c.air_damping = 3; c.vertex_group_mass = "pin"; c.pin_stiffness = 1; c.shrink_min = -puff
    m.collision_settings.distance_min = .004; m.collision_settings.collision_quality = 2; m.point_cache.frame_end = 45; sc.frame_end = 45
    for f in range(1, 46): sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(hi.evaluated_get(dg)); hi.modifiers.clear(); hi.data = me
    c1 = np.zeros(n * 3); me.vertices.foreach_get("co", c1); c1 = c1.reshape(-1, 3); mv = np.linalg.norm(c1 - co, axis=1); print(f"  {name}: folds move {mv.mean() * 100:.1f} cm on average, {mv.max() * 100:.1f} at most")
    far = np.minimum(1, .035 / np.maximum(mv, 1e-6)); me.vertices.foreach_set("co", (co + (c1 - co) * far[:, None]).ravel()); only(hi)
    m = hi.modifiers.new("s", "SUBSURF"); m.levels = 1; m.render_levels = 1; me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    # the garment itself follows the drape outwards, so sleeves and legs hang loose in outline too
    nl = len(low.data.vertices); nv = np.zeros(nl * 3); low.data.vertices.foreach_get("normal", nv); nv = nv.reshape(-1, 3); fix = up(q.nrm[first]) / S; nv *= np.sign((nv * fix).sum(1) + 1e-9)[:, None]
    d = np.clip(((c1 - co)[:nl] * nv).sum(1), -.002, .022) * np.array([loose(x / S) for x in co[:nl]]); low.data.vertices.foreach_set("co", (co[:nl] + nv * d[:, None]).ravel()); gone = nv * d[:, None] / S; gone = np.stack([gone[:, 0], gone[:, 2], -gone[:, 1]], 1)
    only(low); low.data.uv_layers.new(name="page"); low.data.uv_layers.active = low.data.uv_layers["page"]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=.004); bpy.ops.object.mode_set(mode="OBJECT")
    img.save(f"/tmp/iv_{name}.png"); mat = bpy.data.materials.new("hi"); mat.use_nodes = True; nt = mat.node_tree; t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"/tmp/iv_{name}.png"); u = nt.nodes.new("ShaderNodeUVMap"); u.uv_map = "weave"; nt.links.new(u.outputs[0], t.inputs[0]); e = nt.nodes.new("ShaderNodeEmission"); nt.links.new(t.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], nt.nodes["Material Output"].inputs[0]); hi.data.materials.append(mat)
    m2 = bpy.data.materials.new("low"); m2.use_nodes = True; t2 = m2.node_tree.nodes.new("ShaderNodeTexImage"); m2.node_tree.nodes.active = t2; low.data.materials.append(m2)
    sc.render.engine = "CYCLES"; sc.cycles.samples = 24; bk = sc.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = .035; bk.max_ray_distance = .08; bk.margin = 8; b.hide_render = True; pages = {}
    bpy.ops.object.select_all(action="DESELECT"); hi.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
    for kind in ("EMIT", "NORMAL", "AO"):
        im = bpy.data.images.new(kind, size, size, is_data=kind != "EMIT"); t2.image = im; low.data.uv_layers.active = low.data.uv_layers["page"]; bpy.ops.object.bake(type=kind); px = np.zeros(size * size * 4, "f4"); im.pixels.foreach_get(px); pages[kind] = px.reshape(size, size, 4)[::-1, :, :3]
    os.remove(f"/tmp/iv_{name}.png"); col = np.clip(pages["EMIT"], 0, 1); 
    bald = pages["NORMAL"].sum(2) < .2; pages["NORMAL"][bald] = (.5, .5, 1); pages["AO"][bald] = 1; col[bald] = col[~bald].mean(0); col = col * (.55 + .45 * np.clip(pages["AO"] * 1.15, 0, 1))
    nm = pages["NORMAL"] * 2 - 1; bad = nm[..., 2] < .55; wide = np.asarray(Image.fromarray((bad * 255).astype("u1")).filter(ImageFilter.GaussianBlur(5))) / 255.; nm[..., :2] *= (1 - np.clip(wide * 4, 0, 1))[..., None]      # drape and garment disagree here: keep it plain
    for k in range(2): nm[..., k] = blur(nm[..., k])
    ln = np.linalg.norm(nm[..., :2], axis=2); nm[..., :2] *= np.minimum(1, .5 / np.maximum(ln, 1e-6))[..., None]; nm[..., 2] = np.sqrt(1 - (nm[..., :2] ** 2).sum(2)); pages["NORMAL"] = nm * .5 + .5
    me = low.data; uv = np.zeros(len(me.loops) * 2, "f4"); me.uv_layers["page"].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2).copy(); uv[:, 1] = 1 - uv[:, 1]; lv = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", lv)
    src = first[lv]; key = np.round(np.hstack([src[:, None], uv]), 5); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); s2 = src[ix]
    r = Part(q.pos[s2] + gone[lv[ix]], q.nrm[s2], uv[ix], q.w[s2], inv.reshape(-1, 3), q.col[s2]); pic = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1")); r.renorm(); return r, pic(col), pic(pages["NORMAL"])

def shade(parts, ground=0., rays=48, reach=2.6):
    """Soft contact shading: every vertex is darkened by how much of the sky the person's own body hides."""
    import bpy; from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    P = np.vstack([p.pos for p in parts]); N = np.vstack([p.nrm for p in parts]); o = 0; T = []
    for p in parts: T.append(p.tri + o); o += len(p.pos)
    bvh = BVHTree.FromPolygons([Vector(p) for p in P], [tuple(map(int, t)) for t in np.vstack(T)]); rng = np.random.default_rng(4); d = rng.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; seen = {}; out = np.ones(len(P))
    for i, (p, n) in enumerate(zip(P, N)):
        k = (*np.round(p, 2), *np.round(n, 1))
        if k not in seen:
            q = d + n * 1.02; q /= np.linalg.norm(q, axis=1)[:, None]; a = Vector(p + n * .05); hit = 0.
            for r in q: h = bvh.ray_cast(a, Vector(r), reach); hit += (1 - h[3] / reach) if h[0] is not None else 0
            seen[k] = 1 - hit / rays
        out[i] = seen[k]
    o = 0
    for p in parts: p.col[:, :3] *= (.35 + .65 * np.clip(out[o:o + len(p.pos)] * 1.12, 0, 1))[:, None]; o += len(p.pos)

# --- ready-made CC0 pieces: hair, brows, clothes, shoes ------------------------------
def proxy(v, path):
    """Fits a MakeHuman piece to this body: every vertex hangs on three body vertices. Returns (Part, body vertices it covers)."""
    d, nm = os.path.split(path); ref, sc, gone, mode = [], [1, 1, 1], [], ""
    for l in open(f"{MH}/{path}.mhclo"):
        q = l.split()
        if not q or q[0] == "#": continue
        if q[0] in ("x_scale", "y_scale", "z_scale"): k = "xyz".index(q[0][0]); sc[k] = abs(v[int(q[1])][k] - v[int(q[2])][k]) / float(q[3])
        elif q[0] == "verts": mode = "v"
        elif q[0] == "delete_verts": mode = "d"
        elif mode == "v" and re.match(r"^\d+$", q[0]): ref.append([float(x) for x in q] if len(q) >= 9 else [int(q[0])] * 3 + [1, 0, 0, 0, 0, 0])
        elif mode == "d" and re.match(r"^\d", q[0]):
            t = l.replace("-", " - ").split(); i = 0
            while i < len(t):
                if i + 2 < len(t) and t[i + 1] == "-": gone += range(int(t[i]), int(t[i + 2]) + 1); i += 3
                else: gone.append(int(t[i])); i += 1
        elif not re.match(r"^\d", q[0]) and (ref or mode == "d"): mode = ""
    ref = np.array([r[:9] for r in ref]); ix = ref[:, :3].astype(int); b = ref[:, 3:6]
    pos = (v[ix] * b[..., None]).sum(1) + ref[:, 6:9] * np.array(sc); w = (W[ix] * np.clip(b, 0, 1)[..., None]).sum(1); w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    z = np.load(f"{MH}/{path}.npz"); fv, fu = z["fvert"].astype(int), z["fuvs"].astype(int); tv = np.vstack([fv[:, [0, 1, 2]], fv[:, [0, 2, 3]]]); tu = np.vstack([fu[:, [0, 1, 2]], fu[:, [0, 2, 3]]]); ok = (tv[:, 0] != tv[:, 1]) & (tv[:, 1] != tv[:, 2]) & (tv[:, 0] != tv[:, 2]); tv, tu = tv[ok], tu[ok]
    key, inv = np.unique(np.stack([tv.ravel(), tu.ravel()], 1), axis=0, return_inverse=True); uv = z["texco"][key[:, 1]].copy(); uv[:, 1] = 1 - uv[:, 1]
    p = Part(pos[key[:, 0]], np.zeros((len(key), 3)), uv, w[key[:, 0]], inv.reshape(-1, 3)); return p.renorm(), set(gone)

def pieces(p):
    """Splits a suit where the cloth is not joined: shirt, trousers, belt."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    _, inv = np.unique(np.round(p.pos, 4), axis=0, return_inverse=True); t = inv.ravel()[p.tri]; n = inv.max() + 1
    _, lab = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(n, n)), directed=False)
    for k in np.unique(lab[t[:, 0]]): yield Part(p.pos, p.nrm, p.uv, p.w, p.tri[lab[t[:, 0]] == k], p.col).compact()

def picture(path, size, mode="RGB"): return Image.open(f"{MH}/{path}").convert(mode).resize((size, size), 3)
def png(im): b = io.BytesIO(); im.save(b, "PNG", optimize=True); return b.getvalue()
def fabric(path, size, plain=False):
    """The photographed cloth without its print and its dye: the game gives the colour."""
    import cv2
    a = np.asarray(picture(path, 2048)); h = cv2.cvtColor(a, cv2.COLOR_RGB2HSV); L = a.astype("f4").mean(2)
    if plain:                                    # the print on a T-shirt is painted out
        m = ((h[..., 0] < 24) & (h[..., 1] > 90)).astype("u1"); big = cv2.GaussianBlur(L, (0, 0), 24); m |= (np.abs(L - big) > 26).astype("u1") * (np.arange(2048)[:, None] < 830); m = cv2.dilate(m, np.ones((15, 15), "u1")); a = cv2.inpaint(a, m, 7, cv2.INPAINT_TELEA); L = a.astype("f4").mean(2)
    return L
def tone(L, lo=.30, hi=1., mean=.80): L = L / 255.; m = np.median(L[(L > .04)]); return np.clip(mean + (L - m) / max(m, .12) * mean * .9, lo, hi)
def grey(a, size): return Image.fromarray(np.repeat((np.clip(a, 0, 1) * 255).astype("u1")[..., None], 3, 2)).resize((size, size), 3)
def nmap(path, size): return Image.open(f"{MH}/{path}").convert("RGB").resize((size, size), 3)

HEAD_BOX = (.655, .165, 1.0, .875)              # where the head lies on the photographed skin
def photo_skin(v, J, body, kind, face, size):
    """Photographed skin, repacked so that the face gets half of the picture. Hair roots, stubble and pottu follow the body."""
    import cv2
    S = 2048; a = np.asarray(picture(f"skins/textures/{face}.png", S)).astype("f4") / 255.; P = np.zeros((S, S, 3), "f4"); M = np.zeros((S, S), bool)
    for t in body.tri:
        q = body.uv[t] * S; x0, y0 = np.floor(q.min(0)).astype(int) - 2; x1, y1 = np.ceil(q.max(0)).astype(int) + 2; x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S), min(y1, S); gx, gy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-9: continue
        e = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d; f = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d; g = 1 - e - f; k = (e > -.1) & (f > -.1) & (g > -.1); yy, xx = gy[k].astype(int), gx[k].astype(int)
        P[yy, xx] = e[k][:, None] * body.pos[t[0]] + f[k][:, None] * body.pos[t[1]] + g[k][:, None] * body.pos[t[2]]; M[yy, xx] = True
    skin = np.median(a[M], 0); a = a / skin * np.array([.76, .545, .415])      # one even base: the game multiplies it by each person's own tone
    L = a.mean(2, keepdims=True); a = np.clip(L + (a - L) * 1.05, 0, 1)
    rng = np.random.default_rng(4); x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]; noise = lambda s: np.asarray(Image.fromarray((rng.random((S // s, S // s)) * 255).astype("u1")).resize((S, S), 3)) / 255. - .5
    def mix(m, c): a[:] = a * (1 - m[..., None]) + np.array(c) * m[..., None]
    eye = v[TRI["helper-l-eye"].ravel()].mean(0); up, lo = v[TRI["helper-upper-teeth"].ravel()], v[TRI["helper-lower-teeth"].ravel()]; my = (up[:, 1].min() + lo[:, 1].max()) / 2 + .02; mz = up[:, 2].max()
    grain = np.clip(1 + 2.2 * noise(2) + 1.2 * noise(4), 0, 2)
    if kind in ("m", "m2", "old"):
        lip = np.exp(-(((x) / .27) ** 2 + ((y - my) / (.105 - .06 * np.clip(x / .3, 0, 1))) ** 2) ** 3) * (z > mz - .1)
        beard = smooth(my - 1.05, my - .60, y) * (x < 1.1) * (1 - smooth(my - .02, my + .42, y - .75 * np.clip(x - .40, 0, 1))) * (z > J["head"][2] - .1) * (1 - lip); soft = np.clip(1 + .55 * noise(2) + .35 * noise(4), 0, 2); mix(np.clip(beard * soft * {"m": .20, "m2": .27, "old": .22}[kind], 0, .6), (.12, .095, .085) if kind != "old" else (.60, .58, .56))
        if kind != "m": mu = np.exp(-(((x) / .36) ** 2 + ((y - my - .165 + .22 * x) / .080) ** 2) ** 2) * (z > mz - .15); mix(np.clip(mu * grain * .95, 0, .96), (.035, .028, .026) if kind == "m2" else (.60, .58, .56))
    else: mix(smooth(.050, .036, np.hypot(x, y - eye[1] - .36)) * (z > mz), (.50, .02, .05))
    roots = smooth(-.04, .16, hairline(P, J, eye, "m" if kind != "f" else "f")) * M; mix(np.clip(roots * .93, 0, 1), (.030, .024, .022) if not (kind == "old" or face.startswith("old")) else (.42, .40, .38))
    a = np.clip(a, 0, 1); a[~M] = np.array([.76, .545, .415]); lu = a.mean(2).astype("f4"); g = cv2.GaussianBlur(lu, (0, 0), 1.0) - cv2.GaussianBlur(lu, (0, 0), 7); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1); N = np.stack([-gx * 2.4, gy * 2.4, np.ones_like(g)], 2); N[~M] = (0, 0, 1); N /= np.linalg.norm(N, axis=2, keepdims=True); N = N * .5 + .5
    b = HEAD_BOX; out = []
    for im in (a, N):
        im = Image.fromarray((np.clip(im, 0, 1) * 255).astype("u1")); o = Image.new("RGB", (size, size)); o.paste(im.crop([int(q * S) for q in b]).resize((size // 2, size), 1), (0, 0)); o.paste(im.crop((0, 0, int(.70 * S), S)).resize((size // 2, size), 1), (size // 2, 0)); out.append(o)
    c = body.uv[body.tri].mean(1); head = (c[:, 0] > b[0]) & (c[:, 1] > b[1]) & (c[:, 1] < b[3]) & (body.w[body.tri][:, :, BI["head"]].mean(1) + body.w[body.tri][:, :, BI["neck"]].mean(1) + body.w[body.tri][:, :, BI["chest"]].mean(1) > .5)
    A, B = Part(body.pos, body.nrm, body.uv, body.w, body.tri[head], body.col).compact(), Part(body.pos, body.nrm, body.uv, body.w, body.tri[~head], body.col).compact()
    A.uv = np.stack([np.clip((A.uv[:, 0] - b[0]) / (b[2] - b[0]), .002, .998) / 2, (A.uv[:, 1] - b[1]) / (b[3] - b[1])], 1); B.uv = np.stack([.5 + np.clip(B.uv[:, 0] / .70, .002, .998) / 2, B.uv[:, 1]], 1)
    return join([A, B]), out[0], out[1]

def eye_picture():
    a = np.asarray(Image.open(f"{DATA}/eyes/materials/brown_eye.png").convert("RGB").resize((512, 512), 1)).astype("f4") / 255.; L = a.mean(2, keepdims=True); w = smooth(.45, .75, L); a = (L + (a - L) * .55) * (1 - w) * np.array([.85, .72, .62]) + (L + (a - L) * .30) * w * 1.08; return Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1"))
def hair_picture(path, old, size):
    im = np.asarray(Image.open(f"{MH}/{path}").convert("RGBA").resize((size, size), 1)).astype("f4") / 255.; L = im[..., :3].mean(2); k = im[..., 3] > .3; L = L / max(np.quantile(L[k], .9), .05); c = np.array([.115, .088, .075]) if not old else np.array([.62, .60, .58])
    rgb = np.clip(L[..., None], .12, 1.6) * c; al = np.clip(im[..., 3] * 1.25, 0, 1); return Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255).astype("u1"), "RGBA")

def build(name, sex, age, race, muscle, weight, kind, outfit, height, hair_, face, brow, shoe, size=1024):
    v = V.copy(); sx = {"m": "male", "f": "female"}[sex]
    for r, w in race.items(): target(v, f"macrodetails/{r}-{sx}-{age}", w)
    target(v, f"macrodetails/universal-{sx}-{age}-{muscle}muscle-{weight}weight", 1.)
    if sex == "f": target(v, f"breast/female-{age}-{muscle}muscle-{weight}weight-averagecup-averagefirmness", 1.) if os.path.exists(f"{DATA}/targets/breast/female-{age}-{muscle}muscle-{weight}weight-averagecup-averagefirmness.target") else None
    b = v[:13380]; k = height * 10 / (b[:, 1].max() - b[:, 1].min()); v[:, 1] -= b[:, 1].min(); v *= k
    # joints
    J = {n: v[RIG["joints"][RIG["bones"][src]["head"]]].mean(0) for n, _, src in BONES}
    alltri = np.vstack([TRI["body"]]); n = normals(v, alltri); nt = normals(v, TRI["helper-tights"]); ns = normals(v, TRI["helper-skirt"])
    body, tights = group(v, n, "body"), group(v, nt, "helper-tights"); skirt = group(v, ns, "helper-skirt")
    waist, crotch = J["spine"][1], J["thigh.L"][1]; ankle = J["foot.L"][1]; knee = J["shin.L"][1]
    def armt(p, a="upperarm", b="forearm"):     # 0 at shoulder, 1 at elbow, 2 at wrist
        x = np.abs(p.pos[:, 0]); S, E, H = J["upperarm.L"], J["forearm.L"], J["hand.L"]; q = np.stack([x, p.pos[:, 1], p.pos[:, 2]], 1)
        d1 = E - S; d2 = H - E; t1 = ((q - S) @ d1) / (d1 @ d1); t2 = ((q - E) @ d2) / (d2 @ d2)
        return np.where(t1 < 1, t1, 1 + np.clip(t2, 0, 5))
    def arm_w(p): return sum(p.w[:, BI[f"{b}.{s}"]] for s in "LR" for b in ("upperarm", "forearm", "hand", "fingersA", "fingersB", "thumb"))
    def is_arm(p): return (arm_w(p) > .04) & (np.abs(p.pos[:, 0]) > J["upperarm.L"][0] * .8)
    def cyl_uv(p, s=2.2):
        a = np.arctan2(p.pos[:, 0], p.pos[:, 2] - J["spine"][2]); p.uv = np.stack([a * 1.6 / s * 1.0, p.pos[:, 1] / s], 1); return p
    collar = J["neck"][1] + (.10 if sex == "m" else -.05)
    def neck_f(p, drop=0.): return collar - drop + .55 * np.clip(np.abs(p.pos[:, 0]) - .3, 0, 2) - .55 * (p.pos[:, 2] - J["neck"][2]) - p.pos[:, 1]
    def torso(lo, sleeve, off, drop=0.):
        p = tights.copy(); p = p.cut(np.minimum(neck_f(p, drop), p.pos[:, 1] - lo)); p = p.cut(sleeve - np.where(is_arm(p), armt(p), -1))
        loose = off * (1 + .7 * smooth(waist + 2, lo, p.pos[:, 1]) + .8 * smooth(.2, sleeve, np.where(is_arm(p), armt(p), -1)))
        return p.push(loose)
    def legs(hi, lo, off, flare=.0):
        p = tights.copy(); p = p.cut(np.minimum(hi - p.pos[:, 1], p.pos[:, 1] - lo)); p = p.cut(.5 - arm_w(p))
        return p.push(off + flare * smooth(crotch, lo, p.pos[:, 1]))
    skin_hide = []; top, bottom, accent, dark = [], [], [], []
    def shoes(col):
        p = tights.copy().cut(ankle + .25 - tights.pos[:, 1]); p.push(.10); sole = p.pos[:, 1] < .22
        p.pos[:, 1] = np.maximum(p.pos[:, 1], 0.); p.tint(col); p.col[sole, :3] = (.85, .85, .82); return p
    def sandals():
        out = []
        for s in "LR":
            f = J[f"foot.{s}"]; t = J[f"toe.{s}"]; c = (f + t) / 2; c[1] = .02; out.append(box(c + [0, 0, .25], [.52, .09, 1.35], f"foot.{s}", (.22, .13, .08)))
        return join(out)
    lift = 0.
    suit = None; covered = set(); hide = lambda p: np.full(len(p.pos), -1.)
    if outfit.startswith(("male_", "female_")):
        q, covered = proxy(v, f"clothes/{outfit}/{outfit}"); suit = outfit
        ps = list(pieces(q)); cutline = waist - .02
        if all(p.pos[:, 1].max() > waist + 1.6 or p.pos[:, 1].min() > knee + 1 for p in ps):      # shirt and trousers in one mesh: part them at the belt
            low = q.pos[q.tri][:, :, 1].mean(1) < cutline; ps = [Part(q.pos, q.nrm, q.uv, q.w, q.tri[k], q.col).compact() for k in (low, ~low)]
        if suit == "male_worksuit01":              # dungarees over a shirt: the blue cloth is one piece, the grey the other
            a = np.asarray(Image.open(f"{MH}/clothes/{suit}/{suit}_diffuse.png").convert("RGB").resize((1024, 1024))).astype("f4"); a = np.asarray(a) ; uv = (q.uv[q.tri].mean(1) * 1023).astype(int).clip(0, 1023); c = a[uv[:, 1], uv[:, 0]]; blue = c[:, 2] > c[:, 0] * 1.18 + 6; _, inv = np.unique(np.round(q.pos, 4), axis=0, return_inverse=True); T = inv.ravel()[q.tri]
            for _ in range(4): z = np.zeros(T.max() + 1); m = np.zeros(T.max() + 1); np.add.at(z, T, blue[:, None].astype(float).repeat(3, 1)); np.add.at(m, T, 1.); blue = (z / np.maximum(m, 1))[T].mean(1) > .5
            top, bottom, ps = [Part(q.pos, q.nrm, q.uv, q.w, q.tri[~blue], q.col).compact()], [Part(q.pos, q.nrm, q.uv, q.w, q.tri[blue], q.col).compact()], []
        for p in ps: (top if p.pos[:, 1].max() > waist + 1.6 else bottom if p.pos[:, 1].min() < knee + 1 else accent).append(p)
    elif outfit == "shirt":
        t = torso(crotch - .75, .85, .14); top.append(t); bottom.append(legs(waist + .3, ankle - .1, .08, .22)); lift = .09; dark.append(sandals())
        # placket and collar
        c = torso(J["neck"][1] - .35, .1, .24); c = c.cut(.68 - np.abs(c.pos[:, 0])); accent.append(c)
        hide = lambda p: np.where(p.pos[:, 1] > crotch - 1, np.minimum(neck_f(p, .12), np.where(is_arm(p), .75 - armt(p), 1)), p.pos[:, 1] - ankle - .25)
    elif outfit == "veshti":
        top.append(torso(waist - .9, .85, .14)); s = skirt.copy().push(.12); s = s.cut(s.pos[:, 1] - ankle - .15)
        lo = s.pos[:, 1].min(); bottom.append(s.cut(s.pos[:, 1] - lo - .42)); accent.append(s.cut(lo + .42 - s.pos[:, 1])); lift = .09; dark.append(sandals())
        hide = lambda p: np.where(p.pos[:, 1] > waist, np.minimum(neck_f(p, .12), np.where(is_arm(p), .75 - armt(p), 1)), p.pos[:, 1] - ankle - 1.2)
    elif outfit == "sari":
        bl = torso(J["chest"][1] - .55, .62, .06, .35); accent.append(bl)
        s = skirt.copy().push(.10); a = np.arctan2(s.pos[:, 0], s.pos[:, 2]); s.push(.10 * np.sin(a * 22) * smooth(waist, ankle, s.pos[:, 1]) * smooth(-.4, .6, np.cos(a - .15)))
        s = s.cut(s.pos[:, 1] - ankle + .2); lo = s.pos[:, 1].min(); bottom.append(s.cut(s.pos[:, 1] - lo - .55)); top.append(s.cut(lo + .55 - s.pos[:, 1]))
        # pallu: diagonal band from right hip over the left shoulder, front and back
        def band(p, half):
            f = J["upperarm.L"]; fx = f[0] * .62; hx = -1.3; t = (p.pos[:, 1] - waist + .4) / (f[1] - waist + .4)
            cx = hx + (fx - hx) * np.clip(t, 0, 1.2); front = p.pos[:, 2] > J["chest"][2] - .1; cx = np.where(front, cx, fx - .15)
            return half * np.where(front, 1.25 - .45 * np.clip(t, 0, 1), .85) - np.abs(p.pos[:, 0] - cx)
        p = torso(waist - .6, .25, .17, -.35); p = p.cut(band(p, 1.0)); h = band(p, 1.0); bottom.append(p.cut(h - .16)); top.append(p.cut(.16 - h))
        lift = .05; dark.append(sandals())
        hide = lambda p: np.where(p.pos[:, 1] > J["chest"][1] - .4, np.minimum(neck_f(p, .5), np.where(is_arm(p), .52 - armt(p), 1)), np.where(p.pos[:, 1] < waist - .3, p.pos[:, 1] - ankle - .8, -1))
    elif outfit == "salwar":                      # long kurta, loose trousers, dupatta over one shoulder
        top.append(torso(waist - .3, .80, .10, .05)); s = skirt.copy().push(.11); s = s.cut(s.pos[:, 1] - knee + 1.1); lo = s.pos[:, 1].min(); top.append(s.cut(s.pos[:, 1] - lo - .35)); accent.append(s.cut(lo + .35 - s.pos[:, 1]))
        bottom.append(legs(waist, ankle + .1, .09, .22)); p = torso(waist - 1.2, .25, .24, -.35); sx_ = J["upperarm.L"][0] * .60; accent.append(p.cut(.52 - np.abs(p.pos[:, 0] - sx_ + .10 * smooth(waist + 2, waist - 1, p.pos[:, 1])))); lift = .05; dark.append(sandals())
        hide = lambda p: np.where(p.pos[:, 1] > waist, np.minimum(neck_f(p, .30), np.where(is_arm(p), .70 - armt(p), 1)), p.pos[:, 1] - ankle - .25)
    elif outfit == "kurta":
        t = torso(waist - .3, 1.45, .10, .1); top.append(t); s = skirt.copy().push(.10); s = s.cut(s.pos[:, 1] - knee + .3); lo = s.pos[:, 1].min(); top.append(s.cut(s.pos[:, 1] - lo - .3)); accent.append(s.cut(lo + .3 - s.pos[:, 1]))
        bottom.append(legs(waist, ankle + .1, .05, .06)); p = torso(waist + .4, .1, .20, -.12); q = p.cut(.36 - np.abs(np.abs(p.pos[:, 0]) - .85) if sex == "f" else np.minimum(.13 - np.abs(p.pos[:, 0]), np.minimum(p.pos[:, 2] - J["chest"][2], p.pos[:, 1] - J["chest"][1] + .6))); accent.append(q); lift = .05; dark.append(sandals())
        hide = lambda p: np.where(p.pos[:, 1] > waist, np.minimum(neck_f(p, .35), np.where(is_arm(p), 1.35 - armt(p), 1)), p.pos[:, 1] - ankle - .25)
    shoe_p = None
    hero = name.startswith("hero"); shoes = [shoe] if shoe and not hero else ["shoes01", "shoes02", "shoes03"] if hero else []; pairs = []
    for q_ in shoes:                               # the hero can change shoes: all pairs and the bare feet are in the model, the game shows one
        sp, g_ = proxy(v, f"clothes/{q_}/{q_}"); sp.tri = sp.tri[sp.pos[sp.tri][:, :, 1].mean(1) < ankle + .30]; pairs.append((q_, sp.compact()))
        if not hero: covered |= g_; dark.clear()
        lift = max(lift, -pairs[-1][1].pos[:, 1].min()) if hero else max(0., -pairs[-1][1].pos[:, 1].min())
    if hero and not dark: dark.append(sandals())
    # skin with covered triangles removed
    h = hide(body); h[np.array([k in covered for k in body.src])] = 1; keep = ~(h[body.tri] > 0).all(1); body.tri = body.tri[keep]; body = body.compact()
    eye = v[TRI["helper-l-eye"].ravel()].mean(0); old = kind == "old" or face.startswith("old"); H, _ = proxy(v, f"hair/{hair_}/{hair_}"); hb = H.pos[:, 1]
    k = smooth(J["neck"][1] + .5, J["neck"][1] - .6, hb); H.w[:] = 0; H.w[:, BI["head"]] = 1 - k; H.w[:, BI["chest"]] = k      # long hair rests on the back
    if outfit == "sari":                          # a string of jasmine where the hair is tied
        zb = H.pos[(np.abs(hb - eye[1]) < .5)][:, 2].min(); a = np.linspace(0, 2 * np.pi, 19)[:-1]; dark.append(join([ellipsoid([np.cos(t) * .40, eye[1] + .10 + np.sin(t) * .36, zb + .06 - .05 * np.cos(2 * t)], [.095, .095, .095], "head", (.95, .93, .84), 6) for t in a]))
    G = Glb(); scale = .1; pk = "old" if old and sex == "m" else kind
    body, skin_i, skin_n = photo_skin(v, J, body, pk, face, size); body.renorm()
    skin_t = G.texture(jpg(skin_i, 90), name=f"{name}_skin"); skin_nt = G.texture(jpg(skin_n, 92), name=f"{name}_skin_n"); eye_t = G.texture(jpg(eye_picture(), 92), name="eye")
    hair_t = G.texture(png(hair_picture(f"hair/{hair_}/{next(q for q in os.listdir(f'{MH}/hair/{hair_}') if q.endswith('.png'))}", old, 1024)), "image/png", name=f"{hair_}{'_old' if old else ''}"); br, _ = proxy(v, f"eyebrows/{brow}/{brow}"); br.push(.012); br_t = G.texture(png(hair_picture(f"eyebrows/{brow}/{brow}.png", old, 256)), "image/png", name="brow"); la, _ = proxy(v, "eyelashes/eyelashes01/eyelashes01"); la_t = G.texture(png(hair_picture("eyelashes/eyelashes01/eyelashes01.png", False, 256)), "image/png", name="lash")
    hf = f"hair/{hair_}/{hair_}_normal.png"; hair_n = G.texture(jpg(nmap(hf, 512), 90), name=f"{hair_}_n") if os.path.exists(f"{MH}/{hf}") else None
    for q in (br, la): q.w[:] = 0; q.w[:, BI["head"]] = 1
    top_i = bot_i = weave()            # plain cloth: checks, stripes and prints are laid over it in the game
    acc_t = G.texture(jpg(weave()), name=f"{name}_accent") if accent and not suit else None
    parts = [("skin", body, G.material("skin", tex=skin_t, rough=.52, normal=skin_nt)), ("eyes", eyes(v), G.material("eyes", tex=eye_t, rough=.08)), ("hair", H, G.material("hair", tex=hair_t, rough=.60, double=True, cut=.35, normal=hair_n)), ("hair", br, G.material("brow", tex=br_t, rough=.8, double=True, cut=.45)), ("hair", la, G.material("lash", tex=la_t, rough=.8, double=True, cut=.4))]
    for q_, sp in pairs: sf = next(q for q in os.listdir(f"{MH}/clothes/{q_}") if q.endswith("diffuse.png")); parts.append((q_ if hero else "shoes", sp, G.material(q_ if hero else "shoes", tex=G.texture(jpg(picture(f"clothes/{q_}/{sf}", 512)), name=q_), rough=.45, double=True)))
    if hero:
        low = parts[0][1].pos[parts[0][1].tri][:, :, 1].mean(1) < ankle + .25; q = parts[0][1]; ft, up = [Part(q.pos, q.nrm, q.uv, q.w, q.tri[k], q.col).compact() for k in (low, ~low)]
        parts[0] = ("skin", up, parts[0][2]); parts.append(("feet", ft, G.material("feet", tex=skin_t, rough=.52, normal=skin_nt)))
    if suit:
        L = fabric(f"clothes/{suit}/{suit}_diffuse.png", size, suit in PRINTED); nf = f"clothes/{suit}/{suit}_normal.png"; nt_ = G.texture(jpg(nmap(nf, size), 92), name=f"{suit}_n") if os.path.exists(f"{MH}/{nf}") else None; ao = f"{MH}/clothes/{suit}/{suit}_ao.png"; ao = np.asarray(Image.open(ao).convert("L").resize((2048, 2048))).astype("f4") / 255. if os.path.exists(ao) else 1.
        for p in top: p.push(.035)
        for nm, l in (("top", top), ("bottom", bottom), ("accent", accent)):
            if not l: continue
            q = join(l); q.renorm(); m = np.zeros((2048, 2048), bool); uv = (q.uv[q.tri].mean(1) * 2047).astype(int).clip(0, 2047); med = np.median(L[uv[:, 1], uv[:, 0]]) / 255.; d = np.clip(.80 + (L / 255. - med) / max(med, .10) * (.62 if nm != "bottom" else .75), .22, 1.) * (.45 + .55 * ao)
            own = suit in OWN
            pic = grey(d, size) if not own else Image.fromarray(np.clip(np.asarray(picture(f"clothes/{suit}/{suit}_diffuse.png", 2048)).astype("f4") * (.55 + .45 * (ao[..., None] if not np.isscalar(ao) else ao)) * OWN[suit], 0, 255).astype("u1")).resize((size, size), 3)
            parts.append((nm, q, G.material(nm, tex=G.texture(jpg(pic, 90), name=f"{name}_{nm}"), rough=.86, double=True, normal=nt_)))
        top, bottom, accent = [], [], []
    for nm, l, t in (("top", top, top_i), ("bottom", bottom, bot_i), ("accent", accent, acc_t), ("sandals" if hero else "dark", dark, None)):
        if l:
            q = join(l)
            if nm not in ("dark", "sandals") and not (nm == "accent" and outfit == "hero"): cyl_uv(q)
            q.renorm(); kw = {"tex": t}
            if nm == "top" and outfit == "sari": kw = {"tex": acc_t}       # the narrow border stays as cut
            elif nm in ("top", "bottom"):
                hold = J["neck"][1] - .9 if nm == "top" else waist - .1 if outfit == "sari" else q.pos[:, 1].max() - .5
                def pin(c):       # what holds the cloth up: collar, waistband, and seams between two pieces
                    k = float(smooth(hold, hold + .4, c[2]))
                    if nm == "top" and outfit in ("kurta", "salwar"): k = max(k, float(1 - smooth(.2, .5, abs(c[2] - waist))))
                    return .07 + .93 * k
                def loose(c):
                    if nm == "top": return .3 + .7 * float(1 - smooth(waist + .6, waist + 1.4, c[2])) if outfit == "hero" else 1.
                    if outfit in ("sari", "veshti"): return float(smooth(ankle + 1., ankle + 2.6, c[2]) * (1 - smooth(waist - 1.2, waist - .4, c[2])))
                    if outfit in ("kurta", "salwar"): return float(1 - smooth(knee - 1.2, knee - .5, c[2]))
                    return float(1 - smooth(crotch - 1.4, crotch - .6, c[2]))
                q, pic, nrm = cloth(f"{name}_{nm}", q, group(v, n, "body"), t, {"veshti": .05, "sari": .04}.get(outfit, .07), pin, loose)
                kw = {"tex": G.texture(jpg(pic), name=f"{name}_{nm}"), "normal": G.texture(jpg(nrm, 93), name=f"{name}_{nm}_folds")}
            parts.append((nm, q, G.material(nm, rough=.85, double=True, **kw)))
    shade([p for _, p, _ in parts]); parts[1][1].col[:, :3] = np.maximum(parts[1][1].col[:, :3], .8)
    prims = []
    for nm, p, m in parts:
        o = np.argsort(-p.w, 1)[:, :4]; w = np.take_along_axis(p.w, o, 1); w /= w.sum(1, keepdims=True); pos = p.pos.copy(); pos[:, 1] += lift
        prims.append(G.primitive(pos * scale, p.nrm, p.uv, np.clip(p.col, 0, 1), p.tri, m, o, w))
    for i, (bn, par, _) in enumerate(BONES):
        q = J[bn] - (J[par] if par else np.array([0, -lift, 0])); nd = {"name": bn.replace(".", "_"), "translation": (q * scale).tolist()}
        ch = [k for k, x in enumerate(BONES) if x[1] == bn]
        if ch: nd["children"] = ch
        G.nodes.append(nd)
    ibm = np.tile(np.eye(4), (len(BONES), 1, 1))
    for i, b in enumerate(NAMES): ibm[i, 3, :3] = -(J[b] + [0, lift, 0]) * scale
    G.skins.append({"joints": list(range(len(BONES))), "skeleton": 0, "inverseBindMatrices": G.accessor(ibm.reshape(-1, 16).astype("f4"), "MAT4")})
    G.meshes.append({"name": name, "primitives": prims}); G.nodes.append({"name": "Body", "mesh": 0, "skin": 0}); G.nodes.append({"name": name, "children": [0, len(BONES)]})
    G.save(f"{OUT}/{name}.glb", [len(BONES) + 1]); print(name, sum(len(p.tri) for _, p, _ in parts), "tris", os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB")

SA = {"caucasian": .55, "african": .25, "asian": .20}; SB = {"caucasian": .75, "african": .15, "asian": .10}; SC = {"caucasian": .40, "african": .42, "asian": .18}
OWN = {"male_casualsuit03": 1.15, "male_casualsuit05": 1.25, "male_elegantsuit01": 1.5}      # these keep their own colours
PRINTED = {"male_casualsuit02", "male_casualsuit04", "male_casualsuit06", "female_casualsuit01"}
YM, YF = "young_lightskinned_male_diffuse", "young_lightskinned_female_diffuse"
# name: sex, age, face shape, muscle, weight, kind, clothes, height, hair, skin picture, brows, shoes, picture size
SPEC = {"hero": ("m", "young", SB, "max", "average", "m", "male_casualsuit04", 1.79, "short04", YM + "2", "eyebrow001", "shoes02", 2048),
        "hero_formal": ("m", "young", SB, "max", "average", "m", "male_casualsuit01", 1.79, "short04", YM + "2", "eyebrow001", "x", 1024),
        "hero_stripe": ("m", "young", SB, "max", "average", "m", "male_casualsuit03", 1.79, "short04", YM + "2", "eyebrow001", "x", 1024),
        "hero_jacket": ("m", "young", SB, "max", "average", "m", "male_casualsuit05", 1.79, "short04", YM + "2", "eyebrow001", "x", 1024),
        "hero_suit": ("m", "young", SB, "max", "average", "m", "male_elegantsuit01", 1.79, "short04", YM + "2", "eyebrow001", "x", 1024),
        "hero_veshti": ("m", "young", SB, "max", "average", "m", "veshti", 1.79, "short04", YM + "2", "eyebrow001", "x", 1024),
        "man_shirt": ("m", "young", SA, "average", "max", "m2", "shirt", 1.69, "short01", YM, "eyebrow001", ""),
        "man_formal": ("m", "young", SC, "average", "average", "m2", "male_casualsuit01", 1.72, "short02", YM + "3", "eyebrow002", "shoes03"),
        "man_tee": ("m", "young", SB, "average", "average", "m", "male_casualsuit06", 1.74, "short03", YM + "2", "eyebrow003", "shoes02"),
        "man_veshti": ("m", "old", SA, "average", "average", "old", "veshti", 1.66, "short04", "old_lightskinned_male_diffuse", "eyebrow001", ""),
        "woman_sari": ("f", "young", SA, "average", "max", "f", "sari", 1.60, "ponytail01", "middleage_lightskinned_female_diffuse", "eyebrow005", ""),
        "woman_kurta": ("f", "young", SB, "average", "average", "f", "kurta", 1.62, "braid01", YF, "eyebrow006", ""),
        "woman_tee": ("f", "young", SC, "average", "average", "f", "female_casualsuit01", 1.64, "long01", YF + "3", "eyebrow007", "shoes04"),
        "woman_elder": ("f", "old", SA, "average", "average", "f", "sari", 1.55, "ponytail01", "old_lightskinned_female_diffuse", "eyebrow005", ""),
        "man_kurta": ("m", "young", SB, "average", "average", "m", "kurta", 1.73, "short01", YM + "2", "eyebrow001", ""),
        "man_lungi": ("m", "young", SC, "average", "average", "m", "veshti", 1.70, "short02", YM + "3", "eyebrow002", ""),
        "man_work": ("m", "young", SA, "average", "average", "m", "male_worksuit01", 1.71, "short04", YM, "eyebrow003", "shoes03"),
        "woman_salwar": ("f", "young", SC, "average", "average", "f", "salwar", 1.61, "braid01", YF + "2", "eyebrow007", "")}
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(2) as ex:
        for f in [ex.submit(build, n, *s) for n, s in SPEC.items() if len(sys.argv) < 5 or n in sys.argv[4:]]: f.result()
