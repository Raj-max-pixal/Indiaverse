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


def quad(name, h, bl, rb, rc, neck, head, leg, tail, ear, eye, colour, step_, fur, hump=0., extra=lambda s, x: [], more=(), sx=.82, toe=.05):
    """Any four-legged animal from a few measures: hip height, half length of the body, thickness behind and at the chest,
    neck (rise, reach, radius at the bottom, radius at the head), head (length, radius, muzzle radius, drop), leg radii, tail (length, radius, droop), ear (out, up, radius)."""
    c = h + rb * .28; zf, zh = bl * .62, -bl * .78; wx = rc * .50
    J = {"f": [(wx * .95, h * .92, zf + .02), (wx, h * .60, zf - h * .05), (wx, h * .30, zf), (wx, h * .075, zf), (wx, h * .045, zf + toe)], "h": [(wx * .85, h * .94, zh), (wx * 1.15, h * .66, zh + h * .10), (wx * 1.08, h * .40, zh - h * .11), (wx * 1.08, h * .075, zh - h * .07), (wx * 1.08, h * .045, zh - h * .07 + toe)]}
    r = leg; B, S = legs(J, {"f": (r * 2.1, r * 1.15, r * .74, r * .70, r * .86), "h": (r * 2.6, r * 1.35, r * .78, r * .72, r * .86)})
    n0 = np.array([0, c + rc * .35, zf + rc * .45]); n1 = n0 + [0, neck[0], neck[1]]; m = n1 + [0, -head[3], head[0]]
    t0 = np.array([0, c + rb * .45, zh - rb * .75]); td = np.array([0, -np.sin(tail[2]), -np.cos(tail[2])]) * tail[0] / 3; T = [t0 + td * i for i in range(4)]
    B = [("body", None, (0, c, -bl * .2)), ("chest", "body", (0, c, bl * .25)), ("neck", "chest", tuple(n0)), ("head", "neck", tuple(n1)), ("earL", "head", (head[1] * .7, n1[1] + head[1] * .7, n1[2])), ("earR", "head", (-head[1] * .7, n1[1] + head[1] * .7, n1[2])),
         ("tail1", "body", tuple(T[0])), ("tail2", "tail1", tuple(T[1])), ("tail3", "tail2", tuple(T[2]))] + B
    S += [("body", (0, c, zh + rb * .4), (0, c - rb * .05, -bl * .02), rb, (rb + rc) / 2, sx), ("chest", (0, c - rc * .04, bl * .05), (0, c - rc * .06, zf), rc, rc * .92, sx), ("chest", (0, c + rc * .45 + hump, bl * .30), (0, c + rc * .40, bl * .55), rc * .55, rc * .5, .8),
          ("neck", tuple(n0 - [0, rc * .25, rc * .4]), tuple(n1), neck[2], neck[3], .85), ("head", tuple(n1), tuple(n1 * .55 + m * .45), head[1], head[1] * .84, .95), ("head", tuple(n1 * .55 + m * .45), tuple(m), (head[1] + head[2]) * .46, head[2], .95),
          ("tail1", tuple(T[0]), tuple(T[1]), tail[1], tail[1] * .85), ("tail2", tuple(T[1]), tuple(T[2]), tail[1] * .85, tail[1] * .75), ("tail3", tuple(T[2]), tuple(T[3]), tail[1] * .75, tail[1] * (.95 if tail[1] < .03 else .6))]
    for s, x in (("L", 1), ("R", -1)):
        a = np.array([x * head[1] * .72, n1[1] + head[1] * .62, n1[2] - head[1] * .1]); e = a + [x * ear[0], ear[1], -abs(ear[0]) * .15]; S += [("ear" + s, tuple(a), tuple(e), ear[2], ear[2] * .45, .5 if ear[2] > .1 else 1.)]; S += extra(n1, x)
    S += list(more); ey = n1 * .62 + m * .38 + [head[1] * .62, head[1] * .30, 0]
    def col(v, n, D, s): c_ = np.tile(rgb(1, 1, 1, 1), (len(v), 1)); return colour(c_, v, n, dict(c=c, h=h, n1=n1, m=m, zh=zh, zf=zf, rb=rb, eye=ey, head=head, tail=T[3]))
    a = Animal(name, B, S, step_, step_ * 1.45, col, (tuple(ey), head[1] * eye[0], eye[1]), kw=step_ * 2.7); a.fur = fur; return a


WHITE = lambda t=0: rgb(.94, .91, .84, t)
def dark_nose(c, v, q, r=.55): return mix(c, rgb(.05, .04, .04, 0), step(q["m"][2] + q["head"][2] * (1 - r), q["m"][2] + q["head"][2], v[:, 2]) * step(q["m"][1] - .02, q["m"][1] + q["head"][2] * .4, v[:, 1]) * step(q["n1"][2], q["n1"][2] + .01, v[:, 2]))
def belly(c, v, n, q, k=.95): return mix(c, WHITE(), np.maximum(step(.35, .85, -n[:, 1]) * step(q["h"] * .45, q["h"] * .6, v[:, 1]), step(q["c"] * .3, q["c"] * .15, v[:, 1]) * .5) * k)


def tiger():
    def colour(c, v, n, q):
        x, y, z = v.T; c = belly(c, v, n, q); w = np.sin(z * 34 + noise(v, 7, 3) * 1.7 + np.abs(x) * 6); s = step(.62, .82, w) * step(-.55, .15, n[:, 1] + noise(v, 9, 5) * .3); c = mix(c, rgb(.05, .04, .03, 0), s * step(q["h"] * .25, q["h"] * .5, y))
        c = mix(c, rgb(.05, .04, .03, 0), step(.5, .8, np.sin(y * 60 + z * 8)) * step(q["h"] * .8, q["h"] * .5, y) * .8 * step(-.2, .3, np.abs(n[:, 0]))); r = np.linalg.norm(v - q["m"], axis=1); c = mix(c, WHITE(), step(q["head"][2] * 1.9, q["head"][2] * 1.3, r) * step(.1, .5, -n[:, 1] + .35)); return dark_nose(c, v, q, .22)
    return quad("tiger", .62, .72, .20, .235, (.20, .30, .165, .125), (.20, .135, .070, .05), .066, (.95, .030, .75), (.045, .06, .040), (.13, (.75, .50, .08)), colour, .0135, 1.6, toe=.06)


def leopard():
    def colour(c, v, n, q):
        x, y, z = v.T; c = belly(c, v, n, q); p = np.stack([np.abs(x) * 1.0 + y * .2, y, z], 1) * 15.; g = np.floor(p); b = np.full(len(v), 9.)
        for d in np.ndindex(2, 2, 2):
            k = np.floor(p - .5) + d; o = np.modf(np.abs(np.sin(k @ np.array([[12.9, 39.3, 73.1], [78.2, 11.1, 52.2], [37.7, 83.1, 9.2]])) * 4375.85))[0]; b = np.minimum(b, np.linalg.norm(p - (k + .2 + .6 * o), axis=1))
        ring = step(.40, .34, b) * step(.14, .20, b); c = mix(c, rgb(.05, .04, .03, 0), ring * step(-.7, -.2, n[:, 1])); return dark_nose(c, v, q, .22)
    return quad("leopard", .50, .60, .145, .165, (.15, .24, .115, .090), (.155, .100, .052, .04), .046, (.85, .024, .7), (.035, .045, .030), (.14, (.70, .62, .15)), colour, .0105, 2.0, toe=.05)


def deer():
    def antler(n1, x):
        a = n1 + [x * .035, .075, -.03]; b = a + [x * .07, .17, -.12]; d = b + [x * .02, .24, .06]; return [("head", tuple(a), tuple(b), .016, .013), ("head", tuple(b), tuple(d), .013, .006), ("head", tuple(a + [0, .05, -.02]), tuple(a + [x * .02, .13, .07]), .011, .005), ("head", tuple(b), tuple(b + [x * .05, .12, -.07]), .011, .005)]
    def colour(c, v, n, q):
        x, y, z = v.T; c = belly(c, v, n, q); g = np.stack([y * 13, z * 13], 1); g[:, 1] += np.floor(g[:, 0]) * .5; f = np.modf(np.abs(g))[0] - .5; d = np.linalg.norm(f, axis=1); c = mix(c, WHITE(), step(.24, .15, d) * step(q["c"] - .06, q["c"], y) * step(q["zf"] + .1, q["zf"], z) * step(-.2, .1, n[:, 1] + .2)); c = mix(c, rgb(.55, .43, .28, 0), step(q["n1"][1] + .075, q["n1"][1] + .10, y)); return dark_nose(c, v, q, .5)
    return quad("deer", .74, .50, .150, .165, (.33, .20, .100, .060), (.19, .066, .032, .08), .034, (.20, .028, .9), (.085, .055, .030), (.17, (.10, .05, .03)), colour, .0100, 2.0, extra=antler)


def horse():
    def colour(c, v, n, q):
        x, y, z = v.T; k = rgb(.05, .04, .035, 0); c = mix(c, k, step(q["h"] * .35, q["h"] * .18, y)); c = mix(c, k, step(.045, .02, np.abs(x)) * step(q["zf"] - .05, q["zf"] + .05, z) * step(q["c"] + .20, q["c"] + .28, y) * step(.35, -.05, n[:, 2]) * step(q["m"][2] - .22, q["m"][2] - .30, z)); c = mix(c, k, step(q["zh"] - .22, q["zh"] - .27, z)); c = mix(c, WHITE(), step(.03, .015, np.abs(x)) * step(.35, .6, n[:, 1] + n[:, 2] * .3) * step(q["n1"][2] + .05, q["n1"][2] + .12, z)); return dark_nose(c, v, q, .5)
    return quad("horse", 1.05, .78, .260, .285, (.52, .42, .200, .110), (.44, .115, .062, .26), .062, (.85, .055, 1.15), (.02, .13, .030), (.17, (.10, .05, .03)), colour, .0175, 1.2)


def camel():
    more = [("body", (0, 1.62, -.10), (0, 2.02, -.05), .30, .13, .7), ("body", (0, 1.65, -.35), (0, 1.80, -.28), .24, .16, .7)]
    def colour(c, v, n, q): x, y, z = v.T; c[:, :3] *= (1 - .12 * noise(v, 5) - .25 * step(1.8, 2.05, y) * step(.3, .1, z)).clip(.5, 1.1)[:, None]; return mix(c, rgb(.25, .18, .12, 0), step(.10, .06, y))
    return quad("camel", 1.38, .78, .270, .290, (.62, .78, .170, .100), (.36, .110, .070, .10), .068, (.50, .030, 1.3), (.03, .06, .030), (.18, (.08, .05, .03)), colour, .0200, 1.0, more=more)


def elephant():
    def tusk(n1, x): a = n1 + [x * .16, -.22, .36]; return [("head", tuple(a), tuple(a + [x * .05, -.24, .22]), .050, .042), ("head", tuple(a + [x * .05, -.24, .22]), tuple(a + [x * .04, -.24, .48]), .042, .014), ("head", tuple(n1 + [x * .14, .20, -.02]), tuple(n1 + [x * .13, .24, .08]), .20, .16)]
    c0 = 1.62 + .62 * .28; n1 = np.array([0, c0 + .66 * .35 + .24, .68 + .66 * .45 + .36]); t = n1 + [0, -.10, .42]; tr = [t, t + [0, -.42, .16], t + [0, -.92, .18], t + [0, -1.36, .16], t + [0, -1.62, .28]]
    more = [("head", tuple(tr[i]), tuple(tr[i + 1]), [.20, .145, .115, .090][i], [.145, .115, .090, .070][i]) for i in range(4)]
    def colour(c, v, n, q): x, y, z = v.T; c[:, :3] *= (1 - .10 * noise(v, 6) - .10 * step(.4, .9, np.sin(y * 70 + noise(v, 14) * 2)) * .7).clip(.5, 1.1)[:, None]; tk = step(.04, 0, np.abs(np.abs(x) - .20) - .03) * step(n1[1] - .52, n1[1] - .56, y) * step(n1[2] + .50, n1[2] + .56, z) * step(n1[1] - .80, n1[1] - .76, y); c = mix(c, rgb(.92, .87, .74, 0), tk); return mix(c, rgb(.62, .46, .40, 0), step(.10, .3, noise(v, 11, 3) - .2) * step(n1[2] + .30, n1[2] + .42, z) * (1 - tk) * .5)
    return quad("elephant", 1.62, 1.10, .620, .660, (.24, .36, .46, .36), (.30, .34, .20, .10), .180, (1.05, .045, 1.35), (.42, -.48, .24), (.085, (.12, .07, .03)), colour, .0390, .6, extra=tusk, more=more, toe=.04)


def buffalo():
    def horn(n1, x): a = n1 + [x * .09, .08, -.04]; b = a + [x * .22, .02, -.12]; d = b + [x * .10, .12, -.20]; return [("head", tuple(a), tuple(b), .046, .036), ("head", tuple(b), tuple(d), .036, .022), ("head", tuple(d), tuple(d + [x * -.06, .14, -.06]), .022, .007)]
    def colour(c, v, n, q): x, y, z = v.T; c[:, :3] *= (1 - .08 * noise(v, 9))[:, None]; c = mix(c, rgb(.30, .27, .24, 0), step(q["h"] * .22, q["h"] * .12, y) * .6); return dark_nose(c, v, q, .5)
    return quad("buffalo", .92, .80, .320, .330, (.16, .40, .200, .135), (.36, .125, .076, .16), .064, (.70, .026, 1.4), (.15, -.03, .036), (.15, (.06, .04, .03)), colour, .0180, 1.1, extra=horn)


def pig():
    def colour(c, v, n, q): x, y, z = v.T; return mix(c, rgb(.70, .50, .46, 0), step(q["m"][2] + .005, q["m"][2] + .02, z) * .8)
    return quad("pig", .36, .42, .175, .185, (.02, .16, .130, .105), (.20, .105, .044, .08), .034, (.16, .012, .9), (.045, .05, .032), (.10, (.10, .06, .04)), colour, .0100, 1.8)


def monkey():
    def colour(c, v, n, q):
        x, y, z = v.T; c = belly(c, v, n, q, .6); f = step(.066, .050, np.linalg.norm((v - (q["n1"] * .5 + q["m"] * .5) - [0, .0, .02]) * [1, .9, 1], axis=1)) * step(.25, .5, n[:, 2]); return mix(c, rgb(.74, .50, .42, 0), f)
    return quad("monkey", .30, .20, .080, .088, (.12, .06, .050, .046), (.050, .062, .034, .020), .022, (.52, .012, -.35), (.026, .004, .015), (.13, (.30, .17, .06)), colour, .0058, 3.0, toe=.035)


def bird(name, k, neck_, tail, legl, colour, eye=(.03, .02, .01), comb=0., tail_r=.02, tail_up=.35):
    """A walking bird: k = size of the body, neck_ = its length, tail = its length."""
    h = legl + k; B = [("body", None, (0, h, 0)), ("head", "body", (0, h + k * .55, k * .85)), ("wingL", "body", (k * .62, h + k * .45, k * .3)), ("wingR", "body", (-k * .62, h + k * .45, k * .3)), ("tail1", "body", (0, h + k * .25, -k * 1.2))]
    hd = np.array([0, h + k * .55 + neck_, k * 1.05 + neck_ * .25]); r = k * .34
    S = [("body", (0, h, -k * .7), (0, h + k * .1, k * .55), k * .72, k * .78, .82), ("body", (0, h + k * .2, k * .5), (0, h + k * .55, k * .9), k * .55, k * .38), ("head", (0, h + k * .55, k * .85), tuple(hd - [0, r * .4, r * .3]), k * .32, r * .72), ("head", tuple(hd), tuple(hd + [0, 0, r * .3]), r, r * .85),
         ("head", tuple(hd + [0, -r * .1, r * .9]), tuple(hd + [0, -r * .35, r * 2.0]), r * .42, r * .12, .7), ("tail1", (0, h + k * .1, -k * .9), (0, h + tail * tail_up, -k * .9 - tail), k * .42, tail_r, .9)]
    if comb: S += [("head", tuple(hd + [0, r * .9, r * .5]), tuple(hd + [0, r * (1.0 + comb), -r * .5]), r * .28, r * .20, .4), ("head", tuple(hd + [0, -r * .8, r * .9]), tuple(hd + [0, -r * 1.5, r * .9]), r * .22, r * .18, .5)]
    for s, x in (("L", 1), ("R", -1)):
        S += [("wing" + s, (x * k * .62, h + k * .42, k * .35), (x * k * .60, h + k * .10, -k * .95), k * .42, k * .24, .36), ("body", (x * k * .30, h - k * .5, 0), (x * k * .30, legl * .50, -k * .12), k * .26, k * .10), ("body", (x * k * .30, legl * .50, -k * .12), (x * k * .30, .012, 0), k * .09, k * .08)]
        S += [("body", (x * k * .30, .010, 0), (x * k * .30 + d * k * .28, .008, k * .52 * (1 if abs(d) < .9 else .9)), k * .075, k * .05) for d in (-1, 0, 1)]
    def col(v, n, D, s): c = np.tile(rgb(1, 1, 1, 1), (len(v), 1)); w = np.array([q[0].startswith("wing") for q in s.prims])[D.argmin(1)]; return colour(c, v, n, dict(h=h, k=k, hd=hd, r=r, legl=legl, wing=w, tail=tail))
    st = k * .085; a = Animal(name, B, S, st, st * 1.2, col, (tuple(hd + [r * .75, r * .15, r * .35]), r * .24, eye), kw=st * 1.6); a.fur = 5.; return a


def beak(c, v, q, b=(.80, .60, .20), leg=(.78, .58, .22)): c = mix(c, rgb(*b, 0), step(q["hd"][2] + q["r"] * 1.05, q["hd"][2] + q["r"] * 1.2, v[:, 2]) * step(q["hd"][1] - q["r"], q["hd"][1] - q["r"] * .8, v[:, 1])); return mix(c, rgb(*leg, 0), step(q["legl"] * .62, q["legl"] * .5, v[:, 1]))


def hen():
    def colour(c, v, n, q): x, y, z = v.T; c[:, :3] *= (1 - .16 * noise(v, 60))[:, None]; c = mix(c, rgb(.08, .10, .07, 0), step(-q["k"] * 1.1, -q["k"] * 1.6, z)); red = step(q["hd"][1] + q["r"] * .75, q["hd"][1] + q["r"] * .95, y) + step(q["hd"][1] - q["r"] * .7, q["hd"][1] - q["r"] * .95, y) * step(q["hd"][2] + q["r"] * .55, q["hd"][2] + q["r"] * .7, z); return mix(beak(c, v, q), rgb(.80, .06, .05, 0), red.clip(0, 1))
    return bird("hen", .105, .085, .16, .10, colour, (.75, .35, .05), 1.0, .030, .75)


def crow():
    def colour(c, v, n, q): x, y, z = v.T; c = np.tile(rgb(.035, .037, .045, 0), (len(v), 1)); c = mix(c, rgb(.34, .32, .32, 0), step(q["h"] + q["k"] * .2, q["h"] + q["k"] * .5, y) * step(q["hd"][1] - q["r"] * .2, q["hd"][1] - q["r"] * .9, y) * (1 - q["wing"])); return beak(c, v, q, (.03, .03, .03), (.03, .03, .03))
    return bird("crow", .062, .030, .13, .055, colour, tail_r=.012, tail_up=-.15)


def peacock():
    def colour(c, v, n, q):
        x, y, z = v.T; c = np.tile(rgb(.03, .16, .42, 0), (len(v), 1)); b = step(-q["k"] * .1, -q["k"] * .5, z); c = mix(c, rgb(.10, .36, .16, 0), b); c = mix(c, rgb(.45, .30, .18, 0), q["wing"] * .8); f = np.modf(np.abs(np.stack([x * 14 + np.floor(z * 11) * .5, z * 11], 1)))[0] - .5; d = np.linalg.norm(f, axis=1); t = step(-q["k"] * 1.4, -q["k"] * 1.8, z)
        c = mix(c, rgb(.62, .42, .10, 0), t * step(.40, .34, d)); c = mix(c, rgb(.02, .40, .50, 0), t * step(.28, .23, d)); c = mix(c, rgb(.02, .04, .22, 0), t * step(.15, .10, d)); c = mix(c, WHITE(), step(q["r"] * .35, q["r"] * .2, np.abs(np.abs(y - q["hd"][1] - q["r"] * .15) - q["r"] * .45)) * step(q["hd"][2], q["hd"][2] + q["r"] * .3, z) * .8 * step(.4, .6, np.abs(n[:, 0]))); return beak(c, v, q, (.40, .36, .30), (.40, .34, .28))
    a = bird("peacock", .17, .30, 1.15, .24, colour, tail_r=.17, tail_up=-.02)
    return a


for f in (dog, cat, cow, goat, parrot, tiger, leopard, deer, horse, camel, elephant, buffalo, pig, monkey, hen, crow, peacock):
    if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f().build()
