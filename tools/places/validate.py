#!/usr/bin/env python3
"""Checks every finished place and writes a manifest of what is real, estimated, invented or missing.
usage: validate.py ../../game/places ../../world-data/regions.json      exit code 1 when a place fails a check"""
import json, struct, sys, zlib
from pathlib import Path

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])


def check(p):
    b = p.read_bytes(); n = struct.unpack("<I", b[4:8])[0]; h = json.loads(b[8:8 + n]); R = h["R"]; bad, note = [], []

    def sec(k): o, c, u, t = h["sec"][k]; return np.frombuffer(zlib.decompress(b[8 + n + o:8 + n + o + c]), "<" + t)
    if b[:4] != b"IVP1": bad.append("wrong file type")
    H = sec("h"); land = sec("land"); ei = sec("ei").reshape(-1, len(sec("ei")) // max(h["facts"]["streets"], 1)); ep = sec("ep").reshape(-1, 3)
    if H.size != h["n"] ** 2 or land.size != h["n"] ** 2: bad.append("height map and land map differ in size")
    if not np.isfinite(H).all(): bad.append("holes in the terrain")
    if not np.isfinite(ep).all() or np.abs(ep[:, [0, 2]]).max() > R + 60: bad.append("a street leaves the map")
    a, z = ei[:, 0], ei[:, 1]; N = int(max(a.max(), z.max())) + 1; k, lab = connected_components(coo_matrix((np.ones(len(a)), (a, z)), (N, N)), directed=False)
    joined = np.bincount(lab[a]).max() / len(a)
    if joined < .5: note.append(f"only {joined:.0%} of streets are joined into one network in the map data")
    F = h["facts"]; fac = h.get("facilities", []); sp = h["spawn"]
    if max(abs(sp[0]), abs(sp[2])) > R: bad.append("the start point is outside")
    kinds = {}
    for f in fac:
        kinds[f["t"]] = kinds.get(f["t"], 0) + 1
        if max(abs(f["p"][0]), abs(f["p"][2])) > R + 5: bad.append(f"{f['t']} outside the map")
    need = [t for t in ("hospital", "school", "bank", "bus", "police") if t not in kinds]
    size = sum((SRC / (h["id"] + e)).stat().st_size for e in (".place", ".sea", ".occ", "_map.jpg") if (SRC / (h["id"] + e)).exists()); la, lo = h["lat"], h["lon"]; dy, dx = R / 110574, R / (111320 * np.cos(np.radians(la)))
    return {"region": h["id"], "name": h["name"], "state": h["state"], "bounds": [round(lo - dx, 5), round(la - dy, 5), round(lo + dx, 5), round(la + dy, 5)], "size_m": 2 * R,
            "datasets": {"map": f"Overture Maps {F['release']} (OpenStreetMap and open building data), ODbL", "height": "Mapzen terrain tiles"},
            "roads": F["streets"], "road_km": F["km"], "joined_network": round(float(joined), 3), "buildings": F["buildings"],
            "VERIFIED": {"street lines": F["streets"], "building outlines": F["buildings"], "mapped facilities": F["facilities_mapped"], "mapped heights": F["surveyed_heights"], "rail km": F["rail_km"]},
            "INFERRED": {"building heights": F["buildings"] - F["surveyed_heights"], "street widths": "from the class of street, narrowed where houses stand closer", "facilities": F["facilities_inferred"]},
            "PROCEDURAL": ["wall colours, windows, roofs, shop names", "people", "trees inside parks and gardens", "rooms"], "MISSING": need, "facilities": kinds, "bytes": size,
            "status": "FAILED" if bad else "PASSED", "problems": bad, "notes": note, "performance": "not measured on a real PC"}


if __name__ == "__main__":
    r = [check(p) for p in sorted(SRC.glob("*.place"))]; OUT.write_text(json.dumps(r, indent=1, ensure_ascii=False) + "\n")
    for q in r: print(q["status"], q["region"], q["roads"], "streets", q["buildings"], "buildings, missing:", ", ".join(q["MISSING"]) or "none", *q["problems"], *q["notes"])
    print(len(r), "places,", sum(q["roads"] for q in r), "streets,", sum(q["buildings"] for q in r), "buildings,", round(sum(q["road_km"] for q in r)), "km,", sum(q["VERIFIED"]["mapped facilities"] for q in r), "mapped facilities,", sum(q["VERIFIED"]["mapped heights"] for q in r), "mapped heights"); sys.exit(any(q["problems"] for q in r))
