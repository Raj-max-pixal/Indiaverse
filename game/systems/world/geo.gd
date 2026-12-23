class_name Geo
## The big map of India: borders, every named town and village, stations and airports. Baked by tools/places/build_india.py.
## Positions are kilometres on a web-mercator sheet, x east and y south, from 22 N 80 E.
const FILE := "res://places/india/india.map"
const K := 6378.137
const CELL := 40.0
const HUB := ["airport", "rail", "metro", "bus"]
static var _s: Dictionary = {}
static var states: Array = []
static var names: PackedStringArray
static var hubs: PackedStringArray
static var districts: PackedStringArray
static var pv: PackedVector2Array; static var pk: PackedByteArray; static var ps: PackedByteArray; static var po: PackedInt32Array; static var pc: PackedInt32Array
static var hv: PackedVector2Array; static var hk: PackedByteArray; static var ho: PackedInt32Array; static var hc: PackedInt32Array
static var state_lines: PackedVector2Array; static var district_lines: PackedVector2Array
static var _grid: PackedByteArray; static var _dstate: PackedByteArray
static var _low := ""; static var _off: PackedInt32Array
static var detail: Dictionary = {}

static func ready() -> bool: return not states.is_empty() or _open()
static func _open() -> bool:
	var f := FileAccess.open(FILE, FileAccess.READ); if f == null or f.get_buffer(4).get_string_from_ascii() != "IVM1": push_error("India map missing"); return false
	var h: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8()); var base := f.get_position()
	var raw := func(k: String) -> PackedByteArray: var q: Array = h.sec[k]; f.seek(base + int(q[0])); return f.get_buffer(int(q[1])).decompress(int(q[2]), FileAccess.COMPRESSION_DEFLATE)
	pv = raw.call("pv").to_vector2_array(); pk = raw.call("pk"); ps = raw.call("ps"); po = raw.call("po").to_int32_array(); pc = raw.call("pc").to_int32_array(); names = raw.call("pn").get_string_from_utf8().split("\n")
	hv = raw.call("hv").to_vector2_array(); hk = raw.call("hk"); ho = raw.call("ho").to_int32_array(); hc = raw.call("hc").to_int32_array(); hubs = raw.call("hn").get_string_from_utf8().split("\n"); districts = raw.call("cn").get_string_from_utf8().split("\n")
	state_lines = raw.call("sv").to_vector2_array(); district_lines = raw.call("dv").to_vector2_array(); _grid = raw.call("grid"); _dstate = raw.call("dstate"); states = h.states
	detail = JSON.parse_string(FileAccess.get_file_as_string("res://places/india/districts.json")); return true
static func _my(la: float) -> float: return -K * asinh(tan(deg_to_rad(la)))
static func km(la: float, lo: float) -> Vector2: return Vector2(K * deg_to_rad(lo - 80.0), _my(la) - _my(22.0))
static func latlon(p: Vector2) -> Vector2: return Vector2(rad_to_deg(atan(sinh(-(p.y + _my(22.0)) / K))), 80.0 + rad_to_deg(p.x / K))
## Real metres covered by one map kilometre at this latitude.
static func scale(la: float) -> float: return 1000.0 * cos(deg_to_rad(la))
static func dist(a: Vector2, b: Vector2) -> float:      # km between two lat, lon points
	var x := deg_to_rad(b.y - a.y) * cos(deg_to_rad((a.x + b.x) / 2)); return 6371.0 * Vector2(x, deg_to_rad(b.x - a.x)).length()
## [state, district] under a map point, empty strings outside India.
static func region(p: Vector2) -> Array:
	var i := floori((p.x + 1700.0) / 4.25); var j := floori((p.y + 1900.0) / 4.75); if i < 0 or j < 0 or i >= 800 or j >= 800: return ["", ""]
	var d := _grid.decode_u16((j * 800 + i) * 2); if d >= _dstate.size() or _dstate[d] >= states.size(): return ["", ""]
	return [states[_dstate[d]], districts[d]]
static func _cell(p: Vector2) -> Vector2i: return Vector2i(clampi(floori((p.x + 1720) / CELL), 0, 85), clampi(floori((p.y + 1920) / CELL), 0, 95))
## Calls f(index) for every town (or hub) in a rectangle, big ones first inside each cell. f returns false to skip the rest of a cell.
static func each(lo: Vector2, hi: Vector2, hub: bool, f: Callable) -> void:
	var a := _cell(lo); var b := _cell(hi); var o := ho if hub else po; var c := hc if hub else pc
	for y in range(a.y, b.y + 1): for x in range(a.x, b.x + 1): for q in range(c[y * 86 + x], c[y * 86 + x + 1]): if not f.call(o[q]): break
## The nearest named place: [index, distance in map km].
static func nearest_town(p: Vector2, reach := 25.0) -> Array:
	var best := [-1, INF]; each(p - Vector2.ONE * reach, p + Vector2.ONE * reach, false, func(i): return _closer(i, p, best)); return best
static func _closer(i: int, p: Vector2, best: Array) -> bool:
	var d := pv[i].distance_to(p); if d < best[1]: best[0] = i; best[1] = d
	return true
## Finds towns, villages, stations and airports by name. Returns [name, note, position].
static func search(q: String, most := 24) -> Array:
	q = q.strip_edges().to_lower(); if q.length() < 2 or not ready(): return []
	if _low == "": _low = "\n" + "\n".join(names).to_lower() + "\n"; _off.resize(names.size()); var n := 0; for i in names.size(): _off[i] = n; n += names[i].length() + 1
	var out := []; var got := {}
	for mark in ["\n%s\n" % q, "\n" + q]:
		var at := _low.find(mark); var guard := 0
		while at >= 0 and out.size() < most and guard < 400:
			guard += 1; var i := _off.bsearch(at); if not got.has(i) and i < names.size(): got[i] = true; var r := region(pv[i]); out.append([names[i], "%s, %s" % [r[1], r[0]] if r[0] != "" else ["City", "Town", "Village", "Hamlet"][pk[i]], pv[i]])
			at = _low.find(mark, at + 1)
	for i in hubs.size(): if out.size() < most + 12 and hubs[i].to_lower().contains(q): out.append([hubs[i], ["Airport", "Railway station", "Metro station", "Bus station"][hk[i]], hv[i]])
	return out
