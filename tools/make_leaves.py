#!/usr/bin/env python3
"""Draws the leaf cards of the trees: every leaf is painted one by one, with its own green, a bright and a shaded half and a midrib.
   leaf_a: neem-like feathered leaves. leaf_b: fine double-feathered leaves in flat layers (rain tree). leaf_c: broad glossy leaves in rosettes (mango, almond).
   Usage: python3 tools/make_leaves.py <out folder>"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
SS, T = 3, 512                     # drawn three times larger, then made smaller
def col(r, k, warm=0.0):
    b = (74 + 30 * warm, 112 + 8 * warm, 34)
    return tuple(int(max(0, min(255, c * k * r.uniform(0.92, 1.08)))) for c in b)
def leaf(d, r, x, y, a, L, w, k, warm=0.0, bend=0.0):
    """one blade from (x, y) in the direction a"""
    up, dn, mid = [], [], []
    for i in range(9):
        t = i / 8; aa = a + bend * t; mx = x + math.cos(aa) * L * t; my = y + math.sin(aa) * L * t; h = w * math.sin(math.pi * min(1, t ** 0.8)) ** 0.9 * (1 - 0.25 * t)
        nx, ny = -math.sin(aa), math.cos(aa); mid.append((mx, my)); up.append((mx + nx * h, my + ny * h)); dn.append((mx - nx * h, my - ny * h))
    d.polygon(mid + up[::-1], fill=col(r, k * 1.16, warm)); d.polygon(mid + dn[::-1], fill=col(r, k * 0.84, warm)); 
    if L > 26: d.line(mid, fill=col(r, k * 1.45, 0.4), width=max(1, int(w * 0.16)))
def feather(d, r, x, y, a, L, n, ll, lw, k, warm=0.0):
    """a stalk with leaflets on both sides"""
    b = r.uniform(-0.5, 0.5); px, py = x, y; pts = [(x, y)]
    for i in range(1, n + 1):
        aa = a + b * i / n; px += math.cos(aa) * L / n; py += math.sin(aa) * L / n; pts.append((px, py)); s = 1 - 0.45 * abs(i / n - 0.45) * 1.6
        for q in (-1, 1): leaf(d, r, px, py, aa + q * (1.05 - 0.35 * i / n) + r.uniform(-0.15, 0.15), ll * s, lw * s, k * r.uniform(0.85, 1.12), warm, q * -0.35)
    leaf(d, r, px, py, a + b, ll * 0.9, lw * 0.9, k * 1.05, warm); d.line(pts, fill=(96, 92, 52), width=max(1, int(ll * 0.05)))
def tile(kind, seed):
    N = T * SS; im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im); r = random.Random(seed); c = N / 2
    tw = []; nb = {"a": 15, "b": 15, "c": 13}[kind]; root = r.uniform(0, math.tau)       # branches that leave the middle in all directions, some longer
    for i in range(nb):
        a = root + math.tau * i / nb + r.uniform(-0.35, 0.35); L = N * (r.uniform(0.32, 0.41) if i % 2 == 0 else r.uniform(0.16, 0.30)); x, y = c + math.cos(a) * N * 0.02, c + math.sin(a) * N * 0.02; p = [(x, y)]
        for j in range(6): a += r.uniform(-0.22, 0.22); x += math.cos(a) * L / 6; y += math.sin(a) * L / 6; p.append((x, y)); tw.append((x, y, a, (j + 1) / 6))
        d.line(p, fill=(78, 66, 48), width=int(N * 0.006), joint="curve")
    for layer, k in ((0, 0.46), (1, 0.70), (2, 0.98), (3, 1.22)):       # from the dark inside to the leaves in the sun
        r.shuffle(tw)
        for (x, y, a, t) in tw:
            if layer == 3 and r.random() < 0.55: continue
            if r.random() < 0.18: continue
            warm = 1.0 if r.random() < 0.05 else r.uniform(0, 0.25); aa = a + r.uniform(-1.5, 1.5); x2 = x + r.uniform(-1, 1) * N * 0.03; y2 = y + r.uniform(-1, 1) * N * 0.03
            if kind == "a": feather(d, r, x2, y2, aa, N * r.uniform(0.085, 0.125), 8, N * 0.032, N * 0.0058, k, warm)
            elif kind == "b":
                L = N * r.uniform(0.07, 0.10)
                for q in (-0.9, -0.45, 0.0, 0.45, 0.9): feather(d, r, x2, y2, aa + q, L * (1 - 0.25 * abs(q)), 8, N * 0.0125, N * 0.0048, k * r.uniform(0.9, 1.1), warm)
            else:
                n = r.randint(6, 9)
                for i in range(n): leaf(d, r, x2, y2, aa + math.tau * i / n * 0.8 + r.uniform(-0.2, 0.2), N * r.uniform(0.055, 0.085), N * 0.0135, k * r.uniform(0.8, 1.15), warm, r.uniform(-0.4, 0.4))
    return im.resize((T, T), Image.LANCZOS)
def bleed(im):
    """colour goes on under the clear parts, so that no dark rim appears from far away"""
    a = im.getchannel("A"); base = im.convert("RGB"); out = Image.new("RGB", im.size, (62, 92, 30)); m = a.point(lambda v: 255 if v > 100 else 0); acc = out.copy()
    for rad in (24, 10, 4, 2):
        w = m.filter(ImageFilter.GaussianBlur(rad)); s = Image.composite(base, Image.new("RGB", im.size), m).filter(ImageFilter.GaussianBlur(rad)); pw, ps, po = w.load(), s.load(), acc.load()
        for y in range(im.size[1]):
            for x in range(im.size[0]):
                v = pw[x, y]
                if v > 12: q = ps[x, y]; po[x, y] = tuple(min(255, c * 255 // v) for c in q)
    acc.paste(base, (0, 0), m); acc.putalpha(a); return acc
if __name__ == "__main__":
    for kind in "abc":
        W = Image.new("RGBA", (T * 2, T * 2), (0, 0, 0, 0))
        for i in range(4): W.paste(tile(kind, ord(kind) * 100 + i), ((i % 2) * T, (i // 2) * T))
        W = bleed(W); al = W.getchannel("A").histogram(); print(kind, "covered", round(sum(al[100:]) / sum(al), 2)); W.save(f"{sys.argv[1]}/leaf_{kind}.png", optimize=True)
