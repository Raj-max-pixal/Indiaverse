"""Models vehicles in Blender (python module `bpy`) and writes compact GLBs. Front = +Z in Godot.
usage: python build_vehicles.py <out dir>"""
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Matrix
from glb import Glb
OUT = sys.argv[1]
MATS = {"paint": (.35, .1), "matte": (.85, 0), "metal": (.3, .8), "glass": (.06, .3), "lamp": (.2, 0), "tail": (.3, 0), "signs": (.6, 0)}

class Veh:
    def __init__(s, name): s.name = name; s.parts = {}; s.nodes = {"body": Vector()}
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
    def wheel(s, name, c, r, w, hub=(.55, .56, .58), spokes=False):
        s.nodes[name] = Vector(c); s.cyl(c, r, w, "X", "matte", (.045, .045, .05), 26, bevel=.035 * r / .3, node=name)
        s.cyl(c, r * .62, w * 1.03, "X", "metal", hub, 20, bevel=.01, node=name); s.cyl(c, r * .2, w * 1.12, "X", "matte", (.12, .12, .13), 10, node=name)
        for i in range(5): a = i * 1.2566; s.cyl((c[0], c[1] + math.cos(a) * r * .4, c[2] + math.sin(a) * r * .4), r * .1, w * 1.05, "X", "matte", (.08, .08, .09), 8, node=name)
    def save(s):
        G = Glb(); ids = {k: G.material(k, rough=v[0], metal=v[1], double=k in ("glass", "signs")) for k, v in MATS.items()}; root = []; tris = 0
        for node, ms in s.parts.items():
            pr = []
            for m, l in ms.items():
                a = [np.vstack([x[i] for x in l]) for i in range(4)]; key = np.round(np.hstack(a), 4); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); tris += len(inv) // 3
                pr.append(G.primitive(a[0][ix], a[1][ix], a[2][ix], a[3][ix], inv, ids[m]))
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

def car():
    v = Veh("car"); P = (1, 1, 1); r = .31; ax = (-1.22, 1.20); cw = [cutter((x, y, r), r * 1.17, .52) for x in (-.80, .80) for y in ax]
    def sec(w, lo, hi, tuck=.06): return [(w - .10, lo), (w - .01, lo + .10), (w, (lo + hi) / 2), (w - .02, hi - .10), (w - tuck - .05, hi)]
    v.mesh(loft([(-1.92, sec(.62, .34, .66)), (-1.84, sec(.74, .24, .76)), (-1.55, sec(.82, .20, .87)), (-.85, sec(.84, .20, .96)), (0, sec(.85, .20, .97)), (.95, sec(.85, .20, .98)), (1.55, sec(.83, .22, .97)), (1.82, sec(.76, .28, .92)), (1.88, sec(.66, .36, .84))]), "paint", P, sub=2, cut=cw, angle=50)
    cab = lambda g: [(-.98, [(.62 + g, .90), (.60 + g, .93)]), (-.35, [(.72 + g, .92), (.56 + g, 1.38 + g)]), (-.05, [(.74 + g, .92), (.57 + g, 1.45 + g)]), (.80, [(.74 + g, .92), (.57 + g, 1.45 + g)]), (1.35, [(.72 + g, .92), (.55 + g, 1.36 + g)]), (1.72, [(.64 + g, .90), (.60 + g, .96)])]
    v.mesh(loft(cab(0)), "glass", GL, bevel=.03, angle=30)
    v.mesh(loft([(-.36, [(.50, 1.38), (.44, 1.41)]), (-.05, [(.585, 1.44), (.50, 1.50)]), (.80, [(.585, 1.44), (.50, 1.50)]), (1.40, [(.57, 1.36), (.48, 1.41)])]), "paint", P, bevel=.02)
    for x in (-1, 1):
        for a, b, w in (((.655, -.95, .93), (.575, -.33, 1.40), .035), ((.752, .30, .93), (.585, .30, 1.45), .035), ((.752, 1.02, .93), (.58, .98, 1.44), .045), ((.665, 1.66, .95), (.565, 1.34, 1.38), .05), ((.575, -.33, 1.41), (.585, 1.34, 1.40), .025)): v.rod((x * a[0], a[1], a[2]), (x * b[0], b[1], b[2]), w, "paint" if w != .035 or a[1] < 0 else "matte", P if w != .035 or a[1] < 0 else BLK)
        v.box((x * .93, -.62, 1.0), (.18, .10, .13), "paint", P, .04, seg=3); v.box((x * .60, -1.86, .66), (.30, .12, .13), "lamp", (1, .97, .9), .04, (0, 0, -x * .35), seg=3); v.box((x * .70, 1.83, .76), (.18, .12, .24), "tail", (.75, .02, .02), .04, seg=3)
        for y in (.05, .82): v.box((x * .862, y, .83), (.03, .16, .03), "metal", CH, .01)
        v.box((x * .85, .0, .27), (.05, 1.7, .10), "matte", BLK, .02)
        for y in (-.42, .30, 1.02): v.box((x * .853, y, .60), (.012, .012, .56), "matte", BLK, .002)
    v.box((0, -1.925, .62), (.72, .04, .10), "matte", BLK, .015); v.box((0, -1.90, .38), (1.1, .08, .13), "matte", BLK, .03); v.box((0, 1.87, .42), (1.2, .08, .16), "matte", BLK, .03)
    v.quad([(-.25, -1.955, .43), (.25, -1.955, .43), (.25, -1.955, .54), (-.25, -1.955, .54)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048)); v.quad([(.25, 1.915, .60), (-.25, 1.915, .60), (-.25, 1.915, .71), (.25, 1.915, .71)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048))
    for n, x, y in (("wheel_fl", -.72, ax[0]), ("wheel_fr", .72, ax[0]), ("wheel_rl", -.72, ax[1]), ("wheel_rr", .72, ax[1])): v.wheel(n, (x, y, r), r, .20)
    v.save()

def bus():
    v = Veh("bus"); Rd = (.72, .035, .03); Cr = (.96, .83, .52); L = 4.7; r = .48; ax = (-2.9, 2.5); cw = [cutter((x, y, r), r * 1.18, .8) for x in (-1.15, 1.15) for y in ax]
    v.prism([(-L, .42), (L, .42), (L, 1.42), (-L, 1.42)], 2.5, "paint", Rd, bevel=.10, seg=3, cut=cw); v.box((0, 0, 1.44), (2.52, L * 2 + .02, .10), "paint", Cr, .02)
    v.prism([(-L + .05, 1.40), (L - .04, 1.40), (L - .10, 2.32), (-L + .16, 2.32)], 2.40, "glass", GL, bevel=.05); v.prism([(-L + .12, 2.28), (L - .06, 2.28), (L - .10, 2.72), (L - .5, 2.86), (-L + .6, 2.86), (-L + .14, 2.70)], 2.50, "paint", Cr, bevel=.12, seg=4)
    for x in (-1.215, 1.215):
        for y in np.linspace(-L + .95, L - .1, 8): v.box((x, y, 1.86), (.07, .13, .98), "paint", Cr, .02)
        for z in (1.62, 1.80, 1.98): v.rod((x * 1.005, -L + 1.1, z), (x * 1.005, L - .2, z), .012, "metal", CH, 6)
        v.box((x * .985, -L + .12, 1.86), (.10, .14, .98), "paint", Cr, .03); v.box((x * .985, L - .10, 1.86), (.10, .14, .98), "paint", Cr, .03); v.box((x * .72, -L - .02, .80), (.30, .08, .30), "metal", CH, .05); v.cyl((x * .72, -L - .06, .80), .11, .03, "Y", "lamp", (1, .96, .86)); v.box((x * .82, L + .01, .95), (.16, .04, .42), "tail", (.75, .02, .02), .015)
        v.rod((x, -L, 2.2), (x * 1.18, -L - .28, 2.15), .018, "matte", BLK); v.box((x * 1.2, -L - .28, 1.98), (.20, .05, .34), "matte", BLK, .03); v.box((x * 1.03, -.2, 1.02), (.02, 5.0, .07), "paint", Cr, .005)
    for y in (-3.95, 3.75): v.box((-1.245, y, 1.32), (.04, .85, 1.75), "matte", (.07, .07, .08), .02); v.rod((-1.28, y, .65), (-1.28, y, 2.1), .018, "metal", CH)
    v.box((0, -L, .52), (2.4, .22, .24), "matte", (.12, .12, .13), .05); v.box((0, L, .52), (2.4, .22, .24), "matte", (.12, .12, .13), .05); v.box((0, -L - .01, 1.10), (1.0, .04, .30), "matte", BLK, .02)
    for i in range(7): v.rod((.55, L + .10, .75 + i * .30), (.95, L + .10, .75 + i * .30), .015, "metal", (.2, .2, .22), 6)
    for x in (.55, .95): v.rod((x, L + .10, .6), (x, L + .10, 2.95), .018, "metal", (.2, .2, .22), 6)
    v.box((0, .4, 2.98), (2.0, 5.2, .03), "matte", (.16, .16, .17), .005)
    for y in np.linspace(-2.1, 2.9, 6):
        for x in (-1, 1): v.rod((x, y, 2.86), (x, y, 3.12), .014, "matte", BLK, 6)
    for x in (-1, 1): v.rod((x, -2.2, 3.12), (x, 3.0, 3.12), .016, "matte", BLK, 6)
    v.box((0, -L - .0, 2.50), (1.7, .12, .36), "matte", BLK, .03); v.quad([(-.8, -L - .065, 2.36), (.8, -L - .065, 2.36), (.8, -L - .065, 2.64), (-.8, -L - .065, 2.64)], "signs", (1, 1, 1), (1552, 1792, 2048, 1920)); v.quad([(.3, L + .015, 2.42), (-1.0, L + .015, 2.42), (-1.0, L + .015, 2.66), (.3, L + .015, 2.66)], "signs", (1, 1, 1), (1552, 1792, 2048, 1920))
    v.quad([(-.3, -L - .115, .45), (.3, -L - .115, .45), (.3, -L - .115, .59), (-.3, -L - .115, .59)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048)); v.quad([(.3, L + .115, .45), (-.3, L + .115, .45), (-.3, L + .115, .59), (.3, L + .115, .59)], "signs", (1, 1, 1), (1552, 1920, 2048, 2048))
    for n, x, y in (("wheel_fl", -1.05, ax[0]), ("wheel_fr", 1.05, ax[0]), ("wheel_rl", -1.05, ax[1]), ("wheel_rr", 1.05, ax[1])): v.wheel(n, (x, y, r), r, .30, (.5, .1, .08))
    v.save()

def scooter():
    v = Veh("scooter"); P = (1, 1, 1)
    v.prism([(.02, .34), (.62, .30), (.92, .52), (.90, .72), (.25, .74), (.10, .60)], .34, "paint", P, wtop=.24, bevel=.07, seg=4); v.box((0, -.18, .31), (.32, .50, .07), "matte", BLK, .02); v.prism([(-.44, .30), (-.36, .30), (-.46, .92), (-.55, .90)], .40, "paint", P, bevel=.05, seg=3); v.prism([(-.80, .40), (-.62, .54), (-.44, .42), (-.48, .36), (-.62, .46), (-.76, .36)], .15, "paint", P, bevel=.02)
    v.box((0, .48, .79), (.27, .72, .11), "matte", BLK, .05, seg=3); v.rod((0, -.62, .30), (0, -.48, .98), .03, "metal", CH); v.rod((-.33, -.40, 1.02), (.33, -.40, 1.02), .016, "matte", BLK); v.box((0, -.50, .99), (.22, .16, .16), "paint", P, .05, seg=3); v.cyl((0, -.585, .99), .065, .02, "Y", "lamp", (1, .97, .9)); v.box((0, .92, .66), (.14, .04, .07), "tail", (.7, .02, .02), .01)
    for x in (-.30, .30): v.rod((x, -.42, 1.02), (x * 1.2, -.46, 1.20), .008, "metal", CH, 6); v.cyl((x * 1.22, -.46, 1.22), .05, .015, "Y", "matte", BLK, 12)
    v.rod((.16, .35, .28), (.17, .95, .36), .035, "metal", CH); v.rod((-.16, .10, .30), (-.24, .22, .02), .012, "metal", CH); v.wheel("wheel_f", (0, -.62, .23), .23, .09); v.wheel("wheel_r", (0, .62, .23), .23, .10); v.save()

bpy.ops.wm.read_factory_settings(use_empty=True); auto(); car(); bus(); scooter()
