"""Synthesised horns, starter motor, wiper and engine stop (no samples). usage: build_vehicle_sounds.py <out>"""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt
OUT = sys.argv[1]; SR = 22050; R = np.random.default_rng(77)
T = lambda s: np.arange(int(s * SR)) / SR
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)
def save(n, x, g):
    k = min(200, len(x) // 4); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
    x = x / np.abs(x).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
def reed(u, f, bright=2.2): return np.tanh(bright * sum(np.sin(2 * np.pi * f * h * u + h) / h for h in range(1, 9)))
def env(u, a, r): return np.clip(u / a, 0, 1) * np.clip((u[-1] - u) / r, 0, 1)
u = T(.75); save("horn_car", (reed(u, 415) + reed(u, 523)) * env(u, .02, .05), .5)                     # two discs
u = T(1.5); f = np.interp(u, [0, .12, 1.3, 1.5], [150, 176, 176, 150]); ph = 2 * np.pi * np.cumsum(f) / SR; save("horn_air", np.tanh(2.6 * (np.sin(ph) + .7 * np.sin(1.26 * ph) + .5 * np.sin(1.5 * ph) + .4 * np.sin(2 * ph))) * env(u, .05, .16) + bp(R.standard_normal(len(u)), 900, 4000) * .06, .62)
x = np.zeros(int(1.9 * SR))      # an invented run of eight notes, as on long-distance lorries
for i, n in enumerate([0, 4, 7, 12, 11, 7, 9, 7]):
    q = T(.21); a = int(i * .22 * SR); x[a:a + len(q)] += reed(q, 392 * 2 ** (n / 12), 1.7) * env(q, .012, .03)
save("horn_tune", x, .5)
u = T(.5); save("horn_beep", (np.sin(2 * np.pi * 880 * u) + .4 * np.sin(2 * np.pi * 1760 * u)) * ((u % .25) < .16) * env(u, .01, .02), .4)      # electric scooter
u = T(.55); x = sum(np.sin(2 * np.pi * fr * u) * np.exp(-u * d) for fr, d in ((2150, 9), (3480, 12), (5230, 18))); x += np.roll(x, int(.17 * SR)) * (u > .17); save("horn_bell", x, .45)      # cycle bell
u = T(.8); w = .5 + .5 * np.sin(2 * np.pi * 9.5 * u); save("starter", (np.sign(np.sin(2 * np.pi * 88 * u + 1.5 * np.sin(2 * np.pi * 9.5 * u))) * .4 + bp(R.standard_normal(len(u)), 300, 2600)) * (.35 + .65 * w), .42)
u = T(.7); ph = 2 * np.pi * np.cumsum(48 * np.exp(-u * 2.2)) / SR; save("engine_off", np.tanh(2 * np.sin(ph)) * np.exp(-u * 5) + bp(R.standard_normal(len(u)), 100, 900) * np.exp(-u * 8) * .4, .4)
u = T(.42); save("wiper", bp(R.standard_normal(len(u)), 350, 1700) * np.sin(np.pi * u / u[-1]) ** 1.5 + .22 * np.sin(2 * np.pi * (300 + 160 * u) * u) * (u > .24) * np.exp(-(u - .24) ** 2 * 200), .22)
