"""Speaks every Tamil line with AI4Bharat's Indic-TTS voices (MIT licence) and stores it as a small ogg.
Run inside an environment with TTS 0.24 and the unpacked "ta" checkpoint; see tools/voice/README.md. Lines that exist already are left alone."""
import sys, os, re, json, hashlib, subprocess
root = os.path.dirname(os.path.abspath(__file__)); out = os.path.join(root, '../../game/assets/voice/ta'); os.makedirs(out, exist_ok=True)
def name(key, g): return hashlib.md5(key.encode()).hexdigest()[:12] + '_' + g
jobs = []; index = {}
for l in open(root + '/ta.tsv', encoding='utf8'):
    p = l.rstrip('\n').split('\t')
    if len(p) == 3:
        for g in ('f', 'm') if p[0] == 'b' else (p[0],): jobs.append((name(p[1], g), g, p[2])); index.setdefault(p[1], p[2])
s = open(root + '/../../game/systems/ai/local.gd', encoding='utf8').read(); s = s[s.index('"ta": {'):s.index('"ml": {')]
for t in re.findall(r'"([^"|]*[\u0b80-\u0bff][^"|]*)\|', s):
    for g in 'fm': jobs.append((name(t, g), g, t))
json.dump(index, open(root + '/../../game/data/tamil.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0)
jobs = [j for j in dict((j[0], j) for j in jobs).values() if not os.path.exists(f'{out}/{j[0]}.ogg')]
part, parts = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1); jobs = jobs[part::parts]; print(len(jobs), 'to speak', flush=True)
if jobs:
    exec(open(root + '/engine.py').read()); say = engine(sys.argv[1])
    for i, (n, g, t) in enumerate(jobs):
        w = f'{out}/{n}.wav'; say(t, 'female' if g == 'f' else 'male', w)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', w, '-af', 'silenceremove=1:0:-48dB,loudnorm=I=-18:TP=-2,aresample=22050', '-ac', '1', '-c:a', 'libvorbis', '-q:a', '1', f'{out}/{n}.ogg']); os.remove(w); print(i, n, flush=True)
