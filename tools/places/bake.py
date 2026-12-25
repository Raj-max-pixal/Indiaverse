#!/usr/bin/env python3
"""Turns real map data into one compact file per place for the game.

Usage: bake.py RAW_DIR OUT_DIR [place ...]
RAW_DIR comes from fetch_map.py (Overture Maps / OpenStreetMap) and fetch_height.py (SRTM-based terrain tiles).
Game axes: x = east, z = south, y = up, metres from the centre of the place."""
import json, math, re, struct, sys, zlib
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import shapely
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import substring, unary_union

HERE = Path(__file__).parent
CFG = json.loads((HERE / "places.json").read_text()) if (HERE / "places.json").exists() else {}
CH = 100.0      # chunk size
G = 4.0         # terrain grid
FINE = 2.0      # planning raster
# metres of asphalt: two vehicles must pass each other in every street that is not an alley, main roads have room for a parked one as well
CLASS = {"motorway": (0, 14), "trunk": (0, 14), "primary": (1, 13), "secondary": (2, 11.4), "tertiary": (3, 9.4), "unclassified": (4, 7.6), "residential": (5, 7.0), "living_street": (6, 5.8), "unknown": (6, 5.6), "service": (7, 5.0), "pedestrian": (8, 5.0), "track": (9, 3.0), "footway": (10, 2.2), "path": (10, 1.8), "cycleway": (10, 2.2), "steps": (11, 2.4), "bridleway": (10, 2.0)}
LAND = {"dirt": 0, "grass": 1, "forest": 2, "tea": 3, "field": 4, "sand": 5, "rock": 6, "paved": 7, "wet": 8, "park": 9}

PUBLIC = {"hindu_place_of_worship": "temple", "christian_place_of_worship": "church", "muslim_place_of_worship": "mosque", "historic_site": "sight", "museum": "sight", "beach": "beach", "park": "park", "public_transit_facility_or_service": "station", "movie_theater": "cinema", "shopping_mall": "market", "high_school": "school", "college_university": "school", "police_station": "police", "hospital": "hospital"}
PRIVATE = r"(?i)\bdr\b|clinic|dental|hotel|oyo|homestay|home stay|resort|tours|travel|permanently|closed|\bnear\b|tattoo|spa\b|pvt|private limited|\bltd|consult|flat|apartment"


def polys(g):
    if g.is_empty: return []
    if g.geom_type == "Polygon": return [g]
    if hasattr(g, "geoms"): return [q for h in g.geoms for q in polys(h)]
    return []


def lines(g):
    if g.is_empty: return []
    if g.geom_type in ("LineString", "LinearRing"): return [LineString(g.coords)]
    if hasattr(g, "geoms"): return [q for h in g.geoms for q in lines(h)]
    return []


# working places. Every one keeps its name from the open map; the game invents a name only where the map has none.
RAILS = {"standard_gauge": "rail", "broad_gauge": "rail", "narrow_gauge": "rail", "unknown": "rail", "subway": "metro", "light_rail": "metro", "monorail": "metro", "tram": "metro"}
FAC_INFRA = {"railway_station": "rail", "railway_halt": "rail", "subway_station": "metro", "bus_station": "bus", "ferry_terminal": "ferry", "atm": "atm"}
FAC_USE = {"hospital": "hospital", "clinic": "hospital", "school": "school", "college": "college", "university": "college"}
FAC_PLACE = {"hospital": "hospital", "train_station": "rail", "high_school": "school", "elementary_school": "school", "middle_school": "school", "college_university": "college", "bank_or_credit_union": "bank", "atm": "atm", "pharmacy_and_drug_store": "pharmacy", "police_station": "police", "fire_station": "fire", "government_office": "govt", "government_department": "govt", "courthouse": "govt", "gas_station": "fuel", "fueling_station": "fuel", "restaurant": "food", "casual_eatery": "food", "cafe": "food", "movie_theater": "cinema", "shopping_mall": "mall", "department_store": "mall", "food_and_beverage_store": "grocery", "market": "market", "farmers_market": "market", "convenience_store": "grocery", "warehouse_club_store": "grocery", "hotel": "hotel", "technical_service": "office", "corporate_or_business_office": "office", "library": "library"}
NAMED = {"rail", "metro", "bus", "airport", "ferry", "hospital", "school", "college", "police", "fire", "govt", "library"}
MOST = {"hospital": 16, "school": 16, "college": 8, "rail": 6, "metro": 12, "bus": 10, "airport": 1, "ferry": 4, "clothes": 18, "food": 18, "cinema": 12, "mall": 8, "market": 6, "hotel": 12}
# what a shop sells, from the detailed category of the map data
SELLS = {"mobile_phone_store": "mobile", "electronics_store": "electric", "computer_store": "electric", "camera_and_photography_store": "electric", "audio_visual_equipment_store": "electric", "home_theater_systems_stores": "electric", "shoe_store": "shoes", "jewelry_store": "jewel", "florist": "flower", "gift_shop": "gift", "flowers_and_gifts_store": "gift", "souvenir_store": "gift", "eyewear_store": "access", "sunglasses_store": "access", "watch_store": "access", "luggage_store": "access", "handbag_store": "access", "leather_goods_store": "access", "fashion_accessories_store": "access", "bookstore": "books", "cards_and_stationery_store": "books", "bakery": "bakery", "patisserie_cake_shop": "bakery", "cupcake_shop": "bakery", "dessert_shop": "bakery", "candy_store": "bakery", "indian_sweets_shop": "bakery", "ice_cream_shop": "bakery", "sporting_goods_store": "sports", "sportswear_store": "sports", "bike_store": "sports", "toy_store": "gift", "beauty_salon": "salon", "hair_salon": "salon", "barber": "salon", "hair_stylist": "salon", "grocery_store": "grocery", "produce_store": "grocery", "clothing_store": "clothes", "womens_clothing_store": "clothes", "mens_clothing_store": "clothes", "childrens_clothing_store": "clothes", "fashion_boutique": "clothes", "bridal_shop": "clothes", "traditional_clothing": "clothes", "designer_clothing": "clothes", "fabric_store": "clothes", "department_store": "mall", "shopping_mall": "mall"}
# a name that says what is sold wins over the category
SAYS = [("cinema", r"theat(re|er)|cinema|multiplex|\bpvr\b|\binox\b|talkies"), ("flower", r"\bflor(ist|al)|\bflowers?\b|pookkadai|poo kadai|pushpa|bouquet"), ("shoes", r"foot ?wear|\bshoes?\b|\bbata\b|\bchappal|sandals|foot ?print|woodland"), ("jewel", r"jewel|\bgold\b|diamond|thanga|swarna"), ("mobile", r"mobile|cell ?(phone|point|world)|\bphones?\b|smart ?phone|\boppo\b|\bvivo\b|jio store|poorvika"), ("access", r"optic|\btitan\b|eye ?wear|lenskart|\bwatch|\bbags?\b|luggage|fancy"), ("food", r"restaurant|\bmess\b|biriyani|biryani|\bcafe\b|tiffin"), ("electric", r"electronic|electrical|computer|digital|\blaptop|refriger|home applian"), ("books", r"\bbooks?\b|stationer|book house"), ("bakery", r"baker|\bcakes?\b|sweets?\b|ice ?cream"), ("grocery", r"super ?market|hyper ?market|provision|grocer|departmental|maligai|vegetable|fruits"), ("clothes", r"textile|silks?\b|sarees?|readymade|garment|fashion|boutique|men'?s wear|tailor|collections?\b|dresses"), ("sports", r"\bsports?\b|cycles?\b"), ("salon", r"saloon|\bsalon|beauty parlou?r|hair ?(cut|dress|style)"), ("gift", r"\bgifts?\b|\btoys?\b")]
SHOPS = {"shopping", "specialty_store", "fashion_and_apparel_store", "flowers_and_gifts_store", "electronics_store", "food_and_beverage_store", "books_music_and_video_store", "sporting_goods_store", "arts_crafts_and_hobby_store", "personal_or_beauty_service", "casual_eatery", "department_store", "shopping_mall", "toy_store", "convenience_store"}
NOSHOP = r"(?i)insurance|financ|finserv|\bloans?\b|seat ?cover|rexine|printers|exide|motocorp|repair|service|manufactur|industr|enterprise|online|wholesale|traders|agenc|export|studio|makeup|make over|makeover|academy|institute|classes|hospital|laborator|scan|spare|automobile|motors|tyre|battery|cctv|solar|software|logistic|courier|caterer|decorat|photograph|wedding|events?\b|adult|sex|love|hair (fix|repl|trans)|\.com|@|#|http|_"
APART = {"rail": 420, "metro": 260, "bus": 110, "airport": 9999, "hospital": 90, "school": 90, "college": 140}
NEED = ("hospital", "school", "bank", "food", "grocery", "clothes", "office", "police", "shoes", "flower", "mobile", "access")


class Bake:
    def __init__(self, key, raw, cfg=None):
        self.k, self.c, self.raw = key, cfg or CFG[key], Path(raw)
        la, lo = self.c["at"]
        self.la, self.lo, self.sx, self.sy = la, lo, 111320 * math.cos(math.radians(la)), 110574
        self.R = self.c["r"]
        self.rng = np.random.default_rng(sum(map(ord, key)))
        self.box = box(-self.R, -self.R, self.R, self.R)
        self.say = lambda f, t: None

    def xy(self, la, lo): return (lo - self.lo) * self.sx, -(la - self.la) * self.sy

    def load(self, t):
        out, pad = [], self.box.buffer(60)
        for r in json.loads((self.raw / f"{self.k}_{t}.json").read_text()):
            g = shapely.transform(shapely.from_geojson(r["geometry"]), lambda a: np.c_[(a[:, 0] - self.lo) * self.sx, -(a[:, 1] - self.la) * self.sy])
            if not g.intersects(pad): continue
            n = r.get("names") or {}
            com = dict(n.get("common") or [])
            r["en"] = com.get("en") or n.get("primary") or ""
            r["g"] = g
            out.append(r)
        return out

    # --- rasters ---------------------------------------------------------------
    def raster(self, gs, step):
        n = int(round(2 * self.R / step)) + 1
        im = Image.new("1", (n, n)); d = ImageDraw.Draw(im)
        f = lambda c: [((x + self.R) / step, (y + self.R) / step) for x, y in np.asarray(c)[:, :2]]
        for g in gs:
            for p in polys(g):
                d.polygon(f(p.exterior.coords), fill=1)
                for h in p.interiors: d.polygon(f(h.coords), fill=0)
        return np.asarray(im)

    def at(self, A, x, z, step=G):
        if np.ndim(x) == 0: return float(self.at(A, [x], [z], step)[0])
        return nd.map_coordinates(A, [(np.asarray(z) + self.R) / step, (np.asarray(x) + self.R) / step], order=1, mode="nearest")

    def surf(self, A, x, z):
        """height on the drawn triangles (each cell split along its 00-11 diagonal)"""
        u = np.clip((np.asarray(x) + self.R) / G, 0, self.N - 1.001); v = np.clip((np.asarray(z) + self.R) / G, 0, self.N - 1.001)
        i, j = u.astype(int), v.astype(int); u, v = u - i, v - j; a, b, c, d = A[j, i], A[j, i + 1], A[j + 1, i], A[j + 1, i + 1]
        return np.where(u >= v, a + u * (b - a) + v * (d - b), a + v * (c - a) + u * (d - c))

    # --- terrain ---------------------------------------------------------------
    def terrain(self):
        la, lo, r = self.c["fetch"]
        H = r * 3.2
        D = np.load(self.raw / f"{self.k}_dem.npy").astype(float)
        med = nd.median_filter(D, 9)
        D = np.where(np.abs(D - med) > (60 if self.c["kind"] == "hill" else 35), med, D)     # drop broken samples
        ox, oz = self.xy(la, lo)
        n = D.shape[0]; s = 2 * H / (n - 1)
        def samp(gx, gz): return nd.map_coordinates(D, [(gz - oz + H) / s, (gx - ox + H) / s], order=1, mode="nearest")
        N = int(2 * self.R / G) + 1
        g = np.linspace(-self.R, self.R, N); X, Z = np.meshgrid(g, g)
        T = samp(X, Z)
        fl = self.c["flat"]
        if fl: T = nd.gaussian_filter(nd.percentile_filter(T, 25, size=23), 14)     # rooftops and trees are in the radar data
        else: T = nd.gaussian_filter(nd.percentile_filter(T, 40, size=7), 3.0)
        if fl == 2: T = 1.3 + 0.06 * (T - T.mean())
        self.T, self.X, self.Z, self.N = T, X, Z, N
        M = 161; self.F = min(r * 3.2 - 400, self.R * 3.0); f = np.linspace(-self.F, self.F, M); fx, fz = np.meshgrid(f, f)
        self.far = nd.gaussian_filter(samp(fx, fz), 0.8)

    # --- everything --------------------------------------------------------------
    def run(self, out):
        c = self.c; R = self.R
        self.terrain()
        seg, bld, water, use, land, infra, place = (self.load(t) for t in ("segment", "building", "water", "land_use", "land", "infrastructure", "place"))
        bld += self.load("building_part") if self.k == "kanyakumari" else []
        # sea = whatever the land polygons do not cover
        cont = [r["g"] for r in land if r["subtype"] == "land" and r["g"].geom_type.endswith("Polygon")]
        big = self.box.buffer(40)
        sea = big.difference(unary_union([shapely.make_valid(g).intersection(big) for g in cont]).buffer(0)) if cont else Polygon()
        if c.get("inland") or c["kind"] in ("ruins", "hill") or self.k in ("madurai", "mysuru", "hyderabad", "jatayu"): sea = Polygon()
        wat = []
        for r in water:
            if r["subtype"] in ("ocean", "physical") or r["class"] in ("sea", "ocean"): continue
            g = shapely.make_valid(r["g"])
            if g.geom_type.endswith("Polygon"): wat.append((g.intersection(big), r))
            elif g.geom_type.endswith("LineString"):
                w = {"river": 9, "canal": 5, "stream": 1.6, "drain": 1.2, "ditch": 1.0}.get(r["class"], 0)
                if w and not (r["subtype"] == "stream" and c["kind"] == "city"): wat.append((g.intersection(big).buffer(w / 2 + .01, cap_style=2), r))
        wat = [(g, r) for g, r in wat if g.area > 6]
        T = self.T
        if sea.area > 100:
            s = self.raster([sea], G); inl = nd.distance_transform_edt(~s) * G; off = nd.distance_transform_edt(s) * G
            T = np.where(s, -0.25 - np.minimum(off * 0.045, 6), np.minimum(np.maximum(T, 1.0), 0.25 + inl * 0.06 + np.maximum(0, inl - 40) * .4))
            isl = [r for r in land if r["class"] == "island" or "Rock Memorial" in r["en"]]
        T, field, runways = self.airfield(T, infra)
        T, rails, railbed = self.railways(T, seg, wat, sea)
        # roads -> graph edges split at connectors
        E, node = [], {}
        for r in seg:
            if r["subtype"] != "road" or r["class"] not in CLASS or r["g"].geom_type != "LineString": continue
            fl = r.get("road_flags") or []
            def flag(v, a, b):
                m = (a + b) / 2
                return any(v in (f.get("values") or []) and (not f.get("between") or f["between"][0] <= m <= f["between"][1]) for f in fl)
            cn = sorted({round(q["at"], 6): q["connector_id"] for q in r["connectors"]}.items())
            if len(cn) < 2: continue
            code, w = CLASS[r["class"]]
            if r.get("subclass") in ("link",): w = 6.6
            if r.get("subclass") in ("alley",): w = 3.4
            one = any(a.get("access_type") == "denied" and (a.get("when") or {}).get("heading") == "backward" for a in (r.get("access_restrictions") or []))
            for (a, i), (b, j) in zip(cn, cn[1:]):
                if flag("is_tunnel", a, b) or flag("is_under_construction", a, b): continue
                g = substring(r["g"], a, b, normalized=True)
                if g.geom_type != "LineString" or g.length < 1.5: continue
                if not self.box.buffer(-6).contains(g):
                    g = g.intersection(self.box.buffer(-6)); L = lines(g)
                    if not L: continue
                    g = max(L, key=lambda q: q.length); 
                    if g.length < 6: continue
                    o = r["g"].project(Point(g.coords[0]), normalized=True); 
                    if abs(o - a) > 1e-4: i = f"{i}~{o:.4f}{r['id']}"
                    o = r["g"].project(Point(g.coords[-1]), normalized=True)
                    if abs(o - b) > 1e-4: j = f"{j}~{o:.4f}{r['id']}"
                g = g.simplify(0.25)
                E.append({"g": g, "a": node.setdefault(i, len(node)), "b": node.setdefault(j, len(node)), "c": code, "w": w, "br": flag("is_bridge", a, b), "one": one, "n": r["en"]})
        # keep only the connected street network
        par = list(range(len(node)))
        def find(x):
            while par[x] != x: par[x] = par[par[x]]; x = par[x]
            return x
        for e in E: par[find(e["a"])] = find(e["b"])
        ln = {}
        for e in E: ln[find(e["a"])] = ln.get(find(e["a"]), 0) + e["g"].length
        main = max(ln, key=ln.get)
        E = [e for e in E if ln[find(e["a"])] > 150]
        # smooth heights along each road, then bench the ground to them
        def dens(g, st): n = max(1, int(math.ceil(g.length / st))); return shapely.get_coordinates(shapely.line_interpolate_point(g, np.linspace(0, 1, n + 1), normalized=True))
        nod = {}
        Ts = nd.gaussian_filter(T, 2.0 if c["kind"] in ("hill", "village", "ruins") else 1.0)
        for e in E:
            p = dens(e["g"], 5.0 if c["flat"] else 3.0); e["p"] = p; y = self.at(Ts, p[:, 0], p[:, 1])
            if sea.area > 100: y = np.maximum(y, 1.0)
            e["y"] = y
            for k, q in ((e["a"], 0), (e["b"], -1)): nod.setdefault(k, []).append(y[q])
        nod = {k: float(np.mean(v)) for k, v in nod.items()}
        for e in E:
            y, n = e["y"], len(e["y"]); t = np.linspace(0, 1, n)
            if n > 6: y = nd.gaussian_filter1d(y, 3.0 if c["flat"] else 2.0, mode="nearest")
            y = y + (nod[e["a"]] - y[0]) * (1 - t) + (nod[e["b"]] - y[-1]) * t
            if e["br"]:
                L = e["g"].length; y = nod[e["a"]] * (1 - t) + nod[e["b"]] * t + min(2.4, L * .055) * np.minimum(1, 4 * t * (1 - t)) * (1 if L > 9 else 0)
            e["y"] = y
        num, den = np.zeros_like(T), np.zeros_like(T)
        for e in sorted(E, key=lambda q: -q["c"]):
            if e["br"] or e["c"] == 11: continue
            p, y = dens(e["g"], 2.0), None
            y = np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(e["y"])), e["y"])
            rad = e["w"] / 2 + 5; k = int(rad / G) + 1; gx = np.rint((p[:, 0] + R) / G).astype(int); gz = np.rint((p[:, 1] + R) / G).astype(int)
            for dx in range(-k, k + 1):
                for dz in range(-k, k + 1):
                    ix, iz = gx + dx, gz + dz; ok = (ix >= 0) & (iz >= 0) & (ix < self.N) & (iz < self.N); ix, iz = ix[ok], iz[ok]
                    d = np.hypot(ix * G - R - p[ok, 0], iz * G - R - p[ok, 1]); w = np.clip((rad - d) / 3.0, 0, 1) ** 2 * (12 - e["c"]) * (d < rad)
                    np.add.at(num, (iz, ix), w * y[ok]); np.add.at(den, (iz, ix), w)
        a = np.clip(den / 2.0, 0, 1); T = T * (1 - a) + np.where(den > 0, num / np.maximum(den, 1e-6), 0) * a
        self.say(.2, "Paving the streets")
        # road surface, pavements
        solid = [e for e in E if not e["br"]]
        road = unary_union([e["g"].buffer(e["w"] / 2, cap_style=1, quad_segs=3) for e in solid if e["c"] < 9]).simplify(0.12).buffer(0)
        path = unary_union([e["g"].buffer(e["w"] / 2, quad_segs=2) for e in solid if e["c"] in (9, 10)]).simplify(0.15).buffer(0).difference(road)
        rr = self.raster([road], FINE); pr = self.raster([road, path], FINE); rd = nd.distance_transform_edt(~pr) * FINE; rmaj = nd.distance_transform_edt(~self.raster([unary_union([e["g"].buffer(e["w"] / 2) for e in E if e["c"] <= 3])], FINE)) * FINE
        self.rd, self.rmaj = rd, rmaj
        # water cut into the ground (roads without a bridge stay as culverts)
        WL = np.full_like(T, -99.0); waters = []; keep = nd.binary_dilation(self.raster([road, path], G), iterations=1)
        if sea.area > 100:
            waters.append((sea.difference(road), 0.0)); WL[self.raster([sea], G)] = 0.0
        for g, r in wat:
            m = self.raster([g], G)
            pts = np.array([[q.x, q.y] for q in [g.representative_point()]]) if not m.any() else np.c_[self.X[m], self.Z[m]]
            v = self.at(T, pts[:, 0], pts[:, 1]); lvl = float(np.percentile(v, 15)) - 0.45
            if c["flat"] == 2: lvl = 0.55
            flat = np.ptp(v) < 3.5 or r["class"] in ("pond", "swimming_pool", "reservoir", "lake", "water", "basin")
            if sea.area > 100 and lvl < 0.6: lvl, flat = 0.0, True
            if not flat and g.area < 900 and r["subtype"] == "stream": continue
            waters.append((g.difference(road.buffer(1)) if r["class"] not in ("river", "lake") else g, lvl if flat else None))
            if m.any(): WL[m] = np.maximum(WL[m], lvl if flat else (nd.gaussian_filter(nd.minimum_filter(T, 7), 3) - 0.4)[m])
        wm = WL > -90; dpt = nd.distance_transform_edt(wm) * G
        if c["flat"] == 2: T = np.maximum(T, 0.85)
        T = np.where(wm & ~keep, np.minimum(T, WL - 0.5 - np.minimum(dpt * .15, 2.0)), T)
        self.T = T; self.WL = WL
        if not field.is_empty: road = road.difference(field); path = path.difference(field)
        self.say(.35, "Placing the houses")
        # --- buildings
        wr = self.raster([g for g, _ in waters], FINE); shop = np.zeros_like(rr, int)
        for p in place:
            g = p["g"]; ix, iz = int(round((g.x + R) / FINE)), int(round((g.y + R) / FINE))
            if 0 <= ix < rr.shape[1] and 0 <= iz < rr.shape[0]: shop[iz, ix] += 1
        shop = nd.maximum_filter(shop, 7)
        LM = self.landmarks(bld, infra, use, land)
        zones = [affinity.translate(Point(0, 0).buffer(l["clear"]), l["p"][0], l["p"][2]) if l.get("clear") else Polygon() for l in LM]; zone = unary_union(zones + [field.buffer(12)] if not field.is_empty else zones)
        rb = unary_union([road.buffer(0.25), railbed]); shapely.prepare(rb); shapely.prepare(road); B = []
        bg = []
        for b in bld:
            if b.get("is_underground") : continue
            for g in polys(shapely.make_valid(b["g"])):
                if g.area >= 9 and self.box.buffer(-4).contains(g.centroid): bg.append((g, b))
        tree = shapely.STRtree([g for g, _ in bg]); drop = set()
        for i, (g, b) in enumerate(bg):   # overlapping duplicates: keep the larger
            for j in tree.query(g):
                if j != i and j not in drop and i not in drop and (bg[j][0].area, j) > (g.area, i) and g.intersection(bg[j][0]).area > .4 * g.area: drop.add(i)
        for i, (g, b) in enumerate(bg):
            if i in drop or (not zone.is_empty and zone.contains(g.centroid)): continue
            a0 = g.area; nm = b["en"]
            if rb.intersects(g):
                g = g.difference(rb); P = polys(g)
                if not P: continue
                g = max(P, key=lambda q: q.area)
                if g.area < .55 * a0 or g.area < 9: continue
            g = shapely.geometry.polygon.orient(Polygon(g.exterior).simplify(0.45), -1.0)     # clockwise in map space = outward normals to the right
            if g.geom_type != "Polygon" or g.area < 9 or len(g.exterior.coords) < 4: continue
            ctr = g.centroid
            if max(abs(ctr.x), abs(ctr.y)) > R - 1: continue
            ix, iz = int((ctr.x + R) / FINE), int((ctr.y + R) / FINE)
            if wr[iz, ix] and c["kind"] != "village": continue
            hsh = zlib.crc32(b["id"].encode()); u = (hsh % 1000) / 1000
            fl = b.get("num_floors"); lo_, hi_ = c["floors"]
            if not fl:
                if g.area < 28: fl = 1
                else:
                    big_ = g.area > 260; nearmain = rmaj[iz, ix] < 22
                    fl = lo_ + int(u ** 1.25 * (hi_ - lo_ + 1)); fl = min(hi_ + (2 if big_ and nearmain else 0), fl + (1 if nearmain and u > .5 else 0) + (1 if big_ and nearmain and u > .3 else 0))
            H = b.get("height") or fl * 3.2
            cls = b.get("class") or ""; sub = b.get("subtype") or ""
            style = 0                                                                              # 0 painted concrete house
            if sub == "religious" or re.search(r"temple|kovil|koil|church|masjid|mosque", nm + cls, re.I): style = 3 if re.search("church|cathedral|basilica", nm + cls, re.I) else (4 if re.search("masjid|mosque|dargah", nm + cls, re.I) else 5)
            elif c["kind"] == "ruins" and (cls in ("temple", "shrine", "ruins", "roof")): style = 6
            elif fl <= 2 and g.area < 260 and (hsh >> 10) % 1000 / 1000 < c["tile"]: style = 1       # tiled pitched roof
            elif g.area < 40 and (hsh >> 12) % 10 < (4 if c["kind"] != "city" else 2): style = 2       # tin roof
            elif H > 14 and g.area > 200: style = 7                                                # flats, offices
            xy = np.asarray(g.exterior.coords)[:-1]; mid = (xy + np.roll(xy, -1, 0)) / 2; d = np.roll(xy, -1, 0) - xy; ln_ = np.hypot(*d.T); nrm = np.c_[d[:, 1], -d[:, 0]] / np.maximum(ln_, 1e-6)[:, None]
            # orient() guarantees one winding; make sure the normal really points outwards
            if g.contains(Point(mid[np.argmax(ln_)] + nrm[np.argmax(ln_)] * .2)): nrm = -nrm
            q = mid + nrm * 2.0; jx = np.clip(((q[:, 0] + R) / FINE).round().astype(int), 0, rd.shape[1] - 1); jz = np.clip(((q[:, 1] + R) / FINE).round().astype(int), 0, rd.shape[0] - 1)
            f = (rd[jz, jx] < 4.5) & (ln_ > 2.2); fm = (rmaj[jz, jx] < 7) & (ln_ > 2.2); sh = shop[jz, jx] > 0
            eflag = f * 1 + fm * 2 + (f & (sh | (fm & (np.roll(np.arange(len(f)), 0) * 7 + hsh >> 3) % 3 > 0)) & (c["kind"] != "ruins")) * 4
            base = float(self.at(T, xy[:, 0], xy[:, 1]).min()); top = float(self.at(T, xy[:, 0], xy[:, 1]).max())
            B.append({"xy": xy, "e": eflag, "h": H, "fl": int(max(1, round(H / 3.2))), "y": base, "top": top, "s": style, "seed": hsh & 0x7fffffff, "c": (ctr.x, ctr.y), "g": g})
        bu = [b["g"] for b in B]; br = self.raster(bu, FINE); bd = nd.distance_transform_edt(~br) * FINE
        # --- pavements
        wk = unary_union([e["g"].buffer(e["w"] / 2 + (2.2 if e["c"] <= 2 else 1.7), cap_style=1, quad_segs=3) for e in solid if e["c"] <= 3 or (e["c"] <= 5 and c["kind"] == "city" and e["w"] > 5)])
        wk = wk.difference(road.buffer(0.02))
        bt = shapely.STRtree(bu); hit = [bu[i].buffer(.05) for i in bt.query(wk, predicate="intersects")]
        wk = wk.difference(unary_union(hit)) if hit else wk
        wk = unary_union([p for p in polys(wk.difference(unary_union([g for g, _ in waters]) if waters else Polygon()).simplify(0.12).buffer(0)) if p.area > 6 and p.buffer(-0.45).area > 1])
        # --- land cover
        L = np.full((self.N, self.N), c["ground"], np.uint8)
        dens_b = nd.gaussian_filter(br.astype(float), 12)[::2, ::2][:self.N, :self.N]
        if c["kind"] != "ruins": L[dens_b > 0.22] = LAND["dirt"]
        o = []
        for r in land + use:
            g, s, k = r["g"], r["subtype"], r["class"]
            if not g.geom_type.endswith("Polygon"): continue
            n = r["en"].lower(); v = None; pr_ = 1
            if s == "forest": v = "forest"
            elif s == "shrub" or s == "grass" or s == "managed" or s == "golf": v = "grass"
            elif s == "wetland": v = "field"
            elif s == "sand": v, pr_ = "sand", 3
            elif s == "rock": v, pr_ = "rock", 3
            elif s in ("park", "horticulture"): v, pr_ = "park", 2
            elif s == "agriculture": v, pr_ = ("tea" if self.k == "munnar" else "field"), 2
            elif s in ("recreation",): v, pr_ = "grass", 2
            elif s in ("cemetery",): v = "grass"
            if v: o.append((pr_, LAND[v], g))
        for _, v, g in sorted(o, key=lambda q: q[0]): L[self.raster([g], G)] = v
        gy, gx = np.gradient(T, G); sl = np.hypot(gx, gy)
        if self.k == "munnar": L[(L == 1) & (dens_b < .05) & (nd.gaussian_filter(self.rng.random(L.shape), 14) > .5)] = 2
        if self.k == "munnar":      # most slopes around the town are tea estates; the map only outlines some of them
            nz = nd.gaussian_filter(self.rng.random(L.shape), 16); L[(L <= 1) & (dens_b < .04) & (sl > .06) & (nz > np.percentile(nz, 22))] = 3
        if c["kind"] == "ruins": nz = nd.gaussian_filter(self.rng.random(L.shape), 7); L[(L == 0) & (nz > np.percentile(nz, 72))] = 1
        L[(sl > .75) & (L != 3)] = LAND["rock"]
        if sea.area > 100:
            ds = nd.distance_transform_edt(~self.raster([sea], G)) * G; L[(ds < 34) & (self.k != "kanyakumari")] = LAND["sand"]
            if self.k == "kanyakumari": L[(ds < 14) & (L != 5)] = LAND["rock"]
        L[wm & (WL > -50) & ~(L == 5)] = LAND["wet"]
        LF = L | (self.raster([road], G) * 16).astype(np.uint8)       # flag 16: street, painted on the distant ground
        self.say(.5, "Planting trees")
        # --- plants
        free = (rd > 2.4) & ~self.raster([railbed.buffer(2)], FINE) & (bd > 1.6) & ~nd.binary_dilation(wr, iterations=1) & ~self.raster([wk], FINE) & ~self.raster([zone], FINE)
        pl = []; st = 6.5; n = int(2 * R / st)
        gx, gz = np.meshgrid(np.arange(n), np.arange(n)); jx = (gx + self.rng.random(gx.shape)) * st - R; jz = (gz + self.rng.random(gx.shape)) * st - R; u = self.rng.random(gx.shape); u2 = self.rng.random(gx.shape)
        ix, iz = np.clip((jx + R) / FINE, 0, free.shape[1] - 1).astype(int), np.clip((jz + R) / FINE, 0, free.shape[0] - 1).astype(int); lx, lz = np.clip((jx + R) / G, 0, self.N - 1).astype(int), np.clip((jz + R) / G, 0, self.N - 1).astype(int)
        lc = L[lz, lx]; dn = np.choose(lc, [c["trees"], c["trees"] * (1.3 if c["kind"] != "hill" else .5), .62, .035, .02, .02, .015 if c["kind"] == "ruins" else .05, .05, 0, .30])
        ok = free[iz, ix] & (u < dn)
        palm = np.where(np.isin(lc, [2, 3]) & (c["kind"] != "village"), 0, c["palm"])
        for x, z, l, v, w in zip(jx[ok], jz[ok], lc[ok], u2[ok], palm[ok]):
            w2 = self.rng.random(); t = 2 if w2 < w else ((3 if v < .5 else 0) if self.k == "munnar" and l in (2, 3) else (0 if v < .5 else (1 if v < .8 else (4 if c["kind"] == "village" else 0))))
            pl.append((x, z, t, .75 + .6 * v))
        for r in land:   # surveyed trees
            if r["class"] == "tree" and r["g"].geom_type == "Point":
                x, z = r["g"].x, r["g"].y; qx, qz = int((x + R) / FINE), int((z + R) / FINE)
                if 0 <= qx < free.shape[1] and 0 <= qz < free.shape[0] and rd[qz, qx] > 1 and bd[qz, qx] > .8: pl.append((x, z, 1, 1.0))
        if c["kind"] == "ruins":    # Hampi's boulder heaps
            for x, z, l, v in zip(jx.ravel(), jz.ravel(), lc.ravel(), u2.ravel()):
                qx, qz = int(np.clip((x + R) / FINE, 0, free.shape[1] - 1)), int(np.clip((z + R) / FINE, 0, free.shape[0] - 1))
                if l == 6 and free[qz, qx] and rd[qz, qx] > 5 and bd[qz, qx] > 5 and self.rng.random() < .16: pl.append((x, z, 6, 1.4 + 4.2 * v ** 2))
        # --- write per chunk
        nc = int(math.ceil(2 * R / CH)); BL = 20.0; cache = {}
        def cells(x0, z0):
            """triangles that follow the terrain: big ones where it is flat, 4 m ones elsewhere"""
            if (x0, z0) in cache: return cache[x0, z0]
            k = np.arange(5) * BL; ax, az = [v.ravel() for v in np.meshgrid(x0 + k, z0 + k, indexing="ij")]; g = np.arange(6) * G; u, v = np.meshgrid(g / BL, g / BL); h = self.surf(T, ax[:, None, None] + u * BL, az[:, None, None] + v * BL)
            q = [h[:, :1, :1], h[:, :1, 5:], h[:, 5:, :1], h[:, 5:, 5:]]; f = np.where(u >= v, q[0] + u * (q[1] - q[0]) + v * (q[3] - q[1]), q[0] + v * (q[2] - q[0]) + u * (q[3] - q[2])); flat = np.abs(h - f).max((1, 2)) < .015
            m = [w.ravel() for w in np.meshgrid(g[:5], g[:5], indexing="ij")]; P = np.concatenate([np.stack([ax[flat], az[flat]], -1), np.stack([(ax[~flat][:, None] + m[0]).ravel(), (az[~flat][:, None] + m[1]).ravel()], -1)]); S_ = np.concatenate([np.full(flat.sum(), BL), np.full((~flat).sum() * 25, float(G))])
            tr = np.array([[(0, 0), (1, 0), (1, 1), (0, 0)], [(0, 0), (1, 1), (0, 1), (0, 0)]], float); cache[x0, z0] = shapely.polygons((P[:, None, None] + tr[None] * S_[:, None, None, None]).reshape(-1, 4, 2)); return cache[x0, z0]
        sec = {}; idx = {}
        lvl_w = nd.gaussian_filter(nd.minimum_filter(T, 3), 1.0)
        def tris(gs, yf, drape=True):
            """clip to chunks, triangulate, drape. yf(owner of each corner, x, z) gives the heights"""
            data, table, cnt = [], [], 0; ga = np.array(gs, object); tr = shapely.STRtree(ga) if len(gs) else None; shapely.prepare(ga) if len(gs) else None
            for j in range(nc):
                for i in range(nc):
                    s0 = cnt; x0, z0 = i * CH - R, j * CH - R; b = box(x0, z0, x0 + CH, z0 + CH); own = tr.query(b, predicate="intersects") if tr is not None else []
                    if len(own):
                        loc = shapely.intersection(ga[own], b); C = cells(x0, z0) if drape else np.array([b]); qi, ci = shapely.STRtree(C).query(loc, predicate="intersects"); pc, k = shapely.get_parts(shapely.intersection(loc[qi], C[ci]), return_index=True); o = own[qi[k]]
                        pc, k = shapely.get_parts(pc, return_index=True); o = o[k]; ok = (shapely.get_type_id(pc) == 3) & (shapely.area(pc) >= .02); pc, o = pc[ok], o[ok]
                        if len(pc):
                            tt, k = shapely.get_parts(shapely.constrained_delaunay_triangles(pc), return_index=True); t = shapely.get_coordinates(tt).reshape(-1, 4, 2)[:, :3]; o = o[k]
                            ar = (t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 1, 1] - t[:, 0, 1]) * (t[:, 2, 0] - t[:, 0, 0]); ok = np.abs(ar) > 1e-3; t, o, ar = t[ok], o[ok], ar[ok]; t[ar < 0] = t[ar < 0][:, ::-1]; f = t.reshape(-1, 2); q = np.repeat(o, 3)
                            if len(f): data.append((np.round(np.c_[f[:, 0], yf(q, f[:, 0], f[:, 1]), f[:, 1]] * 128) / 128).astype("f4")); cnt += len(f)
                    table += [s0, cnt - s0]
            return (np.concatenate(data) if data else np.zeros((0, 3), "f4")), np.array(table, "i4")
        yT = lambda q, x, z: self.surf(T, x, z)
        P = polys(road); sec["road"], idx["road"] = tris(P, yT)
        self.say(.75, "Paths and pavements")
        sec["path"], idx["path"] = tris(polys(path), yT)
        sec["walk"], idx["walk"] = tris(polys(wk), yT)
        W = [(p, l) for g, l in waters for p in polys(g) if not (sea.area > 100 and l == 0.0)]      # the sea itself is one big plane in the game
        Wl = np.array([np.nan if l is None else l for _, l in W], float)
        Ws = nd.gaussian_filter(np.where(wm, WL, T - .4), 1.5)
        sec["water"], idx["water"] = tris([p for p, _ in W], lambda q, x, z: np.where(np.isnan(Wl[q]), self.surf(Ws, x, z), Wl[q]), False)
        sec["apron"], idx["apron"] = tris(polys(field), yT)
        kb = []; kt = [[] for _ in range(nc * nc)]
        if not wk.is_empty:
            for l in lines(road.boundary.intersection(wk.buffer(0.15))):
                p = np.asarray(l.segmentize(10).coords)
                for a, b in zip(p, p[1:]):
                    if np.hypot(*(b - a)) < .05: continue
                    m = (a + b) / 2; i, j = int((m[0] + R) // CH), int((m[1] + R) // CH)
                    d = (b - a) / np.hypot(*(b - a)); nr = np.array([d[1], -d[0]])
                    if 0 <= i < nc and 0 <= j < nc:
                        if not road.contains(Point(m + nr * .1)): a, b = b, a      # road on the right-hand normal
                        kt[j * nc + i].append((*a, *b))
        def pack(lst, w):
            tb, o = [], 0
            for q in lst: tb += [o, len(q)]; o += len(q)
            return np.array([r for q in lst for r in q], "f4").reshape(-1, w), np.array(tb, "i4")
        k_, idx["kerb"] = pack(kt, 4); y = np.c_[self.surf(T, k_[:, 0], k_[:, 1]), self.surf(T, k_[:, 2], k_[:, 3])] if len(k_) else np.zeros((0, 2)); sec["kerb"] = np.c_[k_, y].astype("f4")
        tl = [[] for _ in range(nc * nc)]
        for t in pl:
            i, j = int((t[0] + R) // CH), int((t[1] + R) // CH)
            if 0 <= i < nc and 0 <= j < nc: tl[j * nc + i].append(t)
        t_, idx["tree"] = pack(tl, 4); sec["tree"] = np.c_[t_[:, 0], self.at(T, t_[:, 0], t_[:, 1]) if len(t_) else [], t_[:, 1:]].astype("f4") if len(t_) else np.zeros((0, 5), "f4")
        bl = [[] for _ in range(nc * nc)]
        for q, b in enumerate(B): bl[min(nc - 1, max(0, int((b["c"][1] + R) // CH))) * nc + min(nc - 1, max(0, int((b["c"][0] + R) // CH)))].append(q)
        bi, bf, bv, be, tb = [], [], [], [], []
        for q in bl:
            tb += [len(bi) // 6, len(q)]
            for w in q:
                b = B[w]; bi += [len(be), len(b["xy"]), b["fl"], b["s"], b["seed"], 0]; bf += [b["y"], b["h"], b["top"], 0]; bv.append(b["xy"]); be += list(b["e"])
        idx["bld"] = np.array(tb, "i4"); sec["bi"] = np.array(bi, "i4"); sec["bf"] = np.array(bf, "f4"); sec["bv"] = np.concatenate(bv).astype("f4") if bv else np.zeros((0, 2), "f4"); sec["be"] = np.array(be, "u1")
        names = [""]; ei, ep = [], []; o = 0
        for e in E:
            if e["n"] and e["n"] not in names: names.append(e["n"])
            ei += [e["a"], e["b"], o, len(e["p"]), e["c"], int(e["w"] * 100), (1 if e["br"] else 0) | (2 if e["one"] else 0) | (4 if (e["c"] <= 3 or (e["c"] <= 5 and c["kind"] == "city" and e["w"] > 5)) else 0), names.index(e["n"])]
            ep.append(np.c_[e["p"][:, 0], e["y"], e["p"][:, 1]]); o += len(e["p"])
        sec["ei"] = np.array(ei, "i4"); sec["ep"] = np.concatenate(ep).astype("f4"); sec["h"] = T.astype("f4"); sec["land"] = LF; far = self.far.copy(); 
        if sea.area > 100: far = np.where(far < 2.5, -6, far)
        sec["far"] = far.astype("f4")
        for k, v in idx.items(): sec["i_" + k] = v
        for l in LM:
            if l["p"][1] is None: l["p"][1] = float(self.at(T, l["p"][0], l["p"][2]))
        sx, sz = self.xy(*c["spawn"]); d = [(LineString(e["p"]).distance(Point(sx, sz)), e) for e in E if e["c"] < 9 and not e["br"]]; e = min(d, key=lambda q: q[0])[1]
        if c.get("roomy"):            # old towns have lanes narrower than a person's elbow room: start at the nearest open stretch
            room = lambda x, z: float(bd[min(max(int((z + R) / FINE), 0), bd.shape[0] - 1), min(max(int((x + R) / FINE), 0), bd.shape[1] - 1)])
            for _, k in sorted(d, key=lambda q: q[0])[:400]:
                l = LineString(k["p"]); p = l.interpolate(l.project(Point(sx, sz)))
                if room(p.x, p.y) > k["w"] / 2 + 2.6: e = k; break
        g = LineString(e["p"]); s = g.project(Point(sx, sz)); q = g.interpolate(s); q2 = g.interpolate(min(g.length, s + 1)) if s + 1 < g.length else g.interpolate(s); q1 = g.interpolate(max(0, s - 1)); dv = np.array([q2.x - q1.x, q2.y - q1.y]); dv /= max(np.hypot(*dv), 1e-6); nr = np.array([-dv[1], dv[0]]); 
        if c.get("look") is None: c["look"] = round(math.degrees(math.atan2(dv[0], -dv[1]))) % 360
        best = max((1, -1), key=lambda t: (bd[int((q.y + nr[1] * t * (e["w"] / 2 + 1) + R) / FINE), int((q.x + nr[0] * t * (e["w"] / 2 + 1) + R) / FINE)]))
        sp = (q.x + nr[0] * best * (e["w"] / 2 + .3), q.y + nr[1] * best * (e["w"] / 2 + .3))
        stops = []
        for r in infra:
            if r["class"] != "bus_stop" or r["g"].geom_type != "Point": continue
            x, z = r["g"].x, r["g"].y
            if max(abs(x), abs(z)) > R - 30: continue
            e = min((q for q in E if q["c"] < 6 and not q["br"]), key=lambda q: q["g"].distance(r["g"])); s = e["g"].project(r["g"]); a_, b_ = e["g"].interpolate(s), e["g"].interpolate(min(e["g"].length, s + .5)) if s + .5 < e["g"].length else None
            if b_ is None: continue
            dv = np.array([b_.x - a_.x, b_.y - a_.y]); dv /= np.hypot(*dv); nr = np.array([-dv[1], dv[0]]); nr = nr if (x - a_.x) * nr[0] + (z - a_.y) * nr[1] >= 0 else -nr; q = (a_.x + nr[0] * (e["w"] / 2 + 1.5), a_.y + nr[1] * (e["w"] / 2 + 1.5))
            if max(abs(q[0]), abs(q[1])) < R - 8 and all(math.hypot(q[0] - t[0], q[1] - t[2]) > 25 for t in stops) and not br[int((q[1] + R) / FINE), int((q[0] + R) / FINE)]: stops.append([round(q[0], 2), round(self.at(T, *q), 2), round(q[1], 2), round(math.atan2(-nr[0], -nr[1]), 3), r["en"]])
        # signalled junctions, and well-known public places for signs, directions and the map
        npos = {}
        for e in E:
            if e["c"] <= 6 and not e["br"]: npos.setdefault(e["a"], []).append(e["p"][0]); npos.setdefault(e["b"], []).append(e["p"][-1])
        cand = [(k, v[0]) for k, v in npos.items() if len(v) >= 3]; signals = []
        for r in infra:
            if r["class"] != "traffic_signals" or r["g"].geom_type != "Point" or not cand: continue
            d, k = min((math.hypot(v[0] - r["g"].x, v[1] - r["g"].y), k) for k, v in cand)
            if d < 25 and k not in signals: signals.append(k)
        pois = []
        def poi(x, z, n, t):
            n = re.sub(r"\s+", " ", n).strip()
            if 3 < len(n) <= 36 and n.isascii() and max(abs(x), abs(z)) < R - 25 and not re.search(PRIVATE, n) and all(math.hypot(x - q[0], z - q[1]) > (90 if n.split()[0].lower() == q[2].split()[0].lower() else 28) for q in pois): pois.append([round(x, 1), round(z, 1), n, t])
        for l in LM:
            if l.get("name"): poi(l["p"][0], l["p"][2], l["name"], "sight")
        for r in sorted((r for r in use + infra + land if r["en"]), key=lambda r: -r["g"].area):
            t = {"park": "park", "stadium": "park", "garden": "park", "beach": "beach", "bus_station": "station", "railway_station": "station", "hospital": "hospital", "college": "school", "university": "school", "lighthouse": "sight", "viewpoint": "sight", "marketplace": "market"}.get(r["class"])
            if t: q = r["g"].centroid; poi(q.x, q.y, r["en"], t)
        for r in sorted(place, key=lambda r: -(r.get("confidence") or 0)):
            t = PUBLIC.get(r.get("basic_category")); cf = r.get("confidence") or 0
            if t and cf > .7 and len(pois) < 220 and sum(q[3] == t for q in pois) < 40: poi(r["g"].x, r["g"].y, r["en"], t)
        fac = self.facilities(E, infra, use, place, B, br, sp)
        for k in rails: k["p"] = [round(float(v), 2) for p in k["p"] for v in (p[0], float(self.at(T, p[0], p[1])) + 0.05 if k["k"] == "rail" else p[2], p[1])]
        for k in runways:
            for e in "ab": k[e] = [k[e][0], round(float(self.at(T, *k[e])), 2), k[e][1]]
        head = {"facilities": fac, "rails": rails, "runways": runways, "signals": signals, "pois": pois, "v": 1, "id": self.k, "name": c["name"], "area": c["area"], "state": c["state"], "kind": c["kind"], "lat": self.la, "lon": self.lo, "R": R, "chunk": CH, "nc": nc, "grid": G, "n": self.N, "far": self.F, "far_n": 161, "sea": bool(sea.area > 100), "names": names, "stops": stops, "landmarks": LM, "spawn": [sp[0], float(self.at(T, sp[0], sp[1])), sp[1]], "look": c["look"], "sec": {}}
        lk = {}
        for e in E: lk[e["c"]] = lk.get(e["c"], 0) + e["g"].length
        head["facts"] = {"streets": len(E), "km": round(sum(lk.values()) / 1000, 1), "buildings": len(B), "surveyed_heights": sum(1 for _, b in bg if b.get("num_floors") or b.get("height")), "narrow_km": round(sum(v for k, v in lk.items() if k >= 6) / 1000, 1), "facilities_mapped": sum(1 for q in fac if not q.get("guess")), "facilities_inferred": sum(1 for q in fac if q.get("guess")), "rail_km": round(sum(q["m"] for q in rails) / 1000, 2), "bus_stops": len(stops), "trees": len(pl), "release": self.c.get("release", "2026-12-16.0")}
        blob = b""
        for k, v in sec.items():
            raw = np.ascontiguousarray(v).tobytes(); z = zlib.compress(raw, 9) if raw else b""; head["sec"][k] = [len(blob), len(z), len(raw), v.dtype.str[1:]]; blob += z
        h = json.dumps(head, ensure_ascii=False, separators=(",", ":")).encode()
        (out / f"{self.k}.place").write_bytes(b"IVP1" + struct.pack("<I", len(h)) + h + blob)
        self.preview(out, road, wk, path, [(p, 0) for g, _ in waters for p in polys(g)], bu, pl, L, LM, sp)
        return f"{self.k}: {(len(blob) + len(h)) / 1e6:.1f} MB, {len(B)} buildings, {len(E)} streets ({sum(e['g'].length for e in E) / 1000:.0f} km), {len(pl)} plants, road tris {len(sec['road']) // 3}, walk {len(sec['walk']) // 3}, water {len(sec['water']) // 3}, height {T.min():.0f}..{T.max():.0f} m, landmarks {[l['type'] for l in LM]}"

    # --- airfields, railways and working places -------------------------------------
    def airfield(self, T, infra):
        """Runways, taxiways and aprons as one paved area on ground levelled to a gentle plane."""
        rw, sh = [], []; same = {}
        for r in infra:      # one runway is often mapped in pieces
            if r["class"] == "runway" and r["g"].geom_type == "LineString": same.setdefault(dict(r.get("source_tags") or []).get("ref") or r["id"], []).append(r)
        for v in same.values():
            p = np.concatenate([shapely.get_coordinates(r["g"]) for r in v]); d = p[np.argmax(np.hypot(*(p - p.mean(0)).T))]; e = p[np.argmax(np.hypot(*(p - d).T))]; g = LineString([d, e])
            if max(g.distance(Point(q)) for q in p) < 25:
                v[0]["g"] = g
                for r in v[1:]: r["g"] = LineString()
        for r in infra:
            if r["subtype"] != "airport" or not self.box.intersects(r["g"]): continue
            tag = dict(r.get("source_tags") or []); g = r["g"]
            if r["class"] == "runway" and g.geom_type == "LineString" and g.length > 500:
                try: w = float(re.match(r"[0-9.]+", tag.get("width", "45")).group())
                except AttributeError: w = 45.0
                w = min(max(w, 23), 61); g = g.intersection(self.box.buffer(-20)); g = max(lines(g), key=lambda q: q.length); a, b = g.coords[0], g.coords[-1]
                rw.append({"a": [round(a[0], 1), round(a[1], 1)], "b": [round(b[0], 1), round(b[1], 1)], "w": w, "n": tag.get("ref", "")}); sh.append(LineString([a, b]).buffer(w / 2 + 4, cap_style=2))
            elif r["class"] == "taxiway" and g.geom_type == "LineString": sh.append(g.buffer(11.5, quad_segs=3))
            elif r["class"] in ("apron", "helipad", "runway", "taxiway") and g.geom_type.endswith("Polygon"): sh.append(shapely.make_valid(g))
        if not rw: return T, Polygon(), []
        f = unary_union(sh).simplify(0.4).buffer(0).intersection(self.box.buffer(-6)); f = unary_union([p for p in polys(f) if p.area > 60])
        m = self.raster([f], G); A = np.c_[self.X[m], self.Z[m], np.ones(m.sum())]; k, *_ = np.linalg.lstsq(A, T[m], rcond=None); pl = k[0] * self.X + k[1] * self.Z + k[2]; d = nd.distance_transform_edt(~m) * G; a = np.clip(1 - (d - 50) / 120, 0, 1); a = a * a * (3 - 2 * a)
        return T * (1 - a) + np.maximum(pl, 2.0) * a, f, rw

    def railways(self, T, seg, wat, sea):
        """Track centre lines. Trains run on the ground, metros on a viaduct; tunnels are left out."""
        out, L = [], {"rail": [], "metro": []}
        for r in seg:
            k = RAILS.get(r["class"]) if r["subtype"] == "rail" else None
            if not k or r["g"].geom_type != "LineString": continue
            cut = [(f.get("between") or [0, 1]) for f in (r.get("rail_flags") or []) if "is_tunnel" in (f.get("values") or [])]; a = 0.0; part = []
            for b in sorted(cut): part.append((a, b[0])); a = b[1]
            part.append((a, 1.0))
            for a, b in part:
                if b - a > 1e-4: L[k] += [q for q in lines(substring(r["g"], a, b, normalized=True).intersection(self.box.buffer(-4))) if q.length > 2]
        bed = []
        for k, v in L.items():
            if not v: continue
            m = shapely.line_merge(unary_union(v))
            for g in lines(m):
                if g.length < 60: continue
                n = max(2, int(g.length / 10)); p = shapely.get_coordinates(shapely.line_interpolate_point(g, np.linspace(0, 1, n + 1), normalized=True)); y = self.at(T, p[:, 0], p[:, 1]); y = nd.gaussian_filter1d(y, 6.0, mode="nearest")
                if sea.area > 100: y = np.maximum(y, 1.4)
                if k == "rail": bed.append((g, p, y))
                out.append({"k": k, "m": round(g.length, 1), "p": [(p[i, 0], p[i, 1], y[i] + (10.5 if k == "metro" else 0)) for i in range(len(p))]})
        if not bed: return T, out, Polygon()
        num, den = np.zeros_like(T), np.zeros_like(T)
        for g, p, y in bed:
            t = np.linspace(0, 1, max(2, int(g.length / 2.5))); q = shapely.get_coordinates(shapely.line_interpolate_point(g, t, normalized=True)); h = np.interp(t, np.linspace(0, 1, len(y)), y); gx = np.rint((q[:, 0] + self.R) / G).astype(int); gz = np.rint((q[:, 1] + self.R) / G).astype(int)
            for dx in range(-3, 4):
                for dz in range(-3, 4):
                    ix, iz = gx + dx, gz + dz; ok = (ix >= 0) & (iz >= 0) & (ix < self.N) & (iz < self.N); ix, iz = ix[ok], iz[ok]; d = np.hypot(ix * G - self.R - q[ok, 0], iz * G - self.R - q[ok, 1]); w = np.clip((11 - d) / 5, 0, 1) ** 2; np.add.at(num, (iz, ix), w * h[ok]); np.add.at(den, (iz, ix), w)
        a = np.clip(den, 0, 1); return T * (1 - a) + np.where(den > 0, num / np.maximum(den, 1e-6), 0) * a, out, unary_union([g.buffer(2.4, cap_style=2) for g, _, _ in bed])

    def facilities(self, E, infra, use, place, B, br, sp):
        """Where people work, learn, heal and travel: the mapped spot, and a door on the nearest street."""
        out = []; st = [e for e in E if e["c"] < 9 and not e["br"]]; tree = shapely.STRtree([e["g"] for e in st]); R = self.R
        def door(x, z, far):
            pt = Point(x, z); i = tree.nearest(pt); e = st[i]; g = e["g"]
            if g.distance(pt) > far: return None
            s = min(max(g.project(pt), 0.4), g.length - 0.4) if g.length > 1 else 0; a, b = g.interpolate(max(0, s - .4)), g.interpolate(min(g.length, s + .4)); dv = np.array([b.x - a.x, b.y - a.y]); dv /= max(np.hypot(*dv), 1e-6); nr = np.array([-dv[1], dv[0]]); c = g.interpolate(s)
            if (x - c.x) * nr[0] + (z - c.y) * nr[1] < 0: nr = -nr
            q = (c.x + nr[0] * (e["w"] / 2 + 1.0), c.y + nr[1] * (e["w"] / 2 + 1.0))
            if max(abs(q[0]), abs(q[1])) > R - 12: return None
            return [round(q[0], 2), round(float(self.at(self.T, *q)), 2), round(q[1], 2)], round(math.atan2(-nr[0], -nr[1]), 3)
        def add(x, z, t, n, guess=False):
            n = re.sub(r"\s+", " ", n or "").strip()
            if not guess:
                if n and (not n.isascii() or len(n) > 44 or re.search(PRIVATE if t != "hotel" else r"(?i)permanently|closed|\bnear\b|oyo|flat|apartment", n)): n = "" if t in ("rail", "metro", "bus", "airport") else None
                if n is None or (not n and t in ("school", "college", "hospital", "govt")): return False
            same = [q for q in out if q["t"] == t]
            if max(abs(x), abs(z)) > R - 30 or len(same) >= MOST.get(t, 10): return False
            for q in same:
                if math.hypot(x - q["c"][0], z - q["c"][1]) < APART.get(t, 60 if t in NAMED else 26) or (n and q["n"] == n):
                    if n and not q["n"]: q["n"] = n
                    return False
            d = door(x, z, 320 if t in ("rail", "airport", "metro") else 130)
            if not d or any(math.hypot(d[0][0] - q["p"][0], d[0][2] - q["p"][2]) < 7 for q in out): return False
            f = {"t": t, "n": n, "p": d[0], "yaw": d[1], "c": [round(x, 1), round(z, 1)]}
            if guess: f["guess"] = 1
            out.append(f); return True
        for r in infra:
            t = FAC_INFRA.get(r["class"]) or ("airport" if r["subtype"] == "airport" and r["class"].endswith("airport") and self.c.get("airport") else None)
            if t: q = r["g"].centroid; add(q.x, q.y, t, r["en"])
        if self.c.get("airport") and not any(q["t"] == "airport" for q in out): add(0, 0, "airport", self.c["name"]) or add(*sp, "airport", self.c["name"])
        for r in sorted(use, key=lambda r: -r["g"].area):
            t = FAC_USE.get(r["class"])
            if t: q = r["g"].centroid; add(q.x, q.y, t, r["en"])
        def sells(r):
            c = r.get("basic_category"); n = r["en"]
            if c in SHOPS:
                if re.search(NOSHOP, n): return None
                for t, x in SAYS:
                    if re.search("(?i)" + x, n) and not (t == "cinema" and c not in ("shopping", "shopping_mall")): return t
                t = SELLS.get((r.get("taxonomy") or {}).get("primary")); return t or (FAC_PLACE.get(c) if c != "shopping" else None)
            return None if re.search(r"(?i)driving school|gas agency", r["en"]) or c == "bank_or_credit_union" and re.search("(?i)financ|loan|fincorp", r["en"]) else FAC_PLACE.get(c)
        rank = lambda r: -(r.get("confidence") or 0) + math.hypot(r["g"].x - sp[0], r["g"].y - sp[1]) / 2500      # well-known ones first, the middle of town before the edge
        for r in sorted(place, key=rank):
            t = sells(r)
            if t and (r.get("confidence") or 0) > .45 and r.get("operating_status") not in ("permanently_closed",): add(r["g"].x, r["g"].y, t, r["en"])
        # a town with no mapped hospital still has one: pick a big house near the start and say it is a guess
        near = sorted((b for b in B if b["g"].area > 60 and b["s"] in (0, 7)), key=lambda b: abs(math.hypot(b["c"][0] - sp[0], b["c"][1] - sp[1]) - 170))
        for t in NEED:
            if not any(q["t"] == t for q in out):
                for b in near[:400]:
                    if add(*b["c"], t, "", True): break
        return out

    def landmarks(self, bld, infra, use, land):
        """Real positions and sizes for buildings that get their own model."""
        out = []
        def add(t, la, lo, yaw=0., clear=0., **k): x, z = self.xy(la, lo); out.append({"type": t, "p": [round(x, 2), None, round(z, 2)], "yaw": yaw, "clear": clear, **k})
        def rect(r):
            g = r["g"].minimum_rotated_rectangle; p = np.asarray(g.exterior.coords); a, b = p[1] - p[0], p[2] - p[1]; la, lb = np.hypot(*a), np.hypot(*b); l = a if la > lb else b
            return g.centroid, max(la, lb), min(la, lb), math.atan2(-l[1], l[0])
        seen = set()
        for r in bld:
            n = r["en"]; k = self.k
            if k == "madurai" and re.search("Tower|Gopuram", n) and r["g"].geom_type == "Polygon" and self.box.contains(r["g"]):
                c, w, d, a = rect(r); key = (round(c.x), round(c.y))
                if key in seen or n.startswith("Raya"): continue
                seen.add(key); h = float(r.get("height") or 0) or (46 if w > 24 else 18)
                if abs(c.x) < 260 and abs(c.y) < 260: out.append({"type": "gopuram", "p": [c.x, None, c.y], "yaw": a, "clear": 4 + d * .3, "w": w, "d": d, "h": h, "tiers": 9 if h > 40 else (7 if h > 25 else 5), "name": n})
        k = self.k
        if k == "madurai": add("temple_wall", 9.91952, 78.11936, 0, 0, w=258, d=222, name="Meenakshi Amman Temple")
        if k == "chennai":
            add("gopuram", 13.03370, 80.27040, math.pi / 2, 14, w=22, d=14, h=37, tiers=7, name="Kapaleeshwarar Temple"); add("gopuram", 13.03374, 80.26935, math.pi / 2, 9, w=12, d=8, h=18, tiers=5, name="")
            add("lighthouse_tri", 13.0397, 80.27942, 0, 12, h=45.7, name="Chennai Lighthouse"); add("cathedral", 13.03356, 80.27785, math.pi / 2, 26, h=47, name="San Thome Basilica")
        if k == "kanyakumari": add("vivekananda", 8.07840, 77.55525, 0, 60, name="Vivekananda Rock Memorial"); add("thiruvalluvar", 8.07775, 77.5540, 0, 26, h=40.6, name="Thiruvalluvar Statue"); add("gandhi", 8.07879, 77.54995, 0, 20, name="Gandhi Memorial Mandapam")
        if k == "jatayu": add("jatayu", 8.86595, 76.8672, 0, 45, name="Jatayu Sculpture")
        if k == "munnar": add("church", 10.08794, 77.05974, .6, 16, name="Mount Carmel Basilica"); add("tea_factory", 10.09425, 77.05048, .4, 26, name="Tea Museum")
        if k == "alappuzha":
            for i, (la, lo, y) in enumerate([(9.50070, 76.3520, 1.5), (9.5010, 76.3532, 1.7), (9.5003, 76.3541, 1.2)]): add("houseboat", la, lo, y, 0, name="")
            add("bus_stand", 9.50007, 76.34687, 0, 0, name="KSRTC Bus Stand")
        if k == "hampi": add("gopuram", 15.33512, 76.45965, math.pi / 2, 17, w=26, d=17, h=50, tiers=9, stone=1, name="Virupaksha Temple"); add("gopuram", 15.33516, 76.45905, math.pi / 2, 9, w=14, d=9, h=16, tiers=3, stone=1, name=""); add("chariot", 15.34229, 76.47560, 0, 40, name="Stone Chariot, Vittala Temple"); add("lotus", 15.32028, 76.47139, 0, 16, name="Lotus Mahal")
        if k == "mysuru": add("palace", 12.30522, 76.65440, math.pi / 2, 88, name="Mysore Palace")
        if k == "hyderabad": add("charminar", 17.3616, 78.47464, 0, 22, h=48.7, name="Charminar"); add("mosque", 17.36039, 78.47319, 0, 40, name="Mecca Masjid")
        if k == "visakhapatnam": add("submarine", 17.71725, 83.33010, -.75, 45, name="INS Kursura Submarine Museum")
        if k == "jaipur": add("hawa", 26.92392, 75.82672, math.pi / 2, 20, name="Hawa Mahal")
        if k == "varanasi": add("shikhara", 25.31085, 83.01065, math.pi, 15, h=26, gold=1, name="Kashi Vishwanath Temple"); add("shikhara", 25.30705, 83.01020, math.pi / 2, 8, h=15, name="")
        g = math.pi / 2      # gate towers face a temple's street: yaw 0 looks north-south, a quarter turn east-west
        if k == "kanyakumari": add("lighthouse", 8.08135, 77.54697, 0, 9, h=30.5, name="Kanyakumari Lighthouse"); add("gopuram", 8.08075, 77.55099, 0, 9, w=11, d=8, h=14, tiers=3, name="Bhagavathy Amman Temple")
        if k == "rameswaram": add("gopuram", 9.28807, 79.31885, g, 17, w=32, d=20, h=38.4, tiers=9, name="Ramanathaswamy Temple"); add("gopuram", 9.28807, 79.31600, g, 14, w=22, d=14, h=24, tiers=5, name="")
        if k == "thanjavur": add("gopuram", 10.78259, 79.13115, 0, 26, w=30, d=30, h=63, tiers=13, stone=1, name="Brihadeeswara Temple"); add("gopuram", 10.78285, 79.13290, g, 15, w=24, d=15, h=20, tiers=3, stone=1, name="")
        if k == "mahabalipuram": add("gopuram", 12.61648, 80.19930, 0, 13, w=11, d=11, h=18, tiers=6, stone=1, name="Shore Temple"); add("gopuram", 12.61650, 80.19908, 0, 8, w=6, d=6, h=9, tiers=4, stone=1, name=""); add("lighthouse", 12.61536, 80.19182, 0, 8, h=25.9, stone=1, name="Mahabalipuram Lighthouse"); add("gopuram", 12.60870, 80.18951, 0, 9, w=9, d=9, h=11, tiers=3, stone=1, name="Five Rathas")
        if k == "ooty": add("church", 11.41473, 76.70223, g, 24, name="St Stephen's Church")
        if k == "srirangam": add("gopuram", 10.85690, 78.68985, 0, 21, w=50, d=30, h=73, tiers=13, name="Rajagopuram, Srirangam"); add("gopuram", 10.86159, 78.68989, 0, 12, w=15, d=11, h=20, tiers=5, name="Ranganathaswamy Temple"); add("gopuram", 10.86234, 78.69105, g, 16, w=26, d=20, h=44, tiers=9, name="Vellai Gopuram"); add("gopuram", 10.86411, 78.68990, 0, 12, w=15, d=12, h=20, tiers=5, name="")
        if k == "puducherry": add("lighthouse", 11.93298, 79.83562, 0, 12, h=29, name="Old Lighthouse"); add("cathedral", 11.93307, 79.83015, g, 50, h=30, name="Immaculate Conception Cathedral")
        if k == "nagercoil": add("cathedral", 8.17482, 77.43861, g, 34, h=32, name="St Francis Xavier's Cathedral")
        if k == "kochi": add("cathedral", 9.96484, 76.24280, g, 32, h=36, name="Santa Cruz Basilica"); add("church", 9.96594, 76.24106, g, 28, name="St Francis Church")
        if k == "thiruvananthapuram": add("gopuram", 8.48276, 76.94442, g, 22, w=35, d=20, h=30.5, tiers=7, name="Padmanabhaswamy Temple")
        if k == "kozhikode": add("lighthouse", 11.25844, 75.76917, 0, 7, h=15, name="Calicut Lighthouse")
        if k == "bengaluru": add("vidhana", 12.97971, 77.59065, -g, 112, name="Vidhana Soudha")
        if k == "mangaluru": add("church", 12.86741, 74.84434, -g, 30, name="Milagres Church")
        if k == "warangal": [add("thorana", 17.95620 + a, 79.61560 + b, y, 9, name="Kakatiya Kala Thoranam" if a > 0 else "") for a, b, y in ((.00066, 0, 0), (-.00066, 0, 0), (0, .00069, g), (0, -.00069, g))]
        if k == "tirupati": add("gopuram", 13.62980, 79.41870, g, 15, w=26, d=17, h=50, tiers=7, name="Govindaraja Swamy Temple")
        if k == "suchindram": add("gopuram", 8.15553, 77.46640, g, 17, w=26, d=17, h=40.8, tiers=7, name="Thanumalayan Temple, Suchindram")
        if k == "agra": add("taj", 27.17501, 78.04209, 0, 62, name="Taj Mahal")
        if k == "delhi": add("india_gate", 28.61291, 77.22951, g, 24, name="India Gate")
        if k == "mumbai": add("gateway", 18.92196, 72.83456, .66, 22, name="Gateway of India")
        out = [l for l in out if abs(l["p"][0]) < self.R - 20 and abs(l["p"][2]) < self.R - 20]
        return out

    def preview(self, out, road, wk, path, W, bu, pl, L, LM, sp):
        s = 1000 / (2 * self.R); im = Image.new("RGB", (1000, 1000)); C = np.array([[176, 156, 128], [138, 158, 92], [74, 108, 58], [96, 146, 66], [150, 170, 90], [226, 208, 164], [150, 142, 132], [180, 176, 170], [70, 110, 120], [110, 150, 80]], "u1")
        im = Image.fromarray(C[L]).resize((1000, 1000)); d = ImageDraw.Draw(im); f = lambda c: [((x + self.R) * s, (y + self.R) * s) for x, y in np.asarray(c)[:, :2]]
        for g, col in [(p, (62, 120, 150)) for p, _ in W] + [(p, (190, 180, 170)) for p in polys(wk)] + [(p, (170, 150, 120)) for p in polys(path)] + [(p, (70, 70, 74)) for p in polys(road)] + [(b, (214, 120, 88)) for b in bu]: d.polygon(f(g.exterior.coords), fill=col); [d.polygon(f(h.coords), fill=(150, 140, 120)) for h in (g.interiors if col == (70, 70, 74) else [])]
        for x, z, t, _ in pl: d.point(((x + self.R) * s, (z + self.R) * s), fill=(20, 90, 30))
        for l in LM: x, z = (l["p"][0] + self.R) * s, (l["p"][2] + self.R) * s; d.ellipse((x - 5, z - 5, x + 5, z + 5), fill=(255, 230, 0), outline=(0, 0, 0))
        x, z = (sp[0] + self.R) * s, (sp[1] + self.R) * s; d.ellipse((x - 4, z - 4, x + 4, z + 4), fill=(255, 0, 0)); im.save(out / f"{self.k}_map.png")


def go(a):
    try:
        c = CFG[a[0]]
        if c.get("auto"): import maker; c = maker.auto(c, Path(a[1]), a[0])
        return Bake(a[0], Path(a[1]), c).run(Path(a[2]))
    except Exception:
        import traceback
        return a[0] + " FAILED\n" + traceback.format_exc()[-900:]


if __name__ == "__main__":
    ks = sys.argv[3:] or list(CFG)
    Path(sys.argv[2]).mkdir(parents=True, exist_ok=True)
    with Pool(4) as p:
        for r in p.imap_unordered(go, [(k, sys.argv[1], sys.argv[2]) for k in ks]): print(r, flush=True)
    idx = {}
    for k, c in CFG.items():
        f = Path(sys.argv[2]) / f"{k}.place"
        if f.exists():
            b = f.read_bytes(); h = json.loads(b[8:8 + struct.unpack("<I", b[4:8])[0]]); idx[k] = {q: h[q] for q in ("name", "area", "state", "lat", "lon", "R", "kind")}
            if h.get("runways"): idx[k]["runways"] = [[q["a"], q["b"]] for q in h["runways"]]
            idx[k]["has"] = sorted({q["t"] for q in h.get("facilities", [])}); idx[k]["facts"] = h.get("facts", {})
    (Path(sys.argv[2]) / "index.json").write_text(json.dumps(idx, ensure_ascii=False, indent=1))
