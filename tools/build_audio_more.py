"""Synthesised sounds for guns, sirens, crowds and work (no samples). usage: build_audio_more.py <out>"""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt
OUT = sys.argv[1]; SR = 22050; R = np.random.default_rng(2024)
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
def loop(x, f=.4): n = int(f * SR); k = np.sqrt(np.linspace(0, 1, n)); y = x[:-n].copy(); y[:n] = y[:n] * k + x[-n:] * k[::-1]; return y
def save(n, x, g=.8):
    x = x / np.abs(x).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
T = lambda s: np.arange(int(s * SR)) / SR
N = lambda u: R.standard_normal(len(u))
def bang(d, lo, hi, dec, thump, echo):
    u = T(d); x = bp(N(u), lo, hi) * np.exp(-u * dec) * 1.6 + np.sin(2 * np.pi * (thump * u - 40 * u * u)) * np.exp(-u * 16); y = x.copy()
    for t, g in echo: i = int(t * SR); y[i:] += bp(x, 120, 1500)[:-i] * g
    y[:20] *= np.linspace(0, 1, 20); return np.tanh(y * 1.8)
save("shot", bang(.9, 300, 7000, 26, 120, [(.09, .35), (.19, .22), (.31, .14)]), .9); save("shot_big", bang(1.3, 120, 5200, 15, 80, [(.12, .45), (.26, .3), (.44, .2)]), .95)
u = T(.9); x = np.zeros(len(u))
for t, f in ((.02, 2600), (.32, 1900), (.40, 3100), (.74, 2300)): i = int(t * SR); q = T(.07); x[i:i + len(q)] += (np.sin(2 * np.pi * f * q) * .5 + bp(N(q), 1200, 6000)) * np.exp(-q * 70)
save("reload", x, .6)
u = T(4.); ph = 2 * np.pi * np.cumsum(620 + 330 * np.sin(2 * np.pi * u / 4.)) / SR; ph *= round(ph[-1] / (2 * np.pi)) * 2 * np.pi / ph[-1]; save("siren", np.tanh(1.6 * np.sin(ph)) + .25 * np.sin(2 * ph), .55)
u = T(1.2); f = np.where(u < .6, 660., 880.); ph = 2 * np.pi * np.cumsum(f) / SR; save("siren_amb", np.tanh(1.5 * np.sin(ph)) + .2 * np.sin(3 * ph), .5)
u = T(2.4); bl = np.abs(np.sin(2 * np.pi * 5.5 * u)) ** 6; save("heli", loop(bp(N(u), 40, 700) * (.25 + 1.3 * bl) + .5 * np.sin(2 * np.pi * 70 * u) * bl + bp(N(u), 1500, 4000) * .10), .7)
u = T(4.4); save("fire", loop(bp(N(u), 80, 900) * .5 + bp(N(u) * (R.random(len(u)) > .998) * 14, 900, 7000)), .6)
def babble(d, n):
    u = T(d); x = np.zeros(len(u))
    for k in range(n):
        f = R.uniform(105, 235); v = np.sign(np.sin(2 * np.pi * (f * u + 3 * np.sin(2 * np.pi * R.uniform(.2, .6) * u + k)))) * .5 + .2 * N(u); syl = np.clip(np.sin(2 * np.pi * R.uniform(2.5, 4.5) * u + k * 2) + .2, 0, 1) * np.clip(np.sin(2 * np.pi * R.uniform(.2, .5) * u + k) + .4, 0, 1); a = R.uniform(400, 800); x += (bp(v, a, a * 1.6) + .5 * bp(v, a * 2.2, a * 3.4)) * syl
    return x
save("crowd", loop(babble(7.4, 16)), .5); u = T(4.4); save("cheer", loop(babble(4.4, 14) * .5 + bp(N(u), 700, 3600) * .9), .6)
def tabla(bpm, bars, loud=1.):      # nadaswaram and thavil are hard to fake: a drum circle with a reed line
    b = 60 / bpm / 2; L = int(bars * 8 * b * SR); x = np.zeros(L + SR); pat = [1, .4, .7, .4, 1, .7, .4, .9]
    for i in range(bars * 8):
        p = pat[i % 8]; q = T(.35); s = int(i * b * SR); x[s:s + len(q)] += loud * p * (np.sin(2 * np.pi * (75 + 45 * (i % 3 == 0)) * q) * np.exp(-q * 13) + .5 * bp(N(q), 900, 5000) * np.exp(-q * 45) * (i % 2 == 0))
    return x, L, b
def reed(x, L, b, seq, base, g=.35, long=2):
    for i, n in enumerate(seq):
        if n is None: continue
        f = base * 2 ** (n / 12); q = T(b * long * 1.05); s = int(i * b * long * SR); vib = 2 * np.pi * (f * q + .9 * np.sin(2 * np.pi * 5.5 * q)); y = sum(np.sin(k * vib) / k ** .8 for k in range(1, 7)) * np.minimum(1, np.minimum(q, q[-1] - q) / .03)
        if s + len(y) < len(x): x[s:s + len(y)] += y * g
    return x
x, L, b = tabla(132, 8); x = reed(x, L, b, [0, 2, 4, 7, 9, 7, 4, 2, 4, 7, 9, 12, 14, 12, 9, 7, 12, 14, 16, 14, 12, 9, 7, 9, 12, 9, 7, 4, 2, 4, 2, 0], 311, .22); save("procession", x[:L], .75)
x, L, b = tabla(124, 8, 1.3)
for i in range(16): q = T(b * 3.8); s = int(i * b * 4 * SR); f = 55 * 2 ** ([0, 0, 3, 5][i // 4 % 4] / 12); y = np.tanh(3 * np.sin(2 * np.pi * f * q)) * np.exp(-q * 2.2); x[s:s + len(y)] += y * .9
for i in range(32): q = T(.12); s = int((i * 2 + 1) * b * SR); x[s:s + len(q)] += bp(N(q), 5000, 9000) * np.exp(-q * 40) * .8
save("club", reed(x, L, b, [0, None, 3, 5, None, 7, 5, 3, 0, None, 10, 7, None, 5, 3, None] * 2, 220, .12)[:L], .8)
u = T(1.3); x = bp(N(u), 60, 4000) * np.exp(-u * 5) + np.sin(2 * np.pi * 55 * u) * np.exp(-u * 7) * 1.5
for k in range(60): i = int(R.uniform(.25, 1.1) * SR); q = T(.02); x[i:i + len(q)] += bp(N(q), 2000, 8000) * R.uniform(.3, 1.) if i + len(q) < len(x) else 0
save("cracker", x, .85); u = T(.18); save("bat", (bp(N(u), 500, 3500) + 1.4 * np.sin(2 * np.pi * 320 * u)) * np.exp(-u * 45), .85); u = T(.6); save("ball", np.sin(2 * np.pi * (110 * u)) * np.exp(-u * 30) + .3 * bp(N(u), 300, 1200) * np.exp(-u * 50), .8)
u = T(2.4); save("drill", loop(np.sign(np.sin(2 * np.pi * 22 * u)) * bp(N(u), 200, 3000) + .4 * np.sin(2 * np.pi * 180 * u)), .6); u = T(.5); save("lock", sum(np.sin(2 * np.pi * f * u) * (u > t) * np.exp(-np.clip(u - t, 0, 9) * 28) for f, t in ((1850, 0.), (1850, .16))), .45)
u = T(1.4); x = np.zeros(len(u)); [x.__setitem__(slice(int(t * SR), int(t * SR) + 3307), x[int(t * SR):int(t * SR) + 3307] + np.sin(2 * np.pi * f * T(.15)[:3307]) * np.hanning(3307)) for t, f in ((0, 740), (.2, 740), (.7, 740), (.9, 740))]; save("ring", x, .5)
for n, f0, f1, d, rough in (("elephant", 330, 520, 1.5, .5), ("growl", 62, 48, 1.4, .9), ("monkey", 700, 1150, .5, .3), ("cluck", 420, 620, .35, .4), ("crow", 560, 470, .55, .8), ("neigh", 900, 420, 1.2, .5), ("oink", 160, 220, .4, .8), ("peacock", 680, 980, .9, .3)):
    u = T(d); ph = 2 * np.pi * np.cumsum(np.linspace(f0, f1, len(u)) * (1 + .05 * np.sin(2 * np.pi * 14 * u))) / SR; v = np.sign(np.sin(ph)) * .6 + rough * N(u); save(n, (bp(v, 250, 900) + .7 * bp(v, 1100, 2600)) * np.sin(np.pi * u / d) ** .6 * (1 if n != "monkey" else (np.sin(2 * np.pi * 9 * u) > -.2)), .7)
print("ok")
