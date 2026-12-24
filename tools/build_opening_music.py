"""The music of the opening film, composed and synthesised here, no samples: a drone and bells, a plucked melody, drums that grow, a long pipe, a last chord. usage: build_opening_music.py <out>"""
import sys, os
import numpy as np
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "build_music.py")).read().split("# a fast street beat")[0]; exec(src)
s = Song(92, 52, 21); SEC = s.b      # 52 beats: 33.9 s
t = np.arange(s.L) / SR; env = np.clip(t / 3, 0, 1) * np.clip((s.L / SR - t) / 3.5, 0, 1); T = 146.8
s.x += .10 * env * sum(g * np.sin(2 * np.pi * T * k * t + ph) * (1 + .25 * np.sin(2 * np.pi * r * t)) for k, g, r, ph in ((1, 1, .23, 0), (1.5, .6, .31, 1), (2, .5, .17, 2), (.5, .9, .11, 0)))
def bell(f, d=3.0): u = np.arange(int(d * SR)) / SR; return sum(g * np.sin(2 * np.pi * f * k * u) * np.exp(-u * q) for k, g, q in ((1, 1, 1.4), (2.01, .6, 2.2), (2.76, .5, 3.1), (5.4, .25, 6)))
def pipe(f, d): u = np.arange(int(d * SR)) / SR; v = 2 * np.pi * f * u + .22 * np.sin(2 * np.pi * 5.6 * u) * np.minimum(1, u / .35); e = np.minimum(1, u / .05) * np.minimum(1, (d - u) / .12); return e * filt(np.sign(np.sin(v)) * .5 + np.sin(v) + .5 * np.sin(2 * v), 350, 4200)
def put(b, y, g):      # nothing may wrap round to the start
    i = int(b * s.b * SR); y = y[: max(0, s.L - i)]; s.x[i : i + len(y)] += y * g
sc = [0, 1, 4, 5, 7, 8, 11, 12, 13, 16, 17, 19, 20, 24]      # Mayamalavagowla, the first scale every student of Carnatic music learns
f = lambda k, o=1.0: T * 2 * o * 2 ** (sc[k] / 12)
for b, k, g in ((0, 7, .5), (4, 4, .4), (7, 9, .45)): put(b, bell(f(k)), g * .7)
mel = [(8, 0), (8.5, 1), (9, 2), (10, 3), (10.5, 2), (11, 1), (12, 4), (12.5, 5), (13, 6), (14, 7), (14.5, 6), (15, 4), (16, 7), (16.5, 8), (17, 9), (18, 8), (18.5, 7), (19, 6), (20, 7), (20.5, 5), (21, 4), (22, 3), (22.5, 2), (23, 1), (24, 0), (24.5, 2), (25, 4), (25.5, 7), (26, 9), (27, 8), (28, 7), (28.5, 9), (29, 11), (30, 10), (30.5, 9), (31, 8)]
for b, k in mel: put(b, s.pluck(f(k), 1.8), .62); put(b, s.pluck(f(k, .5), 2.0), .30); put(b + .25, s.pluck(f(k, 2), .7), .12)
for b in range(12, 48):      # two-headed drum: the right hand rings, the left hand thumps
    g = np.interp(b, [12, 20, 40, 47], [.25, .55, 1, 1])
    if b < 44:
        put(b, s.thump(68, .36), g * (.95 if b % 4 == 0 else .55)); put(b + .5, s.ring(330), g * .42); put(b + .75, s.ring(415), g * .30)
        if b >= 24: put(b + .25, s.ring(415), g * .22); put(b + .5, s.thump(92, .2), g * .35)
        if b % 4 == 3: [put(b + q, s.ring(290 + 45 * i), g * .5) for i, q in enumerate((.33, .5, .67, .83))]
        if b % 2 == 0: put(b, bell(2400, .35), g * .06)
for b, d, k in ((24, 2.6, 4), (27, .9, 5), (28, 2.8, 7), (31, .9, 6), (32, 1.8, 7), (34, .9, 8), (35, .9, 9), (36, 2.7, 11), (39, .9, 10), (40, 1.8, 9), (42, .9, 8), (43, .9, 6), (44, 5.6, 7)): put(b, pipe(f(k), d * SEC), .26)
for k, g in ((0, .9), (4, .7), (7, .8), (9, .4)): put(44, bell(f(k), 5.0), g * .75); put(44, s.pluck(f(k, .5), 4.0), g * .7)
put(44, s.thump(50, .9), 1.6)
s.b = SEC; x = s.x; y = x.copy()
for d, k in ((.29, .20), (.43, .13), (.71, .08)): n = int(d * SR); y[n:] += k * x[:-n]
y = np.tanh(y / np.abs(y).max() * 1.6); y = y / np.abs(y).max() * .8; y[-int(.4 * SR):] *= np.linspace(1, 0, int(.4 * SR)); w = wave.open(f"{OUT}/opening.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close(); print("%.1f s" % (len(y) / SR))
