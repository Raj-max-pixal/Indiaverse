#!/usr/bin/env python3
"""Makes the stone of the temples: plain weathered stone and a carved panel with lotus flowers, beads and small dancers. Own drawing, no photographs.
usage: python3 tools/build_textures_temple.py game/assets/textures"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]; R = np.random.default_rng(7)

def noise(n, cells):
    """Smooth noise that repeats at the edges."""
    f = np.fft.fft2(R.standard_normal((n, n))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    a = np.real(np.fft.ifft2(f * np.exp(-(k / cells) ** 2))); return (a - a.mean()) / a.std()

def save(name, h, col, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(f"{OUT}/{name}_n.jpg", quality=88)
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}.jpg", quality=88)

def grain(n):
    big = noise(n, 5); mid = noise(n, 40); fine = noise(n, 220)
    v = 0.80 + 0.045 * big + 0.03 * mid + 0.045 * fine; v = np.where(fine > 1.9, v + 0.10, v); v = np.where(fine < -2.0, v - 0.16, v)
    return np.dstack([v * 1.01, v, v * 0.975]), 0.25 * mid + 0.35 * fine

def plain(n=512):
    col, h = grain(n); save("templestone", h, col, 0.35)

def carve(n=1024):
    q = n // 4; im = Image.new("L", (n, n), 0); d = ImageDraw.Draw(im)
    def lotus(x, y, r):
        for ring, m, v in [(1.0, 16, 120), (0.72, 12, 175), (0.44, 8, 225)]:
            for i in range(m):
                a = 2 * np.pi * i / m + ring; cx, cy = x + np.cos(a) * r * ring * 0.62, y + np.sin(a) * r * ring * 0.62; w = r * ring * 0.40; l = r * ring * 0.42
                p = [(cx + np.cos(a) * l * np.cos(t) - np.sin(a) * w * 0.5 * np.sin(t), cy + np.sin(a) * l * np.cos(t) + np.cos(a) * w * 0.5 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 24)]; d.polygon(p, fill=v, outline=40)
        d.ellipse([x - r * 0.14, y - r * 0.14, x + r * 0.14, y + r * 0.14], fill=250)
    def line(pts, w, v):
        d.line(pts, fill=v, width=w, joint="curve")
        for p in pts: d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=v)
    def dancer(x, y, s, f):
        P = lambda a, b: (x + a * s * f, y + b * s); v = 215
        line([P(0.02, 0.10), P(0.20, 0.30), P(0.06, 0.50)], int(s * 0.12), v); line([P(-0.02, 0.10), P(-0.20, 0.28), P(-0.12, 0.50)], int(s * 0.12), v)
        d.polygon([P(-0.15, 0.10), P(0.15, 0.10), P(0.08, -0.06), P(0.13, -0.24), P(-0.13, -0.24), P(-0.08, -0.06)], fill=v); d.ellipse([*sorted([P(-0.09, 0)[0], P(0.09, 0)[0]])[:1], P(0, -0.46)[1], sorted([P(-0.09, 0)[0], P(0.09, 0)[0]])[1], P(0, -0.27)[1]], fill=235)
        d.polygon([P(-0.10, -0.40), P(0.10, -0.40), P(0.0, -0.64)], fill=245); line([P(0.12, -0.21), P(0.30, -0.10), P(0.34, -0.32)], int(s * 0.075), v); line([P(-0.12, -0.21), P(-0.30, -0.24), P(-0.22, -0.46)], int(s * 0.075), v)
    for r in range(4):
        for c in range(4):
            x, y = c * q, r * q; d.rectangle([x + 4, y + 4, x + q - 5, y + q - 5], fill=150); d.rectangle([x + 18, y + 18, x + q - 19, y + q - 19], fill=45)
            for k in range(16):
                t = (k + 0.5) / 16 * q
                for a, b in [(t, 11), (t, q - 11), (11, t), (q - 11, t)]: d.ellipse([x + a - 5, y + b - 5, x + a + 5, y + b + 5], fill=235)
            if (r + c) % 2 == 0: lotus(x + q / 2, y + q / 2, q * 0.36)
            else:
                d.pieslice([x + 44, y + 28, x + q - 44, y + 28 + (q - 88)], 180, 360, fill=95); d.pieslice([x + 58, y + 42, x + q - 58, y + 42 + (q - 116)], 180, 360, fill=25); d.rectangle([x + 58, y + q * 0.42, x + q - 58, y + q - 34], fill=25)
                for e in (46, q - 58): d.rectangle([x + e, y + q * 0.42, x + e + 12, y + q - 30], fill=170)
                dancer(x + q / 2, y + q * 0.60, q * 0.50, 1 if c % 2 else -1); d.rectangle([x + 44, y + q - 36, x + q - 44, y + q - 26], fill=190)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(2.2)), float) / 255; soft = np.asarray(im.filter(ImageFilter.GaussianBlur(14)), float) / 255
    col, g = grain(n); shade = 0.62 + 0.42 * a + 0.35 * np.clip(a - soft, -0.5, 0.5); lit = np.roll(a, 3, 0) - np.roll(a, -3, 0); save("templecarve", a * 9 + g * 0.12, col * (shade - lit * 0.35)[..., None], 0.55)

plain(); carve()
