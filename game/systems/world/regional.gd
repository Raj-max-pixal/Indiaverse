class_name Regional
## House fronts of each part of the country, on top of the plain modern front: verandas, gables, bay windows, arches, shutters, galleries, crests.
## Which house gets what follows from its number, so a street looks the same every time and two neighbours rarely match.
## Local space of a front: x along the wall, y up from the ground, z out to the street.
const WAY := {"Tamil Nadu": "tamil", "Kerala": "kerala", "Karnataka": "karnataka", "Telangana": "deccan", "Andhra Pradesh": "andhra", "Puducherry": "french", "Rajasthan": "rajput", "Maharashtra": "wada", "Delhi": "haveli", "Uttar Pradesh": "haveli"}
const TILE := Color(0.66, 0.33, 0.21)
const WOOD := Color(0.33, 0.20, 0.12)
const LIME := Color(0.93, 0.91, 0.85)
const GAY := [Color(0.80, 0.22, 0.20), Color(0.16, 0.42, 0.62), Color(0.88, 0.62, 0.16), Color(0.20, 0.50, 0.34), Color(0.62, 0.26, 0.46), Color(0.90, 0.88, 0.82)]
var b: MeshBuilder      # seen from far
var d: MeshBuilder      # seen from near
var L: float; var h: float; var bays: int; var bw: float; var sd: int; var col: Color; var trim: Color; var shop: bool; var fl: int; var door: int

static func dress(cb: ChunkBuilder, L_: float, h_: float, shop_: bool, bays_: int, bw_: float, sd_: int, col_: Color, trim_: Color, flat: bool) -> void:
	var way: String = WAY.get(cb.P.head.state, "haveli"); if L_ < 3.6: return
	var R := Regional.new(); R.b = cb.base; R.d = cb.detail; R.L = L_; R.h = h_; R.shop = shop_; R.bays = bays_; R.bw = bw_; R.sd = sd_; R.col = col_; R.trim = trim_; R.fl = int((h_ + 0.1) / ChunkBuilder.FH); R.door = int(bays_ * 0.5)
	if flat: R._crest(["rail", "block", "steps", "merlon", "wave", "plain"][{"tamil": [2, 1, 0, 4], "kerala": [0, 1, 0, 5], "karnataka": [0, 4, 1, 5], "deccan": [3, 4, 0, 1], "andhra": [1, 2, 0, 5], "french": [0, 0, 5, 0], "rajput": [3, 3, 4, 3], "wada": [5, 0, 1, 5], "haveli": [3, 1, 0, 4]}[way][(sd_ / 3) % 4]])
	R.call("_" + way, flat)

func _x(i: int) -> float: return -L / 2 + (i + 0.5) * bw
# --- parts ---------------------------------------------------------------------------------------
## The edge of the roof. It is the first thing one sees of a house against the sky.
func _crest(k: String) -> void:
	var y := h + 0.93; var c := trim if sd % 2 else col.lightened(0.18)
	match k:
		"rail":
			b.box("plaster", Vector3(0, y + 0.42, -0.04), Vector3(L, 0.08, 0.16), c, "ftdb"); var n := int(L / 0.42); for i in n + 1: d.box("plaster", Vector3(-L / 2 + i * L / n, y + 0.20, -0.04), Vector3(0.10, 0.40, 0.10), c, "fblr")
		"block":
			var n := maxi(2, int(L / 1.5)); for i in n: var x := -L / 2 + (i + 0.5) * L / n; b.box("plaster", Vector3(x - L / n / 2, y + 0.28, -0.04), Vector3(0.22, 0.56, 0.18), c, "fblrt"); for k2 in 3: d.box("concrete", Vector3(x, y + 0.08 + k2 * 0.18, -0.04), Vector3(L / n - 0.22, 0.05, 0.08), c.darkened(0.12), "fbt")
			for i in n * 3: d.box("concrete", Vector3(-L / 2 + (i + 0.5) * L / (n * 3), y + 0.26, -0.04), Vector3(0.05, 0.46, 0.07), c.darkened(0.12), "fblr")
		"steps":      # a stepped middle with a painted niche: the year or the family name stands there
			var w := minf(L * 0.46, 3.6); for i in 3: b.box("plaster", Vector3(0, y + 0.18 + i * 0.30, -0.05), Vector3(w * (1.0 - i * 0.30), 0.36, 0.22), c if i % 2 == 0 else GAY[sd % 6].lerp(c, 0.3), "fblrt")
			d.lathe("plaster", Vector3(0, y + 0.96, -0.05), [Vector2(0.10, 0), Vector2(0.15, 0.10), Vector2(0.07, 0.24), Vector2(0.10, 0.30), Vector2(0, 0.46)], 8, GAY[(sd + 2) % 6]); for s in [-1, 1]: d.lathe("plaster", Vector3(s * (L / 2 - 0.18), y, -0.05), [Vector2(0.14, 0), Vector2(0.16, 0.12), Vector2(0.06, 0.26), Vector2(0, 0.42)], 8, c)
		"merlon":
			var n := int(L / 0.62); for i in n: var x := -L / 2 + (i + 0.5) * L / n; b.box("plaster", Vector3(x, y + 0.17, -0.04), Vector3(0.40, 0.34, 0.16), c, "fblr"); _tip(Vector3(x, y + 0.34, -0.04), 0.40, 0.22, 0.16, c)
		"wave":
			var n := maxi(3, int(L / 1.1)); for i in n: var x := -L / 2 + (i + 0.5) * L / n; _fan(b, Vector3(x, y, 0.04), L / n * 0.5, 0.42, c, 7)
## A small roof-shaped tip on a merlon.
func _tip(p: Vector3, w: float, t: float, z: float, c: Color) -> void:
	for s in [1.0, -1.0]: b.quad("plaster", p + Vector3(-w / 2 * s, 0, z / 2 * s), p + Vector3(w / 2 * s, 0, z / 2 * s), p + Vector3(0.02 * s, t, z / 2 * s), p + Vector3(-0.02 * s, t, z / 2 * s), c)
	for s in [1.0, -1.0]: b.quad("plaster", p + Vector3(w / 2 * s, 0, z / 2 * s), p + Vector3(w / 2 * s, 0, -z / 2 * s), p + Vector3(0, t, -z / 2 * s), p + Vector3(0, t, z / 2 * s), c.darkened(0.08))
func _fan(m: MeshBuilder, p: Vector3, w: float, t: float, c: Color, n := 8, mat := "plaster") -> void:      # half an ellipse, seen from the street and from the roof
	for i in n:
		var a := PI * i / n; var e := PI * (i + 1) / n; var A := p + Vector3(cos(a) * w, sin(a) * t, 0); var E := p + Vector3(cos(e) * w, sin(e) * t, 0); m.quad(mat, p + Vector3(cos(e) * w, 0, 0), p + Vector3(cos(a) * w, 0, 0), A, E, c); m.quad(mat, p + Vector3(cos(a) * w, 0, -0.14), p + Vector3(cos(e) * w, 0, -0.14), E + Vector3(0, 0, -0.14), A + Vector3(0, 0, -0.14), c.darkened(0.08)); m.quad(mat, E, A, A + Vector3(0, 0, -0.14), E + Vector3(0, 0, -0.14), c.lightened(0.05))
## An arch of plaster or stone that stands out from the wall. cusp: small waves on its inner edge, as on old palaces.
func _arch(m: MeshBuilder, x: float, y: float, w: float, leg: float, rise: float, t: float, z: float, c: Color, cusp := 0, mat := "plaster", feet := true) -> void:
	var N := 10; var O := []; var I := []
	for i in N + 1: var a := PI * i / N; var cu := (0.07 * w * absf(sin(a * cusp))) if cusp > 0 else 0.0; O.append(Vector3(x + cos(a) * (w / 2 + t), y + leg + pow(sin(a), 0.85) * (rise + t), z)); I.append(Vector3(x + cos(a) * (w / 2 - cu), y + leg + sin(a) * (rise - cu), z))
	for i in N: m.quad(mat, I[i + 1], I[i], O[i], O[i + 1], c); m.quad(mat, O[i + 1], O[i], O[i] * Vector3(1, 1, 0), O[i + 1] * Vector3(1, 1, 0), c.lightened(0.06)); m.quad(mat, I[i], I[i + 1], I[i + 1] * Vector3(1, 1, 0), I[i] * Vector3(1, 1, 0), c.darkened(0.18))
	if feet: for s in [-1, 1]: m.box(mat, Vector3(x + s * (w / 2 + t / 2), y + leg / 2, z / 2), Vector3(t, leg, z), c, "flr")
## Sloping tiles that throw a shade over door or windows.
func _tiles(m: MeshBuilder, x: float, y: float, w: float, z: float, drop: float, c := TILE) -> void:
	m.quad("rooftile", Vector3(x - w / 2, y - drop, z), Vector3(x + w / 2, y - drop, z), Vector3(x + w / 2, y, 0.02), Vector3(x - w / 2, y, 0.02), Color(1, 0.92, 0.88) if c == TILE else c); m.quad("flat", Vector3(x + w / 2, y - drop - 0.05, z), Vector3(x - w / 2, y - drop - 0.05, z), Vector3(x - w / 2, y - 0.05, 0.02), Vector3(x + w / 2, y - 0.05, 0.02), WOOD * 1.2)
	m.box("wood", Vector3(x, y - drop - 0.03, z), Vector3(w, 0.07, 0.04), WOOD, "ftd"); for s in [-1.0, 1.0]: m.quad("flat", Vector3(x + s * w / 2, y - drop - 0.05, z), Vector3(x + s * w / 2, y - 0.05, 0.02), Vector3(x + s * w / 2, y, 0.02), Vector3(x + s * w / 2, y - drop, z), c.darkened(0.2)); m.quad("flat", Vector3(x + s * w / 2, y - 0.05, 0.02), Vector3(x + s * w / 2, y - drop - 0.05, z), Vector3(x + s * w / 2, y - drop, z), Vector3(x + s * w / 2, y, 0.02), c.darkened(0.2))
func _pillar(m: MeshBuilder, x: float, z: float, y: float, t: float, c: Color, kind: int) -> void:
	match kind:
		0: m.lathe("wood", Vector3(x, y, z), [Vector2(0.13, 0), Vector2(0.13, 0.16), Vector2(0.075, 0.24), Vector2(0.095, t * 0.45), Vector2(0.065, t * 0.80), Vector2(0.10, t * 0.86), Vector2(0.06, t * 0.90), Vector2(0.14, t)], 8, c)      # turned from teak
		1: m.lathe("plaster", Vector3(x, y, z), [Vector2(0.20, 0), Vector2(0.20, 0.14), Vector2(0.15, 0.20), Vector2(0.135, t * 0.84), Vector2(0.19, t * 0.90), Vector2(0.21, t)], 10, c)      # round, plastered
		_: m.box("granite", Vector3(x, y + 0.15, z), Vector3(0.34, 0.30, 0.34), c, "fblrt"); m.box("granite", Vector3(x, y + t / 2, z), Vector3(0.20, t, 0.20), c, "fblr"); m.box("granite", Vector3(x, y + t - 0.10, z), Vector3(0.36, 0.20, 0.30), c, "fblrd")
## The raised sitting place before the door, with pillars and a tiled roof: people sit and talk there in the evening.
func _veranda(kind: int, c: Color, z := 1.05) -> void:
	var y := 0.24; b.box("plaster", Vector3(0, y / 2 - 0.1, z / 2), Vector3(L - 0.1, y + 0.2, z), Color(0.50, 0.20, 0.14), "flrt"); _tiles(b, 0, 3.02, L + 0.3, z + 0.35, 0.62); var n := maxi(2, roundi(L / 1.9))
	for i in n + 1: var x := -L / 2 + 0.2 + i * (L - 0.4) / n; if absf(x - _x(door)) > 0.55: _pillar(d if kind == 0 else b, x, z - 0.16, y, 2.42 - y, c, kind)
	b.box("wood", Vector3(0, 2.46, z - 0.16), Vector3(L - 0.1, 0.10, 0.12), WOOD, "fbd"); d.box("plaster", Vector3(_x(door) + 1.35, y + 0.20, 0.30), Vector3(1.1, 0.40, 0.55), Color(0.50, 0.20, 0.14), "flrt")
func _bands(y: float, c1: Color, c2: Color) -> void: d.box("plaster", Vector3(0, y, 0.02), Vector3(L, 0.13, 0.05), c1, "f"); d.box("plaster", Vector3(0, y - 0.14, 0.02), Vector3(L, 0.08, 0.05), c2, "f")
func _each(f: Callable, from := 0) -> void: for k in range(maxi(from, 1 if shop else 0), fl): for i in bays: if k > 0 or i != door: f.call(_x(i), k * ChunkBuilder.FH, i, k)
func _shutter(x: float, y: float, c: Color) -> void:
	for s in [-1, 1]:
		d.box("wood", Vector3(x + s * 1.06, y + 1.66, 0.07), Vector3(0.56, 1.52, 0.06), c, "flrtd"); for k in 7: d.box("wood", Vector3(x + s * 1.06, y + 1.04 + k * 0.205, 0.105), Vector3(0.44, 0.11, 0.02), c.darkened(0.16), "ftd")
# --- one style for each part of the country ----------------------------------------------------------
func _tamil(flat: bool) -> void:
	var g: Color = GAY[sd % 6]
	if not shop and (not flat or sd % 5 < 2): _veranda([0, 0, 2, 1][sd % 4], WOOD if sd % 4 < 2 else (Color(0.72, 0.70, 0.66) if sd % 4 == 2 else trim))
	if flat and sd % 2 == 0: for f in range(1, fl + 1): _bands(f * ChunkBuilder.FH - 0.22, g, GAY[(sd + 3) % 6])
	if flat and sd % 5 == 3 and bw > 2.3: _each(func(x, y, _i, _k): _arch(d, x, y + 0.88, 1.50, 1.42, 0.22, 0.13, 0.10, trim), 1)      # flat arches over the windows, painted in another colour
	if flat and sd % 5 == 1 and L > 5.0 and fl >= 2: var x := -L / 2 + 0.55; for f in range(1 if shop else 0, fl): for k in 5: d.box("concrete", Vector3(x, f * 3.2 + 0.5 + k * 0.55, 0.05), Vector3(0.62, 0.36, 0.07), g.lerp(trim, 0.4) if k % 2 else trim, "flrtd")      # the staircase shows as a strip of blocks with holes
	if flat and sd % 7 == 2: d.box("tile", Vector3(0, 0.55, 0.03), Vector3(L, 1.1, 0.05), Color(0.62, 0.16, 0.14) if sd % 2 else Color(0.20, 0.36, 0.40), "ft") if not shop else null
func _kerala(flat: bool) -> void:
	if not shop and (not flat or sd % 5 < 3): _veranda(1 if sd % 3 == 0 else 0, LIME if sd % 3 == 0 else WOOD, 1.1)
	if flat and sd % 3 != 1: for f in range(2 if not shop else 1, fl + 1): _tiles(b, 0, f * ChunkBuilder.FH + 0.05, L + 0.5, 0.85, 0.42)
	if (sd / 2) % 2 == 0 and L > 5.5: _gable(0.0 if sd % 3 else (L * 0.22), h + (0.55 if flat else -0.35), minf(L * 0.55, 4.2), 5.0 if flat else 1.3)
	_each(func(x, y, i, k): if (sd + i + k) % 3 == 0: _shutter(x, y, WOOD * 1.35), 0)
## A tiled gable with carved wood in it: the face of a house in Kerala.
func _gable(x: float, y: float, w: float, deep := 1.3) -> void:
	var t := w * 0.46; var z := 0.95; var p := Vector3(x, y, z)
	for s in [-1.0, 1.0]: 
		var e := Vector3(x + s * (w / 2 + 0.35), y - 0.28, z + 0.25); var r := Vector3(x, y + t, z + 0.25); var back := Vector3(0, 0, -z - deep)
		if s > 0: b.quad("rooftile", e, e + back, r + back, r, Color(1, 0.92, 0.88)); b.quad("flat", r, r + back, e + back - Vector3(0, 0.06, 0), e - Vector3(0, 0.06, 0), WOOD)
		else: b.quad("rooftile", e + back, e, r, r + back, Color(1, 0.92, 0.88)); b.quad("flat", r + back, r, e - Vector3(0, 0.06, 0), e + back - Vector3(0, 0.06, 0), WOOD)
		var a := e + Vector3(0, 0.0, 0.01); var c := r + Vector3(0, 0.0, 0.01); var dn := Vector3(0, -0.20, 0)
		if s > 0: b.quad("wood", a + dn, a, c, c + dn, WOOD * 1.3)
		else: b.quad("wood", a, a + dn, c + dn, c, WOOD * 1.3)
	b.quad("wood", p + Vector3(-w / 2, 0, 0), p + Vector3(w / 2, 0, 0), p + Vector3(0, t - 0.05, 0), p + Vector3(0, t - 0.05, 0), WOOD * 1.1); for k in 7: var q := -w / 2 + (k + 1) * w / 8.0; var hh := (t - 0.1) * (1.0 - absf(q) / (w / 2)); if hh > 0.1: d.box("wood", p + Vector3(q, hh / 2, 0.03), Vector3(0.06, hh, 0.05), WOOD * 1.7, "flr")
	b.box("wood", p + Vector3(0, -0.05, -0.02), Vector3(w + 0.1, 0.16, 0.12), WOOD * 1.3, "ftd"); d.box("wood", p + Vector3(0, t * 0.36, 0.04), Vector3(w * 0.55, 0.06, 0.05), WOOD * 1.7, "ftd")
	for s in [-1, 1]: b.box("wood", p + Vector3(s * (w / 2 - 0.1), -0.45, -z / 2), Vector3(0.10, 0.10, z), WOOD, "lrtd"); b.quad("wood", p + Vector3(s * (w / 2 - 0.1) - 0.05, -1.1, -z), p + Vector3(s * (w / 2 - 0.1) + 0.05, -1.1, -z), p + Vector3(s * (w / 2 - 0.1) + 0.05, -0.1, 0), p + Vector3(s * (w / 2 - 0.1) - 0.05, -0.1, 0), WOOD)
func _karnataka(flat: bool) -> void:
	if not shop and (not flat or sd % 5 < 2): _veranda(2 if sd % 3 else 0, Color(0.60, 0.58, 0.56) if sd % 3 else WOOD)
	elif flat and not shop and sd % 5 == 2 and bw > 2.4: for i in bays: _arch(b, _x(i), 0.0, bw - 0.55, 1.75, 0.55, 0.22, 0.34, LIME)
	if flat and sd % 3 == 1 and bw > 2.3: _each(func(x, y, _i, _k): _arch(d, x, y + 0.92, 1.52, 1.30, 0.42, 0.11, 0.12, LIME), 1)
	if flat and sd % 4 == 0: for f in range(1, fl + 1): _bands(f * ChunkBuilder.FH - 0.2, Color(0.55, 0.20, 0.15), LIME)
	if flat and sd % 6 == 5: b.box("granite", Vector3(0, 0.5, 0.05), Vector3(L, 1.0, 0.12), Color(0.70, 0.68, 0.66), "ft") if not shop else null
func _deccan(flat: bool) -> void:
	if flat and sd % 3 != 0 and bw > 2.3: _each(func(x, y, _i, _k): _arch(d, x, y + 0.90, 1.50, 1.10, 0.72, 0.13, 0.12, LIME, 3 if sd % 2 else 0), 0 if sd % 4 == 1 else 1)
	if flat and sd % 6 == 1 and L > 7.0: for s in [-1, 1]: _turret(Vector3(s * (L / 2 - 0.35), h + 0.9, -0.3), 0.55, 2.3, LIME)
	if not shop and not flat: _veranda(2, Color(0.66, 0.64, 0.60))
	if flat and sd % 5 == 4: for f in range(2, fl + 1): _gallery(f * ChunkBuilder.FH - 3.2, WOOD * 1.4)
func _andhra(flat: bool) -> void:
	_tamil(flat); if flat and sd % 4 == 3 and not shop: for i in bays: _arch(b, _x(i), 0.0, bw - 0.5, 1.85, 0.45, 0.20, 0.28, LIME)
## French quarter: smooth mustard walls, white pilasters and cornices, tall louvred shutters.
func _french(flat: bool) -> void:
	if flat: for i in bays + 1: b.box("plaster", Vector3(-L / 2 + 0.12 + i * (L - 0.24) / bays, h / 2 + (1.6 if shop else 0.0), 0.06), Vector3(0.24, h - (3.2 if shop else 0.0), 0.12), Color(0.95, 0.94, 0.90), "flr")
	if flat: for f in range(1, fl + 1): b.box("plaster", Vector3(0, f * ChunkBuilder.FH - 0.02, 0.14), Vector3(L + 0.2, 0.22, 0.28), Color(0.95, 0.94, 0.90), "flrtd")
	var c: Color = [Color(0.16, 0.34, 0.42), Color(0.90, 0.90, 0.88), Color(0.22, 0.36, 0.24), Color(0.40, 0.24, 0.16)][sd % 4]; _each(func(x, y, _i, _k): _shutter(x, y, c); _arch(d, x, y + 0.9, 1.5, 1.44, 0.26, 0.10, 0.10, Color(0.95, 0.94, 0.90)))
	if not shop: _arch(b, _x(door), 0.0, 1.5, 2.15, 0.55, 0.20, 0.22, Color(0.95, 0.94, 0.90))
## Rajasthan: bay windows with small domes, cusped arches, a row of merlons, white lines painted on red walls.
func _rajput(flat: bool) -> void:
	var W := Color(0.96, 0.92, 0.86); if flat and bw > 2.2: _each(func(x, y, i, k): 
		if k > 0 and (i + sd) % 3 == 0: _jharokha(x, y, W if sd % 3 else col.lightened(0.1))
		else: _arch(d, x, y + 0.86, 1.46, 1.20, 0.50, 0.12, 0.10, W, 4))
	if not shop: _arch(b, _x(door), 0.0, 1.55, 1.75, 0.72, 0.26, 0.24, W, 5)
	if flat: for f in range(1, fl + 1): _bands(f * ChunkBuilder.FH - 0.18, W, col.darkened(0.2)); if f == fl: for i in int(L / 0.7): _fan(d, Vector3(-L / 2 + 0.35 + i * L / int(L / 0.7), f * 3.2 - 0.62, 0.05), 0.22, 0.26, W, 5)
	if flat and sd % 4 == 1 and L > 6.0: _chhatri(Vector3(0, h + 0.92, -0.9), 1.0, W if sd % 2 else col)
func _jharokha(x: float, y: float, c: Color) -> void:
	var z := 0.95; var w := 1.75; b.box("plaster", Vector3(x, y + 0.42, z / 2), Vector3(w, 0.72, z), c, "flrtd"); for k in 3: d.box("plaster", Vector3(x, y - 0.02 - k * 0.16, (z - 0.24 * (k + 1)) / 2), Vector3(w - 0.3 * (k + 1), 0.16, z - 0.24 * (k + 1)), c.darkened(0.06 * k), "flrd")
	for s in [-1, 0, 1]: if s != 0: b.box("plaster", Vector3(x + s * (w / 2 - 0.07), y + 1.45, z - 0.07), Vector3(0.12, 1.35, 0.12), c, "fblr"); b.box("plaster", Vector3(x + s * (w / 2 - 0.07), y + 1.45, 0.06), Vector3(0.12, 1.35, 0.12), c, "flr")
	for s in [-0.29, 0.29]: _arch_at(x + s * (w - 0.1), y + 0.80, w * 0.42, z - 0.02, c)
	b.box("plaster", Vector3(x, y + 2.16, z / 2 + 0.06), Vector3(w + 0.34, 0.09, z + 0.26), c, "flrtd"); b.lathe("plaster", Vector3(x, y + 2.20, z / 2), [Vector2(0.62, 0), Vector2(0.66, 0.14), Vector2(0.58, 0.36), Vector2(0.34, 0.56), Vector2(0.08, 0.66), Vector2(0.10, 0.70), Vector2(0, 0.92)], 12, c.lightened(0.05))
	d.box("flat", Vector3(x, y + 1.45, 0.03), Vector3(w - 0.2, 1.3, 0.02), Color(0.10, 0.07, 0.06), "f")
func _arch_at(x: float, y: float, w: float, z: float, c: Color) -> void:      # small cusped arch, free in front of a bay
	for i in 8: var a := PI * i / 8.0; var e := PI * (i + 1) / 8.0; var A := Vector3(x + cos(a) * w / 2, y + 0.75 + sin(a) * 0.36, z); var E := Vector3(x + cos(e) * w / 2, y + 0.75 + sin(e) * 0.36, z); d.quad("plaster", E, A, Vector3(A.x, y + 1.36, z), Vector3(E.x, y + 1.36, z), c)
	d.box("plaster", Vector3(x, y + 0.02, z), Vector3(w, 0.05, 0.05), c, "ft")
## Four or six pillars and a dome.
func _chhatri(p: Vector3, r: float, c: Color) -> void:
	b.box("plaster", p + Vector3(0, 0.08, 0), Vector3(r * 2.1, 0.16, r * 2.1), c, "fblrt"); for x in [-1, 1]: for z in [-1, 1]: b.box("plaster", p + Vector3(x * r * 0.8, 0.95, z * r * 0.8), Vector3(0.16, 1.6, 0.16), c, "fblr")
	b.box("plaster", p + Vector3(0, 1.80, 0), Vector3(r * 2.4, 0.12, r * 2.4), c, "fblrtd"); b.lathe("plaster", p + Vector3(0, 1.86, 0), [Vector2(r * 0.88, 0), Vector2(r * 0.95, 0.18), Vector2(r * 0.86, 0.50), Vector2(r * 0.52, 0.84), Vector2(0.10, 1.0), Vector2(0.13, 1.06), Vector2(0, 1.38)], 14, c.lightened(0.05))
func _turret(p: Vector3, r: float, t: float, c: Color) -> void: b.lathe("plaster", p, [Vector2(r * 0.72, 0), Vector2(r * 0.62, 0.2), Vector2(r * 0.56, t * 0.66), Vector2(r * 0.92, t * 0.70), Vector2(r * 0.92, t * 0.76), Vector2(r * 0.58, t * 0.78), Vector2(r * 0.70, t * 0.86), Vector2(r * 0.44, t * 0.98), Vector2(0.05, t * 1.06), Vector2(0, t * 1.2)], 10, c)
## An open wooden walk along the whole floor, as in the old tenements of Mumbai.
func _gallery(y: float, c: Color) -> void:
	b.box("wood", Vector3(0, y + 0.0, 0.55), Vector3(L, 0.14, 1.1), c.darkened(0.2), "flrtd"); b.box("wood", Vector3(0, y + 0.98, 1.05), Vector3(L, 0.07, 0.07), c, "fbtd"); var n := maxi(2, roundi(L / 1.7)); for i in n + 1: var x := -L / 2 + 0.08 + i * (L - 0.16) / n; b.box("wood", Vector3(x, y + 1.42, 1.04), Vector3(0.12, 2.8, 0.12), c, "fblr"); if i < n: d.quad("wood", Vector3(x + 0.05, y + 2.80, 1.04), Vector3(x + 0.55, y + 2.80, 1.04), Vector3(x + 0.06, y + 2.30, 1.04), Vector3(x + 0.05, y + 2.30, 1.04), c); 
	var k := int(L / 0.24); for i in k: d.box("wood", Vector3(-L / 2 + (i + 0.5) * L / k, y + 0.52, 1.05), Vector3(0.05, 0.90, 0.03), c, "fblr")
func _wada(flat: bool) -> void:
	if flat and sd % 3 != 1: for f in range(1, fl): _gallery(f * ChunkBuilder.FH, [WOOD * 1.5, Color(0.22, 0.36, 0.30), Color(0.46, 0.26, 0.16)][sd % 3])
	if flat and sd % 3 != 1: _tiles(b, 0, h + 0.15, L + 0.4, 1.35, 0.45)
	if not flat and not shop: _veranda(0, WOOD)
	if flat and sd % 3 == 1: for i in bays + 1: b.box("plaster", Vector3(-L / 2 + 0.14 + i * (L - 0.28) / bays, h / 2 + (1.6 if shop else 0.0), 0.05), Vector3(0.28, h - (3.2 if shop else 0.0), 0.10), trim, "flr")
func _haveli(flat: bool) -> void:
	var c := Color(0.82, 0.60, 0.46) if sd % 3 == 0 else LIME; if flat and bw > 2.2 and sd % 3 != 2: _each(func(x, y, i, k): 
		if k > 0 and sd % 4 == 1 and i % 2 == 0: _jharokha(x, y, c)
		else: _arch(d, x, y + 0.90, 1.48, 1.16, 0.56, 0.12, 0.10, c, 4 if sd % 2 else 0))
	if not shop: _arch(b, _x(door), 0.0, 1.5, 1.80, 0.70, 0.24, 0.24, c, 5 if sd % 2 else 0)
	if flat and sd % 5 == 2: for f in range(1, fl): _gallery(f * ChunkBuilder.FH, Color(0.30, 0.38, 0.34))
	if flat and sd % 8 == 1 and L > 6.0: _chhatri(Vector3(L * 0.25, h + 0.92, -0.9), 0.9, c)
	if not flat and not shop: _veranda(1, LIME)
