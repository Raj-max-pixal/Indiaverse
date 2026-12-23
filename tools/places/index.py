"""Rewrites game/places/index.json from the finished place files, so the game knows what every place has.
usage: python index.py <game/places> <places_more>     places of the second folder are marked "more": they ship beside the game"""
import json, struct, sys
from pathlib import Path
A, B = Path(sys.argv[1]), Path(sys.argv[2]); old = json.loads((A / "index.json").read_text()); new = {}
def head(p): b = p.open("rb"); b.read(4); return json.loads(b.read(struct.unpack("<I", b.read(4))[0]))
ids = {**{p.stem: (p, False) for p in sorted(A.glob("*.place"))}, **{p.stem: (p, True) for p in sorted(B.glob("*.place"))}}
for k in [i for i in old if i in ids] + [i for i in ids if i not in old]:
    p, more = ids[k]; h = head(p); e = dict(old.get(k, {})); e.update({q: h[q] for q in ("name", "area", "state", "lat", "lon", "R", "kind")}); e["has"] = sorted({f["t"] for f in h["facilities"]}); e["facts"] = h["facts"]
    if h.get("runways"): e["runways"] = [[r["a"], r["b"]] for r in h["runways"]]
    if more: e["more"] = True
    new[k] = e
(A / "index.json").write_text(json.dumps(new, ensure_ascii=False)); print(len(new), "places,", sum(1 for e in new.values() if e.get("more")), "beside the game")
