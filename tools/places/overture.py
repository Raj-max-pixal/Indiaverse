"""Reads Overture Maps (OpenStreetMap and open building data) straight from its public bucket, for any box in India.
A small index of which file parts touch India is kept, so a request downloads only the parts it needs."""
import json, math, os, sys, time, urllib.request, xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

BUCKET = "https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com"
THEME = {"segment": "transportation", "building": "buildings", "building_part": "buildings", "water": "base", "land_use": "base", "land": "base", "infrastructure": "base", "place": "places", "division": "divisions", "division_area": "divisions"}
INDIA = (68.0, 6.5, 97.5, 37.2)
XY = ("xmin", "ymin", "xmax", "ymax")


def _fs():
    import pyarrow.fs as fs
    return fs.S3FileSystem(anonymous=True, region="us-west-2", proxy_options=os.environ.get("HTTPS_PROXY"), connect_timeout=20, request_timeout=60)


def hit(a, b): return a[0] <= b[2] and a[2] >= b[0] and a[1] <= b[3] and a[3] >= b[1]


def releases():
    t = ET.fromstring(urllib.request.urlopen(f"{BUCKET}/?list-type=2&prefix=release/&delimiter=/", timeout=30).read())
    return sorted(e.text.split("/")[1] for e in t.iter() if e.tag.endswith("Prefix") and e.text and e.text.count("/") == 2)


def build_index(out, say=print):
    import pyarrow.fs as fs, pyarrow.parquet as pq
    F = _fs(); rel = releases()[-1]; res = {"release": rel, "types": {}}

    def foot(p):
        for t in range(4):
            try: md = pq.ParquetFile(F.open_input_file(p)).metadata; break
            except Exception as e: err = e; time.sleep(1 + t)
        else: raise err
        ix = {md.schema.column(i).path: i for i in range(md.num_columns)}; r = []
        for g in range(md.num_row_groups):
            s = [md.row_group(g).column(ix["bbox." + c]).statistics for c in XY]
            b = [round(s[0].min, 4), round(s[1].min, 4), round(s[2].max, 4), round(s[3].max, 4)]
            if hit(b, INDIA): r.append([g] + b)
        return p.split("/")[-1], r
    for ty, th in THEME.items():
        fl = [f.path for f in F.get_file_info(fs.FileSelector(f"overturemaps-us-west-2/release/{rel}/theme={th}/type={ty}")) if f.is_file]
        with ThreadPoolExecutor(24) as ex: res["types"][ty] = {k: v for k, v in ex.map(foot, fl) if v}
        say(f"index {ty}: {len(fl)} files")
    Path(out).write_text(json.dumps(res, separators=(",", ":"))); return res


def index(path, say=print):
    """The saved index, or a new one when that map release has been taken down (they are kept for about two months)."""
    p = Path(path)
    if p.exists():
        ix = json.loads(p.read_text())
        if ix["release"] in releases() and set(THEME) <= set(ix["types"]): return ix
    say("Reading the map index of India (once)"); return build_index(p, say)


def fetch(ix, ty, box, keep=None, columns=None):
    """Every feature of one type that touches box = (west, south, east, north), as plain dictionaries with GeoJSON geometry."""
    import pyarrow.compute as pc, pyarrow.parquet as pq, shapely
    F = _fs(); base = f"overturemaps-us-west-2/release/{ix['release']}/theme={THEME[ty]}/type={ty}/"
    jobs = [(f, g[0]) for f, gs in ix["types"][ty].items() for g in gs if hit(g[1:], box)]

    def one(j):
        for t in range(4):
            try:
                f = pq.ParquetFile(F.open_input_file(base + j[0]), pre_buffer=True)
                bb = f.read_row_group(j[1], columns=["bbox"])["bbox"].combine_chunks()
                m = pc.and_(pc.and_(pc.less_equal(bb.field("xmin"), box[2]), pc.greater_equal(bb.field("xmax"), box[0])), pc.and_(pc.less_equal(bb.field("ymin"), box[3]), pc.greater_equal(bb.field("ymax"), box[1])))
                if not pc.any(m).as_py(): return []
                cols = columns or [c for c in f.schema_arrow.names if c not in ("sources", "version", "bbox", "filename")]
                T = f.read_row_group(j[1], columns=cols).filter(m)
                if keep: T = T.filter(keep(T))
                return T.to_pylist()
            except Exception as e: err = e; time.sleep(1 + t)
        raise err
    out = []
    with ThreadPoolExecutor(12) as ex:
        for r in ex.map(one, jobs): out += r
    for r in out:
        if "geometry" in r: r["geometry"] = shapely.to_geojson(shapely.from_wkb(r["geometry"]))
    return out
