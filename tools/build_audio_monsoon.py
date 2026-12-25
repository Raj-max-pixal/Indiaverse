"""Synthesised sounds of a wet evening (no samples). usage: build_audio_monsoon.py <out>"""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt
OUT = sys.argv[1]; SR = 22050; R = np.random.default_rng(77)
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)
def save(n, x, g=.7):
    x = x / np.abs(x).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
T = lambda s: np.arange(int(s * SR)) / SR
# a frog: a row of short pulses, twice, the second a little higher
x = np.zeros(int(.75 * SR))
for t0, f, n in ((.02, 430, 9), (.36, 520, 11)):
    for k in range(n):
        q = T(.022); i = int((t0 + k * .027) * SR); x[i:i + len(q)] += (np.sin(2 * np.pi * f * q) + .6 * np.sin(2 * np.pi * f * 2.02 * q)) * np.exp(-q * 130) * (.5 + .5 * np.sin(np.pi * (k + 1) / (n + 1)))
save("frog", x + .02 * bp(R.standard_normal(len(x)), 300, 2000), .55)
# drops on a tin roof, 5 seconds that repeat
n = int(5 * SR); y = np.zeros(n)
for _ in range(1500):
    i = R.integers(0, n); q = T(.06); f = R.choice([1450, 1780, 2130, 2600, 3300]) * R.uniform(.96, 1.04); d = (np.sin(2 * np.pi * f * q) * np.exp(-q * R.uniform(60, 140)) + .5 * R.standard_normal(len(q)) * np.exp(-q * 400)) * R.uniform(.1, 1) ** 2; idx = (i + np.arange(len(q))) % n; y[idx] += d
save("tinroof", y, .5)
