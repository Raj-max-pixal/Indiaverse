"""Models vehicles in Blender (python module `bpy`) and writes compact GLBs. Front = +Z in Godot.
usage: python build_vehicles.py <out dir>"""
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Matrix
from glb import Glb
OUT = sys.argv[1]
MATS = {"paint": (.35, .1), "matte": (.85, 0), "metal": (.3, .8), "glass": (.06, .3), "lamp": (.2, 0), "tail": (.3, 0), "signs": (.6, 0), "trim": (.7, 0), "cloth": (.95, 0)}
from mathutils.bvhtree import BVHTree
def ambient(P, N, tri, ground=0., rays=40, reach=1.1):
    """Ambient occlusion per vertex: how much sky each point sees past the vehicle itself and the road."""
    vs = [Vector(p) for p in P]; bvh = BVHTree.FromPolygons(vs, [tuple(t) for t in tri]); rng = np.random.default_rng(4); d = rng.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; out = np.ones(len(P)); seen = {}
    for i, (p, n) in enumerate(zip(P, N)):
        k = (*np.round(p, 2), *np.round(n, 1))
        if k in seen: out[i] = seen[k]; continue
        q = d + n * 1.02; q /= np.linalg.norm(q, axis=1)[:, None]; o = Vector(p + n * .006); hit = 0.
        for r_ in q:
            h = bvh.ray_cast(o, Vector(r_), reach)
            if h[0] is not None: hit += 1 - .55 * h[3] / reach
            elif ground is not None and r_[1] < -.02 and (o.y - ground) / -r_[1] < reach: hit += .55
        seen[k] = out[i] = 1 - hit / rays
    return out

class Veh:
    def __init__(s, name, ground=0., ao=True, dust=1.): s.name = name; s.ground = ground; s.ao = ao; s.dust = dust; s.parts = {}; s.nodes = {"body": Vector()}
    def add(s, me, mat, col, node="body", uv=None):
        me.calc_loop_triangles(); n = len(me.loop_triangles); li = np.zeros(n * 3, int); me.loop_triangles.foreach_get("loops", li)
        lv = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", lv); co = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", co)
        nr = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get("vector", nr); p = co.reshape(-1, 3)[lv[li]] - np.array(s.nodes[node]); q = nr.reshape(-1, 3)[li]
        sw = lambda a: np.stack([-a[:, 0] * -1, a[:, 2], -a[:, 1]], 1)     # blender (x,y,z) -> gltf (x,z,-y)
        u = uv if uv is not None else np.zeros((n * 3, 2)); c = np.tile(np.array([*col, 1.]), (n * 3, 1)); s.parts.setdefault(node, {}).setdefault(mat, []).append((sw(p), sw(q), u, c)); bpy.data.meshes.remove(me)
    def mesh(s, bm, mat, col, node="body", bevel=0., seg=2, sub=0, angle=40, mirror=False, cut=None):
        me = bpy.data.meshes.new("m"); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("o", me); bpy.context.scene.collection.objects.link(o)
        if sub: m = o.modifiers.new("s", "SUBSURF"); m.levels = sub
        if cut:
            for c in cut: m = o.modifiers.new("c", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"; m.solver = "EXACT"
        if bevel: m = o.modifiers.new("b", "BEVEL"); m.width = bevel; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(35)
        for f in me.polygons: f.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(angle)); dg = bpy.context.evaluated_depsgraph_get(); r = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
        if mirror:
            b = bmesh.new(); b.from_mesh(r); bmesh.ops.scale(b, vec=(-1, 1, 1), verts=b.verts); bmesh.ops.reverse_faces(b, faces=b.faces); k = bpy.data.meshes.new("k"); b.to_mesh(k); b.free(); s.add(k, mat, col, node)
        s.add(r, mat, col, node)
    def box(s, c, d, mat, col, bevel=.03, rot=(0, 0, 0), **k):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=d, verts=bm.verts)
        bm.transform(Matrix.Translation(c) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")); s.mesh(bm, mat, col, bevel=min(bevel, min(d) * .45), **k)
    def cyl(s, c, r, h, axis, mat, col, n=20, r2=None, bevel=.0, **k):
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h)
        R = {"X": Matrix.Rotation(math.pi / 2, 4, "Y"), "Y": Matrix.Rotation(math.pi / 2, 4, "X"), "Z": Matrix()}[axis]; bm.transform(Matrix.Translation(c) @ R); s.mesh(bm, mat, col, bevel=bevel, **k)
    def rod(s, a, b, r, mat, col, n=8, **k):
        a, b = Vector(a), Vector(b); bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r, depth=(b - a).length)
        bm.transform(Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()); s.mesh(bm, mat, col, **k)
    def prism(s, prof, w, mat, col, wtop=None, x=0, bevel=.03, **k):
        """profile in (y,z) extruded along x, optionally narrower at the top"""
        bm = bmesh.new(); zs = [p[1] for p in prof]; lo, hi = min(zs), max(zs); L, Q = [], []
        for y, z in prof:
            h = w / 2 if wtop is None else w / 2 + (wtop - w) / 2 * (z - lo) / (hi - lo); L.append(bm.verts.new((x - h, y, z))); Q.append(bm.verts.new((x + h, y, z)))
        bm.faces.new(L); bm.faces.new(Q[::-1])
        for i in range(len(prof)): j = (i + 1) % len(prof); bm.faces.new((L[i], Q[i], Q[j], L[j]))
        s.mesh(bm, mat, col, bevel=bevel, **k)
    def quad(s, pts, mat, col, uv=None, node="body"):
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new(p) for p in pts]); me = bpy.data.meshes.new("q"); bm.to_mesh(me); bm.free(); U = None
        if uv: x0, y0, x1, y1 = [t / 2048 for t in uv]; q = np.array([[x0, y1], [x1, y1], [x1, y0], [x0, y0]]); U = q[[0, 1, 2, 0, 2, 3]]
        if uv:   # fixed fan so the uv order is known
            P = np.array(pts, float); n = np.cross(P[1] - P[0], P[2] - P[0]); n /= np.linalg.norm(n); P = P[[0, 1, 2, 0, 2, 3]]; sw = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
            s.parts.setdefault(node, {}).setdefault(mat, []).append((sw(P), sw(np.tile(n, (6, 1))), U, np.tile(np.array([*col, 1.]), (6, 1)))); bpy.data.meshes.remove(me)
        else: s.add(me, mat, col, node)
    def wheel(s, name, c, r, w, hub=(.55, .56, .58), spokes=0, side=0, n=28):
        s.nodes[name] = Vector(c); R = r * .66 if not spokes else r * .72; T = (.05, .05, .055)
        prof = [(R, -.40), (R * 1.04, -.5), (r * .90, -.52), (r * .975, -.44), (r, -.30), (r, .30), (r * .975, .44), (r * .90, .52), (R * 1.04, .5), (R, .40)]
        bm = bmesh.new(); rings = [[bm.verts.new((c[0] + x * w, c[1] + math.cos(a) * q, c[2] + math.sin(a) * q)) for q, x in prof] for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
        for i in range(n):
            for j in range(len(prof) - 1): bm.faces.new((rings[i][j], rings[i][j + 1], rings[(i + 1) % n][j + 1], rings[(i + 1) % n][j]))
        s.mesh(bm, "matte", T, node=name, angle=30)
        for x in (-.16, .16): s.cyl((c[0] + x * w, c[1], c[2]), r * 1.002, w * .05, "X", "matte", (.018, .018, .02), n, node=name)       # tread grooves
        bm = bmesh.new(); rim = [(R, -.42), (R * .93, -.44), (R * .88, -.30), (R * .86, .30), (R * .93, .44), (R, .42)]; rings = [[bm.verts.new((c[0] + x * w, c[1] + math.cos(a) * q, c[2] + math.sin(a) * q)) for q, x in rim] for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
        for i in range(n):
            for j in range(len(rim) - 1): bm.faces.new((rings[i][j], rings[i][j + 1], rings[(i + 1) % n][j + 1], rings[(i + 1) % n][j]))
        me = bpy.data.meshes.new("r"); bm.to_mesh(me); bm.free(); bm = bmesh.new(); bm.from_mesh(me); s.mesh(bm, "metal", hub, node=name, angle=40); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.reverse_faces(bm, faces=bm.faces); m2 = bpy.data.meshes.new("r2"); bm.to_mesh(m2); bm.free(); s.add(m2, "metal", hub, name)
        if spokes:
            s.cyl(c, r * .42, w * .10, "X", "metal", (.32, .32, .34), 24, node=name); s.cyl(c, r * .15, w * .80, "X", "metal", hub, 14, bevel=.006, node=name)
            for i in range(spokes):
                a = i * 2 * math.pi / spokes; q = Vector((0, math.cos(a), math.sin(a))); o = Vector(c)
                for e in ((-.33, .33) if not side else (.33 * side,)):
                    if spokes > 12: s.rod(o + q * r * .13 + Vector((e * w, 0, 0)), o + Vector((0, math.cos(a + .25), math.sin(a + .25))) * R * .9, r * .008, "metal", hub, 4, node=name)
                    else: s.box(o + q * R * .52 + Vector((e * w, 0, 0)), (w * .13, R * .16, R * .92), "metal", hub, .006, (a - math.pi / 2, 0, 0), node=name)
        else:
            s.cyl(c, R * .90, w * .66, "X", "metal", hub, 26, bevel=.012, node=name); s.cyl(c, r * .24, w * .98, "X", "metal", tuple(h * .8 for h in hub), 16, bevel=.01, node=name)
            for i in range(8): a = i * math.pi / 4; s.cyl((c[0], c[1] + math.cos(a) * R * .66, c[2] + math.sin(a) * R * .66), r * .055, w * .69, "X", "matte", (.03, .03, .03), 8, node=name)
    def save(s):
        G = Glb(); ids = {k: G.material(k, rough=v[0], metal=v[1], double=k in ("glass", "signs")) for k, v in MATS.items()}; root = []; tris = 0
        A = []
        for node, ms in s.parts.items():
            off = np.array([s.nodes[node].x, s.nodes[node].z, -s.nodes[node].y])
            for m, l in ms.items(): A.append((node, m, [np.vstack([x[i] for x in l]) for i in range(4)], off))
        P = np.vstack([a[2][0] + a[3] for a in A]); N = np.vstack([a[2][1] for a in A]); solid = np.concatenate([np.full(len(a[2][0]) // 3, a[1] != "glass") for a in A]); T = np.arange(len(P)).reshape(-1, 3)[solid]
        ao = ambient(P, N, T, s.ground) if s.ao else np.ones(len(P)); k = 0; prims = {}
        for node, m, a, off in A:
            n = len(a[0]); w = ao[k:k + n]; k += n
            if m not in ("glass", "signs", "lamp", "tail"):
                y = a[0][:, 1] + off[1]; dirt = np.clip(1 - y / .55, 0, 1) * s.dust; c = a[3][:, :3] * (.22 + .78 * w[:, None] ** 1.2); a[3][:, :3] = c * (1 - .45 * dirt[:, None]) + np.array([.33, .26, .19]) * .45 * dirt[:, None] * (.4 + .6 * w[:, None])
            key = np.round(np.hstack(a), 3); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); tris += len(inv) // 3
            prims.setdefault(node, []).append(G.primitive(a[0][ix], a[1][ix], a[2][ix], a[3][ix], inv, ids[m]))
        for node, pr in prims.items():
            G.meshes.append({"name": f"{s.name}_{node}", "primitives": pr}); p = s.nodes[node]; G.nodes.append({"name": node, "mesh": len(G.meshes) - 1, "translation": [p.x, p.z, -p.y]}); root.append(len(G.nodes) - 1)
        G.nodes.append({"name": s.name, "children": root}); G.save(f"{OUT}/{s.name}.glb", [len(G.nodes) - 1]); print(s.name, tris, "tris", os.path.getsize(f"{OUT}/{s.name}.glb") // 1024, "KB")

def cutter(c, r, w):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=r, radius2=r, depth=w); bm.transform(Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "Y")); me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("cut", me); bpy.context.scene.collection.objects.link(o); o.hide_render = True; return o
BLK = (.05, .05, .055); GL = (.10, .13, .15); CH = (.75, .76, .78)

def auto():
    v = Veh("auto"); Ye = (.98, .66, .02); G2 = (.02, .32, .12)
    cw = [cutter((x, .80, .26), .30, .24) for x in (-.56, .56)]
    v.prism([(-.78, .30), (1.28, .30), (1.36, .55), (1.33, 1.0), (.30, 1.0), (.22, .52), (-.62, .46), (-.78, .55)], 1.30, "paint", Ye, bevel=.05, seg=3, cut=cw)          # tub
    v.prism([(-1.22, .42), (-.72, .28), (-.62, .98), (-.84, 1.05), (-1.10, .86)], .92, "paint", Ye, bevel=.09, seg=4)                                       # nose
    v.prism([(-.86, .52), (-.62, .30), (-.58, 1.0), (-.74, 1.03)], 1.26, "paint", Ye, bevel=.05, seg=3)                                                       # leg shield
    v.prism([(-.72, 1.60), (-.60, 1.71), (.3, 1.78), (1.18, 1.72), (1.36, 1.52), (1.36, .98), (1.27, .98), (1.27, 1.47), (1.12, 1.63), (.3, 1.69), (-.58, 1.62), (-.68, 1.55)], 1.30, "matte", BLK, bevel=.03)  # hood
    for x in (-.625, .625):
        v.prism([(.92, .98), (1.34, .98), (1.34, 1.5), (1.15, 1.68), (.72, 1.70), (.92, 1.45)], .05, "matte", BLK, x=x, bevel=.012)
        v.rod((x, -.70, 1.0), (x * .97, -.64, 1.60), .025, "matte", BLK); v.rod((x, .30, .98), (x, .34, 1.66), .02, "metal", CH); v.box((x * 1.005, .80, .93), (.02, 1.0, .07), "paint", G2, .004)
        v.rod((x, -.70, 1.12), (x * 1.22, -.86, 1.20), .012, "metal", CH); v.box((x * 1.25, -.87, 1.22), (.13, .03, .10), "matte", BLK, .02)
    v.quad([(-.60, -.715, 1.02), (.60, -.715, 1.02), (.58, -.655, 1.57), (-.58, -.655, 1.57)], "glass", GL); v.box((0, -.72, 1.02), (1.26, .05, .05), "matte", BLK, .015); v.box((0, -.67, 1.60), (1.26, .07, .09), "paint", Ye, .02)
    v.rod((.05, -.75, 1.03), (.30, -.71, 1.32), .008, "matte", BLK)
    v.cyl((0, -1.15, .82), .115, .10, "Y", "metal", CH, 20, bevel=.02); v.cyl((0, -1.205, .82), .095, .02, "Y", "lamp", (1, .96, .85), 20)
    for x in (-.50, .50): v.cyl((x, -.87, .76), .045, .05, "Y", "lamp", (1, .5, .08), 12); v.box((x * 1.12, 1.355, .80), (.10, .03, .16), "tail", (.8, .03, .02), .01)
    v.box((0, .62, .62), (1.18, .52, .20), "matte", (.42, .05, .07), .06, seg=3); v.box((0, .98, .95), (1.18, .14, .58), "matte", (.42, .05, .07), .06, (-.18, 0, 0), seg=3); v.box((0, -.02, .66), (.58, .36, .14), "matte", (.10, .10, .11), .05, seg=3); v.box((0, .0, .52), (.50, .30, .20), "matte", BLK)
    v.rod((-.32, -.44, 1.02), (.32, -.44, 1.02), .018, "matte", BLK); v.rod((0, -.50, .5), (0, -.44, 1.02), .03, "metal", (.3, .3, .32)); v.box((.0, -.55, .96), (.34, .14, .12), "matte", BLK, .03)
    v.prism([(-1.26, .44), (-1.02, .58), (-.76, .44), (-.80, .42), (-1.02, .52), (-1.22, .41)], .20, "paint", Ye, bevel=.01); v.box((0, 1.37, .60), (.52, .02, .13), "matte", (.95, .75, .05), .005)
    v.quad([(-.25, -1.225, .45), (.25, -1.225, .45), (.25, -1.18, .56), (-.25, -1.18, .56)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048)); v.quad([(.25, 1.383, .54), (-.25, 1.383, .54), (-.25, 1.383, .66), (.25, 1.383, .66)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048))
    v.wheel("wheel_f", (0, -1.0, .23), .23, .11); v.wheel("wheel_rl", (-.56, .80, .23), .23, .12); v.wheel("wheel_rr", (.56, .80, .23), .23, .12); v.save()

def loft(st):
    """stations: (y, [(x,z)...]) half sections, mirrored"""
    bm = bmesh.new(); rings = []
    for y, sec in st: rings.append([bm.verts.new((x, y, z)) for x, z in sec] + [bm.verts.new((-x, y, z)) for x, z in sec[::-1]])
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n): j = (i + 1) % n; bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); return bm

def cr(P, t):
    """Catmull-Rom through rows of P at parameter t."""
    P = np.asarray(P, float); n = len(P); i = min(int(t), n - 2); f = t - i; g = lambda k: P[min(max(k, 0), n - 1)]; a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
    m0 = (c - a) * .5; m1 = (d - b) * .5; lim = lambda m: np.clip(m, -1.4 * np.abs(c - b) - .004, 1.4 * np.abs(c - b) + .004); m0, m1 = lim(m0), lim(m1); f2, f3 = f * f, f * f * f
    return (2 * f3 - 3 * f2 + 1) * b + (f3 - 2 * f2 + f) * m0 + (-2 * f3 + 3 * f2) * c + (f3 - f2) * m1

class Shell:
    """One smooth car skin. Every station is (y, eight (x, z) points from the sill over the shoulder and roof to the centre line)."""
    def __init__(s, st): s.Y = [[q[0]] for q in st]; s.S = [np.array(q[1], float).ravel() for q in st]
    def at(s, u, v): y = cr(s.Y, u)[0]; x, z = cr(cr(s.S, u).reshape(-1, 2), v); return Vector((max(x, 0.), y, z))
    def nrm(s, u, v): e = .02; a = s.at(u + e, v) - s.at(u - e, v); b = s.at(u, v + e) - s.at(u, v - e); n = b.cross(a); n.normalize(); return n if n.x + n.z > 0 else -n
    def build(s, V, glass, paint, cut, seal=(.02, .02, .022), inner=(.13, .125, .12), nu=5, nv=3, skip=None):
        n = len(s.S); us = sorted(set(np.round([i + k / nu for i in range(n - 1) for k in range(nu)] + [n - 1] + [x for g in glass for e in g[:2] for x in (e - .05, e, e + .05)], 4))); vs = sorted(set(np.round([i + k / nv for i in range(7) for k in range(nv)] + [7] + [x for g in glass for e in g[2:4] for x in (e - .05, e, e + .05) if x < 7], 4)))
        us = [u for u in us if 0 <= u <= n - 1]; vs = [v for v in vs if 0 <= v <= 7]; kinds = {"paint": bmesh.new(), "glass": bmesh.new(), "trim": bmesh.new(), "in": bmesh.new()}; pts = [[s.at(u, v) for v in vs] for u in us]; nr = [[s.nrm(u, v) for v in vs] for u in us]
        for i in range(len(us) - 1):
            for j in range(len(vs) - 1):
                u = (us[i] + us[i + 1]) / 2; v = (vs[j] + vs[j + 1]) / 2; k = "paint"
                for g in glass:
                    if g[0] < u < g[1] and g[2] < v < g[3]: k = "glass"
                    elif g[0] - .051 < u < g[1] + .051 and g[2] - .051 < v < g[3] + .051 and k == "paint": k = "trim"
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                for sx in (1, -1):
                    f = [pts[a][b].copy() - (nr[a][b] * .008 if k == "glass" else Vector()) for a, b in q]
                    for p in f: p.x *= sx
                    if (f[0] - f[2]).length < 1e-5: continue
                    f = f if sx > 0 else f[::-1]; uniq = [p for a, p in enumerate(f) if (p - f[a - 1]).length > 1e-5]
                    if len(uniq) > 2: bm = kinds[k]; bm.faces.new([bm.verts.new(p) for p in uniq])
                    if k != "glass" and v > .8:
                        h = [pts[a][b] - nr[a][b] * .028 for a, b in q]; h = [Vector((max(p.x, 0) * sx, p.y, p.z)) for p in h]; h = h[::-1] if sx > 0 else h; uniq = [p for a, p in enumerate(h) if (p - h[a - 1]).length > 1e-5]
                        if len(uniq) > 2: bm = kinds["in"]; bm.faces.new([bm.verts.new(p) for p in uniq])
        for i, fl in ((0, False), (-1, True)):      # close the nose and the tail
            for j in range(len(vs) - 1):
                a, b = pts[i][j], pts[i][j + 1]; f = [a, b, Vector((-b.x, b.y, b.z)), Vector((-a.x, a.y, a.z))]; f = f if fl else f[::-1]; uniq = [p for n_, p in enumerate(f) if (p - f[n_ - 1]).length > 1e-5]
                if len(uniq) > 2: kinds["paint"].faces.new([kinds["paint"].verts.new(p) for p in uniq])
        for k, bm in kinds.items():
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0006); c = {"paint": paint, "glass": GL, "trim": seal, "in": inner}[k]
            me = bpy.data.meshes.new(k); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(k, me); bpy.context.scene.collection.objects.link(o)
            if k in ("paint", "in"):
                for x in cut: m = o.modifiers.new("c", "BOOLEAN"); m.object = x; m.operation = "DIFFERENCE"; m.solver = "EXACT"; m.use_self = False
            dg = bpy.context.evaluated_depsgraph_get(); e = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
            if k in ("paint", "in"):      # the skin is open, so drop what the cutters left inside the arches
                b = bmesh.new(); b.from_mesh(e); C = [(x.location if x.location.length else sum((q.co for q in x.data.vertices), Vector()) / len(x.data.vertices)) for x in cut]; R = max((q.co - C[0]).yz.length for q in cut[0].data.vertices) + .002
                bmesh.ops.delete(b, geom=[f for f in b.faces if any(all((q.co - c).yz.length < R for q in f.verts) for c in C)], context="FACES"); b.to_mesh(e); b.free()
            for f in e.polygons: f.use_smooth = True
            e.set_sharp_from_angle(angle=math.radians(38)); V.add(e, {"in": "cloth"}.get(k, k), c)
    def strip(s, V, a, b, w=.007, mat="trim", col=(.015, .015, .017), n=14, lift=.002, mirror=True):
        """A panel gap or trim line on the skin from (u, v) a to b."""
        for sx in ((1, -1) if mirror else (1,)):
            bm = bmesh.new(); L = []
            for i in range(n + 1):
                t = i / n; u, v = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t; p = s.at(u, v); q = s.nrm(u, v); e = .02; d = s.at(a[0] + (b[0] - a[0]) * (t + e), a[1] + (b[1] - a[1]) * (t + e)) - p; k = d.cross(q); k.normalize(); p = p + q * lift
                L.append([bm.verts.new(((p + k * w * m).x * sx, (p + k * w * m).y, (p + k * w * m).z)) for m in (-.5, .5)])
            for i in range(n): f = (L[i][0], L[i][1], L[i + 1][1], L[i + 1][0]); bm.faces.new(f if sx < 0 else f[::-1])
            me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free(); me.update(); V.add(me, mat, col)

def arches(V, ax, xs, r, w=.16, wide=.03):
    for y in ax:
        for x in (-xs, xs):       # dark tub behind each wheel
            bm = bmesh.new(); n = 22; R = []
            for i in range(n + 1):
                a = -.25 + (math.pi + .5) * i / n; R.append([bm.verts.new((x * k, y + math.cos(a) * r, r * .86 + math.sin(a) * r)) for k in (.62, 1.0)])
            for i in range(n): f = (R[i][0], R[i][1], R[i + 1][1], R[i + 1][0]); bm.faces.new(f if x > 0 else f[::-1])
            me = bpy.data.meshes.new("a"); bm.to_mesh(me); bm.free(); b = bmesh.new(); b.from_mesh(me); bmesh.ops.reverse_faces(b, faces=b.faces); m2 = bpy.data.meshes.new("a2"); b.to_mesh(m2); b.free(); V.add(me, "trim", (.02, .02, .02)); V.add(m2, "trim", (.02, .02, .02))

def fender(V, c, r, w, a0, a1, mat, col, n=12):
    bm = bmesh.new(); L = []; P = [(-.5, -.06), (-.42, .01), (-.2, .035), (.2, .035), (.42, .01), (.5, -.06)]
    for i in range(n + 1): a = a0 + (a1 - a0) * i / n; L.append([bm.verts.new((c[0] + x * w, c[1] + math.cos(a) * (r + h * 1.3), c[2] + math.sin(a) * (r + h * 1.3))) for x, h in P])
    for i in range(n):
        for j in range(5): bm.faces.new((L[i][j], L[i][j + 1], L[i + 1][j + 1], L[i + 1][j]))
    me = bpy.data.meshes.new("f"); bm.to_mesh(me); bm.free(); b = bmesh.new(); b.from_mesh(me); bmesh.ops.reverse_faces(b, faces=b.faces); m2 = bpy.data.meshes.new("f2"); b.to_mesh(m2); b.free()
    for q in (me, m2):
        for f in q.polygons: f.use_smooth = True
        V.add(q, mat, col)
def seat(V, x, y, z, col, w=.50, back=.62, lean=-.22):
    V.box((x, y, z), (w, .50, .15), "cloth", col, .05, (.06, 0, 0), seg=3); V.box((x, y + .30, z + .33), (w * .94, .13, back), "cloth", col, .055, (lean, 0, 0), seg=3); V.box((x, y + .40, z + .33 + back * .62), (w * .5, .09, .17), "cloth", col, .04, (lean, 0, 0), seg=3)
    for k in (-1, 1): V.box((x + k * w * .45, y - .01, z + .03), (.08, .46, .15), "cloth", tuple(c * .8 for c in col), .035, (.06, 0, 0))

def wheel_in(V, c, r=.175, tilt=1.12):
    n = 20; M = Matrix.Translation(c) @ Matrix.Rotation(tilt, 4, "X"); P = [M @ Vector((math.cos(i * 2 * math.pi / n) * r, math.sin(i * 2 * math.pi / n) * r, 0)) for i in range(n)]
    for i in range(n): V.rod(P[i], P[(i + 1) % n], .014, "trim", (.03, .03, .03), 6)
    for a in (0, 2.1, 4.2): V.rod(M @ Vector((0, 0, .0)), M @ Vector((math.cos(a - .5) * r, math.sin(a - .5) * r, 0)), .012, "trim", (.05, .05, .05), 5)
    V.rod(M @ Vector((0, 0, .03)), M @ Vector((0, 0, -.28)), .03, "trim", (.04, .04, .04), 8)

def cabin(V, y0, y1, w, floor, dash, belt, front, rear=None, col=(.16, .14, .13), sw=(-.36, 0), back=.62):
    V.box((0, (y0 + y1) / 2, floor), (w * 1.8, y1 - y0, .04), "cloth", (.07, .07, .07), .01); V.box((0, dash, belt - .10), (w * 1.72, .34, .24), "trim", (.075, .075, .08), .07, (-.12, 0, 0), seg=3); V.box((sw[0], dash + .10, belt + .02), (.34, .16, .07), "trim", (.05, .05, .055), .03)
    V.box((0, dash + .16, belt - .13), (.22, .03, .13), "lamp", (.10, .16, .20), .01); V.box((0, front - .05, floor + .16), (.17, .8, .22), "trim", (.07, .07, .075), .04); V.rod((0, front - .34, floor + .25), (0, front - .36, floor + .40), .012, "metal", CH); V.cyl((0, front - .36, floor + .42), .024, .05, "Z", "trim", (.03, .03, .03), 10)
    for x in (-.36, .36): seat(V, x, front, floor + .24, col, back=back)
    if rear is not None:
        V.box((0, rear, floor + .26), (w * 1.55, .50, .16), "cloth", col, .05, (.06, 0, 0), seg=3); V.box((0, rear + .30, floor + .56), (w * 1.5, .14, .56), "cloth", col, .05, (-.24, 0, 0), seg=3)
    wheel_in(V, (sw[0], dash + .30, belt - .06))

def plate(v, y0, z0, y1, z1, w=.25):
    v.quad([(-w, y0, z0), (w, y0, z0), (w, y0, z0 + w * .44), (-w, y0, z0 + w * .44)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048)); v.quad([(w, y1, z1), (-w, y1, z1), (-w, y1, z1 + w * .44), (w, y1, z1 + w * .44)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048))

def lens(v, sh, u0, u1, v0, v1, mat, col, bezel=(.03, .03, .035), lift=.006, n=8):
    """A lamp that follows the body surface, in a dark bezel."""
    for sx in (1, -1):
        for g, m, c, l in ((.10, "trim", bezel, lift * .5), (0, mat, col, lift)):
            bm = bmesh.new(); G = [[bm.verts.new((lambda p: (p.x * sx, p.y, p.z))(sh.at(u, w) + sh.nrm(u, w) * l)) for w in np.linspace(v0 - g, v1 + g, n)] for u in np.linspace(u0 - g, u1 + g, n)]
            for i in range(n - 1):
                for j in range(n - 1): f = (G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]); bm.faces.new(f if sx > 0 else f[::-1])
            me = bpy.data.meshes.new("l"); bm.to_mesh(me); bm.free()
            for f in me.polygons: f.use_smooth = True
            v.add(me, mat if m == mat else m, c)

def side(w, lo, belt, rw, top, tum=.05, crown=.03, mid=.0):
    """Eight section points: sill, side, shoulder, window line, roof edge, roof, centre."""
    return [(w * .80, lo), (w - .035, lo + .05), (w + mid, lo + (belt - lo) * .42), (w - .008, belt - .13), (w - tum, belt), (rw, top - .055), (rw * .72, top - .012), (0, top + crown * .4)]
def nose(w, lo, hi, crown=.03, r=.07): return [(w * .80, lo), (w - .03, lo + .05), (w, lo + (hi - lo) * .42), (w - .01, hi - .14), (w - r * .7, hi - .035), (w - r * 2.0, hi), (w * .5, hi + crown * .7), (0, hi + crown)]

def panels(v, sh, doors, hood, boot):
    """Cuts doors, their windows, bonnet and boot lid out of the skin along its own grid lines, each to a node at its hinge. doors: [(name, u from, u to)], hood and boot: (u from, u to, v from)."""
    Y = lambda u: sh.at(u, 2.).y; reg = []
    for n, a, b in doors:
        for s, k in ((1, "l"), (-1, "r")): reg.append((n + k, s, Y(a), Y(b), Vector((s * sh.at(a, 3.).x * .985, Y(a), .75))))
    us = np.linspace(0, len(sh.S) - 1, 400); ys = [Y(u) for u in us]; edge = lambda y, vv: sh.at(float(np.interp(y, ys, us)), vv)
    hy = (Y(hood[0]), Y(hood[1])); by = (Y(boot[0]), Y(boot[1])); v.nodes["hood"] = Vector((0, hy[1], sh.at(hood[1], 7.).z)); v.nodes["boot"] = Vector((0, by[0], sh.at(boot[0], 7.).z))
    for r in reg: v.nodes[r[0]] = r[4]; v.nodes["win" + r[0][4:]] = r[4]
    old = v.parts["body"]; v.parts["body"] = {}
    for m, l in old.items():
        for P, N, U, C in l:
            T = P.reshape(-1, 3, 3); c = T.mean(1); x, y, z = c[:, 0], -c[:, 2], c[:, 1]; to = np.full(len(T), "body", dtype=object)
            if m in ("paint", "cloth", "trim", "glass", "metal"):
                skin = np.array([abs(q[0]) > edge(q[1], 4.).x * .80 - (.20 if q[2] > .95 else 0) and abs(q[0]) > .5 for q in np.stack([x, y, z], 1)])
                for n, s_, a, b, _ in reg: k = skin & (x * s_ > 0) & (y > a - .004) & (y < b + .004) & (z > .245) & (z < 1.40); to[k] = n; to[k & (np.array(m == "glass"))] = "win" + n[4:]
                if m != "metal":
                    e5 = np.array([edge(q, hood[2]).x for q in y]); ez = np.array([edge(q, hood[2]).z for q in y]); to[(y > hy[0]) & (y < hy[1]) & (np.abs(x) < e5 + .002) & (z > ez - .035) & (z < ez + .12)] = "hood"
                    e5 = np.array([edge(q, boot[2]).x for q in y]); ez = np.array([edge(q, boot[2]).z for q in y]); to[(y > by[0]) & (y < by[1]) & (np.abs(x) < e5 + .002) & (z > ez - .04)] = "boot"
            for n in set(to):
                k = np.repeat(to == n, 3); o = np.array([v.nodes[n].x, v.nodes[n].z, -v.nodes[n].y]); v.parts.setdefault(n, {}).setdefault(m, []).append((P[k] - o, N[k], U[k], C[k]))

def car():
    v = Veh("car"); P = (1, 1, 1); r = .315; ax = (-1.20, 1.18); cw = [cutter((x, y, r * .95), r * 1.16, .46) for x in (-.80, .80) for y in ax]; W = .84
    sh = Shell([(-1.93, nose(.58, .30, .62, .01, .06)), (-1.88, nose(.70, .23, .72, .015)), (-1.74, nose(.79, .19, .80, .02)), (-1.36, nose(W - .015, .18, .895, .03)), (-.86, nose(W, .18, .965, .035)),
                (-.22, side(W, .18, .97, .585, 1.455)), (.52, side(W, .18, .985, .60, 1.50)), (1.24, side(W, .18, 1.0, .575, 1.455)), (1.70, side(W - .03, .22, 1.02, .60, 1.10, .06)), (1.84, nose(.76, .26, .98, .01, .05)), (1.89, nose(.66, .34, .74, .005, .05))])
    g = [(4.10, 4.90, 5.30, 7.01), (4.42, 5.42, 4.16, 4.86), (5.54, 6.36, 4.16, 4.86), (6.47, 6.92, 4.20, 4.84), (7.10, 7.86, 5.22, 7.01)]; sh.build(v, g, P, cw); arches(v, ax, W - .04, r * 1.16)
    for u in (4.36, 5.48, 6.42): sh.strip(v, (u, 1.05), (u, 4.10))
    sh.strip(v, (4.36, 1.05), (6.42, 1.05)); sh.strip(v, (1.5, 5.0), (4.02, 5.0)); sh.strip(v, (7.95, 4.6), (7.95, 7), w=.008); sh.strip(v, (3.3, 2.05), (6.9, 2.05), w=.03, col=(.05, .05, .055), lift=.006)
    for u in (4.86 + .45, 6.22): p = sh.at(u, 3.45); n = Vector((1, 0, 0)); [v.box((x * (p.x + .012), p.y, p.z), (.022, .17, .028), "metal", CH, .009) for x in (1, -1)]
    lens(v, sh, .75, 1.95, 3.1, 4.4, "lamp", (.95, .96, .98)); lens(v, sh, 8.05, 9.0, 2.7, 4.4, "tail", (.62, .02, .02)); v.box((0, -1.925, .60), (.86, .05, .085), "trim", (.02, .02, .022), .02); v.box((0, -1.915, .40), (1.05, .07, .15), "trim", (.03, .03, .032), .03)
    for z in (.36, .40, .44): v.box((0, -1.95, z), (.96, .02, .012), "metal", (.3, .3, .32), .004)
    v.box((0, -1.952, .60), (.13, .02, .05), "metal", CH, .012)
    for x in (-1, 1):
        v.box((x * (W + .075), -.66, 1.02), (.19, .11, .125), "paint", P, .045, seg=4); v.box((x * (W + .075), -.598, 1.02), (.15, .012, .09), "metal", (.7, .75, .8), .01); v.rod((x * (W - .06), -.64, .97), (x * (W + .02), -.65, .99), .018, "trim", BLK); v.cyl((x * .62, -1.90, .36), .05, .04, "Y", "lamp", (1, .95, .8), 14)
    v.box((0, 1.875, .36), (1.15, .06, .16), "trim", (.035, .035, .038), .03); v.rod((-.40, 1.80, .24), (-.40, 1.94, .24), .024, "metal", CH, 10); v.rod((.0, 1.30, 1.49), (.0, 1.42, 1.66), .004, "trim", BLK, 5)
    for x in (-.28, .10): v.rod((x, -.86, 1.0), (x + .34, -.60, 1.165), .007, "trim", BLK, 5)
    plate(v, -1.957, .485, 1.912, .52); cabin(v, -.85, 1.3, .80, .27, -.62, .97, .10, .82, (.30, .25, .20)); v.box((0, 0, .20), (1.35, 3.3, .06), "trim", (.03, .03, .03), .02)
    for n, x, y, k in (("wheel_fl", -.725, ax[0], -1), ("wheel_fr", .725, ax[0], 1), ("wheel_rl", -.725, ax[1], -1), ("wheel_rr", .725, ax[1], 1)): v.wheel(n, (x, y, r), r, .19, spokes=7, side=k)
    panels(v, sh, [("door_f", 4.4, 5.4), ("door_r", 5.6, 6.4)], (1.6, 4.0, 5.), (7.0, 8.0, 4.)); v.save()

def sport():
    v = Veh("sport", dust=.35); P = (1, 1, 1); r = .335; ax = (-1.32, 1.30); cw = [cutter((x, y, r * .97), r * 1.13, .56) for x in (-.88, .88) for y in ax]; W = .945
    sh = Shell([(-2.18, nose(.66, .20, .40, .01, .05)), (-2.10, nose(.82, .13, .50, .015)), (-1.86, nose(.92, .11, .61, .03)), (-1.32, nose(W, .11, .76, .015, .10)), (-.70, nose(W - .02, .12, .82, .035, .10)),
                (.08, side(W - .02, .12, .84, .52, 1.165, .10)), (.55, side(W - .01, .12, .87, .525, 1.175, .11)), (1.05, side(W + .01, .13, .92, .47, 1.10, .13)), (1.75, side(W, .17, .93, .58, .985, .10, .01)), (2.08, nose(.87, .22, .93, .01, .05)), (2.15, nose(.78, .30, .74, .0, .05))])
    g = [(4.08, 4.92, 5.25, 7.01), (4.46, 6.30, 4.16, 4.86), (6.42, 6.90, 4.24, 4.76), (7.10, 7.86, 5.25, 7.01)]; sh.build(v, g, P, cw); arches(v, ax, W - .04, r * 1.13)
    for u in (4.34, 6.36): sh.strip(v, (u, 1.05), (u, 4.10))
    sh.strip(v, (4.34, 1.05), (6.36, 1.05)); sh.strip(v, (1.7, 5.1), (4.0, 5.1)); sh.strip(v, (0.6, 7), (4.0, 7), w=.30, mat="paint", col=(.05, .05, .06), lift=.003, mirror=False); sh.strip(v, (4.95, 7), (7.05, 7), w=.30, mat="paint", col=(.05, .05, .06), lift=.003, mirror=False); sh.strip(v, (7.9, 7), (9.0, 7), w=.30, mat="paint", col=(.05, .05, .06), lift=.003, mirror=False)
    lens(v, sh, 1.2, 2.3, 3.5, 4.7, "lamp", (.96, .98, 1.0)); lens(v, sh, 8.75, 9.35, 2.9, 4.4, "tail", (.70, .02, .02))
    v.box((0, -2.15, .27), (1.15, .12, .17), "trim", (.015, .015, .017), .03); v.box((0, -2.20, .135), (1.62, .24, .022), "trim", (.02, .02, .022), .008); v.box((0, 2.13, .33), (1.25, .10, .20), "trim", (.02, .02, .022), .03)
    for i in range(5): v.box((-.4 + i * .2, 2.16, .27), (.016, .16, .16), "trim", (.03, .03, .032), .004)
    for x in (-1, 1):
        for q in (.30, .42): v.cyl((x * q, 2.19, .34), .045, .12, "Y", "metal", CH, 16, bevel=.008)
        v.box((x * (W + .07), -.46, .92), (.20, .11, .10), "paint", P, .04, seg=4); v.rod((x * (W - .10), -.44, .86), (x * (W + .02), -.45, .90), .014, "trim", BLK); v.box((x * .66, 1.92, 1.07), (.022, .22, .22), "trim", (.03, .03, .033), .008); v.box((x * (W - .005), .0, .135), (.06, 1.75, .05), "trim", (.02, .02, .022), .015); v.box((x * (W + .004), 1.02 - .28, .60), (.025, .30, .14), "trim", (.012, .012, .014), .02); v.box((x * .82, 1.95, 1.19), (.02, .34, .14), "paint", P, .008)
    v.box((0, 1.95, 1.19), (1.64, .30, .032), "paint", P, .012, (.10, 0, 0), seg=3)
    plate(v, -2.223, .23, 2.187, .52, .24); cabin(v, -.70, 1.05, .84, .20, -.38, .82, .32, None, (.42, .05, .05), back=.30); v.box((0, 0, .15), (1.5, 3.9, .05), "trim", (.03, .03, .03), .02)
    for n, x, y, k in (("wheel_fl", -.80, ax[0], -1), ("wheel_fr", .80, ax[0], 1), ("wheel_rl", -.80, ax[1], -1), ("wheel_rr", .80, ax[1], 1)): v.wheel(n, (x, y, r), r, .27, (.20, .20, .215), 10, k)
    v.save()

def bus():
    v = Veh("bus"); Rd = (.70, .035, .03); Cr = (.96, .83, .52); L = 4.7; r = .48; ax = (-2.9, 2.5); cw = [cutter((x, y, r), r * 1.18, .8) for x in (-1.15, 1.15) for y in ax]
    for x in (-1, 1): v.prism([(-L, .42), (L, .42), (L, 1.42), (-L, 1.42)], .09, "paint", Rd, x=x * 1.205, bevel=.02, seg=2, cut=cw)
    v.box((0, L - .05, .92), (2.40, .10, 1.0), "paint", Rd, .04, seg=3); v.box((0, -L + .05, .92), (2.40, .10, 1.0), "paint", Rd, .05, seg=3); v.box((0, 0, .62), (2.34, L * 2 - .1, .05), "cloth", (.16, .15, .14), .01); v.box((0, 0, .46), (2.2, L * 2 - .3, .10), "trim", (.04, .04, .04), .02)
    v.prism([(-L + .10, 2.30), (L - .06, 2.30), (L - .10, 2.72), (L - .5, 2.86), (-L + .6, 2.86), (-L + .12, 2.70)], 2.50, "paint", Cr, bevel=.12, seg=4); v.box((0, 0, 2.285), (2.3, L * 2 - .4, .02), "cloth", (.62, .58, .48), .005)
    arches(v, ax, 1.24, r * 1.18)
    for x in (-1.205, 1.205):
        v.box((x, 0, 1.44), (.10, L * 2, .08), "paint", Cr, .02); v.box((x * 1.035, -.2, 1.02), (.02, 5.0, .07), "paint", Cr, .005); v.box((x * 1.03, 0, .56), (.02, L * 2 - .2, .04), "metal", (.5, .5, .5), .005)
        for y in list(np.linspace(-L + 1.75, L - .1, 8)): v.box((x, y, 1.86), (.075, .11, .92), "paint", Cr, .02)
        for z in (1.62, 1.79, 1.96): v.rod((x * 1.01, -L + 1.75, z), (x * 1.01, L - .15, z), .012, "metal", CH, 6)
        v.box((x * .985, -L + .10, 1.86), (.12, .12, .96), "paint", Cr, .04); v.box((x * .60, -L - .02, .80), (.34, .08, .30), "metal", CH, .05); v.cyl((x * .60, -L - .06, .80), .115, .03, "Y", "lamp", (1, .96, .85), 20); v.box((x * .90, -L - .02, .80), (.12, .06, .22), "tail", (.95, .45, .05), .03); v.box((x * .85, L + .01, .85), (.16, .04, .30), "tail", (.75, .02, .02), .03)
        v.rod((x, -L, 2.2), (x * 1.18, -L - .28, 2.15), .018, "trim", BLK); v.box((x * 1.2, -L - .28, 1.98), (.20, .05, .34), "trim", BLK, .03)
    v.quad([(-1.14, -L + .06, 1.44), (1.14, -L + .06, 1.44), (1.12, -L + .16, 2.31), (-1.12, -L + .16, 2.31)], "glass", GL); v.quad([(1.14, L - .06, 1.44), (-1.14, L - .06, 1.44), (-1.12, L - .10, 2.31), (1.12, L - .10, 2.31)], "glass", GL); v.box((0, -L + .10, 1.87), (.05, .05, .90), "paint", Cr, .015)
    for x in (-1.205, 1.205): v.quad([(x, -L + .20, 1.48), (x, -L + 1.68, 1.48), (x, -L + 1.68, 2.30), (x, -L + .24, 2.30)] if x < 0 else [(x, -L + 1.68, 1.48), (x, -L + .20, 1.48), (x, -L + .24, 2.30), (x, -L + 1.68, 2.30)], "glass", GL)
    for i, y in enumerate(np.linspace(-L + 2.35, L - .75, 8)):       # seats: three on one side, two on the other
        for x, w in ((-.66, .98), (.80, .72)): v.box((x, y, 1.02), (w, .42, .10), "cloth", (.10, .20, .34), .035); v.box((x, y + .22, 1.36), (w, .08, .62), "cloth", (.10, .20, .34), .035, (-.12, 0, 0)); v.rod((x - w / 2 + .03, y + .26, 1.70), (x + w / 2 - .03, y + .26, 1.70), .016, "metal", CH, 6); v.box((x, y, .82), (.06, .30, .36), "metal", (.35, .35, .36), .01)
    for x in (-.12, .40):
        v.rod((x, -L + 1.8, 2.16), (x, L - .4, 2.16), .015, "metal", CH, 6)
        for y in (-2.0, 1.0, 3.6): v.rod((x, y, .64), (x, y, 2.28), .016, "metal", CH, 6)
    v.box((-.72, -L + 1.15, 1.02), (.50, .46, .12), "cloth", (.12, .11, .10), .04); v.box((-.72, -L + 1.42, 1.34), (.50, .10, .58), "cloth", (.12, .11, .10), .04, (-.12, 0, 0)); v.box((0, -L + .42, 1.26), (2.2, .42, .20), "trim", (.09, .09, .095), .05); wheel_in(v, (-.72, -L + .80, 1.42), .25, .55); v.box((.10, -L + .75, .92), (.7, .9, .55), "trim", (.11, .10, .10), .08)
    for y in (-3.95, 3.75): v.box((1.255, y, 1.32), (.03, .85, 1.75), "trim", (.07, .07, .08), .02); v.rod((1.29, y, .65), (1.29, y, 2.1), .018, "metal", CH)
    v.box((0, -L, .52), (2.4, .22, .24), "trim", (.12, .12, .13), .05); v.box((0, L, .52), (2.4, .22, .24), "trim", (.12, .12, .13), .05); v.box((0, -L - .01, 1.12), (.95, .04, .34), "trim", BLK, .02)
    for i in range(5): v.box((0, -L - .035, 1.0 + i * .06), (.88, .012, .018), "metal", (.45, .45, .46), .004)
    for i in range(7): v.rod((.55, L + .10, .75 + i * .30), (.95, L + .10, .75 + i * .30), .015, "metal", (.2, .2, .22), 6)
    for x in (.55, .95): v.rod((x, L + .10, .6), (x, L + .10, 2.95), .018, "metal", (.2, .2, .22), 6)
    for y in np.linspace(-2.1, 2.9, 6):
        for x in (-1, 1): v.rod((x, y, 2.80), (x, y, 3.12), .014, "trim", BLK, 6)
        v.rod((-1, y, 2.93), (1, y, 2.93), .012, "trim", BLK, 6)
    for x in (-1, 1): v.rod((x, -2.2, 3.12), (x, 3.0, 3.12), .016, "trim", BLK, 6)
    v.box((0, -L + .02, 2.50), (1.7, .14, .36), "trim", BLK, .03); v.quad([(-.8, -L - .055, 2.36), (.8, -L - .055, 2.36), (.8, -L - .055, 2.64), (-.8, -L - .055, 2.64)], "signs", (1, 1, 1), (1552, 1792, 2048, 1920)); v.quad([(.8, L + .0, 2.40), (-.8, L + .0, 2.40), (-.8, L + .0, 2.66), (.8, L + .0, 2.66)], "signs", (1, 1, 1), (1552, 1792, 2048, 1920))
    v.quad([(-.3, -L - .115, .45), (.3, -L - .115, .45), (.3, -L - .115, .59), (-.3, -L - .115, .59)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048)); v.quad([(.3, L + .115, .45), (-.3, L + .115, .45), (-.3, L + .115, .59), (.3, L + .115, .59)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048))
    for n, x, y in (("wheel_fl", -1.05, ax[0]), ("wheel_fr", 1.05, ax[0]), ("wheel_rl", -1.05, ax[1]), ("wheel_rr", 1.05, ax[1])): v.wheel(n, (x, y, r), r, .30, (.5, .1, .08))
    v.save()

def bike():
    v = Veh("bike"); P = (1, 1, 1); K = (.035, .035, .038); r = .315
    def pod(c, d, mat, col, sub=3, taper=0, **k):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=d, verts=bm.verts)
        for q in bm.verts: f = q.co.y / d[1] + .5; q.co.x *= 1 - taper * f; q.co.z *= 1 - taper * .45 * f; q.co += Vector(c)
        v.mesh(bm, mat, col, sub=sub, **k)
    pod((0, -.10, .86), (.40, .78, .34), "paint", P, taper=.45); v.cyl((0, -.14, 1.015), .035, .03, "Z", "metal", CH, 16, bevel=.006)
    for x in (-1, 1): v.box((x * .163, -.12, .86), (.012, .26, .11), "metal", (.62, .5, .2), .005)
    pod((0, .42, .86), (.34, .62, .16), "cloth", (.12, .065, .04)); pod((0, .84, .90), (.27, .40, .13), "cloth", (.12, .065, .04)); fender(v, (0, .72, r), r + .055, .19, .15, 2.5, "paint", P); fender(v, (0, -.72, r), r + .035, .15, .55, 2.75, "paint", P); v.box((0, .74, .76), (.16, .62, .10), "trim", K, .02)
    v.cyl((0, -.02, .42), .17, .30, "X", "metal", (.45, .45, .47), 26, bevel=.03); v.cyl((0, .26, .42), .13, .27, "X", "metal", (.40, .40, .42), 24, bevel=.03); v.box((0, .12, .38), (.24, .46, .24), "metal", (.36, .36, .38), .04)
    for i in range(8): v.box((0, -.07, .535 + i * .026), (.215 - .004 * i, .225, .012), "metal", (.30, .30, .31), .004)
    v.box((0, -.07, .76), (.17, .18, .05), "metal", (.5, .5, .52), .02); v.rod((-.10, -.16, .70), (-.13, -.30, .52), .021, "metal", CH, 10); v.rod((-.13, -.30, .52), (-.14, -.08, .26), .021, "metal", CH, 10); v.rod((-.14, -.08, .26), (-.17, .48, .27), .022, "metal", CH, 10); v.cyl((-.18, .82, .30), .048, .78, "Y", "metal", CH, 18, bevel=.012)
    for x in (-.095, .095): v.rod((x, -.72, .31), (x, -.44, .98), .021, "metal", CH, 10); v.rod((x, -.55, .72), (x, -.44, .98), .032, "trim", K, 10); v.rod((x * 1.5, .70, .33), (x * 1.5, .52, .76), .030, "metal", (.12, .12, .12), 10); v.rod((x * .9, .12, .30), (x, .72, .31), .020, "trim", K, 8); v.rod((x * .6, -.36, .86), (x * 1.1, -.18, .30), .018, "trim", K, 8); v.rod((x * 1.05, .10, .72), (x * 1.1, .86, .78), .016, "trim", K, 8)
    v.cyl((0, -.56, .93), .105, .15, "Y", "metal", (.08, .08, .085), 24, bevel=.02, r2=.07); v.cyl((0, -.64, .93), .095, .02, "Y", "lamp", (1, .96, .86), 24); v.box((0, 1.09, .62), (.12, .05, .08), "tail", (.75, .02, .02), .02)
    v.rod((-.12, -.46, 1.03), (.12, -.46, 1.03), .013, "metal", CH, 10)
    for x in (-1, 1): v.rod((x * .12, -.46, 1.03), (x * .30, -.36, 1.12), .013, "metal", CH, 10); v.rod((x * .30, -.36, 1.12), (x * .41, -.28, 1.11), .018, "trim", K, 10); v.rod((x * .28, -.37, 1.12), (x * .36, -.46, 1.27), .006, "metal", CH, 6); v.cyl((x * .37, -.465, 1.30), .055, .014, "Y", "metal", (.10, .10, .11), 18); v.rod((x * .12, .22, .30), (x * .24, .22, .30), .016, "trim", K, 8); v.cyl((x * .14, -.60, .84), .032, .05, "Y", "tail", (.95, .45, .05), 12)
    v.cyl((-.06, -.50, 1.07), .045, .04, "Z", "metal", K, 16); v.cyl((.06, -.50, 1.07), .045, .04, "Z", "metal", K, 16); v.rod((.12, .10, .28), (.22, .26, .03), .010, "metal", CH, 6)
    v.quad([(.11, 1.135, .40), (-.11, 1.135, .40), (-.11, 1.115, .50), (.11, 1.115, .50)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048))
    v.wheel("wheel_f", (0, -.72, r), r, .10, (.62, .62, .64), 18); v.wheel("wheel_r", (0, .72, r), r, .13, (.62, .62, .64), 18); v.save()

def plane():
    """A high-wing skydiving plane with the cargo door open on its left side."""
    v = Veh("plane", ground=None, dust=0., ao=False); Wh = (.92, .92, .90); Or = (.95, .42, .04); G = (.03, .22, .24)
    def ring(y, w, lo, hi, n=20): return [(math.cos(a) * w * (1 if abs(math.cos(a)) < .8 else 1), y, (lo + hi) / 2 + math.sin(a) * (hi - lo) / 2) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    st = [(-4.6, .30, .95, 1.55), (-4.3, .50, .75, 1.75), (-3.4, .68, .62, 1.92), (-2.6, .78, .55, 2.25), (-1.8, .84, .52, 2.45), (0, .86, .52, 2.48), (1.4, .84, .55, 2.46), (3.0, .62, .95, 2.36), (4.8, .32, 1.45, 2.22), (5.9, .12, 1.80, 2.12)]
    R = [ring(*q) for q in st]; bm = bmesh.new(); col = {"paint": bmesh.new(), "glass": bmesh.new(), "cloth": bmesh.new()}; n = 20
    dense = [np.array([cr([np.array(R[k][i]) for k in range(len(R))], u) for i in range(n)]) for u in np.linspace(0, len(R) - 1, 64)]
    for a in range(63):
        for i in range(n):
            j = (i + 1) % n; q = [Vector(dense[a][i]), Vector(dense[a + 1][i]), Vector(dense[a + 1][j]), Vector(dense[a][j])]; c = sum(q, Vector()) / 4; k = "paint"
            if .25 < c.y < 1.65 and c.x > .3 and .80 < c.z < 2.2: continue        # the open door
            if -2.55 < c.y < -1.72 and c.z > 1.72 and c.z < 2.33: k = "glass"
            elif abs(c.x) > .5 and 1.55 < c.z < 2.05 and -1.6 < c.y < 2.2 and (c.y * 1.4) % 1 < .62: k = "glass"
            col[k].faces.new([col[k].verts.new(p) for p in q]); col["cloth"].faces.new([col["cloth"].verts.new((p.x * .975, p.y, 1.5 + (p.z - 1.5) * .975)) for p in q[::-1]]) if k == "paint" else None
    for k, b in col.items():
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=.001); me = bpy.data.meshes.new(k); b.to_mesh(me); b.free()
        for f in me.polygons: f.use_smooth = True
        v.add(me, k, {"paint": Wh, "glass": GL, "cloth": (.35, .34, .32)}[k])
    v.box((0, .3, .72), (1.45, 5.0, .05), "cloth", (.20, .20, .21), .01); v.box((-.52, .3, .95), (.40, 3.6, .10), "cloth", (.35, .08, .06), .03); v.cyl((0, -4.62, 1.25), .20, .50, "Y", "metal", CH, 24, r2=.04)
    def wing(y, z, span, c0, c1, t, colr, tip=0.):
        prof = [(-.5, 0), (-.46, .35), (-.30, .62), (0, .55), (.5, .02), (.5, -.02), (0, -.22), (-.36, -.28)]
        for x in (-1, 1):
            bm = bmesh.new(); A = [bm.verts.new((0, y + p * c0, z + q * t)) for p, q in prof]; B = [bm.verts.new((x * span, y + p * c1, z + q * t * .7 + tip)) for p, q in prof]; m = len(prof)
            for i in range(m): bm.faces.new((A[i], A[(i + 1) % m], B[(i + 1) % m], B[i]))
            bm.faces.new(B); v.mesh(bm, "paint", colr, bevel=.01, angle=50)
    wing(-.55, 2.50, 7.4, 1.75, 1.15, .22, Wh, .16); wing(5.45, 2.0, 2.5, 1.05, .70, .10, Wh)
    for x in (-1, 1): v.rod((x * .78, -.75, .85), (x * 3.4, -.60, 2.52), .045, "paint", Wh, 10); v.box((x * 6.6, -.30, 2.66), (1.4, 1.2, .012), "paint", Or, .004); v.rod((x * .6, -.4, .60), (x * 1.35, -.4, .24), .05, "metal", (.4, .4, .42), 8); v.cyl((x * 1.40, -.4, .22), .24, .16, "X", "trim", K0, 22, bevel=.03); v.box((x * .872, 1.9, 1.25), (.01, 3.6, .14), "paint", Or, .003); v.box((x * .862, -.7, 1.22), (.012, 2.4, .10), "paint", G, .003)
    v.prism([(4.7, 2.15), (5.9, 2.05), (6.35, 3.75), (5.65, 3.75)], .09, "paint", Or, bevel=.02); v.rod((0, -3.4, .7), (0, -3.5, .24), .05, "metal", (.4, .4, .42), 8); v.cyl((0, -3.5, .20), .20, .13, "X", "trim", K0, 20, bevel=.03)
    v.nodes["prop"] = Vector((0, -4.78, 1.25))
    for i in range(3): a = i * 2.0944; v.box((math.cos(a) * .62, -4.78, 1.25 + math.sin(a) * .62), (1.22, .03, .15), "trim", (.05, .05, .055), .01, (.35, -a, 0), node="prop")
    v.save()
K0 = (.03, .03, .032)

def airliner():
    """A twin-engine narrow-body jet, 37.6 m long with a 35 m wing. Original livery. Nose at -y."""
    v = Veh("airliner", ground=None, dust=0., ao=False); Wh = (.93, .93, .92); Bl = (.03, .24, .30); Mg = (.98, .55, .06); Gy = (.58, .60, .62); r0 = 1.97; zc = 3.25
    st = [(-18.8, .05, 2.85), (-18.55, .42, 2.86), (-18.0, .84, 2.92), (-17.1, 1.28, 3.02), (-15.9, 1.66, 3.14), (-14.4, 1.90, 3.22), (-12.8, r0, zc), (-6., r0, zc), (2., r0, zc), (8.4, r0, zc), (11.2, 1.78, 3.42), (14., 1.32, 3.78), (16.6, .78, 4.16), (18.4, .30, 4.42), (18.8, .14, 4.48)]
    n = 40; R = [[np.array((math.sin(t) * r, y, z - math.cos(t) * r * 1.03)) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)] for y, r, z in st]; M = 150; us = np.linspace(0, len(R) - 1, M); D = [np.array([cr([R[k][i] for k in range(len(R))], u) for i in range(n)]) for u in us]
    B = {"paint": bmesh.new(), "glass": bmesh.new(), "accent": bmesh.new(), "tailc": bmesh.new()}
    for a in range(M - 1):
        for i in range(n):
            j = (i + 1) % n; q = [Vector(D[a][i]), Vector(D[a][j]), Vector(D[a + 1][j]), Vector(D[a + 1][i])]; c = sum(q, Vector()) / 4; k = "paint"
            if -17.75 < c.y < -16.75 and 3.42 < c.z < 4.02 and abs(c.x) < 1.35: k = "glass"
            elif c.y > 11.2 + (c.z - 3.2) * -1.1 and c.y < 18.6: k = "tailc"
            elif 2.30 < c.z < 2.52 and c.y > -16.4: k = "accent"
            B[k].faces.new([B[k].verts.new(p) for p in q])
    for k, b in B.items():
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=.0008); me = bpy.data.meshes.new(k); b.to_mesh(me); b.free()
        for f in me.polygons: f.use_smooth = True
        v.add(me, "glass" if k == "glass" else "paint", {"paint": Wh, "glass": GL, "accent": Mg, "tailc": Bl}[k])
    for sd in (-1, 1):
        for i in range(44):      # cabin windows
            y = -13.2 + i * .535
            if y > 10.2 or -1.0 < y < -.5: continue
            z = 3.78; x = math.sqrt(max(0, r0 ** 2 - ((z - zc) / 1.03) ** 2)); r_ = 1.0 if y < 8.6 else 1.0 - (y - 8.6) * .035; v.box((sd * (x * r_ + .004), y, z + (1 - r_) * .6), (.03, .23, .34), "glass", (.02, .03, .04), .09, (0, sd * -.27, 0), seg=2)
        for y, h in ((-14.0, 1.85), (9.6, 1.75), (-1.35, .95), (-.35, .95)):   # doors and over-wing exits, drawn as thin frames
            z = 3.42 if h > 1 else 3.62; w = .84 if h > 1 else .52; f = (r0 if -13 < y < 9 else 1.90) + .006
            for dy, dz, sy, sz in ((-w / 2, 0, .03, h), (w / 2, 0, .03, h), (0, h / 2, w, .03), (0, -h / 2, w, .03)): zz = z + dz; x = math.sqrt(max(.01, f ** 2 - ((zz - zc) / 1.03) ** 2)); v.box((sd * (x + (.0 if sz < .1 else -.02)), y + dy, zz), (.035, sy, sz if sz < .1 else sz * .97), "trim", (.45, .46, .48), .005, (0, 0, 0))
    v.cyl((0, 18.86, 4.49), .15, .18, "Y", "metal", (.25, .25, .26), 16)
    prof = [(-.5, 0), (-.47, .32), (-.36, .55), (-.10, .62), (.22, .36), (.5, .03), (.5, -.03), (.10, -.36), (-.25, -.46), (-.46, -.26)]
    def surf(rows, colr, vert=False, node="body", sides=(-1, 1)):
        for x in sides:
            bm = bmesh.new(); L = [[bm.verts.new((x * a, y + p * c, z + q * t)) if not vert else bm.verts.new((q * t, y + p * c, z)) for p, q in prof] for a, y, z, c, t in rows]; m = len(prof)
            for A, C in zip(L, L[1:]):
                for i in range(m): bm.faces.new((A[i], A[(i + 1) % m], C[(i + 1) % m], C[i]))
            bm.faces.new(L[0]); bm.faces.new(L[-1]); v.mesh(bm, "paint", colr, bevel=.012, angle=48, node=node)
    surf([(1.2, -.9, 2.05, 7.2, .92), (6.2, 1.55, 2.52, 4.25, .56), (16.4, 6.35, 3.42, 1.75, .22), (17.1, 6.80, 3.60, 1.55, .17), (17.55, 7.35, 4.30, 1.15, .11), (17.72, 7.95, 5.55, .62, .06)], (.80, .81, .82))      # wing with a blended tip
    surf([(.5, 16.1, 4.55, 3.7, .36), (6.3, 18.6, 5.05, 1.45, .14)], Wh); surf([(0, 14.6, 4.7, 6.2, .56), (0, 16.3, 7.2, 4.4, .42), (0, 18.35, 11.7, 2.1, .20)], Bl, vert=True, sides=(1,)); v.prism([(12.2, 5.10), (15.2, 5.0), (15.2, 6.2)], .16, "paint", Bl, bevel=.03)
    for i in range(3): v.box((0, 16.9 + i * .45, 8.2 + i * .62), (.46 - i * .05, 1.6, .22), "paint", Mg, .03, (.62, 0, 0))
    v.prism([(-3.9, 1.35), (3.6, 1.35), (5.2, 1.75), (4.2, 2.6), (-3.4, 2.6), (-5.2, 1.8)], 3.3, "paint", Wh, wtop=3.75, bevel=.35, seg=4)       # belly fairing
    for sd in (-1, 1):
        nm = "flap_l" if sd > 0 else "flap_r"; v.nodes[nm] = Vector((sd * 6.6, 3.45, 2.40)); bm = bmesh.new(); rows = [(2.4, 2.70, 2.02, 1.45), (6.2, 3.62, 2.45, 1.05), (11.0, 5.0, 2.90, .78)]; L = [[bm.verts.new((sd * a, y + p * c, z + q * .16)) for p, q in prof] for a, y, z, c in rows]; m = len(prof)
        for A, C in zip(L, L[1:]):
            for i in range(m): bm.faces.new((A[i], A[(i + 1) % m], C[(i + 1) % m], C[i]))
        bm.faces.new(L[0]); bm.faces.new(L[-1]); v.mesh(bm, "paint", (.70, .71, .72), bevel=.01, node=nm, angle=48)
        for x in (3.4, 7.2, 9.8): t = (x - 1.2) / 16; v.box((sd * x, 2.4 + x * .28, 1.72 + t * 1.5), (.24, 2.3, .30), "paint", (.74, .75, .76), .12, seg=3)
        ex, ez = sd * 5.75, 1.36; N = 36; rp = [(-4.55, .92), (-4.72, 1.00), (-4.70, 1.07), (-4.2, 1.18), (-3.0, 1.22), (-1.5, 1.08), (-.75, .92), (-.75, .86)]; bm = bmesh.new(); G = [[bm.verts.new((ex + math.sin(t) * q, y, ez + math.cos(t) * q * (1. if math.cos(t) > -.6 else .95))) for y, q in rp] for t in np.linspace(0, 2 * math.pi, N, endpoint=False)]
        for i in range(N):
            for j in range(len(rp) - 1): bm.faces.new((G[i][j], G[(i + 1) % N][j], G[(i + 1) % N][j + 1], G[i][j + 1]))
        v.mesh(bm, "paint", Bl, angle=60); v.cyl((ex, -4.66, ez), 1.03, .12, "Y", "metal", (.75, .76, .78), 36, bevel=.05); v.cyl((ex, -4.2, ez), .93, .9, "Y", "matte", (.05, .05, .055), 36); v.cyl((ex, -.35, ez), .62, 1.3, "Y", "metal", (.35, .34, .33), 28, r2=.46); v.cyl((ex, .5, ez), .34, .9, "Y", "metal", (.28, .26, .25), 24, r2=.06)
        v.prism([(-3.6, 2.45), (1.6, 2.35), (2.4, 2.65), (-1.8, 2.95)], .34, "paint", (.80, .81, .82), x=ex, bevel=.08); fn = "fan_l" if sd > 0 else "fan_r"; v.nodes[fn] = Vector((ex, -4.72, ez)); v.cyl((ex, -4.86, ez), .02, .42, "Y", "metal", (.62, .63, .65), 20, r2=.26, node=fn)
        for i in range(22): t = i * 2 * math.pi / 22; v.box((ex + math.sin(t) * .56, -4.70, ez + math.cos(t) * .56), (.10, .03, .72), "metal", (.42, .43, .45), .005, (0, t, .5), node=fn)
    g = "gear"; v.nodes[g] = Vector((0, 0, 1.6)); v.rod((0, -13.6, 2.1), (0, -13.75, .42), .10, "metal", Gy, 12, node=g); v.rod((0, -12.7, 1.9), (0, -13.7, .95), .05, "metal", Gy, 8, node=g)
    for sd in (-1, 1):
        v.cyl((sd * .24, -13.75, .38), .38, .22, "X", "trim", K0, 24, bevel=.05, node=g); v.cyl((sd * .36, -13.75, .38), .18, .02, "X", "metal", Gy, 16, node=g); v.rod((sd * 3.75, 1.35, 2.3), (sd * 3.8, 1.35, .56), .15, "metal", Gy, 14, node=g); v.rod((sd * 1.9, 1.2, 1.9), (sd * 3.75, 1.35, 1.1), .07, "metal", Gy, 8, node=g); v.box((sd * 3.95, 1.35, 1.6), (.05, .8, 1.1), "paint", Wh, .02, node=g)
        for x in (3.38, 4.22): v.cyl((sd * x, 1.35, .56), .56, .40, "X", "trim", K0, 28, bevel=.08, node=g); v.cyl((sd * (x + (.21 if x > 4 else -.21)), 1.35, .56), .27, .02, "X", "metal", Gy, 18, node=g)
    v.cyl((-17.72, 7.7, 5.3), .06, .2, "Y", "tail", (.9, .05, .04), 8); v.cyl((17.72, 7.7, 5.3), .06, .2, "Y", "lamp", (.1, .9, .3), 8); v.cyl((0, -.5, 5.32), .09, .12, "Z", "tail", (.9, .05, .04), 10); v.box((0, -13.55, 1.12), (.36, .06, .2), "lamp", (1, .95, .85), .02, node=g)
    v.save()

def chute():
    """A nine-cell ram-air canopy, 8 m wide, arched, with its lines gathered at the harness (origin = shoulders)."""
    v = Veh("chute", ground=None, dust=0., ao=False); cells = 9; span = 8.4; H = 6.4; cols = [(.96, .42, .03), (.98, .93, .80), (.04, .42, .40)]
    def pos(s, c, up): a = s * .62; R_ = span / 1.24; return Vector((math.sin(a) * R_, -1.35 + c * 2.9, H + (math.cos(a) - 1) * R_ + up - c * .35))
    th = lambda c: .40 * (1 - c) ** .8 * min(1, (c + .06) * 5); nn = 6; mm = 10
    for i in range(cells):
        bm = bmesh.new(); T, B = [], []
        for k in range(nn + 1):
            s = -1 + 2 * (i + k / nn) / cells; puff = math.sin(math.pi * k / nn); T.append([bm.verts.new(pos(s, c, th(c) * (.80 + .38 * puff))) for c in np.linspace(0, 1, mm + 1)]); B.append([bm.verts.new(pos(s, c, -.10 * puff * (1 - c))) for c in np.linspace(.05, 1, mm + 1)])
        for k in range(nn):
            for j in range(mm): bm.faces.new((T[k][j], T[k][j + 1], T[k + 1][j + 1], T[k + 1][j])); bm.faces.new((B[k][j], B[k + 1][j], B[k + 1][j + 1], B[k][j + 1]))
        me = bpy.data.meshes.new("c"); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        for f in me.polygons: f.use_smooth = True
        v.add(me, "cloth", cols[(0, 0, 0, 1, 1, 1, 2, 2, 2)[i]])
    for i in range(cells + 1):
        s = -1 + 2 * i / cells; x = 1 if s > 0 else -1
        for c in (.10, .38, .66, .97): v.rod(pos(s, c, 0), (x * .22, -.02 + c * .06, 1.55), .006, "trim", (.75, .74, .70), 3)
    for x in (-1, 1): v.rod((x * .22, 0, 1.56), (x * .17, 0, .05), .016, "cloth", (.05, .05, .06), 6)
    v.save()

def arch():
    """Start and finish arch, 10 m inside; the banner takes a painted sign from the game."""
    v = Veh("arch", dust=0., ao=False); a, b = (.93, .10, .05), (.98, .70, .06); n = 26; w, h = 5.4, 5.2; P = []
    for i in range(n + 1): t = math.pi * i / n; e = .42; P.append(Vector((-math.copysign(abs(math.cos(t)) ** e, math.cos(t)) * w, 0, abs(math.sin(t)) ** e * h)))
    for i in range(n): v.rod(P[i], P[i + 1], .36, "cloth", a if (i // 2) % 2 else b, 20)
    for i in range(1, n):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=10, radius=.362); bm.transform(Matrix.Translation(P[i])); v.mesh(bm, "cloth", a if (i // 2) % 2 else b)
    v.box((0, 0, 4.35), (6.4, .10, 1.0), "cloth", (.06, .03, .05), .02)
    for y in (-.056, .056):
        for i in range(16):
            for j in range(4): v.box((-3.0 + i * .4, y, 3.90 + j * .1 + (.70 if j > 1 else 0)), (.4, .004, .1), "cloth", (.95, .95, .93) if (i + j) % 2 else (.03, .03, .03), 0)
    for x in (-1, 1): v.box((x * w, 0, .12), (1.1, 1.3, .24), "trim", (.08, .08, .09), .04)
    v.save()

def hull(v, st, n, mat, stripes, inner, floor, thick=.05, keel=1.5):
    """Open boat from stations (y, half beam, keel height, gunwale height). stripes = [(from height share, colour)...]"""
    ts = np.linspace(0, 1, n); R = []
    for y, w, lo, hi in dense(st, 40):
        R.append([Vector((w * math.sin(t * math.pi / 2) ** (1 / keel), y - .0, lo + (hi - lo) * (1 - math.cos(t * math.pi / 2)) ** 1.05)) for t in ts])
    def shell(off, sel, m, col, flip):
        bm = bmesh.new(); V = {}
        def at(a, i, sd):
            k = (a, i, sd if i else 0)
            if k not in V: p = R[a][i]; q = Vector((max(0, p.x - off), p.y, p.z + (off * 1.2 if i < n - 1 else 0))); V[k] = bm.verts.new((q.x * sd, q.y, q.z))
            return V[k]
        for a in range(len(R) - 1):
            for i in range(n - 1):
                if not sel((ts[i] + ts[i + 1]) / 2): continue
                for sd in (1, -1):
                    f = [at(a, i, sd), at(a + 1, i, sd), at(a + 1, i + 1, sd), at(a, i + 1, sd)]; f = list(dict.fromkeys(f)); c = sum((q.co for q in f), Vector()) / len(f); nn = (f[1].co - f[0].co).cross(f[2].co - f[0].co); out = Vector((c.x, 0, c.z - hi0)); 
                    if (nn.dot(out) < 0) != flip: f = f[::-1]
                    try: bm.faces.new(f)
                    except ValueError: pass
        me = bpy.data.meshes.new("h"); bm.to_mesh(me); bm.free()
        for f in me.polygons: f.use_smooth = True
        v.add(me, m, col)
    hi0 = max(s[3] for s in st) + .6
    for k, (a, col) in enumerate(stripes): b = stripes[k + 1][0] if k + 1 < len(stripes) else 1.01; shell(0, lambda t, a=a, b=b: a <= t < b, mat, col, False)
    shell(thick, lambda t: True, "matte", inner, True)
    for sd in (1, -1):
        for a in range(0, len(R) - 2, 2): p, q = R[a][-1], R[a + 2][-1]; v.rod((p.x * sd - .02 * sd, p.y, p.z), (q.x * sd - .02 * sd, q.y, q.z), .032, "matte", stripes[-1][1], 6)
    bm = bmesh.new(); L = [r for r in dense(st, 40)]; row = []
    for a, (y, w, lo, hi) in enumerate(L):
        if lo > floor - .02: continue
        t = math.acos(max(0, 1 - max(0, (floor - lo) / (hi - lo)) ** (1 / 1.05))); x = max(.01, w * math.sin(min(t, math.pi / 2)) ** (1 / keel) - .02); row.append((bm.verts.new((-x, y, floor)), bm.verts.new((x, y, floor))))
    for a, b in zip(row, row[1:]): bm.faces.new((a[0], a[1], b[1], b[0]))
    v.mesh(bm, "matte", tuple(c * .8 for c in inner)); return L
def dense(st, m): return [cr([np.array(q, float) for q in st], u) for u in np.linspace(0, len(st) - 1, m)]
def beam(L, y): k = min(L, key=lambda q: abs(q[1 - 1] - y)); return k[1], k[2], k[3]
def boat():
    """Painted fibreglass beach boat of the southern coast: high prow, outboard motor, nets and floats. Height 0 is the waterline."""
    v = Veh("boat", ground=None, dust=.25); st = [(-4.6, .10, .55, 1.75), (-4.1, .46, .10, 1.42), (-3.0, .84, -.18, 1.08), (-1.4, 1.05, -.30, .86), (.6, 1.10, -.32, .78), (2.4, 1.02, -.28, .76), (3.6, .90, -.20, .78)]
    L = hull(v, st, 12, "paint", [(0, (.10, .22, .30)), (.42, (.95, .95, .93)), (.62, (.92, .30, .04)), (.76, (.95, .95, .93))], (.42, .62, .66), .22)
    w, lo, hi = beam(L, 3.6); v.box((0, 3.58, .32), (w * 1.86, .07, .92), "matte", (.92, .92, .90), .02)
    for y in (-2.4, -.6, 1.3, 2.7): w, lo, hi = beam(L, y); v.box((0, y, .56), (w * 1.90, .30, .05), "matte", (.50, .34, .20), .012)
    v.box((0, 3.78, .92), (.34, .42, .40), "trim", (.05, .05, .055), .09); v.box((0, 3.80, .70), (.26, .32, .12), "metal", (.75, .76, .78), .03); v.box((0, 3.80, .22), (.12, .22, .90), "trim", (.08, .08, .09), .04); v.box((0, 3.90, -.26), (.05, .42, .20), "trim", (.08, .08, .09), .02); v.rod((0, 3.60, .92), (0, 2.95, 1.00), .024, "trim", (.04, .04, .045), 8); v.box((0, 3.66, .62), (.26, .16, .30), "metal", (.55, .56, .58), .03)
    v.nodes["prop"] = Vector((0, 4.06, -.26))
    for i in range(3): a = i * 2.0944; v.box((math.cos(a) * .10, 4.06, -.26 + math.sin(a) * .10), (.18, .015, .09), "metal", (.7, .7, .72), .005, (.4, -a, 0), node="prop")
    rng = np.random.default_rng(2)
    for i in range(26): a = rng.uniform(0, 6.3); r = rng.uniform(.05, .38); p = Vector((math.cos(a) * r, -1.5 + math.sin(a) * r * 1.1, .30 + (.42 - r) * .7)); q = p + Vector((rng.uniform(-.35, .35), rng.uniform(-.35, .35), rng.uniform(-.06, .08))); v.rod(p, q, .055, "cloth", (.10, .34, .26) if i % 3 else (.06, .22, .30), 5)
    for i in range(9): a = i * .7; v.cyl((math.cos(a) * .42, -1.5 + math.sin(a) * .46, .34 + .05 * (i % 3)), .06, .11, "X", "cloth", (.95, .42, .05), 10, bevel=.02)
    v.box((.42, .4, .38), (.50, .70, .30), "trim", (.10, .26, .52), .04); v.box((.42, .4, .55), (.53, .73, .05), "trim", (.92, .92, .90), .02); v.box((-.45, 2.1, .36), (.30, .44, .28), "trim", (.72, .06, .04), .05); v.cyl((-.45, 2.1, .53), .05, .07, "Z", "trim", (.05, .05, .05), 10)
    v.rod((.80, -2.6, .72), (.72, 2.4, .70), .030, "matte", (.62, .48, .28), 7); v.rod((-.80, -2.2, .74), (-.74, 2.2, .72), .024, "matte", (.62, .48, .28), 7); v.rod((0, -4.1, 1.30), (0, -4.1, 2.35), .022, "metal", (.7, .7, .7), 7); v.quad([(0, -4.08, 1.95), (0, -3.50, 1.90), (0, -3.50, 2.28), (0, -4.08, 2.33)], "cloth", (.85, .12, .05)); v.quad([(0, -4.08, 2.33), (0, -3.50, 2.28), (0, -3.50, 1.90), (0, -4.08, 1.95)], "cloth", (.85, .12, .05)); v.save()
def jetski():
    """Water scooter. Height 0 is the waterline."""
    v = Veh("jetski", ground=None, dust=0.); st = [(-1.62, .06, .34, .52), (-1.35, .28, .02, .56), (-.8, .46, -.20, .52), (0, .56, -.26, .46), (.9, .58, -.26, .42), (1.55, .54, -.22, .40)]
    hull(v, st, 9, "paint", [(0, (.06, .06, .07)), (.60, (.95, .95, .95))], (.10, .10, .11), .30, .03)
    v.box((0, 1.53, .10), (1.04, .05, .56), "matte", (.07, .07, .08), .02); v.box((0, .95, .36), (1.02, 1.15, .07), "cloth", (.07, .07, .08), .02)
    bm = bmesh.new(); S_ = [(-1.50, .10, .50, .56), (-1.15, .30, .50, .80), (-.70, .36, .48, 1.00), (-.42, .30, .48, 1.06), (-.15, .20, .46, .84)]; rows = []
    for y, w, lo, hi in dense(S_, 16): rows.append([bm.verts.new((math.cos(a) * w * (1.15 - .25 * math.sin(a)), y, lo + math.sin(a) * (hi - lo))) for a in np.linspace(0, math.pi, 13)])
    for a, b in zip(rows, rows[1:]):
        for i in range(12): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bm.faces.new(rows[-1]); v.mesh(bm, "paint", (.95, .95, .95), angle=60)
    v.prism([(-.25, .44), (-.10, .82), (.35, .76), (.80, .84), (1.25, .92), (1.32, .60), (1.30, .40), (-.2, .40)], .34, "cloth", (.05, .05, .055), wtop=.24, bevel=.05); v.box((0, .98, .90), (.26, .10, .10), "trim", (.8, .12, .05), .03)
    for x in (-1, 1): v.box((x * .30, -.95, .72), (.05, .55, .10), "paint", (.95, .35, .05), .02, (0, x * -.5, 0)); v.rod((x * .06, -.42, 1.10), (x * .38, -.30, 1.16), .017, "trim", (.04, .04, .045), 8); v.cyl((x * .36, -.31, 1.155), .025, .13, "X", "trim", (.03, .03, .03), 10); v.box((x * .24, -.86, 1.03), (.16, .06, .10), "trim", (.05, .05, .06), .03)
    v.prism([(-.86, .96), (-.62, 1.22), (-.60, 1.20), (-.78, .94)], .42, "glass", GL, bevel=.005); v.box((0, -.44, 1.10), (.18, .20, .07), "trim", (.05, .05, .055), .03); v.save()
def surf():
    """Surfboard. Height 0 is the waterline."""
    v = Veh("surf", ground=None, dust=0., ao=False); bm = bmesh.new(); rows = []
    for u in np.linspace(0, 1, 34):
        y = -1.15 + 2.3 * u; w = max(.012, .285 * (math.sin(math.pi * min(1, u * .93 + .02)) ** .62) * (1 if u < .75 else 1 - (u - .75) * .55)); z = .035 + .20 * max(0, .32 - u) ** 2 * 6 + .04 * max(0, u - .8) * 2; t = .034 * math.sin(math.pi * min(1, u * .9 + .06)) ** .5
        rows.append([bm.verts.new((math.cos(a) * w, y, z + math.sin(a) * t)) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)])
    top, bot = bmesh.new(), None
    for a, b in zip(rows, rows[1:]):
        for i in range(20): bm.faces.new((a[i], a[(i + 1) % 20], b[(i + 1) % 20], b[i]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); v.mesh(bm, "paint", (.96, .95, .90), angle=70)
    for x, w, c in ((0, .012, (.35, .20, .10)), (-.09, .05, (.95, .35, .05)), (.09, .05, (.02, .38, .42))): v.box((x, .12, .0705), (w, 1.5, .003), "paint", c, 0)
    v.box((0, .78, .078), (.30, .34, .010), "cloth", (.05, .05, .055), .004)
    for x, y in ((0, 1.0), (-.14, .82), (.14, .82)): v.prism([(y - .06, .02), (y + .05, .02), (y + .10, -.12), (y + .05, -.12)], .010, "trim", (.05, .05, .06), x=x, bevel=.002)
    v.save()
def canopy(v, y0, y1, w, z, rise, mat, col, n=10, t=.05):
    bm = bmesh.new(); A = [(math.sin(a) * w, z + math.cos(a) * rise) for a in np.linspace(-math.pi / 2, math.pi / 2, n + 1)]; P = [[bm.verts.new((x, y, h + d)) for x, h in A] for y, d in ((y0, 0), (y1, 0), (y1, -t), (y0, -t))]
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)):
        for i in range(n): bm.faces.new((P[a][i], P[a][i + 1], P[b][i + 1], P[b][i]))
    v.mesh(bm, mat, col, angle=50)
def ferry():
    """Small passenger launch like those that carry visitors to an island memorial. Height 0 is the waterline."""
    v = Veh("ferry", ground=None, dust=.3); st = [(-8.6, .15, 1.0, 2.35), (-7.4, 1.05, .1, 2.10), (-5.2, 1.95, -.5, 1.80), (-2, 2.35, -.75, 1.60), (2.5, 2.40, -.75, 1.55), (6.2, 2.20, -.60, 1.60), (7.8, 1.95, -.35, 1.65)]; W = (.94, .94, .92); B = (.04, .20, .42)
    L = hull(v, st, 12, "paint", [(0, (.32, .06, .05)), (.38, B), (.66, W), (.80, (.92, .42, .05)), (.86, W)], (.80, .82, .80), .55, .07); v.box((0, 7.75, .85), (4.0, .10, 1.7), "matte", W, .03)
    for y in np.arange(-4.6, 6.4, 1.56):
        w = beam(L, y)[0] - .14
        for x in (-1, 1): v.rod((x * w, y, 1.4), (x * w, y, 3.05), .035, "metal", (.86, .87, .88), 8)
    for z in (2.0, 2.3):
        for x in (-1, 1):
            q = [(x * (beam(L, y)[0] - .14), y, z) for y in np.arange(-4.6, 6.4, 1.56)]
            for a, b in zip(q, q[1:]): v.rod(a, b, .020, "metal", (.86, .87, .88), 6)
    canopy(v, -5.3, 7.0, 2.45, 3.02, .42, "matte", (.95, .95, .93)); canopy(v, -5.4, -5.15, 2.52, 3.02, .46, "matte", (.92, .42, .05), t=.16); canopy(v, 6.9, 7.1, 2.52, 3.02, .46, "matte", (.92, .42, .05), t=.16)
    for y in np.arange(-3.0, 6.3, 1.05):
        for x in (-1, 1): v.box((x * 1.18, y, .98), (1.55, .42, .06), "trim", (.10, .32, .55), .02); v.box((x * 1.18, y + .22, 1.26), (1.55, .05, .52), "trim", (.10, .32, .55), .02); v.box((x * 1.18, y, .75), (1.3, .08, .42), "metal", (.6, .6, .62), .01)
    v.box((0, -5.05, 1.25), (1.7, .55, 1.0), "matte", W, .05); v.box((0, -4.78, 1.78), (1.3, .24, .10), "trim", (.06, .06, .07), .02)
    bm = bmesh.new(); bmesh.ops.create_circle(bm, segments=18, radius=.30); bm.transform(Matrix.Translation((0, -4.62, 1.72)) @ Matrix.Rotation(1.2, 4, "X")); pts = [q.co.copy() for q in bm.verts]; bm.free()
    for a, b in zip(pts, pts[1:] + pts[:1]): v.rod(a, b, .02, "matte", (.35, .20, .10), 6)
    for i in (0, 6, 12): v.rod(pts[i], (0, -4.62, 1.72), .014, "metal", (.8, .8, .8), 6)
    v.quad([(-1.55, -5.32, 1.9), (1.55, -5.32, 1.9), (1.5, -5.18, 3.0), (-1.5, -5.18, 3.0)], "glass", GL); v.quad([(-1.5, -5.18, 3.0), (1.5, -5.18, 3.0), (1.55, -5.32, 1.9), (-1.55, -5.32, 1.9)], "glass", GL)
    for x in (-1, 1):
        for y in (-3.4, .2, 3.8):
            w, lo, hi = beam(L, y); q = [Vector((x * (w + .05), y + math.cos(a) * .30, 1.02 + math.sin(a) * .30)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]]
            for i, (a, b) in enumerate(zip(q, q[1:] + q[:1])): v.rod(a, b, .075, "matte", (.95, .32, .04) if i % 3 else W, 8)
    v.rod((0, -5.0, 3.4), (0, -5.0, 5.0), .035, "metal", (.86, .87, .88), 8)
    for k, c in enumerate(((.95, .40, .04), (.95, .95, .93), (.03, .30, .08))):
        z = 4.78 - k * .16; v.quad([(0, -4.97, z), (0, -4.25, z), (0, -4.25, z + .16), (0, -4.97, z + .16)], "cloth", c); v.quad([(0, -4.97, z + .16), (0, -4.25, z + .16), (0, -4.25, z), (0, -4.97, z)], "cloth", c)
    v.save()
def houseboat():
    """Kerala kettuvallam: a long wooden barge under a woven roof. Height 0 is the waterline."""
    v = Veh("houseboat", ground=None, dust=.3); st = [(-10.4, .12, 1.9, 3.0), (-9.2, .75, .7, 2.1), (-7.0, 1.70, -.1, 1.45), (-3.5, 2.20, -.45, 1.10), (2.5, 2.25, -.45, 1.08), (6.6, 1.85, -.2, 1.30), (8.8, .80, .55, 1.95), (9.8, .15, 1.5, 2.7)]; D = (.10, .065, .045); C = (.60, .44, .24)
    L = hull(v, st, 11, "matte", [(0, D), (.80, (.16, .10, .06))], (.34, .22, .13), .62, .07)
    for y0, y1, w, z, r in ((-3.0, 5.6, 2.35, 2.25, 1.35), (-6.4, -2.7, 2.0, 2.55, .85)):
        canopy(v, y0, y1, w, z, r, "matte", C, 14, .09)
        for y in np.arange(y0, y1 + .01, .62): canopy(v, y - .035, y + .035, w + .035, z, r + .035, "matte", (.42, .28, .14), 14, .05)
    for x in (-1, 1):
        for y in (-6.2, -4.5, -2.9): v.rod((x * 1.75, y, .9), (x * 1.9, y, 2.62), .05, "matte", (.38, .22, .12), 8)
        v.box((x * 2.12, 1.3, 1.62), (.07, 8.4, 1.35), "matte", (.66, .50, .29), .01)
        for y in (-1.6, .7, 3.0): v.box((x * 2.17, y, 1.75), (.05, 1.1, .78), "glass", GL, .01); v.box((x * 2.18, y, 1.33), (.09, 1.3, .07), "matte", (.38, .22, .12), .01); v.box((x * 2.18, y, 2.17), (.09, 1.3, .07), "matte", (.38, .22, .12), .01)
        for y in np.arange(-6.2, -2.8, .28): v.rod((x * 1.78, y, 1.25), (x * 1.80, y, 1.72), .016, "matte", (.45, .28, .15), 6)
        v.rod((x * 1.80, -6.2, 1.74), (x * 1.80, -2.9, 1.74), .035, "matte", (.38, .22, .12), 8)
    for y in (-3.0, 5.55): v.box((0, y, 2.0), (4.2, .07, 2.6), "matte", (.62, .46, .26), .01)
    v.box((0, -3.05, 1.75), (.90, .05, 1.9), "matte", (.32, .18, .10), .01)
    for x in (-1, 1): v.box((x * 1.1, -4.4, .92), (.70, 1.9, .16), "cloth", (.62, .10, .08), .05); v.box((x * 1.42, -4.4, 1.22), (.14, 1.9, .5), "cloth", (.62, .10, .08), .05)
    v.box((0, -4.5, 1.0), (.55, .80, .06), "matte", (.40, .24, .12), .02); v.rod((0, -4.5, .65), (0, -4.5, 1.0), .04, "matte", (.40, .24, .12), 8); v.box((0, -7.0, 1.1), (.60, .55, .10), "matte", (.40, .24, .12), .03); v.rod((0, -7.35, .7), (0, -7.55, 1.55), .03, "metal", (.7, .7, .72), 8)
    bm = bmesh.new(); bmesh.ops.create_circle(bm, segments=16, radius=.30); bm.transform(Matrix.Translation((0, -7.55, 1.55)) @ Matrix.Rotation(1.3, 4, "X")); pts = [q.co.copy() for q in bm.verts]; bm.free()
    for a, b in zip(pts, pts[1:] + pts[:1]): v.rod(a, b, .02, "matte", (.35, .20, .10), 6)
    for x in np.arange(-1.4, 1.5, .7): v.cyl((x, -6.42, 2.95 + .25 * math.cos(x)), .07, .12, "Z", "lamp", (1, .85, .55), 10)
    v.save()

def scooter():
    v = Veh("scooter"); P = (1, 1, 1)
    v.prism([(.02, .34), (.62, .30), (.92, .52), (.90, .72), (.25, .74), (.10, .60)], .34, "paint", P, wtop=.24, bevel=.07, seg=4); v.box((0, -.18, .31), (.32, .50, .07), "matte", BLK, .02); v.prism([(-.44, .30), (-.36, .30), (-.46, .92), (-.55, .90)], .40, "paint", P, bevel=.05, seg=3); v.prism([(-.80, .40), (-.62, .54), (-.44, .42), (-.48, .36), (-.62, .46), (-.76, .36)], .15, "paint", P, bevel=.02)
    v.box((0, .48, .79), (.27, .72, .11), "matte", BLK, .05, seg=3); v.rod((0, -.62, .30), (0, -.48, .98), .03, "metal", CH); v.rod((-.33, -.40, 1.02), (.33, -.40, 1.02), .016, "matte", BLK); v.box((0, -.50, .99), (.22, .16, .16), "paint", P, .05, seg=3); v.cyl((0, -.585, .99), .065, .02, "Y", "lamp", (1, .97, .9)); v.box((0, .92, .66), (.14, .04, .07), "tail", (.7, .02, .02), .01)
    for x in (-.30, .30): v.rod((x, -.42, 1.02), (x * 1.2, -.46, 1.20), .008, "metal", CH, 6); v.cyl((x * 1.22, -.46, 1.22), .05, .015, "Y", "matte", BLK, 12)
    v.rod((.16, .35, .28), (.17, .95, .36), .035, "metal", CH); v.rod((-.16, .10, .30), (-.24, .22, .02), .012, "metal", CH); v.wheel("wheel_f", (0, -.62, .23), .23, .09); v.wheel("wheel_r", (0, .62, .23), .23, .10); v.save()

bpy.ops.wm.read_factory_settings(use_empty=True); ALL = {f.__name__: f for f in (auto, car, sport, bus, scooter, bike, plane, airliner, chute, arch, boat, jetski, surf, ferry, houseboat)}
if __name__ == "__main__":
    for k in sys.argv[2:] or ALL: ALL[k]()
