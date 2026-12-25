"""The morning hymn: the first verses of the old Suprabhatam (the text is many hundred years old and belongs to everybody), chanted by our own voice to an own simple tune in the
dawn raga Bhupalam, over a drone with small bells. No singer's recording is used. usage: build_chant.py <folder with chant_0..7.wav> <out.ogg>; --lines prints the lines to be spoken."""
import sys, os, subprocess, tempfile, wave, numpy as np
LINES = ["கௌசல்யா சுப்ரஜா ராம", "பூர்வா சந்த்யா ப்ரவர்த்ததே", "உத்திஷ்ட நரசார்தூல", "கர்த்தவ்யம் தைவமாஹ்நிகம்", "உத்திஷ்டோத்திஷ்ட கோவிந்த", "உத்திஷ்ட கருடத்வஜ", "உத்திஷ்ட கமலாகாந்த", "த்ரைலோக்யம் மங்களம் குரு"]
S, r, g, P, d, U = 0, 1, 3, 7, 8, 12
TUNE = [[S, S, r, g, r, g, r, S], [S, r, g, P, g, r, r, S], [g, g, P, d, P, P, g, P], [P, d, P, g, r, g, r, S], [P, P, d, U, d, U, d, P], [P, d, U, d, P, g, P, P], [g, P, d, P, g, r, g, g], [P, g, r, g, r, S, r, S]]
LEN = [.44, .44, .44, .62, .44, .44, .62, 1.35]
if "--lines" in sys.argv: print("\n".join(LINES)); sys.exit()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voice.sing import sing
from build_songs import Band, SR, T, filt
from scipy.signal import fftconvolve
folder, out = sys.argv[1:3]; base = 196.0; B = Band(5); one = sum(LEN) + .45; rounds = 1; total = 5.0 + one * len(LINES) + 5.0; L = int(total * SR); dry = np.zeros((L, 2)); wet = np.zeros(L); t = np.arange(L) / SR
for f, p, a in ((base / 2, -.3, 1), (base * .75, .3, .7), (base / 4, 0, .9)):      # the drone breathes
    y = sum(np.sin(2 * np.pi * f * k * t * (1 + .0007 * k)) / k ** 1.1 for k in range(1, 9)) * (.55 + .45 * np.sin(2 * np.pi * t / (2.9 + a) + p * 9)) * .040 * a; dry[:, 0] += y * (1 - max(0, p)); dry[:, 1] += y * (1 + min(0, p)); wet += y * .3
def put(at, y, g, w): i = int(at * SR); y = y[:L - i]; dry[i:i + len(y)] += (y * g)[:, None]; wet[i:i + len(y)] += y * g * w
for k, line in enumerate(LINES):
    at = 0.0; notes = []
    for n, l in zip(TUNE[k], LEN): notes.append([at, l * .985, base * 2 ** (n / 12)]); at += l
    x = 5.0 + k * one; put(x, sing(f"{folder}/chant_{k}.wav", line, notes, one, SR), .62, .55)
    if k % 2 == 1: put(x + at - .5, B.bell(1568), .05, .8); put(x + at - .2, B.bell(2093), .04, .8)
for q in (1.0, 2.2, 3.4, total - 4.4, total - 3.2): put(q, B.bell(1046), .07, .9)
r_ = B.r; ir = [r_.standard_normal(int(2.6 * SR)) * np.exp(-T(2.6) * 2.4) for _ in (0, 1)]; w = np.stack([fftconvolve(wet, filt(i, 250, 5000))[:L] for i in ir], 1); w *= .62 * np.sqrt((dry ** 2).mean() / max(1e-9, (w ** 2).mean()))
y = dry + w; y /= np.percentile(np.abs(y), 99.8); y = np.tanh(y * 1.05) * .82; y[:int(1.5 * SR)] *= np.linspace(0, 1, int(1.5 * SR))[:, None]; y[-int(3 * SR):] *= np.linspace(1, 0, int(3 * SR))[:, None]
p = os.path.join(tempfile.mkdtemp(), "a.wav"); h = wave.open(p, "wb"); h.setnchannels(2); h.setsampwidth(2); h.setframerate(SR); h.writeframes((y * 32767).astype("<i2").tobytes()); h.close(); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "2", out], check=True); print(round(total, 1), "s", os.path.getsize(out) // 1024, "KB")
