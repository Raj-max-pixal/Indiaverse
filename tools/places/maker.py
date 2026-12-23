#!/usr/bin/env python3
"""World maker: builds any spot in India for the game from open map data.
  maker.py LAT LON OUT_DIR [--name NAME] [--area AREA] [--r 1200] [--airport] [--id ID] [--keep RAW_DIR]
  maker.py --fetch RAW_DIR KEY...      downloads raw data for entries of places.json
Only the chosen coordinates leave the PC, as requests for map files. Progress is written to OUT_DIR/<id>.progress"""
import argparse, json, math, os, shutil, sys, tempfile, threading, time, urllib.request, io
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import numpy as np
import shapely
from PIL import Image
from scipy import ndimage as nd
import overture

TYPES = ("segment", "building", "water", "land_use", "land", "infrastructure", "place")
Z = 14
WET = {"Kerala", "Goa", "Assam", "West Bengal", "Tripura", "Meghalaya", "Andaman and Nicobar Islands", "Lakshadweep"}
SOUTH = {"Tamil Nadu", "Kerala", "Karnataka", "Andhra Pradesh", "Telangana", "Puducherry", "Goa", "Lakshadweep", "Andaman and Nicobar Islands"}
DRY = {"Rajasthan", "Gujarat", "Ladakh", "Haryana"}


def bounds(la, lo, r): d = r / 110574; e = r / 111320 / math.cos(math.radians(la)); return lo - e, la - d, lo + e, la + d


def ll(la, lo): n = 2 ** Z * 256; return (lo + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(la))) / math.pi) / 2 * n


def height(la, lo, r, out):
    """641 x 641 heights over a square of half size 3.2 r, from public terrain tiles."""
    H = r * 3.2; dla = H / 110574; dlo = H / 111320 / math.cos(math.radians(la)); x0, y0 = ll(la + dla, lo - dlo); x1, y1 = ll(la - dla, lo + dlo)
    X, Y = range(int(x0 // 256), int(x1 // 256) + 1), range(int(y0 // 256), int(y1 // 256) + 1); A = np.zeros((len(Y) * 256, len(X) * 256))

    def tile(a):
        for i in range(4):
            try: im = np.asarray(Image.open(io.BytesIO(urllib.request.urlopen(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{Z}/{a[0]}/{a[1]}.png", timeout=30).read())).convert("RGB")).astype(float); return a, im[..., 0] * 256 + im[..., 1] + im[..., 2] / 256 - 32768
            except Exception as e: er = e; time.sleep(1 + i)
        raise er
    with ThreadPoolExecutor(12) as ex:
        for (x, y), im in ex.map(tile, [(x, y) for x in X for y in Y]): A[(y - Y[0]) * 256:(y - Y[0] + 1) * 256, (x - X[0]) * 256:(x - X[0] + 1) * 256] = im
    g = np.linspace(-H, H, 641); px = [ll(la, lo + q / 111320 / math.cos(math.radians(la)))[0] - X[0] * 256 - .5 for q in g]; py = [ll(la - q / 110574, lo)[1] - Y[0] * 256 - .5 for q in g]
    np.save(out, nd.map_coordinates(A, np.meshgrid(py, px, indexing="ij"), order=1, mode="nearest").astype("f4"))


def download(key, la, lo, r, raw, ix, say=lambda f, t: None):
    raw.mkdir(parents=True, exist_ok=True); b = bounds(la, lo, r); n = [0]

    def one(t):
        for i in range(4):            # a dropped connection is tried again
            try:
                if t == "dem": height(la, lo, r, raw / f"{key}_dem.npy")
                else: (raw / f"{key}_{t}.json").write_text(json.dumps(overture.fetch(ix, t, b), default=str))
                break
            except Exception:
                if i == 3: raise
                time.sleep(1 + 2 * i)
        n[0] += 1; say(n[0] / 8, "Downloading streets, houses and land")
    with ThreadPoolExecutor(4) as ex: list(ex.map(one, TYPES + ("dem",)))


def state_of(la, lo):
    S = json.loads((HERE / "states.json").read_text()); p = shapely.Point(lo, la); G = {n: shapely.from_geojson(json.dumps(g)) for n, g in S.items()}
    return min(G, key=lambda n: G[n].distance(p))


def auto(c, raw, key):
    """Fills in what a hand-written entry would say, from the data itself. These are estimates."""
    la, lo = c["at"]; r = c["r"]; D = np.load(raw / f"{key}_dem.npy"); m = D[240:401, 240:401]; q = json.loads((raw / f"{key}_building.json").read_text()); s = r / 1500 / 110574 * 1500 * .7; near = 0
    for b in q: g = shapely.from_geojson(b["geometry"]).centroid; near += abs(g.y - la) < s and abs(g.x - lo) < s / math.cos(math.radians(la))
    dens = near / (1.4 * r / 1000) ** 2; st = c.get("state") or state_of(la, lo); hill = np.ptp(m) > 170 and m.mean() > 500
    kind = "hill" if hill and dens < 2500 else ("city" if dens > 1900 else ("town" if dens > 650 else "village"))
    coast = m.min() < 12; palm = (.85 if coast else .45) if st in SOUTH else (.3 if coast else .04)
    o = {"name": c.get("name", key), "area": st, "state": st, "at": c["at"], "r": r, "fetch": [la, lo, r * 1.1 + 100], "kind": kind, "floors": {"city": [1, 4], "town": [1, 3], "village": [1, 2], "hill": [1, 2]}[kind], "tile": (.5 if st in WET else .2) * (1.2 if kind == "village" else .8), "palm": 0 if hill else palm, "trees": .03 if st in DRY else (.14 if st in WET else .08) * (.5 if kind == "city" else 1), "ground": 0 if st in DRY or kind == "city" else 1, "flat": 0 if np.ptp(m) > 45 else 1, "spawn": c["at"], "look": None, "inland": bool(m.min() > 9), "release": c.get("release", "2026-12-16.0")}
    return {**o, **{k: v for k, v in c.items() if k != "auto"}}


def swap(q, p):
    for i in range(40):              # Windows refuses while the game is reading the file
        try: os.replace(q, p); return
        except PermissionError: time.sleep(.05)


def main():
    a = argparse.ArgumentParser(); a.add_argument("lat", type=float); a.add_argument("lon", type=float); a.add_argument("out"); a.add_argument("--name", default="My place"); a.add_argument("--area", default=""); a.add_argument("--r", type=int, default=1200); a.add_argument("--id"); a.add_argument("--airport", action="store_true"); a = a.parse_args()
    if not (6 < a.lat < 37.5 and 68 < a.lon < 97.5): sys.exit("That point is outside India")
    key = a.id or f"x{round(a.lat * 1e4)}_{round(a.lon * 1e4)}"; out = Path(a.out); out.mkdir(parents=True, exist_ok=True); t0 = time.time(); a.r = min(max(a.r, 600), 2700) // 100 * 100

    lock = threading.Lock()          # the download threads all report here

    def say(f, t, **k):
      with lock:
        p = out / f"{key}.progress"; q = out / f"{key}.progress.tmp"; q.write_text(json.dumps({"f": round(f, 3), "text": t, "t": round(time.time() - t0, 1), **k})); swap(q, p); print(round(time.time() - t0, 1), t, flush=True)
    raw = Path(tempfile.mkdtemp(prefix="indiaverse_"))
    try:
        say(.02, "Reading the map index"); cache = out / "map_index.json"
        if not cache.exists() and (HERE / "map_index.json").exists(): shutil.copy(HERE / "map_index.json", cache)
        ix = overture.index(cache, lambda t: say(.04, "Reading the map index of India (only this once)")); say(.08, "Downloading streets, houses and land")
        download(key, a.lat, a.lon, a.r * 1.1 + 100, raw, ix, lambda f, t: say(.08 + .32 * f, t))
        if not any(r["subtype"] == "road" for r in json.loads((raw / f"{key}_segment.json").read_text())): raise RuntimeError("There are no mapped roads here. Pick a spot nearer to a village or a road.")
        say(.42, "Laying out streets and houses"); import bake, contact, shore
        c = auto({"name": a.name, "at": [a.lat, a.lon], "r": a.r, "airport": a.airport, "roomy": True, "release": ix["release"], **({"area": a.area} if a.area else {})}, raw, key); b = bake.Bake(key, raw, c); b.say = lambda f, t: say(.42 + .5 * f, t); line = b.run(raw)
        say(.94, "Measuring the water"); shore.bake(str(raw / f"{key}.place")); contact.bake(str(raw / f"{key}.place")); Image.open(raw / f"{key}_map.png").convert("RGB").resize((512, 512)).save(raw / f"{key}_map.jpg", quality=84)
        for e in (".sea", ".occ", "_map.jpg", ".place"):
            if (raw / f"{key}{e}").exists(): shutil.copy(raw / f"{key}{e}", out / f"{key}{e}")
        say(1, "Ready", done=True, id=key, info=line)
    except Exception as e:
        t = str(e) if isinstance(e, RuntimeError) else ("No internet, or the map server did not answer." if any(w in type(e).__name__ + str(e) for w in ("URL", "Timeout", "timed out", "Connection", "NETWORK", "resolve", "OSError")) else f"This spot could not be built ({type(e).__name__}).")
        import traceback; traceback.print_exc(); say(1, t, error=True); sys.exit(1)
    finally: shutil.rmtree(raw, ignore_errors=True)


if __name__ == "__main__":
    if sys.argv[1:2] == ["--fetch"]:
        C = json.loads((HERE / "places.json").read_text()); raw = Path(sys.argv[2]); ix = overture.index(raw / "map_index.json")
        for k in sys.argv[3:]: c = C[k]; f = c.get("fetch") or [*c["at"], c["r"] * 1.1 + 100]; t = time.time(); download(k, *f, raw, ix); print(k, round(time.time() - t, 1), flush=True)
    else: main()
