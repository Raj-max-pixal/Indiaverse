"""The picture sheet of everything that shops sell: shelves, counters and heaps, modelled here and rendered with Blender's Cycles.
usage: python build_shops.py <work dir> <fonts dir> <out dir> [cells...]     needs: pip install bpy pillow numpy
All goods, labels and names are invented here; no outside pictures are used."""
import sys, os, math, random, bpy
from PIL import Image, ImageDraw, ImageFont, ImageFilter
WORK, FONTS, OUT = sys.argv[1:4]; ONLY = sys.argv[4:]; os.makedirs(WORK, exist_ok=True)
R = random.Random(5); WORDS = "NILA MALAR KURUVI AAVI PONNI TARA OLI SURI VAYAL MINNAL KANI THEN MUTHU ANBU PALAM MAGIC GOLD FRESH TWIST RIVA ZUMI KESARI CRISPO BINDU DAILY VEDA NALAM MOTI".split()
def font(s): f = ImageFont.truetype(f"{FONTS}/BalooThambi2.ttf", s); f.set_variation_by_axes([800]); return f
def hsv(h, s, v):
    import colorsys; return colorsys.hsv_to_rgb(h % 1, s, v)
def c8(c): return tuple(int(max(0, min(1, x)) * 255) for x in c)
# --- labels: 8 x 8 packet fronts; row 0-3 packets, 4 medicine, 5 book covers, 6 posters and screens, 7 cloth
def labels():
    S = 256; A = Image.new("RGB", (S * 8, S * 8)); r = random.Random(11)
    for j in range(8):
        for i in range(8):
            im = Image.new("RGB", (S, S)); d = ImageDraw.Draw(im); h = (i * .137 + j * .31) % 1; w = WORDS[(i + j * 8) % len(WORDS)]
            if j < 4:
                a, b = c8(hsv(h, .82, .72)), c8(hsv(h + .5 * (i % 2) + .09, .70, .82)); d.rectangle([0, 0, S, S], fill=a); k = (i + j) % 4
                if k == 0: d.ellipse([40, 90, 216, 266], fill=b); d.ellipse([90, 140, 166, 216], fill=c8(hsv(h + .1, .5, .55)))
                elif k == 1: d.polygon([(0, 170), (S, 110), (S, S), (0, S)], fill=b); [d.ellipse([20 + q * 58, 170, 66 + q * 58, 216], fill=c8(hsv(.08, .7, .65))) for q in range(4)]
                elif k == 2: d.rectangle([0, 150, S, 200], fill=b); d.rectangle([0, 225, S, S], fill=(250, 245, 230))
                else: [d.polygon([(128, 180), (128 + 160 * math.cos(q * .52), 180 + 160 * math.sin(q * .52)), (128 + 160 * math.cos(q * .52 + .26), 180 + 160 * math.sin(q * .52 + .26))], fill=b) for q in range(12)]; d.ellipse([84, 136, 172, 224], fill=(250, 240, 210))
                d.rounded_rectangle([14, 26, 242, 104], 26, fill=(252, 250, 240) if i % 3 else (250, 215, 40)); f = font(62); q = d.textbbox((0, 0), w, font=f); s = min(62, int(62 * 206 / (q[2] - q[0]))); d.text((128, 64), w, font=font(s), fill=a if i % 3 else (150, 20, 20), anchor="mm")
            elif j == 4:
                a = c8(hsv(h, .8, .72)); d.rectangle([0, 0, S, S], fill=(246, 247, 248)); d.rectangle([0, 0, S, 56 if i % 2 else 90], fill=a); d.rectangle([0, 206, S, S], fill=c8(hsv(h + .3, .5, .85))); d.text((128, 140), w[:5].lower() + ["in", "ol", "ex", "um"][i % 4], font=font(54), fill=(30, 40, 70), anchor="mm"); d.rectangle([40, 176, 216, 184], fill=(150, 155, 165))
            elif j == 5:
                a = c8(hsv(h, .55, .75)); d.rectangle([0, 0, S, S], fill=a); d.ellipse([60, 90, 200, 230], fill=c8(hsv(h + .45, .5, .9))); d.polygon([(0, S), (90, 150), (170, S)], fill=c8(hsv(h + .1, .7, .4))); d.text((128, 48), w, font=font(56), fill=(255, 250, 230), anchor="mm")
            elif j == 6:      # screens, food pictures
                if i < 4:
                    for y in range(S): d.line([(0, y), (S, y)], fill=c8(hsv(.55 + .1 * i + y / S * .3, .75, .35 + .65 * y / S)))
                    d.polygon([(0, 230), (60, 130), (120, 200), (180, 110), (S, 220), (S, S), (0, S)], fill=c8(hsv(.3 + .1 * i, .6, .35))); d.ellipse([170, 30, 214, 74], fill=(255, 240, 190))
                else:
                    d.rectangle([0, 0, S, S], fill=[(140, 20, 16), (20, 70, 40), (235, 170, 30), (60, 26, 14)][i - 4])
                    if i == 4: d.ellipse([28, 28, 228, 228], fill=(214, 150, 70)); d.ellipse([44, 44, 212, 212], fill=(238, 190, 80)); [d.ellipse([x, y, x + 34, y + 34], fill=(180, 40, 26)) for x, y in [(70, 70), (140, 60), (100, 120), (160, 130), (80, 160), (130, 175)]]
                    elif i == 5: d.ellipse([20, 40, 236, 236], fill=(225, 228, 230)); d.ellipse([70, 80, 190, 200], fill=(250, 248, 238)); [d.ellipse([x, y, x + 40, y + 40], fill=q) for x, y, q in [(40, 90, (190, 90, 20)), (100, 46, (60, 130, 40)), (166, 80, (220, 170, 40)), (170, 150, (170, 40, 20)), (60, 160, (240, 235, 220))]]
                    elif i == 6: d.pieslice([40, 40, 216, 190], 180, 360, fill=(196, 112, 40)); d.rectangle([36, 118, 220, 138], fill=(80, 160, 40)); d.rectangle([40, 138, 216, 164], fill=(100, 46, 24)); d.rounded_rectangle([40, 166, 216, 206], 18, fill=(206, 126, 50))
                    else: d.polygon([(80, 110), (176, 110), (128, 240)], fill=(214, 150, 80)); [d.ellipse([x, y, x + 76, y + 76], fill=q) for x, y, q in [(60, 50, (240, 150, 170)), (120, 50, (250, 240, 210)), (90, 14, (120, 70, 40))]]
            else:              # cloth: saree borders, checks, prints
                a, b = c8(hsv(h * 1.7, .8, .62)), c8(hsv(.12, .75, .85)); d.rectangle([0, 0, S, S], fill=a)
                if i % 4 == 0: d.rectangle([0, 190, S, 236], fill=b); [d.polygon([(q * 32, 190), (q * 32 + 16, 160), (q * 32 + 32, 190)], fill=b) for q in range(8)]
                elif i % 4 == 1: [d.rectangle([q * 32, 0, q * 32 + 8, S], fill=c8(hsv(h + .5, .3, .9))) for q in range(8)]; [d.rectangle([0, q * 32, S, q * 32 + 5], fill=c8(hsv(h + .5, .3, .8))) for q in range(8)]
                elif i % 4 == 2: [d.ellipse([q % 8 * 32 + (q // 8 % 2) * 16, q // 8 * 32 + 6, q % 8 * 32 + (q // 8 % 2) * 16 + 14, q // 8 * 32 + 20], fill=b) for q in range(64)]
                else: d.rectangle([0, 0, 44, S], fill=b); d.rectangle([58, 0, 66, S], fill=b)
            A.paste(im, (i * S, j * S))
    A.save(f"{WORK}/labels.png")
labels()
# --- a small modeller: everything of one material is one mesh
class Scene:
    def __init__(s): s.m = {}
    def g(s, mat): return s.m.setdefault(mat, ([], [], [], []))      # points, faces, smooth, uv per corner
    def poly(s, mat, pts, faces, smooth=False, uv=None):
        v, f, sm, u = s.g(mat); k = len(v); v += pts
        for i, q in enumerate(faces): f.append([k + x for x in q]); sm.append(smooth); u += uv[i] if uv else [(0, 0)] * len(q)
    def box(s, x, y, z, w, d, h, mat, rot=0., lab=None, tilt=0.):      # x middle, y front, z foot
        ca, sa = math.cos(rot), math.sin(rot); P = []
        for a, b, c in [(-1, 0, 0), (1, 0, 0), (1, 0, 1), (-1, 0, 1), (-1, 1, 0), (1, 1, 0), (1, 1, 1), (-1, 1, 1)]:
            px, py, pz = a * w / 2, b * d, c * h; py += pz * tilt; P.append((x + px * ca - (py - d / 2) * sa, y + d / 2 + px * sa + (py - d / 2) * ca, z + pz))
        F = [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
        if lab is None: s.poly(mat, P, F)
        else:
            i, j = lab; e = .004; u0, u1, v0, v1 = i / 8 + e, (i + 1) / 8 - e, 1 - (j + 1) / 8 + e, 1 - j / 8 - e; q = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]; n = [(u0 + .004, v1 - .008)] * 4
            s.poly("label", P, F, False, [q, q, n, n, n, n])
    def lathe(s, x, y, z, prof, mat, seg=14, sx=1., sy=1., lab=None, a0=0.):
        P = []; F = []; U = []
        for r_, h in prof: P += [(x + math.cos(a0 + 2 * math.pi * k / seg) * r_ * sx, y + math.sin(a0 + 2 * math.pi * k / seg) * r_ * sy, z + h) for k in range(seg)]
        n = len(prof)
        for i in range(n - 1):
            for k in range(seg):
                F.append([i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k])
                if lab: a, b = lab; h0, h1 = prof[i][1] / prof[-1][1], prof[i + 1][1] / prof[-1][1]; q = lambda t, h: (a / 8 + .004 + .117 * ((t * 2) % 1.0001), 1 - (b + 1) / 8 + .004 + .117 * h); U.append([q(k / seg, h0), q((k + 1) / seg, h0), q((k + 1) / seg, h1), q(k / seg, h1)])
        s.poly("label" if lab else mat, P, F, True, U if lab else None)
    def cyl(s, x, y, z, r_, h, mat, seg=14, lab=None, cap=None):
        s.lathe(x, y, z, [(r_, 0), (r_, h)], mat, seg, lab=lab); s.poly(cap or mat if not lab else cap or "white", [(x + math.cos(2 * math.pi * k / seg) * r_, y + math.sin(2 * math.pi * k / seg) * r_, z + h) for k in range(seg)], [list(range(seg))])
    def ball(s, x, y, z, r_, mat, sx=1., sy=1., sz=1., seg=12, rx=0.):
        n = 7; P = []; F = []
        for i in range(n + 1):
            t = math.pi * i / n
            for k in range(seg):
                a = 2 * math.pi * k / seg; px, py, pz = math.cos(a) * math.sin(t) * r_ * sx, math.sin(a) * math.sin(t) * r_ * sy, -math.cos(t) * r_ * sz; P.append((x + px * math.cos(rx) - pz * math.sin(rx), y + py, z + px * math.sin(rx) + pz * math.cos(rx)))
        for i in range(n):
            for k in range(seg): F.append([i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k])
        s.poly(mat, P, F, True)
    def tube(s, pts, r_, mat, seg=6):
        from mathutils import Vector
        P = []; F = []; n = len(pts); V = [Vector(p) for p in pts]
        for i, p in enumerate(V):
            d = (V[min(i + 1, n - 1)] - V[max(i - 1, 0)]).normalized(); a = d.cross(Vector((0, 1, .01))).normalized() if abs(d.y) < .9 else Vector((1, 0, 0)); b = d.cross(a); P += [tuple(p + (a * math.cos(2 * math.pi * k / seg) + b * math.sin(2 * math.pi * k / seg)) * r_) for k in range(seg)]
        for i in range(n - 1):
            for k in range(seg): F.append([i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k])
        s.poly(mat, P, F, True)
    def ring(s, x, y, z, r_, t, mat, n=28): s.tube([(x + math.cos(2 * math.pi * k / n) * r_, y, z + math.sin(2 * math.pi * k / n) * r_) for k in range(n + 1)], t, mat, 6)
    def text(s, t, x, y, z, size, mat):
        cu = bpy.data.curves.new("t", "FONT"); cu.body = t; cu.size = size; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.font = s.fnt(); o = bpy.data.objects.new("t", cu); o.location = (x, y, z); o.rotation_euler = (math.pi / 2, 0, 0); bpy.context.scene.collection.objects.link(o); cu.materials.append(material(mat))
    def fnt(s): return bpy.data.fonts.load(f"{FONTS}/BalooThambi2.ttf", check_existing=True)
MAT = {"white": (.88, .88, .86), "wood": (.36, .20, .10), "woodl": (.58, .38, .20), "dark": (.05, .05, .06), "steel": (.80, .80, .82, .22, 1.), "gold": (1., .68, .20, .22, 1.), "brass": (.85, .58, .22, .25, 1.), "wall": (.80, .74, .60), "tilew": (.86, .89, .90, .18, 0.), "red": (.62, .05, .04), "velvet": (.30, .01, .03), "glass": (.7, .85, .85, .04, 0., .25), "led": (1, .97, .88, 1, 0, 1, 6.), "black": (.02, .02, .025, .2, 0.), "rubber": (.03, .03, .032, .7, 0.), "skin": (.86, .72, .60), "paper": (.92, .90, .84)}
def material(n):
    k = str(n); m = bpy.data.materials.get(k)
    if m: return m
    m = bpy.data.materials.new(k); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    if n == "label": t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{WORK}/labels.png", check_existing=True); m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .4; return m
    q = MAT[n] if isinstance(n, str) else n; b.inputs["Base Color"].default_value = (q[0], q[1], q[2], 1); b.inputs["Roughness"].default_value = q[3] if len(q) > 3 else .55; b.inputs["Metallic"].default_value = q[4] if len(q) > 4 else 0
    if len(q) > 5: b.inputs["Alpha"].default_value = q[5]
    if len(q) > 6: b.inputs["Emission Color"].default_value = (q[0], q[1], q[2], 1); b.inputs["Emission Strength"].default_value = q[6]
    return m
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 14; s.cycles.use_denoising = True; s.cycles.max_bounces = 3; s.render.threads_mode = "FIXED"; s.render.threads = 2; s.view_settings.view_transform = "Standard"; s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True
def render(S, name, w, h, W, H, top=False, bright=1.0):
    for mat, (v, f, sm, uv) in S.m.items():
        me = bpy.data.meshes.new("m"); me.from_pydata(v, [], f); me.polygons.foreach_set("use_smooth", sm); l = me.uv_layers.new(); l.data.foreach_set("uv", [c for q in uv for c in q]); me.materials.append(material(mat)); o = bpy.data.objects.new("o", me); bpy.context.scene.collection.objects.link(o)
    s = bpy.context.scene; cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = max(W, H * w / h) if w >= h else H; o = bpy.data.objects.new("c", cam); s.collection.objects.link(o); s.camera = o
    if top: o.location = (0, 0, 8)
    else: o.location = (0, -8, H / 2); o.rotation_euler = (math.pi / 2, 0, 0)
    L = bpy.data.lights.new("l", "AREA"); L.shape = "RECTANGLE"; L.size = W; L.size_y = .8; L.energy = 15 * W * bright; a = bpy.data.objects.new("l", L); s.collection.objects.link(a)
    if top: a.location = (-W * .5, W * .4, 3); a.rotation_euler = (-.2, -.25, 0); L.energy = 20 * W * W * bright; L.size_y = W * .7
    else: a.location = (0, -1.5, H + .5); a.rotation_euler = (.75, 0, 0)
    s.world.node_tree.nodes["Background"].inputs[0].default_value = (1, .97, .92, 1); s.world.node_tree.nodes["Background"].inputs[1].default_value = .32 * bright
    s.render.resolution_x = w; s.render.resolution_y = h; s.render.filepath = f"{WORK}/{name}.png"; bpy.ops.render.render(write_still=True)
W, H = 4.6, 2.7
def frame(S, wall="wall", wood="woodl", rows=(.35, .85, 1.35, 1.85, 2.3), d=.34, posts=3):
    S.box(0, .40, 0, W, .05, H, wall)
    for z in rows: S.box(0, .40 - d, z - .03, W, d, .03, wood)
    for i in range(posts + 1): S.box(-W / 2 + W * i / posts, .40 - d, 0, .04, d, H, wood)
def fill(S, z, x0, x1, make, y=.10):      # things side by side along a shelf; make(x, y, z) returns its width
    x = x0
    while x < x1: x += make(x, y, z) + .008
def lab(rows=(0, 4)): return (R.randrange(8), R.randrange(*rows))
def packets(S, z, x0, x1, hh, rows=(0, 4), wmin=.09, wmax=.17, y=.10):
    def mk(x, y, z):
        w = R.uniform(wmin, wmax); h = hh * R.uniform(.8, 1.); l = lab(rows); n = R.choice([1, 2, 2, 3])
        for i in range(n): S.box(x + w / 2 + i * (w + .004), y + R.uniform(0, .02), z, w, .14, h, "", R.uniform(-.06, .06), l)
        return n * (w + .004)
    fill(S, z, x0, x1, mk, y)
def bottles(S, z, x0, x1, hh, y=.18, cols=None):
    def mk(x, y, z):
        r_ = R.uniform(.030, .045); h = hh * R.uniform(.8, 1); c = R.choice(cols) if cols else hsv(R.random(), .7, .6) + (.15,); n = R.choice([2, 3, 4]); l = lab()
        for i in range(n): q = x + r_ + i * r_ * 2.1; S.lathe(q, y, z, [(r_, 0), (r_, h * .68), (r_ * .4, h * .84), (r_ * .4, h * .92)], c, 12); S.cyl(q, y, z + h * .2, r_ * 1.03, h * .36, "", 12, l); S.cyl(q, y, z + h * .92, r_ * .5, h * .08, hsv(c[0], .2, .9), 10)
        return n * r_ * 2.1
    fill(S, z, x0, x1, mk, y)
def jars(S, z, x0, x1, hh, y=.2, cols=((.75, .45, .16), (.85, .66, .35), (.45, .22, .10), (.9, .3, .1), (.85, .8, .6))):
    def mk(x, y, z):
        r_ = R.uniform(.085, .11); c = R.choice(cols); S.cyl(x + r_, y, z, r_ * .93, hh * .7, c, 16); S.lathe(x + r_, y, z, [(r_, 0), (r_, hh * .8), (r_ * .75, hh * .88)], "glass", 16); S.cyl(x + r_, y, z + hh * .86, r_ * .8, hh * .13, R.choice([(.75, .06, .05), (.1, .3, .65), (.9, .7, .1), (.1, .45, .2)]), 16)
        for _ in range(22): a = R.uniform(math.pi, 2 * math.pi); S.ball(x + r_ + math.cos(a) * r_ * .84, y + math.sin(a) * r_ * .84, z + R.uniform(.03, hh * .7), .022, tuple(q * R.uniform(.7, 1.25) for q in c), seg=7)
        return r_ * 2.05
    fill(S, z, x0, x1, mk, y)
def heap(S, x, y, z, w, d, h, kind, n=90):
    for _ in range(n):
        a, b = R.uniform(-1, 1), R.uniform(-1, 1); t = h * (1 - max(abs(a), abs(b)) ** 1.6) * R.uniform(.7, 1.); veg(S, x + a * w / 2, y + b * d / 2, z + t, kind)
VEG = {"tomato": (.75, .06, .03), "onion": (.50, .13, .20), "potato": (.52, .36, .18), "brinjal": (.12, .03, .15), "carrot": (.90, .32, .05), "chilli": (.12, .42, .06), "coconut": (.24, .13, .06), "orange": (.95, .42, .03), "mango": (.95, .62, .08), "apple": (.65, .05, .06), "lemon": (.95, .85, .15), "greens": (.10, .36, .06), "gourd": (.30, .55, .15), "beet": (.32, .03, .12), "cabbage": (.45, .68, .30), "laddu": (.95, .55, .08), "jamun": (.22, .07, .03), "barfi": (.95, .90, .78), "bun": (.72, .40, .14), "marigold": (.98, .45, .02), "jasmine": (.95, .95, .88), "rose": (.70, .03, .08), "fish": (.62, .66, .70, .25, .4), "rice": (.92, .90, .82), "dal": (.90, .58, .12), "dchilli": (.52, .04, .02), "chicken": (.90, .66, .55), "pine": (.62, .42, .10)}
def veg(S, x, y, z, k, big=1.):
    q = VEG[k]; v = R.uniform(.8, 1.2); c = tuple(round(min(1, e * v), 2) for e in q[:3]) + (q[3:] if len(q) > 3 else (.3 if k in ("tomato", "apple", "brinjal", "chilli") else .6,)); a = R.uniform(0, 6.3)
    def stick(L, r0, r1, dz=0.): S.tube([(x - math.cos(a) * L / 2, y - math.sin(a) * L / 2, z), (x, y, z + dz + .01), (x + math.cos(a) * L / 2, y + math.sin(a) * L / 2, z)], r0, c, 7)
    if k in ("carrot", "chilli", "dchilli"): stick(*{"carrot": (.17, .020, 0), "chilli": (.11, .009, 0), "dchilli": (.08, .008, 0)}[k])
    elif k == "greens":
        for i in range(7): b = R.uniform(0, 6.3); L = R.uniform(.05, .12); p = [(x, y, z), (x + math.cos(b) * L * .6 - math.sin(b) * .02, y + math.sin(b) * L * .6 + math.cos(b) * .02, z + .03), (x + math.cos(b) * L, y + math.sin(b) * L, z + .01), (x + math.cos(b) * L * .6 + math.sin(b) * .02, y + math.sin(b) * L * .6 - math.cos(b) * .02, z + .035)]; S.poly(tuple(e * R.uniform(.7, 1.4) for e in q[:3]), p, [[0, 1, 2, 3]])
    elif k == "fish": S.ball(x, y, z, .035, c, 3.6, 1., .7, 10, R.uniform(-.2, .2)); S.poly(c, [(x - .10, y, z), (x - .15, y, z + .035), (x - .15, y, z - .035)], [[0, 1, 2]]); S.ball(x + .10, y - .02, z + .018, .006, "black", seg=6)
    elif k in ("marigold", "rose", "jasmine"):
        r_ = {"marigold": .034, "rose": .032, "jasmine": .014}[k]; S.ball(x, y, z, r_, c, 1, 1, .8, 10); [S.ball(x + math.cos(i) * r_ * .7, y + math.sin(i) * r_ * .7, z + r_ * .3, r_ * .42, tuple(min(1, e * R.uniform(.75, 1.25)) for e in q[:3]), seg=6) for i in range(6)]
    elif k == "barfi": S.box(x, y - .03, z, .06, .06, .035, c, a * .1)
    elif k in ("rice", "dal"): S.ball(x, y, z, .009, c, 1.6 if k == "rice" else 1, 1, 1, 6)
    else: r_ = {"tomato": .036, "onion": .036, "potato": .040, "brinjal": .036, "coconut": .068, "orange": .042, "mango": .046, "apple": .042, "lemon": .024, "gourd": .035, "beet": .038, "cabbage": .085, "laddu": .034, "jamun": .028, "bun": .055, "chicken": .07, "pine": .07}[k] * big; S.ball(x, y, z, r_, c, {"brinjal": 1.6, "mango": 1.25, "potato": 1.25, "gourd": 3., "chicken": 1.3}.get(k, 1), 1, .92 if k != "bun" else .6, 12, R.uniform(-.4, .4))
def trays(S, zs, kinds, d=.5):      # sloping steps of heaps, seen from the front
    i = 0
    for r_, z in enumerate(zs):
        x = -W / 2
        while x < W / 2 - .05:
            w = W / 7; k = kinds[i % len(kinds)]; i += 1; S.box(x + w / 2, .05 + r_ * .02, z - .10, w * .96, .3, .12, (.42, .26, .12)); 
            for q in range(5): 
                for m in range(int(w / .06) * {"chilli": 4, "greens": 3, "lemon": 2, "jasmine": 3}.get(k, 1)): veg(S, x + .05 + m * .062 % (w - .06) + R.uniform(-.015, .015), .10 + q * .05, z + .02 + q * .05 + R.uniform(0, .02), k)
            x += w
        i += 2
def poster(S, x, z, w, h, l, y=.36): S.box(x, y, z, w, .02, h, "", 0, l)
def hangers(S, z, x0, x1, L, y=.12):
    S.tube([(x0, y + .1, z + .06), (x1, y + .1, z + .06)], .012, "steel"); x = x0 + .12
    while x < x1 - .08:
        l = lab((7, 8)) if R.random() < .6 else None; c = hsv(R.random(), R.uniform(.1, .75), R.uniform(.25, .9)); w = .30; yy = y + R.uniform(0, .05); p = [(x - .06, yy, z), (x + .06, yy, z), (x + w * .5, yy + .02, z - .07), (x + w * .62, yy + .04, z - .30), (x + w * .42, yy + .02, z - .32), (x + w * .40, yy, z - L), (x - w * .40, yy, z - L), (x - w * .42, yy + .02, z - .32), (x - w * .62, yy + .04, z - .30), (x - w * .5, yy + .02, z - .07)]
        if l: a, b = l; S.poly("label", p, [list(range(9, -1, -1))], False, [[((a + .06 + .88 * ((q[0] - x) / w * .6 + .5)) / 8, 1 - (b + .06 + .88 * (z - q[2]) / L) / 8) for q in p[::-1]]])
        else: S.poly(c, p, [list(range(9, -1, -1))])
        S.box(x, yy - .012, z - L, .012, .008, L, tuple(e * .5 for e in c)); [S.ball(x, yy - .014, z - .08 - i * .1, .006, "white", seg=6) for i in range(5)]; S.tube([(x, yy, z), (x, yy + .05, z + .07)], .005, "steel"); x += R.uniform(.24, .31)
def tv(S, x, z, w, l=None, y=.2): h = w * .58; S.box(x, y, z, w, .05, h, "black"); S.box(x, y - .008, z + .02, w - .04, .01, h - .04, "", 0, l or (R.randrange(4), 6))
def shoe(S, x, y, z, c, s=1.):
    S.box(x, y, z, .10 * s, .25, .025, "white" if R.random() < .5 else "rubber"); S.ball(x, y + .07, z + .045, .05 * s, c, 1, 1.5, .8); S.ball(x, y + .17, z + .07, .05 * s, c, .95, 1.5, 1.1); S.box(x, y + .06, z + .075, .035, .1, .012, "white")
def pot(S, x, y, z, r_, m="steel", kind=0):
    P = [[(.6, 0), (1, .35), (1, .8), (.75, 1.05), (.55, 1.12), (.6, 1.3), (.75, 1.36)], [(.7, 0), (1, .1), (1, 1.), (1.08, 1.05), (1.08, 1.1)], [(.3, 0), (.4, .1), (.8, .25), (1, .6), (1.1, .62)]][kind]; S.lathe(x, y, z, [(a * r_, b * r_) for a, b in P], m, 24)
    if kind == 1: S.lathe(x, y, z + 1.1 * r_, [(1.08 * r_, 0), (.7 * r_, .2 * r_), (.12 * r_, .25 * r_), (.12 * r_, .35 * r_), (0, .38 * r_)], m, 20)
def garland(S, x, z0, L, c, y=.1, r_=.035):
    for i in range(int(L / .045)): k = VEG[c]; S.ball(x + R.uniform(-.006, .006), y, z0 - i * .045, r_, tuple(min(1, e * R.uniform(.75, 1.2)) for e in k[:3]), 1, 1, .75, 9)
def menu(S, x, z, w, h, items, bg=(.03, .08, .05)): S.box(x, .33, z, w, .03, h, bg); [S.text(t, x, .32, z + h - (i + .8) * h / (len(items) + .6), h / (len(items) + 1) * .72, (1, .9, .5, 1, 0, 1, .7) if i == 0 else (.95, .95, .9, 1, 0, 1, .5)) for i, t in enumerate(items)]
def tiles(S, c="tilew", z1=H, s=.2):
    S.box(0, .40, 0, W, .05, H, (.62, .66, .66)); n = int(W / s)
    for i in range(n + 1):
        for j in range(int(z1 / s)): S.box(-W / 2 + (i + .5) * s, .392, j * s + .004, s - .008, .02, s - .008, c)
def cans(S, z, x0, x1, r_, h):
    def mk(x, y, z): l = lab(); S.cyl(x + r_, y, z, r_, h, "", 18, l, "steel"); return r_ * 2.04
    fill(S, z, x0, x1, mk, .2)
X0, X1 = -W / 2 + .04, W / 2 - .04
def shelves(n, S):
    if n == 0:      # tea
        tiles(S, (.55, .75, .72, .2)); [S.box(0, .12, z - .03, W, .28, .03, "steel") for z in (1.25, 1.75)]; jars(S, 1.25, X0, .4, .36); fill(S, 1.25, .6, X1, lambda x, y, z: (S.lathe(x + .04, y, z, [(.026, 0), (.036, .10)], "glass", 12), S.cyl(x + .04, y, z, .027, .07, (.55, .28, .10)), .078)[2], .2); packets(S, 1.75, X0, X1, .30); menu(S, -1.2, 2.12, 1.5, .52, ["TEA 12  COFFEE 15", "MILK 14  VADA 10", "BAJJI 8  BUN 10"]); poster(S, .3, 2.1, .5, .52, (5, 6)); poster(S, 1.4, 2.1, .9, .5, (1, 1)); pot(S, -1.6, .15, .62, .22, "brass", 1); pot(S, -.9, .15, .62, .18, "steel", 1); pot(S, .3, .15, .62, .2, "steel", 0); S.box(0, .05, .55, W, .35, .06, "steel"); cans(S, .1, X0, X1, .12, .3)
    elif n == 1:    # mess
        tiles(S, (.88, .80, .62, .25), 1.4); menu(S, -1.35, 1.65, 1.6, .85, ["TODAY", "MEALS 80   IDLI 30", "DOSA 50   POORI 45", "BIRYANI 140"]); poster(S, .2, 1.65, .85, .85, (5, 6)); poster(S, 1.3, 1.65, .85, .85, (6, 2)); S.box(0, .02, .95, W, .38, .05, "steel"); [pot(S, -2 + i * .52, .2, 1., R.uniform(.15, .2), "steel", 1) for i in range(9)]; S.box(0, .02, .40, W, .38, .04, "steel"); fill(S, .44, X0, X1, lambda x, y, z: ([S.cyl(x + .14, y, z + i * .018, .13, .014, "steel", 20) for i in range(R.randrange(6, 16))], .29)[1], .2); [S.cyl(-2.1 + i * .35, .2, .02, .14, .3, (.1, .3, .6), 16) for i in range(13)]
    elif n == 2:    # grocery
        frame(S); [packets(S, z, X0, X1, .40) for z in (.85, 1.85)]; bottles(S, 1.35, X0, -.6, .42, cols=[(.9, .65, .1, .1), (.95, .75, .2, .1), (.5, .3, .1)]); packets(S, 1.35, -.55, X1, .36); jars(S, .35, X0, .2, .40); packets(S, .35, .3, X1, .42, wmax=.24); packets(S, 2.3, X0, X1, .34, wmax=.28); packets(S, 0, X0, X1, .3, wmax=.3)
    elif n == 3:    # books
        frame(S, "wall", "wood", (.1, .5, .9, 1.3, 1.7, 2.1, 2.45))
        for i, z in enumerate((.1, .5, .9, 1.3, 1.7, 2.1, 2.45)):
            if i in (2, 4): fill(S, z, X0, X1, lambda x, y, z: (S.box(x + .11, .10, z, .2, .02, .29, "", 0, lab((5, 6)), .15), .225)[1])
            else: fill(S, z, X0, X1, lambda x, y, z: (S.box(x + .02, y, z, R.choice([.022, .03, .042]), .2, R.uniform(.22, .33), hsv(R.random(), R.uniform(.3, .8), R.uniform(.25, .85)), R.uniform(-.02, .02)), .034)[1], .12)
    elif n == 4:    # medical
        frame(S, "white", "white", (.1, .42, .74, 1.06, 1.38, 1.7, 2.02, 2.34), .3, 4)
        for i, z in enumerate((.1, .42, .74, 1.06, 1.38, 1.7, 2.02, 2.34)): (bottles(S, z, X0, X1, .24, cols=[(.25, .10, .03, .1), (.9, .9, .88), (.5, .25, .08, .1)]) if i in (3, 6) else packets(S, z, X0, X1, .25, (4, 5), .06, .13))
    elif n == 5:    # ice cream
        S.box(0, .40, 0, W, .05, H, (.95, .55, .68)); [S.box(-W / 2 + i * .46 + .11, .395, 0, .23, .02, H, (.98, .90, .92)) for i in range(10)]; [poster(S, -1.7 + i * .85, 1.5, .72, .95, (7, 6)) if i % 2 == 0 else poster(S, -1.7 + i * .85, 1.5, .72, .95, (6, 3)) for i in range(5)]; S.box(0, .1, 1.38, W, .28, .03, "white"); [S.box(-1.55 + i * 1.55, .02, 0, 1.45, .4, .95, "white") for i in range(3)]; [S.box(-1.55 + i * 1.55, .005, .22, 1.2, .02, .5, "", 0, (7 if i % 2 else 5, 6 if i % 2 else 1)) for i in range(3)]; fill(S, .95, X0, X1, lambda x, y, z: (S.cyl(x + .08, y, z, .075, .16, "", 16, lab(), "white"), .165)[1], .2)
    elif n == 6:    # silks
        frame(S, (.45, .30, .16), "wood", (.12, .56, 1.0, 1.44, 1.88, 2.32), .34, 5)
        for z in (.12, .56, 1.0, 1.44, 1.88, 2.32):
            x = X0
            while x < X1 - .2:
                for i in range(R.randrange(5, 8)): h = R.random(); S.box(x + .17, .10 + R.uniform(0, .02), z + i * .05, .32, .26, .046, hsv(h if R.random() < .6 else R.choice([.95, .0, .08, .33, .8]), .85, R.uniform(.35, .75)) + (.35,)); S.box(x + .17, .096, z + i * .05 + .016, .322, .02, .013, "gold")
                x += .36
    elif n == 7:    # mobiles
        S.box(0, .40, 0, W, .05, H, (.90, .92, .95)); [S.box(0, .1, z - .02, W, .3, .02, "glass") for z in (.5, .85, 1.2, 1.55)]
        for z in (.5, .85, 1.2): fill(S, z, X0, X1, lambda x, y, z: (S.box(x + .06, .12, z, .10, .06, .2, (.95, .95, .96)), S.box(x + .06, .112, z + .02, .07, .01, .15, "", 0, (R.randrange(4), 6)), .13)[2])
        for i in range(34):
            for j in range(3): x = X0 + .07 + i * .134; S.box(x, .33, 1.62 + j * .2, .09, .02, .17, R.choice(["white", (.95, .75, .1), (.1, .3, .7)])); S.ring(x, .32, 1.69 + j * .2, .022, .006, "black", 10)
        [poster(S, -1.75 + i * 1.17, 2.26, 1.1, .42, (i % 4, 6)) for i in range(4)]; S.box(0, .28, 2.22, W, .03, .025, "led"); packets(S, 0.02, X0, X1, .4, (6, 7))
    elif n == 8:    # cycles
        S.box(0, .40, 0, W, .05, H, (.62, .70, .72))
        for i in range(7): x = -2 + i * .67; S.ring(x, .2, 2.25, .31, .022, "rubber"); S.ring(x, .2, 2.25, .28, .010, "steel"); [S.tube([(x, .2, 2.25), (x + math.cos(k * .52) * .28, .2, 2.25 + math.sin(k * .52) * .28)], .003, "steel", 4) for k in range(12)]; S.ring(x, .2, 1.55, .3, .028, "rubber")
        for i in range(2): 
            x = -1.15 + i * 2.3; c = [(.7, .05, .05, .3), (.05, .2, .6, .3)][i]
            for sx in (-.52, .52): S.ring(x + sx, 0, .36, .33, .02, "rubber"); S.ring(x + sx, 0, .36, .30, .008, "steel"); [S.tube([(x + sx, 0, .36), (x + sx + math.cos(k * .52) * .3, 0, .36 + math.sin(k * .52) * .3)], .003, "steel", 4) for k in range(12)]
            for a, b in [((-.52, .36), (-.2, .82)), ((-.52, .36), (-.08, .36)), ((-.08, .36), (-.22, .9)), ((-.2, .8), (.34, .85)), ((-.08, .36), (.34, .8)), ((.33, .98), (.52, .36))]: S.tube([(x + a[0], 0, a[1]), (x + b[0], 0, b[1])], .018, c)
            S.box(x - .22, -.05, .92, .24, .12, .05, "black"); S.tube([(x + .26, -.2, 1.04), (x + .33, 0, 1.0), (x + .26, .2, 1.04)], .014, "steel")
        S.box(0, .15, 1.12, W, .25, .03, "woodl"); packets(S, 1.15, X0, X1, .16)
    elif n == 9:    # flowers
        S.box(0, .40, 0, W, .05, H, (.16, .30, .16)); S.tube([(X0, .12, 2.62), (X1, .12, 2.62)], .012, "steel"); x = X0 + .06; i = 0
        while x < X1: garland(S, x, 2.6, R.uniform(1.1, 1.5), ["marigold", "marigold", "jasmine", "rose", "marigold", "jasmine"][i % 6], .12, .036 if i % 6 not in (2, 5) else .028); x += .085; i += 1
        trays(S, (.18, .62), ["rose", "jasmine", "marigold", "rose", "marigold"])
    elif n == 10:   # bakery
        frame(S, (.93, .84, .66), "woodl", (.2, .65, 1.1, 1.55, 2.0), .34, 4)
        for z in (.2, .65, 1.1): [heap(S, X0 + .3 + i * .56, .2, z + .02, .5, .2, .16, ["bun", "laddu", "bun", "jamun", "barfi", "bun", "dal", "bun"][(i + int(z * 5)) % 8], 55) for i in range(9)]
        [S.box(X0 + .16 + i * .31, .1, 1.55, .27, .15, .15, (.62, .33, .11)) or S.ball(X0 + .16 + i * .31, .17, 1.70, .13, (.70, .38, .13), 1.05, .6, .5) for i in range(15)]; [S.cyl(X0 + .25 + i * .5, .2, 2.0, .17, .13, R.choice([(.95, .8, .85), (.3, .13, .06), (.97, .95, .9), (.95, .7, .3)]), 24) or [S.ball(X0 + .25 + i * .5 + math.cos(k) * .13, .2 + math.sin(k) * .13, 2.15, .022, (.8, .05, .06), seg=7) for k in range(7)] for i in range(9)]; S.box(0, .3, 2.45, W, .02, .025, "led")
    elif n == 11:   # tailor
        S.box(0, .40, 0, W, .05, H, (.75, .72, .62)); hangers(S, 2.5, X0, .3, .75); [S.cyl(.55 + i * .13, .2, 1.35, .055, 1.1, hsv(R.random(), .6, R.uniform(.3, .8)), 12) for i in range(13)]; S.box(0, .06, 1.3, W, .34, .03, "woodl"); fill(S, .75, X0, X1, lambda x, y, z: ([S.box(x + .2, .1, z + i * .055, .38, .25, .05, hsv(R.random(), .55, R.uniform(.25, .8))) for i in range(7)], .41)[1]); S.box(0, .06, .72, W, .34, .03, "woodl"); [S.lathe(-2.1 + i * .1, .15, 1.33, [(.03, 0), (.02, .01), (.02, .08), (.03, .09)], hsv(i * .07, .8, .75), 10) for i in range(22)]; fill(S, .05, X0, X1, lambda x, y, z: ([S.box(x + .2, .1, z + i * .055, .38, .25, .05, hsv(R.random(), .5, R.uniform(.2, .7))) for i in range(10)], .41)[1])
    elif n == 12:   # copies and stationery
        frame(S, (.85, .88, .9), "white", (1.2, 1.6, 2.0, 2.35), .3, 3); fill(S, 1.2, X0, X1, lambda x, y, z: ([S.box(x + .12, .1, z + i * .05, .22, .28, .045, "", 0, (i % 8, 4)) for i in range(6)], .24)[1]); fill(S, 1.6, X0, X1, lambda x, y, z: (S.box(x + .04, .1, z, .065, .24, .32, hsv(R.choice([.6, .0, .33, .1]), .7, .55)), .07)[1]); packets(S, 2.0, X0, X1, .28, (5, 6)); packets(S, 2.35, X0, X1, .28)
        for x in (-1.3, .9): S.box(x, .0, 0, 1.0, .4, .75, (.82, .83, .84)); S.box(x, -.02, .78, 1.05, .42, .16, (.25, .27, .3)); S.box(x + .3, -.03, .86, .24, .02, .08, "", 0, (1, 6)); S.box(x - .75, .08, .5, .5, .25, .03, "paper"); [S.box(x, -.005, .12 + i * .2, .9, .01, .16, (.72, .73, .75)) for i in range(3)]
    elif n == 13:   # hardware
        S.box(0, .40, 0, W, .05, H, (.55, .42, .28)); S.box(0, .06, 1.0, W, .34, .03, "woodl"); S.box(0, .06, .5, W, .34, .03, "woodl"); cans(S, .02, X0, X1, .15, .36); cans(S, .53, X0, .4, .125, .3); fill(S, .53, .5, X1, lambda x, y, z: (S.lathe(x + .16, y, z, [(.11, 0), (.15, .28), (.16, .29)], R.choice([(.1, .3, .7), (.8, .1, .1), (.1, .5, .2), (.95, .6, .1)]), 18), .33)[1], .2); packets(S, 1.03, X0, X1, .26)
        [S.ring(-2 + i * .42, .3, 1.68, .15, .03, R.choice([(.8, .1, .05), (.1, .2, .6), (.9, .7, .1), "black", (.1, .45, .2)])) for i in range(6)]
        for i in range(15): x = .55 + i * .115; S.box(x, .33, 1.5, .03, .03, .30, R.choice(["wood", (.8, .1, .05), (.1, .3, .7), (.95, .65, .05)])); S.box(x, .33, 1.8, .08 if i % 3 == 0 else .025, .025, .06 if i % 3 == 0 else .2, "steel")
        for i in range(24): S.cyl(-2.2 + i * .06, .32, 2.02, .022, .66, [(.85, .85, .82), (.75, .75, .72), (.2, .35, .6)][i // 9], 8)
        [S.lathe(-.5 + i * .33, .25, 2.12, [(.02, .4), (.13, .1), (.13, .0)], R.choice([(.9, .1, .1), (.1, .4, .8), (.95, .8, .1)]), 14) for i in range(9)]
    elif n == 14:   # rice
        S.box(0, .40, 0, W, .05, H, "wall")
        for j in range(8):
            for i in range(7): x = -2.02 + i * .66 + (j % 2) * .1; c = R.choice([(.90, .88, .80), (.86, .80, .62), (.75, .85, .75), (.90, .84, .74)]); S.ball(x, .22, .15 + j * .235, .33, c, 1., .55, .40, 16); S.box(x, .035, .08 + j * .235, .30, .01, .13, "", 0, lab()) if R.random() < .75 else 0
        poster(S, -1.2, 2.1, 1.5, .5, (0, 0)); menu(S, .9, 2.08, 1.9, .55, ["RICE 25 KG", "PONNI 1450   BASMATI 2300"], (.40, .05, .05))
    elif n == 15:   # fish kitchen
        tiles(S, (.30, .58, .72, .2)); menu(S, -1.3, 1.75, 1.7, .8, ["FISH FRY 120", "CRAB 220  PRAWN 180", "FISH MEALS 150"], (.03, .10, .25)); [poster(S, .2 + i * .95, 1.75, .85, .8, (5, 6) if i % 2 else (5, 2)) for i in range(2)]; S.box(0, .02, .95, W, .38, .05, "steel"); [heap(S, X0 + .35 + i * .65, .2, 1.02, .55, .22, .13, "fish", 22) for i in range(7)]; S.box(0, .04, .3, W, .36, .65, (.2, .45, .6)); [pot(S, -2 + i * .5, .15, .02, .13, "steel", 1) for i in range(9)]
    elif n == 16:   # vegetables
        S.box(0, .40, 0, W, .05, H, (.24, .36, .20)); trays(S, (.18, .58, .98, 1.38), ["tomato", "greens", "onion", "potato", "carrot", "chilli", "brinjal", "cabbage", "lemon", "beet", "gourd"]); S.tube([(X0, .1, 2.6), (X1, .1, 2.6)], .012, "steel")
        for i in range(9):
            x = -2.05 + i * .51
            for j in range(4):
                for k in range(6): a = -1 + k * .4; S.tube([(x + math.sin(a) * .03, .08, 2.45 - j * .11), (x + math.sin(a) * .10, .06, 2.40 - j * .11), (x + math.sin(a) * .11, .05, 2.32 - j * .11)], .02, (.85, .68 + .1 * R.random(), .08) if i % 3 else (.35, .55, .10), 6)
    elif n == 17:   # jewellery
        S.box(0, .40, 0, W, .05, H, "velvet"); [S.box(0, .1, z - .02, W, .3, .02, "glass") for z in (.4, .95, 1.5, 2.05)]; [S.box(0, .10, z - .035, W, .02, .02, "led") for z in (.95, 1.5, 2.05, 2.6)]
        for z in (.4, .95, 1.5, 2.05):
            for i in range(11):
                x = -2.08 + i * .416
                if (i + int(z * 3)) % 3: 
                    S.lathe(x, .25, z, [(.10, 0), (.13, .16), (.12, .22), (.045, .28), (.045, .38)], (.10, .01, .03) if i % 2 else (.90, .86, .80), 16, 1, .6)
                    for k in range(3): S.tube([(x + math.cos(math.pi + q * math.pi / 10) * (.055 + k * .022), .155, z + .24 - math.sin(q * math.pi / 10) * (.09 + k * .045)) for q in range(11)], .008, "gold", 5)
                    S.ball(x, .145, z + .06, .024, "gold")
                else: [S.lathe(x - .09 + k * .09, .2, z, [(.035, 0), (.035, .20)], "velvet", 10) or [S.ring(x - .09 + k * .09, .16, z + .05 + q * .03, .001, .001, "gold", 4) or S.lathe(x - .09 + k * .09, .2, z + .03 + q * .032, [(.038, 0), (.043, .008), (.038, .016)], "gold", 14) for q in range(5)] for k in range(3)]
    elif n == 18:   # salon
        S.box(0, .40, 0, W, .05, H, (.78, .80, .80)); S.box(0, .39, 0, W, .02, 1.0, (.18, .20, .26))
        for x in (-1.55, 0, 1.55): S.box(x, .34, 1.05, 1.2, .04, 1.2, "gold" if x == 0 else "woodl"); S.box(x, .33, 1.11, 1.08, .02, 1.08, (.62, .72, .78, .05, .6)); S.box(x, .25, 2.3, 1.1, .03, .03, "led"); S.box(x, .1, .92, 1.3, .28, .04, "white"); bottles(S, .96, x - .6, x + .5, .2); S.cyl(x, -.3, 0, .2, .04, "steel"); S.cyl(x, -.3, 0, .04, .4, "steel"); S.box(x, -.55, .42, .55, .5, .12, (.50, .04, .05)); S.box(x, -.62, .5, .52, .1, .60, (.55, .05, .05)); S.box(x, -.60, 1.12, .26, .08, .16, (.55, .05, .05))
        [poster(S, x, 1.35, .3, .4, (i, 5)) for i, x in enumerate((-.78, .78))]
    elif n == 19:   # electronics
        S.box(0, .40, 0, W, .05, H, (.16, .18, .24)); [tv(S, -1.72 + i * 1.15, 1.75, 1.05, (i % 4, 6), .3) for i in range(4)]; [tv(S, -1.95 + i * .8, 1.15, .72, ((i + 2) % 4, 6), .3) for i in range(4)]; S.box(0, .08, 1.08, W, .3, .03, "white"); S.box(0, .22, 2.5, W, .03, .03, "led")
        for i in range(3): S.box(1.25 + i * .37, .1, 1.12, .3, .2, .52, "black"); S.ball(1.25 + i * .37, .1, 1.25, .10, (.2, .2, .22), 1, .3, 1); S.ball(1.25 + i * .37, .1, 1.48, .06, (.2, .2, .22), 1, .3, 1)
        for i in range(4): x = -1.9 + i * .75; S.box(x, .02, 0, .65, .38, .95, "white"); S.ring(x, .01, .48, .2, .03, "steel"); S.ball(x, .03, .48, .18, "black", 1, .25, 1); S.box(x, .012, .82, .6, .01, .09, (.3, .32, .36))
        for i in range(2): x = 1.15 + i * .72; S.box(x, .02, 0, .66, .38, 1.02, [(.55, .06, .08, .2), (.6, .62, .65, .2, .8)][i]); S.box(x, .015, .68, .64, .01, .01, "black")
    elif n == 20:   # footwear
        frame(S, (.88, .86, .80), "white", (.1, .43, .76, 1.09, 1.42, 1.75, 2.1), .32, 4)
        for z in (.1, .43, .76, 1.09, 1.42, 1.75): fill(S, z, X0 + .02, X1 - .2, lambda x, y, z: (lambda c: (shoe(S, x + .06, .1, z, c), shoe(S, x + .175, .1, z, c), .28)[2])(R.choice([(.06, .05, .05), (.32, .15, .06), (.7, .08, .06), (.1, .2, .5), (.85, .85, .85), (.55, .35, .15), (.9, .5, .1), (.75, .2, .4)])))
        for j in range(3): fill(S, 2.1 + j * .14, X0, X1, lambda x, y, z: (S.box(x + .16, .1, z, .31, .25, .13, R.choice([(.85, .3, .08), (.9, .88, .82), (.1, .2, .45), (.15, .15, .16)])), .32)[1])
    elif n == 21:   # sweets
        frame(S, (.95, .86, .60), "glass", (.35, .8, 1.25, 1.7), .34, 1)
        for z in (.35, .8, 1.25): 
            for i in range(9): x = X0 + .27 + i * .52; S.box(x, .06, z, .48, .3, .025, "steel"); heap(S, x, .2, z + .04, .42, .22, .17, ["laddu", "barfi", "jamun", "laddu", "barfi", "dal", "laddu"][(i + int(z * 7)) % 7], 60)
        for j in range(4): fill(S, 1.72 + j * .11, X0, X1, lambda x, y, z: (S.box(x + .15, .1, z, .29, .24, .1, R.choice([(.75, .05, .08), (.95, .7, .1), (.9, .25, .45)])), S.box(x + .15, .095, z + .03, .15, .01, .04, "gold"), .30)[2])
        S.box(0, .1, 2.2, W, .03, .03, "led"); poster(S, 0, 2.28, 2.2, .4, (0, 7)); packets(S, 0.02, X0, X1, .3)
    elif n == 22:   # toys and gifts
        frame(S, (.95, .80, .35), "white", (.1, .6, 1.1, 1.6, 2.1), .34, 3)
        def toy(x, y, z):
            k = R.randrange(5); c = hsv(R.random(), .75, .85)
            if k == 0: S.ball(x + .13, y, z + .13, .13, c); S.box(x + .13, y - .131, z + .11, .1, .005, .04, "white"); return .27
            if k == 1: c = R.choice([(.55, .32, .15), (.9, .6, .7), (.85, .8, .7)]); S.ball(x + .12, y, z + .12, .11, c, 1, .8, 1.1); S.ball(x + .12, y - .03, z + .29, .085, c); [S.ball(x + .12 + s_ * .07, y - .02, z + .36, .035, c) for s_ in (-1, 1)]; [S.ball(x + .12 + s_ * .09, y - .1, z + .05, .045, c) for s_ in (-1, 1)]; [S.ball(x + .12 + s_ * .03, y - .11, z + .31, .012, "black", seg=6) for s_ in (-1, 1)]; return .25
            if k == 2: S.box(x + .15, y - .08, z + .04, .28, .13, .08, c); S.box(x + .16, y - .07, z + .12, .15, .11, .06, "glass"); [S.ring(x + .06 + s_ * .17, y - .09, z + .04, .03, .014, "rubber", 12) for s_ in (0, 1)]; return .30
            S.box(x + .13, y - .08, z, .25, .12, R.uniform(.25, .42), "", 0, lab()); return .26
        [fill(S, z, X0, X1 - .2, toy, .2) for z in (.1, .6, 1.1, 1.6, 2.1)]
    elif n == 23:   # juice
        S.box(0, .40, 0, W, .05, H, (.96, .80, .30)); [poster(S, -1.8 + i * .9, 1.95, .75, .65, [(3, 0), (5, 1), (7, 3), (1, 2), (4, 0)][i]) for i in range(5)]
        for j, z in enumerate((.95, 1.35)):
            S.box(0, .06, z - .03, W, .34, .03, "woodl")
            for i in range(9): k = ["orange", "apple", "pine", "mango", "lemon", "orange", "apple", "mango"][(i + j * 3) % 8]; [veg(S, X0 + .1 + i * .51 + q % 5 * .09, .15, z + .05 + q // 5 * .08, k, 1.1) for q in range(15 if k != "pine" else 5)]
        S.box(0, .02, .3, W, .38, .55, (.85, .2, .08)); [S.cyl(-2 + i * .3, .1, .86, .055, .0, "white") or S.lathe(-2 + i * .3, .0, .55, [(.05, 0), (.075, .22)], (hsv(.05 + i % 4 * .05, .8, .9)[0], hsv(.05 + i % 4 * .05, .8, .9)[1], .1, .1), 12) for i in range(14)]
    elif n == 24:   # steel vessels
        frame(S, (.35, .42, .55), "white", (.05, .55, 1.05, 1.5, 1.95, 2.3), .36, 3)
        for z, r_, k in ((.05, .19, 0), (.55, .19, 1), (1.05, .15, 0), (1.5, .16, 2), (1.95, .12, 1), (2.3, .12, 0)):
            x = X0 + r_
            while x < X1 - r_ + .05: pot(S, x, .2, z, r_ * R.uniform(.85, 1), "brass" if R.random() < .22 else "steel", k if R.random() < .8 else R.randrange(3)); x += r_ * 2.15
    elif n == 25:   # chicken
        tiles(S); S.tube([(X0, .15, 2.3), (X1, .15, 2.3)], .015, "steel"); [S.tube([(-2 + i * .4, .15, 2.3), (-2 + i * .4, .15, 2.2)], .006, "steel") or S.ball(-2 + i * .4, .15, 2.02, .12, VEG["chicken"] + (.4,), .85, .8, 1.25) or [S.ball(-2 + i * .4 + s_ * .07, .13, 2.17, .045, VEG["chicken"] + (.4,), .7, .7, 1.8) for s_ in (-1, 1)] for i in range(11)]; menu(S, -1.2, 1.05, 1.7, .6, ["CHICKEN 220 / KG", "MUTTON 780 / KG"], (.45, .04, .04)); poster(S, .6, 1.05, .9, .6, (2, 2)); S.box(0, .0, .72, W, .4, .06, "steel"); heap(S, -1.2, .2, .8, 1.2, .2, .12, "chicken", 26); S.box(1.2, .05, .78, .5, .3, .1, (.7, .1, .1)); S.lathe(1.2, .2, .9, [(.05, 0), (.22, .06)], "steel", 20); S.box(0, .04, 0, W, .36, .72, (.80, .82, .80))
    elif n == 26:   # sports
        S.box(0, .40, 0, W, .05, H, (.12, .38, .30)); hangers(S, 2.55, X0, X1, .62); S.box(0, .06, .95, W, .34, .03, "white"); S.box(0, .06, .45, W, .34, .03, "white")
        for i in range(12): x = -2.1 + i * .17; S.box(x, .28, 1.02, .11, .05, .55, (.80, .62, .38)); S.box(x, .275, 1.35, .105, .01, .16, "", 0, lab()); S.cyl(x, .30, 1.57, .018, .28, (.1, .1, .5) if i % 2 else "rubber", 8)
        for i in range(8): x = .15 + i * .28; S.ring(x, .3, 1.55, .11, .009, hsv(i * .13, .8, .7)); [S.tube([(x - .1 + k * .033, .3, 1.46), (x - .1 + k * .033, .3, 1.64)], .0015, "white", 3) for k in range(7)]; S.cyl(x, .3, 1.02, .014, .42, "black", 8)
        [S.ball(X0 + .13 + i * .27, .2, .60, .12, R.choice([(.9, .45, .08), "white", (.95, .85, .1), (.7, .1, .1)])) for i in range(17)]; [S.lathe(X0 + .2 + i * .3, .2, .02, [(.07, 0), (.03, .05), (.03, .12), (.11, .22), (.12, .32)], "gold", 16) for i in range(6)]; packets(S, .02, -.4, X1, .36)
    elif n == 27:   # computers
        S.box(0, .40, 0, W, .05, H, (.86, .89, .93)); [S.box(0, .05, z - .03, W, .35, .03, "white") for z in (.5, 1.05, 1.6)]; [S.box(0, .3, z, W, .02, .02, "led") for z in (1.55, 2.62)]
        for z in (.5, 1.05): [S.box(-1.95 + i * .56, .02, z, .44, .3, .02, (.55, .57, .6, .3, .7)) or S.box(-1.95 + i * .56, .30, z + .02, .44, .02, .29, "black") or S.box(-1.95 + i * .56, .29, z + .04, .41, .01, .25, "", 0, ((i + int(z * 2)) % 4, 6)) for i in range(8)]
        [tv(S, -1.75 + i * .85, 1.72, .75, (i % 4, 6), .25) for i in range(5)]; packets(S, 2.28, X0, X1, .32, (6, 7), .2, .35); fill(S, 0, X0, X1, lambda x, y, z: (S.box(x + .23, .1, z, .44, .3, .4, R.choice(["white", (.6, .45, .28), (.12, .14, .2)])), S.box(x + .23, .09, z + .1, .3, .01, .2, "", 0, (R.randrange(4), 6)), .46)[2])
    elif n == 28:   # readymade
        S.box(0, .40, 0, W, .05, H, (.90, .88, .84)); hangers(S, 2.5, X0, X1, .72); hangers(S, 1.6, X0, X1, .72); S.box(0, .04, .68, W, .36, .03, "woodl"); [fill(S, z, X0, X1, lambda x, y, z: ([S.box(x + .16, .06, z + i * .045, .30, .28, .04, hsv(R.random(), R.uniform(.1, .7), R.uniform(.25, .9))) for i in range(int(6 if z > .3 else 7))], .33)[1]) for z in (.05, .37)]; S.box(0, .04, .35, W, .36, .02, "woodl"); S.box(0, .25, 2.62, W, .03, .03, "led")
    elif n == 29:   # bags and watches
        S.box(0, .40, 0, W, .05, H, (.82, .76, .66)); [S.box(0, .06, z - .03, W, .34, .03, "woodl") for z in (.7, 1.35, 2.0)]
        for z in (.7, 1.35, 2.0):
            for i in range(11):
                x = -2.1 + i * .42; c = R.choice([(.35, .16, .07), (.05, .05, .06), (.6, .08, .1), (.1, .2, .4), (.7, .5, .3), (.3, .35, .2), (.8, .4, .5)]) + (.4,)
                if (i + int(z * 3)) % 2: S.ball(x, .2, z + .22, .17, c, .95, .6, 1.3, 16); S.box(x, .06, z + .05, .2, .06, .16, tuple(q * .8 for q in c[:3])); S.ring(x, .2, z + .45, .05, .012, c)
                else: S.box(x, .1, z, .33, .15, .24, c); S.box(x, .09, z + .15, .33, .02, .09, tuple(q * .7 for q in c[:3])); S.ring(x, .16, z + .27, .10, .012, c); S.box(x, .08, z + .14, .04, .01, .03, "gold")
        [S.box(-1.95 + i * .55, .02, .02, .46, .3, .6, c) or [S.box(-1.95 + i * .55 - .17 + k * .11, .01, .05, .03, .02, .54, tuple(q * .7 for q in c[:3])) for k in range(4)] or S.box(-1.95 + i * .55, .1, .62, .16, .04, .04, "dark") for i, c in enumerate([(.1, .2, .5), (.6, .08, .08), (.2, .22, .24), (.1, .4, .35), (.7, .45, .1), (.35, .1, .35), (.1, .2, .5), (.5, .5, .52)])]
    elif n == 30:   # coffee
        S.box(0, .40, 0, W, .05, H, (.23, .12, .06)); [S.box(-W / 2 + i * .23, .39, 0, .012, .02, H, (.10, .05, .03)) for i in range(21)]; menu(S, -1.2, 1.6, 1.7, .95, ["FILTER COFFEE 25", "CAPPUCCINO 90", "COLD COFFEE 110", "BUTTER BUN 30"], (.02, .02, .02)); [S.box(1.0, .08, z - .03, 2.4, .3, .03, "woodl") for z in (1.45, 1.85, 2.25)]; jars(S, 1.45, -.1, X1 - .1, .32, .2, ((.16, .07, .03), (.25, .12, .05))); fill(S, 1.85, -.1, X1 - .1, lambda x, y, z: (S.lathe(x + .05, y, z, [(.03, 0), (.045, .09)], "white", 14), .1)[1], .2); packets(S, 2.25, -.1, X1 - .1, .3); S.box(0, .0, .85, W, .4, .06, "woodl"); S.box(-1.2, .02, .91, 1.0, .35, .5, "steel"); [S.box(-1.45 + i * .5, -.02, 1.08, .1, .1, .06, "black") for i in range(2)]; S.box(-1.2, .01, 1.28, .7, .02, .08, (.6, .05, .04)); [pot(S, .2 + i * .35, .15, .91, .1, "brass", 1) for i in range(5)]; S.box(0, .05, 0, W, .35, .85, (.38, .22, .12)); [S.lathe(x, .1, 2.35, [(.16, 0), (.05, .2)], "brass", 16) for x in (-1.8, -.6)]
    else:           # fast food
        S.box(0, .40, 0, W, .05, H, (.70, .10, .06)); [poster(S, -1.72 + i * 1.15, 1.6, 1.08, .92, (4 + [0, 2, 0, 3][i], 6), .33) for i in range(4)]; S.box(0, .28, 2.56, W, .03, .03, "led"); S.box(0, .0, .85, W, .4, .06, "steel"); S.box(-1.4, .02, .91, 1.2, .36, .5, (.15, .15, .16)); S.box(-1.4, .01, 1.02, .9, .02, .24, (1, .35, .06, 1, 0, 1, 1.5)); [S.box(.1 + i * .02, .1, .91 + i * .05, .4, .3, .045, "", 0, (4, 6)) for i in range(8)]; [heap(S, .95 + i * .5, .2, .93, .4, .2, .1, "bun", 14) for i in range(3)]; S.box(0, .05, 0, W, .35, .85, (.92, .72, .15)); [S.box(-W / 2 + .115 + i * .46, .045, 0, .23, .02, .85, (.80, .12, .06)) for i in range(10)]
CW, CH = 3.6, .9
def counter(n, S):
    W_ = CW; x0, x1 = -W_ / 2 + .06, W_ / 2 - .06
    def case(inside, wood="woodl"): S.box(0, .5, 0, W_, .04, CH, inside); S.box(0, 0, 0, W_, .5, .14, wood); S.box(0, 0, .82, W_, .5, .06, wood); S.box(0, .06, .48, W_, .4, .012, "glass"); [S.box(x, 0, .14, .035, .03, .7, wood) for x in (-W_ / 2 + .017, -.6, .6, W_ / 2 - .017)]; S.box(0, .1, .79, W_, .02, .02, "led")
    if n == 0:
        case("velvet", "wood")
        for z in (.15, .5): [S.box(-1.6 + i * .27, .1, z, .24, .2, .03, (.55, .02, .06), 0, None) or [S.ring(-1.68 + i * .27 + k * .055, .08, z + .09, .024, .006, "gold", 12) for k in range(4)] or S.tube([(-1.68 + i * .27 + q * .032, .2, z + .22 - .06 * math.sin(q / 5 * math.pi)) for q in range(6)], .008, "gold") for i in range(13)]
    elif n == 1: case((.8, .85, .92), "white"); [fill(S, z, x0, x1, lambda x, y, z: (S.box(x + .05, .15, z, .085, .012, .18, "black", 0, None, .3), S.box(x + .05, .143, z + .01, .075, .01, .16, "", 0, (R.randrange(4), 6), .3), .12)[2]) for z in (.16, .5)]
    elif n == 2: case((.95, .9, .75), "steel"); [[heap(S, -1.55 + i * .345, .2, z, .3, .2, .15, ["laddu", "barfi", "jamun", "dal", "laddu", "barfi"][(i + j * 2) % 6], 45) for i in range(10)] for j, z in enumerate((.17, .5))]
    elif n == 3: case((.9, .85, .8), "woodl"); [[S.cyl(-1.5 + i * .33, .22, z, .13, .1, R.choice([(.95, .8, .85), (.3, .13, .06), (.97, .95, .9), (.95, .7, .3), (.75, .05, .1)]), 22) or [S.ball(-1.5 + i * .33 + math.cos(k) * .1, .22 + math.sin(k) * .1, z + .115, .018, (.8, .05, .06), seg=7) for k in range(7)] for i in range(10)] if z > .4 else [heap(S, -1.5 + i * .4, .2, z, .34, .2, .13, "bun", 26) for i in range(9)] for z in (.16, .5)]
    elif n == 4: case("white", "white"); [packets(S, z, x0, x1, .26, (4, 5), .07, .14) for z in (.15, .5)]
    elif n == 5: S.box(0, 0, 0, W_, .5, CH, (.70, .05, .06)); S.box(0, -.01, .12, W_ - .2, .02, .66, "", 0, (0, 7))
    elif n == 6: case("wall", "wood"); packets(S, .15, x0, x1, .28); jars(S, .5, x0, x1, .27)
    elif n == 7:
        S.box(0, .02, 0, W_, .5, CH, (.6, .6, .58)); [S.box(-W_ / 2 + (i + .5) * .15, .01, j * .15 + .003, .144, .02, .144, (.85, .88, .86, .2) if (i + j) % 2 else (.12, .38, .36, .2)) for i in range(24) for j in range(6)]; S.box(0, -.03, .85, W_, .55, .05, "steel")
    elif n == 8: case((.88, .86, .82), "dark"); [[S.box(-1.6 + i * .2, .2, z, .1, .06, .1, (.2, .1, .3)) or S.lathe(-1.6 + i * .2, .19, z + .1, [(.0, 0)], "gold", 5) or S.ring(-1.6 + i * .2, .15, z + .15, .04, .012, R.choice(["gold", "steel", "black"]), 16) or S.ball(-1.6 + i * .2, .155, z + .15, .035, "white", 1, .1, 1) for i in range(17)] for z in (.16, .5)]
    elif n == 9: case("paper", "woodl"); fill(S, .5, x0, x1, lambda x, y, z: (S.cyl(x + .05, .2, z, .045, .11, hsv(R.random(), .5, .7), 12), [S.cyl(x + .05 + math.cos(k) * .025, .2 + math.sin(k) * .025, z + .05, .005, .16, hsv(k * .15, .9, .7), 6) for k in range(7)], .11)[2]); packets(S, .15, x0, x1, .27, (5, 6))
    elif n == 10: S.box(0, 0, .05, W_, .5, .78, "white"); [S.box(-1.2 + i * 1.2, -.01, .14, .95, .02, .52, "", 0, (7 if i % 2 == 0 else 1, 6 if i % 2 == 0 else 3)) for i in range(3)]; S.box(0, -.01, .80, W_, .5, .08, (.15, .35, .7)); S.box(0, -.005, 0, W_, .5, .05, "dark")
    elif n == 11: S.box(0, .15, 0, W_, .4, .5, (.30, .55, .68)); S.box(0, .0, .45, W_, .5, .06, "steel"); S.box(0, .05, .5, W_, .5, .06, (.85, .92, .96)); [heap(S, -1.55 + i * .345, .2, .60, .3, .25, .16, "fish", 14) for i in range(10)]
    elif n == 12: S.box(0, .02, 0, W_, .5, CH, "wood"); [S.box(-1.5 + i * .6, .0, .1, .54, .03, .68, "woodl") for i in range(6)]; S.box(0, -.02, .85, W_, .55, .05, (.30, .16, .08, .25))
    else: S.box(0, .02, 0, W_, .5, CH, (.10, .22, .42)); S.box(0, .0, .15, 2.6, .03, .55, "white"); S.text("OPEN DAILY  ·  FRESH STOCK", 0, -.01, .43, .20, (.7, .05, .05))
SW = ["tomato", "onion", "potato", "greens", "brinjal", "carrot", "chilli", "coconut", "orange", "mango", "apple", "lemon", "rice", "dal", "dchilli", "marigold", "jasmine", "rose", "fish", "cabbage", "bun", "laddu", "jute", "white", "saree0", "saree1", "saree2", "saree3", "strip0", "strip1", "covers", "sackprint"]
def swatch(n, S):
    if n in VEG:
        g = {"cabbage": 1., "coconut": 1., "rice": .16, "dal": .16, "jasmine": .42, "chilli": .6, "dchilli": .5, "fish": 1.2, "bun": .9}.get(n, .8); S.box(0, -1, -.3, 4, 2, .1, tuple(e * .35 for e in VEG[n][:3])); k = 340 if g > .3 else 5200
        for i in range(k): veg(S, R.uniform(-.55, .55) * g, R.uniform(-.55, .55) * g, R.uniform(-.06, .05) * g, n)
        return g
    if n == "jute":
        S.box(0, -1, -.1, 4, 2, .1, (.35, .25, .13)); [S.tube([(-.5, -.5 + i * .025, .005 * (i % 2)), (.5, -.5 + i * .025, .005 * (i % 2))], .009, (.55 * R.uniform(.8, 1.1), .42 * R.uniform(.8, 1.1), .24), 5) for i in range(41)]; [S.tube([(-.5 + i * .025, -.5, .006), (-.5 + i * .025, .5, .006)], .008, (.60 * R.uniform(.8, 1.1), .46 * R.uniform(.8, 1.1), .27), 5) for i in range(41)]; return 1.
def flat(n):
    im = Image.new("RGB", (256, 256), "white"); d = ImageDraw.Draw(im); L = Image.open(f"{WORK}/labels.png"); lb = lambda i, j: L.crop((i * 256, j * 256, i * 256 + 256, j * 256 + 256))
    if n.startswith("saree"):
        q = int(n[-1]); bg = [(150, 14, 44), (18, 92, 62), (30, 46, 130), (214, 120, 20)][q]; gold = (226, 176, 72); d.rectangle([0, 0, 256, 256], fill=bg)
        for y in range(8):
            for x in range(8): cx, cy = x * 32 + (y % 2) * 16, y * 24 + 12; d.polygon([(cx, cy - 6), (cx + 5, cy), (cx, cy + 6), (cx - 5, cy)], fill=gold)
        d.rectangle([0, 200, 256, 248], fill=[(20, 80, 50), (150, 20, 50), (180, 30, 90), (120, 14, 40)][q]); [d.polygon([(x * 32, 246), (x * 32 + 16, 206), (x * 32 + 32, 246)], fill=gold) for x in range(8)]; d.rectangle([0, 196, 256, 202], fill=gold); d.rectangle([0, 246, 256, 252], fill=gold)
        for x in range(256):      # folds
            k = .78 + .22 * math.sin(x * math.pi * 2 / 64) + .06 * math.sin(x * math.pi * 2 / 25.6); c = im.crop((x, 0, x + 1, 256)).point(lambda v: int(min(255, v * k))); im.paste(c, (x, 0))
    elif n.startswith("strip"):      # hanging sachets: 4 strips side by side, 4 sachets each
        q = int(n[-1])
        for x in range(4):
            for y in range(4): im.paste(lb((x * 2 + q) % 8, (x + q) % 4).resize((62, 58), Image.LANCZOS), (x * 64 + 1, y * 64 + 3)); d.rectangle([x * 64 + 1, y * 64, x * 64 + 62, y * 64 + 3], fill=(215, 215, 215))
    elif n == "covers": [im.paste(lb((x + y * 3) % 8, 5 if y % 2 == 0 else 6 if x < 2 else 5).resize((82, 124), Image.LANCZOS), (x * 85 + 1, y * 128 + 2)) for x in range(3) for y in range(2)]
    elif n == "sackprint": im = Image.open(f"{WORK}/s_jute.png").convert("RGB").point(lambda v: int(120 + v * .52)); d = ImageDraw.Draw(im); d.ellipse([48, 60, 208, 200], outline=(180, 20, 20), width=8); d.text((128, 112), "PONNI", font=font(48), fill=(180, 20, 20), anchor="mm"); d.text((128, 156), "RICE 25 KG", font=font(26), fill=(20, 60, 140), anchor="mm")
    im.save(f"{WORK}/s_{n}.png")
if __name__ == "__main__":
    R0 = R
    for i in range(32):
        if (ONLY and f"w{i}" not in ONLY) or (not ONLY and os.path.exists(f"{WORK}/w{i}.png")): continue
        reset(); R = random.Random(100 + i); S = Scene(); shelves(i, S); render(S, f"w{i}", 768, 448, W, H)
    for i in range(14):
        if (ONLY and f"c{i}" not in ONLY) or (not ONLY and os.path.exists(f"{WORK}/c{i}.png")): continue
        reset(); R = random.Random(200 + i); S = Scene(); counter(i, S); render(S, f"c{i}", 1024, 256, CW, CH, bright=1.15)
    for n in SW:
        if (ONLY and n not in ONLY) or (not ONLY and os.path.exists(f"{WORK}/s_{n}.png")): continue
        if n in VEG or n == "jute": reset(); R = random.Random(n); S = Scene(); g = swatch(n, S); render(S, f"s_{n}", 256, 256, g, g, True, .8)
        else: flat(n)
    if ONLY and "atlas" not in ONLY: sys.exit()
    # 4096 x 4096: shelves 4 x 8 at the left top, counters down the right side, heaps and cloth below and in the corner
    A = Image.new("RGB", (4096, 4096), (128, 128, 128))
    def put(p, x, y, w, h): A.paste(Image.open(p).convert("RGB").resize((w, h)), (x, y))
    for i in range(32): put(f"{WORK}/w{i}.png", i % 4 * 768, i // 4 * 448, 768, 448)
    for i in range(14): put(f"{WORK}/c{i}.png", 3072, i * 256, 1024, 256)
    for i, n in enumerate(SW): put(f"{WORK}/s_{n}.png", i % 16 * 256, 3584 + i // 16 * 256, 256, 256)
    A.save(f"{OUT}/goods.jpg", quality=88, subsampling=0); print("saved", os.path.getsize(f"{OUT}/goods.jpg"))
