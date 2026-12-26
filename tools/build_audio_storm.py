"""Synthesised thunder and dust wind (no samples). usage: build_audio_storm.py <out>"""
import sys, wave, numpy as np
from scipy.signal import butter, sosfilt
OUT = sys.argv[1]; SR = 22050; R = np.random.default_rng(1212)
def lp(x, f): return sosfilt(butter(2, f, "low", fs=SR, output="sos"), x)
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x)
def save(n, x, g=.8):
    x = x / np.abs(x).max() * g; w = wave.open(f"{OUT}/{n}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
def thunder(sec, crack, seed):
    r = np.random.default_rng(seed); n = int(sec * SR); t = np.arange(n) / SR; base = lp(r.standard_normal(n), 95) * 9 + lp(r.standard_normal(n), 240) * 2.4; env = np.zeros(n)
    for _ in range(9):                                   # the rumble comes back from the houses in several waves
        a = r.uniform(.05, sec * .62); w = r.uniform(.18, .8); env += r.uniform(.35, 1) * np.exp(-a * .55) * np.where(t > a, np.exp(-(t - a) / w) * np.minimum(1, (t - a) / .05), 0)
    x = base * env
    if crack:
        for a in (.0, .07, .16, .22): i = int(a * SR); m = min(n - i, int(.5 * SR)); q = np.arange(m) / SR; x[i:i + m] += bp(r.standard_normal(m), 500, 5200) * np.exp(-q * 16) * crack * r.uniform(.5, 1)
    return np.tanh(x * 1.3) * np.minimum(1, (sec - t) / .6)
save("thunder_near", thunder(5.0, 5.0, 5)); save("thunder_far", thunder(5.5, 0, 9), .6)
