"""Lets the Tamil voices sing: a spoken line is cut into its syllables and every syllable is moved onto a note of the melody (WORLD vocoder: pip install pyworld)."""
import re, numpy as np, wave, pyworld as pw
from scipy.signal import resample_poly
LYRICS = {
 "radio_ta": ["மெரினா மேளா வந்தாச்சு", "ஊரே ஒன்னா சேர்ந்தாச்சு", "அலை வந்து பாட்டு பாடுது", "காத்து வந்து தாளம் போடுது", "சுண்டல் வாங்க வா நண்பா", "சூரியன் போகுது பார் நண்பா"],
 "radio_ta2": ["காவேரி காற்றே மெல்ல வா", "கண்ணில் உறங்கும் கனவே வா", "நெல் வயல் எல்லாம் பாடுதே", "நெஞ்சம் உன்னைத் தேடுதே", "தூரத்தில் ஒரு தோணி போகும்", "தூங்காத நிலா கூட வரும்"]}
def syllables(t):      # a letter with its vowel sign is one syllable; a letter with the dot belongs to the one before
    return len(re.findall(r"[\u0b85-\u0b94\u0b95-\u0bb9](?!\u0bcd)", t))
def cuts(sp, ap_v, n):      # borders where the voice is weakest, at fairly even distances
    e = 10 * np.log10(sp.sum(1) + 1e-12); k = np.hanning(9); e = np.convolve(e, k / k.sum(), "same"); m = len(e); mean = m / n; D = np.full((n + 1, m + 1), 1e18); P = np.zeros((n + 1, m + 1), int); D[0, 0] = 0
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            lo, hi = max(0, int(j - mean * 2.3)), int(j - max(6, mean * .4))
            if hi < lo: continue
            a = np.arange(lo, hi + 1); c = D[i - 1, a] + 14 * np.log((j - a) / mean) ** 2 + (e[min(j, m - 1)] - e.max()) * (.5 if j < m else 0); b = int(np.argmin(c)); D[i, j] = c[b]; P[i, j] = a[b]
    o = [m]; j = m
    for i in range(n, 0, -1): j = P[i, j]; o.append(j)
    return o[::-1]
def sing(path, text, notes, total, sr):
    """notes: [start s, length s, Hz]; gives a sound of `total` seconds at rate sr"""
    w = wave.open(path); fs = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768; q = np.abs(x) > .02; i0 = max(0, int(np.argmax(q)) - 200); x = x[i0:len(x) - int(np.argmax(q[::-1])) + 200]
    f0, t = pw.harvest(x, fs, frame_period=5.); f0 = pw.stonemask(x, f0, t, fs); sp = pw.cheaptrick(x, f0, t, fs); ap = pw.d4c(x, f0, t, fs); n = syllables(text); c = cuts(sp, f0, n); notes = [list(q) for q in notes]
    while len(notes) < n: k = int(np.argmax([q[1] for q in notes])); a, d, f = notes[k]; notes[k:k + 1] = [[a, d / 2, f], [a + d / 2, d / 2, f]]
    own = [int(i * n / len(notes)) for i in range(len(notes))]; N = int(total * 200); src = np.zeros(N); f = np.zeros(N); g = np.zeros(N)
    for s in range(n):
        L = [q for q, o in zip(notes, own) if o == s]; a = int(L[0][0] * 200); b = min(N, int((L[-1][0] + L[-1][1]) * 200)); m = c[s + 1] - c[s]; z = b - a
        if z < 4: continue
        head = min(int(m * .38), z // 2); tail = min(int(m * .22), z // 4); u = np.concatenate([np.linspace(0, m * .38, head, False), np.linspace(m * .38, m * .78, z - head - tail, False), np.linspace(m * .78, m - 1, tail)]); src[a:b] = c[s] + u; g[a:b] = 1
        for q in L: f[int(q[0] * 200):min(N, int((q[0] + q[1]) * 200) + 1)] = q[2]
        k = min(12, z // 3); g[b - k:b] *= np.linspace(1, .35, k) if s < n - 1 else np.linspace(1, 0, k)
    i = np.clip(np.round(src).astype(int), 0, len(f0) - 1); lf = np.log(np.maximum(f, 60)); on = f > 0
    for j in range(1, N): lf[j] = lf[j - 1] + (lf[j] - lf[j - 1]) * .24 if on[j] and on[j - 1] else lf[j]      # the voice glides from note to note
    age = np.zeros(N); 
    for j in range(1, N): age[j] = age[j - 1] + 1 if f[j] == f[j - 1] else 0
    pitch = np.exp(lf) * (1 + .010 * np.sin(np.arange(N) * 2 * np.pi * 5.4 / 200) * np.clip((age - 30) / 40, 0, 1)); voiced = f0[i] > 0
    y = pw.synthesize(np.where(voiced & on, pitch, 0.).copy(order="C"), (sp[i] * (g ** 2)[:, None] + 1e-14).copy(order="C"), ap[i].copy(order="C"), fs, 5.); y = resample_poly(y, sr, fs)[:int(total * sr)]
    return y / max(1e-6, np.percentile(np.abs(y), 99.5)) * .5
