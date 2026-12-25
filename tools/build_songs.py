"""Songs for the car radio, one style for each part of India: composed and synthesised here, no samples, no copies. usage: build_songs.py <out> [name...]
Every song has a drone or chords, a groove, a melody of four phrases that comes back, a chorus one step higher and an interlude by another instrument."""
import sys, os, wave, subprocess, tempfile, zlib, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 32000
def filt(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
def T(d): return np.arange(int(d * SR)) / SR
def env(t, d, a=.02, r=.08): return np.minimum(1, t / a) * np.clip((d - t) / r, 0, 1)
class Band:
    def __init__(s, seed): s.r = np.random.default_rng(seed)
    def pluck(s, f, d=1.4, bright=.5):      # string picked by a finger: sitar, guitar, veena
        n = max(2, int(SR / f)); b = s.r.uniform(-1, 1, n); m = int(d * SR); o = np.zeros(m); a = .5 * (1 - bright * .04)
        for k in range(m // n + 1): e = min(m, (k + 1) * n); o[k * n:e] = b[:e - k * n]; b = a * (b + np.roll(b, -1))
        return o * env(T(d)[:m], d, .002, .05)
    def flute(s, f, d, g=0.): t = T(d); sl = np.exp(-t * 26) * g; ph = 2 * np.pi * np.cumsum(f * 2 ** (sl / 12) * (1 + .006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / .25))) / SR; return (np.sin(ph) + .25 * np.sin(2 * ph) + .08 * np.sin(3 * ph) + .06 * filt(s.r.standard_normal(len(t)), 1800, 6000)) * env(t, d, .05, .08)
    def reed(s, f, d, g=0.):      # nadaswaram, shehnai: bright, all harmonics, slides into the note
        t = T(d); sl = np.exp(-t * 20) * g; ph = 2 * np.pi * np.cumsum(f * 2 ** (sl / 12) * (1 + .008 * np.sin(2 * np.pi * 5.8 * t) * np.minimum(1, t / .2))) / SR
        y = sum(a * np.sin(k * ph) for k, a in ((1, .5), (2, .75), (3, .8), (4, .5), (5, .4), (6, .22), (7, .16), (9, .08))); return y * env(t, d, .025, .06) * .42
    def harmonium(s, f, d, g=0.): t = T(d); y = sum(a * (np.sin(2 * np.pi * f * k * t) + .7 * np.sin(2 * np.pi * f * k * 1.004 * t)) for k, a in ((1, .6), (2, .5), (3, .35), (4, .2), (5, .12), (6, .07))); return y * env(t, d, .04, .07) * .4 * (1 + .06 * np.sin(2 * np.pi * 3.1 * t))
    def fiddle(s, f, d, g=0.): t = T(d); sl = np.exp(-t * 14) * g; ph = 2 * np.pi * np.cumsum(f * 2 ** (sl / 12) * (1 + .009 * np.sin(2 * np.pi * 6 * t) * np.minimum(1, t / .3))) / SR; return filt(sum(np.sin(k * ph) / k for k in range(1, 9)), 250, 5200) * env(t, d, .07, .09) * .6
    def pad(s, fs, d): t = T(d); return sum(np.sin(2 * np.pi * f * t + i) + .5 * np.sin(2 * np.pi * f * 1.003 * t) + .25 * np.sin(4 * np.pi * f * t) for i, f in enumerate(fs)) * env(t, d, .25, .3) / len(fs)
    def bass(s, f, d): t = T(d); return (np.sin(2 * np.pi * f * t) + .45 * np.sin(4 * np.pi * f * t) + .15 * np.sin(6 * np.pi * f * t)) * np.exp(-t * 2.2) * env(t, d, .006, .04)
    def low(s, f=62): t = T(.45); return np.sin(2 * np.pi * (f * t + 1.3 * (1 - np.exp(-t * 30)))) * np.exp(-t * 9)
    def skin(s, f=310, q=17., n=.35): t = T(.26); return (np.sin(2 * np.pi * f * t) + .55 * np.sin(2 * np.pi * f * 1.59 * t) + .3 * np.sin(2 * np.pi * f * 2.14 * t)) * np.exp(-t * q) + n * filt(s.r.standard_normal(len(t)), 900, 5000) * np.exp(-t * 70)
    def slide(s, f=95): t = T(.34); return np.sin(2 * np.pi * np.cumsum(f * (1 + .7 * np.minimum(1, t / .18))) / SR) * np.exp(-t * 7)
    def stick(s): t = T(.09); return filt(s.r.standard_normal(len(t)), 1400, 6500) * np.exp(-t * 60) + .4 * np.sin(2 * np.pi * 1050 * t) * np.exp(-t * 70)
    def hat(s): t = T(.06); return filt(s.r.standard_normal(len(t)), 6000, 13000) * np.exp(-t * 60)
    def snare(s): t = T(.2); return filt(s.r.standard_normal(len(t)), 700, 7000) * np.exp(-t * 20) + .5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 22)
    def clap(s): t = T(.18); return filt(s.r.standard_normal(len(t)), 900, 4000) * (np.exp(-t * 28) + .6 * np.exp(-np.abs(t - .018) * 160))
    def bell(s, f=2100): t = T(.7); return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.51 * t)) * np.exp(-t * 7)
HIT = {"o": lambda b: b.low(), "O": lambda b: b.low(52) * 1.2, "g": lambda b: b.slide(), "d": lambda b: b.skin(300), "t": lambda b: b.skin(430, 24), "k": lambda b: b.stick(), "h": lambda b: b.hat() * .6, "s": lambda b: b.snare(), "c": lambda b: b.clap(), "b": lambda b: b.bell(2300) * .25, "r": lambda b: b.skin(205, 11, .6)}
# title, beats a minute, key, scale, steps in a bar (a step is a quarter beat or a third), bars of rhythm lines, lead, second, chords as scale steps, seed
SONGS = {
 "radio_ta": ("Marina Mela", 126, 146.8, [0, 2, 4, 7, 9], 12, ["o..r..o.r..r", "k.kk.kk.kk.k", "...d.t...dtd", "......c....."], "reed", "flute", [0, 0, 3, 0], 11),
 "radio_ta2": ("Kaveri Kaatru", 88, 130.8, [0, 2, 3, 5, 7, 9, 10], 16, ["o.....g.o...g...", "..d.d...t.d.d.t.", "h...h...h...h..."], "flute", "pluck", [0, 3, 6, 0], 23),
 "radio_kn": ("Kempu Mannu", 112, 155.6, [0, 2, 4, 7, 11], 16, ["o...o..g..o.o...", "d.d...t.d.d..td.", "h.h.h.h.h.h.h.h."], "pluck", "fiddle", [0, 2, 0, 3], 31),
 "radio_ml": ("Kayal Mazha", 96, 138.6, [0, 2, 4, 7, 9], 12, ["O.....o..o..", "k..k.kk..k.k", "d..t..d.td.t", "b..........."], "flute", "fiddle", [0, 3, 1, 0], 47),
 "radio_te": ("Godavari Galli", 132, 155.6, [0, 3, 5, 8, 10], 16, ["o..o..o.o..o..o.", "r...r.r.r...r.rr", "....c.......c..."], "reed", "pluck", [0, 2, 3, 0], 59),
 "radio_hi": ("Purani Dilli ki Shaam", 100, 146.8, [0, 2, 4, 5, 7, 9, 10], 16, ["g...o...g.g.o...", "d.t.d.d.t.t.d.d.", "h.h.h.h.h.h.h.h."], "harmonium", "fiddle", [0, 3, 4, 0], 61),
 "radio_pa": ("Sarson de Khet", 104, 164.8, [0, 2, 4, 5, 7, 9, 10], 12, ["g..g..o..g.g", "k.kk.kk.kk.k", "......c....."], "fiddle", "pluck", [0, 6, 3, 0], 73),
 "radio_en": ("Windows Down", 108, 130.8, [0, 2, 4, 5, 7, 9, 11], 16, ["o.....o.o.......", "....s.......s..s", "h.h.h.h.h.h.h.h."], "pluck", "pad", [0, 4, 5, 3], 83),
 "radio_en2": ("Coast Road", 92, 146.8, [0, 2, 4, 5, 7, 9, 11], 16, ["o...o...o...o...", "....c.......c...", "..h...h...h...h."], "flute", "pluck", [5, 3, 0, 4], 97)}
VOICE = {}      # song -> folder with six spoken lines <song>_<0..5>.wav: they are sung (tools/voice/sing.py)
def compose(name):
    sung = {}; title, bpm, key, sc, steps, lines, lead, second, chords, seed = SONGS[name]; B = Band(seed); r = B.r; st = 60 / bpm / (steps / 4); bar = steps * st; form = "IAABACBSABCBO"; bars = 4 * len(form); L = int((bars * bar + 2.5) * SR); dry = np.zeros((L, 2)); wet = np.zeros(L)
    def f(k, o=0): return key * 2 ** ((sc[k % len(sc)] + 12 * (k // len(sc) + o)) / 12)
    def put(at, y, g, pan=0., w=.15):
        i = int((at + r.normal(0, .003)) * SR); i = max(0, i); y = y[:L - i]; dry[i:i + len(y), 0] += y * g * (1 - max(0, pan)); dry[i:i + len(y), 1] += y * g * (1 + min(0, pan)); wet[i:i + len(y)] += y * g * w
    n = len(sc)
    def phrase(top, seedling):      # one bar rhythm, four bars of melody: call, answer, call, home
        q = np.random.default_rng(seedling); grid = [0, 2, 3, 4, 6, 8, 10, 11, 12, 14] if steps == 16 else [0, 2, 3, 4, 6, 8, 9, 10]; cell = sorted(set([0] + list(q.choice(grid[1:], 4 if steps == 16 else 4, False)))); cell2 = sorted(set([0] + list(q.choice(grid[1:], 3, False)))); out = []; k = top
        walk = [int(q.choice([-2, -1, -1, 1, 1, 2])) for _ in range(8)]
        for b in range(4):
            c = cell if b in (0, 2) else cell2; ch = chords[b]
            for i, s0 in enumerate(c):
                if s0 == 0: k = min((ch + m * n + v for m in (0, 1) for v in (0, 2, 4)), key=lambda z: abs(z - k))      # strong beats rest on the chord
                else: k += walk[(i + (0 if b in (0, 2) else 3)) % 8]
                k = max(0, min(2 * n + 1, k)); e = c[i + 1] if i + 1 < len(c) else steps; out.append([b * steps + s0, e - s0, k])
        out[-1][2] = n if top >= n else 0; return out
    A = phrase(n, seed); Bp = phrase(n + 3, seed + 1); C = phrase(n - 1, seed + 2); solo = phrase(n + 2, seed + 3)
    def play(inst, notes, at, g, pan, o=0):
        last = None
        for s0, d, k in notes:
            du = min(d * st * .96, 2.2); fr = f(k, o); 
            if inst == "pluck": y = B.pluck(fr, max(du, .7), .7) * .9
            elif inst == "pad": y = B.pad([fr], du)
            else: y = getattr(B, inst)(fr, max(du, .12), 0 if last is None else np.clip(last - k, -2, 2) * 1.0)
            put(at + s0 * st, y, g, pan, .32); last = k
    for q, part in enumerate(form):
        for b in range(4):
            at = (q * 4 + b) * bar; ch = chords[b]; root = f(ch, -1); on = part not in "IO" or b >= 2
            put(at, B.pad([f(ch), f(ch + 2), f(ch + 4)], bar * 1.05), .10 if part != "S" else .16, .25 * (-1) ** b, .3)
            if part != "I": 
                for s0, g in ((0, .5), (steps // 2, .34), (steps - 2, .22)): put(at + s0 * st, B.bass(root if s0 != steps - 2 else root * 1.5 / 2 * (1 if root > 110 else 2), st * (steps // 3)), g, 0, .02)
            for i, l in enumerate(lines):
                if not on and i > 0 or part == "S" and i == 0 and b < 2: continue
                for s0, h in enumerate(l):
                    if h != ".": put(at + s0 * st, HIT[h](B), (.62 if i == 0 else .30) * (1.0 if s0 % (steps // 4) == 0 else .72) * r.uniform(.85, 1.05), (0, .28, -.28, .1)[i % 4], .10)
            if b == 3 and part in "ABCS": 
                for j in range(6): put(at + (steps - 6 + j) * st, B.skin(240 + 34 * j, 16), .22 + .05 * j, .2, .15)      # the drums announce the next part
            for s0 in range(0, steps, 2 if steps == 16 else 3):
                if part != "I" or b % 2: put(at + s0 * st, B.pluck(f(ch + [0, 2, 4, 2][(s0 // 2) % 4], 1), .5, .4), .11, -.35, .2)
        t0 = q * 4 * bar; quiet = 1.0
        if name in VOICE and part in "ABC" and q != 1:
            from voice.sing import sing, LYRICS
            tune = {"A": A, "B": Bp, "C": C}[part]; o = VOICE[name][1]; quiet = .30
            for h in (0, 1):
                k = "ABC".index(part) * 2 + h; L2 = [[(a - h * 2 * steps) * st, d * st * .98, f(n2, o)] for a, d, n2 in tune if h * 2 * steps <= a < (h + 1) * 2 * steps]
                if (k, 0) not in sung: sung[(k, 0)] = sing(f"{VOICE[name][0]}/{name}_{k}.wav", LYRICS[name][k], L2, 2 * bar, SR)
                i = int((t0 + h * 2 * bar) * SR); y = sung[(k, 0)]; dry[i:i + len(y)] += y[:, None] * .80; wet[i:i + len(y)] += y * .20
        if part == "A": play(lead, A, t0, .34 * quiet, 0); q > 2 and play(second if second != "pad" else "flute", [[a, d, k + 2] for a, d, k in A[::2]], t0, .10, -.4)
        elif part == "B": play(lead, Bp, t0, .36 * quiet, 0); play(second if second != "pad" else "flute", Bp, t0, .15, .35, -1 if lead != "pluck" else 0)
        elif part == "C": play(lead, C, t0, .32 * quiet, 0)
        elif part == "S": play(second if second != "pad" else "fiddle", solo, t0, .36, .1)
    ir = r.standard_normal(int(1.5 * SR)) * np.exp(-T(1.5) * 4.2); ir2 = r.standard_normal(int(1.5 * SR)) * np.exp(-T(1.5) * 4.2); w = np.stack([fftconvolve(wet, filt(ir, 300, 6000))[:L], fftconvolve(wet, filt(ir2, 300, 6000))[:L]], 1); w *= .5 * np.sqrt((dry ** 2).mean() / max(1e-9, (w ** 2).mean()))
    y = dry + w; y = np.stack([filt(y[:, i], 38, 14500, 2) for i in (0, 1)], 1); y /= np.percentile(np.abs(y), 99.7); y = np.tanh(y * 1.15); y *= .86 / np.abs(y).max(); e = int(2.2 * SR); y[-e:] *= np.linspace(1, 0, e)[:, None]; return title, y
if __name__ == "__main__":
    out = sys.argv[1]; names = [a for a in sys.argv[2:] if "=" not in a] or list(SONGS)
    for a in sys.argv[2:]:      # sing=<folder>: Tamil songs with words
        if a.startswith("sing="): VOICE.update({"radio_ta": (a[5:], 0), "radio_ta2": (a[5:], 0)})
    for n in names:
        title, y = compose(n); p = os.path.join(tempfile.mkdtemp(), "a.wav"); w = wave.open(p, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "2", "-metadata", "title=" + title, f"{out}/{n}.ogg"], check=True); print(n, title, round(len(y) / SR, 1), "s rms", round(float(np.sqrt((y ** 2).mean())), 3), os.path.getsize(f"{out}/{n}.ogg") // 1024, "KB", flush=True)
