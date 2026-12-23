"""Synthesised sound effects (no samples, no licences). usage: build_audio.py <out>"""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt
OUT = sys.argv[1]; SR = 22050; R = np.random.default_rng(9)
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
def loop(x, f=.5): n = int(f * SR); k = np.sqrt(np.linspace(0, 1, n)); y = x[:-n].copy(); y[:n] = y[:n] * k + x[-n:] * k[::-1]; return y
def save(n, x, g=.8):
    x = x / np.abs(x).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
T = lambda s: np.arange(int(s * SR)) / SR
t = T(16.5); no = R.standard_normal(len(t)); amb = bp(no, 60, 260) * 1.6 + bp(no, 300, 1400) * .22 * (1 + .5 * np.sin(t * .7))
def horn(f, d, k=(1, 1.26)): u = T(d); return sum(np.sign(np.sin(2 * np.pi * f * m * u)) * .5 + np.sin(4 * np.pi * f * m * u) for m in k) * np.minimum(1, np.minimum(u, d - u) / .02)
for _ in range(9): f, d = R.uniform(330, 520), R.uniform(.12, .45); s = int(R.uniform(0, 15.3) * SR); h = bp(horn(f, d), 250, 2500); amb[s:s + len(h)] += h * R.uniform(.015, .05)
for _ in range(16): d = R.uniform(.08, .16); u = T(d); s = int(R.uniform(0, 15.5) * SR); f = R.uniform(2200, 3400); amb[s:s + len(u)] += np.sin(2 * np.pi * (f * u + 1800 * u * u)) * np.sin(np.pi * u / d) * .03
save("city", loop(amb), .5)
t = T(14.5); no = R.standard_normal(len(t)); save("waves", loop(bp(no, 90, 2600) * (.25 + .75 * np.clip(np.sin(2 * np.pi * t / 7), 0, 1) ** 1.5), .5), .5)
t = T(12.5); save("night", loop(np.sin(2 * np.pi * 4300 * t) * (np.sin(2 * np.pi * 27 * t) > .2) * (np.sin(2 * np.pi * .8 * t) > -.2) * .4 + bp(R.standard_normal(len(t)), 80, 300)), .35)
def engine(f, d=2., puls=3): 
    t = np.arange(int(d * SR)) / SR; ph = (t * f) % 1; x = np.exp(-ph * 7) * np.sin(2 * np.pi * ph * puls) + .35 * np.sin(2 * np.pi * f * t) + .2 * np.sin(2 * np.pi * f / 2 * t); return x + .15 * bp(np.tile(R.standard_normal(len(t)), 2), 400, 3000)[len(t):]
def noise(d): return R.normal(size=int(d * SR))
def jet(d=3.): u = T(d + .5); x = bp(noise(d + .5)[:len(u)], 120, 1400) * .7 + bp(noise(d + .5)[:len(u)], 1800, 5200) * .25 + .10 * np.sin(2 * np.pi * 1640 * u) + .06 * np.sin(2 * np.pi * 2410 * u); return loop(x)
def prop(d=2.): u = T(d + .5); f = 38; x = sum(np.sin(2 * np.pi * f * k * u + k) / k ** .7 for k in (1, 2, 3, 4, 5, 6, 8)) + bp(noise(d + .5)[:len(u)], 200, 1800) * (.6 + .4 * np.sin(2 * np.pi * f * 2 * u)); return loop(x)
def train(d=3.2):
    u = T(d + .5); x = bp(noise(d + .5)[:len(u)], 60, 420) * .8 + bp(noise(d + .5)[:len(u)], 1500, 3800) * .08
    for b in np.arange(0, d + .5, .8):
        for o, g in ((0, 1.), (.13, .8), (.38, .7), (.51, .6)): i = int((b + o) * SR); q = np.arange(min(1800, len(x) - i)) if i < len(x) else []; x[i:i + len(q)] += g * 1.6 * np.sin(2 * np.pi * 95 * np.asarray(q) / SR) * np.exp(-np.asarray(q) / 420.) if len(q) else 0
    return loop(x)
save("engine_jet", jet(), .6); save("engine_prop", prop(), .6); save("train", train(), .6)
save("engine_auto", engine(34, puls=4), .6); save("engine_car", engine(48, puls=2), .5); save("engine_bus", engine(24, puls=3), .6)
save("horn_auto", bp(horn(415, .5, (1, 1.02)), 300, 4000), .6); save("horn_bus", bp(horn(290, .8, (1, 1.25, 1.5)), 200, 3000), .7)
for i in range(3): u = T(.16); save(f"step{i}", bp(R.standard_normal(len(u)), 120, 900 + 300 * i) * np.exp(-u * 38) + .6 * np.sin(2 * np.pi * 85 * u) * np.exp(-u * 45), .45)
u = T(.25); save("jump", bp(R.standard_normal(len(u)), 300, 1500) * np.sin(np.pi * u / .25), .3); u = T(.3); save("swing", bp(R.standard_normal(len(u)), 500, 3000) * np.sin(np.pi * u / .3) ** 3, .5); u = T(.22); save("hit", np.sin(2 * np.pi * (140 * u - 180 * u * u)) * np.exp(-u * 18) + bp(R.standard_normal(len(u)), 200, 2500) * np.exp(-u * 40), .9)
def notes(l, d=.5, g=.11):
    x = np.zeros(int((g * len(l) + d + .1) * SR))
    for i, f in enumerate(l): u = T(d); s = int(i * g * SR); x[s:s + len(u)] += (np.sin(2 * np.pi * f * u) + .4 * np.sin(4 * np.pi * f * u) + .15 * np.sin(6.02 * np.pi * f * u)) * np.exp(-u * 7)
    return x
save("click", notes([880], .08), .3); save("talk", notes([523, 659], .2, .07), .35); save("objective", notes([392, 523, 587], .5), .5); save("complete", notes([392, 494, 587, 784, 988, 784, 988], .9, .13), .6); save("coin", notes([1319, 1760], .3, .06), .4); save("fail", notes([330, 277, 220], .6, .18), .5)
# veena-like plucked menu theme in Mohanam (S R2 G3 P D2)
S = 146.83; sc = [0, 2, 4, 7, 9, 12, 14, 16, 19]; bt = .46; seq = [0, 2, 3, 4, 5, 4, 3, 2, 3, 4, 5, 6, 7, 6, 5, 4, 5, 3, 4, 2, 3, 1, 2, 0, 1, 2, 3, 2, 1, 0, 0, 0]; L = int(len(seq) * bt * SR); x = np.zeros(L)
def pluck(f, d, g):
    n = int(SR / f); b = R.uniform(-1, 1, n); o = np.zeros(int(d * SR))
    for i in range(len(o)): o[i] = b[i % n]; b[i % n] = .4985 * (b[i % n] + b[(i + 1) % n])
    return o * g
def add(s, y): ix = (s + np.arange(len(y))) % L; np.add.at(x, ix, y)
for i, k in enumerate(seq): add(int(i * bt * SR), pluck(S * 2 ** (sc[k] / 12) * 2, 2.2, .7))
for i in range(0, len(seq), 4): add(int(i * bt * SR), pluck(S, 3.5, .5)); add(int((i + 2) * bt * SR), pluck(S * 1.5, 3, .3))
for i in range(len(seq)):
    u = T(.25); add(int(i * bt * SR), np.sin(2 * np.pi * (95 if i % 4 else 70) * u) * np.exp(-u * 16) * (.55 if i % 2 == 0 else .2))
q = np.arange(L) / SR; m = lambda f: np.round(f * L / SR) * SR / L; x += .06 * (np.sin(2 * np.pi * m(S) * q) + .6 * np.sin(2 * np.pi * m(S * 1.5) * q)) * (1 + .3 * np.sin(2 * np.pi * m(.25) * q)); save("theme", x, .6)

# rushing air for freefall and the parachute (own random stream, so the sounds above never change)
R2 = np.random.default_rng(31); t = T(8.5); no = R2.standard_normal(len(t)); save("wind", loop(bp(no, 90, 700) * (1 + .25 * np.sin(2 * np.pi * t / 4)) + bp(no, 700, 3200) * .35 * (1 + .4 * np.sin(2 * np.pi * t / 2)), .5), .6)
u = T(.9); save("chute", bp(R2.standard_normal(len(u)), 80, 900) * np.exp(-u * 5) + .8 * np.sin(2 * np.pi * 60 * u) * np.exp(-u * 14), .8); u = T(.9); save("beep", (np.sin(2 * np.pi * 440 * u) + .3 * np.sin(2 * np.pi * 880 * u)) * np.exp(-u * 5), .4)
R3 = np.random.default_rng(5); u = T(.9); save("splash", bp(R3.standard_normal(len(u)), 350, 5200) * np.minimum(1, u / .012) * np.exp(-u * 6.5) + .6 * bp(R3.standard_normal(len(u)), 60, 420) * np.exp(-u * 11), .8)
t = T(8.5); no = R3.standard_normal(len(t)); dr = np.zeros(len(t)); k = R3.integers(0, len(t) - 400, 5200); e = np.exp(-np.arange(300) / 45.) * np.sin(np.arange(300) * .9)
for i in k: dr[i:i + 300] += e * R3.uniform(.1, 1)
save("rain", loop(bp(no, 500, 8000) * .5 + dr * .55, .5), .6)
t = T(6.5); no = R3.standard_normal(len(t)); save("under", loop(bp(no, 40, 260) * (1 + .4 * np.sin(2 * np.pi * t / 3)), .5), .6)

# animals: a buzzing voice through moving throat resonances (own random stream)
R4 = np.random.default_rng(77)
def voice(d, f0, forms, env, rough=.0, breath=.05):
    """f0, forms, env: lists of points spread evenly over d seconds."""
    u = T(d); at = lambda p: np.interp(u / d, np.linspace(0, 1, len(p)), p); f = at(f0) * (1 + rough * sosfilt(butter(2, 60, "low", fs=SR, output="sos"), R4.standard_normal(len(u))) * 4)
    ph = np.cumsum(f) / SR; x = 2 * (ph % 1) - 1; x = x + breath * R4.standard_normal(len(u)) * 3; o = np.zeros(len(u))
    for q, g, bw in forms:
        c = at(q); y1 = y2 = 0.; r = np.exp(-np.pi * bw / SR); w = 2 * r * np.cos(2 * np.pi * c / SR); k = (1 - r) * g; b = np.zeros(len(u)); r2 = r * r
        for i in range(len(u)): y = k * x[i] + w[i] * y1 - r2 * y2; y2 = y1; y1 = y; b[i] = y
        o += b
    return o * at(env)
b = voice(.17, [330, 470, 420, 250], [([600, 1150, 800], 1., 160), ([1500, 1900, 1500], .7, 240), ([2900, 3000], .3, 400)], [0, 1, .8, .25, 0], .25, .22)
save("bark", np.concatenate([b, np.zeros(int(.13 * SR)), b * .85, np.zeros(int(.05 * SR))]), .8)
save("meow", voice(.75, [520, 640, 700, 610, 470], [([500, 1000, 1150, 800, 450], 1., 110), ([2100, 1900, 1700, 1300, 1000], .6, 180), ([3400, 3300], .25, 300)], [0, .7, 1, .8, .35, 0], .02, .04), .5)
save("moo", voice(1.9, [95, 120, 132, 128, 112, 90], [([230, 330, 420, 400, 300], 1., 70), ([700, 850, 900, 750], .45, 120), ([2200, 2300], .10, 250)], [0, .6, 1, 1, .8, .4, 0], .04, .03), .7)
u = T(.75); g = voice(.75, [300, 340, 330, 300], [([700, 900, 850], 1., 120), ([1700, 1800], .7, 180), ([2900, 3000], .3, 300)], [0, 1, .9, .7, 0], .05, .06); save("goat", g * (.55 + .45 * np.sin(2 * np.pi * 9 * u)), .55)
c = np.zeros(int(.8 * SR))
for i in range(3): u = T(.16); s = int(i * .23 * SR); f = 2600 + 900 * np.sin(np.pi * u / .16) + 260 * np.sin(2 * np.pi * 38 * u); c[s:s + len(u)] += (np.sin(2 * np.pi * np.cumsum(f) / SR) + .5 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.sin(np.pi * u / .16) ** .6
save("chirp", c, .4)
