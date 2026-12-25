"""Turns the townspeople of build_characters.py into parts that can be mixed: bodies, heads with many faces, hair, beards, marks and cloth patterns.
usage: python build_people.py <makehuman>/makehuman/data <asset data> <folder with the glb files of build_characters.py> <game/assets> [kinds|heads|hair|skins|marks|cloth ...]
Everything comes from the CC0 MakeHuman base mesh, its CC0 targets, hair and skin pictures, or is drawn here. The faces are mixtures of shape targets; none is a real person."""
import json, os, struct, sys
SRC, GAME, WHAT = sys.argv[3], sys.argv[4], sys.argv[5:]
from build_characters import *                    # reads the same two data folders
from scipy.spatial import cKDTree
import cv2
OUT_C, OUT_P = f"{GAME}/characters", f"{GAME}/people"; os.makedirs(OUT_P, exist_ok=True); os.makedirs(OUT_C, exist_ok=True)
KINDS = [k for k in SPEC if not k.startswith("hero")]; REF = np.array([.76, .545, .415])

def read_glb(f):
    d = open(f, "rb").read(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n]); b = d[28 + n:]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; k = {5126: "f4", 5125: "u4", 5123: "u2", 5121: "u1"}[a["componentType"]]; m = {"VEC3": 3, "VEC2": 2, "VEC4": 4, "SCALAR": 1, "MAT4": 16}[a["type"]]
        return np.frombuffer(b, k, a["count"] * m, v.get("byteOffset", 0)).reshape(-1, m).copy()
    def image(i): v = j["bufferViews"][j["images"][j["textures"][i]["source"]]["bufferView"]]; return bytes(b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])
    P = {}
    for p in j["meshes"][0]["primitives"]:
        a = p["attributes"]; m = j["materials"][p["material"]]; w = np.zeros((j["accessors"][a["POSITION"]]["count"], len(BONES))); jo, we = acc(a["JOINTS_0"]).astype(int), acc(a["WEIGHTS_0"]); np.add.at(w, (np.arange(len(w))[:, None], jo), we)
        q = Part(acc(a["POSITION"]).astype("f8") * 10, acc(a["NORMAL"]).astype("f8"), acc(a["TEXCOORD_0"]).astype("f8"), w, acc(p["indices"]).reshape(-1, 3).astype(int), acc(a["COLOR_0"]).astype("f8")); q.mat = m; P[m["name"]] = q
    return j, P, image

def base_shape(name):
    sex, age, race, mu, we, kind, outfit, height = SPEC[name][:8]; v = V.copy(); sx = {"m": "male", "f": "female"}[sex]
    for r, w in race.items(): target(v, f"macrodetails/{r}-{sx}-{age}", w)
    target(v, f"macrodetails/universal-{sx}-{age}-{mu}muscle-{we}weight", 1.); p = f"breast/female-{age}-{mu}muscle-{we}weight-averagecup-averagefirmness"
    if sex == "f" and os.path.exists(f"{DATA}/targets/{p}.target"): target(v, p, 1.)
    b = v[:13380]; k = height * 10 / (b[:, 1].max() - b[:, 1].min()); lo = b[:, 1].min(); return v, k, lo
def joints(v): return {n: v[RIG["joints"][RIG["bones"][src]["head"]]].mean(0) for n, _, src in BONES}
def lift_of(name, P):       # shoes lift the person a little: find by how much from the finished model
    v, k, lo = base_shape(name); v = (v - [0, lo, 0]) * k; q = P["skin"].pos; t = cKDTree(v[:13380]); l = 0.
    best = min((t.query(q[::40] - [0, x, 0])[0].max(), x) for x in np.arange(0, .35, .005)); l = best[1]
    for _ in range(4): i = t.query(q - [0, l, 0])[1]; l += (q[:, 1] - v[i, 1] - l).mean()
    d, i = t.query(q - [0, l, 0]); assert d.max() < 1e-4, (name, d.max()); return v, k, lo, l, i

# ------------------------------------------------------------------ faces
# each face is a mixture of shape targets; "*" stands for the left and the right side. "~x" leans the bone structure towards another mixture of the three basic head forms
FACES_M = [
    {"eyebrows/eyebrows-trans-up": .35, "mouth/mouth-angles-up": .2},                 # this one is in all the others too: a friendlier look
    {"~african": .35, "head/head-square": .55, "nose/nose-width2-incr": .45, "nose/nose-width3-incr": .4, "chin/chin-width-incr": .5, "mouth/mouth-scale-horiz-incr": .35, "eyes/*-eye-trans-out": .25, "eyebrows/eyebrows-trans-down": .15},
    {"~caucasian": .4, "head/head-oval": .7, "nose/nose-hump-incr": .55, "nose/nose-scale-depth-incr": .4, "nose/nose-point-width-decr": .4, "chin/chin-height-incr": .35, "cheek/*-cheek-volume-decr": .6, "mouth/mouth-upperlip-volume-decr": .4},
    {"head/head-round": .75, "head/head-fat-incr": .55, "cheek/*-cheek-volume-incr": .7, "nose/nose-scale-vert-decr": .4, "nose/nose-volume-incr": .45, "chin/chin-height-decr": .35, "neck/neck-double-incr": .5, "eyes/*-eye-height2-decr": .3},
    {"head/head-triangular": .5, "chin/chin-prominent-incr": .45, "chin/chin-bones-incr": .6, "nose/nose-curve-concave": .35, "nose/nose-width1-incr": .3, "eyebrows/eyebrows-angle-down": .15, "eyes/*-eye-scale-decr": .35, "mouth/mouth-lowerlip-volume-incr": .5},
    {"~asian": .5, "head/head-diamond": .55, "cheek/*-cheek-bones-incr": .7, "nose/nose-flaring-incr": .4, "nose/nose-greek-decr": .4, "chin/chin-width-decr": .4, "eyes/*-eye-corner2-up": .4, "mouth/mouth-trans-up": .25},
    {"head/head-rectangular": .7, "nose/nose-scale-vert-incr": .5, "nose/nose-curve-convex": .5, "nose/nose-point-down": .5, "chin/chin-jaw-drop-incr": .35, "cheek/*-cheek-inner-decr": .5, "mouth/mouth-scale-horiz-decr": .35, "eyebrows/eyebrows-trans-up": .35},
    {"~african": .2, "head/head-invertedtriangular": .6, "head/head-age-decr": .4, "chin/chin-triangle": .5, "nose/nose-scale-horiz-decr": .3, "nose/nose-point-up": .45, "eyes/*-eye-scale-incr": .4, "mouth/mouth-upperlip-volume-incr": .45, "mouth/mouth-lowerlip-volume-incr": .35},
    {"head/head-fat-decr": .7, "head/head-age-incr": .45, "cheek/*-cheek-volume-decr": .8, "cheek/*-cheek-bones-incr": .5, "nose/nose-hump-incr": .3, "nose/nose-width2-decr": .4, "chin/chin-cleft-incr": .5, "eyes/*-eye-bag-incr": .45, "mouth/mouth-angles-down": .4},
    {"head/head-square": .35, "head/head-fat-incr": .3, "nose/nose-volume-incr": .6, "nose/nose-nostrils-width-incr": .5, "nose/nose-base-down": .35, "chin/chin-prognathism-incr": .35, "eyes/*-eye-trans-in": .3, "eyebrows/eyebrows-angle-up": .4, "mouth/mouth-angles-up": .4, "mouth/mouth-scale-horiz-incr": .3}]
FACES_F = [
    {"eyebrows/eyebrows-trans-up": .15, "mouth/mouth-angles-up": .25},
    {"head/head-oval": .7, "nose/nose-scale-depth-incr": .3, "nose/nose-point-width-decr": .4, "chin/chin-width-decr": .35, "eyes/*-eye-scale-incr": .35, "mouth/mouth-lowerlip-volume-incr": .4, "eyebrows/eyebrows-trans-up": .3},
    {"~african": .3, "head/head-round": .7, "head/head-fat-incr": .45, "cheek/*-cheek-volume-incr": .6, "nose/nose-width2-incr": .4, "nose/nose-volume-incr": .3, "chin/chin-height-decr": .3, "mouth/mouth-scale-horiz-incr": .25},
    {"~caucasian": .4, "head/head-rectangular": .5, "nose/nose-hump-incr": .4, "nose/nose-scale-vert-incr": .4, "chin/chin-prominent-incr": .35, "cheek/*-cheek-volume-decr": .5, "mouth/mouth-upperlip-volume-decr": .3, "eyes/*-eye-height2-decr": .25},
    {"head/head-invertedtriangular": .65, "chin/chin-triangle": .55, "cheek/*-cheek-bones-incr": .5, "nose/nose-point-up": .45, "nose/nose-scale-vert-decr": .3, "eyes/*-eye-corner2-up": .45, "mouth/mouth-scale-horiz-decr": .25, "mouth/mouth-upperlip-volume-incr": .4},
    {"~asian": .45, "head/head-diamond": .5, "cheek/*-cheek-bones-incr": .6, "nose/nose-greek-decr": .4, "nose/nose-width1-incr": .3, "chin/chin-jaw-drop-decr": .3, "eyes/*-eye-trans-out": .25, "mouth/mouth-angles-up": .4},
    {"head/head-square": .45, "chin/chin-bones-incr": .4, "chin/chin-width-incr": .35, "nose/nose-curve-convex": .35, "nose/nose-nostrils-width-incr": .35, "eyebrows/eyebrows-angle-down": .15, "eyes/*-eye-trans-in": .2, "mouth/mouth-lowerlip-volume-incr": .5},
    {"head/head-age-decr": .45, "head/head-fat-incr": .2, "nose/nose-scale-horiz-decr": .35, "nose/nose-curve-concave": .4, "chin/chin-cleft-incr": .35, "eyes/*-eye-scale-incr": .5, "mouth/mouth-trans-up": .25, "cheek/*-cheek-volume-incr": .35},
    {"head/head-age-incr": .5, "head/head-fat-decr": .55, "cheek/*-cheek-volume-decr": .65, "nose/nose-scale-depth-incr": .4, "nose/nose-point-down": .4, "eyes/*-eye-bag-incr": .4, "chin/chin-height-incr": .3, "mouth/mouth-angles-down": .3},
    {"~african": .45, "head/head-triangular": .35, "nose/nose-flaring-incr": .45, "nose/nose-width3-incr": .4, "mouth/mouth-upperlip-volume-incr": .5, "mouth/mouth-lowerlip-volume-incr": .45, "eyes/*-eye-height2-incr": .3, "chin/chin-prognathism-incr": .2, "forehead/forehead-nubian-incr": .3}]
HEADW = W[:, BI["head"]] > .9; HEADW[13380:] = False
def face_shape(name, recipe, k):
    """How far every point of the base mesh moves for this face. The scalp, the ears and the neck stay, so hair and body still fit."""
    sex, age, race = SPEC[name][0], SPEC[name][1], SPEC[name][2]; sx = {"m": "male", "f": "female"}[sex]; d = np.zeros_like(V)
    for t, w in recipe.items():
        if t[0] == "~":              # only the form counts: where the other body stands and how big it is does not
            q = np.zeros_like(V); v = base_shape(name)[0]
            for r, x in race.items(): target(q, f"macrodetails/{r}-{sx}-{age}", w * ((1. if r == t[1:] else 0.) - x))
            a = v[HEADW]; c = a - a.mean(0); g = (c * q[HEADW]).sum() / (c * c).sum(); d += q - q[HEADW].mean(0) - (v - a.mean(0)) * g
        else:
            for s in ("l", "r") if "*" in t else ("",): target(d, t.replace("*", s), w)
    return d * k
def face_mask(v, J, e):
    x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; hz = J["head"][2]; r = lambda a, b, t: smooth(a, b, t)
    return r(hz - .12, hz + .34, z) * (1 - r(e[1] + .42, e[1] + .74, y)) * r(e[1] - 1.95, e[1] - 1.35, y + .9 * np.clip(hz + .35 - z, 0, 1)) * (1 - r(e[1] - .15, e[1] + .15, y) * (1 - r(hz + .62, hz + .98, z)))      # the temples stay under the hair

def piece(v, path):          # hair cards of brows and lashes, with the head's weights
    p, _ = proxy(v, path); p.w[:] = 0; p.w[:, BI["head"]] = 1; return p
def eye_of(v): return v[TRI["helper-l-eye"].ravel()].mean(0)
def beard_field(P, v, J):
    """0..1: where a full beard and a moustache grow, for points on the head."""
    e = eye_of(v); up, lo = v[TRI["helper-upper-teeth"].ravel()], v[TRI["helper-lower-teeth"].ravel()]; my = (up[:, 1].min() + lo[:, 1].max()) / 2 + .02; mz = up[:, 2].max(); x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]; hz = J["head"][2]
    lip = np.exp(-(((x) / .25) ** 2 + ((y - my) / (.105 - .06 * np.clip(x / .3, 0, 1))) ** 2) ** 3) * (z > mz - .12)
    line = my + .06 + 1.10 * np.clip(x - .33, 0, .45) + .4 * np.clip(x - .62, 0, 1)            # upper edge: from the corner of the mouth to the sideburn
    jaw = smooth(my - 1.02, my - .72, y + .35 * np.clip(hz + .7 - z, 0, 1)) * (1 - smooth(line - .10, line + .06, y)) * smooth(hz + .16, hz + .34, z) * (1 - lip)
    side = smooth(.52, .60, x) * (1 - smooth(hz + .56, hz + .74, z)) * smooth(hz + .16, hz + .30, z) * smooth(my, my + .2, y) * (1 - smooth(e[1] + .05, e[1] + .3, y))
    mou = np.exp(-(((x) / .37) ** 2 + ((y - my - .175 + .30 * np.maximum(x - .08, 0)) / .092) ** 2) ** 2) * (z > mz - .22) * (1 - lip * .8)
    bridge = np.exp(-(((x - .335) / .065) ** 2 + ((y - my + .06) / .20) ** 2) ** 2) * (z > mz - .4)
    chin = np.exp(-(((x) / .30) ** 2 + ((y - my + .42) / .30) ** 2) ** 2) * (z > mz - .55) * (1 - lip); under = np.exp(-((x / .07) ** 2 + ((y - my + .17) / .06) ** 2) ** 2) * (z > mz - .3)
    return dict(jaw=np.maximum(jaw, side), mou=mou, bridge=bridge, chin=np.maximum(chin * (y < my - .1), under), lip=lip, my=my, mz=mz, e=e, x=x, y=y, z=z)

def write_mesh(G, nm, parts, scale=.1, morphs=None):
    prims = []
    for i, (p, m) in enumerate(parts):
        o = np.argsort(-p.w, 1)[:, :4]; w = np.take_along_axis(p.w, o, 1); w /= w.sum(1, keepdims=True); wb = np.round(w * 255).astype(int); wb[:, 0] += 255 - wb.sum(1); c = np.clip(p.col, 0, 1)
        at = {"POSITION": G.accessor((p.pos * scale).astype("f4"), "VEC3", 34962, True), "NORMAL": G.accessor(p.nrm.astype("f4"), "VEC3", 34962), "TEXCOORD_0": G.accessor(p.uv.astype("f4"), "VEC2", 34962)}
        if getattr(p, "uv2", None) is not None: at["TEXCOORD_1"] = G.accessor(p.uv2.astype("f4"), "VEC2", 34962)
        a = G.accessor(np.round(c * 255).astype("u1"), "VEC4", 34962); G.acc[a]["normalized"] = True; at["COLOR_0"] = a; at["JOINTS_0"] = G.accessor(o.astype("u1"), "VEC4", 34962); a = G.accessor(wb.astype("u1"), "VEC4", 34962); G.acc[a]["normalized"] = True; at["WEIGHTS_0"] = a
        idx = p.tri.ravel(); q = {"attributes": at, "indices": G.accessor(idx.astype("u2") if len(p.pos) < 65536 else idx.astype("u4"), "SCALAR", 34963), "material": m}
        if morphs: q["targets"] = [{k: sparse(G, d, z) for k, d, z in (("POSITION", t[i][0] * scale, 4e-5), ("NORMAL", t[i][1], .01))} for t in morphs]
        prims.append(q)
    G.meshes.append({"name": nm, "primitives": prims}); return len(G.meshes) - 1
def sparse(G, d, eps):       # only the points that move are stored
    k = np.nonzero(np.abs(d).max(1) > eps)[0]; d = d.astype("f4"); d[np.abs(d).max(1) <= eps] = 0
    if len(k) == 0: k = np.array([0])
    G.acc.append({"componentType": 5126, "count": len(d), "type": "VEC3", "min": d.min(0).tolist(), "max": d.max(0).tolist(), "sparse": {"count": len(k), "indices": {"bufferView": G._view(k.astype("u2").tobytes()), "componentType": 5123}, "values": {"bufferView": G._view(d[k].tobytes())}}}); return len(G.acc) - 1
def skeleton(G, J, lift, scale=.1):
    b0 = len(G.nodes)
    for i, (bn, par, _) in enumerate(BONES):
        q = J[bn] - (J[par] if par else np.array([0, -lift, 0])); nd = {"name": bn.replace(".", "_"), "translation": (q * scale).tolist()}; ch = [b0 + k for k, x in enumerate(BONES) if x[1] == bn]
        if ch: nd["children"] = ch
        G.nodes.append(nd)
    ibm = np.tile(np.eye(4), (len(BONES), 1, 1))
    for i, b in enumerate(NAMES): ibm[i, 3, :3] = -(J[b] + [0, lift, 0]) * scale
    G.skins.append({"joints": list(range(b0, b0 + len(BONES))), "skeleton": b0, "inverseBindMatrices": G.accessor(ibm.reshape(-1, 16).astype("f4"), "MAT4")}); return b0
def finish(G, name, meshes, b0, path):
    ch = [b0]
    for m in meshes: G.nodes.append({"name": G.meshes[m]["name"], "mesh": m, "skin": 0}); ch.append(len(G.nodes) - 1)
    G.nodes.append({"name": name, "children": ch}); G.save(path, [len(G.nodes) - 1]); print(os.path.basename(path), os.path.getsize(path) // 1024, "KB", [sum(len(G.acc) and G.acc[p["indices"]]["count"] // 3 for p in m["primitives"]) for m in G.meshes])
def is_head(p): return (p.uv[p.tri][:, :, 0].mean(1) < .4995) | (p.w[:, BI["head"]][p.tri].mean(1) > .6)
SPOT = {"skin": (.93, .20, REF), "lid": (.93, .03, (.50, .31, .25)), "mouth": (.93, .09, (.30, .12, .11))}      # eye sockets, the inside of the mouth and a few odd triangles use a plain spot of the picture
def head_uv(p, uv, inside, e, ring=()):
    """uv of the head picture; what lies outside of it on the photograph gets a plain spot."""
    q = Part(p.pos[p.tri.ravel()], p.nrm[p.tri.ravel()], uv[p.tri.ravel()].copy(), p.w[p.tri.ravel()], np.arange(p.tri.size).reshape(-1, 3), p.col[p.tri.ravel()]); c = q.pos[q.tri].mean(1); who = p.tri.ravel()
    for i in np.nonzero(~inside)[0]: k = "skin" if i in ring or 1.45 < q.uv[i * 3, 0] < 1.65 and c[i, 1] < e[1] - .8 else "lid" if e[1] - .25 < c[i, 1] < e[1] + .25 else "mouth" if e[1] - 1.15 < c[i, 1] < e[1] else "skin" if c[i, 1] < e[1] else None; q.uv[i * 3:i * 3 + 3] = SPOT[k][:2] if k else (.12, .15)
    _, ix, inv = np.unique(np.hstack([who[:, None], np.round(q.uv, 5)]), axis=0, return_index=True, return_inverse=True); o = Part(q.pos[ix], q.nrm[ix], q.uv[ix], q.w[ix], inv.reshape(-1, 3), q.col[ix]); o.src = p.src[who[ix]]; return o
def pick(p, k):
    q = Part(p.pos, p.nrm, p.uv, p.w, p.tri[k], p.col); u = np.unique(q.tri); q = q.compact(); q.src = u; return q

# ------------------------------------------------------------------ cloth: a second set of coordinates, in tiles of 32 cm, that runs round the arms, legs and the body
TILE = 3.2
def cloth_uv(p, J, trousers, skirt):
    """Checks, stripes and prints are laid over the cloth with these; they follow the thread, not the picture page."""
    aw = sum(p.w[:, BI[f"{b}.{s}"]] for s in "LR" for b in ("upperarm", "forearm", "hand", "fingersA", "fingersB", "thumb")); T = p.tri; P = p.pos[T]; arm = aw[T].mean(1) > .5; c = P.mean(1); left = c[:, 0] > 0; out = np.zeros((len(T), 3, 2)); crotch = J["thigh.L"][1] - .35
    def ring(k, origin, axis, tiles, front, v):
        a = axis / np.linalg.norm(axis); f = front - a * (front @ a); f /= np.linalg.norm(f); s = np.cross(a, f); d = P[k] - origin; t = np.arctan2(d @ s, d @ f); t0 = t[:, :1]; t = t0 + (t - t0 + np.pi) % (2 * np.pi) - np.pi; out[k, :, 0] = t / (2 * np.pi) * tiles; out[k, :, 1] = v(d @ a)
    for s, sd in (("L", left), ("R", ~left)):
        S, E, H = J[f"upperarm.{s}"], J[f"forearm.{s}"], J[f"hand.{s}"]; k = np.nonzero(arm & sd)[0]
        if len(k): e = ((c[k] - E) @ (E - S)) > 0; ring(k[~e], S, E - S, 1, np.array([0, 0, 1.]), lambda t: -t / TILE); ring(k[e], E, H - E, 1, np.array([0, 0, 1.]), lambda t: -(t + np.linalg.norm(E - S)) / TILE)
        if trousers:
            k = np.nonzero(~arm & sd & (c[:, 1] < crotch))[0]; A, B = J[f"thigh.{s}"], J[f"foot.{s}"]
            if len(k): ring(k, A, A - B, 2, np.array([1. if s == "L" else -1., 0, 0]), lambda t: (t + A[1]) / TILE)
    k = np.nonzero(~arm & ((c[:, 1] >= crotch) | (not trousers)))[0]; O = np.array([0, 0, J["spine"][2]]); y = P[k][:, :, 1]; r = np.linalg.norm(P[k][:, :, [0, 2]] - O[[0, 2]], axis=2); sh = J["upperarm.L"][1]; top = smooth(sh - .5, sh + .2, y)
    ring(k, O, np.array([0, 1., 0]), 3, np.array([0, 0, 1.]), lambda t: (t + top * np.clip(1.7 - r, 0, 1.2) * .8) / TILE)
    key = np.hstack([T.reshape(-1, 1), np.round(out.reshape(-1, 2), 4)]); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); s = T.ravel()[ix]; q = Part(p.pos[s], p.nrm[s], p.uv[s], p.w[s], inv.reshape(-1, 3), p.col[s]); q.uv2 = out.reshape(-1, 2)[ix]; return q

def uv_map(p, w, h):         # where on the body every point of the picture lies
    P = np.zeros((h, w, 3), "f4"); M = np.zeros((h, w), bool)
    for t in p.tri:
        q = p.uv[t] * [w, h]; x0, y0 = np.floor(q.min(0)).astype(int) - 2; x1, y1 = np.ceil(q.max(0)).astype(int) + 2; x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, w), min(y1, h)
        if x1 <= x0 or y1 <= y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5); d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
        if abs(d) < 1e-9: continue
        a = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d; b = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d; c = 1 - a - b; k = (a > -.12) & (b > -.12) & (c > -.12); yy, xx = gy[k].astype(int), gx[k].astype(int)
        P[yy, xx] = a[k][:, None] * p.pos[t[0]] + b[k][:, None] * p.pos[t[1]] + c[k][:, None] * p.pos[t[2]]; M[yy, xx] = True
    return P, M
def border(A, B): t = cKDTree(np.round(A.pos, 3)); d, i = t.query(np.round(B.pos, 3)); return B.pos[(d < .002) & (B.pos[:, 1] < A.pos[:, 1].min() + .6)]
def fade(P, M, edge): d = np.full(M.shape, 9.); d[M] = cKDTree(edge).query(P[M])[0]; return smooth(.05, .75, d)

def do_kind(name):
    j, P, image = read_glb(f"{SRC}/{name}.glb"); v, k, lo, lift, _ = lift_of(name, P); J = joints(v); outfit = SPEC[name][6]; G = Glb(); parts = []
    for q in P.values(): q.pos[:, 1] -= lift
    sk = P["skin"]; h = is_head(sk); A, B = pick(sk, h), pick(sk, ~h); mt = B0 = sk.mat; B.uv[:, 0] = (B.uv[:, 0] - .5) * 2
    im = np.asarray(Image.open(io.BytesIO(image(mt["pbrMetallicRoughness"]["baseColorTexture"]["index"]))).convert("RGB")).astype("f4") / 255.; nm = np.asarray(Image.open(io.BytesIO(image(mt["normalTexture"]["index"]))).convert("RGB")).astype("f4") / 255.; W2 = im.shape[1] // 2; im, nm = im[:, W2:], nm[:, W2:]
    Q, M = uv_map(B, W2, im.shape[0]); f = fade(Q, M, border(A, B))[..., None]; im = im * f + REF * (1 - f); nm = nm * f + np.array([.5, .5, 1]) * (1 - f); pic = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1"))
    B = join([B]); parts.append([B, G.material("skin", tex=G.texture(jpg(pic(im), 90), name=f"{name}_skin"), rough=.52, normal=G.texture(jpg(pic(nm), 92), name=f"{name}_skin_n"))])
    skirt = outfit in ("veshti", "sari"); seen = {}
    if outfit != "sari":          # skin under a shirt never shows, unless it pokes through
        c = B.pos[B.tri].mean(1); aw = sum(B.w[:, BI[f"{b}.{s}"]] for s in "LR" for b in ("shoulder", "upperarm", "forearm", "hand", "fingersA", "fingersB", "thumb"))[B.tri].mean(1); parts[0] = (pick(B, ~((c[:, 1] > J["thigh.L"][1] - .6) & (c[:, 1] < J["chest"][1] + .5) & (aw < .15))), parts[0][1])
        if "top" in P and outfit in ("shirt", "veshti", "kurta", "salwar"): q = P["bottom"]; hem = P["top"].pos[:, 1].min(); P["bottom"] = pick(q, q.pos[q.tri][:, :, 1].max(1) < hem + (.55 if outfit in ("shirt", "veshti") else 1.1)); P["bottom"].mat = q.mat
    if outfit in ("kurta", "salwar") and SPEC[name][0] == "f":      # the dupatta hangs from the bust, it does not cling
        q = P["accent"]; f = (q.pos[:, 2] > J["chest"][2] + .3) & (q.pos[:, 1] > J["spine"][1] - 1.3); apex = max(q.pos[f], key=lambda z: z[2]); y = q.pos[:, 1]; low = f & (y < apex[1]); q.pos[low, 2] = np.maximum(q.pos[low, 2], apex[2] - .10 * (apex[1] - y[low])); q.renorm()
    for n, q in P.items():
        if n in ("skin", "eyes", "hair", "brow", "lash"): continue
        m = q.mat; tx = {}
        for key, idx in (("tex", m["pbrMetallicRoughness"].get("baseColorTexture")), ("normal", m.get("normalTexture"))):
            if idx is None: continue
            i = idx["index"]
            if i not in seen: im_ = j["images"][j["textures"][i]["source"]]; seen[i] = G.texture(image(i), im_["mimeType"], im_["name"])
            tx[key] = seen[i]
        if n == "dark": c = q.pos[q.tri].mean(1); q = pick(q, c[:, 1] < J["shin.L"][1])                # the jasmine in the hair belongs to the hair now
        if n in ("top", "bottom", "accent"): q = cloth_uv(q, J, n == "bottom" and not skirt, skirt)
        parts.append((q, G.material(n, rough=m["pbrMetallicRoughness"]["roughnessFactor"], double=m.get("doubleSided", False), **tx)))
    for p, _ in parts: p.pos[:, 1] += lift
    b0 = skeleton(G, J, lift); m = write_mesh(G, name, parts); G.meshes[m]["name"] = "Body"; finish(G, name, [m], b0, f"{OUT_C}/{name}.glb")

def do_head(name):
    j, P, image = read_glb(f"{SRC}/{name}.glb"); v, k, lo, lift, src = lift_of(name, P); J = joints(v); e = eye_of(v); male = SPEC[name][0] == "m"; G = Glb()
    for q in P.values(): q.pos[:, 1] -= lift
    # the head takes a collar of three rows of the neck with it, a hair's breadth under the skin: the distance versions of head and body are simplified apart and would gape
    sk = P["skin"]; hd = is_head(sk); _, inv = np.unique(np.round(sk.pos, 4), axis=0, return_inverse=True); T = inv.ravel()[sk.tri]; allh = hd.copy()
    for _ in range(3): on = np.zeros(T.max() + 1, bool); on[T[allh]] = True; allh |= on[T].any(1)
    A = pick(sk, allh); ring = set(np.nonzero(~hd[allh])[0]); inside = (sk.uv[sk.tri][:, :, 0].mean(1) < .4995)[allh]; rv = np.unique(A.tri[sorted(ring)]); core = np.unique(A.tri[[q for q in range(len(A.tri)) if q not in ring]]); rv = np.setdiff1d(rv, core); same = cKDTree(A.pos[core]).query(A.pos[rv])[0] > 1e-4; A.pos[rv[same]] -= A.nrm[rv[same]] * .025; A = head_uv(A, A.uv * [2, 1], inside, e, ring); ids = src[A.src]; ey = P["eyes"]
    nrm = lambda x: normals(x, TRI["body"]); mask = face_mask(v, J, e)[:, None]; F = FACES_M if male else FACES_F; vs = v; v = vs + face_shape(name, F[0], k) * mask; n0 = nrm(v); A.pos += (v - vs)[ids]; A.nrm += n0[ids] - nrm(vs)[ids]
    E0 = eyes(v); assert len(E0.pos) == len(ey.pos); E0.col = ey.col; A.col[:, :3] = 1.; E0.col[:, :3] = 1.; whole = group(v, n0, "body"); shade_on(A, [whole]); shade_on(E0, [whole]); E0.col[:, :3] = np.maximum(E0.col[:, :3], .75); parts = [(A, G.material("skin")), (E0, G.material("eyes"))]
    if male:           # the full beard stands off the skin: a shell over the jaw
        f = beard_field(A.pos, v, J); m = np.maximum(f["jaw"], np.maximum(f["mou"], f["bridge"])); keep = m[A.tri].max(1) > .02; b = pick(A, keep); f = beard_field(b.pos, v, J); bs = ids[b.src]; deep = np.clip(f["jaw"], 0, 1) * smooth(f["my"] + .35, f["my"] - .55, f["y"]); push = .012 + .030 * np.maximum(f["mou"], f["bridge"]) + .055 * f["jaw"] + .13 * deep
        b.pos = b.pos + b.nrm * push[:, None]; b.pos[:, 1] -= .16 * deep * smooth(J["head"][2] + .5, J["head"][2] + 1., b.pos[:, 2]); b.col[:, :3] = .92 - .25 * deep[:, None]; b.renorm(); b.uv2 = None; parts.append((b, G.material("beard")))
    morphs = []
    for r in F[1:]:
        v1 = v + face_shape(name, r, k) * mask; n1 = nrm(v1); dv, dn = v1 - v, n1 - n0; E1 = eyes(v1); m = [(dv[ids], dn[ids]), (E1.pos - E0.pos, E1.nrm - E0.nrm)]
        if male: m.append((dv[bs], dn[bs] * 0))
        morphs.append(m); print("   ", name, "moves", round(np.abs(dv[ids]).max() * 100), "mm")
    for p, _ in parts: p.pos[:, 1] += lift
    b0 = skeleton(G, J, lift); m = write_mesh(G, "Head", parts, morphs=morphs); G.meshes[m]["weights"] = [0.] * len(morphs); finish(G, "head_" + name, [m], b0, f"{OUT_P}/head_{name}.glb")

# ------------------------------------------------------------------ hair
HAIR_M = ["short01", "short02", "short03", "short04", "afro01", "horseshoe", "turban", "topi", "long01"]
HAIR_F = ["ponytail01", "braid01", "long01", "bob01", "bob02", "bun", "plait", "veil"]
OF = {"horseshoe": "short04", "topi": "short04", "bun": "ponytail01", "plait": "ponytail01"}          # whose picture it uses
def hair_png(h): d = f"{MH}/hair/{h}"; return f"{d}/{next(q for q in os.listdir(d) if q.endswith('diffuse.png'))}"
_patch = {}
def patch(h):                # a square of the picture that is hair all over
    if h not in _patch:
        a = np.asarray(Image.open(hair_png(h)).convert("RGBA")); s = a.shape[0]; ok = (a[..., 3] > 245).astype("u1"); ok[0] = ok[-1] = 0; ok[:, 0] = ok[:, -1] = 0; d = cv2.distanceTransform(ok, cv2.DIST_C, 3); y, x = np.unravel_index(d.argmax(), d.shape); r = d.max() * .92; _patch[h] = ((x - r) / s, (y - r) / s, 2 * r / s); print("   ", h, "solid square", _patch[h])
    return _patch[h]
def pipe(C, R, n, h, bone="head", turns=1.):
    """A round strand along points C with radii R."""
    x0, y0, s = patch(h); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; F = np.array([0, 0, 1.]); S = np.cross(T, F); S /= np.maximum(np.linalg.norm(S, axis=1), 1e-6)[:, None]; B = np.cross(S, T); a = np.linspace(0, 2 * np.pi, n + 1); P = C[:, None] + R[:, None, None] * (np.cos(a)[None, :, None] * S[:, None] + np.sin(a)[None, :, None] * B[:, None])
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; t = np.abs((l / 1.2 * turns) % 2 - 1); uv = np.stack([np.repeat((x0 + s * (.02 + .96 * a / (2 * np.pi)))[None], len(C), 0), np.repeat((y0 + s * (.02 + .96 * t))[:, None], n + 1, 1)], -1)
    h_, w = P.shape[:2]; i = np.arange(h_ * w).reshape(h_, w); p, q, d, e = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]; tri = np.concatenate([np.stack([p, d, q], -1).reshape(-1, 3), np.stack([p, e, d], -1).reshape(-1, 3)]); return rigid(P.reshape(-1, 3), tri, bone, uv.reshape(-1, 2))
def flowers(pts, r=.085): return join([ellipsoid(p, [r, r, r], "head", (.95, .93, .84), 6) for p in pts])
def outward(p, c):           # triangles face away from c
    n = np.cross(p.pos[p.tri[:, 1]] - p.pos[p.tri[:, 0]], p.pos[p.tri[:, 2]] - p.pos[p.tri[:, 0]]); f = (n * (p.pos[p.tri].mean(1) - c)).sum(1) < 0; p.tri[f] = p.tri[f][:, ::-1]; return p.renorm()

def hair_style(h, v, J, body):
    """[(surface name, part)]"""
    e = eye_of(v); top = v[:13380][:, 1].max(); X = v[TRI["body"]].mean(1); hz = J["head"][2]; skull = body.pos[body.pos[:, 1] > e[1] - .2]; zb = skull[:, 2].min(); C = np.array([0, e[1] + .35, hz + .12])
    long = lambda p: _long(p, J)
    if h in ("turban", "topi", "veil"):
        if h == "turban":
            # cloth wound round the head: every turn crosses the forehead a little higher
            n, m = 40, 26; a = np.linspace(0, 2 * np.pi, n + 1); t = np.linspace(0, 1, m); A, T = np.meshgrid(a, t); half = np.array([np.abs(skull[:, 0]).max() * 1.0, 0, (skull[:, 2].max() - zb) / 2]); mid = (skull[:, 2].max() + zb) / 2
            prof = np.interp(T, [0, .06, .20, .45, .70, .88, 1], [1.00, 1.08, 1.17, 1.18, .97, .53, .0]); y = np.interp(T, [0, .06, .20, .45, .70, .88, 1], [.0, .02, .16, .52, .86, 1.02, 1.05]); fr = np.cos(A); wind = np.abs(((T * 7 + .55 * np.abs(np.sin(A / 2)) * 2.0 * np.sign(np.sin(A) + 1e-9)) % 1) - .5) * 2; prof = prof + .055 * (1 - wind ** 3) * smooth(0, .1, T) * (1 - smooth(.85, 1, T))
            base = e[1] + .36 + .09 * np.clip(fr, 0, 1) - .16 * np.clip(-fr, 0, 1); ears = .10 * np.exp(-((np.abs(np.sin(A)) - 1) / .2) ** 2); P = np.stack([np.sin(A) * prof * (half[0] + .02), base - ears * (1 - T) + y * (top + .27 - e[1] - .40), mid + fr * prof * (half[2] + .02)], -1)
            i = np.arange((n + 1) * m).reshape(m, n + 1); p, q, d, g = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]; tri = np.concatenate([np.stack([p, q, d], -1).reshape(-1, 3), np.stack([p, d, g], -1).reshape(-1, 3)]); r = rigid(P.reshape(-1, 3), tri, "head", np.stack([A * 1.2, T * 3], -1).reshape(-1, 2)); H = hair_style("short04", v, J, body)[0][1]; c = H.pos[H.tri].mean(1); H = pick(H, c[:, 1] < e[1] + .48 - .30 * smooth(hz + .2, hz - .5, c[:, 2])); return [("hair", H), ("cloth", outward(r, C))]
        if h == "topi":
            n, m = 32, 9; a = np.linspace(0, 2 * np.pi, n + 1); hx = np.abs(skull[:, 0]).max() * 1.02; hl = (skull[:, 2].max() - zb) / 2 * 1.05; mid = (skull[:, 2].max() + zb) / 2 - .03; rows = [(0., 1.03, 0), (.10, 1.045, 0), (.34, 1.0, .1), (.56, .86, .2), (.68, .55, .6), (.68, .30, .8), (.67, .0, 1)]; P = []
            for y, r, z in rows: P.append(np.stack([np.sin(a) * hx * r, e[1] + .56 + y * 1.12 + .06 * np.cos(a) - .10 * np.clip(-np.cos(a), 0, 1), mid + np.cos(a) * hl * (r + (1.03 - r) * .55)], 1))
            P = np.array(P); m = len(rows); i = np.arange((n + 1) * m).reshape(m, n + 1); p, q, d, g = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]; tri = np.concatenate([np.stack([p, q, d], -1).reshape(-1, 3), np.stack([p, d, g], -1).reshape(-1, 3)]); r = rigid(P.reshape(-1, 3), tri, "head", np.stack([np.repeat(a[None], m, 0), np.repeat(np.arange(m)[:, None] * .3, n + 1, 1)], -1).reshape(-1, 2)); H = hair_style("short04", v, J, body)[0][1]; c = H.pos[H.tri].mean(1); H = pick(H, c[:, 1] < e[1] + .80); return [("hair", H), ("cloth", outward(r, C))]
        # the end of the sari or the dupatta over the head
        # a smooth hood: around the back of the head from ear to ear, falling on the shoulders
        n, m = 36, 22; a = np.linspace(-2.05, 2.05, n + 1); A, T = np.meshgrid(a, np.linspace(0, 1, m)); hx = np.abs(skull[:, 0]).max(); mid = hz + .20; ytop = top + .13; S = J["upperarm.L"]
        Y = ytop - (ytop - (J["neck"][1] - 1.25)) * T ** 1.15; hgt = np.clip((ytop - Y) / (ytop - e[1] - .1), 0, 1); dome = np.sqrt(1 - (1 - hgt) ** 2.4); shoulder = smooth(J["neck"][1] + .75, J["neck"][1] - .55, Y)
        rx = dome * (hx + .22) + shoulder * 1.05; rb = dome * (mid - zb + .22) + shoulder * .42; rf = dome * (.82) + shoulder * .30; back = np.cos(A) > 0; ang = A; px = np.sin(ang) * rx; pz = mid - np.cos(ang) * np.where(back, rb, rf); fold = .035 * np.sin(ang * 13) * smooth(.45, 1, T); px += np.sin(ang) * fold; pz -= np.cos(ang) * fold
        P = np.stack([px, Y, pz], -1); i = np.arange((n + 1) * m).reshape(m, n + 1); p, q, d, g = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]; tri = np.concatenate([np.stack([p, q, d], -1).reshape(-1, 3), np.stack([p, d, g], -1).reshape(-1, 3)]); r = rigid(P.reshape(-1, 3), tri, "head", np.stack([A * .6, T * 2.4], -1).reshape(-1, 2)); n_ = np.cross(r.pos[r.tri[:, 1]] - r.pos[r.tri[:, 0]], r.pos[r.tri[:, 2]] - r.pos[r.tri[:, 0]]); r.tri = r.tri if (n_ * (r.pos[r.tri].mean(1) - C)).sum() > 0 else r.tri[:, ::-1].copy(); r.renorm(); k = smooth(J["neck"][1] + .55, J["neck"][1] - .35, r.pos[:, 1]); r.w[:] = 0; r.w[:, BI["head"]] = 1 - k; r.w[:, BI["chest"]] = k
        H = hair_style("bun", v, J, body)[0][1]; c = H.pos[H.tri].mean(1); H = pick(H, c[:, 2] > hz + .1); return [("hair", H), ("cloth", r)]
    b = OF.get(h, h); H, _ = proxy(v, f"hair/{b}/{b}"); H.push(.045 if b.startswith("short") else .025); long(H)
    if h == "horseshoe": c = H.pos[H.tri].mean(1); return [("hair", pick(H, (c[:, 1] < e[1] + .52 - .22 * smooth(hz + .2, hz + .7, c[:, 2])) & (c[:, 2] < hz + .72)))]
    if h in ("bun", "plait", "ponytail01"):
        L = list(pieces(H)); tail = [q for q in L if q.pos[:, 2].min() < zb - .45 and q.pos[:, 1].min() < e[1] - 1.]; cap = join([q for q in L if q not in tail]); cap = cap if h == "ponytail01" else pick(cap, cap.pos[cap.tri][:, :, 1].min(1) > e[1] - .62); tie = np.vstack([q.pos for q in tail]); ty = tie[:, 1].max() - .22; tz = zb - .02
        if h == "ponytail01": return [("hair", H), ("flower", flowers([[np.cos(t) * .40, ty - .02 + np.sin(t) * .34, zb + .02 - .05 * np.cos(2 * t)] for t in np.linspace(0, 2 * np.pi, 17)[:-1]]))]
        if h == "bun":
            by = ty - .30; t = np.linspace(0, 1, 46); r = .33 * (1 - t) ** .75 + .02; w = t * 2 * np.pi * 2.6; C_ = np.stack([np.cos(w) * r, by + np.sin(w) * r * .95, tz - .10 - .27 * t], 1); coil = pipe(C_, .135 - .03 * t, 7, b, turns=.6); core = ellipsoid([0, by, tz - .06], [.40, .38, .22], "head", (1, 1, 1), 14); x0, y0, s = patch(b); core.uv = np.array([x0, y0]) + s * (.05 + .9 * (core.uv / [2 * np.pi, np.pi])); ring = [[np.cos(q) * .50, by + np.sin(q) * .47, tz + .0] for q in np.linspace(0, 2 * np.pi, 19)[:-1]]
            return [("hair", join([cap, core, coil])), ("flower", flowers(ring, .08))]
        # three strands down the back
        bz = lambda y: body.pos[(np.abs(body.pos[:, 0]) < .35) & (np.abs(body.pos[:, 1] - y) < .22)][:, 2].min(); y1 = J["spine"][1] + .1; n = 64; t = np.linspace(0, 1, n); yy = ty - .15 + (y1 - ty + .15) * t; back = np.array([min(bz(y) if y > y1 - .3 else 9, zb if y > J["neck"][1] + 1.2 else 9) for y in yy]); back = np.minimum(back, np.interp(yy, [y1, J["neck"][1] - .2, ty], [back[-1], back[np.argmin(np.abs(yy - J["neck"][1] + .2))], tz])) - .20
        for _ in range(6): back = np.convolve(np.pad(back, 2, "edge"), np.ones(5) / 5, "valid")
        A = .135 * (1 - .45 * t) * smooth(-.02, .06, t); S = []; w = t * 2 * np.pi * 5.0
        for q in range(3): f = w + q * 2 * np.pi / 3; S.append(pipe(np.stack([A * np.sin(f), yy, back - .06 * np.sin(2 * f)], 1), .115 * (1 - .42 * t) * smooth(-.25, .04, t), 7, b, turns=.8))
        S.append(pipe(np.array([[0, y1 + .04 - .5 * q, back[-1] + .02 * q] for q in np.linspace(0, 1, 7)]), np.array([.05, .07, .085, .085, .07, .045, .005]), 7, b)); knob = ellipsoid([0, ty - .10, tz - .10], [.21, .20, .17], "head", (1, 1, 1), 10); x0, y0, s = patch(b); knob.uv = np.array([x0, y0]) + s * (.05 + .9 * (knob.uv / [2 * np.pi, np.pi])); r = join(S); long(r)
        fl = flowers([[np.cos(q) * .27, ty - .12 + np.sin(q) * .25, tz - .06] for q in np.linspace(0, 2 * np.pi, 13)[:-1]] + [[(-1) ** i_ * .10, ty - .45 - .13 * i_, np.interp(ty - .45 - .13 * i_, yy[::-1], back[::-1]) - .13] for i_ in range(5)], .08); return [("hair", join([cap, knob, r])), ("flower", fl)]
    return [("hair", H)]
def _long(p, J): k = smooth(J["neck"][1] + .5, J["neck"][1] - .6, p.pos[:, 1]); p.w[:] = 0; p.w[:, BI["head"]] = 1 - k; p.w[:, BI["chest"]] = k; return p

def shade_on(p, solid, rays=28, reach=2.2):
    import bpy; from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    P = np.vstack([q.pos for q in solid]); T = []; o = 0
    for q in solid: T.append(q.tri + o); o += len(q.pos)
    bvh = BVHTree.FromPolygons([Vector(x) for x in P], [tuple(map(int, t)) for t in np.vstack(T)]); rng = np.random.default_rng(4); d = rng.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; seen = {}; c = np.array([0, P[:, 1].mean(), 0])
    for i, (x, n) in enumerate(zip(p.pos, p.nrm)):
        k = (*np.round(x, 1), *np.round(n, 0))
        if k not in seen:
            q = d + n * 1.02; q /= np.linalg.norm(q, axis=1)[:, None]; a = Vector(x + n * .06); hit = 0.
            for r in q: h = bvh.ray_cast(a, Vector(r), reach); hit += (1 - h[3] / reach) if h[0] is not None else 0
            seen[k] = 1 - hit / rays
        p.col[i, :3] *= .35 + .65 * min(1., seen[k] * 1.12)
def do_hair(name):
    j, P, image = read_glb(f"{SRC}/{name}.glb"); v, k, lo, lift, _ = lift_of(name, P); J = joints(v); body = group(v, normals(v, TRI["body"]), "body"); G = Glb(); mats = {n: G.material(n, rough=.6, double=True) for n in ("hair", "flower", "cloth")}; meshes = []; b0 = skeleton(G, J, lift); trunk = Part(body.pos, body.nrm, body.uv, body.w, body.tri[body.pos[body.tri][:, :, 1].mean(1) > J["spine"][1]], body.col)
    for h in HAIR_M if SPEC[name][0] == "m" else HAIR_F:
        L = hair_style(h, v, J, body)
        for n, p in L:
            shade_on(p, [trunk] + [q for _, q in L]); p.pos[:, 1] += lift
            if n == "cloth": p.col[:, :3] = .72 + .28 * p.col[:, :3]
            elif n == "hair": p.col[:, :3] = .25 + .75 * p.col[:, :3]
        meshes.append(write_mesh(G, h, [(p, mats[n]) for n, p in L]))
    finish(G, "hair_" + name, meshes, b0, f"{OUT_P}/hair_{name}.glb")

# ------------------------------------------------------------------ pictures
SKINS = {"m0": ("young_lightskinned_male_diffuse", "man_tee"), "m1": ("young_lightskinned_male_diffuse2", "man_tee"), "m2": ("young_lightskinned_male_diffuse3", "man_tee"), "m3": ("middleage_lightskinned_male_diffuse", "man_tee"), "m4": ("middleage_lightskinned_male_diffuse2", "man_tee"), "m5": ("young_darkskinned_male_diffuse", "man_tee"),
         "mo0": ("old_lightskinned_male_diffuse", "man_veshti"), "mo1": ("old_lightskinned_male_diffuse2", "man_veshti"), "mb": ("middleage_lightskinned_male_diffuse2", "man_tee"),
         "f0": ("young_lightskinned_female_diffuse", "woman_tee"), "f1": ("young_lightskinned_female_diffuse2", "woman_tee"), "f2": ("young_lightskinned_female_diffuse3", "woman_tee"), "f3": ("middleage_lightskinned_female_diffuse", "woman_tee"), "f4": ("middleage_lightskinned_female_diffuse2", "woman_tee"),
         "fo0": ("old_lightskinned_female_diffuse", "woman_elder"), "fo1": ("old_lightskinned_female_diffuse2", "woman_elder")}
_canon = {}
def canon(name, w=512, h=1024):
    if (name, w) not in _canon:
        v, k, lo = base_shape(name); v = (v - [0, lo, 0]) * k; J = joints(v); body = group(v, normals(v, TRI["body"]), "body"); c = body.uv[body.tri].mean(1); b = HEAD_BOX; W3 = sum(body.w[body.tri][:, :, BI[q]].mean(1) for q in ("head", "neck", "chest")); hd = (c[:, 0] > b[0]) & (c[:, 1] > b[1]) & (c[:, 1] < b[3]) & (W3 > .5)
        A, B = pick(body, hd), pick(body, ~hd); A.uv = np.stack([(A.uv[:, 0] - b[0]) / (b[2] - b[0]), (A.uv[:, 1] - b[1]) / (b[3] - b[1])], 1); P, M = uv_map(A, w, h); _canon[(name, w)] = (v, J, P, M, fade(P, M, border(A, B)))
    return _canon[(name, w)]
# The brows are painted on the skin, so they fit every face and cost nothing to draw. Per picture:
# inner end, outer end (dm from the middle), height over the eye at the inner end, top, outer end, where the top is, thickness, how full
BROWS = {1: (.10, .60, .100, .125, .045, .60, .052, 1.), 2: (.12, .62, .095, .15, .06, .66, .040, .95), 3: (.08, .63, .115, .13, .05, .50, .064, 1.), 9: (.05, .64, .10, .15, .06, .55, .056, .85), 12: (.13, .57, .09, .11, .07, .5, .044, .9), 5: (.12, .60, .135, .175, .055, .62, .026, 1.), 6: (.13, .58, .14, .165, .08, .55, .032, 1.), 7: (.10, .61, .145, .19, .06, .66, .036, 1.)}
OF_SKIN = {"m0": 1, "m1": 3, "m2": 9, "m3": 2, "m4": 12, "m5": 3, "mb": 2, "mo0": 9, "mo1": 1, "f0": 5, "f1": 6, "f2": 7, "f3": 5, "f4": 6, "fo0": 5, "fo1": 6}
def brow_at(i, x, y, hairs):      # x from the middle, y over the eye, in dm
    x0, x1, a, t, b, m, th, full = BROWS[i]; x = np.abs(x); u = (x - x0) / (x1 - x0); mid = np.where(u < m, a + (t - a) * np.sin(np.clip(u / m, 0, 1) * np.pi / 2), b + (t - b) * np.cos(np.clip((u - m) / (1 - m), 0, 1) * np.pi / 2))
    w = th * (.62 + .38 * smooth(.0, .30, u)) * (1 - .72 * smooth(.45, 1., u)) * smooth(-.04, .06, u) * smooth(1.03, .9, u); d = np.abs(y - mid) / np.maximum(w * (.62 if i in (1, 2, 3, 9, 12) else .85), 1e-4); return np.clip((1.2 - d) * 1.5 + (hairs - .5) * .9 - (1 - full) * 1.2, 0, 1) * (w > .004)
def lash_at(e, x, y):        # the dark edge of the upper lid
    q = (np.abs(x) - abs(e[0])) / .20; return np.clip(1 - np.abs(y - e[1] - .066 * np.sqrt(np.clip(1 - q * q, 0, 1)) - .004) / .016, 0, 1) * (np.abs(q) < 1.08)
def do_skins():
    for n, (f, name) in SKINS.items():
        w, h = 1024, 2048; v, J, P, M, fd = canon(name, w, h); e = eye_of(v); s = Image.open(f"{MH}/skins/textures/{f}.png").convert("RGB"); S = s.width; b = HEAD_BOX; a = np.asarray(s.crop([int(q * S) for q in b]).resize((w, h), 3)).astype("f4") / 255.; front = M & (P[..., 2] > J["head"][2] + .6) & (P[..., 1] < e[1] + .4) & (P[..., 1] > e[1] - 1.1)
        a = a / np.median(a[front], 0) * REF; fd = np.maximum(fd, cv2.GaussianBlur(front.astype("f4"), (0, 0), 45) * M); L = a.mean(2, keepdims=True); a = np.clip(L + (a - L) * 1.05, 0, 1); a = REF.mean() * 0 + a
        if n[1] == "5": a = REF + (a - REF) * .62; q = a.mean(2, keepdims=True) / REF.mean() * REF; a = q + (a - q) * .30        # the dark picture has twice the contrast when it is brought to the common tone
        old = n[1] == "o"; hl = hairline(P, J, e, n[0]); q = np.zeros_like(V); target(q, "ears/l-ear-scale-incr", 1.); target(q, "ears/r-ear-scale-incr", 1.); ears = np.abs(q).max(1) > .3 * np.abs(q).max(); ears[13380:] = False; H_ = np.nonzero(HEADW)[0]; ear = np.zeros((h, w), "f4"); ear[M] = ears[H_][cKDTree(v[H_]).query(P[M])[1]]; ear = cv2.GaussianBlur(ear, (0, 0), 5); roots = smooth(-.04, .16, hl) * M * (1 - ear); fd = np.maximum(fd, ear); rng = np.random.default_rng(4); dots = np.asarray(Image.fromarray((rng.random((h, w)) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(1))).astype("f4") / 255.
        if n == "mb": crown = smooth(e[1] + .50 - .22 * smooth(J["head"][2] + .2, J["head"][2] + .7, P[..., 2]), e[1] + .34 - .22 * smooth(J["head"][2] + .2, J["head"][2] + .7, P[..., 2]), P[..., 1]); bare = smooth(-.10, .10, hl)[..., None] * M[..., None]; a = a * (1 - bare) + (REF * 1.05 + (dots[..., None] - .5) * .05) * bare; roots = roots * crown * smooth(J["head"][2] + .9, J["head"][2] + .6, P[..., 2])
        k = np.clip(roots * (.93 if n != "mb" else .7), 0, 1)[..., None]; a = a * (1 - k) + np.array((.030, .024, .022) if not old else (.34, .325, .31)) * k
        x, y, z = P[..., 0], P[..., 1], P[..., 2]; near = (z > J["head"][2] + .4) * M; st = np.sin((np.abs(x) * 1.0 + (y - e[1]) * 1.6) * 210 + 9 * dots) * .5 + .5; ink = np.array((.035, .026, .022) if not old else (.26, .245, .23))
        k = np.clip(brow_at(OF_SKIN[n], x, y - e[1], st), 0, 1) * near * .94; a = a * (1 - k[..., None]) + ink * k[..., None]; k = (lash_at(e, x, y) * near * (.9 if n[0] == "f" else .7))[..., None]; a = a * (1 - k) + np.array((.03, .022, .02)) * k
        lu = a.mean(2).astype("f4"); g = cv2.GaussianBlur(lu, (0, 0), 1.0) - cv2.GaussianBlur(lu, (0, 0), 7); g *= 1 - np.clip(roots, 0, 1); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1); N = np.stack([-gx * 2.4, gy * 2.4, np.ones_like(g)], 2); f3 = fd[..., None]; a = a * f3 + REF * (1 - f3); a[~M] = REF
        for u_, v_, c_ in SPOT.values(): a[int((v_ - .025) * h):int((v_ + .025) * h), int((u_ - .05) * w):int((u_ + .05) * w)] = c_
        N = N * f3 + np.array([0, 0, 1.]) * (1 - f3); N[~M] = (0, 0, 1); N /= np.linalg.norm(N, axis=2, keepdims=True); pic = lambda q: Image.fromarray((np.clip(q, 0, 1) * 255).astype("u1")).resize((512, 1024), 1)
        pic(a).save(f"{OUT_P}/skin_{n}.jpg", quality=91); pic(N * .5 + .5).save(f"{OUT_P}/skin_{n}_n.jpg", quality=90)
    eye_picture().resize((256, 256), 1).point(lambda z: int(255 * (z / 255) ** .72)).save(f"{OUT_P}/eye.jpg", quality=92)
    for h in sorted(set(OF.get(q, q) for q in HAIR_M + HAIR_F) - {"turban", "veil"}):        # hair in one even grey: the game gives the colour
        im = np.array(Image.open(hair_png(h)).convert("RGBA").resize((1024, 1024), 1)).astype("f4") / 255.; im[:30, 850:, 3] *= h != "ponytail01"; L = im[..., :3].mean(2); k = im[..., 3] > .3; wide = cv2.GaussianBlur(np.where(k, L, 0), (0, 0), 40) / np.maximum(cv2.GaussianBlur(k.astype("f4"), (0, 0), 40), 1e-3); L = L * (L[k].mean() / np.maximum(wide, .02)) ** .75; L = np.clip(L / max(np.quantile(L[k], .9), .05), .12, 1.5); L = cv2.GaussianBlur(np.where(k, L, 0), (0, 0), 3) / np.maximum(cv2.GaussianBlur(k.astype("f4"), (0, 0), 3), 1e-3) * ~k + L * k; o = np.dstack([L * .62] * 3 + [np.clip(im[..., 3] * 1.25, 0, 1)]); Image.fromarray((np.clip(o, 0, 1) * 255).astype("u1"), "RGBA").save(f"{OUT_P}/hair_{h}.png", optimize=True)

def do_marks():
    """Beards and forehead marks lie over the skin, so that any beard goes with any face."""
    w, h = 512, 1024; v, J, P, M, fd = canon("man_tee", w, h); f = beard_field(P, v, J); x, y, z = P[..., 0], P[..., 1], P[..., 2]; rng = np.random.default_rng(7); G3 = rng.random((64, 64, 64)).astype("f4")
    from scipy.ndimage import map_coordinates, gaussian_filter
    val = lambda sx, sy, sz, o: map_coordinates(G3, [(x * sx + o) % 63, (y * sy + o * 2) % 63, (z * sz + o * 3) % 63], order=1, mode="wrap")
    hairs = lambda: np.clip(.55 * val(34, 4.5, 34, 3) + .45 * val(70, 8, 70, 11), 0, 1); st = hairs(); fine = val(60, 45, 60, 5) * .5 + val(110, 90, 110, 9) * .5
    def put(n, a, dark=.05, lum=None):
        a = np.clip(a, 0, 1) * M; l = (dark * (.55 + .9 * st) if lum is None else lum * (.75 + .5 * st))[..., None] * np.array([1.0, .88, .82] if lum is None else [1, .99, .97]); l[a < .02] = np.median(l[a > .3], 0) if (a > .3).any() else .1; l = np.round(l * 85) / 85; im = Image.fromarray((np.clip(np.dstack([l, a]), 0, 1) * 255).astype("u1"), "RGBA"); im.save(f"{OUT_P}/mark_{n}.png", optimize=True)
    edge = lambda m, s=.55: smooth(.0, .55, m - s * (1 - m) * st * 1.4) * (.80 + .35 * st); jaw, mou, br, chin = f["jaw"], f["mou"], f["bridge"], f["chin"]; X = f["x"]; my = f["my"]
    thin = mou * (1 - smooth(.03, .06, np.abs(y - my - .150 + .30 * np.maximum(X - .08, 0)) * 1.0)); long_ = np.maximum(mou, np.exp(-(((X - .315) / .055) ** 2 + ((y - my + .01) / .15) ** 2) ** 2) * (z > f["mz"] - .45))
    stub = np.clip(np.maximum(jaw, mou * .8), 0, 1) * (.30 + .75 * smooth(.35, .75, fine)); put("stubble", stub * .62, .075); put("shadow", np.maximum(jaw, mou * .8) * (.6 + .5 * fine) * .30, .11)
    put("moustache", edge(mou)); put("pencil", edge(thin, .35)); put("handlebar", edge(long_)); put("goatee", edge(np.maximum.reduce([mou, br, chin]))); put("short", edge(np.maximum.reduce([jaw, mou, br])) * .93, .06); strap = jaw * smooth(-.45, -.62, y - my - .55 * np.clip(X - .3, 0, 1) - .55 * np.clip(X - .6, 0, 1)); put("strap", edge(np.maximum(strap, chin * .9)))
    put("moustache_g", edge(mou), lum=.52); put("short_g", edge(np.maximum.reduce([jaw, mou, br])) * .9, lum=.50); put("stubble_g", stub * .60, lum=.52); put("handlebar_g", edge(long_), lum=.55)
    b = smooth(.05, .5, np.maximum.reduce([jaw, mou, br]) * 1.15 - .50 * (1 - st)) * M; l = np.round((.36 + .40 * st) * 60) / 60; l[b < .02] = .5; Image.fromarray((np.clip(np.dstack([l, l, l, b]), 0, 1) * 255).astype("u1"), "RGBA").save(f"{OUT_P}/beard.png", optimize=True)      # for the shell: grey, the game gives the colour of the hair
    v, J, P, M, fd = canon("woman_tee", w, h); e = eye_of(v); x, y, z = np.abs(P[..., 0]), P[..., 1], P[..., 2]; fz = z > J["head"][2] + .4; hl = hairline(P, J, e, "f")
    def mark(n, L):
        o = np.zeros((h, w, 4), "f4")
        for m, c in L: m = (np.clip(m, 0, 1) * M)[..., None]; o[..., :3] = np.where(o[..., 3:] + m > 0, (o[..., :3] * o[..., 3:] * (1 - m) + np.array(c) * m) / np.maximum(o[..., 3:] * (1 - m) + m, 1e-6), np.array(c)); o[..., 3:] = o[..., 3:] * (1 - m) + m
        Image.fromarray((np.clip(o, 0, 1) * 255).astype("u1"), "RGBA").save(f"{OUT_P}/mark_{n}.png", optimize=True)
    by = e[1] + .335; dot = lambda r, dy=0.: smooth(r + .012, r - .008, np.hypot(x, y - by - dy)) * fz; kajal = np.exp(-(((x - abs(e[0])) / .20) ** 2 + ((np.abs(y - e[1] + .004) - .062) / .018) ** 2) ** 2) * fz * .75; lips = np.exp(-(((x) / .23) ** 2 + ((y - my_f(v)) / (.095 - .06 * np.clip(x / .3, 0, 1))) ** 2) ** 3) * fz; part = smooth(.05, .02, x) * smooth(.02, .12, hl) * (1 - smooth(.75, .95, hl)) * (z > J["head"][2] + .3)
    red, maroon, black = (.55, .02, .04), (.33, .02, .06), (.03, .02, .02); mark("dot", [(dot(.036), red)]); mark("small", [(dot(.022), black), (kajal, black)]); mark("big", [(dot(.060), maroon), (kajal * .8, black)]); mark("sindoor", [(dot(.045), red), (part, (.62, .05, .04))]); mark("kajal", [(kajal, black)]); mark("lips", [(kajal, black), (lips * .60, (.45, .07, .09)), (dot(.024), maroon)]); mark("sandal", [(smooth(.030, .015, np.abs(y - by - .10)) * smooth(.20, .15, x) * fz * .85, (.80, .68, .45)), (dot(.030), red)])
    v, J, P, M, fd = canon("man_tee", w, h)      # what men wear on the forehead goes together with a moustache
def my_f(v): up, lo = v[TRI["helper-upper-teeth"].ravel()], v[TRI["helper-lower-teeth"].ravel()]; return (up[:, 1].min() + lo[:, 1].max()) / 2 + .02

def do_cloth():
    """Tiles of 32 cm: white ink with alpha; the game lays them over the cloth in the second colour."""
    N = 256; y, x = np.mgrid[0:N, 0:N].astype("f4"); A = {}
    band = lambda t, p, w, o=0: (((t + o) % p) < w).astype("f4"); r = np.random.default_rng(3)
    A["check"] = np.clip(band(x, 32, 5) * .55 + band(y, 32, 5) * .55, 0, .85); A["gingham"] = band(x, 16, 8) * .42 + band(y, 16, 8) * .42; A["plaid"] = np.clip(band(x, 64, 22) * .40 + band(y, 64, 22) * .40 + band(x, 64, 3, 24) * .45 + band(y, 64, 3, 24) * .45, 0, .9); A["window"] = np.maximum(band(x, 64, 3), band(y, 64, 3)) * .75
    A["pin"] = band(x, 16, 2) * .75; A["stripe"] = band(x, 32, 12) * .75; A["hoop"] = band(y, 64, 26) * .85; A["chest"] = np.maximum(band(y, 256, 40, 110), band(y, 256, 8, 160)) * .9; A["fine"] = band(x, 8, 2) * .45 + band(y, 8, 2) * .25
    def flower(step, big, f):
        row = np.floor(y / step); u = (x + (row % 2) * step / 2) % step - step / 2; w = y % step - step / 2; q = np.hypot(u, w) / big; t = np.arctan2(w, u); return f(q, t, u / big, w / big)
    A["buti"] = flower(64, .55, lambda q, t, u, w: ((q < 13 + 9 * np.cos(5 * t)) & (q > 4)) | ((np.abs(q - 30) < 2.4) & (np.cos(10 * t) > -.2))) * .9; A["dots"] = flower(32, 1., lambda q, t, u, w: q < 4.5) * .9; A["bandhani"] = flower(32, 1., lambda q, t, u, w: (np.abs(q - 7) < 1.6) | (q < 1.8)) * .85
    def mango(q, t, u, w): c = 7 * np.sin(np.clip((8 - w) / 30, 0, 1) * 2.4); R = lambda a: np.where(w > 6, np.hypot(u, w - 6) < 13 - a, np.abs(u - c) < (13 - a) * np.clip(1 - (6 - w) / (27 - a), 0, 1) ** .8); return (R(0) & ~R(3.2)) | (np.hypot(u - 1, w - 5) < 4.2) | ((np.abs(np.hypot(u - 1, w - 5) - 7) < 1.1) & (np.cos(8 * np.arctan2(w - 5, u - 1)) > -.1))
    A["paisley"] = flower(64, 1., mango) * .85
    t = np.abs((x % 32) - 16); A["zigzag"] = ((np.abs((y + t * 1.0) % 32 - 8) < 4) | (np.abs((y + t) % 32 - 18) < 1.6)) * .8; A["ikat"] = ((np.abs((x % 64) - 32) / 32 + np.abs((y % 64) - 32) / 32 < .72) & ~(np.abs((x % 64) - 32) / 32 + np.abs((y % 64) - 32) / 32 < .42) | (np.abs((x % 64) - 32) / 32 + np.abs((y % 64) - 32) / 32 < .18)) * (.55 + .4 * cv2.GaussianBlur(np.tile(r.random((N, 32)), (1, 8)).astype("f4"), (0, 0), 1.))
    A["leaf"] = flower(64, 1., lambda q, t, u, w: (np.hypot((np.abs(u) - 8) * .72 + (w + 2) * .69, ((w + 2) * .72 - (np.abs(u) - 8) * .69) * 2.3) < 9) | (np.hypot(u * 2.3, w + 14) < 9) | ((np.abs(u) < 1.1) & (w > -8) & (w < 20))) * .85; A["temple"] = np.maximum(band(y, 64, 4), ((np.abs((x % 32) - 16) < 14 * (1 - ((y % 64) - 8) / 26)) & ((y % 64) > 8) & ((y % 64) < 34)).astype("f4")) * .9; A["bloom"] = flower(128, 1.25, lambda q, t, u, w: ((q < 17 + 13 * np.cos(5 * t + .4)) & (q > 6)) | ((np.abs(q - 40) < 5) & (np.cos(7 * t) > .45))) * .9
    d = np.zeros((N, N), "f4"); d += .5 * (np.sin((x + y) * np.pi / 4) > .2); A["denim"] = d * .35 + .15 * r.random((N, N)).astype("f4")
    for n, a in A.items(): a = cv2.GaussianBlur(np.tile(a.astype("f4"), (3, 3)), (0, 0), .7)[N:2 * N, N:2 * N]; w = np.full((N, N, 4), 255, "u1"); w[..., 3] = np.clip(a * 255, 0, 255); Image.fromarray(w, "RGBA").save(f"{OUT_P}/pat_{n}.png", optimize=True)
    print({n: round(float(a.mean()), 2) for n, a in A.items()})

def do_imports():
    """New pictures are told to be compressed for the graphics card, with smaller copies for the distance."""
    for f in os.listdir(OUT_P):
        if f.endswith((".png", ".jpg")) and not os.path.exists(f"{OUT_P}/{f}.import"): open(f"{OUT_P}/{f}.import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/people/%s"\n\n[params]\n\ncompress/mode=%d\ncompress/normal_map=0\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n' % (f, 0 if f.startswith("pat_") else 2))
if __name__ == "__main__":
    only = [k for k in WHAT if k in KINDS]; L = only or KINDS; go = [w for w in WHAT if w not in KINDS] or ["kinds", "heads", "hair", "skins", "marks", "cloth"]
    if "cloth" in go: do_cloth()
    if "skins" in go: do_skins()
    if "marks" in go: do_marks()
    for k in L:
        if "kinds" in go: do_kind(k)
        if "heads" in go: do_head(k)
        if "hair" in go: do_hair(k)
    do_imports()
