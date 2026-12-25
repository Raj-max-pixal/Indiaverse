class_name Civic extends Identity
## What a town builds for everybody: toilets, drinking water, foot bridges, passages under the road, a parking house, a toll plaza, a highway restaurant,
## charging points, fire points, fountains, notice boards, route boards at the bus stops, drains, and building sites that grow into houses.
## The places are found once when a town is opened, from a seed made of its name, on free ground behind the footpath: never on the road, never before a door.
## Each thing is built only when the player comes near, and taken away again when he leaves.
# kind: [metres along the street, depth, how many in a city, a town, a village, least distance from the start, widest street class, range of sight]
const KINDS := {
	"parking": [20.0, 15.0, 1, 0, 0, 90.0, 6, 420.0], "dhaba": [15.0, 11.0, 1, 1, 1, 260.0, 4, 300.0], "toll": [5.0, 3.2, 1, 1, 0, 240.0, 3, 400.0], "bridge": [13.0, 1.7, 3, 1, 0, 60.0, 4, 380.0], "subway": [6.4, 2.2, 2, 0, 0, 50.0, 4, 200.0],
	"site": [11.0, 9.5, 3, 2, 1, 50.0, 6, 320.0], "ev": [9.0, 6.0, 2, 1, 0, 80.0, 5, 220.0], "fountain": [9.0, 9.0, 2, 1, 1, 35.0, 6, 220.0], "toilet": [5.4, 3.4, 4, 2, 1, 40.0, 6, 170.0],
	"news": [2.4, 1.3, 4, 2, 1, 14.0, 6, 110.0], "water": [1.6, 1.1, 6, 4, 2, 20.0, 6, 110.0], "barber": [2.4, 1.9, 3, 2, 1, 25.0, 6, 110.0], "cobbler": [1.9, 1.5, 3, 2, 1, 20.0, 6, 100.0], "iron": [2.5, 1.5, 3, 2, 1, 30.0, 6, 110.0],
	"tailoring": [2.1, 1.6, 3, 2, 1, 35.0, 6, 110.0], "repair": [2.1, 1.5, 2, 2, 0, 40.0, 6, 110.0], "photo": [2.6, 1.8, 2, 1, 0, 25.0, 6, 110.0], "music": [3.0, 2.0, 2, 1, 1, 45.0, 6, 110.0],
	"hydrant": [2.2, 0.9, 5, 2, 0, 18.0, 6, 100.0], "notice": [2.6, 0.8, 4, 2, 1, 16.0, 6, 120.0], "speaker": [0.8, 0.8, 4, 3, 1, 30.0, 6, 160.0], "wash": [4.6, 3.0, 3, 2, 1, 30.0, 6, 110.0], "fit": [6.4, 4.6, 2, 1, 1, 40.0, 6, 110.0], "friends": [4.6, 3.6, 2, 2, 1, 22.0, 6, 110.0], "mural": [5.6, 0.5, 6, 4, 2, 12.0, 6, 150.0]}
const SAY := {      # the same words on the boards of each state
	"toilet": {"ta": "பொதுக் கழிப்பறை", "ml": "പൊതു ശൗചാലയം", "kn": "ಸಾರ್ವಜನಿಕ ಶೌಚಾಲಯ", "te": "ప్రజా మరుగుదొడ్డి", "hi": "सार्वजनिक शौचालय", "en": "Public toilet"},
	"water": {"ta": "குடிநீர்", "ml": "കുടിവെള്ളം", "kn": "ಕುಡಿಯುವ ನೀರು", "te": "తాగునీరు", "hi": "पीने का पानी", "en": "Drinking water"},
	"notice": {"ta": "அறிவிப்புப் பலகை", "ml": "അറിയിപ്പ് ബോർഡ്", "kn": "ಸೂಚನಾ ಫಲಕ", "te": "నోటీసు బోర్డు", "hi": "सूचना पट्ट", "en": "Notice board"},
	"subway": {"ta": "சுரங்கப் பாதை", "ml": "അടിപ്പാത", "kn": "ಸುರಂಗ ಮಾರ್ಗ", "te": "భూగర్భ మార్గం", "hi": "भूमिगत पैदल पथ", "en": "Walkers' passage"},
	"parking": {"ta": "வாகன நிறுத்தம்", "ml": "വാഹന പാർക്കിംഗ്", "kn": "ವಾಹನ ನಿಲುಗಡೆ", "te": "వాహన పార్కింగ్", "hi": "वाहन पार्किंग", "en": "Car park"},
	"toll": {"ta": "சுங்கச் சாவடி", "ml": "ടോൾ പ്ലാസ", "kn": "ಟೋಲ್ ಪ್ಲಾಜಾ", "te": "టోల్ ప్లాజా", "hi": "टोल प्लाज़ा", "en": "Toll plaza"},
	"dhaba": {"ta": "நெடுஞ்சாலை உணவகம்", "ml": "ഹൈവേ ഭക്ഷണശാല", "kn": "ಹೆದ್ದಾರಿ ಊಟದ ಮನೆ", "te": "హైవే భోజనశాల", "hi": "हाईवे ढाबा", "en": "Highway meals"},
	"ev": {"ta": "மின் வாகன சார்ஜிங்", "ml": "ഇ-വാഹന ചാർജിങ്", "kn": "ವಿದ್ಯುತ್ ವಾಹನ ಚಾರ್ಜಿಂಗ್", "te": "ఎలక్ట్రిక్ వాహన ఛార్జింగ్", "hi": "ई-वाहन चार्जिंग", "en": "EV charging"},
	"bus": {"ta": "பேருந்து நிறுத்தம்", "ml": "ബസ് സ്റ്റോപ്പ്", "kn": "ಬಸ್ ನಿಲ್ದಾಣ", "te": "బస్ స్టాప్", "hi": "बस स्टॉप", "en": "Bus stop"}}
const GREY := Color(0.62, 0.61, 0.58); const STEEL := Color(0.66, 0.69, 0.72); const WOOD := Color(0.42, 0.29, 0.17); const DARK := Color(0.10, 0.10, 0.11)
const PAINTED := [      # what is painted on the walls of the town, in the language of the place
	{"ta": "பசுமையே துணை", "ml": "പച്ചപ്പ് നമ്മുടെ തുണ", "kn": "ಹಸಿರೇ ಉಸಿರು", "te": "పచ్చదనమే ప్రాణం", "hi": "हरियाली ही साथी", "en": "Green is our friend"},
	{"ta": "நெகிழியைத் தவிர்ப்போம்", "ml": "പ്ലാസ്റ്റിക് വേണ്ട", "kn": "ಪ್ಲಾಸ್ಟಿಕ್ ಬೇಡ", "te": "ప్లాస్టిక్ వద్దు", "hi": "प्लास्टिक को ना", "en": "No plastic"},
	{"ta": "நீரைச் சேமிப்போம்", "ml": "വെള്ളം സംരക്ഷിക്കൂ", "kn": "ನೀರು ಉಳಿಸಿ", "te": "నీటిని పొదుపు చేయండి", "hi": "पानी बचाओ", "en": "Save water"},
	{"ta": "தூய்மை இந்தியா", "ml": "ശുചിത്വ ഇന്ത്യ", "kn": "ಸ್ವಚ್ಛ ಭಾರತ", "te": "స్వచ్ఛ భారత్", "hi": "स्वच्छ भारत", "en": "Clean India"}]
var P: Place
var things: Array = []                # {kind, p, yaw, n: Node3D or null, folk, seed, i}
var stats := {}                       # what was done here since the town was opened
var kinds := {}                       # how many there are of each thing
var _slow := 0.0
var _r := RandomNumberGenerator.new()
var _floor: StaticBody3D              # what you can walk and drive on
var _arms: Array = []
var _day := -1

static func say(k: String) -> String: var q: Dictionary = SAY[k]; return q[Local.LANG.get(World.P.head.state if World.P else "", "hi")]

# --- finding the places ---------------------------------------------------------------------------------------------
## Called while a place is loaded. Every entry of head.civic: [x, y, z, yaw, kind, half length, half depth, street, distance along it, side].
static func plan(p: Place) -> void:
	var out: Array = []; p.head["civic"] = out; if p.head.kind == "ruins" or not p.head.has("spawn"): return
	var r := RandomNumberGenerator.new(); r.seed = hash(p.id) + 4711; var c := Vector2(p.head.spawn[0], p.head.spawn[2]); var L: Array = []; var col: int = {"city": 2, "town": 3, "hill": 3}.get(p.head.kind, 4)
	for e in p.elen.size():
		var k := p.ecls(e); if k < 1 or k > 6 or p.ebridge(e) or p.elen[e] < 22 or p.ewidth(e) < 4.0: continue
		var s := 9.0 + r.randf() * 4.0
		while s < p.elen[e] - 9.0:
			var a := p.along(e, s); var d := Vector2(a[0].x, a[0].z).distance_to(c); if d < 950: for side in [-1.0, 1.0]: L.append([d + r.randf() * 160.0, d, e, s, side])
			s += 7.0
	L.sort_custom(func(a, b): return a[0] < b[0]); var near: Array = []; for f in p.head.get("facilities", []): near.append([Vector2(f.p[0] + sin(f.yaw) * 1.5, f.p[2] + cos(f.yaw) * 1.5), 5.0]); if f.has("bays"): near.append([Vector2(f.bays[1], f.bays[3]), 20.0])
	for b in p.head.get("stops", []): near.append([Vector2(b[0], b[2]), 6.0])
	for l in p.head.get("landmarks", []): near.append([Vector2(l.p[0], l.p[2]), 16.0])
	near.append([c, 4.0]); var used := {}
	for k in KINDS:
		var K: Array = KINDS[k]; var n: int = K[col]; if n == 0: continue
		var got: Array = []; var gap := 240.0 if K[0] > 4.0 else 130.0
		for q in L:
			if got.size() >= n: break
			if q[1] < K[5] or p.ecls(q[2]) > K[6] or used.has(q): continue
			if k in ["bridge", "toll"] and (p.ewidth(q[2]) < 6.5 or p.ewidth(q[2]) > 24.0 or p.elen[q[2]] < 34 or q[4] < 0): continue
			if k == "subway" and (p.ewidth(q[2]) < 5.5 or q[4] < 0): continue
			var a := p.along(q[2], q[3]); var o := Vector2(a[0].x, a[0].z); if got.any(func(g): return g.distance_to(o) < gap): continue
			var t: Vector3 = a[1]; var nn := t.cross(Vector3.UP).normalized() * float(q[4]); var both: bool = k in ["bridge", "toll", "subway"]
			var off: float = p.ewidth(q[2]) / 2 + 1.55 + K[1] / 2; var m: Vector3 = a[0] + nn * off
			if not _fits(p, m, t, nn, K[0], K[1], q[2], near, out) or both and not _fits(p, a[0] - nn * off, t, nn, K[0], K[1], q[2], near, out): continue
			got.append(o); used[q] = 1; m.y = p.height(m.x, m.z); var yaw := atan2(-nn.x, -nn.z)
			if both: out.append([a[0].x, p.height(a[0].x, a[0].z), a[0].z, yaw, k, K[0] / 2, off + K[1] / 2, q[2], q[3], q[4]])
			else: out.append([m.x, m.y, m.z, yaw, k, K[0] / 2, K[1] / 2, q[2], q[3], q[4]])
	for b in out:      # no tree and no grass stands in them
		var bs := Basis(Vector3.UP, b[3]); var o := Vector3(b[0], 0, b[2]); var R: float = Vector2(b[5], b[6]).length() + 1.5
		for i in range(0, p.trees.size(), 5): if absf(p.trees[i] - o.x) < R and absf(p.trees[i + 2] - o.z) < R and _in_box(b, p.trees[i], p.trees[i + 2], 1.2): p.trees[i + 4] = 0.0
		if b[4] in ["bridge", "toll", "subway"]: continue
		for x in range(-int(b[5] / 2), int(b[5] / 2) + 1): for z in range(-int(b[6] / 2), int(b[6] / 2) + 1): var v := o + bs * Vector3(x * 2.0, 0, z * 2.0); p.hard[clampi(roundi((v.z + p.R) / p.G), 0, p.N - 1) * p.N + clampi(roundi((v.x + p.R) / p.G), 0, p.N - 1)] = 16
static func _fits(p: Place, m: Vector3, t: Vector3, n: Vector3, W: float, D: float, e: int, near: Array, out: Array) -> bool:
	if maxf(absf(m.x), absf(m.z)) > p.R - 25: return false
	var o := Vector2(m.x, m.z); var R := Vector2(W, D).length() / 2; for q in near: if q[0].distance_to(o) < q[1] + maxf(W, D) / 2: return false
	for b in out: if Vector2(b[0], b[2]).distance_to(o) < R + Vector2(b[5], b[6]).length() + 3.0: return false
	var lo := INF; var hi := -INF; var nx := maxi(2, ceili(W / 2.2)); var nz := maxi(2, ceili((D + 1.4) / 2.2))
	for i in nx + 1:
		for j in nz + 1:
			var q := m + t * (W * (float(i) / nx - 0.5) * 1.06) + n * (-D / 2 + (D + 1.4) * j / nz); var y := p.height(q.x, q.z); lo = minf(lo, y); hi = maxf(hi, y); if hi - lo > 0.35 + maxf(W, D) * 0.05: return false
			var l := p.land_at(q.x, q.z); if l > 15 or l == 3 or l == 8 or p.sea and y < 0.9 or Nav.at(p, q) >= 0: return false
	for q in [m, m + t * W / 2, m - t * W / 2, m + t * W / 2 + n * D / 2, m - t * W / 2 + n * D / 2, m + n * D / 2, m - n * D / 2, m + t * W / 2 - n * D / 2, m - t * W / 2 - n * D / 2]: if p.on_road(q, 0.5): return false
	var wt: PackedVector3Array = p.water; var reach := R + 3.0
	for i in range(0, wt.size() - 2, 3): if absf(wt[i].x - m.x) < 60 and absf(wt[i].z - m.z) < 60: for k in 3: if Geometry2D.get_closest_point_to_segment(o, Vector2(wt[i + k].x, wt[i + k].z), Vector2(wt[i + (k + 1) % 3].x, wt[i + (k + 1) % 3].z)).distance_to(o) < reach: return false
	return true
static func _in_box(b: Array, x: float, z: float, g: float) -> bool: var d := Vector2(x - b[0], z - b[2]).rotated(b[3]); return absf(d.x) < b[5] + g and absf(d.y) < b[6] + g
## Is this spot kept free for something of the town? Asked by the street builder for lamps, trees, walls and boxes.
static func keep(list: Array, x: float, z: float) -> bool:
	for b in list: if absf(b[0] - x) < 24 and absf(b[2] - z) < 24 and _in_box(b, x, z, 0.5): return true
	for b in list: if b[4] in ["garage", "vyard"]: var d := Vector2(x - b[0], z - b[2]).rotated(b[3]); if absf(d.x) < 4.6 and d.y > 0 and d.y < b[6] + 6.0: return true      # the way in stays open
	return false
static func near_chunk(p: Place, c: Vector3) -> Array: return ((p.head.get("civic", []) as Array) + (p.head.get("own", []) as Array)).filter(func(b): return absf(b[0] - c.x) < 78 and absf(b[2] - c.z) < 78 and not b[4] == "toll")

# --- drains ------------------------------------------------------------------------------------------------------------
## Iron gratings in the gutter of paved streets, and an open stone channel with dark water and slabs across it beside unpaved ones. Runs on the builder's thread.
static func drains(b: ChunkBuilder, e: int, L: float, w: float, cls: int, paved: bool) -> void:
	var P := b.P; if cls < 1 or cls > 6 or L < 16: return
	var O := b.O; b.detail.xf = Transform3D()
	if paved:
		var s := 6.0 + (e % 5)
		while s < L - 4.0:
			for sd in [-1.0, 1.0]:
				var a := P.along(e, s); var t: Vector3 = a[1]; var n := t.cross(Vector3.UP).normalized() * float(sd); var q: Vector3 = a[0] + n * (w / 2 - 0.24) - O; if not b._in(q): continue
				q.y = b.H(q.x, q.z) + 0.066; b.detail.xf = Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), q); b.detail.box("metal", Vector3.ZERO, Vector3(0.40, 0.012, 0.72), Color(0.24, 0.24, 0.25), "t"); for i in 6: b.detail.box("flat", Vector3(0, 0.008, -0.27 + i * 0.108), Vector3(0.30, 0.004, 0.05), Color(0.015, 0.015, 0.02), "t")
			s += 21.0
		b.detail.xf = Transform3D(); return
	if e % 3 == 0 or cls < 3: return
	var side := 1.0 if e % 2 == 0 else -1.0; var s := 3.0; var last := []
	while s < L - 2.0:
		var a := P.along(e, s); var n: Vector3 = (a[1] as Vector3).cross(Vector3.UP).normalized() * side; var q: Vector3 = a[0] + n * (w / 2 + 0.95) - O; q.y = b.H(q.x, q.z); var ok := b._in(q) and b._free(q.x, q.z) and b._free(q.x + n.x * 0.5, q.z + n.z * 0.5) and not P.on_road(O + q, 0.35, e) and not b._near_stop(O + q, P.head.stops, 5.0)
		if ok and last.size() > 0 and absf(last[0].y - q.y) < 0.4:
			var p: Vector3 = last[0]; var m: Vector3 = last[1]; var up := Vector3.UP
			for f in [-1.0, 1.0]:
				var i0: Vector3 = p + m * f * 0.20; var i1: Vector3 = q + n * f * 0.20; var o0: Vector3 = p + m * f * 0.33; var o1: Vector3 = q + n * f * 0.33; var fl: bool = (f * side) > 0
				var A := [i0, i1, o1, o0] if fl else [i1, i0, o0, o1]; b.detail.quad("concrete", A[0] + up * 0.13, A[1] + up * 0.13, A[2] + up * 0.13, A[3] + up * 0.13, GREY)
				b.detail.quad("concrete", (o1 if fl else o0) - up * 0.1, (o0 if fl else o1) - up * 0.1, (o0 if fl else o1) + up * 0.13, (o1 if fl else o0) + up * 0.13, GREY.darkened(0.1)); b.detail.quad("concrete", (i0 if fl else i1) - up * 0.1, (i1 if fl else i0) - up * 0.1, (i1 if fl else i0) + up * 0.13, (i0 if fl else i1) + up * 0.13, GREY.darkened(0.45))
			var W := [p - m * 0.2, q - n * 0.2, q + n * 0.2, p + m * 0.2] if side > 0 else [q - n * 0.2, p - m * 0.2, p + m * 0.2, q + n * 0.2]; b.detail.quad("gloss", W[0] + up * 0.045, W[1] + up * 0.045, W[2] + up * 0.045, W[3] + up * 0.045, Color(0.055, 0.075, 0.065))
			if int(s / 4.0) % 3 == 1: var c := (p + q) / 2; b.detail.xf = Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), c + up * 0.17); b.detail.box("concrete", Vector3.ZERO, Vector3(1.25, 0.08, 0.86), GREY.lightened(0.12), "fblrt"); b.detail.xf = Transform3D()
		last = [q, n] if ok else []; s += 4.0

# --- coming and going ---------------------------------------------------------------------------------------------------
func clear() -> void:
	for t in things: if t.n: t.n.queue_free()
	things.clear(); _arms.clear()
func open(p: Place) -> void:
	clear(); P = p; var i := 0
	for b in p.head.get("civic", []): things.append({"kind": b[4], "p": Vector3(b[0], b[1], b[2]), "yaw": b[3], "n": null, "folk": [], "b": b, "seed": absi(hash("%s%s%d" % [p.id, b[4], i])), "t": 0.0, "far": KINDS[b[4]][7]}); i += 1
	for s in p.head.get("stops", []): var q: Vector3 = Vector3(s[0], s[1], s[2]) + Basis(Vector3.UP, s[3]) * Vector3(2.5, 0, -0.1); if not p.on_road(q, 0.5) and Nav.at(p, q) < 0: things.append({"kind": "route", "p": q, "yaw": s[3], "n": null, "folk": [], "b": [], "seed": absi(hash("%s stop %d" % [p.id, i])), "t": 0.0, "far": 110.0, "stop": s}); i += 1
	_extra(); stats = {}; kinds = {}; for t in things: kinds[t.kind] = int(kinds.get(t.kind, 0)) + 1
func _extra() -> void: pass
func arrive() -> void: if World.P != P: open(World.P)
func _process(dt: float) -> void:
	if P == null or main.state != main.PLAY: return
	visible = main.life.room == null; if not visible: return
	_slow -= dt; if _slow <= 0:
		_slow = 0.2; var me: Vector3 = main.player.global_position; var best := {}; var bd := INF
		if _day != GameState.day: _day = GameState.day; for t in things: if t.kind in ["site", "notice"] and t.n: _drop(t)
		for t in things:
			var d: float = Vector2(t.p.x - me.x, t.p.z - me.z).length()
			if t.n:
				if d > t.far + 45.0: _drop(t)
			elif d < t.far and d < bd and main.world.ready_at(t.p): best = t; bd = d
		if not best.is_empty(): _build(best)
		for t in things: if t.n and t.folk.size() > 0: var on: bool = t.p.distance_to(me) < 58.0 and not _off_hours(t.kind); for w in t.folk: if is_instance_valid(w) and w.visible != on: w.visible = on; w.set_process(on)
	_live(dt)
func _off_hours(_k: String) -> bool: return DayNight.dark()
func _live(dt: float) -> void: _barriers(dt); _battery(dt)
func _drop(t: Dictionary) -> void: t.n.queue_free(); t.n = null; t.folk = []; _arms = _arms.filter(func(a): return a[2] != t)
func _build(t: Dictionary) -> void:
	_n = Node3D.new(); _n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(_n); var y := World.surface(t.p + Vector3.UP, 1.5, 3.0); _n.global_transform = Transform3D(Basis(Vector3.UP, t.yaw), Vector3(t.p.x, y if y != INF else P.height(t.p.x, t.p.z), t.p.z))
	_body = StaticBody3D.new(); _body.collision_layer = 16; _body.collision_mask = 0; _n.add_child(_body); _floor = StaticBody3D.new(); _floor.collision_layer = 1; _floor.collision_mask = 0; _n.add_child(_floor); _b = MeshBuilder.new(); _folk = []; _r.seed = t.seed; t.n = _n; call("_k_" + t.kind, t)
	var m := MeshInstance3D.new(); m.mesh = _b.commit(); m.visibility_range_end = t.far + 40.0; _n.add_child(m); t.folk = _folk; _folk = []
## Height of the ground at a local point, seen from the thing.
func gy(x: float, z: float) -> float: var q := _n.global_transform * Vector3(x, 0, z); var s := World.surface(Vector3(q.x, _n.position.y + 0.6, q.z), 0.8, 2.5); return (s if s != INF else P.height(q.x, q.z)) - _n.position.y
func _ground_box(c: Vector3, s: Vector3, b := Basis()) -> void: var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; q.shape = x; q.transform = Transform3D(b, c); _floor.add_child(q)
func _stop_box(c: Vector3, s: Vector3, b := Basis()) -> void: var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; q.shape = x; q.transform = Transform3D(b, c); _body.add_child(q)
## A painted board with a word of the place and the same in English below.
func _board(k: String, c: Vector3, w: float, h: float, col: Color, ink := Color(0.97, 0.96, 0.92), yaw := 0.0) -> void: _sign(say(k), SAY[k].en, c, w, h, col, ink, yaw)
func _sign(a: String, e: String, c: Vector3, w: float, h: float, col: Color, ink := Color(0.97, 0.96, 0.92), yaw := 0.0) -> void:
	var keep_ := _b.xf; _b.xf = Transform3D(Basis(Vector3.UP, yaw), c); _b.box("signpaint", Vector3.ZERO, Vector3(w, h, 0.07), col, "fblrtd"); _b.xf = keep_; var f := Basis(Vector3.UP, yaw)
	for q in [[a, h * 0.17, h * 0.44], [e, -h * 0.26, h * 0.26]]:
		if q[0] == "": continue
		var l := Label3D.new(); l.text = q[0]; l.font = Style.font(false, 700); l.font_size = 64; var wide: float = l.font.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x; l.pixel_size = minf(q[2] / 62.0, (w - 0.16) / maxf(wide, 1.0)); l.outline_size = 0; l.modulate = ink; l.double_sided = false; l.position = c + f * Vector3(0, q[1], 0.045); l.rotation.y = yaw; l.visibility_range_end = 120.0; _n.add_child(l)
func _post(p: Vector3, h: float, r := 0.05, col := STEEL, m := "metal") -> void: _b.lathe(m, p, [Vector2(r, -0.3), Vector2(r, h), Vector2(0, h)], 8, col)
func _ask(who: String, text: String, o: Array) -> void: main.life.ask(who, text, o + [["Goodbye", main.life.close]])
func _toast(a: String, b: String) -> void: GameState.toast.emit(a, b)
func _pay(n: int, why: String) -> bool: main.life.close(); return main.life.pay(n, why)
func _drink() -> void: var B: Dictionary = Living.book(); B["thirst"] = 0.0; main.living.heal(6)

# --- the things of the town ------------------------------------------------------------------------------------------------
func _k_toilet(t: Dictionary) -> void:
	var col: Color = [Color(0.93, 0.90, 0.80), Color(0.80, 0.88, 0.90), Color(0.92, 0.84, 0.70)][t.seed % 3]; var tr: Color = [Color(0.10, 0.36, 0.56), Color(0.08, 0.42, 0.34), Color(0.52, 0.22, 0.14)][t.seed % 3]
	_x("concrete", Vector3(0, -0.12, 0.1), Vector3(5.3, 0.5, 3.2), GREY, false, "fblrt"); _ground_box(Vector3(0, -0.12, 0.1), Vector3(5.3, 0.5, 3.2)); _ground_box(Vector3(0, -0.05, 1.45), Vector3(4.6, 0.32, 1.0), Basis(Vector3.RIGHT, 0.25))
	_x("plaster", Vector3(0, 1.5, -1.25), Vector3(5.0, 2.75, 0.14), col, true); for x in [-2.43, 0.0, 2.43]: _x("plaster", Vector3(x, 1.5, -0.35), Vector3(0.14, 2.75, 1.9), col, true)
	for s in [-1.0, 1.0]:
		_x("plaster", Vector3(s * 1.95, 1.5, 0.55), Vector3(0.92, 2.75, 0.12), col, true); _x("plaster", Vector3(s * 0.38, 1.5, 0.55), Vector3(0.68, 2.75, 0.12), col, true); _x("plaster", Vector3(s * 1.10, 2.55, 0.55), Vector3(0.80, 0.66, 0.12), col, false, "fbd")
		_b.quad("tile", Vector3(s * 1.22 - 1.14, 0.14, 0.5), Vector3(s * 1.22 + 1.14, 0.14, 0.5), Vector3(s * 1.22 + 1.14, 0.14, -1.18), Vector3(s * 1.22 - 1.14, 0.14, -1.18), Color(0.72, 0.76, 0.76)); _b.quad("tile", Vector3(s * 1.22 - 1.14, 0.14, -1.17), Vector3(s * 1.22 + 1.14, 0.14, -1.17), Vector3(s * 1.22 + 1.14, 1.7, -1.17), Vector3(s * 1.22 - 1.14, 1.7, -1.17), Color(0.62, 0.80, 0.84))
		for i in 2: _x("paint", Vector3(s * 1.22 - 0.5 + i * 1.0, 1.05, -0.62), Vector3(0.04, 1.6, 1.0), Color(0.78, 0.82, 0.82), false, "fblrt")
		_b.lathe("gloss", Vector3(s * 1.9, 0.14, -0.7), [Vector2(0.12, 0), Vector2(0.20, 0.36), Vector2(0.22, 0.42), Vector2(0.15, 0.40), Vector2(0, 0.30)], 14, Color(0.95, 0.95, 0.94)); _x("interior", Vector3(s * 1.22, 2.74, -0.3), Vector3(0.9, 0.05, 0.12), Color(1, 0.96, 0.86), false, "fblrd")
		# a man and a woman as signs beside the doors
		var fx: float = s * 1.95; _b.lathe("signpaint", Vector3(fx, 1.95, 0.62), [Vector2(0, -0.075), Vector2(0.075, 0), Vector2(0, 0.075)], 10, tr); if s < 0: _x("signpaint", Vector3(fx, 1.62, 0.62), Vector3(0.24, 0.44, 0.03), tr); for k in [-0.06, 0.06]: _x("signpaint", Vector3(fx + k, 1.26, 0.62), Vector3(0.09, 0.3, 0.03), tr)
		if s > 0: _b.quad("signpaint", Vector3(fx - 0.24, 1.32, 0.635), Vector3(fx + 0.24, 1.32, 0.635), Vector3(fx + 0.08, 1.84, 0.635), Vector3(fx - 0.08, 1.84, 0.635), tr); for k in [-0.07, 0.07]: _x("signpaint", Vector3(fx + k, 1.2, 0.62), Vector3(0.07, 0.24, 0.03), tr)
	_b.quad("signpaint", Vector3(-2.51, 0.13, 0.615), Vector3(-1.5, 0.13, 0.615), Vector3(-1.5, 0.75, 0.615), Vector3(-2.51, 0.75, 0.615), tr); _b.quad("signpaint", Vector3(1.5, 0.13, 0.615), Vector3(2.51, 0.13, 0.615), Vector3(2.51, 0.75, 0.615), Vector3(1.5, 0.75, 0.615), tr)
	_x("concrete", Vector3(0, 2.95, 0.0), Vector3(5.6, 0.16, 3.4), Color(0.82, 0.80, 0.75), false, "fblrtd"); _b.lathe("gloss", Vector3(1.4, 3.03, -0.7), [Vector2(0.55, 0), Vector2(0.55, 0.9), Vector2(0.42, 1.02), Vector2(0.18, 1.06), Vector2(0, 1.12)], 16, DARK)
	_board("toilet", Vector3(0, 3.35, 1.55), 3.4, 0.68, tr); for s in [-1.4, 1.4]: _x("metal", Vector3(s, 3.05, 1.52), Vector3(0.05, 0.3, 0.05), DARK)
	_b.box("concrete", Vector3(2.62, 0.75, 1.1), Vector3(0.42, 0.14, 0.60), Color(0.90, 0.90, 0.88), "fblrtd"); _b.lathe("rail", Vector3(2.62, 0.82, 0.84), [Vector2(0.02, 0), Vector2(0.02, 0.18), Vector2(0.035, 0.20), Vector2(0, 0.23)], 8, STEEL); _x("concrete", Vector3(2.62, 0.35, 1.1), Vector3(0.16, 0.7, 0.2), GREY)
	for s in [-1.1, 1.1]: _use(Vector3(s, 0.3, 1.1), "Use the %s · ₹5" % ("men's side" if s < 0 else "women's side"), _toilet)
	_use(Vector3(2.75, 0.3, 1.7), "Wash your hands", func(): main.life._do("splash", 2.5, func(): _toast("Clean hands", "Soap, water, twenty seconds. Fewer sick days.")))
func _toilet() -> void:
	if not _pay(5, "Public toilet"): return
	Sfx.play("splash", -14, 1.2); main.life._do("", 3.0, func(): GameState.energy = minf(1.0, GameState.energy + 0.03); _toast("Much better", "Clean, and there is even soap."))
func _k_water(t: Dictionary) -> void:
	var col: Color = [Color(0.12, 0.40, 0.62), Color(0.10, 0.45, 0.42), Color(0.55, 0.58, 0.60)][t.seed % 3]; _x("concrete", Vector3(0, 0.05, 0), Vector3(1.5, 0.3, 1.05), GREY); _x("metal", Vector3(0, 1.05, -0.18), Vector3(1.2, 1.75, 0.55), STEEL, true); _x("paint", Vector3(0, 1.62, 0.105), Vector3(1.2, 0.58, 0.02), col, false, "f")
	_x("rail", Vector3(0, 0.80, 0.22), Vector3(1.1, 0.06, 0.34), STEEL, false, "fblrtd"); _x("rail", Vector3(0, 0.90, 0.38), Vector3(1.1, 0.16, 0.02), STEEL, false, "fb"); for i in 3: _b.box("rail", Vector3(-0.35 + i * 0.35, 1.22, 0.14), Vector3(0.05, 0.05, 0.12), Color(0.8, 0.8, 0.82), "fblrtd"); _b.box("rail", Vector3(-0.35 + i * 0.35, 1.17, 0.19), Vector3(0.035, 0.09, 0.035), Color(0.8, 0.8, 0.82), "fblrd"); _b.lathe("gloss", Vector3(-0.35 + i * 0.35, 1.25, 0.16), [Vector2(0.03, 0), Vector2(0.03, 0.03), Vector2(0, 0.03)], 8, [Color(0.1, 0.3, 0.8), Color(0.1, 0.3, 0.8), Color(0.8, 0.1, 0.1)][i])
	_b.lathe("rail", Vector3(0.52, 0.83, 0.26), [Vector2(0.03, 0), Vector2(0.04, 0.10), Vector2(0.034, 0.10), Vector2(0, 0.02)], 10, STEEL); _x("paint", Vector3(0, 2.02, 0.0), Vector3(1.5, 0.06, 1.0), col, false, "fblrtd"); _board("water", Vector3(0, 1.62, 0.13), 1.1, 0.44, col)
	_use(Vector3(0, 0.3, 0.85), "Drink water · free", func(): main.life._do("drink", 2.4, func(): _drink(); stats["drunk"] = int(stats.get("drunk", 0)) + 1; _toast("Cold and clean", "Filtered by the town. Bring your own bottle next time."))); 
func _k_hydrant(_t: Dictionary) -> void:
	var red := Color(0.72, 0.06, 0.05); _b.lathe("gloss", Vector3(-0.75, 0, 0.05), [Vector2(0.19, 0), Vector2(0.19, 0.06), Vector2(0.12, 0.08), Vector2(0.12, 0.58), Vector2(0.155, 0.60), Vector2(0.155, 0.65), Vector2(0.12, 0.72), Vector2(0.05, 0.80), Vector2(0.05, 0.87), Vector2(0, 0.87)], 14, red); _stop_box(Vector3(-0.75, 0.4, 0.05), Vector3(0.4, 0.9, 0.4))
	_b.box("gloss", Vector3(-0.75, 0.46, 0.05), Vector3(0.44, 0.11, 0.11), red, "fblrtd"); for s in [-0.24, 0.24]: _b.box("metal", Vector3(-0.75 + s, 0.46, 0.05), Vector3(0.05, 0.15, 0.15), Color(0.75, 0.75, 0.72), "fblrtd")
	for x in [-0.15, 0.95]: _x("metal", Vector3(x, 0.95, -0.2), Vector3(0.06, 1.9, 0.06), red)
	_x("metal", Vector3(0.4, 1.12, -0.2), Vector3(1.1, 0.05, 0.05), red); for i in 3: _b.lathe("gloss", Vector3(0.05 + i * 0.32, 0.72, -0.12), [Vector2(0.09, 0), Vector2(0.135, 0.26), Vector2(0.12, 0.26), Vector2(0, 0.20)], 12, red); _b.box("metal", Vector3(0.05 + i * 0.32, 1.05, -0.12), Vector3(0.015, 0.14, 0.015), DARK, "fblr")
	_x("gloss", Vector3(0.72, 0.34, -0.12), Vector3(0.62, 0.62, 0.24), red, true); _x("pane", Vector3(0.72, 0.34, 0.005), Vector3(0.5, 0.48, 0.01), Color(0.8, 0.9, 0.95, 0.35), false, "f"); _b.lathe("gloss", Vector3(0.1, 0.02, 0.02), [Vector2(0.075, 0), Vector2(0.075, 0.38), Vector2(0.03, 0.45), Vector2(0.03, 0.50), Vector2(0, 0.50)], 12, Color(0.80, 0.05, 0.04)); _sign("FIRE POINT", "Fire and rescue 101", Vector3(0.4, 1.62, -0.16), 1.15, 0.46, red)
	_use(Vector3(0.1, 0.3, 0.8), "Fire point", _fire_point)
func _fire_point() -> void:
	var me: Vector3 = main.player.global_position; var F: Array = main.force.fires.filter(func(f): return is_instance_valid(f) and f.global_position.distance_to(me) < 45.0) if main.force.fires.size() > 0 and main.force.fires[0] is Node3D else []
	if F.is_empty(): _ask("Fire point", "Pull the pin, aim low, press, sweep from side to side. Sand is for burning oil. Then call 101.", [["Learn it by heart", func(): main.life.close(); main.life._do("spray", 3.0, func(): GameState.more["fire_drill"] = 1; _toast("Fire drill", "Now your hands know it too."))]]); return
	main.life._do("spray", 4.0, func():
		for f in F: if is_instance_valid(f): main.force.fires.erase(f); f.queue_free()
		stats["doused"] = int(stats.get("doused", 0)) + 1; _toast("The fire is out", "With the hose from the red box. People clap."); GameState.more["respect_civic"] = int(GameState.more.get("respect_civic", 0)) + 1)
func _news() -> Array:       # what hangs on the board today
	var r := RandomNumberGenerator.new(); r.seed = hash("%s%d" % [P.id, GameState.day]); var o := [["Water supply", "Water comes tomorrow from 6 to 8 in the morning. Fill the tank."], ["Lost", "A white cat with one black ear, answers to %s. Reward: sweets." % ["Mittai", "Raja", "Chinnu"][r.randi() % 3]], ["Electricity", "Line work on %s. No current from 10 to 12." % ["Monday", "Wednesday", "Friday"][r.randi() % 3]], ["Free eye camp", "At the government school on Sunday. Bring your old glasses."], ["Work", "The building site needs two helpers. Ask the man in the orange vest."], ["Library", "New books have come. Membership ₹20 a year."], ["Health", "Do not let water stand in pots and tyres. Mosquitoes like it."]]
	for i in 3: o.remove_at(r.randi() % o.size())
	for q in Town.book().news.slice(0, 2): if q[3] == P.id: o.push_front([q[0], q[1]])
	var f := Fair.festival(GameState.day + 1); if f != "": o.push_front([f, "Tomorrow is %s. The street will be decorated by evening." % f])
	return o
func _k_notice(_t: Dictionary) -> void:
	for x in [-1.05, 1.05]: _x("wood", Vector3(x, 1.0, 0), Vector3(0.1, 2.1, 0.1), WOOD, true)
	_x("wood", Vector3(0, 1.42, 0), Vector3(2.1, 1.15, 0.06), Color(0.52, 0.38, 0.22), true, "fblrtd"); _b.quad("cloth", Vector3(-0.98, 0.90, 0.035), Vector3(0.98, 0.90, 0.035), Vector3(0.98, 1.94, 0.035), Vector3(-0.98, 1.94, 0.035), Color(0.20, 0.36, 0.26))
	for s in [-1.0, 1.0]: _b.quad("tin", Vector3(-1.3 if s > 0 else 1.3, 2.16, s * 0.42), Vector3(1.3 if s > 0 else -1.3, 2.16, s * 0.42), Vector3(1.3 if s > 0 else -1.3, 2.40, 0), Vector3(-1.3 if s > 0 else 1.3, 2.40, 0), Color(0.55, 0.30, 0.22))
	_board("notice", Vector3(0, 2.12, 0.10), 1.7, 0.34, Color(0.10, 0.20, 0.36)); var N := _news(); var i := 0
	for q in N.slice(0, 6):
		var x := -0.68 + (i % 3) * 0.66; var y := 1.66 - int(i / 3) * 0.47; var c: Color = [Color(0.96, 0.95, 0.90), Color(0.97, 0.92, 0.60), Color(0.80, 0.90, 0.95), Color(0.95, 0.80, 0.80)][(i + _t.seed) % 4]; var a := sin(i * 2.3) * 0.03; _b.quad("paint", Vector3(x - 0.29, y - 0.2 + a, 0.045), Vector3(x + 0.29, y - 0.2 - a, 0.045), Vector3(x + 0.29, y + 0.2 - a, 0.045), Vector3(x - 0.29, y + 0.2 + a, 0.045), c); _b.box("gloss", Vector3(x, y + 0.17, 0.052), Vector3(0.03, 0.03, 0.015), Color(0.8, 0.1, 0.1), "fblrt")
		var l := Label3D.new(); l.text = str(q[0]).to_upper() + "\n" + str(q[1]); l.font = Style.font(false, 600); l.font_size = 22; l.pixel_size = 0.00115; l.width = 460; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.outline_size = 0; l.modulate = Color(0.08, 0.08, 0.10); l.position = Vector3(x, y - 0.02, 0.05); l.visibility_range_end = 9.0; _n.add_child(l); i += 1
	_use(Vector3(0, 0.3, 1.0), "Read the notice board", func(): main.life._list("Notice board", "What do you want to read?", _news().map(func(q): return [q[0], func(): _ask(q[0], q[1], [["Next one", func(): main.life._list("Notice board", "Anything else?", _news().map(func(w): return [w[0], func(): _ask(w[0], w[1], [])]))]])])))
## Buses of this stop: number, where to, and every how many minutes. The same stop always has the same buses.
func buses(s: Array) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = hash("%s%d%d" % [P.id, int(s[0]), int(s[2])]); var to: Array = []; for f in P.head.facilities: if f.t in ["bus", "rail", "hospital", "market", "college", "metro", "airport"] and str(f.n) != "" and not str(f.n) in to: to.append(str(f.n))
	for q in P.head.stops: if str(q[4]) != "" and not str(q[4]) in to and Vector2(q[0] - s[0], q[2] - s[2]).length() > 250: to.append(str(q[4]))
	to.append_array(BusStand.towns(P)); var o := []; for i in 4: if to.size() > 0: var d: String = to[r.randi() % mini(to.size(), 14)]; to.erase(d); o.append(["%d%s" % [r.randi_range(1, 58), ["", "A", "D", "G"][r.randi() % 4]], d.left(24), r.randi_range(8, 25), r.randi_range(0, 20)])
	return o
static func wait_for(b: Array) -> int: return int(b[2]) - posmod(int(GameState.hour * 60.0) + int(b[3]), int(b[2]))
func _k_route(t: Dictionary) -> void:
	var B := buses(t.stop); for x in [-0.62, 0.62]: _x("metal", Vector3(x, 1.15, 0), Vector3(0.07, 2.5, 0.07), Color(0.25, 0.28, 0.32))
	_x("paint", Vector3(0, 1.42, 0), Vector3(1.24, 1.25, 0.05), Color(0.94, 0.93, 0.88), true, "fblrtd"); _board("bus", Vector3(0, 2.24, 0.02), 1.4, 0.36, Color(0.08, 0.26, 0.50)); var y := 1.92
	for i in B.size():
		var c: Color = [Color(0.70, 0.10, 0.10), Color(0.08, 0.38, 0.20), Color(0.10, 0.22, 0.52), Color(0.62, 0.34, 0.05)][i % 4]; _b.box("signpaint", Vector3(-0.42, y - 0.05, 0.03), Vector3(0.32, 0.20, 0.012), c, "f")
		for q in [[B[i][0], -0.42, 0.0024, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER], ["%s\nevery %d min" % [B[i][1], B[i][2]], -0.22, 0.0014, Color(0.10, 0.10, 0.12), HORIZONTAL_ALIGNMENT_LEFT]]: var l := Label3D.new(); l.text = q[0]; l.font = Style.font(false, 700); l.font_size = 48; l.pixel_size = minf(q[2], (0.28 if i < 0 or q[1] == -0.42 else 0.80) / maxf(1.0, l.font.get_string_size(q[0].get_slice("\n", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x)); l.outline_size = 0; l.modulate = q[3]; l.horizontal_alignment = q[4]; l.position = Vector3(q[1], y - 0.05, 0.045); l.visibility_range_end = 22; _n.add_child(l)
		y -= 0.28
	_use(Vector3(0.3, 0.3, 0.75), "Read the bus times", func(): _ask("Bus stop" + (" " + str(t.stop[4]) if str(t.stop[4]) != "" else ""), "\n".join(PackedStringArray(B.map(func(b): return "%s to %s in %d minutes" % [b[0], b[1], wait_for(b)]))), [["Take a town bus · ₹10", func(): main.life.close(); main.life._town_bus()]]))
func _k_fountain(t: Dictionary) -> void:
	var st: Color = [Color(0.86, 0.82, 0.74), Color(0.72, 0.56, 0.44), Color(0.70, 0.70, 0.68)][t.seed % 3]; var m: String = ["marble", "sandstone", "granite"][t.seed % 3]; _b.lathe("paving", Vector3(0, 0, 0), [Vector2(4.4, -0.5), Vector2(4.4, 0.07), Vector2(0, 0.07)], 24, Color(0.86, 0.78, 0.70))
	_ground_box(Vector3(0, -0.21, 0), Vector3(6.4, 0.56, 6.4)); _b.lathe(m, Vector3.ZERO, [Vector2(2.75, 0.0), Vector2(2.75, 0.10), Vector2(2.60, 0.14), Vector2(2.55, 0.46), Vector2(2.72, 0.52), Vector2(2.72, 0.60), Vector2(2.36, 0.60), Vector2(2.36, 0.10)], 8 if t.seed % 2 else 28, st)
	_b.lathe("gloss", Vector3.ZERO, [Vector2(2.38, 0.44), Vector2(0, 0.44)], 24, Color(0.12, 0.42, 0.50)); _b.lathe(m, Vector3.ZERO, [Vector2(0.42, 0.1), Vector2(0.42, 0.55), Vector2(0.22, 0.65), Vector2(0.16, 1.15), Vector2(0.28, 1.25), Vector2(1.05, 1.45), Vector2(1.08, 1.52), Vector2(0.95, 1.50), Vector2(0.2, 1.38), Vector2(0.10, 1.75), Vector2(0.18, 1.84), Vector2(0.50, 1.98), Vector2(0.52, 2.03), Vector2(0.4, 2.01), Vector2(0.06, 1.95), Vector2(0.05, 2.15), Vector2(0, 2.18)], 20, st)
	_b.lathe("gloss", Vector3.ZERO, [Vector2(0.97, 1.485), Vector2(0, 1.485)], 18, Color(0.16, 0.48, 0.56)); var w := MeshBuilder.new(); for i in 8: var a := TAU * i / 8; var d := Vector3(cos(a), 0, sin(a)); w.quad("pane", d * 1.06 + d.rotated(Vector3.UP, PI / 2) * -0.05 + Vector3.UP * 1.48, d * 1.06 + d.rotated(Vector3.UP, PI / 2) * 0.05 + Vector3.UP * 1.48, d * 1.45 + d.rotated(Vector3.UP, PI / 2) * 0.03 + Vector3.UP * 0.46, d * 1.45 - d.rotated(Vector3.UP, PI / 2) * 0.03 + Vector3.UP * 0.46, Color(0.80, 0.92, 0.96, 0.55)); w.quad("pane", d * 1.45 - d.rotated(Vector3.UP, PI / 2) * 0.03 + Vector3.UP * 0.46, d * 1.45 + d.rotated(Vector3.UP, PI / 2) * 0.03 + Vector3.UP * 0.46, d * 1.06 + d.rotated(Vector3.UP, PI / 2) * 0.05 + Vector3.UP * 1.48, d * 1.06 - d.rotated(Vector3.UP, PI / 2) * 0.05 + Vector3.UP * 1.48, Color(0.80, 0.92, 0.96, 0.55))
	w.lathe("pane", Vector3(0, 2.1, 0), [Vector2(0.03, 0), Vector2(0.025, 0.7), Vector2(0.10, 0.80), Vector2(0.22, 0.45), Vector2(0.40, -0.10)], 10, Color(0.85, 0.94, 0.98, 0.45)); var wm := MeshInstance3D.new(); wm.mesh = w.commit(); wm.name = "jets"; wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wm.visibility_range_end = 120; _n.add_child(wm)
	for i in 8: var a := TAU * i / 8 + PI / 8; _stop_box(Vector3(cos(a) * 2.55, 0.3, sin(a) * 2.55), Vector3(0.36, 0.6, 2.15), Basis(Vector3.UP, -a))
	for i in 4:
		var a := TAU * i / 4 + PI / 4; var c := Vector3(cos(a), 0, sin(a)) * 3.75; _b.xf = Transform3D(Basis(Vector3.UP, atan2(-cos(a), -sin(a)) + PI), c); _b.box("concrete", Vector3(0, 0.42, 0), Vector3(1.6, 0.09, 0.46), Color(0.82, 0.80, 0.75), "fblrtd"); for s in [-0.6, 0.6]: _b.box("concrete", Vector3(s, 0.2, 0), Vector3(0.14, 0.42, 0.38), GREY, "fblr")
		_b.xf = Transform3D(); var g := _n.global_transform * (c + Vector3.UP * 0.07); _use(c + Vector3(0, 0.3, 0), "Sit down by the fountain", func(): main.player.resting = ["bench", g, _n_yaw(t) + atan2(-cos(a), -sin(a))])
	if t.seed % 2: _who(Vector3(1.1, 0.1, 3.4), 2.6, "woman_kurta", "selfie"); _who(Vector3(-3.3, 0.1, 0.8), 1.5, "man_tee", "look")
	_use(Vector3(0, 0.3, 3.05), "Throw in a coin · ₹1", func(): if main.life.pay(1, "Fountain"): Sfx.play("splash", -12, 1.8); _toast("Plop", ["One wish. Do not say it aloud.", "A boy asks if he may dive for it.", "It lands on another coin. Good luck, surely."][randi() % 3]))
func _n_yaw(t: Dictionary) -> float: return t.yaw
func _k_ev(t: Dictionary) -> void:
	var gr := Color(0.10, 0.56, 0.32); _x("asphalt", Vector3(0, 0.03, 0.2), Vector3(8.8, 0.10, 5.6), Color(0.62, 0.62, 0.62), false, "fblrt"); _ground_box(Vector3(0, -0.12, 0.2), Vector3(8.8, 0.4, 5.6))
	for i in 4: _b.quad("paint", Vector3(-4.2 + i * 2.8 - 0.05, 0.088, 2.8), Vector3(-4.2 + i * 2.8 + 0.05, 0.088, 2.8), Vector3(-4.2 + i * 2.8 + 0.05, 0.088, -1.6), Vector3(-4.2 + i * 2.8 - 0.05, 0.088, -1.6), Color(0.92, 0.92, 0.90))
	for i in 3:
		var x := -2.8 + i * 2.8; _b.quad("paint", Vector3(x - 1.2, 0.086, 2.7), Vector3(x + 1.2, 0.086, 2.7), Vector3(x + 1.2, 0.086, -1.5), Vector3(x - 1.2, 0.086, -1.5), Color(0.14, 0.42, 0.26)); _x("gloss", Vector3(x, 0.92, -1.95), Vector3(0.52, 1.7, 0.34), Color(0.93, 0.94, 0.94), true); _x("signpaint", Vector3(x, 0.30, -1.95), Vector3(0.54, 0.34, 0.36), gr); _x("interior", Vector3(x, 1.42, -1.775), Vector3(0.34, 0.24, 0.01), Color(0.5, 0.95, 0.7), false, "f"); _x("lampw", Vector3(x, 1.80, -1.95), Vector3(0.52, 0.05, 0.34), Color(0.3, 1.0, 0.5))
		for k in 7: var a := k / 6.0; _b.box("gloss", Vector3(x + 0.30 + 0.10 * sin(a * PI), 1.2 - 0.75 * sin(a * PI), -1.80 + 0.06 * k * 0.3), Vector3(0.035, 0.16, 0.035), DARK, "fblrtd")
		_use(Vector3(x, 0.3, -1.1), "Charge the battery · ₹60", _charge)
	for x in [-4.0, 4.0]: for z in [-2.3, 2.2]: _x("metal", Vector3(x, 1.5, z), Vector3(0.14, 3.0, 0.14), STEEL, true)
	var rf := Basis(Vector3.RIGHT, -0.12); _b.xf = Transform3D(rf, Vector3(0, 3.15, 0)); _b.box("metal", Vector3.ZERO, Vector3(8.9, 0.10, 5.6), Color(0.85, 0.86, 0.88), "fblrtd"); for i in 6: for k in 3: _b.box("carglass", Vector3(-3.65 + i * 1.46, 0.08, -1.8 + k * 1.8), Vector3(1.36, 0.05, 1.66), Color(0.05, 0.09, 0.22), "fblrt")
	_b.xf = Transform3D(); _board("ev", Vector3(0, 2.62, 2.35), 3.6, 0.62, gr); var car := MeshInstance3D.new(); car.mesh = Props.lite("car"); car.position = Vector3(-2.8 if t.seed % 2 else 2.8, 0.09, 0.45); car.visibility_range_end = 120; _n.add_child(car); _stop_box(car.position + Vector3(0, 0.7, 0), Vector3(1.6, 1.3, 3.7)); _who(Vector3(0.9, 0.09, -1.0), 0.6, "man_formal", "scroll")
static func charge() -> float: return float(GameState.more.get("charge", 1.0))
func _charge() -> void:
	var me: Vector3 = main.player.global_position; var v: Vehicle = null; for w in main.vehicles: if is_instance_valid(w) and w.kind == "escooter" and w.global_position.distance_to(me) < 12.0: v = w
	if v == null: _ask("Charging point", "Bring an electric scooter to the green bay. Petrol cars drink somewhere else.", []); return
	if charge() > 0.97: _toast("Full already", "The battery shows 100 %."); return
	if _pay(60, "Charging"): main.life._do("scroll", 5.0, func(): GameState.more["charge"] = 1.0; stats["charged"] = int(stats.get("charged", 0)) + 1; _toast("Battery full", "About 12 km in this town."))
func _battery(dt: float) -> void:
	var v: Vehicle = main.player.vehicle; if v == null or v.kind != "escooter": return
	var c := charge(); var k := maxf(0.0, c - absf(v.speed) * dt / 12000.0); GameState.more["charge"] = k; if k < 0.15 and c >= 0.15: _toast("Battery at 15 %", "Look for a charging point with a green sign.")
	if k <= 0.0: v.speed = clampf(v.speed, -2.5, 2.5)
func _k_parking(t: Dictionary) -> void:
	var cc := Color(0.74, 0.73, 0.70); var LV := 3; var H := 3.0
	_x("asphalt", Vector3(0, 0.0, 0), Vector3(20, 0.16, 15), Color(0.60, 0.60, 0.60), false, "fblrt"); _ground_box(Vector3(0, -0.12, 0), Vector3(20, 0.4, 15)); _ground_box(Vector3(-6.5, -0.12, 7.9), Vector3(6, 0.3, 1.4), Basis(Vector3.RIGHT, 0.12))
	for k in range(1, LV):
		var y := k * H; for q in [[Vector3(0, y, 1.85), Vector3(20, 0.24, 11.3)], [Vector3(-8.9, y, -5.65), Vector3(2.2, 0.24, 3.7)], [Vector3(8.1, y, -5.65), Vector3(3.8, 0.24, 3.7)]]: _x("concrete", q[0], q[1], cc, false, "fblrtd"); _ground_box(q[0], q[1])
	for k in LV:
		var y := k * H
		if k < LV - 1:      # the ramp up to the next deck along the back
			var a0 := Vector3(-7.8, y + 0.10, -5.65); var a1 := Vector3(6.2, y + H + 0.12, -5.65); var d := a1 - a0; var an := atan2(d.y, d.x); var L := d.length(); var bs := Basis(Vector3.BACK, an); _b.xf = Transform3D(bs, (a0 + a1) / 2 - bs * Vector3(0, 0.1, 0)); _b.box("concrete", Vector3.ZERO, Vector3(L, 0.2, 3.5), cc.darkened(0.08), "fblrtd"); for i in 11: _b.box("paint", Vector3(-L / 2 + 0.8 + i * 1.3, 0.103, 0), Vector3(0.08, 0.006, 3.0), Color(0.9, 0.75, 0.12), "t")
			_b.xf = Transform3D(); _ground_box((a0 + a1) / 2 - bs * Vector3(0, 0.1, 0), Vector3(L + 0.3, 0.2, 3.5), bs); _x("concrete", Vector3(-0.8, y + H + 0.55, -3.85), Vector3(13.6, 0.9, 0.12), cc, false, "fblrt"); _stop_box(Vector3(-0.8, y + H + 0.55, -3.85), Vector3(13.4, 0.9, 0.12))
		if k > 0:      # parapets, higher than a bumper
			for q in [[Vector3(0, y + 0.55, 7.42), Vector3(20, 0.95, 0.14)], [Vector3(0, y + 0.55, -7.42), Vector3(20, 0.95, 0.14)], [Vector3(-9.93, y + 0.55, 0), Vector3(0.14, 0.95, 14.8)], [Vector3(9.93, y + 0.55, 0), Vector3(0.14, 0.95, 14.8)]]: _x("plaster", q[0], q[1], Color(0.90, 0.88, 0.82), true)
			_x("signpaint", Vector3(0, y + 0.20, 7.50), Vector3(20, 0.16, 0.02), [Color(0.10, 0.36, 0.62), Color(0.78, 0.40, 0.06)][k % 2], false, "f")
		for i in 6: _b.quad("paint", Vector3(-2.8 + i * 2.5 - 0.05, y + 0.135, 6.9), Vector3(-2.8 + i * 2.5 + 0.05, y + 0.135, 6.9), Vector3(-2.8 + i * 2.5 + 0.05, y + 0.135, 2.4), Vector3(-2.8 + i * 2.5 - 0.05, y + 0.135, 2.4), Color(0.92, 0.92, 0.90))
		for i in 5:
			if _r.randf() < 0.45 or k == 0 and i == 2: continue
			var c := MeshInstance3D.new(); c.mesh = Props.lite("car"); c.position = Vector3(-1.55 + i * 2.5, y + 0.13, 4.9); c.rotation.y = PI if i % 2 else 0.0; c.visibility_range_end = 130; _n.add_child(c); _stop_box(c.position + Vector3(0, 0.7, 0), Vector3(1.6, 1.35, 3.7))
		if k > 0: for x in [-5.0, 0.0, 5.0]: _x("interior", Vector3(x, y - 0.16, 1.6), Vector3(1.4, 0.05, 0.14), Color(1, 0.98, 0.9), false, "fblrd")
	for x in [-9.7, -3.3, 3.3, 9.7]: for z in [-7.2, -3.8, 1.6, 7.2]: _x("concrete", Vector3(x, H, z), Vector3(0.36, H * 2.0, 0.36), cc.darkened(0.06), false, "fblr"); _stop_box(Vector3(x, H, z), Vector3(0.36, H * 2.0, 0.36))
	_x("signpaint", Vector3(-9.3, 7.9, 7.3), Vector3(1.7, 1.7, 0.16), Color(0.06, 0.24, 0.62), false, "fblrtd"); _word("P", Vector3(-9.3, 7.9, 7.40), 0, 0.020, Color.WHITE); _word("P", Vector3(-9.3, 7.9, 7.20), PI, 0.020, Color.WHITE); _board("parking", Vector3(3.0, 3.55, 7.56), 7.0, 0.74, Color(0.06, 0.24, 0.62))
	_x("plaster", Vector3(-2.75, 1.3, 7.0), Vector3(1.0, 2.4, 0.9), Color(0.92, 0.82, 0.55), true); _x("glass", Vector3(-3.27, 1.6, 7.0), Vector3(0.03, 0.8, 0.7), Color(0.2, 0.3, 0.35), false, "l"); _barrier(t, Vector3(-3.4, 0.1, 7.3), -3.9, 0); _who(Vector3(-3.6, 0.1, 6.3), -PI / 2 + 0.6, "man_shirt", "look", {"top": Color(0.20, 0.26, 0.40)})
	_use(Vector3(-4.0, 0.3, 7.0), "Parking ticket · ₹20", _ticket)
	for k in range(1, LV): _use(Vector3(-6.0, k * H + 0.4, 5.6), "Look over the town", func(): _toast("Level %d" % k, "From here you see the roofs, the tanks, and who is drying what."))
func _ticket() -> void:
	var me: Vector3 = main.player.global_position; var v: Vehicle = null; for w in main.vehicles: if is_instance_valid(w) and w.global_position.distance_to(me) < 26.0 and (v == null or w.global_position.distance_to(me) < v.global_position.distance_to(me)): v = w
	if v == null: _ask("Parking house", "Drive in on the left, up the ramp at the back. Two decks, and the top one has the view.", []); return
	if _pay(20, "Parking"): GameState.more["parked"] = [P.id, v.kind, GameState.day]; _toast("Ticket for your %s" % v.spec.name, "Valid the whole day. Nobody scratches it here.")
## A red and white bar that lifts for whoever comes: [node, height angle, thing, where it stands, which way]
func _barrier(t: Dictionary, p: Vector3, len: float, _k: int) -> void:
	_x("paint", p + Vector3(0, 0.5, 0), Vector3(0.24, 1.0, 0.24), Color(0.90, 0.66, 0.08)); var a := Node3D.new(); a.position = p + Vector3(0, 0.95, 0); _n.add_child(a); var g := MeshBuilder.new(); var n := 7; for i in n: g.box("paint", Vector3(len * (i + 0.5) / n, 0, 0), Vector3(absf(len) / n, 0.09, 0.05), Color(0.85, 0.08, 0.07) if i % 2 == 0 else Color(0.95, 0.95, 0.94), "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = g.commit(); m.visibility_range_end = 130; a.add_child(m); _arms.append([a, 0.0, t, signf(len)])
func _barriers(dt: float) -> void:
	for q in _arms:
		if not is_instance_valid(q[0]): continue
		var at: Vector3 = q[0].global_transform * Vector3(q[3] * 1.8, 0, 0); var me: Vector3 = main.player.global_position; if at.distance_to(me) > 110: continue
		var up := false; for c in main.traffic.cars: if c.global_position.distance_to(at) < 9.5 + c.size.z / 2: up = true; break
		if not up: for v in main.vehicles: if is_instance_valid(v) and absf(v.speed) > 0.2 and v.global_position.distance_to(at) < 10.0: up = true; break
		if not up and me.distance_to(at) < 2.4: up = true
		q[1] = move_toward(q[1], 1.42 if up else 0.0, dt * 2.4); q[0].rotation.z = q[1] * q[3]
	var v: Vehicle = main.player.vehicle; if v == null: return
	for t in things:
		if t.kind == "toll" and t.n and t.p.distance_to(v.global_position) < 5.0 and int(t.get("paid", -1)) != GameState.day:
			t["paid"] = GameState.day; stats["tolls"] = int(stats.get("tolls", 0)) + 1; if v.size.x < 1.0: _toast("Toll plaza", "Two-wheelers pass free. Drive on."); continue
			if GameState.coins + GameState.bank.balance >= 45: main.life.pay(45, "Toll"); _toast("Toll paid · ₹45", "Valid for the whole day. Thank you, drive slowly.")
			else: _toast("Toll plaza", "No money? Go, go, you are holding up the line.")
func _k_toll(t: Dictionary) -> void:
	var off: float = t.b[6] - 1.6; var hw := P.ewidth(t.b[7]) / 2; var W := off * 2 + 3.4; var gn := Color(0.06, 0.36, 0.24)
	for s in [-1.0, 1.0]:
		var z: float = s * off; var y0 := gy(0, z); for x in [-2.0, 2.0]: _x("metal", Vector3(x, 3.0 + y0 / 2, z), Vector3(0.3, 6.4, 0.3), Color(0.80, 0.81, 0.82), true)
		_x("concrete", Vector3(0, y0 + 0.08, z), Vector3(4.6, 0.3, 2.6), GREY); _x("plaster", Vector3(0, y0 + 1.35, z), Vector3(1.9, 2.4, 1.5), Color(0.93, 0.90, 0.80), true); _x("glass", Vector3(0, y0 + 1.65, z - s * 0.76), Vector3(1.4, 0.9, 0.04), Color(0.2, 0.32, 0.38), false, "fb"); _x("signpaint", Vector3(0, y0 + 0.65, z - s * 0.765), Vector3(1.9, 0.3, 0.02), Color(0.95, 0.72, 0.08), false, "fb")
		_who(Vector3(-1.4, y0 + 0.2, z - s * 1.0), 0.0 if s < 0 else PI, "man_shirt", "wave" if s < 0 else "read", {"top": Color(0.90, 0.55, 0.12)}); _barrier_x(t, Vector3(0.0, y0 + 0.05, s * (hw + 0.55)), -s * (hw - 0.3))
	_x("metal", Vector3(0, 6.35, 0), Vector3(6.4, 0.34, W + 1.0), Color(0.88, 0.89, 0.90), false, "fblrtd")
	for s in [-1.0, 1.0]: _x("signpaint", Vector3(s * 3.25, 6.35, 0), Vector3(0.10, 1.05, W + 1.0), gn, false, "fblrtd"); for q in [[say("toll"), 6.55, 0.011], ["Toll plaza", 6.08, 0.006]]: _word(q[0], Vector3(s * 3.31, q[1], 0), s * PI / 2, minf(q[2], W / 700.0), Color(1, 0.96, 0.86))
	for i in 4: _x("lampw", Vector3(0, 6.16, -W / 2 + W * (i + 0.5) / 4), Vector3(1.6, 0.05, 0.3), Color(1, 0.97, 0.9), false, "fblrd")
	_word("Cars 45     Lorries 160     Two-wheelers free", Vector3(3.32, 5.88, 0), PI / 2, 0.0028, Color(1, 0.9, 0.5))
func _barrier_x(t: Dictionary, p: Vector3, len: float) -> void:      # across the road, which lies along the local x here
	_x("paint", p + Vector3(0, 0.5, 0), Vector3(0.24, 1.0, 0.24), Color(0.90, 0.66, 0.08)); var h := Node3D.new(); h.position = p + Vector3(0, 0.95, 0); h.rotation.y = -PI / 2; _n.add_child(h); var a := Node3D.new(); h.add_child(a); var g := MeshBuilder.new(); var n := 7; for i in n: g.box("paint", Vector3(len * (i + 0.5) / n, 0, 0), Vector3(absf(len) / n, 0.09, 0.05), Color(0.85, 0.08, 0.07) if i % 2 == 0 else Color(0.95, 0.95, 0.94), "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = g.commit(); m.visibility_range_end = 130; a.add_child(m); _arms.append([a, 0.0, t, signf(len)])
func _k_bridge(t: Dictionary) -> void:
	var H := 5.7; var z0: float = t.b[6] - 0.85; var bl: Color = [Color(0.10, 0.30, 0.52), Color(0.12, 0.44, 0.34), Color(0.62, 0.20, 0.12)][t.seed % 3]; var W := z0 * 2 + 1.7
	_x("concrete", Vector3(5.2, H - 0.14, 0), Vector3(2.1, 0.28, W), Color(0.72, 0.70, 0.66), false, "fblrtd"); _ground_box(Vector3(5.2, H - 0.14, 0), Vector3(2.1, 0.28, W)); for x in [4.18, 6.22]: _x("metal", Vector3(x, H - 0.45, 0), Vector3(0.14, 0.5, W), bl, false, "fblrtd")
	for s in [-1.0, 1.0]:
		var z: float = s * z0; var y0 := gy(-6.0, z); var a0 := Vector3(-6.0, y0, z); var a1 := Vector3(4.15, H, z); var d := a1 - a0; var an := atan2(d.y, d.x); var bs := Basis(Vector3.BACK, an); var L := d.length(); var n := 32
		_ground_box((a0 + a1) / 2 - bs * Vector3(0, 0.1, 0), Vector3(L + 0.1, 0.2, 1.7), bs); for i in n: var f := (i + 1.0) / n; _b.box("concrete", Vector3(lerpf(a0.x, a1.x, (i + 0.5) / n), lerpf(y0, H, f) - 0.10, z), Vector3(d.x / n + 0.02, 0.20, 1.6), Color(0.78, 0.76, 0.72), "fblrtd")
		_b.xf = Transform3D(bs, (a0 + a1) / 2); for e in [-0.83, 0.83]: _b.box("metal", Vector3(0, -0.22, e), Vector3(L, 0.36, 0.07), bl, "fblrtd"); _b.box("rail", Vector3(0, 0.98, e), Vector3(L, 0.055, 0.055), STEEL, "fblrtd"); _b.box("rail", Vector3(0, 0.55, e), Vector3(L, 0.03, 0.03), STEEL, "fblrtd")
		_b.xf = Transform3D(); for e in [-0.83, 0.83]: _stop_box((a0 + a1) / 2 + bs * Vector3(0, 0.6, e), Vector3(L, 1.2, 0.06), bs); for i in 9: var f := i / 8.0; _b.box("rail", a0.lerp(a1, f) + Vector3(0, 0.5, e), Vector3(0.04, 1.0, 0.04), STEEL, "fblr")
		for x in [4.35, 6.05]: _x("concrete", Vector3(x, H / 2 + y0 / 2 - 0.15, s * (z0 + 0.55)), Vector3(0.36, H - y0, 0.36), Color(0.74, 0.72, 0.68), true, "fblr")
		_x("concrete", Vector3(-1.0, (y0 + H / 2) / 2 - 0.2, z), Vector3(0.3, H / 2 - y0, 0.9), Color(0.74, 0.72, 0.68), true, "fblr"); _x("rail", Vector3(5.2, H + 0.55, s * (W / 2 - 0.04)), Vector3(2.1, 1.1, 0.05), STEEL, true)
	for e in [4.18, 6.22]:      # rails of the deck, open where the stairs arrive
		var l := W if e > 5 else W - 3.4; for y in [0.35, 0.7, 1.08]: _x("rail", Vector3(e, H + y, 0), Vector3(0.05, 0.05, l), STEEL, false, "fblrtd")
		_stop_box(Vector3(e, H + 0.6, 0), Vector3(0.08, 1.2, l)); for i in int(l / 1.5) + 1: _b.box("rail", Vector3(e, H + 0.55, -l / 2 + l * i / int(l / 1.5)), Vector3(0.05, 1.1, 0.05), STEEL, "fblr")
	var m := int(W / 2.6) + 1; for i in m + 1: for x in [4.25, 6.15]: _b.box("metal", Vector3(x, H + 1.25, -W / 2 + W * i / m), Vector3(0.06, 2.5, 0.06), bl, "fblr")
	for s in [-1.0, 1.0]: _b.quad("tin", Vector3(5.2 + s * 1.35, H + 2.45, s * W / 2), Vector3(5.2 + s * 1.35, H + 2.45, -s * W / 2), Vector3(5.2, H + 2.85, -s * W / 2), Vector3(5.2, H + 2.85, s * W / 2), bl.lightened(0.35)); _b.quad("tin", Vector3(5.2 + s * 1.35, H + 2.44, -s * W / 2), Vector3(5.2 + s * 1.35, H + 2.44, s * W / 2), Vector3(5.2, H + 2.84, s * W / 2), Vector3(5.2, H + 2.84, -s * W / 2), bl.lightened(0.15))
	for s in [-1.0, 1.0]: _x("signpaint", Vector3(5.2 + s * 1.10, H - 0.02, 0), Vector3(0.05, 1.0, minf(W * 0.5, 8.0)), Color(0.96, 0.94, 0.88) if s > 0 else bl, false, "fblrtd"); _word(["Use the bridge. Reach home.", "Look up, not at the phone.", "Cross here, not below."][t.seed % 3], Vector3(5.2 + s * 1.135, H, 0), s * PI / 2, 0.0062, bl if s > 0 else Color(1, 0.96, 0.86))
	_who(Vector3(5.2, H, z0 * 0.35), PI / 2, "man_shirt", "scroll")
func _k_subway(t: Dictionary) -> void:
	var z0: float = t.b[6] - 1.1; var bl := Color(0.08, 0.28, 0.50); var k := 0
	for s in [-1.0, 1.0]:
		var z: float = s * z0; var y0 := gy(-2.4, z); _b.xf = Transform3D(Basis(), Vector3(0, y0, z))
		for e in [-0.98, 0.98]: _b.box("tile", Vector3(0.4, 0.55, e), Vector3(5.0, 1.5, 0.16), Color(0.86, 0.82, 0.72), "fblrt"); _stop_box(Vector3(0.4, y0 + 1.1, z + e), Vector3(5.0, 2.4, 0.16)); for i in 4: _b.box("metal", Vector3(-1.9 + i * 1.55, 1.9, e), Vector3(0.07, 1.4, 0.07), STEEL, "fblr")
		_b.box("tile", Vector3(2.9, 1.0, 0), Vector3(0.16, 2.4, 2.1), Color(0.86, 0.82, 0.72), "fblrt"); _stop_box(Vector3(-0.9, y0 + 1.0, z), Vector3(0.3, 2.0, 1.9))
		for i in 9:      # steps going down, drawn smaller and darker towards the end
			var f := i / 9.0; var y := lerpf(0.10, -0.02, f); var c := Color(0.70, 0.68, 0.64).darkened(f * 0.95); _b.quad("concrete", Vector3(-1.7 + i * 0.34, y, 0.9), Vector3(-1.36 + i * 0.34, y, 0.9), Vector3(-1.36 + i * 0.34, y, -0.9), Vector3(-1.7 + i * 0.34, y, -0.9), c)
			_b.box("paint", Vector3(-1.68 + i * 0.34, y + 0.004, 0), Vector3(0.05, 0.004, 1.7), Color(0.95, 0.75, 0.1).darkened(f * 0.8), "t")
		_b.quad("flat", Vector3(1.2, 0.0, 0.9), Vector3(1.2, 0.0, -0.9), Vector3(1.2, 2.5, -0.9), Vector3(1.2, 2.5, 0.9), Color(0.03, 0.03, 0.035)); _b.quad("flat", Vector3(1.2, 0.0, -0.9), Vector3(1.2, 0.0, 0.9), Vector3(1.2, 2.5, 0.9), Vector3(1.2, 2.5, -0.9), Color(0.03, 0.03, 0.035)); _b.box("interior", Vector3(0.6, 2.42, 0), Vector3(1.2, 0.05, 0.16), Color(1, 0.98, 0.9), "fblrd")
		_b.box("tin", Vector3(0.4, 2.66, 0), Vector3(5.6, 0.10, 2.5), bl.lightened(0.2), "fblrtd"); _b.xf = Transform3D(); _board("subway", Vector3(-2.45, y0 + 2.85, z), 2.1, 0.60, bl, Color(1, 1, 1), -PI / 2); _board("subway", Vector3(0.4, y0 + 2.95, z - s * 1.28), 3.4, 0.56, bl, Color(1, 1, 1), PI if s > 0 else 0.0)
		var other := Vector3(-2.9, 0, -z); _use(Vector3(-2.0, y0 + 0.3, z), "Go down: passage under the road", func(): _under(t, other, k)); k += 1
func _under(t: Dictionary, other: Vector3, _k: int) -> void:
	var g: Vector3 = t.n.global_transform * Vector3(-2.9, 0.5, -other.z); var o: Vector3 = t.n.global_transform * (other + Vector3.UP * 0.5); var y0 := World.surface(o, 2, 4); if y0 != INF: o.y = y0 + 0.1
	main.life.go_in({"t": "subway", "rk": "subway", "n": SAY.subway.en, "p": [g.x, g.y - 0.15, g.z], "yaw": t.yaw - PI / 2, "other": o}); main.life.out_at = g; stats["under"] = int(stats.get("under", 0)) + 1
func _k_dhaba(t: Dictionary) -> void:
	var nm: String = ["Amma Highway Meals", "Punjabi Dhaba 44", "Driver's Rest", "Sangam Family Dhaba"][t.seed % 4]; var col: Color = [Color(0.95, 0.80, 0.42), Color(0.72, 0.84, 0.72), Color(0.94, 0.66, 0.46)][t.seed % 3]
	_x("concrete", Vector3(0, -0.10, -0.6), Vector3(14.4, 0.5, 9.6), Color(0.78, 0.70, 0.62), false, "fblrt"); _ground_box(Vector3(0, -0.10, -0.6), Vector3(14.4, 0.5, 9.6)); _ground_box(Vector3(0, -0.04, 4.6), Vector3(14, 0.3, 1.4), Basis(Vector3.RIGHT, 0.2)); _x("plaster", Vector3(2.0, 1.75, -4.2), Vector3(9.8, 3.2, 2.2), col, true); _x("tile", Vector3(2.0, 0.85, -3.06), Vector3(7.4, 1.0, 0.36), Color(0.62, 0.30, 0.18), true); _x("glass", Vector3(4.5, 1.9, -3.08), Vector3(1.0, 0.9, 0.05), Color(0.2, 0.3, 0.3))
	_b.quad("interior", Vector3(-1.4, 1.35, -3.09), Vector3(3.8, 1.35, -3.09), Vector3(3.8, 2.6, -3.09), Vector3(-1.4, 2.6, -3.09), Color(0.62, 0.42, 0.26)); for i in 5: _b.lathe("rail", Vector3(-0.8 + i * 0.95, 1.36, -2.95), [Vector2(0.22, 0), Vector2(0.27, 0.22), Vector2(0.27, 0.26), Vector2(0.2, 0.26), Vector2(0, 0.31)], 14, STEEL)
	for x in [-6.8, -2.2, 2.2, 6.8]: _x("wood", Vector3(x, 1.75, 3.7), Vector3(0.16, 3.2, 0.16), WOOD, true)
	for x in [-6.8, 6.8]: _x("wood", Vector3(x, 1.75, -2.9), Vector3(0.16, 3.2, 0.16), WOOD, true)
	for s in [-1.0, 1.0]: _b.quad("tin", Vector3(-7.4 if s > 0 else 7.4, 3.25, -0.6 + s * 5.0), Vector3(7.4 if s > 0 else -7.4, 3.25, -0.6 + s * 5.0), Vector3(7.4 if s > 0 else -7.4, 4.5, -0.6), Vector3(-7.4 if s > 0 else 7.4, 4.5, -0.6), Color(0.60, 0.26, 0.18)); _b.quad("tin", Vector3(7.4 if s > 0 else -7.4, 3.24, -0.6 + s * 5.0), Vector3(-7.4 if s > 0 else 7.4, 3.24, -0.6 + s * 5.0), Vector3(-7.4 if s > 0 else 7.4, 4.49, -0.6), Vector3(7.4 if s > 0 else -7.4, 4.49, -0.6), Color(0.35, 0.24, 0.18))
	for i in 6:
		var c := Vector3(-5.2 + (i % 3) * 4.4, 0.15, 2.2 if i < 3 else -0.6); _x("gloss", c + Vector3(0, 0.74, 0), Vector3(1.5, 0.05, 0.8), [Color(0.20, 0.42, 0.62), Color(0.75, 0.16, 0.14), Color(0.90, 0.88, 0.82)][i % 3], true, "fblrtd"); for x in [-0.65, 0.65]: _x("metal", c + Vector3(x, 0.36, 0), Vector3(0.05, 0.74, 0.6), STEEL)
		for s in [-1.0, 1.0]: _x("wood", c + Vector3(0, 0.42, s * 0.75), Vector3(1.5, 0.05, 0.28), WOOD, false, "fblrtd"); for x in [-0.6, 0.6]: _x("wood", c + Vector3(x, 0.2, s * 0.75), Vector3(0.06, 0.4, 0.22), WOOD)
		if i in [0, 2, 4]:
			for x in [-0.35, 0.35]: _b.lathe("rail", c + Vector3(x, 0.77, 0.12), [Vector2(0.0, 0), Vector2(0.15, 0.005), Vector2(0.17, 0.02), Vector2(0, 0.012)], 14, STEEL); _b.lathe("flat", c + Vector3(x, 0.78, 0.12), [Vector2(0.10, 0), Vector2(0.06, 0.05), Vector2(0, 0.06)], 9, Color(0.95, 0.93, 0.85))
			var w := _who(c + Vector3(-0.35, 0, 0.75), PI, ["man_shirt", "man_veshti", "woman_sari"][i / 2], "eat"); w.sit = 1.0; if i != 2: var v := _who(c + Vector3(0.35, 0, -0.75), 0, ["man_tee", "man_shirt", "woman_kurta"][i / 2], "eat"); v.sit = 1.0
	_who(Vector3(0.6, 0.15, -3.0 + 0.55), 0, "man_veshti", "wipe"); _x("signpaint", Vector3(0, 4.1, 4.42), Vector3(8.6, 1.1, 0.10), Color(0.60, 0.08, 0.08), false, "fblrtd"); _word(nm, Vector3(0, 4.27, 4.49), 0, 0.0085, Color(1, 0.88, 0.4)); _word(say("dhaba"), Vector3(0, 3.78, 4.49), 0, 0.0045, Color(1, 0.96, 0.9))
	for i in 12: _b.lathe("bulb", Vector3(-6.6 + i * 1.2, 3.12 - 0.12 * absf(sin(i * 1.5)), 4.35), [Vector2(0, 0), Vector2(0.05, 0.06), Vector2(0, 0.14)], 6, [Color(1, 0.8, 0.3), Color(1, 0.4, 0.2), Color(0.5, 0.9, 0.5)][i % 3])
	_x("wood", Vector3(-5.9, 0.42, -3.2), Vector3(1.9, 0.06, 0.85), Color(0.86, 0.78, 0.60), true, "fblrtd"); for x in [-6.75, -5.05]: for z in [-3.55, -2.85]: _x("wood", Vector3(x, 0.3, z), Vector3(0.07, 0.6, 0.07), WOOD)
	_use(Vector3(0.6, 0.4, -2.0), "Order food", func(): main.life._list(nm, "Sit anywhere. Everything is hot.", Life.MENU.map(func(q): return ["%s · ₹%d" % [q[0], q[1]], func(): if _pay(q[1], q[0]): main.life._do("eat", 4.0, func(): main.life.eat(q[2]); main.living.drink(0.3); _toast(q[0], "Extra rice without asking. That is a highway."))])))
	_use(Vector3(-5.9, 0.4, -2.3), "Rest for an hour on the cot · ₹30", func(): if _pay(30, "Rest stop"): main.life._do("stretch", 3.0, func(): main.life.skip(1.0); GameState.energy = minf(1.0, GameState.energy + 0.3); _toast("An hour later", "Your back is new. Tea?")))
# --- wall paintings ---------------------------------------------------------------------------------------------------------------
func _disc(c: Vector3, r: float, col: Color, sx := 1.0, sy := 1.0, n := 18) -> void: for i in n: var a := TAU * i / n; var b := TAU * (i + 1) / n; _b.quad("signpaint", c, c + Vector3(cos(a) * r * sx, sin(a) * r * sy, 0), c + Vector3(cos(b) * r * sx, sin(b) * r * sy, 0), c, col)
func _bar(a: Vector3, b: Vector3, w: float, col: Color, w2 := -1.0) -> void: var d := (b - a).normalized(); var n := Vector3(-d.y, d.x, 0) * w / 2; var m := n if w2 < 0 else n * w2 / w; _b.quad("signpaint", a - n, b - m, b + m, a + n, col)
func _k_mural(t: Dictionary) -> void:
	var i := absi(int(t.b[8]) + t.seed) % 4 if not t.has("motif") else int(t.motif); t["motif"] = i; var sky: Color = [Color(0.98, 0.86, 0.52), Color(0.80, 0.90, 0.94), Color(0.96, 0.94, 0.86), Color(0.98, 0.92, 0.80)][i]; var ink: Color = [Color(0.05, 0.32, 0.14), Color(0.66, 0.08, 0.08), Color(0.04, 0.22, 0.52), Color(0.10, 0.22, 0.42)][i]
	_x("concrete", Vector3(0, 0.02, 0), Vector3(5.5, 0.4, 0.40), GREY, false, "fblrt"); _x("plaster", Vector3(0, 1.10, 0), Vector3(5.3, 1.9, 0.22), Color(0.90, 0.86, 0.78), true); _x("concrete", Vector3(0, 2.09, 0), Vector3(5.5, 0.09, 0.34), Color(0.78, 0.74, 0.68), false, "fblrtd"); var z := 0.125
	_b.quad("signpaint", Vector3(-2.6, 0.24, 0.118), Vector3(2.6, 0.24, 0.118), Vector3(2.6, 2.03, 0.118), Vector3(-2.6, 2.03, 0.118), sky); for q in [0.27, 2.0]: _bar(Vector3(-2.6, q, z), Vector3(2.6, q, z), 0.06, ink)
	var c := Vector3(-1.62, 1.12, z); match i:
		0:      # a tree with birds, and hills
			_disc(Vector3(-0.9, 1.58, z), 0.22, Color(0.95, 0.35, 0.10)); for k in 3: _disc(Vector3(-2.0 + k * 0.7, 0.30, z + 0.002), 0.42, Color(0.35, 0.60, 0.25).darkened(0.12 * k), 1.0, 0.55, 12)
			_bar(c + Vector3(0, -0.75, 0.006), c + Vector3(0, 0.25, 0.006), 0.15, Color(0.38, 0.22, 0.10), 0.07); for k in 9: var a := k * 2.4; _disc(c + Vector3(cos(a) * 0.13 * sqrt(k), 0.36 + sin(a) * 0.11 * sqrt(k), 0.008 + k * 0.001), 0.21, Color(0.10, 0.44, 0.16).lightened(0.05 * (k % 4)), 1.0, 0.9, 9)
			for k in 3: var b := Vector3(-0.75 + k * 0.17, 1.80 - 0.09 * (k % 2), z + 0.004); _bar(b, b + Vector3(0.07, 0.05, 0), 0.02, DARK); _bar(b, b + Vector3(-0.07, 0.05, 0), 0.02, DARK)
		1:      # a bag and a bottle behind a red ring
			_b.quad("signpaint", c + Vector3(-0.42, -0.42, 0.002), c + Vector3(0.10, -0.42, 0.002), c + Vector3(0.05, 0.16, 0.002), c + Vector3(-0.37, 0.16, 0.002), Color(0.25, 0.55, 0.80)); for s in [-0.28, -0.04]: _bar(c + Vector3(s, 0.14, 0.003), c + Vector3(s, 0.38, 0.003), 0.06, Color(0.25, 0.55, 0.80))
			_bar(c + Vector3(0.28, -0.42, 0.003), c + Vector3(0.28, 0.10, 0.003), 0.20, Color(0.45, 0.78, 0.70)); _bar(c + Vector3(0.28, 0.10, 0.003), c + Vector3(0.28, 0.28, 0.003), 0.16, Color(0.45, 0.78, 0.70), 0.07); _disc(c + Vector3(0.28, 0.32, 0.004), 0.05, Color(0.9, 0.3, 0.1))
			for k in 24: var a := TAU * k / 24; var b := TAU * (k + 1) / 24; _bar(c + Vector3(cos(a), sin(a), 0) * 0.68 + Vector3(0, 0, 0.006), c + Vector3(cos(b), sin(b), 0) * 0.68 + Vector3(0, 0, 0.006), 0.13, Color(0.82, 0.06, 0.05))
			_bar(c + Vector3(-0.48, 0.48, 0.007), c + Vector3(0.48, -0.48, 0.007), 0.13, Color(0.82, 0.06, 0.05))
		2:      # a tap, a drop, two hands that hold it
			_bar(c + Vector3(-0.60, 0.56, 0.002), c + Vector3(0.05, 0.56, 0.002), 0.16, Color(0.45, 0.48, 0.52)); _bar(c + Vector3(0.0, 0.62, 0.002), c + Vector3(0.0, 0.32, 0.002), 0.16, Color(0.45, 0.48, 0.52)); _bar(c + Vector3(-0.42, 0.74, 0.003), c + Vector3(-0.12, 0.74, 0.003), 0.07, Color(0.75, 0.12, 0.10)); _bar(c + Vector3(-0.27, 0.6, 0.003), c + Vector3(-0.27, 0.74, 0.003), 0.05, Color(0.45, 0.48, 0.52))
			_disc(c + Vector3(0, -0.14, 0.004), 0.20, Color(0.08, 0.45, 0.82)); _bar(c + Vector3(0, -0.06, 0.004), c + Vector3(0, 0.24, 0.004), 0.35, Color(0.08, 0.45, 0.82), 0.01); _disc(c + Vector3(-0.07, -0.16, 0.006), 0.05, Color(0.75, 0.90, 1.0))
			for s in [-1.0, 1.0]: _bar(c + Vector3(s * 0.62, -0.72, 0.005), c + Vector3(s * 0.10, -0.46, 0.005), 0.20, Color(0.55, 0.34, 0.22)); _bar(c + Vector3(s * 0.14, -0.48, 0.006), c + Vector3(s * 0.40, -0.26, 0.006), 0.10, Color(0.60, 0.38, 0.25))
		3:      # a clean street: houses, a bin, a broom
			for k in 4: var x := -2.35 + k * 0.42; var h := 0.62 + 0.22 * ((k * 5) % 3); _bar(Vector3(x, 0.32, z + 0.002), Vector3(x, 0.32 + h, z + 0.002), 0.38, [Color(0.88, 0.45, 0.35), Color(0.35, 0.62, 0.70), Color(0.92, 0.72, 0.30), Color(0.55, 0.45, 0.68)][k]); for y in int(h / 0.26): for w in [-0.09, 0.09]: _bar(Vector3(x + w, 0.44 + y * 0.26, z + 0.004), Vector3(x + w, 0.56 + y * 0.26, z + 0.004), 0.08, Color(0.98, 0.95, 0.80))
			_bar(Vector3(-0.72, 0.34, z + 0.005), Vector3(-0.72, 0.82, z + 0.005), 0.30, Color(0.10, 0.50, 0.22), 0.38); _bar(Vector3(-0.93, 0.86, z + 0.006), Vector3(-0.51, 0.86, z + 0.006), 0.07, Color(0.06, 0.36, 0.15)); _bar(Vector3(-1.1, 1.75, z + 0.006), Vector3(-1.45, 0.75, z + 0.006), 0.04, Color(0.55, 0.38, 0.18)); _bar(Vector3(-1.45, 0.78, z + 0.007), Vector3(-1.58, 0.36, z + 0.007), 0.10, Color(0.90, 0.75, 0.35), 0.34)
	var W: Dictionary = PAINTED[i]; for q in [[W[Local.LANG.get(P.head.state, "hi")], 1.36, 0.52, ink], [W.en, 0.70, 0.30, ink.lightened(0.12)]]: var l := Label3D.new(); l.text = q[0]; l.font = Style.font(false, 700); l.font_size = 72; l.outline_size = 0; l.modulate = q[3]; l.double_sided = false; l.pixel_size = minf(q[2] / 72.0, 2.75 / maxf(1.0, l.font.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x)); l.position = Vector3(1.08, q[1], 0.14); l.visibility_range_end = 120; _n.add_child(l)
# --- building sites --------------------------------------------------------------------------------------------------------------
## Each site began on another day. One stage every two days; after the last the house stands painted, with light in the windows.
func since(t: Dictionary) -> int:
	var S: Dictionary = GameState.more.get_or_add("sites", {}); var k := "%s|%d|%d" % [P.id, int(t.p.x), int(t.p.z)]; if not S.has(k): S[k] = GameState.day - (t.seed / 7) % 11
	return int(S[k])
func stage(t: Dictionary) -> int: return clampi((GameState.day - since(t)) / 2, 0, 7)
func _k_site(t: Dictionary) -> void:
	var st := stage(t); var top: int = 3 + t.seed % 2; var fl: int = clampi(st - 1, 0, top); var done := st >= 7; var br := Color(0.60, 0.29, 0.19); var W := 8.6; var D := 6.4; var paint: Color = [Color(0.93, 0.84, 0.62), Color(0.72, 0.82, 0.84), Color(0.92, 0.72, 0.56), Color(0.86, 0.88, 0.76)][t.seed % 4]; var wall := paint if st >= 6 else br
	_x("concrete", Vector3(0, -0.13, 0), Vector3(10.8, 0.30, 9.2), Color(0.62, 0.50, 0.36), false, "fblrt"); if st >= 1: _x("concrete", Vector3(0, 0.12, -0.9), Vector3(W + 0.5, 0.5, D + 0.5), GREY, true)
	if st == 0:      # marked out, dug, heaps
		for q in [Vector3(-3.8, 0, -3.8), Vector3(3.8, 0, -3.8), Vector3(3.8, 0, 2.2), Vector3(-3.8, 0, 2.2)]: _x("wood", q + Vector3(0, 0.4, 0), Vector3(0.06, 0.8, 0.06), WOOD)
		for q in [[Vector3(0, 0.6, -3.8), Vector3(7.6, 0.015, 0.015)], [Vector3(0, 0.6, 2.2), Vector3(7.6, 0.015, 0.015)], [Vector3(-3.8, 0.6, -0.8), Vector3(0.015, 0.015, 6)], [Vector3(3.8, 0.6, -0.8), Vector3(0.015, 0.015, 6)]]: _x("paint", q[0], q[1], Color(0.95, 0.3, 0.2), false, "fblrtd")
		_x("flat", Vector3(0, 0.03, -0.8), Vector3(6.8, 0.02, 5.2), Color(0.22, 0.16, 0.11), false, "t")
	for i in maxi(fl, 1 if st >= 1 else 0):
		var y := 0.37 + i * 3.0; var closed := i < fl - 1 or st >= 6; for x in [-4.1, 0.0, 4.1]: for z in [-3.9, 2.1]: _x("concrete", Vector3(x, y + 1.45, z), Vector3(0.28, 2.9, 0.28), GREY if st < 6 else paint, i == 0, "fblr")
		if i < fl: _x("concrete", Vector3(0, y + 2.94, -0.9), Vector3(W + 0.3, 0.14, D + 0.3), GREY if st < 6 else Color(0.94, 0.93, 0.89), false, "fblrtd")
		if closed:
			for z in [-3.95, 2.15]: _x("concrete" if st < 6 else "plaster", Vector3(0, y + 0.45, z), Vector3(W, 0.9, 0.16), wall if st >= 6 else br, i == 0, "fb"); _x("concrete" if st < 6 else "plaster", Vector3(0, y + 2.55, z), Vector3(W, 0.7, 0.16), wall if st >= 6 else br, false, "fbd")
			for z in [-3.95, 2.15]: for k in 5: _x("concrete" if st < 6 else "plaster", Vector3(-3.9 + k * 1.95, y + 1.55, z), Vector3(0.8, 1.35, 0.16), wall if st >= 6 else br, false, "fblr")
			for z in [-3.95, 2.15]: _x("glass" if st >= 6 else "flat", Vector3(0, y + 1.55, z * 0.995), Vector3(W - 0.4, 1.3, 0.03), Color(0.25, 0.36, 0.42, 0.7) if st >= 6 else Color(0.05, 0.05, 0.05), false, "fb")
			for x in [-4.25, 4.25]: _x("concrete" if st < 6 else "plaster", Vector3(x, y + 1.45, -0.9), Vector3(0.16, 2.9, D - 0.2), wall if st >= 6 else br, i == 0, "lr")
		if done and i > 0: _x("concrete", Vector3(2.0, y - 0.02, 2.75), Vector3(3.6, 0.12, 1.1), Color(0.92, 0.90, 0.85), false, "fblrtd"); _x("rail", Vector3(2.0, y + 0.95, 3.25), Vector3(3.6, 0.05, 0.05), STEEL, false, "fblrtd"); for k in 9: _x("rail", Vector3(0.25 + k * 0.44, y + 0.5, 3.25), Vector3(0.03, 0.9, 0.03), STEEL, false, "fblr")
	if st >= 1 and st < 6:      # rods waiting for the next floor, scaffolding of poles and planks, a hoist
		var y := 0.37 + fl * 3.0; for x in [-4.1, 0.0, 4.1]: for z in [-3.9, 2.1]: for k in 4: _b.box("metal", Vector3(x + (0.07 if k % 2 else -0.07), y + 0.4, z + (0.07 if k < 2 else -0.07)), Vector3(0.02, 0.9, 0.02), Color(0.45, 0.26, 0.16), "fblr")
		for i in 5: _x("wood", Vector3(-4.6 + i * 2.3, (y + 1.8) / 2, 3.0), Vector3(0.08, y + 1.8, 0.08), Color(0.68, 0.54, 0.30))
		for i in fl + 1: _x("wood", Vector3(0, 1.8 + i * 3.0, 2.9), Vector3(9.8, 0.06, 0.62), Color(0.60, 0.46, 0.26), false, "fblrtd"); _x("wood", Vector3(0, 2.7 + i * 3.0, 3.05), Vector3(9.8, 0.06, 0.06), Color(0.68, 0.54, 0.30), false, "fblrtd")
		_x("metal", Vector3(-4.9, y / 2 + 1.2, -0.5), Vector3(0.14, y + 2.4, 0.14), Color(0.85, 0.62, 0.08)); _x("metal", Vector3(-4.9, y + 2.3, 0.6), Vector3(0.12, 0.12, 2.6), Color(0.85, 0.62, 0.08), false, "fblrtd"); _x("wire", Vector3(-4.9, y / 2 + 1.3, 1.7), Vector3(0.02, y + 1.6, 0.02), DARK); _b.lathe("metal", Vector3(-4.9, 0.6 + (st % 3) * 1.6, 1.7), [Vector2(0.12, 0), Vector2(0.19, 0.3), Vector2(0, 0.25)], 10, DARK)
	if st < 6:
		_b.lathe("concrete", Vector3(4.2, 0, 3.6), [Vector2(1.2, 0), Vector2(0.65, 0.45), Vector2(0, 0.8)], 14, Color(0.84, 0.72, 0.50)); for i in 3: for k in 4 - i: _x("concrete", Vector3(-4.1 + k * 0.52 + i * 0.26, 0.16 + i * 0.26, 3.8), Vector3(0.5, 0.25, 0.75), br); 
		_who(Vector3(2.4, 0.03, 3.7), PI / 2, "man_tee", "sweep", {"top": Color(0.95, 0.45, 0.08)}); _who(Vector3(-2.2, 0.03, 3.8), -PI / 2, "woman_sari", "load"); if fl > 1: _who(Vector3(1.0, 1.83 + (fl - 1) * 3.0, 2.95), PI, "man_shirt", "wipe", {"top": Color(0.95, 0.45, 0.08)})
	_sign("Work in progress" if not done else "Flats to let", "Stage %d of 7" % st if not done else "Ask the owner on the first floor", Vector3(0, 1.55 if st > 0 else 1.2, 4.2 if not done else 2.32), 2.3, 0.62, Color(0.92, 0.70, 0.08) if not done else Color(0.08, 0.34, 0.24), Color(0.10, 0.09, 0.08) if not done else Color(1, 0.96, 0.86)); if not done: for x in [-0.9, 0.9]: _x("wood", Vector3(x, 0.6, 4.18), Vector3(0.07, 1.5, 0.05), WOOD)
	if done: _use(Vector3(0, 0.4, 3.2), "Flats to let", func(): main.dwell.estate())
	else: _use(Vector3(1.6, 0.3, 4.4), "Carry bricks for an hour · ₹110", func(): _shift("carrying bricks", 110), [7, 18])
