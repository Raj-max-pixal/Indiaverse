"""Sounds of temple, phone and farewell: composed and synthesised here, no samples, no singer. usage: build_audio_culture.py <out>
The words of the morning chant are the old Sanskrit verse kausalya supraja rama (Valmiki, free for all); the melody is our own."""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt, lfilter, fftconvolve
OUT = sys.argv[1]; SR = 22050; R = np.random.default_rng(108)
T = lambda s: np.arange(int(s * SR)) / SR
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, min(hi, SR * .49)], "band", fs=SR, output="sos"), x)
def save(n, x, g=.7):
    x = np.tanh(x / np.abs(x).max() * 1.25); x = x / np.abs(x).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close(); print(n, round(len(x) / SR, 1), "s")
def put(x, at, y, g=1.): i = int(at * SR); e = min(len(x), i + len(y)); x[i:e] += y[:max(0, e - i)] * g
def wrap(x, at, y, g=1.): np.add.at(x, (int(at * SR) + np.arange(len(y))) % len(x), y * g)
def hall(x, sec=1.9, wet=.35, loop=True):      # a stone hall
    t = T(sec); ir = bp(R.standard_normal(len(t)), 150, 3800) * np.exp(-t * 4.2 / sec); ir /= np.sqrt((ir ** 2).sum()); y = fftconvolve(x, ir)
    if loop: z = y[:len(x)].copy(); z[:len(y) - len(x)] += y[len(x):]
    else: z = y[:len(x)]
    return x + wet * z
hz = lambda k, b: b * 2 ** (k / 12)

# --- voice: a buzzing source through throat resonances that move from vowel to vowel
V = {"a": (690, 1150, 2500), "A": (740, 1120, 2480), "i": (300, 2150, 2900), "I": (290, 2250, 2950), "u": (330, 850, 2300), "U": (320, 780, 2250), "e": (470, 1850, 2550), "o": (480, 900, 2400), "Y": (560, 1650, 2500), "m": (260, 1000, 2150), "n": (270, 1350, 2300)}
def sing(line, base, total, seed, bright=1.):
    """line: [start, length, note, consonant, vowel, end consonant] in seconds; notes in half tones above base."""
    r = np.random.default_rng(seed); n = int(total * SR); f = np.zeros(n); amp = np.zeros(n); F = [np.zeros(n) for _ in range(3)]; noise = np.zeros(n); last = hz(0, base)
    for s, d, k, c, v, e in line:
        a, b = int(s * SR), min(n, int((s + d) * SR)); m = b - a; u = np.arange(m) / SR; to = hz(k, base); f[a:b] = to + (last - to) * np.exp(-u * 26); f[a:b] *= 1 + .009 * np.sin(2 * np.pi * 5.1 * u + r.uniform(0, 6)) * np.minimum(1, u / .35); last = to
        env = np.minimum(1, u / .045) * np.minimum(1, (d - u) / .05); 
        if c in "kptcgbdj" and c: g = int((.055 if c in "kptc" else .03) * SR); env[:g] *= .05 if c in "kptc" else .3; q = np.arange(int(.025 * SR)); noise[a + g - len(q):a + g] += bp(r.standard_normal(len(q) + 200), {"k": 1200, "g": 1000, "p": 400, "b": 300}.get(c, 2300), {"k": 2600, "g": 2200, "p": 1300, "b": 1000}.get(c, 5000))[200:] * .5
        if c == "s": g = int(.085 * SR); env[:g] *= .06; noise[a:a + g] += bp(r.standard_normal(g + 300), 3800, 8500)[300:] * np.hanning(g) * .45
        if c == "r": env[:int(.07 * SR)] *= .55 + .45 * np.cos(2 * np.pi * 28 * u[:int(.07 * SR)])
        amp[a:b] = np.maximum(amp[a:b], env); vv = V[v]
        for j in range(3):
            F[j][a:b] = vv[j]; g = int(.06 * SR)
            if c in "mnvyl" and c: lead = {"m": V["m"], "n": V["n"], "v": V["u"], "y": V["i"], "l": (360, 1100, 2600)}[c]; F[j][a:a + g] = np.linspace(lead[j], vv[j], g)
            if e: g2 = int(min(.16, d * .3) * SR); F[j][b - g2:b] = np.linspace(vv[j], V["m" if e == "m" else "n"][j], g2)
        if e: g2 = int(min(.16, d * .3) * SR); amp[b - g2:b] *= .62
    for z in [f] + F: 
        w = z[z > 0]; z[z == 0] = w[0] if len(w) else 100
    ph = np.cumsum(f) / SR; x = 2 * (ph % 1) - 1; x = lfilter([1], [1, -.90], x) * .25 + .02 * r.standard_normal(n); o = np.zeros(n); B = 220
    for j, (gain, bw) in enumerate(((1., 85), (.62 * bright, 120), (.30 * bright, 190))):
        zi = np.zeros(2); rr = np.exp(-np.pi * bw / SR)
        for i in range(0, n, B): c = F[j][min(n - 1, i + B // 2)]; y, zi = lfilter([(1 - rr) * gain * 3], [1, -2 * rr * np.cos(2 * np.pi * c / SR), rr * rr], x[i:i + B], zi=zi); o[i:i + B] += y
    return o * amp + noise * .5 * amp.max()

def pluck(f, d): 
    n = max(2, int(SR / f)); b = R.uniform(-1, 1, n); m = int(d * SR); o = np.zeros(m)
    for k in range(m // n + 1): e = min(m, (k + 1) * n); o[k * n:e] = b[:e - k * n]; b = .499 * (b + np.roll(b, -1))
    return o
def bell(f, d, bright=1.): t = T(d); return sum(g * np.sin(2 * np.pi * f * m * t + i) * np.exp(-t * q) for i, (m, g, q) in enumerate(((.5, .35, 1.1), (1, 1, 1.5), (1.19, .55, 2.0), (1.51, .35, 2.6), (2.0, .55 * bright, 3.2), (2.74, .35 * bright, 4.6), (3.76, .22 * bright, 6.5), (5.1, .12 * bright, 9)))) * np.minimum(1, t / .002)

# --- the morning chant. Verse: eight syllables a quarter, long ones held double.
S0 = 138.6; DR = [0, 4, 7, 9, 12]      # own melody on five notes that rise with the sun: Sa Ga Pa Dha Sa, touching Re and Ni flat
verse = [
 [("k", "Y", "", 0, 2), ("s", "a", "", 2, 1), ("l", "A", "", 4, 2), ("s", "u", "", 4, 1), ("p", "a", "", 2, 1), ("j", "A", "", 4, 2), ("r", "A", "", 7, 2), ("m", "a", "", 7, 3)],
 [("p", "U", "", 9, 2), ("r", "A", "", 7, 2), ("s", "a", "n", 7, 2), ("d", "A", "", 4, 2), ("p", "a", "", 4, 1), ("v", "a", "", 2, 2), ("t", "a", "", 4, 1), ("t", "e", "", 4, 4)],
 [("", "u", "", 7, 2), ("t", "i", "", 9, 1), ("t", "A", "", 12, 2), ("n", "a", "", 12, 1), ("r", "a", "", 11, 1), ("s", "A", "", 9, 2), ("d", "U", "", 7, 2), ("l", "a", "", 7, 3)],
 [("k", "a", "", 4, 2), ("t", "a", "", 7, 2), ("v", "I", "", 4, 2), ("d", "Y", "", 2, 2), ("v", "a", "", 2, 1), ("m", "A", "", 4, 2), ("n", "i", "", 2, 1), ("k", "a", "m", 0, 5)],
 [("", "o", "m", 0, 6), ("", "o", "m", 7, 7)]]
unit = .235; line = []; at = 1.2; clock = []
for rep in range(2):
    for q in verse if rep == 0 else verse[:4]:
        clock.append(at)
        for c, v, e, k, n in q: line.append((at, n * unit, k + (0 if rep == 0 else (0 if k < 12 else 0)), c, v, e)); at += n * unit
        at += .75
    at += .8
L = at + 1.2; x = np.zeros(int(L * SR))
for i, (cent, g, br, lag) in enumerate(((0, 1., 1., 0), (.06, .55, .8, .018), (-.07, .5, .75, .03), (-12.03, .33, .7, .012))): put(x, lag, sing(line, S0 * 2 ** (cent / 12), L, 40 + i, br), g)
t = np.arange(len(x)) / SR; x = x / np.abs(x).max(); 
for b in np.arange(0, L - .1, 3.4):
    for j, k in enumerate((-5, 0, 0, -12)): wrap(x, b + j * .72, pluck(hz(k, S0), 3.6), .13)
for c in clock[::4]: wrap(x, c - .7 if c > .8 else c, bell(620, 3.), .07)
save("temple_chant", hall(x, 2.2, .34), .72)

# --- nadaswaram with thavil: a bright double reed, sliding between the notes, over a drone
def reed(notes, base, total):
    n = int(total * SR); f = np.full(n, hz(0, base)); a = np.zeros(n); last = f[0]
    for s, d, k, sh in notes:
        i, j = int(s * SR), min(n, int((s + d) * SR)); u = np.arange(j - i) / SR; to = hz(k, base); fr = to + (last - to) * np.exp(-u * 30)
        if sh: fr = fr * 2 ** (sh * np.sin(2 * np.pi * 6.2 * u) * np.minimum(1, u / .12) / 12)      # the shake that this music lives from
        f[i:j] = fr; a[i:j] = np.minimum(1, u / .03) * np.minimum(1, (d - u) / .025) * (.9 + .1 * np.sin(2 * np.pi * 5 * u)); last = to
    ph = np.cumsum(f) / SR; y = np.zeros(n)
    for h in range(1, 13): y += np.sin(2 * np.pi * h * ph + h * .7) * {1: .5, 2: .9, 3: 1.0, 4: .85, 5: .6, 6: .45}.get(h, .28 * (7 / h) ** 1.6) * (h * f < SR * .45)
    return bp(y + .12 * R.standard_normal(n), 250, 6500) * a
def thavil(k):
    if k == "T": t = T(.17); return np.sin(2 * np.pi * (430 * t - 120 * t * t)) * np.exp(-t * 32) + .8 * bp(R.standard_normal(len(t)), 1500, 6000) * np.exp(-t * 70)
    if k == "n": t = T(.12); return np.sin(2 * np.pi * 510 * t) * np.exp(-t * 42) + .5 * bp(R.standard_normal(len(t)), 2000, 7000) * np.exp(-t * 95)
    t = T(.34); return np.sin(2 * np.pi * (88 * t + 26 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * 9) * 1.3 + .3 * bp(R.standard_normal(len(t)), 200, 900) * np.exp(-t * 60)
bt = .36; beats = 64; L = beats * bt; x = np.zeros(int(L * SR)); sc = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
mel = [(0, 3, 4, .5), (3, 1, 5, 0), (4, 2, 4, .4), (6, 1, 3, 0), (7, 1, 2, 0), (8, 3, 1, .5), (11, 1, 2, 0), (12, 4, 0, .3), (16, 2, 4, 0), (18, 1, 5, 0), (19, 1, 6, 0), (20, 4, 7, .5), (24, 1, 6, 0), (25, 1, 5, 0), (26, 2, 4, .4), (28, 1, 5, 0), (29, 1, 4, 0), (30, 2, 2, .4)]
fast = [4, 5, 6, 7, 6, 5, 4, 3, 2, 3, 4, 5, 4, 3, 2, 1, 7, 8, 9, 8, 7, 6, 7, 6, 5, 6, 5, 4, 5, 4, 3, 2]
N = [(s * bt, d * bt * .97, sc[k], v) for s, d, k, v in mel] + [((32 + i * .5) * bt, .5 * bt * .96, sc[k], 0) for i, k in enumerate(fast)] + [((48 + s / 2) * bt, d * bt * .48, sc[min(9, k + (1 if s > 16 else 0))], v) for s, d, k, v in mel[:-3]] + [(62 * bt, 1.9 * bt, 0, .4)]
x += reed(sorted(N), 311.1, L) * .62; q = np.arange(len(x)) / SR; g = lambda f: np.round(f * L) / L; dr = sum(np.sin(2 * np.pi * g(155.6) * h * q + h) / h ** .8 for h in range(1, 9)); x += .055 * dr
P = ["D n T n D T n T".split(), "D n n T D n T T".split(), "D T n T D D T n".split(), "D n T n D n D T".split()]
for b in range(beats):
    for j in range(2): k = P[(b // 4) % 4][(b * 2 + j) % 8]; wrap(x, (b + j / 2) * bt, thavil(k), (.60 if k == "D" else .42) * R.uniform(.85, 1.1))
    if b % 8 in (6, 7): [wrap(x, (b + j / 4) * bt, thavil("T" if j % 2 else "n"), .40) for j in range(4)]
    if b % 2 == 0: wrap(x, b * bt, bell(2300, .5, 1.4), .05)      # small cymbals
save("temple_music", hall(x, .9, .16), .7)

# --- bells, conch
save("temple_bell", hall(np.concatenate([bell(392, 4.2), np.zeros(int(.3 * SR))]), 1.8, .25, False), .75)
x = np.zeros(int(4.0 * SR)); 
for i in range(26): wrap(x, i * 4.0 / 26 + R.uniform(-.008, .008), bell(1480 * (1.0 if i % 2 else 1.012), .8, 1.3), .8 if i % 2 else .6)
for i in range(16): wrap(x, i * .25, bell(330, 1.4), .30 if i % 4 == 0 else .14)
save("aarti", hall(x, 1.6, .25), .6)
t = T(3.2); f = 233 * (1 + .03 * np.minimum(1, t / .5) + .004 * np.sin(2 * np.pi * 5 * t)); ph = np.cumsum(f) / SR; x = sum(np.sin(2 * np.pi * h * ph) / h ** 1.25 for h in range(1, 9)) + .15 * bp(R.standard_normal(len(t)), 300, 2500); save("conch", hall(x * np.minimum(1, t / .3) * np.minimum(1, (3.2 - t) / .7), 1.4, .3, False), .6)

# --- ringtones, all our own
def tone(n, L, ev, wet=.12): x = np.zeros(int(L * SR)); [wrap(x, a, y, g) for a, y, g in ev]; save(n, hall(x, .5, wet), .8)
bl = lambda f, d=.5: np.sin(2 * np.pi * f * T(d)) * np.exp(-T(d) * 9) + .35 * np.sin(2 * np.pi * f * 3.01 * T(d)) * np.exp(-T(d) * 16)
tone("ring_marigold", 3.2, [(i * .16, bl(hz(k, 587)), .9) for i, k in enumerate([0, 4, 7, 12, 9, 7, 4, 7, 9, 12, 14, 12]) if k is not None])
tone("ring_veena", 3.6, [(i * .24, pluck(hz(k, 293.7), 1.4), 1.) for i, k in enumerate([0, 2, 4, 7, 9, 7, 4, 7, 12, 9, 7, 4])])
x = []; 
for k in (0, 1.7): x += [(k, bell(784, 1.6), 1.), (k + .34, bell(988, 1.6), .8), (k + .68, bell(1175, 1.6), .8)]
tone("ring_bells", 3.6, x)
u = T(.42); tr = (np.sin(2 * np.pi * 1250 * u) + np.sin(2 * np.pi * 1560 * u)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 22 * u))) * np.minimum(1, np.minimum(u, .42 - u) / .01); tone("ring_old", 3.0, [(0, tr, 1.), (.62, tr, 1.)])
dh = lambda f: np.sin(2 * np.pi * f * T(.28)) * np.exp(-T(.28) * 15); tone("ring_drum", 2.88, [(i * .18, dh({"D": 95, "t": 330, "n": 440}[k]) + (thavil("n") * .0 if 0 else 0), 1. if k == "D" else .7) for i, k in enumerate("DtntDnttDtntDDnt")] + [(i * .36, bl(hz(k, 440), .3), .5) for i, k in enumerate([0, 3, 5, 7, 5, 3, 5, 0])])
u = T(.5); x = np.zeros(int(1.6 * SR)); put(x, 0, bp(np.sign(np.sin(2 * np.pi * 150 * u)), 100, 900) * np.minimum(1, np.minimum(u, .5 - u) / .02)); save("ring_buzz", x, .35)

# --- the last way: a slow drum, a low conch far away
x = np.zeros(int(9.6 * SR)); 
def low(f=70): t = T(1.1); return np.sin(2 * np.pi * (f * t + 14 * (1 - np.exp(-t * 20)) / 20)) * np.exp(-t * 4.5) + .18 * bp(R.standard_normal(len(t)), 150, 700) * np.exp(-t * 30)
for b in range(8): wrap(x, b * 1.2, low(), 1. if b % 2 == 0 else .55); wrap(x, b * 1.2 + .3, low(96), .30) if b % 2 == 0 else None
t = np.arange(len(x)) / SR; g = lambda f: np.round(f * 9.6) / 9.6; x += .10 * sum(np.sin(2 * np.pi * g(116.5) * h * t) / h for h in range(1, 6)) * (1 + .5 * np.sin(2 * np.pi * t / 9.6)); save("farewell", hall(x, 1.2, .2), .6)
