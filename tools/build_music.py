"""Three original pieces for the phone, the television and the cinema: composed and synthesised here, no samples. usage: build_music.py <out>"""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt
OUT = sys.argv[1]; SR = 22050
def filt(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
class Song:
    def __init__(s, bpm, beats, seed): s.b = 60 / bpm; s.L = int(beats * s.b * SR); s.x = np.zeros(s.L); s.r = np.random.default_rng(seed); s.n = beats
    def add(s, beat, y, g=1.): ix = (int(beat * s.b * SR) + np.arange(len(y))) % s.L; np.add.at(s.x, ix, y * g)
    def pluck(s, f, d=1.6):
        n = max(2, int(SR / f)); b = s.r.uniform(-1, 1, n); m = int(d * SR); o = np.zeros(m)
        for k in range(m // n + 1): e = min(m, (k + 1) * n); o[k * n:e] = b[:e - k * n]; b = .498 * (b + np.roll(b, -1))
        return o
    def flute(s, f, d, vib=5.2): t = np.arange(int(d * SR)) / SR; ph = 2 * np.pi * f * t + .35 * np.sin(2 * np.pi * vib * t) * np.minimum(1, t / .3); e = np.minimum(1, t / .06) * np.minimum(1, (d - t) / .09); return (np.sin(ph) + .28 * np.sin(2 * ph) + .10 * np.sin(3 * ph) + .05 * filt(s.r.standard_normal(len(t)), 1500, 5000)) * e
    def bass(s, f, d): t = np.arange(int(d * SR)) / SR; return (np.sin(2 * np.pi * f * t) + .4 * np.sin(4 * np.pi * f * t) + .2 * np.sign(np.sin(2 * np.pi * f * t))) * np.exp(-t * 3.2) * np.minimum(1, t / .008)
    def thump(s, f=62, d=.32): t = np.arange(int(d * SR)) / SR; return np.sin(2 * np.pi * (f * t + 40 * (1 - np.exp(-t * 30)) / 30)) * np.exp(-t * 11)
    def ring(s, f=310, d=.22): t = np.arange(int(d * SR)) / SR; return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.99 * t)) * np.exp(-t * 17) + .3 * filt(s.r.standard_normal(len(t)), 900, 4000) * np.exp(-t * 60)
    def hat(s, d=.06): t = np.arange(int(d * SR)) / SR; return filt(s.r.standard_normal(len(t)), 5000, 10000) * np.exp(-t * 55)
    def clap(s): t = np.arange(int(.18 * SR)) / SR; return filt(s.r.standard_normal(len(t)), 800, 3500) * (np.exp(-t * 26) + .6 * np.exp(-np.abs(t - .018) * 160))
    def save(s, n, g=.75):
        y = s.x.copy(); 
        for d, k in ((.31, .22), (.47, .14)): y += k * np.roll(s.x, int(d * SR))      # a little room
        y = np.tanh(y / np.abs(y).max() * 1.7); y = y / np.abs(y).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close(); print(n, round(s.L / SR, 1), "s")
def hz(k, base): return base * 2 ** (k / 12)
# a fast street beat, 6/8 feel over four, in a bright pentatonic
s = Song(132, 64, 3); sc = [0, 2, 4, 7, 9, 12, 14, 16, 19]; mel = [4, 4, 5, 4, 3, 2, 3, -1, 2, 2, 3, 2, 1, 0, 1, -1, 4, 5, 6, 5, 4, 3, 4, -1, 5, 4, 3, 2, 1, 2, 0, -1]
for b in range(64):
    s.add(b, s.thump(66), 1.0 if b % 2 == 0 else .5); s.add(b + .5, s.ring(330), .55); s.add(b + .75, s.ring(420), .35); s.add(b + .25, s.hat(), .4); s.add(b + .5, s.hat(), .5)
    if b % 2: s.add(b, s.clap(), .8)
    if b % 4 == 3: [s.add(b + q, s.ring(260 + 60 * i), .6) for i, q in enumerate((.33, .5, .67, .83))]
    s.add(b, s.bass(hz([0, 0, -5, -3][(b // 8) % 4], 73.4), .4), .6); s.add(b + .5, s.bass(hz([0, 0, -5, -3][(b // 8) % 4] + 12, 73.4), .22), .35)
for r in range(2):
    for i, k in enumerate(mel):
        if k >= 0: f = hz(sc[k], 293.7); s.add(r * 32 + i, s.flute(f, .85 * s.b, 6) if r else s.pluck(f, 1.0), .42 if r else .75); s.add(r * 32 + i + .5, s.pluck(f * 2, .5), .25)
s.save("song_beat")
# a slow flute over a drone, rain-season mood
s = Song(66, 32, 8); sc = [0, 2, 3, 7, 9, 12, 14, 15]; mel = [(0, 2, 5), (2, 1, 4), (3, 1, 3), (4, 3, 2), (7, 1, 1), (8, 2, 2), (10, 1, 3), (11, 1, 4), (12, 3.5, 5), (16, 2, 6), (18, 1, 5), (19, 1, 4), (20, 3, 3), (23, 1, 2), (24, 1.5, 1), (25.5, 1.5, 2), (27, 1, 1), (28, 3.6, 0)]
t = np.arange(s.L) / SR; q = lambda f: np.round(f * s.L / SR) * SR / s.L; s.x += .10 * (np.sin(2 * np.pi * q(130.8) * t) + .6 * np.sin(2 * np.pi * q(196) * t) + .3 * np.sin(2 * np.pi * q(261.6) * t)) * (1 + .4 * np.sin(2 * np.pi * q(.25) * t))
for b, d, k in mel: s.add(b, s.flute(hz(sc[k], 392), d * s.b * .98, 4.6), .5)
for b in range(32): s.add(b, s.pluck(hz([0, 7, 12, 7][b % 4], 130.8), 2.4), .35); s.add(b, s.thump(80, .4), .30 if b % 4 == 0 else 0); s.add(b + .5, s.ring(300), .12)
s.save("song_flute", .65)
# a night drive: steady bass, bells
s = Song(98, 48, 12); ch = [0, -4, 3, -2]
for b in range(48):
    c = ch[(b // 4) % 4]; s.add(b, s.thump(55), .9 if b % 2 == 0 else 0); s.add(b, s.clap(), .5 if b % 2 else 0)
    for h in range(2): s.add(b + h / 2, s.bass(hz(c, 55), .3), .55); s.add(b + h / 2 + .25, s.hat(), .35)
    s.add(b + .5 * (b % 2), s.pluck(hz(c + [12, 19, 24, 15][b % 4], 220), 1.5), .45)
    if b % 8 in (0, 3, 6): s.add(b, s.flute(hz(c + [24, 22, 19][(b // 3) % 3], 110), 1.3 * s.b, 5), .20)
s.save("song_night", .65)
