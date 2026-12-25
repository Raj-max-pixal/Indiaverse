"""Music for situations (chase, quiet morning, trouble ahead) and sounds that belong to some towns. Composed and synthesised here, no samples. usage: build_music_more.py <out>"""
import os, sys, numpy as np
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "build_music.py")).read(); exec(src[:src.index("# a fast street beat")])      # the instruments
# the police are behind you: low strings on one note, drums that never rest
s = Song(148, 64, 21); ch = [0, 0, 1, -2]
for b in range(64):
    c = ch[(b // 8) % 4]; s.add(b, s.thump(58), 1.0); s.add(b + .5, s.thump(92, .16), .45); s.add(b + .75, s.thump(92, .14), .35 if b % 2 else .6)
    for h in range(4): s.add(b + h / 4, s.bass(hz(c + (12 if h == 2 else 0), 55), .15), .55); s.add(b + h / 4, s.hat(.04), .22 if h else .4)
    if b % 2: s.add(b, s.clap(), .7)
    if b % 8 == 7: [s.add(b + q / 6, s.ring(220 + 45 * q), .55) for q in range(6)]
    if b % 4 == 0: s.add(b, s.flute(hz(c + [12, 13, 15, 13][(b // 4) % 4], 146.8), 3.4 * s.b, 6.5), .26)
s.save("song_chase", .7)
# early morning: a plucked line in no hurry over a soft drone
s = Song(56, 32, 33); sc = [0, 1, 4, 5, 7, 8, 11, 12, 13, 16]; t = np.arange(s.L) / SR; q = lambda f: np.round(f * s.L / SR) * SR / s.L
s.x += .07 * (np.sin(2 * np.pi * q(138.6) * t) + .7 * np.sin(2 * np.pi * q(207.7) * t) + .4 * np.sin(2 * np.pi * q(277.2) * t)) * (.8 + .2 * np.sin(2 * np.pi * q(.12) * t))
for b, k in [(0, 0), (1, 2), (2, 4), (3.5, 5), (4, 4), (6, 3), (6.5, 2), (7, 1), (8, 0), (10, 4), (11, 5), (12, 7), (13.5, 6), (14, 5), (15, 4), (16, 7), (17, 8), (18, 7), (19.5, 5), (20, 4), (22, 2), (23, 3), (24, 4), (25, 2), (26, 1), (28, 0)]: s.add(b, s.pluck(hz(sc[k], 277.2), 3.4), .6); s.add(b + .02, s.pluck(hz(sc[k], 138.6), 3.0), .25)
s.save("song_dawn", .55)
# something is about to happen
s = Song(72, 24, 44); t = np.arange(s.L) / SR
s.x += .12 * (np.sin(2 * np.pi * q(55) * t) + .5 * np.sin(2 * np.pi * q(58.3) * t) + .25 * np.sin(2 * np.pi * q(110) * t))
for b in range(24): s.add(b, s.thump(48, .5), .7 if b % 2 == 0 else 0); s.add(b + .3, s.thump(48, .5), .4 if b % 2 == 0 else 0); s.add(b, s.pluck(hz([12, 13, 12, 8][(b // 3) % 4], 110), 2.0), .22 if b % 3 == 0 else 0)
s.save("song_tense", .6)
import wave
def one(n, y, g=.7): y = y / np.abs(y).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()
t = np.arange(int(3.2 * SR)) / SR
one("bell", sum(a * np.sin(2 * np.pi * 523 * r * t + i) * np.exp(-t * d) for i, (r, a, d) in enumerate([(.5, .5, 1.0), (1, 1, 1.3), (1.19, .6, 1.8), (1.56, .5, 2.4), (2, .45, 3), (2.66, .3, 4), (3.76, .2, 6)])), .6)
e = np.minimum(1, t / .15) * np.minimum(1, (3.2 - t) / .5); one("ferry", e * sum(np.sin(2 * np.pi * f * t + .3 * np.sin(2 * np.pi * 5 * t)) / k for k, f in enumerate((98, 147, 196, 294), 1)), .6)
r = np.random.default_rng(5); t = np.arange(int(2.4 * SR)) / SR; e = np.minimum(1, t / .4) * np.minimum(1, (2.4 - t) / .6); one("cooker", e * (filt(r.standard_normal(len(t)), 1800, 5200) + .9 * np.sin(2 * np.pi * (2300 * t + 60 * np.sin(2 * np.pi * 1.1 * t)))), .4)
