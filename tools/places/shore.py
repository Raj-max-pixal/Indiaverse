"""Works out where waves break and where boats can float, from the baked terrain of each coastal place.
usage: python shore.py <places dir>   writes <id>.sea: 384 x 384 x (metres to the shore, open-sea share) as half floats.
Inland places with real water get floats of (metres to the bank, water level) instead."""
import sys, json, struct, zlib, glob, os
import numpy as np
from scipy import ndimage as nd
M = 384
def bake(fn):
    b = open(fn, "rb").read(); n = struct.unpack("<I", b[4:8])[0]; head = json.loads(b[8:8 + n]); base = 8 + n
    if not head["sea"]: return inland(fn, b, base, head)
    o, l, _ = head["sec"]["h"][:3]; N = int(head["n"]); R = head["R"]; h = np.frombuffer(zlib.decompress(b[base + o:base + o + l]), "f4").reshape(N, N); land = h > -0.05
    lab, k = nd.label(land); size = nd.sum(land, lab, range(k + 1)); land &= size[lab] > 40               # single rocks do not bend the waves
    g = 2 * R / (N - 1); pad = int(420 / g); wide = np.pad(land, pad, mode="edge"); d = nd.distance_transform_edt(~wide) * g if wide.any() else np.full(wide.shape, 400.)
    far = d > 130; reach = nd.distance_transform_edt(~far) * g if far.any() else np.full(d.shape, 1e3); op = np.clip(2.0 - reach / 125, 0, 1)      # canals and harbours stay calm
    d = nd.gaussian_filter(np.minimum(d, 400), 9 / g); op = nd.gaussian_filter(op, 24 / g)
    q = np.linspace(pad, pad + N - 1, M); m = np.meshgrid(q, q, indexing="ij"); out = np.stack([nd.map_coordinates(x, m, order=1) for x in (d, op)], -1).astype("f2")
    open(fn[:-6] + ".sea", "wb").write(zlib.compress(out.tobytes(), 9)); wet = h < -0.8
    return f"{head['name']}: {100 * wet.mean():.0f}% deep water, {100 * (out[..., 1] > .5).mean():.0f}% open, depth to {h.min():.1f} m, {os.path.getsize(fn[:-6] + '.sea') // 1024} KB"
def inland(fn, b, base, head):
    g = lambda k: zlib.decompress(b[base + head["sec"][k][0]:base + head["sec"][k][0] + head["sec"][k][1]]) if head["sec"][k][1] else b""
    w = np.frombuffer(g("water"), "f4").reshape(-1, 3, 3); N = int(head["n"]); R = head["R"]; h = np.frombuffer(g("h"), "f4").reshape(N, N); q = np.linspace(-R, R, M); s = q[1] - q[0]; lv = np.full((M, M), np.nan)
    for t in w:
        x, z = t[:, 0], t[:, 2]; i0, i1 = np.searchsorted(q, [x.min() - .1, x.max() + .1]); j0, j1 = np.searchsorted(q, [z.min() - .1, z.max() + .1])
        if i0 == i1 or j0 == j1: continue
        X, Z = np.meshgrid(q[i0:i1], q[j0:j1]); d = (z[1] - z[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (z[0] - z[2])
        if abs(d) < 1e-6: continue
        a = ((z[1] - z[2]) * (X - x[2]) + (x[2] - x[1]) * (Z - z[2])) / d; c = ((z[2] - z[0]) * (X - x[2]) + (x[0] - x[2]) * (Z - z[2])) / d; k = (a > -.01) & (c > -.01) & (a + c < 1.01); y = a * t[0, 1] + c * t[1, 1] + (1 - a - c) * t[2, 1]; v = lv[j0:j1, i0:i1]; v[k] = y[k]
    p = (q + R) / (2 * R) * (N - 1); G = nd.map_coordinates(h, np.meshgrid(p, p, indexing="ij"), order=1); wet = np.nan_to_num(lv, nan=-1e9) - G > .7
    lab, k = nd.label(wet); size = nd.sum(wet, lab, range(k + 1)) * s * s
    for i in range(1, k + 1):
        c = lab == i; deep = (nd.distance_transform_edt(c) * s).max(); steep = np.ptp(lv[c]) / max(np.sqrt(size[i]), 1)
        if size[i] < (20000 if any(q["type"] == "taj" for q in head["landmarks"]) else 2500) or deep < 7 or steep > .03: wet[c] = False                   # ditches, small tanks and rapids
    if not wet.any(): return None
    d, ix = nd.distance_transform_edt(~wet, return_indices=True); lv = nd.gaussian_filter(np.where(wet, lv, lv[tuple(ix)]), 1.0); d = np.where(wet, nd.distance_transform_edt(wet) * s, 0)
    out = np.stack([d, lv], -1).astype("f4"); open(fn[:-6] + ".sea", "wb").write(zlib.compress(out.tobytes(), 9)); return f"{head['name']}: {wet.sum() * s * s / 1e4:.1f} ha of water for boats, widest {2 * d.max():.0f} m, {os.path.getsize(fn[:-6] + '.sea') // 1024} KB"
if __name__ == "__main__":
    for f in sorted(glob.glob(sys.argv[1] + "/*.place")): r = bake(f); r and print(r)
