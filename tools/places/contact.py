"""Soft contact map of a finished place: how close the ground is to a wall (red) and how much of it is street (green).
The ground and street shaders use it for shade at the foot of houses and for dust along the road edge.
usage: python contact.py <places dir or .place files>   writes <id>.occ (WebP)"""
import json, struct, sys, zlib, glob, io
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

def bake(fn):
    b = open(fn, "rb").read(); n = struct.unpack("<I", b[4:8])[0]; H = json.loads(b[8:8 + n]); base = 8 + n; R = H["R"]
    def g(k, t):
        o, l = H["sec"][k][:2]; return np.frombuffer(zlib.decompress(b[base + o:base + o + l]) if l else b"", t)
    M = int(min(2048, round(2 * R / 1.0))); s = M / (2 * R); bi = g("bi", "<i4").reshape(-1, 6); bv = (g("bv", "<f4").reshape(-1, 2) + R) * s
    im = Image.new("L", (M, M)); d = ImageDraw.Draw(im)
    for a, c in bi[:, :2]:
        if c > 2: d.polygon([tuple(p) for p in bv[a:a + c]], fill=255)
    wall = np.asarray(im, "f4") / 255; im = Image.new("L", (M, M)); d = ImageDraw.Draw(im)
    for t in ((g("road", "<f4").reshape(-1, 3, 3)[:, :, [0, 2]] + R) * s): d.polygon([tuple(p) for p in t], fill=255)
    road = np.asarray(im, "f4") / 255
    red = np.maximum(nd.gaussian_filter(wall, 0.8 * s), 0.75 * nd.gaussian_filter(wall, 2.6 * s)); green = nd.gaussian_filter(road, 0.9 * s)
    q = np.zeros((M, M, 3), "u1"); q[..., 0] = np.clip(red * 255, 0, 255); q[..., 1] = np.clip(green * 255, 0, 255)
    f = io.BytesIO(); Image.fromarray(q).save(f, "WEBP", quality=72, method=4); out = fn[:-6] + ".occ"; open(out, "wb").write(f.getvalue()); return f"{H['name']}: {M} px, {len(f.getvalue()) // 1024} KB"

if __name__ == "__main__":
    for a in sys.argv[1:]:
        for f in sorted(glob.glob(a + "/*.place")) if not a.endswith(".place") else [a]: print(bake(f), flush=True)
