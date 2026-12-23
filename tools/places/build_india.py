#!/usr/bin/env python3
"""Makes the big map: relief of India, state and district borders, every named town and village, stations and airports,
and a street picture of one whole district.   usage: build_india.py WORK_DIR ../../game/places/india
WORK_DIR gets area.json, div.json, infra.json and <district>_<type>.json from overture.py (see world-data/README.md)."""
import io, json, math, struct, sys, urllib.request, zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
import shapely
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from shapely.ops import unary_union

W, OUT = Path(sys.argv[1]), Path(sys.argv[2]); OUT.mkdir(parents=True, exist_ok=True); STEP = sys.argv[3:] or ["bin", "relief", "district"]
K = 6378.137                                     # spherical mercator, in kilometres
LO0, LA0 = 80.0, 22.0                            # map origin
def my(la): return -K * np.arcsinh(np.tan(np.radians(la)))
def km(lo, la): return K * np.radians(np.asarray(lo) - LO0), my(np.asarray(la)) - my(LA0)
def tile(z, x, y):
    for i in range(4):
        try: im = np.asarray(Image.open(io.BytesIO(urllib.request.urlopen(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png", timeout=30).read())).convert("RGB")).astype("f4"); return im[..., 0] * 256 + im[..., 1] + im[..., 2] / 256 - 32768
        except Exception as e: er = e
    raise er
def dem(z, x0, y0, x1, y1):
    A = np.zeros(((y1 - y0) * 256, (x1 - x0) * 256), "f4"); J = [(x, y) for x in range(x0, x1) for y in range(y0, y1)]
    with ThreadPoolExecutor(12) as ex:
        for (x, y), t in zip(J, ex.map(lambda a: tile(z, *a), J)): A[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = t
    return A
def shade(A, m, k):
    gy, gx = np.gradient(nd.gaussian_filter(A, 0.7), m); n = np.sqrt((gx * k) ** 2 + (gy * k) ** 2 + 1); return np.clip((gx * k * .55 + gy * k * .55 + .63) / n / .63, .45, 1.45)
def ramp(A, stops):
    h = [s[0] for s in stops]; return np.stack([np.interp(A, h, [s[1][i] for s in stops]) for i in range(3)], -1)
def en(r):
    n = r.get("names") or {}; c = dict(n.get("common") or []) if not isinstance(n.get("common"), dict) else n["common"]; return (c.get("en") or n.get("primary") or "").strip()
def rings(g): return [np.asarray(q.exterior.coords) for q in (g.geoms if hasattr(g, "geoms") else [g]) if q.geom_type == "Polygon"]

if "bin" in STEP:
    A = json.loads((W / "area.json").read_text()); st = {}; ds = []
    for r in A:
        g = shapely.make_valid(shapely.from_geojson(r["geometry"])); n = en(r)
        if r["subtype"] == "region": n = n if n.isascii() and n != "South Tibet" else "Arunachal Pradesh"; st.setdefault(r["region"] if r.get("region") else n, []).append((n, g))
        elif r["subtype"] == "county": ds.append((n, r["region"], g))
    names = {k: next((n for n, _ in v if n != "Arunachal Pradesh"), v[0][0]) for k, v in st.items()}; keys = sorted(st, key=lambda k: names[k]); byname = {}
    for k in keys: byname.setdefault(names[k], []).extend(g for _, g in st[k])
    S = sorted(byname); SP = {n: unary_union(byname[n]) for n in S}; print(len(S), S)
    sim = shapely.coverage_simplify(np.array([shapely.set_precision(SP[n], 1e-5) for n in S]), 0.012)
    lines = shapely.line_merge(unary_union([g.boundary for g in sim])); lines = [q for q in lines.geoms if q.length > .12]
    dsim = unary_union([shapely.simplify(g, 0.006).boundary for _, _, g in ds]); dl = shapely.line_merge(dsim); dl = [q for q in dl.geoms if q.length > .04]
    dom = [n for n, _, _ in ds]; dc = [g.representative_point() for _, _, g in ds]
    D = json.loads((W / "div.json").read_text()); rank = {"city": 0, "town": 1, "village": 2, "hamlet": 3}; P = []; rid = {}
    for k in keys: rid[k] = S.index(names[k])
    for r in D:
        if r["subtype"] != "locality": continue
        n = en(r).replace("\n", " ")
        if not n or len(n) > 40 or not all(ord(c) < 0x250 for c in n): continue
        x, y = json.loads(r["geometry"])["coordinates"]; P.append((rank.get(r["class"], 2), -(r["population"] or 0), n, x, y, rid.get(r["region"], 255)))
    P.sort(); print(len(P), "towns and villages;", sum(p[0] < 2 for p in P), "cities and towns", P[:3])
    F = json.loads((W / "infra.json").read_text()); H = []; India = unary_union(list(SP.values())).buffer(.01); shapely.prepare(India)
    kind = {"railway_station": 1, "railway_halt": 1, "subway_station": 2, "bus_station": 3, "international_airport": 0, "airport": 0, "regional_airport": 0, "military_airport": 0}
    run = [np.asarray(shapely.from_geojson(r["geometry"]).coords) for r in F if r["class"] == "runway" and '"LineString"' in r["geometry"]]
    for r in F:
        k = kind.get(r["class"]); n = en(r)
        if k is None or not n or not all(ord(c) < 0x250 for c in n): continue
        g = shapely.from_geojson(r["geometry"]).centroid
        if not India.contains(g): continue
        if k == 0:
            near = [q for q in run if abs(q[0][0] - g.x) < .05 and abs(q[0][1] - g.y) < .05]
            if not near: continue
            q = max(near, key=lambda q: np.hypot(*(q[-1] - q[0]))); g = shapely.Point((q[0] + q[-1]) / 2)
        if not any(h[0] == k and abs(h[2] - g.x) + abs(h[3] - g.y) < (.03 if k == 0 else .004) for h in H[-400:]): H.append((k, n[:44], g.x, g.y))
    print(len(H), "hubs", {i: sum(h[0] == i for h in H) for i in range(4)})
    def pack(L): o = [0]; [o.append(o[-1] + len(q.coords)) for q in L]; c = np.concatenate([np.asarray(q.coords) for q in L]); x, y = km(c[:, 0], c[:, 1]); return np.array(o, "i4"), np.stack([x, y], -1).astype("f4")
    sec = {}; sec["so"], sec["sv"] = pack(lines); sec["do"], sec["dv"] = pack(dl)
    x, y = km([p[3] for p in P], [p[4] for p in P]); sec["pv"] = np.stack([x, y], -1).astype("f4"); sec["pk"] = np.array([p[0] for p in P], "u1"); sec["ps"] = np.array([p[5] for p in P], "u1"); sec["pn"] = np.frombuffer(("\n".join(p[2] for p in P)).encode(), "u1")
    x, y = km([h[2] for h in H], [h[3] for h in H]); sec["hv"] = np.stack([x, y], -1).astype("f4"); sec["hk"] = np.array([h[0] for h in H], "u1"); sec["hn"] = np.frombuffer("\n".join(h[1] for h in H).encode(), "u1")
    x, y = km([p.x for p in dc], [p.y for p in dc]); sec["cv"] = np.stack([x, y], -1).astype("f4"); sec["cn"] = np.frombuffer("\n".join(dom).encode(), "u1")
    # points by 40 km cell, important ones first, so the map only looks at what is on screen
    def cells(xy, rk): c = np.clip(((xy[:, 0] + 1720) // 40).astype(int), 0, 85) + 86 * np.clip(((xy[:, 1] + 1920) // 40).astype(int), 0, 95); o = np.lexsort((np.arange(len(c)), rk, c)); return o.astype("i4"), np.searchsorted(c[o], np.arange(86 * 96 + 1)).astype("i4")
    sec["po"], sec["pc"] = cells(sec["pv"], sec["pk"]); sec["ho"], sec["hc"] = cells(sec["hv"], sec["hk"])
    def pairs(L): return np.concatenate([np.stack([q[:-1], q[1:]], 1).reshape(-1, 2) for q in L]).astype("f4")
    sec["sv"] = pairs([sec["sv"][a:b] for a, b in zip(sec["so"], sec["so"][1:])]); sec["dv"] = pairs([sec["dv"][a:b] for a, b in zip(sec["do"], sec["do"][1:])]); del sec["so"], sec["do"]
    # which state and district a point lies in, on a 4 km grid
    n = 800; q = np.linspace(-1700, 1700, n + 1)[:-1] + 1700 / n; gx, gy = np.meshgrid(q, np.linspace(-1900, 1900, n + 1)[:-1] + 1900 / n); lo = LO0 + np.degrees(gx / K); la = np.degrees(np.arctan(np.sinh(-(gy + my(LA0)) / K))); gr = np.full((n, n), 65535, "u2"); T = shapely.STRtree([g for _, _, g in ds]); a, b = T.query(shapely.points(lo.ravel(), la.ravel()), predicate="within"); gr.ravel()[a] = b; sec["grid"] = gr; sec["dstate"] = np.array([rid.get(r, 255) for _, r, _ in ds], "u1")
    head = {"states": S, "origin": [LO0, LA0], "k": K, "grid": [n, 1700, 1900], "release": json.loads((W / "index.json").read_text())["release"], "sec": {}}; blob = b""
    for k, v in sec.items(): raw = np.ascontiguousarray(v).tobytes(); z = zlib.compress(raw, 9); head["sec"][k] = [len(blob), len(z), len(raw)]; blob += z
    h = json.dumps(head, separators=(",", ":")).encode(); (OUT / "india.map").write_bytes(b"IVM1" + struct.pack("<I", len(h)) + h + blob); print("india.map", len(blob) // 1024, "KB")
    (Path(__file__).parent / "states.json").write_text(json.dumps({n: json.loads(shapely.to_geojson(shapely.set_precision(g, 1e-3))) for n, g in zip(S, sim)}, separators=(",", ":")))

if "relief" in STEP:
    z = 7; x0, y0, x1, y1 = 87, 49, 99, 64; A = dem(z, x0, y0, x1, y1); m = 40075016.7 / 2 ** z / 256
    land = ramp(A, [(-5, (178, 190, 122)), (150, (168, 186, 112)), (450, (190, 190, 124)), (900, (196, 176, 120)), (1800, (168, 142, 104)), (3500, (150, 132, 116)), (5000, (214, 210, 206)), (7000, (250, 250, 252))]) * shade(A, m, 5.0)[..., None]
    sea = ramp(A, [(-5000, (18, 62, 98)), (-2500, (28, 86, 124)), (-200, (58, 128, 156)), (-30, (92, 164, 178)), (0, (128, 190, 194))]); im = np.where((A < 0.5)[..., None], sea, land)
    Image.fromarray(np.clip(im, 0, 255).astype("u1")).save(OUT / "relief.jpg", quality=86)
    u = lambda x, y: (K * (2 * math.pi * x / 2 ** z - math.pi - math.radians(LO0)), -K * (math.pi - 2 * math.pi * y / 2 ** z) - float(my(LA0))); (OUT / "relief.json").write_text(json.dumps({"min": u(x0, y0), "max": u(x1, y1)})); print("relief", im.shape, (OUT / "relief.jpg").stat().st_size // 1024, "KB")

if "district" in STEP:
    key, dist = "kanyakumari", "Kanniyakumari"; g = next(shapely.make_valid(shapely.from_geojson(r["geometry"])) for r in json.loads((W / "area.json").read_text()) if r["subtype"] == "county" and en(r).lower().startswith("kan") and "yak" in en(r).lower())
    b = g.bounds; x0, y0 = km(b[0] - .012, b[3] + .012); x1, y1 = km(b[2] + .012, b[1] - .03); s = max(x1 - x0, y1 - y0); N = 3; PX = 2048 * N; q = PX / s
    z = 12; n = 2 ** z; tx = lambda x: (x / K + math.radians(LO0) + math.pi) / (2 * math.pi) * n; ty = lambda y: (math.pi + (y + float(my(LA0))) / K) / (2 * math.pi) * n
    a = (int(tx(x0)), int(ty(y0)), int(tx(x0 + s)) + 1, int(ty(y0 + s)) + 1); A = dem(z, *a); c = np.linspace(0, s, PX); A = nd.map_coordinates(A, np.meshgrid((np.array([ty(y0 + v) for v in c]) - a[1]) * 256 - .5, (np.array([tx(x0 + v) for v in c]) - a[0]) * 256 - .5, indexing="ij"), order=1, mode="nearest"); sh = shade(nd.gaussian_filter(A, 2), s / PX * 1000, 1.6)
    R = {t: json.loads((W / f"kk_{t}.json").read_text()) for t in ("land", "land_use", "water", "segment")}; f = lambda C: [((x - x0) * q, (y - y0) * q) for x, y in zip(*km(np.asarray(C)[:, 0], np.asarray(C)[:, 1]))]
    im = Image.new("RGB", (PX, PX), (74, 146, 170)); d = ImageDraw.Draw(im)
    def poly(g, col):
        for p in (g.geoms if hasattr(g, "geoms") else [g]):
            if p.geom_type == "Polygon" and not p.is_empty: d.polygon(f(p.exterior.coords), fill=col)
    G = {t: [(r, shapely.from_geojson(r["geometry"])) for r in v] for t, v in R.items()}
    for r, p in G["land"]:
        if r["subtype"] == "land": poly(p, (190, 196, 140))
    COL = {"agriculture": (184, 204, 122), "horticulture": (142, 178, 98), "forest": (104, 148, 88), "residential": (212, 194, 160), "developed": (206, 184, 168), "education": (222, 200, 140), "medical": (226, 178, 168), "protected": (128, 164, 100), "park": (142, 186, 100), "recreation": (152, 192, 110), "sand": (232, 214, 164), "wetland": (140, 178, 150), "shrub": (158, 178, 106), "grass": (166, 190, 112), "rock": (168, 158, 144), "resource_extraction": (190, 170, 150)}
    for r, p in sorted(G["land"] + G["land_use"], key=lambda q: -q[1].area):
        if r["subtype"] in COL: poly(p, COL[r["subtype"]])
    for r, p in G["water"]:
        if r["subtype"] == "ocean": continue
        if p.geom_type.endswith("Polygon"): poly(p, (74, 146, 170))
        elif p.geom_type.endswith("LineString"):
            for l in getattr(p, "geoms", [p]): d.line(f(l.coords), fill=(84, 154, 176), width=3 if r["class"] in ("river", "canal") else 1)
    im = Image.fromarray(np.clip(np.asarray(im).astype("f4") * sh[..., None], 0, 255).astype("u1")); d = ImageDraw.Draw(im); O = {"track": 0, "path": 0, "footway": 0, "service": 1, "residential": 1, "unknown": 1, "living_street": 1, "unclassified": 2, "tertiary": 3, "secondary": 4, "primary": 5, "trunk": 6, "motorway": 6}
    sg = sorted(((O[r["class"]], p) for r, p in G["segment"] if r["subtype"] == "road" and r["class"] in O), key=lambda q: q[0]); L = [(1, (232, 222, 200)), (1, (246, 238, 220)), (2, (250, 244, 228)), (3, (255, 246, 214)), (5, (255, 226, 140)), (6, (255, 206, 96)), (8, (250, 170, 70))]
    for k, p in sg:
        if k >= 3: d.line(f(p.coords), fill=(120, 92, 66), width=L[k][0] + 3, joint="curve")
    for k, p in sg: d.line(f(p.coords), fill=L[k][1], width=L[k][0], joint="curve")
    for r, p in G["segment"]:
        if r["subtype"] == "rail": d.line(f(p.coords), fill=(60, 50, 60), width=4); d.line(f(p.coords), fill=(236, 236, 236), width=1)
    ed = Image.new("L", (PX, PX), 150); e = ImageDraw.Draw(ed); [e.polygon(f(r), fill=255) for r in rings(g)]; im = Image.fromarray((np.asarray(im) * (np.asarray(ed)[..., None] / 255.)).astype("u1")); d = ImageDraw.Draw(im); [d.line(f(r), fill=(228, 67, 45), width=5, joint="curve") for r in rings(g)]
    for i in range(N):
        for j in range(N): im.crop((i * 2048, j * 2048, i * 2048 + 2048, j * 2048 + 2048)).save(OUT / f"{key}_{i}_{j}.jpg", quality=84)
    (OUT / "districts.json").write_text(json.dumps({key: {"name": "Kanyakumari district", "min": [float(x0), float(y0)], "size": float(s), "n": N, "roads": len(sg), "km": round(sum(p.length for _, p in sg) * 110)}})); im.resize((1024, 1024)).save(W / "kk_preview.png"); print("district", s, "km wide,", len(sg), "road pieces", sum(f.stat().st_size for f in OUT.glob(key + "_*.jpg")) // 1024, "KB")
