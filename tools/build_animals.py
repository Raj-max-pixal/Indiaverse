"""Sculpts INDIAVERSE animals from code: smooth volumes round a skeleton, turned into skinned meshes.
usage: python build_animals.py <out dir>        needs numpy, pillow, scikit-image
Every bone keeps an identity rest rotation, as with the people. COLOR_0: rgb = colour, a = how much the coat colour tints it."""
import io, sys
import numpy as np
from PIL import Image
from skimage.measure import marching_cubes
from glb import Glb

OUT = sys.argv[1]


def cone(p, a, b, ra, rb, sx=1.):
    """Distance to a tapered capsule; sx < 1 makes it narrower from side to side."""
    a, b = np.array(a, float), np.array(b, float); q = p - a; d = b - a; q = q.copy(); q[:, 0] /= sx; d = d.copy(); d[0] /= sx
    t = np.clip(q @ d / max(d @ d, 1e-9), 0, 1); return (np.linalg.norm(q - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)) * min(sx, 1.)


class Animal:
    def __init__(s, name, bones, prims, step, k, colour, eye, extra=(), kw=None):
        s.name, s.bones, s.prims, s.step, s.k, s.colour, s.eye, s.extra, s.kw = name, bones, prims, step, k, colour, eye, extra, kw or k * 1.6

    def field(s, p, weights=False):
        bi = {b[0]: i for i, b in enumerate(s.bones)}
        D = np.stack([cone(p, *q[1:5], q[5] if len(q) > 5 else 1.) for q in s.prims], 1); m = D.min(1, keepdims=True)
        f = m[:, 0] - s.k * np.log(np.exp(-(D - m) / s.k).sum(1))
        if not weights: return f
        e = np.exp(-(D - m) / s.kw); W = np.zeros((len(p), len(s.bones)))
        for i, q in enumerate(s.prims): W[:, bi[q[0]]] += e[:, i]
        return f, W / W.sum(1, keepdims=True), D

    def build(s):
        P = np.array([q[i] for q in s.prims for i in (1, 2)], float); r = max(max(q[3], q[4]) for q in s.prims)
        lo, hi = P.min(0) - r * .9 - s.step * 3, P.max(0) + r * .9 + s.step * 3; n = np.ceil((hi - lo) / s.step).astype(int) + 1
        g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * s.step for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
        f = np.concatenate([s.field(c) for c in np.array_split(g, max(1, len(g) // 200000))]).reshape(n)
        v, t, _, _ = marching_cubes(f, 0, spacing=(s.step,) * 3); v = v + lo
        for _ in range(2):                                                       # onto the true surface
            e = 1e-4; G = np.stack([(s.field(v + e * np.eye(3)[i]) - s.field(v - e * np.eye(3)[i])) / (2 * e) for i in range(3)], 1)
            N = G / np.maximum(np.linalg.norm(G, axis=1, keepdims=True), 1e-9); v = v - N * s.field(v)[:, None].clip(-s.step, s.step)
        fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        if (fn * N[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        _, W, D = s.field(v, True); col = s.colour(v, N, D, s)
        o = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, o, 1); w /= w.sum(1, keepdims=True)
        L = np.array([.0, 0, 1]); side = np.abs(N[:, 0]); u = np.stack([v[:, 2], np.where(side > .5, v[:, 1], np.abs(v[:, 0]) + v[:, 1] * .3)], 1)
        out = Glb(); fur = out.texture(FUR, name="fur"); mat = out.material("coat", tex=fur, rough=.92); eye = out.material("eye", rough=.08)
        prim = [out.primitive(v, N, u * s.fur, col, t, mat, o, w)]
        for c, rr, b, cl in [(c, rr, b, cl) for c, rr, b, cl in s.eyes()]:
            sv, sn, st = sphere(c, rr); j = np.zeros((len(sv), 4), int); j[:, 0] = b; ww = np.zeros((len(sv), 4)); ww[:, 0] = 1
            cc = np.ones((len(sv), 4)); cc[:, :3] = cl; prim.append(out.primitive(sv, sn, sv[:, :2], cc, st, eye, j, ww))
        pos = {b[0]: np.array(b[2], float) for b in s.bones}; bi = {b[0]: i for i, b in enumerate(s.bones)}
        for n_, par, p in s.bones: out.nodes.append({"name": n_, "translation": (pos[n_] - (pos[par] if par else 0)).tolist()})
        for i, b in enumerate(s.bones):
            ch = [bi[c[0]] for c in s.bones if c[1] == b[0]]
            if ch: out.nodes[i]["children"] = ch
        inv = np.tile(np.eye(4, dtype="f4"), (len(s.bones), 1, 1))
        for i, b in enumerate(s.bones): inv[i, 3, :3] = -pos[b[0]]
        out.skins.append({"joints": list(range(len(s.bones))), "inverseBindMatrices": out.accessor(inv.reshape(-1, 16), "MAT4"), "skeleton": 0})
        out.meshes.append({"name": s.name, "primitives": prim}); out.nodes.append({"name": s.name, "mesh": 0, "skin": 0})
        out.save(f"{OUT}/{s.name}.glb", [0, len(out.nodes) - 1]); print(s.name, len(v), "vertices", len(t), "triangles")

    def eyes(s):
        hb = [b[0] for b in s.bones].index("head")
        for sx in (1, -1):
            c, r, iris = s.eye; q = np.array([c[0] * sx, c[1], c[2]]); d = np.array([sx * .75, .08, .62]); d /= np.linalg.norm(d)
            for _ in range(12): q = q - d * (s.field(q[None])[0] + r * .45) * .8          # sit in the skin, a little proud of it
            yield q, r, hb, iris
            yield q + np.array([sx * r * .52, r * .05, r * .50]) * .72, r * .62, hb, (.012, .010, .010)


def sphere(c, r, n=12):
    th, ph = np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, np.pi, n // 2 + 1)); N = np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], -1)
    h, w = th.shape; i = np.arange(h * w).reshape(h, w); a, b, d, e = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
    t = np.concatenate([np.stack([a, b, d], -1).reshape(-1, 3), np.stack([a, d, e], -1).reshape(-1, 3)]); return N.reshape(-1, 3) * r + c, N.reshape(-1, 3), t


def fur_texture(n=512):
    r = np.random.default_rng(5); a = np.zeros((n, n))
    for amp, sx, sy in ((1., 34, 1.3), (.7, 18, .9), (.5, 60, 4.)):              # streaks that run along the body
        x = r.normal(size=(n, n)); fx, fy = np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n)); q = np.fft.ifft2(np.fft.fft2(x) * np.exp(-2 * np.pi ** 2 * ((fx * sx) ** 2 + (fy * sy) ** 2))).real; a += amp * q / q.std()
    a = (a / a.std()).clip(-2.4, 2.4); im = Image.fromarray((np.clip(.84 + a * .075, 0, 1) * 255).astype("u1")).convert("RGB"); b = io.BytesIO(); im.save(b, "JPEG", quality=88); return b.getvalue()


FUR = fur_texture()
mix = lambda a, b, t: a * (1 - t[:, None]) + b * t[:, None]
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
rgb = lambda *c: np.array([*c, 1.]) if len(c) == 3 else np.array(c, float)


def noise(p, f, seed=1):
    r = np.random.default_rng(seed); s = np.zeros(len(p))
    for _ in range(9): d = r.normal(size=3); s += np.sin(p @ (d / np.linalg.norm(d)) * f * r.uniform(.6, 1.6) + r.uniform(0, 6.28))
    return s / 3.


def legs(J, q):
    """Bones and volumes for four legs. J: joints of the front and hind leg on the left side; q: radii."""
    B, S = [], []
    for s, sx in (("L", 1), ("R", -1)):
        m = lambda p: (p[0] * sx, p[1], p[2])
        for f, par in (("f", "chest"), ("h", "body")):
            a, b, c, d, e = [m(x) for x in J[f]]; r = q[f]
            B += [(f + "u" + s, par, a), (f + "l" + s, f + "u" + s, b), (f + "p" + s, f + "l" + s, c)]
            S += [(f + "u" + s, a, b, r[0], r[1], .62), (f + "l" + s, b, c, r[1], r[2]), (f + "p" + s, c, d, r[2], r[3]), (f + "p" + s, d, e, r[4], r[4] * .82)]
    return B, S


def dog():
    B, S = legs({"f": [(.066, .400, .175), (.070, .255, .140), (.070, .085, .165), (.070, .026, .168), (.070, .020, .204)],
                 "h": [(.055, .405, -.190), (.078, .270, -.140), (.074, .150, -.262), (.074, .028, -.236), (.074, .020, -.198)]},
                {"f": (.060, .034, .0205, .0195, .0225), "h": (.074, .038, .0190, .0185, .0215)})
    B = [("body", None, (0, .42, -.08)), ("chest", "body", (0, .43, .06)), ("neck", "chest", (0, .475, .205)), ("head", "neck", (0, .610, .285)), ("earL", "head", (.040, .672, .270)), ("earR", "head", (-.040, .672, .270)),
         ("tail1", "body", (0, .455, -.275)), ("tail2", "tail1", (0, .500, -.355)), ("tail3", "tail2", (0, .590, -.385))] + B
    S += [("body", (0, .425, -.20), (0, .428, -.05), .080, .076, .80), ("chest", (0, .418, .03), (0, .398, .165), .094, .098, .78), ("chest", (0, .440, .10), (0, .455, .18), .080, .068, .85), ("body", (0, .445, -.10), (0, .455, .02), .062, .066, .8),
          ("neck", (0, .445, .180), (0, .575, .262), .074, .053, .86), ("neck", (0, .500, .175), (0, .600, .262), .050, .044, .85),
          ("head", (0, .618, .278), (0, .622, .318), .058, .050, .96), ("head", (0, .604, .335), (0, .584, .425), .035, .0195, .92), ("head", (0, .584, .335), (0, .566, .405), .024, .013, .9), ("head", (0, .592, .428), (0, .594, .432), .0135, .012, 1.1),
          ("head", (.028, .612, .300), (.018, .600, .330), .026, .020), ("head", (-.028, .612, .300), (-.018, .600, .330), .026, .020),
          ("tail1", (0, .455, -.270), (0, .502, -.352), .027, .023), ("tail2", (0, .502, -.352), (0, .590, -.385), .023, .021), ("tail3", (0, .590, -.385), (0, .655, -.335), .021, .009)]
    for s, x in (("L", 1), ("R", -1)): S += [("ear" + s, (x * .036, .655, .272), (x * .052, .712, .270), .0185, .0100, 1.), ("ear" + s, (x * .052, .712, .270), (x * .056, .738, .274), .0100, .0030)]

    def colour(v, n, D, s):
        c = np.tile(rgb(1, 1, 1, 1), (len(v), 1)); w = rgb(.93, .89, .82, 0); x, y, z = v.T
        belly = step(.35, .85, -n[:, 1]) * step(.30, .36, y); front = step(.10, .02, np.abs(x)) * step(.5, .9, n[:, 2]) * step(.50, .44, y) * step(.16, .20, z)
        c = mix(c, w, np.maximum(belly, front) * .9); c = mix(c, w, step(.095, .055, y + noise(v, 40, 2) * .012)); c = mix(c, w, step(.045, .02, np.linalg.norm(v - [0, .655, -.335], axis=1) - .02) * .9)
        muz = step(.352, .392, z) * step(.52, .56, y); c = mix(c, rgb(.30, .22, .17, .35), muz * .75); c[:, :3] *= (1 - .22 * step(.40, .52, y) * step(.05, -.25, z) - .05 * noise(v, 22)).clip(.6, 1.1)[:, None]
        c = mix(c, rgb(.018, .016, .016, 0), step(.421, .428, z) * step(.580, .586, y)); mouth = step(.0045, .0015, np.abs(y - (.5745 + (z - .36) * -.10))) * step(.345, .36, z); c = mix(c, rgb(.05, .03, .03, 0), mouth * .9)
        eye = np.minimum(np.linalg.norm(v - [.0300, .621, .322], axis=1), np.linalg.norm(v - [-.0300, .621, .322], axis=1)); c = mix(c, rgb(.06, .045, .04, 0), step(.0165, .0105, eye) * .85)
        inner = step(.5, .9, n[:, 2]) * step(.675, .69, y); c = mix(c, rgb(.70, .50, .45, .15), inner * .7); return c
    a = Animal("dog", B, S, .0065, .0095, colour, ((.0290, .6215, .3215), .0098, (.20, .095, .03)), kw=.017); a.fur = 3.2; return a


def cat():
    B, S = legs({"f": [(.036, .215, .100), (.038, .135, .080), (.038, .045, .096), (.038, .014, .098), (.038, .012, .117)],
                 "h": [(.030, .218, -.105), (.045, .145, -.070), (.042, .078, -.145), (.042, .015, -.128), (.042, .012, -.106)]},
                {"f": (.033, .019, .0125, .0115, .0130), "h": (.043, .022, .0120, .0110, .0125)})
    B = [("body", None, (0, .225, -.04)), ("chest", "body", (0, .230, .04)), ("neck", "chest", (0, .252, .120)), ("head", "neck", (0, .306, .155)), ("earL", "head", (.026, .345, .150)), ("earR", "head", (-.026, .345, .150)),
         ("tail1", "body", (0, .240, -.150)), ("tail2", "tail1", (0, .265, -.225)), ("tail3", "tail2", (0, .320, -.285))] + B
    S += [("body", (0, .226, -.115), (0, .224, -.02), .047, .047, .84), ("chest", (0, .222, .02), (0, .218, .095), .049, .049, .82), ("body", (0, .236, -.05), (0, .238, .03), .036, .036, .85),
          ("neck", (0, .240, .100), (0, .292, .145), .040, .032, .9), ("head", (0, .309, .152), (0, .308, .168), .0385, .036, 1.06), ("head", (0, .294, .186), (0, .292, .199), .0195, .0135, 1.12), ("head", (.010, .291, .198), (.011, .290, .203), .0100, .0085), ("head", (-.010, .291, .198), (-.011, .290, .203), .0100, .0085), ("head", (0, .280, .180), (0, .279, .194), .012, .008, 1.1),
          ("tail1", (0, .238, -.145), (0, .262, -.222), .0145, .0125), ("tail2", (0, .262, -.222), (0, .320, -.285), .0125, .0120), ("tail3", (0, .320, -.285), (0, .400, -.300), .0120, .0085)]
    for s, x in (("L", 1), ("R", -1)): S += [("ear" + s, (x * .024, .334, .152), (x * .032, .369, .150), .0145, .0028)]

    def colour(v, n, D, s):
        c = np.tile(rgb(1, 1, 1, 1), (len(v), 1)); x, y, z = v.T; w = rgb(.95, .92, .87, 0)
        st = np.sin(z * 175 + noise(v, 30, 4) * 1.1); top = step(.17, .24, y) * step(-.6, .1, n[:, 1]); c[:, :3] *= (1 - .52 * step(.15, .75, st) * top)[:, None]
        leg = step(.17, .13, y); c[:, :3] *= (1 - .42 * leg * step(.3, .8, np.sin(y * 210)))[:, None]; ring = step(-.14, -.17, z); c[:, :3] *= (1 - .4 * ring * step(.2, .8, np.sin(y * 150 + z * 60)))[:, None]
        c = mix(c, w, np.maximum(step(.3, .8, -n[:, 1]) * step(.12, .16, y), step(.185, .194, z) * step(.302, .292, y))); c = mix(c, w, step(.030, .018, y)); c = mix(c, w, step(.03, .015, np.abs(x)) * step(.4, .8, n[:, 2]) * step(.27, .24, y) * step(.10, .12, z))
        c = mix(c, rgb(.62, .30, .28, 0), step(.0052, .0030, np.linalg.norm((v - [0, .2985, .2135]) * [.8, 1.3, .6], axis=1))); c = mix(c, rgb(.08, .05, .05, 0), step(.0022, .0006, np.abs(x)) * step(.296, .293, y) * step(.283, .286, y) * step(.200, .206, z))
        eye = np.minimum(np.linalg.norm(v - [.0175, .3135, .190], axis=1), np.linalg.norm(v - [-.0175, .3135, .190], axis=1)); c = mix(c, rgb(.05, .04, .04, 0), step(.0118, .0088, eye) * .9)
        c = mix(c, rgb(.80, .55, .50, 0), step(.5, .9, n[:, 2]) * step(.344, .350, y) * .8); return c
    a = Animal("cat", B, S, .0038, .0052, colour, ((.0165, .3135, .1890), .0082, (.45, .52, .08)), kw=.010); a.fur = 5.5; return a


def cow():
    """The humped cattle of Indian streets."""
    B, S = legs({"f": [(.17, .86, .42), (.18, .58, .37), (.18, .30, .40), (.18, .07, .40), (.18, .045, .43)], "h": [(.15, .88, -.56), (.20, .64, -.46), (.19, .40, -.66), (.19, .07, -.62), (.19, .045, -.585)]},
                {"f": (.150, .078, .050, .046, .058), "h": (.185, .095, .052, .046, .058)})
    B = [("body", None, (0, .95, -.15)), ("chest", "body", (0, .97, .25)), ("neck", "chest", (0, 1.05, .58)), ("head", "neck", (0, 1.24, .88)), ("earL", "head", (.10, 1.30, .86)), ("earR", "head", (-.10, 1.30, .86)),
         ("tail1", "body", (0, 1.10, -.78)), ("tail2", "tail1", (0, .82, -.84)), ("tail3", "tail2", (0, .52, -.84))] + B
    S += [("body", (0, .92, -.50), (0, .90, -.05), .235, .275, .90), ("chest", (0, .90, .02), (0, .90, .36), .275, .235, .84), ("body", (0, 1.05, -.62), (0, 1.07, -.2), .135, .13, .9), ("chest", (0, 1.16, .24), (0, 1.27, .28), .125, .085, .62), ("body", (.12, 1.05, -.62), (.12, 1.0, -.70), .07, .05), ("body", (-.12, 1.05, -.62), (-.12, 1.0, -.70), .07, .05),
          ("neck", (0, 1.00, .42), (0, 1.19, .80), .175, .115, .66), ("neck", (0, .82, .42), (0, 1.05, .74), .105, .045, .24), ("chest", (0, .72, .36), (0, .80, .46), .09, .08, .25),
          ("head", (0, 1.245, .86), (0, 1.20, .98), .108, .092, .92), ("head", (0, 1.18, .98), (0, 1.045, 1.17), .085, .064, .90), ("head", (0, 1.035, 1.175), (0, 1.02, 1.195), .062, .056, 1.12),
          ("tail1", (0, 1.10, -.76), (0, .82, -.84), .034, .022), ("tail2", (0, .82, -.84), (0, .52, -.84), .022, .018), ("tail3", (0, .52, -.84), (0, .36, -.83), .030, .034)]
    for s, x in (("L", 1), ("R", -1)):
        S += [("ear" + s, (x * .10, 1.290, .855), (x * .19, 1.255, .845), .032, .044, 1.), ("ear" + s, (x * .19, 1.255, .845), (x * .265, 1.215, .845), .044, .012)]
        S += [("head", (x * .062, 1.325, .855), (x * .125, 1.42, .835), .032, .024), ("head", (x * .125, 1.42, .835), (x * .135, 1.52, .86), .024, .015), ("head", (x * .135, 1.52, .86), (x * .112, 1.60, .895), .015, .005)]

    def colour(v, n, D, s):
        c = np.tile(rgb(1, 1, 1, 1), (len(v), 1)); x, y, z = v.T; c[:, :3] *= (1 - .20 * step(.95, 1.25, y) * step(.1, .3, z) * step(.75, .5, z) - .05 * noise(v, 9)).clip(.55, 1.06)[:, None]; c[:, :3] *= (1 - .30 * step(.45, .15, y))[:, None]
        c = mix(c, rgb(.14, .12, .11, 0), step(1.150, 1.185, z)); c = mix(c, rgb(.10, .085, .075, 0), step(.115, .09, y)); c = mix(c, rgb(.08, .07, .07, .0), step(.56, .46, y) * step(-.76, -.80, z))
        horn = step(1.335, 1.365, y) * step(.70, .78, z); c = mix(c, mix(np.tile(rgb(.42, .36, .28, 0), (len(v), 1)), rgb(.08, .07, .06, 0), step(1.42, 1.56, y)), horn)
        for sx in (1, -1): c = mix(c, rgb(.06, .05, .05, 0), step(.034, .022, np.linalg.norm(v - [sx * .083, 1.225, .968], axis=1)) * .9); c = mix(c, rgb(.02, .02, .02, 0), step(.016, .009, np.linalg.norm(v - [sx * .036, 1.045, 1.243], axis=1)))
        c = mix(c, rgb(.62, .45, .42, 0), step(.4, .8, n[:, 2]) * step(.12, .15, np.abs(x)) * step(1.16, 1.18, y) * step(.95, .9, z) * .6); return c
    a = Animal("cow", B, S, .0165, .024, colour, ((.081, 1.226, .966), .0205, (.05, .03, .02)), kw=.045); a.fur = 1.3; return a


def goat():
    B, S = legs({"f": [(.075, .52, .22), (.080, .36, .195), (.080, .18, .215), (.080, .045, .215), (.080, .028, .230)], "h": [(.068, .53, -.27), (.088, .39, -.21), (.084, .24, -.33), (.084, .045, -.31), (.084, .028, -.293)]},
                {"f": (.072, .038, .0230, .0205, .0265), "h": (.090, .045, .0230, .0205, .0265)})
    B = [("body", None, (0, .56, -.08)), ("chest", "body", (0, .57, .12)), ("neck", "chest", (0, .63, .28)), ("head", "neck", (0, .82, .39)), ("earL", "head", (.055, .845, .375)), ("earR", "head", (-.055, .845, .375)),
         ("tail1", "body", (0, .64, -.37)), ("tail2", "tail1", (0, .69, -.40)), ("tail3", "tail2", (0, .73, -.415))] + B
    S += [("body", (0, .545, -.23), (0, .530, -.02), .118, .138, .84), ("chest", (0, .540, .03), (0, .535, .19), .138, .118, .80), ("body", (0, .615, -.28), (0, .620, .05), .070, .072, .85), ("neck", (0, .59, .20), (0, .79, .355), .088, .055, .78),
          ("head", (0, .822, .372), (0, .806, .430), .058, .050, .88), ("head", (0, .800, .435), (0, .742, .520), .043, .030, .86), ("head", (0, .738, .524), (0, .734, .532), .029, .026, 1.02), ("head", (0, .705, .480), (0, .640, .478), .016, .005),
          ("tail1", (0, .635, -.36), (0, .69, -.40), .028, .024), ("tail2", (0, .69, -.40), (0, .73, -.415), .024, .015), ("tail3", (0, .73, -.415), (0, .745, -.42), .015, .008)]
    for s, x in (("L", 1), ("R", -1)):
        S += [("ear" + s, (x * .050, .842, .372), (x * .098, .790, .375), .018, .027), ("ear" + s, (x * .098, .790, .375), (x * .112, .715, .382), .027, .011), ("head", (x * .026, .868, .370), (x * .040, .935, .335), .0165, .0130), ("head", (x * .040, .935, .335), (x * .056, .985, .275), .0130, .0045)]

    def colour(v, n, D, s):
        c = np.tile(rgb(1, 1, 1, 1), (len(v), 1)); x, y, z = v.T; w = rgb(.94, .90, .83, 0); p = noise(v, 13, 8); c = mix(c, w, step(.35, .75, p) * step(.25, .35, y)); c[:, :3] *= (1 - .06 * noise(v, 30))[:, None]
        c = mix(c, w, step(.018, .010, np.abs(x)) * step(.40, .43, z) * step(.76, .78, y)); c = mix(c, rgb(.10, .08, .07, 0), step(.052, .040, y)); c = mix(c, rgb(.12, .09, .08, .0), step(.545, .553, z))
        c = mix(c, rgb(.30, .25, .20, 0), step(.878, .892, y))
        for sx in (1, -1): c = mix(c, rgb(.05, .04, .04, 0), step(.021, .014, np.linalg.norm(v - [sx * .043, .818, .432], axis=1)) * .9)
        return c
    a = Animal("goat", B, S, .0085, .0125, colour, ((.0415, .8185, .4305), .0118, (.55, .36, .10)), kw=.022); a.fur = 2.4; return a


def parrot():
    """Rose-ringed parakeet, about 40 cm with its tail."""
    B = [("body", None, (0, .075, 0)), ("head", "body", (0, .145, .012)), ("wingL", "body", (.026, .115, .005)), ("wingR", "body", (-.026, .115, .005)), ("tail1", "body", (0, .040, -.030))]
    S = [("body", (0, .060, -.008), (0, .105, .006), .026, .030, .95), ("body", (0, .105, .006), (0, .135, .012), .027, .021), ("head", (0, .150, .014), (0, .152, .022), .0205, .018), ("head", (0, .152, .038), (0, .141, .047), .0085, .0040, .8), ("head", (0, .141, .036), (0, .138, .041), .0055, .0040, .8),
         ("tail1", (0, .046, -.024), (0, -.045, -.075), .0145, .0085, .8), ("tail1", (0, -.045, -.075), (0, -.170, -.140), .0085, .0022, .8), ("body", (.011, .042, .004), (.012, .012, .010), .0060, .0035), ("body", (-.011, .042, .004), (-.012, .012, .010), .0060, .0035),
         ("body", (.012, .008, .002), (.012, .006, .024), .0035, .0025), ("body", (-.012, .008, .002), (-.012, .006, .024), .0035, .0025)]
    for s, x in (("L", 1), ("R", -1)): S += [("wing" + s, (x * .029, .116, .010), (x * .027, .066, -.020), .0140, .0150, .42), ("wing" + s, (x * .027, .066, -.020), (x * .010, .000, -.054), .0150, .0045, .42)]

    def colour(v, n, D, s):
        x, y, z = v.T; c = np.tile(rgb(.20, .56, .10, 0), (len(v), 1)); c = mix(c, rgb(.46, .72, .16, 0), step(.2, .8, n[:, 2]) * step(.13, .10, y)); wing = np.array([q[0].startswith("wing") for q in s.prims])[D.argmin(1)]
        c = mix(c, rgb(.07, .36, .09, 0), wing * (step(.09, .02, y) * .9 + .1)); c = mix(c, rgb(.05, .36, .52, 0), step(-.03, -.12, y) * .8); c = mix(c, rgb(.42, .78, .20, 0), step(.142, .150, y))
        ring = step(.0035, .0015, np.abs(y - .1345 - (z - .01) * .35)); c = mix(c, rgb(.04, .03, .03, 0), ring * step(.004, .012, z)); c = mix(c, rgb(.85, .30, .36, 0), step(.0045, .0020, np.abs(y - .1310 - (z - .01) * .35)) * step(.004, -.004, z)); c = mix(c, rgb(.80, .05, .04, 0), step(.034, .037, z) * step(.13, .136, y)); c = mix(c, rgb(.45, .40, .36, 0), step(.044, .036, y) * step(-.012, -.006, z))
        c[:, :3] *= (1 - .10 * noise(v, 220))[:, None]; return c
    a = Animal("parrot", B, S, .0021, .0024, colour, ((.0150, .1555, .0265), .0040, (.80, .66, .42)), kw=.003); a.fur = 9.; return a


for f in (dog, cat, cow, goat, parrot):
    if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f().build()
