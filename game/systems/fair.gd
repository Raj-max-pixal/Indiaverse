class_name Fair extends Node3D
## Open-air life that is built on free land near the start: a farm, a fish market, a cricket ground, a small zoo, a stage, a wedding.
## Also what comes and goes: festival processions, fireworks, road works, power cuts and water in low streets.
const FESTIVALS := ["Pongal", "Holi", "Temple car festival", "Onam", "Independence Day", "Diwali", "Eid", "Christmas", "New Year", "Republic Day"]
const WISH := {"New Year": "Happy New Year! Everything will be different. Maybe.", "Republic Day": "Jai Hind! The parade starts at nine.", "Pongal": "Pongalo Pongal!", "Holi": "Happy Holi! Come here, one more colour!", "Temple car festival": "Hold the rope! Pull together!", "Onam": "Onashamsakal! The sadya is ready.", "Independence Day": "Jai Hind!", "Diwali": "Happy Diwali! Mind the rocket!", "Eid": "Eid Mubarak! Eat, eat.", "Christmas": "Merry Christmas! Take the cake."}
class Spot extends Node3D:
	var label := ""; var f := Callable(); var hours := []
	func _ready() -> void: add_to_group("interactable")
	func prompt() -> String: return label if is_visible_in_tree() and (hours.is_empty() or not Life.closing() or not DayNight.dark()) else ""
	func interact(_p: Player) -> void: f.call()
class Site extends Node3D:
	var kind := ""; var folk: Array = []; var beasts: Array = []; var r := 10.0; var name_ := ""; var call_ := ""; var _t := randf_range(3, 9); var bub: Bubble; var fair: Fair
	func _process(dt: float) -> void:
		var d: float = fair.main.player.global_position.distance_to(global_position); visible = d < ({"palace": 700, "terminus": 320, "bazaar": 190}.get(kind, 150)) and not fair.main.life.room; if not visible: return
		var near := d < 62; for q in folk: q.visible = near; q.set_process(near)
		for b in beasts: b[0].visible = d < 110; if near: fair.roam(self, b, dt)
		_t -= dt; if _t < 0 and near and call_ != "" and bub: _t = randf_range(7, 14); var l: PackedStringArray = call_.split("|"); var w := l[randi() % l.size()]; bub.put(w, 3.0); if d < 25: Voice.say(w, 40 + kind.length(), false, 1.0, true)
var main: Node
var sites: Array[Site] = []
var taken: Array = []               # [place, radius] of what others have built on free land
var parade := {}                    # {node, way, s, folk}
var works: Node3D = null            # road works
var cut := false                    # no electricity
var flood := 0.0
var _water: MeshInstance3D
var _leaves := CPUParticles3D.new()
var _fire: Array = []
var _t := 0.0
var _slow := 0.0
var _r := RandomNumberGenerator.new()
var _parade_day := -1
var _drum := AudioStreamPlayer3D.new()
func _ready() -> void:
	_drum.unit_size = 12; _drum.max_distance = 160; add_child(_drum); _water = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(170, 170); _water.mesh = q; _water.material_override = Mats.shader("shader_type spatial; render_mode depth_draw_never, cull_disabled; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ float r=sin(w.x*7.0+TIME*3.0)*sin(w.z*6.3-TIME*2.6); NORMAL=normalize((VIEW_MATRIX*vec4(r*0.06,1.0,cos(w.x*5.0+TIME*2.0)*0.05,0.0)).xyz); ALBEDO=vec3(0.10,0.085,0.06); ROUGHNESS=0.06; SPECULAR=0.7; ALPHA=0.62; }"); _water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _water.hide(); add_child(_water)
	_leaves.amount = 26; _leaves.lifetime = 6; _leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _leaves.emission_box_extents = Vector3(16, 1, 16); _leaves.gravity = Vector3(0.5, -0.9, 0.2); _leaves.initial_velocity_max = 0.5; _leaves.angular_velocity_max = 180; _leaves.angle_max = 360; var lm := QuadMesh.new(); lm.size = Vector2(0.07, 0.04); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.42, 0.36, 0.10); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; lm.material = m; _leaves.mesh = lm; add_child(_leaves)
static func festival(d: int) -> String: return FESTIVALS[(d / 3) % FESTIVALS.size()] if d % 3 == 0 and d > 0 else ""
func clear() -> void:
	for s in sites: s.queue_free()
	sites.clear(); taken.clear(); _stop_parade(); if works: works.queue_free(); works = null
	cut = false; flood = 0
## Free, nearly level land with nothing on it.
## Lakes, rivers and temple tanks lie as flat sheets above the ground: nothing may be built under them.
func _lake(p: Vector3, r: float) -> bool:
	var W := World.P.water; var c := Vector2(p.x, p.z); for i in range(0, W.size() - 2, 3):
		var a := W[i]; if absf(a.x - p.x) > 160 or absf(a.z - p.z) > 160: continue
		var t := PackedVector2Array([Vector2(a.x, a.z), Vector2(W[i + 1].x, W[i + 1].z), Vector2(W[i + 2].x, W[i + 2].z)]); if Geometry2D.is_point_in_polygon(c, t): return true
		for k in 3: if Geometry2D.get_closest_point_to_segment(c, t[k], t[(k + 1) % 3]).distance_to(c) < r: return true
	return false
## Bus yards, railway lines and runways are not in the list of buildings, and still nobody may build there.
func _busy_ground(p: Vector3, r: float) -> bool:
	var c := Vector2(p.x, p.z); for f in World.P.head.get("facilities", []): if f.has("bays") and Vector2(f.bays[1], f.bays[3]).distance_to(c) < r + Vector2(f.bays[0] * BusStand.BAY / 2, 8.0).length() + 2.0: return true
	for l in main.hubs.lines:
		for i in range(1, l.pts.size()): if Geometry2D.get_closest_point_to_segment(c, Vector2(l.pts[i - 1].x, l.pts[i - 1].z), Vector2(l.pts[i].x, l.pts[i].z)).distance_to(c) < r + 7.0: return true
	for w in World.P.head.get("runways", []): if Geometry2D.get_closest_point_to_segment(c, Vector2(w.a[0], w.a[2]), Vector2(w.b[0], w.b[2])).distance_to(c) < r + float(w.w) / 2 + 12.0: return true
	return false
func free_land(r: float, near_: float, far_: float, slope := 0.10, tight := false) -> Vector3:
	var P := World.P; var c: Vector3 = main.spawn_point()
	var gap := 2.0 if tight else 8.0; var tries := 2600 if tight else 260; for i in tries:
		var a := _r.randf() * TAU; var d := lerpf(near_, far_, float(i) / tries) + _r.randf() * 60.0; var p := c + Vector3(cos(a), 0, sin(a)) * d; if maxf(absf(p.x), absf(p.z)) > P.R - r - 20: continue
		p.y = P.height(p.x, p.z); if p.y < 0.8 and P.sea or sites.any(func(s): return s.position.distance_to(p) < s.r + r + gap) or taken.any(func(q): return q[0].distance_to(p) < q[1] + r + gap): continue
		var lo := p.y; var hi := p.y; var bad := false
		for k in 12: var q := p + Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)) * r * (1.0 if k % 2 else 0.6); var y := P.height(q.x, q.z); lo = minf(lo, y); hi = maxf(hi, y); if P.on_road(q, 2.5) or Sea.height(Vector3(q.x, y, q.z)) > y - 0.15 or k % 3 == 0 and Arrive.inside(P, q): bad = true; break
		if bad or Arrive.inside(P, p) or hi - lo > r * slope or P.on_road(p, 3.0) or _busy_ground(p, r): continue
		var ok := true; for x in [-1, 0, 1]: for z in [-1, 0, 1]: var ck := P.chunk_of(p + Vector3(x, 0, z) * (r + 14.0)); if ok and P.has_chunk(ck) and P.corners_near(ck, Vector2(p.x, p.z), r + (1.0 if tight else 10.0)) > 0: ok = false
		if not ok or P.head.facilities.any(func(f): return Vector2(f.p[0] - p.x, f.p[2] - p.z).length() < r + (6.0 if tight else 12.0)): continue
		if P.head.get("landmarks", []).any(func(l): return Vector2(l.p[0] - p.x, l.p[2] - p.z).length() < r + 45): continue
		if (P.head.get("civic", []) + P.head.get("own", [])).any(func(b): return Vector2(b[0] - p.x, b[2] - p.z).length() < r + Vector2(b[5], b[6]).length() + 2.0): continue
		var e := P.nearest(p, 8, 2); if e[0] < 0 or e[2] > 90: continue
		if _lake(p, r + 3.0): continue
		p.y = hi; return p
	return Vector3.INF
func open(P: Place) -> void:
	clear(); _r.seed = hash(P.id) + 31; if OwnPlaces.beach_at(P).size() > 0: taken.append([OwnPlaces.beach_at(P)[0], 11.0])
	if P.head.kind in ["ruins", "island"]: return
	for q in [["farm", 13.0], ["fishmarket", 7.0], ["cricket", 14.0], ["zoo", 17.0], ["stage", 9.0], ["wedding", 8.0], ["club", 12.0], ["stable", 11.0], ["camp", 11.0], ["yard", 9.0], ["custom", 10.0], ["love", 8.0], ["court", 7.0], ["cart", 6.0], ["shed", 5.0], ["shoot", 7.0], ["broker", 6.0], ["auction", 7.0], ["colony", 15.0]]:
		var at := free_land(q[1], 60, 900, 0.05 if q[0] == "colony" else 0.10); if at == Vector3.INF: at = free_land(q[1] * (1.0 if q[0] == "colony" else 0.75), 60, 1300)
		if q[0] == "colony" and (at == Vector3.INF or P.head.kind == "village"): at = Vector3.INF; continue
		if at == Vector3.INF and q[0] in ["stable", "camp"]: at = free_land(q[1], 60, 1300, 0.34)      # hill towns have no level ground, and a camp needs none
		if at == Vector3.INF: continue
		var s := Site.new(); s.kind = q[0]; s.r = q[1]; s.fair = self; s.position = at; s.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(s); sites.append(s); _level(s); call("_make_" + q[0], s)
	Palace.place(self); Terminus.place(self); Bazaar.place(self); Hire.place(self)
## Every city has a temple. It is called when all others have their land (Culture.arrive), and it leaves the dice as they were: everything else keeps the place it had.
func _temple() -> void:
	if World.P == null or site("temple"): return
	var dice := _r.state; _place_temple(); _r.state = dice
func _place_temple() -> void:
	_r.seed = hash(World.P.id) + 777; var at := Vector3.INF; for q in [[50.0, 600.0, 0.10], [50.0, 700.0, 0.24], [60.0, 1500.0, 0.14], [60.0, 2600.0, 0.24], [40.0, 4000.0, 0.40]]: if at == Vector3.INF: at = free_land(17.5, q[0], q[1], q[2])
	for q in [[1300.0, 0.14], [2600.0, 0.30]]: if at == Vector3.INF: at = free_land(17.5, 40.0, q[0], q[1], true)      # a crowded old town: between the houses, wall to wall
	if at == Vector3.INF: print("no land for a temple in ", World.P.id); return
	var s := Site.new(); s.kind = "temple"; s.r = 17.5; s.fair = self; s.position = at; s.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(s); sites.append(s); _level(s); TempleSite.make(self, s)
## No tree stands in the middle of what we build, and where the floor is laid no grass comes through.
func _level(s: Site) -> void:
	var P := World.P; var o := s.position; var r := s.r - 0.5; for i in range(0, P.trees.size(), 5): if absf(P.trees[i] - o.x) < r and absf(P.trees[i + 2] - o.z) < r and Vector2(P.trees[i] - o.x, P.trees[i + 2] - o.z).length() < r: P.trees[i + 4] = 0.0
	if not s.kind in ["love", "court", "custom", "shed", "colony", "auction", "palace", "broker", "bazaar", "terminus", "temple", "cycles"] and not (s.kind == "cart" and Ventures.level() >= 2): return
	var n := int(s.r / P.G) + 1; var cx := roundi((o.x + P.R) / P.G); var cz := roundi((o.z + P.R) / P.G); for x in range(-n, n + 1): for z in range(-n, n + 1): if Vector2(x, z).length() * P.G < s.r and cx + x >= 0 and cz + z >= 0 and cx + x < P.N and cz + z < P.N: P.hard[(cz + z) * P.N + cx + x] = 16
func _make_love(s: Site) -> void: Around.make_love(self, s)
func _make_colony(s: Site) -> void: Colony.make(self, s)
func _make_shoot(s: Site) -> void: Shoot.make_set(self, s)
func _make_broker(s: Site) -> void: Broker.make(self, s)
func _make_auction(s: Site) -> void: Auction.make(self, s)
func _make_cart(s: Site) -> void: Ventures.make_cart(self, s)
func _make_shed(s: Site) -> void: Ventures.make_shed(self, s)
func _make_court(s: Site) -> void: Around.make_court(self, s)
func _make_custom(_s: Site) -> void: pass      # filled by Customs with what this state is known for
func site(k: String) -> Site:
	for s in sites: if s.kind == k: return s
	return null
# --- building ------------------------------------------------------------------------
func _y(s: Site, x: float, z: float) -> float: return World.P.height(s.position.x + x, s.position.z + z) - s.position.y
func _man(s: Site, x: float, z: float, yaw: float, look := "", act := "", sit := 0.0, tint := {}) -> Interior.Person:
	var L: String = look if look != "" else ["man_shirt", "woman_sari", "man_veshti", "woman_kurta", "man_tee", "woman_elder"][_r.randi() % 6]; var q := Interior.Person.new(); var t := {"skin": Npc.SKINS[_r.randi() % 4]}; for k in Npc.LOOKS[L]: t[k] = Npc.LOOKS[L][k][_r.randi() % Npc.LOOKS[L][k].size()]
	t.merge(tint, true); q.rig = CharacterRig.make(L, t); q.add_child(q.rig); q.position = Vector3(x, _y(s, x, z), z); q.yaw = yaw; q.rotation.y = yaw; q.act = act; q.sit = sit; q.player = main.player; s.add_child(q); s.folk.append(q); return q
func _spot(s: Site, x: float, z: float, label: String, f: Callable, hours := []) -> void: var q := Spot.new(); q.label = label; q.f = f; q.hours = hours; q.position = Vector3(x, _y(s, x, z), z); s.add_child(q)
func _mesh(s: Node3D, b: MeshBuilder) -> void: var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 160; s.add_child(m)
func _beast(s: Site, k: String, x: float, z: float, w: float, h: float, coat := 0) -> void: var a := Animal.make(k, coat); a.position = Vector3(x, _y(s, x, z), z); a.rotation.y = _r.randf() * TAU; s.add_child(a); s.beasts.append([a, Vector2(x, z), Vector2(w, h), Vector2(x, z), 0.0, 0.0])
func _voice(s: Site, n: Node3D, t: String) -> void: s.call_ = t; s.bub = Bubble.on(n, 2.0)
func _sign(s: Site, t: String, x: float, z: float, yaw: float, w := 2.6) -> void:
	var b := MeshBuilder.new(); var y := _y(s, x, z); b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z)); for q in [-w / 2 + 0.1, w / 2 - 0.1]: b.box("wood", Vector3(q, 1.0, 0), Vector3(0.08, 2.0, 0.08), Color(0.36, 0.24, 0.14), "fblr")
	b.box("signpaint", Vector3(0, 1.75, 0.02), Vector3(w, 0.6, 0.06), Color(0.10, 0.30, 0.22), "fblrtd"); _mesh(s, b); var l := Label3D.new(); l.text = t; l.font = Style.font(false, 700); l.font_size = 64; l.pixel_size = minf(0.005, w * 0.9 / maxf(1, l.font.get_string_size(t, 0, -1, 64).x)); l.position = Vector3(x, y + 1.75, z) + Vector3(sin(yaw), 0, cos(yaw)) * 0.06; l.rotation.y = yaw; l.outline_size = 0; l.double_sided = false; s.add_child(l)
func _fence(b: MeshBuilder, s: Site, x0: float, z0: float, x1: float, z1: float, h := 1.3) -> void:
	for q in [[x0, z0, x1, z0], [x1, z0, x1, z1], [x1, z1, x0, z1], [x0, z1, x0, z0]]:
		var a := Vector2(q[0], q[1]); var c := Vector2(q[2], q[3]); var n := maxi(1, int(a.distance_to(c) / 1.6))
		for i in n: var p := a.lerp(c, float(i) / n); var p2 := a.lerp(c, float(i + 1) / n); var y := _y(s, p.x, p.y); b.box("rail", Vector3(p.x, y + h / 2, p.y), Vector3(0.06, h, 0.06), Color(0.30, 0.34, 0.30), "fblr"); for hh in [0.3, 0.6, 0.95]: var m := (p + p2) / 2; b.box("rail", Vector3(m.x, (y + _y(s, p2.x, p2.y)) / 2 + h * hh, m.y), Vector3(absf(p2.x - p.x) + 0.03, 0.03, absf(p2.y - p.y) + 0.03), Color(0.42, 0.46, 0.42), "fblrtd")
	var bd := StaticBody3D.new(); bd.collision_layer = 16; bd.collision_mask = 0; for q in [[x0, z0, x1, z0], [x1, z0, x1, z1], [x1, z1, x0, z1], [x0, z1, x0, z0]]: var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(absf(q[2] - q[0]) + 0.1, 2.4, absf(q[3] - q[1]) + 0.1); cs.shape = bx; cs.position = Vector3((q[0] + q[2]) / 2, _y(s, (q[0] + q[2]) / 2, (q[1] + q[3]) / 2) + 1.0, (q[1] + q[3]) / 2); bd.add_child(cs)
	s.add_child(bd)
func _shed(b: MeshBuilder, x: float, y: float, z: float, w: float, d: float, h: float, c: Color) -> void:
	for sx in [-1, 1]: for sz in [-1, 1]: b.box("wood", Vector3(x + sx * w / 2, y + h / 2, z + sz * d / 2), Vector3(0.10, h, 0.10), Color(0.42, 0.29, 0.17), "fblr")
	for k in [-1, 1]: b.quad("cloth", Vector3(x - w / 2 - 0.4, y + h - 0.1, z + k * (d / 2 + 0.4)), Vector3(x + w / 2 + 0.4, y + h - 0.1, z + k * (d / 2 + 0.4)), Vector3(x + w / 2 + 0.4, y + h + 0.7, z), Vector3(x - w / 2 - 0.4, y + h + 0.7, z), c); b.quad("cloth", Vector3(x + w / 2 + 0.4, y + h - 0.11, z + k * (d / 2 + 0.4)), Vector3(x - w / 2 - 0.4, y + h - 0.11, z + k * (d / 2 + 0.4)), Vector3(x - w / 2 - 0.4, y + h + 0.69, z), Vector3(x + w / 2 + 0.4, y + h + 0.69, z), c.darkened(0.3))
# --- farm ---------------------------------------------------------------------------------
var _crop: MeshInstance3D
static func field() -> Dictionary:
	var F: Dictionary = GameState.more.get("farm", {}); GameState.more["farm"] = F; var id := World.P.id; if not F.has(id): F[id] = {"st": 3, "day": GameState.day, "milk": -1, "eggs": -1, "water": 0, "care": 0}
	return F[id]
func _make_farm(s: Site) -> void:
	var k := s.r / 13.0; var b := MeshBuilder.new(); for i in 13: var z := (-9.0 + i * 0.85) * k; b.box("flat", Vector3(-3.4 * k, _y(s, -3.4 * k, z) + 0.04, z), Vector3(11.5 * k, 0.16, 0.42), Color(0.19, 0.125, 0.075), "fblrt")
	_shed(b, 7.5 * k, _y(s, 7.5 * k, -6 * k), -6 * k, 5, 4, 2.4, Color(0.50, 0.40, 0.22)); for i in 5: b.lathe("cloth", Vector3((5.6 + i * 0.75) * k, _y(s, 7 * k, -7 * k), -7.2 * k), [Vector2(0, 0), Vector2(0.30, 0.02), Vector2(0.33, 0.35), Vector2(0.16, 0.62), Vector2(0, 0.66)], 10, Color(0.72, 0.62, 0.42))
	b.lathe("cloth", Vector3(9.4 * k, _y(s, 9.4 * k, 2 * k), 2 * k), [Vector2(1.5, 0), Vector2(1.6, 0.7), Vector2(1.0, 2.0), Vector2(0, 2.7)], 16, Color(0.72, 0.60, 0.28)); _fence(b, s, 3.6 * k, 4.4 * k, 11.5 * k, 11.5 * k, 1.1); _mesh(s, b); _sign(s, "Muthu's farm", 2.6 * k, 9.6 * k, 0, 2.2)
	_beast(s, "cow", 6 * k, 7 * k, 1.8, 2.0); _beast(s, "buffalo", 9.4 * k, 8.4 * k, 1.4, 2.0); for i in 4: _beast(s, "hen", (4.4 + i) * k, (-2.4 + 0.6 * i) * k, 2.2, 2.0, i)
	var m := _man(s, 5.6 * k, -3.6 * k, 0, "man_veshti", "akimbo"); _voice(s, m, "Rice, milk, eggs! From the field, not from the freezer!|Rain is coming. I can smell it.|Who left the gate open?"); _man(s, -6 * k, -4 * k, 1.0, "woman_sari", "sweep"); _crop = MeshInstance3D.new(); s.add_child(_crop); _grow(s)
	_spot(s, 5.6 * k, -2.4 * k, "Talk to the farmer", _farmer); _spot(s, 3.0 * k, -3 * k, "Work in the field", _field_work); _spot(s, 3.0 * k, 7.0 * k, "Milk the cow", _milk); _spot(s, 4.9 * k, -1.0 * k, "Look for eggs", _eggs)
func _grow(s: Site) -> void:
	var st := int(field().st); var k := s.r / 13.0; var b := MeshBuilder.new(); var h: float = [0.0, 0.10, 0.35, 0.72][clampi(st, 0, 3)]; var c: Color = Color(0.30, 0.52, 0.12) if st < 3 else Color(0.70, 0.58, 0.20)
	if st > 0: for i in 13: for j in 24: var x := (-9.0 + j * 0.48) * k + _r.randf() * 0.1; var z := (-9.0 + i * 0.85) * k; var y := _y(s, x, z) + 0.1; for a in 6: var g := a * 1.05 + j * 1.7 + i; var d := Vector3(cos(g), 0, sin(g)); var n := Vector3(-d.z, 0, d.x) * 0.016; var o := Vector3(x, y, z) + d * 0.05; var m := o + Vector3.UP * h * 0.72 + d * 0.06; var e := o + Vector3.UP * h * (0.74 if st == 3 else 1.0) + d * (0.30 if st == 3 else 0.14) * minf(1.0, h * 2.0); var q := c.darkened(_r.randf() * 0.3); b.quad("cloth", o - n, o + n, m + n, m - n, q.darkened(0.12)); b.quad("cloth", m - n, m + n, e + n * (1.6 if st == 3 else 0.2), e - n * (1.6 if st == 3 else 0.2), q)
	if st == 0: b.box("flat", Vector3(0, -3, 0), Vector3.ONE * 0.01, c)
	_crop.mesh = b.commit(); _crop.visibility_range_end = 90
func _farmer() -> void:
	var L: Life = main.life; var o := []; for id in ["rice", "milk", "eggs", "seeds", "feed", "coconut"]: o.append(["Buy: %s · ₹%d" % [Goods.info(id).n, int(Goods.info(id).p * 0.8)], func(): if L.pay(int(Goods.info(id).p * 0.8), Goods.info(id).n): Goods.give(id); GameState.toast.emit(Goods.info(id).n, "He puts it in your bag himself.")])
	for id in ["rice", "milk", "eggs"]: if Goods.count(id) > 0: o.append(["Sell: %s · ₹%d" % [Goods.info(id).n, int(Goods.info(id).p * 0.6)], func(): if Goods.count(id) > 0: Goods.take(id); GameState.coins += int(Goods.info(id).p * 0.6); Sfx.play("coin", -8)])
	L._list("Muthu, farmer", ["The field is empty. Sow it, if you know which end of the seed goes down.", "Small still. Water it every day.", "Nearly there. Two good days.", "Ready! Cut it before the birds hold a feast."][clampi(int(field().st), 0, 3)], o)
func _field_work() -> void:
	var F := field(); var st := int(F.st); var s := site("farm")
	if st == 3: main.play.begin("plough", [], func(q: float): F.st = 0; F.day = GameState.day; var n := 1 + int(q * 3); Goods.give("rice", n); GameState.count("harvest"); _grow(s); GameState.toast.emit("Harvest", "%d sacks of rice for you." % n))
	elif st == 0:
		if Goods.count("seeds") == 0: GameState.toast.emit("No seeds", "The farmer and the village shop sell paddy seeds."); return
		main.play.begin("plough", [], func(_q: float): Goods.take("seeds"); F.st = 1; F.day = GameState.day; F.care = 0; GameState.count("sow"); _grow(s); GameState.toast.emit("Sown", "It needs two days, and water."))
	elif int(F.water) == GameState.day: GameState.toast.emit("Watered already", "Too much water and it drowns.")
	else: main.life._do("sweep", 4.0, func(): F.water = GameState.day; F.care = int(F.care) + 1; GameState.toast.emit("Watered", "The rows drink."))
func _milk() -> void:
	var F := field(); if int(F.milk) == GameState.day: GameState.toast.emit("Tomorrow again", "She gave what she had."); return
	main.play.begin("milk", [], func(q: float): if q >= 0.4: F.milk = GameState.day; Goods.give("milk", 1 + int(q * 2)); GameState.toast.emit("Warm milk", "In your bag.") else: Sfx.play("moo", -4); GameState.toast.emit("She walked away", "Your hands were cold."))
func _eggs() -> void:
	var F := field(); if int(F.eggs) == GameState.day: GameState.toast.emit("No more eggs", "The hens are on a break."); return
	F.eggs = GameState.day; Goods.give("eggs"); Sfx.play("cluck", -4); GameState.toast.emit("A dozen eggs", "Found under the hay.")
func use(what: String) -> String:
	var s := site("farm"); if s and main.player.global_position.distance_to(s.global_position) < 16: if what == "seeds": _field_work.call_deferred(); return ""
	if what == "feed": for q in sites: for b in q.beasts: if b[0].global_position.distance_to(main.player.global_position) < 4: Goods.take("feed"); return feed(b)
	return "Use it at a farm%s." % (", %d m from here" % int(main.player.global_position.distance_to(s.global_position)) if s else "")
func feed(b: Array) -> String: b[0].act = "eat"; b[4] = 6.0; Sfx.at(b[0].k.sound, b[0].global_position, -4); GameState.count("feed"); return "The %s eats from your hand." % b[0].k.name
# --- fish market --------------------------------------------------------------------------------
const FISH := [["Sardines, a kilo", 140], ["Mackerel, a kilo", 260], ["Pomfret", 520], ["Seer fish steak", 700], ["Prawns, half a kilo", 340], ["Crab, two pieces", 380], ["Dried anchovies", 110]]
func _make_fishmarket(s: Site) -> void:
	var b := MeshBuilder.new(); for i in 3: var x := -3.6 + i * 3.6; var y := _y(s, x, 0); _shed(b, x, y, 0, 2.6, 2.0, 2.2, [Color(0.10, 0.35, 0.62), Color(0.78, 0.55, 0.10), Color(0.62, 0.12, 0.10)][i]); b.box("tile", Vector3(x, y + 0.40, 0.3), Vector3(2.3, 0.8, 1.0), Color(0.78, 0.82, 0.82), "fblrt")
	for i in 3: var x := -3.6 + i * 3.6; var y := _y(s, x, 0) + 0.81; for a in 7: for c in 3: var f := Vector3(x - 0.95 + a * 0.31, y + 0.03, -0.02 + c * 0.30); b.xf = Transform3D(Basis(Vector3.UP, 0.3 * sin(a * 3.0 + c)), f); b.lathe("gloss", Vector3.ZERO, [Vector2(0, 0), Vector2(0.055, 0.01), Vector2(0.05, 0.035), Vector2(0, 0.045)], 8, [Color(0.62, 0.68, 0.72), Color(0.45, 0.55, 0.62), Color(0.80, 0.42, 0.32)][(a + i) % 3]); b.box("gloss", Vector3(0, 0.02, -0.12), Vector3(0.05, 0.03, 0.18), [Color(0.62, 0.68, 0.72), Color(0.45, 0.55, 0.62), Color(0.80, 0.42, 0.32)][(a + i) % 3], "fblrt")
	b.xf = Transform3D(); _mesh(s, b); _sign(s, "Meen market · Fresh fish", 0, 3.6, 0, 3.4); var who := []; for i in 3: who.append(_man(s, -3.6 + i * 3.6, -0.6, 0, ["woman_sari", "man_shirt", "woman_elder"][i], ["shout", "", "akimbo"][i])); _spot(s, -3.6 + i * 3.6, 1.3, "Buy or sell fish", _fishwife, [5, 21])
	for i in 9: var t := i * 0.7 - 2.8; _man(s, t * 1.25, 1.9 + 0.7 * absf(sin(i * 2.1)), PI + 0.3 * sin(i), "", ["point", "", "argue", "", "talk", "look", ""][i % 7])
	_voice(s, who[0], "Meen! Meen! Just now from the boat!|Pomfret, five hundred! For you four-eighty!|Don't press it, sister, it is already dead!|Last basket, last basket!")
func _fishwife() -> void:
	var L: Life = main.life; var k := 0.8 + 0.4 * absf(sin(GameState.day * 1.7)); var o := []; var mine := SeaLife.catch_(); if mine.size() > 0: var sum := 0; for q in mine: sum += int(q[1]); o.append(["Sell your catch: %d fish · ₹%d" % [mine.size(), sum], _sell_catch.bind(mine, sum)])
	for q in FISH: var p := int(q[1] * k / 10) * 10; o.append(["%s · ₹%d" % [q[0], p], _haggle.bind(q[0], p)])
	L._list("Mary, fish seller", "Look at the eyes, look at the eyes! Clear like a child's. How much do you want?", o)
func _sell_catch(mine: Array, sum: int) -> void:
	for q in mine: Goods.take(q[2])
	GameState.coins += sum; main.life.note("Fish sold", sum); Sfx.play("coin", -6); main.life.close(); GameState.toast.emit("Sold", "She counts wet notes into your hand.")
func _haggle(n: String, p: int) -> void:
	var L: Life = main.life; var buy := func(c: int): if L.pay(c, n): Goods.give("fishes"); L.close(); GameState.count("fishbuy"); GameState.toast.emit(n, "Cleaned, cut and wrapped in yesterday's news.")
	L.ask("Mary, fish seller", "%s, ₹%d. Fixed price." % [n, p], [["Take it · ₹%d" % p, buy.bind(p)], ["₹%d, and I come every week" % int(p * 0.8), func(): if randf() < 0.55: buy.call(int(p * 0.8)) else: L.ask("Mary, fish seller", "Everybody comes every week! ₹%d, last word." % int(p * 0.93), [["All right", buy.bind(int(p * 0.93))], ["Leave it", L.close]])], ["Too much", L.close]])
# --- ground, zoo, stage, wedding -------------------------------------------------------------------
func _make_cricket(s: Site) -> void:
	var b := MeshBuilder.new(); var y := _y(s, 0, 0); b.box("flat", Vector3(0, y + 0.015, 0), Vector3(2.4, 0.03, 17), Color(0.56, 0.44, 0.28), "t"); for z in [-8.0, 8.0]: for x in [-0.11, 0.0, 0.11]: b.lathe("wood", Vector3(x, _y(s, 0, z), z), [Vector2(0.018, 0), Vector2(0.018, 0.72), Vector2(0, 0.73)], 8, Color(0.86, 0.72, 0.48))
	for z in [-7.0, 7.0]: b.box("flat", Vector3(0, _y(s, 0, z) + 0.034, z), Vector3(2.4, 0.005, 0.06), Color(0.95, 0.95, 0.92), "t")
	for x in [-1.8, 1.8]: b.box("rail", Vector3(s.r * 0.8, _y(s, s.r * 0.8, x) + 1.05, x), Vector3(0.09, 2.1, 0.09), Color.WHITE, "fblr")
	b.box("rail", Vector3(s.r * 0.8, _y(s, s.r * 0.8, 0) + 2.1, 0), Vector3(0.09, 0.09, 3.7), Color.WHITE, "fblrtd"); _mesh(s, b); _sign(s, "Boys' ground: cricket and football", -s.r * 0.7, s.r * 0.6, 0.6, 3.4)
	var w := {"top": Color(0.10, 0.30, 0.66)}; var bow := _man(s, 0.6, 8.8, PI, "man_tee", "bowl", 0, w); for i in 7: var a := i * 0.9 + 0.4; _man(s, cos(a) * s.r * 0.62, sin(a) * s.r * 0.62, -a - PI / 2, "man_tee", ["look", "clap", "", "akimbo"][i % 4], 0, w if i % 2 else {})
	_voice(s, bow, "Come on, one more over!|Out! Out! Ask anybody!|The ball is in Mani uncle's garden again.|Who wants to bat?"); _spot(s, 0.8, -7.4, "Bat an over, or the street cup", func(): main.life.ask("The bowler", "One over for fun, or for the cup?", [["One over for fun", func(): main.life.close(); main.play.begin("cricket", [])], ["The street cup", func(): main.life.close(); main.whispers.board()], ["Not now", main.life.close]]), [6, 19]); _spot(s, s.r * 0.8 - 5.0, 0, "Take five penalties", func(): main.play.begin("football", []), [6, 19])
## A small sports ground: a net, a table-tennis table, an archery butt, and stone tables for chess and carrom under a roof.
func _make_club(s: Site) -> void:
	var k := s.r / 12.0; var b := MeshBuilder.new(); var wood := Color(0.40, 0.26, 0.15); var y := _y(s, -5 * k, 0); b.box("flat", Vector3(-5 * k, y + 0.03, 0), Vector3(5.2, 0.05, 11.0), Color(0.16, 0.42, 0.34), "t")
	for q in [[-5 * k - 2.45, 0.0, 0.05, 10.6], [-5 * k + 2.45, 0.0, 0.05, 10.6]]: b.box("flat", Vector3(q[0], y + 0.062, q[1]), Vector3(q[2], 0.004, q[3]), Color(0.95, 0.95, 0.92), "t")
	for z in [-5.3, -1.9, 1.9, 5.3]: b.box("flat", Vector3(-5 * k, y + 0.062, z), Vector3(4.9, 0.004, 0.05), Color(0.95, 0.95, 0.92), "t")
	for x in [-2.7, 2.7]: b.box("rail", Vector3(-5 * k + x, y + 0.8, 0), Vector3(0.06, 1.6, 0.06), Color(0.2, 0.2, 0.22), "fblr")
	for i in 9: b.box("cloth", Vector3(-5 * k, y + 0.85 + i * 0.085, 0), Vector3(5.4, 0.008 if i < 8 else 0.05, 0.012), Color(0.92, 0.92, 0.90), "fbt")
	for i in 28: b.box("cloth", Vector3(-5 * k - 2.7 + i * 0.2, y + 1.2, 0), Vector3(0.008, 0.72, 0.008), Color(0.85, 0.85, 0.83), "fb")
	var y2 := _y(s, 3 * k, -5 * k); b.box("gloss", Vector3(3 * k, y2 + 0.75, -5 * k), Vector3(2.74, 0.05, 1.52), Color(0.06, 0.20, 0.46), "fblrtd"); b.box("flat", Vector3(3 * k, y2 + 0.778, -5 * k), Vector3(2.70, 0.003, 0.02), Color.WHITE, "t"); b.box("cloth", Vector3(3 * k, y2 + 0.85, -5 * k), Vector3(0.02, 0.15, 1.7), Color(0.9, 0.9, 0.9), "lrt")
	for sx in [-1.1, 1.1]: for sz in [-0.55, 0.55]: b.box("rail", Vector3(3 * k + sx, y2 + 0.37, -5 * k + sz), Vector3(0.05, 0.74, 0.05), Color(0.25, 0.25, 0.27), "fblr")
	var y3 := _y(s, 4 * k, 4 * k); _shed(b, 4 * k, y3, 4 * k, 5.6, 3.0, 2.6, Color(0.55, 0.20, 0.14))
	for i in 2: var x := 4 * k - 1.4 + i * 2.8; b.box("flat", Vector3(x, y3 + 0.36, 4 * k), Vector3(0.3, 0.72, 0.3), Color(0.60, 0.58, 0.54), "fblr"); b.box("flat", Vector3(x, y3 + 0.75, 4 * k), Vector3(0.95, 0.07, 0.95), Color(0.66, 0.64, 0.60), "fblrtd"); for z in [-0.95, 0.95]: b.box("flat", Vector3(x, y3 + 0.22, 4 * k + z), Vector3(0.9, 0.44, 0.34), Color(0.60, 0.58, 0.54), "fblrt")
	for i in 64: if (i % 8 + i / 8) % 2: b.box("paint", Vector3(4 * k - 1.4 - 0.35 + (i % 8) * 0.1, y3 + 0.788, 4 * k - 0.35 + (i / 8) * 0.1), Vector3(0.1, 0.004, 0.1), Color(0.12, 0.10, 0.10), "t")
	b.box("wood", Vector3(4 * k + 1.4, y3 + 0.80, 4 * k), Vector3(0.74, 0.04, 0.74), Color(0.86, 0.68, 0.42), "fblrt"); var y4 := _y(s, 0, 9 * k); for i in 5: b.lathe("paint", Vector3(0, y4 + 1.25, 9 * k), [Vector2(0.62 - i * 0.12, 0.0), Vector2(0.0, 0.0)], 24, Color.WHITE) if false else null
	for i in 5: b.box("paint", Vector3(0, y4 + 1.25, 9 * k - 0.06 - i * 0.004), Vector3(1.24 - i * 0.24, 1.24 - i * 0.24, 0.02), [Color(0.95, 0.95, 0.95), Color(0.1, 0.1, 0.1), Color(0.15, 0.4, 0.75), Color(0.8, 0.12, 0.1), Color(0.95, 0.78, 0.15)][i], "fb")
	for x in [-0.5, 0.5]: b.box("wood", Vector3(x, y4 + 0.75, 9 * k + 0.1), Vector3(0.09, 1.5, 0.09), wood, "fblr")
	_mesh(s, b); _sign(s, "Sports ground · everybody may play", -s.r * 0.75, -s.r * 0.62, 0.5, 3.6)
	var a := _man(s, -5 * k, -4.4, 0, "man_tee", "wave", 0, {"top": Color(0.9, 0.45, 0.08)}); _man(s, -5 * k - 0.8, 4.2, PI, "woman_tee", "", 0); _man(s, 3 * k + 2.0, -5 * k, -PI / 2, "man_tee", "", 0); _man(s, 4 * k - 1.4, 4 * k + 0.95, PI, "man_elder" if Npc.LOOKS.has("man_elder") else "man_veshti", "", 1.0); _man(s, 4 * k + 1.4, 4 * k + 0.95, PI, "man_shirt", "", 1.0); _man(s, 1.4, 1.0, 0, "woman_kurta", "look")
	_voice(s, a, "One short! Who is coming?|That was out. OUT!|Loser buys the tea!|Next game in two minutes!"); var S: Sport = main.sport; var H := [6, 21]
	_spot(s, -5 * k, -3.0, "Play badminton · ₹20", S.begin.bind("badminton", "Sana", 0.5), H); _spot(s, -5 * k + 1.8, 3.0, "Play volleyball", S.begin.bind("volleyball", "The other side", 0.5), H); _spot(s, 3 * k - 2.0, -5 * k, "Play table tennis · ₹10", S.begin.bind("tabletennis", "Imran", 0.5), H)
	_spot(s, 4 * k - 1.4, 4 * k - 1.2, "Play chess with Selvam", S.begin.bind("chess", "Selvam", 0.55), H); _spot(s, 4 * k + 1.4, 4 * k - 1.2, "Play carrom · ₹10", S.begin.bind("carrom", "Mani", 0.5), H); _spot(s, 0, 2.4, "Archery · ₹30", S.begin.bind("archery", "Vetri", 0.5), H)
func _make_yard(s: Site) -> void: main.rounds.make_yard(s)
func _make_stable(s: Site) -> void: main.outdoors.make_stable(s)
func _make_camp(s: Site) -> void: main.outdoors.make_camp(s); Forest.hut(self, s)
func _make_zoo(s: Site) -> void:
	var b := MeshBuilder.new(); var k := s.r / 17.0; var L := [["tiger", "Bengal tiger", 1], ["elephant", "Asian elephant", 1], ["deer", "Spotted deer", 3], ["leopard", "Leopard", 1], ["camel", "Camel", 1], ["peacock", "Peacock", 2], ["monkey", "Bonnet macaque", 4], ["horse", "Marwari horse", 1]]
	for i in L.size():
		var cx := (-11.4 + (i % 4) * 7.6) * k; var cz := (-6.2 if i < 4 else 6.2) * k; var hx := 3.4 * k; var hz := 3.6 * k; _fence(b, s, cx - hx, cz - hz, cx + hx, cz + hz, 2.2 if L[i][0] in ["tiger", "leopard", "monkey"] else 1.4); b.box("flat", Vector3(cx + hx * 0.55, _y(s, cx + hx * 0.55, cz) + 0.12, cz), Vector3(1.1, 0.24, 0.6), Color(0.52, 0.50, 0.46), "fblrt"); b.box("gloss", Vector3(cx + hx * 0.55, _y(s, cx + hx * 0.55, cz) + 0.23, cz), Vector3(0.95, 0.03, 0.45), Color(0.10, 0.22, 0.26), "t")
		for n in L[i][2]: _beast(s, L[i][0], cx + (n - 1) * 1.2 * k, cz + (n % 2) * 1.2, hx - 1.3, hz - 1.4, n)
		var z := cz + (hz + 0.35) * (1 if i < 4 else -1); _sign(s, L[i][1], cx - hx * 0.4, z, 0.0 if i < 4 else PI, 1.7); _spot(s, cx + 0.8, z + (0.7 if i < 4 else -0.7), "Feed: %s · ₹20" % L[i][1], _feed_zoo.bind(s, L[i][0]), [8, 19])
	_mesh(s, b); _sign(s, "Small zoo · open 8 to 19", -s.r * 0.95, 0, PI / 2, 3.2); for i in 6: _man(s, (-10 + i * 4) * k, (0.8 if i % 2 else -0.8), 0.0 if i % 2 else PI, "", ["selfie", "point", "look", ""][i % 4])
	var keeper := _man(s, -s.r * 0.9, 1.6, -PI / 2, "man_shirt", "", 0, {"top": Color(0.36, 0.40, 0.24), "bottom": Color(0.30, 0.26, 0.18)}); _voice(s, keeper, "Do not put your hand inside, sir!|Feeding time, feeding time!|The tiger slept, the tiger will sleep. That is his job.")
func _feed_zoo(s: Site, k: String) -> void:
	if not main.life.pay(20, "Animal feed"): return
	for b in s.beasts: if b[0].kind == k: feed(b)
	GameState.toast.emit("Fed", {"tiger": "One swallow. He looks at you, thinking about the next one.", "elephant": "The trunk takes it very politely.", "monkey": "They took the food. And the packet.", "peacock": "It opens its tail, but only for the peahen."}.get(k, "It eats from the trough and flicks an ear."))
func _make_stage(s: Site) -> void:
	var b := MeshBuilder.new(); var y := _y(s, 0, -s.r * 0.5); var z := -s.r * 0.5; b.box("wood", Vector3(0, y + 0.5, z), Vector3(9, 1.0, 4.4), Color(0.24, 0.16, 0.12), "fblrt"); b.box("cloth", Vector3(0, y + 2.9, z - 2.1), Vector3(9, 3.9, 0.08), Color(0.46, 0.06, 0.14), "fb"); for x in [-4.6, 4.6]: b.box("rail", Vector3(x, y + 2.6, z + 1.9), Vector3(0.14, 5.2, 0.14), Color(0.6, 0.6, 0.62), "fblr"); b.box("cloth", Vector3(x * 1.12, y + 1.4, z + 2.1), Vector3(1.0, 2.8, 0.9), Color(0.05, 0.05, 0.06), "fblrt")
	b.box("rail", Vector3(0, y + 5.2, z + 1.9), Vector3(9.4, 0.14, 0.14), Color(0.6, 0.6, 0.62), "fblrtd"); for i in 9: b.box("room_light", Vector3(-4 + i, y + 5.05, z + 1.95), Vector3(0.22, 0.16, 0.16), [Color(1, 0.3, 0.2), Color(1, 0.8, 0.2), Color(0.3, 0.6, 1)][i % 3], "fd"); _mesh(s, b)
	var bd := StaticBody3D.new(); bd.collision_layer = 16; bd.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(9, 1, 4.4); cs.shape = bx; cs.position = Vector3(0, y + 0.5, z); bd.add_child(cs); s.add_child(bd)
	var sing := _man(s, 0, z + 0.6, 0, "woman_sari", "mic"); sing.position.y = y + 1.0; sing.rig.hold("mic"); for q in [[-2.4, "man_shirt", "drum"], [2.4, "man_tee", "dance"]]: var m := _man(s, q[0], z, 0, q[1], q[2]); m.position.y = y + 1.0
	for i in 12: _man(s, -4 + (i % 6) * 1.6 + 0.3 * sin(i), s.r * 0.15 + int(i / 6) * 1.5, PI, "", ["clap", "wave", "dance", "film"][i % 4]); _sign(s, "Open-air concert, every evening", -s.r * 0.7, s.r * 0.7, 0.4, 3.4)
	_voice(s, sing, "Thank you, %s! One more song!|Everybody, hands up!|This one is for the back row!" % World.P.head.name); _spot(s, 0, s.r * 0.55, "Join the crowd", func(): main.play.begin("concert", []), [17, 24]); _spot(s, 3.4, z + 2.9, "Ask to sing one song", func(): main.play.begin("sing", []), [17, 24])
	Revel.dress(self, s)
## The plastic chair of every function in this country, looking to -z.
func _chair(b: MeshBuilder, p: Vector3, c: Color) -> void:
	b.box("gloss", p + Vector3(0, 0.42, 0), Vector3(0.44, 0.03, 0.42), c, "fblrtd"); for x in [-0.19, 0.19]: b.box("gloss", p + Vector3(x, 0.21, -0.17), Vector3(0.045, 0.42, 0.045), c, "fblr"); b.box("gloss", p + Vector3(x, 0.42, 0.19), Vector3(0.045, 0.84, 0.045), c, "fblr"); b.box("gloss", p + Vector3(x, 0.62, 0.0), Vector3(0.05, 0.03, 0.40), c, "fblrtd"); b.box("gloss", p + Vector3(x, 0.52, -0.17), Vector3(0.04, 0.20, 0.04), c, "fblr")
	for x in [-0.10, 0.0, 0.10]: b.box("gloss", p + Vector3(x, 0.63, 0.20), Vector3(0.055, 0.36, 0.02), c, "fblr")
	b.box("gloss", p + Vector3(0, 0.84, 0.20), Vector3(0.44, 0.09, 0.03), c, "fblrtd")
func _make_wedding(s: Site) -> void:
	var b := MeshBuilder.new(); var y := _y(s, 0, -3); _shed(b, 0, y, -3, 6.4, 4.0, 2.9, Color(0.86, 0.60, 0.08)); b.box("cloth", Vector3(0, y + 0.10, -3), Vector3(6.0, 0.2, 3.6), Color(0.62, 0.06, 0.10), "fblrt"); for i in 40: b.lathe("cloth", Vector3(-3.2 + i * 0.164, y + 2.62 - 0.22 * absf(sin(i * 0.39)), -1.0), [Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0.05, 0.07), Vector2(0, 0.10)], 6, [Color(0.95, 0.52, 0.04), Color(0.96, 0.90, 0.80), Color(0.80, 0.08, 0.16)][i % 3])
	b.lathe("metal", Vector3(0, y + 0.2, -2.0), [Vector2(0, 0), Vector2(0.35, 0.0), Vector2(0.40, 0.22), Vector2(0.30, 0.22), Vector2(0, 0.10)], 14, Color(0.72, 0.42, 0.16)); for i in 16: _chair(b, Vector3(-4.6 + (i % 8) * 1.32, _y(s, -4.6 + (i % 8) * 1.32, 2.3 + int(i / 8) * 1.8), 2.3 + int(i / 8) * 1.8), Color(0.62, 0.05, 0.07) if i % 2 else Color(0.88, 0.87, 0.82))
	_mesh(s, b); var g := _man(s, -0.5, -3.2, 0, "man_veshti", "", 0, {"top": Color(0.95, 0.88, 0.70), "bottom": Color(0.96, 0.93, 0.84)}); var bride := _man(s, 0.5, -3.2, 0, "woman_sari", "", 0, {"top": Color(0.70, 0.05, 0.10), "bottom": Color(0.75, 0.06, 0.12), "accent": Color(0.90, 0.68, 0.20)}); for q in [g, bride]: q.position.y += 0.2; q.player = null
	for i in 10: _man(s, -4 + (i % 5) * 2.0, 1.4 + int(i / 5) * 1.8, PI, "", ["clap", "", "film", "talk"][i % 4]); var uncle := _man(s, s.r * 0.6, 4.4, -PI / 2, "man_formal", "greet"); _voice(s, uncle, "Come, come! First eat, then bless them!|Bride side or groom side? Never mind, sit!|More payasam for this table!"); _sign(s, "Subha Muhurtham · all are welcome", 0, s.r * 0.8, 0, 3.6)
	_spot(s, 0, -0.7, "Bless the couple", main.feast.bless)
	# the band beside the stage: two reeds, two drums, and a table with the guest book at the gate
	for q in [[-4.6, -1.4, "sing"], [-5.4, -2.1, "sing"], [-4.5, -2.8, "drum"], [-5.6, -3.3, "drum"]]: var mu := _man(s, q[0], q[1], 0.9, "man_veshti", "", 1.0, {"top": Color(0.96, 0.94, 0.88), "skin": Npc.SKINS[2]}); mu.player = null; mu.act = "pray" if q[2] == "sing" else "clap"
	var bb := MeshBuilder.new(); for q in [[-4.6, -1.4], [-5.4, -2.1]]: var by := _y(s, q[0], q[1]); bb.xf = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, 1.9), Vector3(q[0] + 0.22, by + 0.98, q[1] + 0.18)); bb.lathe("wood", Vector3.ZERO, [Vector2(0.012, 0), Vector2(0.022, 0.45), Vector2(0.075, 0.62), Vector2(0.0, 0.56)], 10, Color(0.16, 0.08, 0.05))
	for q in [[-4.5, -2.8], [-5.6, -3.3]]: var by := _y(s, q[0], q[1]); bb.xf = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, PI / 2), Vector3(q[0] + 0.32, by + 0.52, q[1] + 0.25)); bb.lathe("wood", Vector3(0, -0.28, 0), [Vector2(0, 0), Vector2(0.13, 0), Vector2(0.18, 0.28), Vector2(0.12, 0.56), Vector2(0, 0.56)], 14, Color(0.50, 0.24, 0.10))
	bb.xf = Transform3D(); var gy := _y(s, 5.4, 2.2); bb.box("cloth", Vector3(5.4, gy + 0.72, 2.2), Vector3(1.3, 0.04, 0.6), Color(0.70, 0.05, 0.20), "fblrtd"); bb.box("cloth", Vector3(5.4, gy + 0.36, 2.2), Vector3(1.24, 0.7, 0.54), Color(0.62, 0.04, 0.18), "fblr"); bb.box("flat", Vector3(5.3, gy + 0.76, 2.2), Vector3(0.40, 0.03, 0.30), Color(0.95, 0.93, 0.86), "fblrt"); bb.lathe("metal", Vector3(5.85, gy + 0.74, 2.2), [Vector2(0, 0), Vector2(0.14, 0.01), Vector2(0.17, 0.05), Vector2(0, 0.03)], 14, Color(0.80, 0.62, 0.25)); _mesh(s, bb)
	var host := _man(s, 5.4, 1.4, 0, "woman_sari", "greet", 0, {"top": Color(0.10, 0.42, 0.28), "bottom": Color(0.12, 0.46, 0.30)}); host.player = null; _spot(s, 5.4, 3.0, "Write in the guest book", main.feast.guests)
	var mus := AudioStreamPlayer3D.new(); mus.stream = Sfx.stream("procession"); mus.max_distance = 60; mus.unit_size = 6; mus.volume_db = -10; mus.position = Vector3(-5, 1.5, -2.4); s.add_child(mus); mus.autoplay = true; mus.play.call_deferred()
	# the dining table: guests on one side, the servers walk on the other
	var tb := MeshBuilder.new(); var ty := _y(s, -6.1, 0); tb.box("cloth", Vector3(-6.2, ty + 0.735, 0), Vector3(0.72, 0.03, 6.6), Color(0.94, 0.93, 0.90), "fblrtd"); for z in [-3.0, -1.0, 1.0, 3.0]: tb.box("paint", Vector3(-6.2, ty + 0.36, z), Vector3(0.5, 0.72, 0.05), Color(0.36, 0.37, 0.40), "fblr")
	tb.box("wood", Vector3(-5.35, ty + 0.42, 0), Vector3(0.32, 0.05, 6.6), Color(0.46, 0.30, 0.17), "fblrtd"); for z in [-3.0, 0.0, 3.0]: tb.box("wood", Vector3(-5.35, ty + 0.2, z), Vector3(0.28, 0.4, 0.05), Color(0.40, 0.26, 0.15), "fblr")
	_mesh(s, tb); var lm := Feast.leaf_mesh()
	for i in 6:
		var z := -2.75 + i * 1.1; if i == 3: continue
		var gu := _man(s, -5.35, z, -PI / 2, ["woman_sari", "man_shirt", "woman_elder", "", "man_veshti", "woman_kurta"][i], "eat", 1.0); gu.player = null; gu.position.y = ty; var le := MeshInstance3D.new(); le.mesh = lm; le.position = Vector3(-6.0, ty + 0.752, z); le.rotation.y = PI / 2; s.add_child(le); for q in Feast.COURSES[2][2] + Feast.COURSES[3][2]: le.add_child(Feast.heap(q))
	_spot(s, -4.6, 0.55, "Sit down for the wedding meal · free", func(): main.feast.begin(s.global_position + Vector3(-5.35, ty + 0.02, 0.55), -PI / 2))
## Animals wander inside their own ground.
func roam(_s: Site, b: Array, dt: float) -> void:
	var a: Animal = b[0]; b[4] -= dt
	if a.act == "eat" and b[4] < 0: a.act = ""
	if a.act in ["", "graze"] or b[4] < 0:
		if b[4] < 0: b[4] = randf_range(3, 11); var u := randf(); a.act = "" if u < 0.6 else ("graze" if a.kind in ["cow", "buffalo", "deer", "horse", "goat", "hen", "elephant"] else ("sit" if u < 0.8 else "lie")); b[5] = 1.0 if u < 0.6 else 0.0; b[3] = b[1] + Vector2(randf_range(-1, 1) * b[2].x, randf_range(-1, 1) * b[2].y)
	var q := Vector2(a.position.x, a.position.z); var d: Vector2 = b[3] - q; var v: float = minf({"elephant": 0.8, "hen": 0.4, "monkey": 1.1}.get(a.kind, 0.7), d.length()) * b[5]; if a.act != "": v = 0.0
	if v > 0.05: a.rotation.y = lerp_angle(a.rotation.y, atan2(d.x, d.y), 1 - exp(-2.0 * dt)); var f := Vector3(sin(a.rotation.y), 0, cos(a.rotation.y)); a.position += f * v * dt; a.position.x = clampf(a.position.x, b[1].x - b[2].x - 0.6, b[1].x + b[2].x + 0.6); a.position.z = clampf(a.position.z, b[1].y - b[2].y - 0.6, b[1].y + b[2].y + 0.6)
	a.position.y = _y(_s, a.position.x, a.position.z); a.speed = v; var pp: Vector3 = main.player.global_position - a.global_position; a.turn = clampf(angle_difference(a.global_rotation.y, atan2(pp.x, pp.z)), -0.9, 0.9) if pp.length() < 7 and v < 0.1 else 0.0; a.animate(dt)
# --- what comes and goes ------------------------------------------------------------------------------
func today() -> String: return festival(GameState.day)
func new_day() -> void:
	cut = false; var F := field() if World.P else {}; if F.size() > 0 and int(F.st) in [1, 2] and GameState.day > int(F.day): F.st = int(F.st) + 1; F.day = GameState.day; var s := site("farm"); if s: _grow(s)
	if today() != "": GameState.toast.emit("Today is " + today(), WISH[today()]); Phone.msg("News", "%s today: a procession walks through %s this evening." % [today(), World.P.head.area])
	if works: works.queue_free(); works = null
func start_parade(car := false) -> bool:
	_stop_parade(); var p: Vector3 = main.player.global_position; var P := World.P; var e := P.nearest(p, 6, 3); if e[0] < 0 or P.ebridge(e[0]): return false
	var a := P.along(e[0], e[1]); var far := World.clamp_pos(a[0] + a[1] * 260.0); var way := P.route(World.clamp_pos(a[0] - a[1] * 60.0), far); if way.size() < 3: way = P.route(a[0], World.clamp_pos(a[0] - a[1] * 260.0))
	if way.size() < 3: return false
	if car or today() == "Temple car festival": var tc := Chariot.new(); tc.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(tc); parade = tc.start(self, way); _drum.stream = Sfx.stream("procession"); _drum.play(); _parade_day = GameState.day; GameState.toast.emit("The temple car is coming", "Hundreds of hands on two ropes. There is still room for yours."); return true
	var n := Node3D.new(); n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n); parade = {"node": n, "way": way, "s": 6.0, "folk": [], "car": null, "len": 0.0}; for i in range(1, way.size()): parade.len += way[i].distance_to(way[i - 1])
	var c := AnimatableBody3D.new(); c.sync_to_physics = false; c.collision_layer = 16; c.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(1.8, 3, 2.2); cs.shape = bx; cs.position.y = 1.5; c.add_child(cs); var b := MeshBuilder.new(); b.box("wood", Vector3(0, 0.65, 0), Vector3(1.8, 0.5, 2.2), Color(0.42, 0.20, 0.10), "fblrtd")
	for sx in [-1, 1]: for sz in [-0.75, 0.75]: b.xf = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(sx * 0.95 + 0.06, 0.42, sz)); b.lathe("wood", Vector3.ZERO, [Vector2(0, 0), Vector2(0.42, 0), Vector2(0.42, 0.12), Vector2(0, 0.12)], 18, Color(0.55, 0.30, 0.14)); b.xf = Transform3D()
	for i in 6: b.box("cloth", Vector3(0, 1.15 + i * 0.42, 0), Vector3(1.6 - i * 0.24, 0.40, 1.9 - i * 0.28), [Color(0.86, 0.16, 0.12), Color(0.96, 0.74, 0.12), Color(0.12, 0.46, 0.30)][i % 3], "fblrt")
	b.lathe("gold", Vector3(0, 3.6, 0), [Vector2(0.14, 0), Vector2(0.20, 0.14), Vector2(0.06, 0.34), Vector2(0, 0.62)], 12, Color(1, 0.80, 0.30)); for i in 24: b.lathe("cloth", Vector3(cos(i * TAU / 24) * 0.95, 0.98, sin(i * TAU / 24) * 1.12), [Vector2(0, 0), Vector2(0.06, 0.04), Vector2(0.06, 0.08), Vector2(0, 0.12)], 6, Color(0.96, 0.56, 0.06))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); c.add_child(m); var l := OmniLight3D.new(); l.position.y = 2.6; l.omni_range = 9; l.light_color = Color(1, 0.75, 0.4); l.light_energy = 1.4; c.add_child(l); n.add_child(c); parade.car = c; _drum.stream = Sfx.stream("procession"); _drum.play()
	for i in 12:
		var look: String = ["man_veshti", "woman_sari", "man_veshti", "woman_kurta", "man_tee", "woman_elder"][i % 6]; var t := {"skin": Npc.SKINS[_r.randi() % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][_r.randi() % Npc.LOOKS[look][k].size()]
		var g := CharacterRig.make(look, t); g.act = ["drum", "clap", "dance", "drum", "dance", "wave"][i % 6]; n.add_child(g); parade.folk.append([g, 3.0 + int(i / 2) * 1.25 if i < 8 else -2.4 - (i - 8) * 0.8, 0.75 if i % 2 else -0.75, randf() * 9])
	var sp := Spot.new(); sp.label = "Take a drum and walk along"; sp.f = main.play.begin.bind("drums", []); c.add_child(sp); GameState.toast.emit("A procession!", WISH.get(today(), "Drums are coming down the street.")); _parade_day = GameState.day; return true
func _stop_parade() -> void: if parade.size() > 0: parade.node.queue_free(); parade = {}; _drum.stop()
static func at_way(w: PackedVector3Array, s: float) -> Array:
	for i in range(1, w.size()):
		var L := w[i].distance_to(w[i - 1]); if s <= L or i == w.size() - 1: var d := (w[i] - w[i - 1]).normalized(); return [w[i - 1] + d * clampf(s, -20, L), d]
		else: s -= L
	return [w[0], Vector3.BACK]
func _walk(dt: float) -> void:
	parade.s += dt * float(parade.get("v", 0.75)); if parade.s > parade.len - 8: _stop_parade(); return
	var a := at_way(parade.way, parade.s); var c: Node3D = parade.car; var y := World.surface(a[0], 2, 5); c.global_position = Vector3(a[0].x, y if y != INF else World.ground(a[0]), a[0].z); c.rotation.y = lerp_angle(c.rotation.y, atan2(a[1].x, a[1].z), 1 - exp(-2 * dt)); _drum.global_position = c.global_position
	for q in parade.folk: var b := at_way(parade.way, parade.s + q[1]); var g: CharacterRig = q[0]; var p: Vector3 = b[0] + Vector3.UP.cross(b[1]) * q[2]; y = World.surface(p, 2, 5); g.global_position = Vector3(p.x, y if y != INF else World.ground(p), p.z); g.rotation.y = atan2(b[1].x, b[1].z); g.speed = 0.75; g.visible = c.global_position.distance_to(main.player.global_position) < 90; if g.visible: g.animate(dt)
	var head := Vector3.INF; if parade.has("big"): parade.big.walk(parade, dt); head = at_way(parade.way, parade.s + parade.big.front())[0]
	# traffic waits behind the crowd, and in front of it
	if head != Vector3.INF: for k in main.traffic.cars: var h: Vector3 = head - k.global_position; if h.length() < 15 and h.dot(Vector3(sin(k.rotation.y), 0, cos(k.rotation.y))) > 0: k.halted = maxf(k.halted, 1.5)
	for k in main.traffic.cars: var d: Vector3 = c.global_position - k.global_position; if d.length() < 17 and d.dot(Vector3(sin(k.rotation.y), 0, cos(k.rotation.y))) > 0: k.halted = maxf(k.halted, 1.5)
func fireworks(at: Vector3) -> void:
	var col := Color.from_hsv(randf(), 0.75, 1.0); var up := at + Vector3(randf_range(-6, 6), randf_range(26, 42), randf_range(-6, 6)); var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 0.98; p.amount = 70; p.lifetime = 1.9; p.spread = 180; p.initial_velocity_min = 9; p.initial_velocity_max = 13; p.damping_min = 5; p.damping_max = 7; p.gravity = Vector3(0, -3.5, 0); var q := SphereMesh.new(); q.radius = 0.13; q.height = 0.26; q.radial_segments = 6; q.rings = 3; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = col * 2.0; q.material = m; p.mesh = q; var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0)); p.scale_amount_curve = cv
	add_child(p); p.global_position = up; p.emitting = true; Sfx.at("cracker", up, 0, randf_range(0.8, 1.2)); get_tree().create_timer(2.6, false).timeout.connect(p.queue_free)
	if main.player.global_position.distance_to(at) < 30: for b in main.pets.strays: if b.kind in ["dog", "cat"]: b.goal = b.global_position + (b.global_position - at).normalized() * 25
func road_works() -> bool:
	var p: Vector3 = main.player.global_position; var P := World.P; for i in 30:
		var a := _r.randf() * TAU; var q := p + Vector3(cos(a), 0, sin(a)) * _r.randf_range(35, 90); var e := P.nearest(q, 6, 2); if e[0] < 0 or P.ebridge(e[0]) or P.ewidth(e[0]) < 7.5 or P.elen[e[0]] < 30: continue
		var c := P.along(e[0], clampf(e[1], 12, P.elen[e[0]] - 12)); var d: Vector3 = c[1]; var side := Vector3.UP.cross(d).normalized(); var at: Vector3 = c[0] + side * (P.ewidth(e[0]) / 2 - 0.6); works = Node3D.new(); works.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(works); works.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), Vector3(at.x, P.height(at.x, at.z), at.z)); var b := MeshBuilder.new()
		b.box("flat", Vector3(0, 0.02, 0), Vector3(2.0, 0.05, 7.0), Color(0.16, 0.11, 0.07), "t"); for k in 2: b.lathe("flat", Vector3(1.7, 0, -1.5 + k * 3), [Vector2(1.0, 0), Vector2(0.6, 0.5), Vector2(0, 0.85)], 12, [Color(0.36, 0.26, 0.17), Color(0.42, 0.42, 0.42)][k])
		for z in [-4.6, 4.6]: for x in [-0.9, 0.0, 0.9]: b.lathe("paint", Vector3(x, 0.0, z), [Vector2(0.20, 0), Vector2(0.20, 0.04), Vector2(0.13, 0.05), Vector2(0.03, 0.62), Vector2(0, 0.63)], 12, Color(0.92, 0.30, 0.05)); b.box("paint", Vector3(x, 0.78, z), Vector3(0.8, 0.20, 0.03), Color(0.95, 0.75, 0.05) if x != 0.0 else Color(0.08, 0.08, 0.08), "fb")
		_mesh(works, b); var l := Label3D.new(); l.text = "WORK IN PROGRESS"; l.font_size = 40; l.pixel_size = 0.004; l.position = Vector3(0, 1.1, 4.65); l.modulate = Color(0.9, 0.7, 0.1); l.double_sided = true; works.add_child(l); var dg := Vehicle.model("digger"); dg.position = Vector3(1.0, 0, -9.0); works.add_child(dg)
		for k in 3: var w := Interior.Person.new(); w.rig = CharacterRig.make("man_shirt", {"skin": Npc.SKINS[k], "top": Color(0.92, 0.48, 0.05), "bottom": Color(0.22, 0.24, 0.30), "plain": true}); w.add_child(w.rig); w.rig.hold("rod"); w.act = ["sweep", "sweep", "akimbo"][k]; w.yaw = 1.5 * k; w.position = Vector3(-0.4 + 0.5 * k, 0.03, -2 + k * 2.0); works.add_child(w)
		var s := AudioStreamPlayer3D.new(); s.stream = Sfx.stream("drill"); s.unit_size = 5; s.max_distance = 60; s.volume_db = -8; works.add_child(s); s.play(); return true
	return false
func power(on: bool) -> void:
	if cut == not on: return
	cut = not on; main.social.dark(cut); GameState.toast.emit("Power cut" if cut else "The lights are back", "The whole street goes dark. Somebody shouts for candles." if cut else "Everybody cheers a little."); if main.life.room: for l in main.life.room.find_children("*", "OmniLight3D", true, false): l.visible = on
func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_t += dt; var p: Vector3 = main.player.global_position; var out: bool = main.life.room == null; if parade.size() > 0: _walk(dt)
	flood = move_toward(flood, clampf((Weather.rain - 0.35) * 1.6, 0, 1), dt / 70.0); _water.visible = flood > 0.02 and out and p.y > -5 and not main.fly.on
	if _water.visible and Engine.get_process_frames() % 20 == 0:
		var lo := INF; for i in 10: var a := i * TAU / 10; var q := p + Vector3(cos(a), 0, sin(a)) * (14.0 if i % 2 else 34.0); if World.P.on_road(q, 0.5) or i == 0: lo = minf(lo, World.ground(q))
		if lo == INF or World.P.sea and lo < 1.0: _water.global_position.y = -900
		else: _water.global_position = Vector3(roundf(p.x), lo - 0.03 + 0.17 * flood, roundf(p.z))
	_leaves.global_position = p + Vector3(0, 6.5, 0); _leaves.emitting = out and Weather.rain < 0.3 and not main.fly.on
	_slow -= dt; if _slow > 0: return
	_slow = 2.0; if not Settings.v.get("events", true) or main.race.active(): return
	var f := today(); var h := GameState.hour
	if f != "" and h > 16.5 and h < 21 and _parade_day != GameState.day and out and main.player.vehicle == null and main.player.air == null: start_parade()
	if f in ["Diwali", "Pongal", "Independence Day", "New Year"] and h > 18.6 and h < 23 and randf() < 0.45: fireworks(p + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60)))
	if works == null and randf() < 0.012 and out: road_works()
	elif works and works.global_position.distance_to(p) > 320: works.queue_free(); works = null
	if not cut and World.night > 0.5 and randf() < 0.0022 * (1 + 3 * Weather.rain): power(false); get_tree().create_timer(randf_range(25, 60), false).timeout.connect(func(): power(true))
