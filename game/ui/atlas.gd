class_name Atlas extends RefCounted
## India in lists: states, their capital, the places that are built, districts, and what there is to visit in each place.
const SOUTH := ["Tamil Nadu", "Kerala", "Karnataka", "Andhra Pradesh", "Telangana", "Puducherry"]
const CAPITAL := {"Tamil Nadu": "Chennai", "Kerala": "Thiruvananthapuram", "Karnataka": "Bengaluru", "Andhra Pradesh": "Amaravati", "Telangana": "Hyderabad", "Puducherry": "Puducherry", "Maharashtra": "Mumbai", "Goa": "Panaji", "Gujarat": "Gandhinagar", "Rajasthan": "Jaipur", "Madhya Pradesh": "Bhopal", "Chhattisgarh": "Raipur", "Odisha": "Bhubaneswar", "West Bengal": "Kolkata", "Bihar": "Patna", "Jharkhand": "Ranchi", "Uttar Pradesh": "Lucknow", "Uttarakhand": "Dehradun", "Haryana": "Chandigarh", "Punjab": "Chandigarh", "Chandigarh": "Chandigarh", "Himachal Pradesh": "Shimla", "Delhi": "New Delhi", "Assam": "Dispur", "Meghalaya": "Shillong", "Manipur": "Imphal", "Mizoram": "Aizawl", "Nagaland": "Kohima", "Tripura": "Agartala", "Arunachal Pradesh": "Itanagar", "Sikkim": "Gangtok", "Ladakh": "Leh", "Jammu and Kashmir": "Srinagar", "Lakshadweep": "Kavaratti", "Andaman and Nicobar Islands": "Port Blair", "Dadra and Nagar Haveli and Daman and Diu": "Daman"}
## Order and heading of what a place offers.
const GROUPS := [["Sights", []], ["Travel", ["airport", "rail", "metro", "bus"]], ["Malls and cinemas", ["mall", "cinema", "club"]], ["Schools and colleges", ["college", "school", "library"]], ["Hospitals", ["hospital", "pharmacy"]], ["Food", ["food", "bakery"]], ["Markets", ["market", "grocery"]], ["Shops", ["clothes", "shoes", "jewel", "mobile", "electric", "books", "gift", "flower", "access", "sports", "salon", "gun"]], ["Hotels", ["hotel"]], ["Banks", ["bank"]], ["Offices and public", ["office", "govt", "police", "fire", "radio", "gym", "fuel"]]]
static var _mid := {}      # state -> [middle in map km, half size]
static var _dis := {}      # state -> {district: middle}
static func _ready_() -> void:
	if not _mid.is_empty() or not Geo.ready(): return
	var sum := {}; var ds := {}
	for j in range(0, 800, 3):
		for i in range(0, 800, 3):
			var d := Geo._grid.decode_u16((j * 800 + i) * 2); if d >= Geo._dstate.size() or Geo._dstate[d] >= Geo.states.size(): continue
			if not ds.has(d): ds[d] = [Vector2.ZERO, 0, Vector2(1e9, 1e9), Vector2(-1e9, -1e9)]
			var p := Vector2(i * 4.25 - 1700.0, j * 4.75 - 1900.0); var q: Array = ds[d]; q[0] += p; q[1] += 1; q[2] = q[2].min(p); q[3] = q[3].max(p)
	for d in ds:
		var s: String = Geo.states[Geo._dstate[d]]; var q: Array = ds[d]; if not _dis.has(s): _dis[s] = {}; sum[s] = [Vector2.ZERO, 0, Vector2(1e9, 1e9), Vector2(-1e9, -1e9)]
		if Geo.districts[d] != "": _dis[s][Geo.districts[d]] = q[0] / q[1]
		var t: Array = sum[s]; t[0] += q[0]; t[1] += q[1]; t[2] = t[2].min(q[2]); t[3] = t[3].max(q[3])
	for s in sum: _mid[s] = [sum[s][0] / sum[s][1], (sum[s][3] - sum[s][2]) / 2, (sum[s][3] + sum[s][2]) / 2]
static func states() -> Array:
	_ready_(); var o := _mid.keys(); o.sort(); return SOUTH.filter(func(s): return s in o) + o.filter(func(s): return not s in SOUTH)
static func middle(s: String) -> Array: _ready_(); return _mid.get(s, [Vector2.ZERO, Vector2.ONE * 400, Vector2.ZERO])
static func districts(s: String) -> Dictionary: _ready_(); return _dis.get(s, {})
static func built(s: String) -> Array:      # cities first, then by number of houses
	var o := Place.index().keys().filter(func(id): return Place.index()[id].state == s); var w := func(id): var e: Dictionary = Place.index()[id]; return (1e6 if e.kind == "city" else 0.0) + float(e.get("facts", {}).get("buildings", 0))
	o.sort_custom(func(a, b): return w.call(a) > w.call(b)); return o
static func capital(s: String) -> Array:      # [name, place id or "", position in map km]
	var n: String = CAPITAL.get(s, ""); if n == "": return []
	for id in built(s): if Place.index()[id].name == n or s == "Delhi": return [n, id, Geo.km(Place.index()[id].lat, Place.index()[id].lon)]
	for q in Geo.search(n, 12): if q[0] == n and (q[1].contains(s) or s in ["Haryana", "Punjab"]): return [n, "", q[2]]
	return [n, "", middle(s)[0]]
## The largest town of a district: [name, position].
static func main_town(s: String, d: String) -> Array:
	var c: Vector2 = districts(s).get(d, Vector2.ZERO); var best := [d, c]; var got := [9, 1e9]
	Geo.each(c - Vector2.ONE * 90, c + Vector2.ONE * 90, false, func(i: int) -> bool:
		var k := Geo.pk[i]; if k > got[0]: return true
		var r := Geo.region(Geo.pv[i]); if r[0] != s or r[1] != d: return true
		var x: float = Geo.pv[i].distance_to(c) - (1000.0 if Geo.names[i].to_lower().left(5) == d.to_lower().left(5) else 0.0); if k < got[0] or x < got[1]: got[0] = k; got[1] = x; best[0] = Geo.names[i]; best[1] = Geo.pv[i]
		return true)
	return best
static var _heads := {}
## What a place has to visit: [[heading, [[name, kind, position], ...]], ...]. Reads only the first part of the file.
static func inside(id: String) -> Array:
	if not _heads.has(id):
		var h := {}; if World.P and World.P.id == id: h = World.P.head
		else:
			var f := FileAccess.open(Place.path_of(id, ".place"), FileAccess.READ); if f and f.get_buffer(4).get_string_from_ascii() == "IVP1": h = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
		var g := {}
		for l in h.get("landmarks", []):
			var n: String = l.get("name", l.get("n", "")); if n == "": continue
			if not g.has("Sights"): g["Sights"] = []
			g["Sights"].append([n, "sight", Vector3(l.p[0], 0, l.p[2])])
		for q in h.get("facilities", []):
			for G in GROUPS:
				if not q.t in G[1]: continue
				if not g.has(G[0]): g[G[0]] = []
				g[G[0]].append([q.n if q.get("n", "") != "" else Life.TITLE.get(q.t, q.t.capitalize()), q.t, Vector3(q.p[0], 0, q.p[2])]); break
		var o := []; for G in GROUPS: if g.has(G[0]): var L: Array = g[G[0]]; L.sort_custom(func(a, b): return a[0] < b[0]); o.append([G[0], L])
		_heads[id] = o
	return _heads[id]
static func latlon(id: String, p: Vector3) -> Vector2: var h: Dictionary = Place.index()[id]; return Vector2(h.lat - p.z / 110574.0, h.lon + p.x / (111320.0 * cos(deg_to_rad(h.lat))))
