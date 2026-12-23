"""Reads Overture Maps (OpenStreetMap and open building data) straight from its public bucket, for any box in India.
A small index of which file parts touch India is kept, so a request downloads only the parts it needs."""
import io, json, math, os, sys, time, urllib.parse, urllib.request, xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

BUCKET = "https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com"
THEME = {"segment": "transportation", "building": "buildings", "building_part": "buildings", "water": "base", "land_use": "base", "land": "base", "infrastructure": "base", "place": "places", "division": "divisions", "division_area": "divisions"}
INDIA = (68.0, 6.5, 97.5, 37.2)
XY = ("xmin", "ymin", "xmax", "ymax")


def _get(url, head=None, tries=4):
    for t in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=head or {}), timeout=30) as r: b = r.read(); return b, r.headers
        except Exception as e: err = e; time.sleep(1 + t)
    raise err


class Remote(io.RawIOBase):
    """A file on the web, read in pieces over plain HTTPS. Close reads are joined, so a table costs few requests."""
    NEAR = 1 << 20
    def __init__(self, path):
        self.url = f"{BUCKET}/" + urllib.parse.quote(path.split("/", 1)[1], safe="/=")
        self.tail, h = _get(self.url, {"Range": f"bytes=-{self.NEAR}"}); self.n = int(h["Content-Range"].split("/")[1]); self.p = 0; self.buf = [(self.n - len(self.tail), self.tail)]
    def readable(self): return True
    def seekable(self): return True
    def tell(self): return self.p
    def size(self): return self.n
    def seek(self, o, w=0): self.p = o if w == 0 else (self.p + o if w == 1 else self.n + o); return self.p
    def _find(self, a, b): return next((d[a - s:b - s] for s, d in self.buf if s <= a and b <= s + len(d)), None)
    def load(self, spans):
        """Fetches these [start, end) pieces side by side."""
        J = []
        for a, b in sorted(spans):
            if J and a - J[-1][1] < 262144: J[-1][1] = max(b, J[-1][1])
            else: J.append([a, b])
        P = [(a, min(a + (4 << 20), b)) for s, b in J for a in range(s, b, 4 << 20)]
        with ThreadPoolExecutor(4) as ex: D = list(ex.map(lambda q: _get(self.url, {"Range": f"bytes={q[0]}-{q[1] - 1}"})[0], P))
        for s, b in J: self.buf.append((s, b"".join(d for q, d in zip(P, D) if s <= q[0] < b)))
    def read(self, n=-1):
        a = self.p; b = self.n if n is None or n < 0 else min(self.n, a + n)
        if b <= a: return b""
        d = self._find(a, b)
        if d is None: self.load([(a, b)]); d = self._find(a, b)
        self.p = b; return d
    def readall(self): return self.read()
    def readinto(self, m): d = self.read(len(m)); m[:len(d)] = d; return len(d)


def _table(R, f, g, cols):
    """Reads some columns of one row group, fetching their bytes first in one go."""
    m = f.metadata.row_group(g); sp = []
    for i in range(m.num_columns):
        c = m.column(i)
        if c.path_in_schema.split(".")[0] in cols: a = c.dictionary_page_offset or c.data_page_offset; a = min(a, c.data_page_offset); sp.append((a, a + c.total_compressed_size))
    sp = [q for q in sp if R._find(*q) is None]
    if sp: R.load(sp)
    return f.read_row_group(g, columns=cols, use_threads=False)


def _list(prefix):
    """Every file under a folder of the bucket."""
    out, tok = [], ""
    while True:
        t = ET.fromstring(_get(f"{BUCKET}/?list-type=2&prefix={urllib.parse.quote(prefix, safe='')}" + (f"&continuation-token={urllib.parse.quote(tok, safe='')}" if tok else ""))[0])
        out += [e.text for e in t.iter() if e.tag.endswith("}Key")]; tok = next((e.text for e in t.iter() if e.tag.endswith("}NextContinuationToken")), "")
        if not tok: return ["overturemaps-us-west-2/" + k for k in out if k.endswith(".parquet")]


def hit(a, b): return a[0] <= b[2] and a[2] >= b[0] and a[1] <= b[3] and a[3] >= b[1]


def releases():
    t = ET.fromstring(urllib.request.urlopen(f"{BUCKET}/?list-type=2&prefix=release/&delimiter=/", timeout=30).read())
    return sorted(e.text.split("/")[1] for e in t.iter() if e.tag.endswith("Prefix") and e.text and e.text.count("/") == 2)


def build_index(out, say=print):
    import pyarrow.parquet as pq
    rel = releases()[-1]; res = {"release": rel, "types": {}}

    def foot(p):
        for t in range(4):
            try: md = pq.ParquetFile(Remote(p)).metadata; break
            except Exception as e: err = e; time.sleep(1 + t)
        else: raise err
        ix = {md.schema.column(i).path: i for i in range(md.num_columns)}; r = []
        for g in range(md.num_row_groups):
            s = [md.row_group(g).column(ix["bbox." + c]).statistics for c in XY]
            b = [round(s[0].min, 4), round(s[1].min, 4), round(s[2].max, 4), round(s[3].max, 4)]
            if hit(b, INDIA): r.append([g] + b)
        return p.split("/")[-1], r
    for ty, th in THEME.items():
        fl = _list(f"release/{rel}/theme={th}/type={ty}/")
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
    base = f"overturemaps-us-west-2/release/{ix['release']}/theme={THEME[ty]}/type={ty}/"
    jobs = [(f, g[0]) for f, gs in ix["types"][ty].items() for g in gs if hit(g[1:], box)]

    def one(j):
        for t in range(4):
            try:
                R = Remote(base + j[0]); f = pq.ParquetFile(R)
                bb = _table(R, f, j[1], ["bbox"])["bbox"].combine_chunks()
                m = pc.and_(pc.and_(pc.less_equal(bb.field("xmin"), box[2]), pc.greater_equal(bb.field("xmax"), box[0])), pc.and_(pc.less_equal(bb.field("ymin"), box[3]), pc.greater_equal(bb.field("ymax"), box[1])))
                if not pc.any(m).as_py(): return []
                cols = columns or [c for c in f.schema_arrow.names if c not in ("sources", "version", "bbox", "filename")]
                T = _table(R, f, j[1], cols).filter(m)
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
