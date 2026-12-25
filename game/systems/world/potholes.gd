class_name Potholes extends Node
## Holes in the streets: many in villages and in the hills, few in large cities, some full of water. Whoever drives through one is shaken and slowed.
const PER := {"village": 5.5, "hill": 4.0, "town": 2.6, "ruins": 2.0, "island": 3.0, "city": 0.9}      # for each hundred metres
var main: Node
var hits := 0
var last := 0.0                    # how hard the last one was
var _of := {}
var _in := {}                      # vehicle -> hole it is in now
var _n := 0
var _splash := CPUParticles3D.new()
## The holes of one street: [place, radius, depth, water]. The same every time; asked by the street builder and by the wheels.
static func of(P: Place, e: int) -> Array:
	var o := []; var c := P.ecls(e); if c == 0 or c > 8 or P.ebridge(e) or P.elen[e] < 14 or P.ewidth(e) < 2.6: return o
	var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + e * 77 + 3; var per: float = PER.get(P.head.kind, 2.0) * (0.35 if c <= 2 else (0.8 if c <= 4 else 1.25)); var w := P.ewidth(e); var n := int(P.elen[e] * per / 100.0 + r.randf())
	for i in n:
		var a := P.along(e, r.randf_range(6.0, P.elen[e] - 6.0)); var side: Vector3 = (a[1] as Vector3).cross(Vector3.UP).normalized(); var R := r.randf_range(0.28, 0.62) * (1.0 if w > 4 else 0.75); var p: Vector3 = a[0] + side * r.randf_range(-0.5, 0.5) * (w - R * 2 - 0.5); var wet := r.randf() < 0.38
		p.y = P.height(p.x, p.z); if P.normal(p.x, p.z).y < 0.96: wet = false
		if o.any(func(q): return q[0].distance_to(p) < 1.6): continue
		o.append([p, R, clampf(R * 0.22, 0.05, 0.13), wet])
	return o
## Drawn as a broken rim, a dark bowl and, in some, brown water that mirrors the sky.
static func draw(B: ChunkBuilder, e: int) -> void:
	for q in of(B.P, e):
		var o: Vector3 = q[0] - B.O; if not B._in(o): continue
		var N := 11; var R: float = q[1]; var sd := fposmod(o.x * 3.7 + o.z * 1.9, TAU); var M: MeshBuilder = B.base; var ring := []; var inner := []; var bowl := []
		for i in N:
			var a := i * TAU / N; var k := 1.0 + 0.24 * sin(a * 3.0 + sd) + 0.12 * sin(a * 5.0 + sd * 2.0); var d := Vector3(cos(a), 0, sin(a) * 0.86) * k
			for t in [[ring, 1.28, 0.048], [inner, 1.0, 0.056], [bowl, 0.72, 0.052]]: var p: Vector3 = o + d * R * float(t[1]); p.y = B.P.height(p.x + B.O.x, p.z + B.O.z) - B.O.y + float(t[2]); t[0].append(p)
		var rim := Color(0.60, 0.55, 0.47); var dark := Color(0.13, 0.11, 0.09)
		for i in N: var j := (i + 1) % N; M.quad("flat", ring[j], ring[i], inner[i], inner[j], Color(0.40, 0.36, 0.30), rim); M.quad("flat", inner[j], inner[i], bowl[i], bowl[j], Color(0.24, 0.19, 0.14) if q[3] else dark, Color(0.30, 0.25, 0.20))
		var c := o; c.y = B.P.height(q[0].x, q[0].z) - B.O.y + 0.054
		for i in range(0, N, 2): var j := (i + 1) % N; var h := (i + 2) % N if i + 1 < N else 0; M.quad("glass" if q[3] else "flat", c, bowl[h], bowl[j], bowl[i], Color(0.20, 0.16, 0.12, 0.93) if q[3] else dark)
func _ready() -> void:
	_splash.emitting = false; _splash.one_shot = true; _splash.explosiveness = 0.95; _splash.amount = 26; _splash.lifetime = 0.6; _splash.direction = Vector3.UP; _splash.spread = 55; _splash.initial_velocity_min = 1.6; _splash.initial_velocity_max = 4.2; _splash.gravity = Vector3(0, -9.8, 0); var m := QuadMesh.new(); m.size = Vector2(0.06, 0.10); var t := StandardMaterial3D.new(); t.albedo_color = Color(0.50, 0.42, 0.32, 0.85); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.material = t; _splash.mesh = m; add_child(_splash)
func arrive() -> void: _of.clear(); _in.clear()
func near(p: Vector3) -> Array:
	var P := World.P; var o := []; var c := Vector2i(floori(p.x / 50), floori(p.z / 50))
	for e: int in P.grid.get(c, []): if not _of.has(e): _of[e] = of(P, e)
	for e: int in P.grid.get(c, []): o.append_array(_of[e])
	return o
func _physics_process(_dt: float) -> void:
	if World.P == null or main.state != main.PLAY or main.life.room: return
	var v: Vehicle = main.player.vehicle; if v and v.is_on_street(): _wheels(v)
	_n += 1; if _n % 3 == 0: for c in main.traffic.cars: if c.speed > 1.0 and c.global_position.distance_squared_to(main.player.global_position) < 3600: _car(c)
func _wheels(v: Vehicle) -> void:
	if absf(v.speed) < 0.8: return
	var b := Basis(Vector3.UP, v.rotation.y); var bike := v.size.x < 1.0; var hx := 0.0 if bike else v.size.x * 0.40; var hz: float = v.spec.base * 0.5; var now := {}
	for q in near(v.global_position):
		var d: Vector3 = q[0] - v.global_position; if absf(d.x) > 6 or absf(d.z) > 6 or absf(d.y) > 1.5: continue
		for i in ([0, 2] if bike else [0, 1, 2, 3]):
			var o := Vector3(hx * (1 if i % 2 == 0 else -1), 0, hz if i < 2 else -hz); var g := v.global_position + b * o - (q[0] as Vector3); g.y = 0; if g.length() > q[1] + 0.10: continue
			now[q[0]] = 1; if _in.get(v, {}).has(q[0]): break
			hit(v, q, o); break
	_in = {v: now}
func hit(v: Vehicle, q: Array, o: Vector3) -> void:
	var s := absf(v.speed); var k: float = clampf(s / 12.0, 0.15, 1.5) * (float(q[2]) / 0.10); hits += 1; last = k; v._lean_v += Vector2(0.9 if o.z > 0 else -0.7, -signf(o.x) * 0.8) * k; v._jolt(k); v.speed *= 1.0 - clampf(0.10 + 0.13 * k, 0.05, 0.32)
	if v.size.x < 1.0: v.spin_ += randf_range(-0.35, 0.35) * k
	Sfx.at("hit", v.global_position, lerpf(-20.0, -6.0, minf(k, 1.0)), 0.55); if k > 1.0 and v.driver: main.garage.dent(v, k * 1.1)
	if q[3]: _splash.global_position = q[0] + Vector3.UP * 0.05; _splash.restart(); Sfx.at("splash", q[0], -10, 1.2)
func _car(c: Node3D) -> void:
	for q in near(c.global_position):
		var d: Vector3 = q[0] - c.global_position; if absf(d.y) > 1.5 or Vector2(d.x, d.z).length() > c.size.z * 0.36 + q[1]: continue
		if c.get_meta("hole", Vector3.INF) == q[0]: return
		c.set_meta("hole", q[0]); c.speed *= 0.72; var m: Node3D = c._model; var t := m.create_tween(); t.tween_property(m, "rotation:x", 0.035, 0.09); t.tween_property(m, "rotation:x", -0.03, 0.12); t.tween_property(m, "rotation:x", 0.0, 0.18)
		if q[3] and d.length() < 5: Sfx.at("splash", q[0], -16, 1.2)
		return
