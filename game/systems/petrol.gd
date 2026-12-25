class_name Petrol extends Node3D
## The pump in front of every petrol bunk: take the hose out, hold it to the tank and watch the numbers run. You pay for what went in.
const RATE := 10.3                  # rupees a litre in the money of the game
const WHO := ["Zero, sir, please see. Zero.", "Full tank? Good. Long road?", "Switch the engine off, nanba.", "No phone near the pump, please."]
var main: Node
var stands: Array = []             # {p, yaw, node, name}
var pump: Dictionary = {}          # the one in use
var car: Vehicle = null
var got := 0.0                     # litres in this filling
var filling := false
var done := 0
var _hose := MeshInstance3D.new()
var _im := ImmediateMesh.new()
var _wait := 0.0
var _speed := 1.0
var _sound := AudioStreamPlayer3D.new()
static var _mat: StandardMaterial3D
func _ready() -> void:
	_hose.mesh = _im; _hose.top_level = true; add_child(_hose); _hose.hide(); _mat = StandardMaterial3D.new(); _mat.albedo_color = Color(0.03, 0.03, 0.035); _mat.roughness = 0.6; _hose.material_override = _mat; add_child(_sound); _sound.stream = Sfx.stream("engine_auto"); _sound.volume_db = -24; _sound.pitch_scale = 1.9; _sound.max_distance = 18
func arrive() -> void:
	stop(false); for s in stands: if is_instance_valid(s.node): s.node.queue_free()
	stands.clear(); var P := World.P
	for f in P.head.get("facilities", []): if f.t == "fuel" and f.has("yaw"): var q := spot(P, f); if q.size() > 0: stands.append({"p": q[0], "yaw": q[1], "node": null, "name": Life.title(f)})
## Beside the way in, on free ground, not far from the street. [place, facing] or [].
static func spot(P: Place, f: Dictionary) -> Array:
	var n := Vector3(sin(f.yaw), 0, cos(f.yaw)); var t := Vector3.UP.cross(n)
	for far in [-0.3, -1.0, -1.8, -2.8, -4.0, 1.6, 2.6]: for x in [3.2, -3.2, 4.6, -4.6, 6.2, -6.2, 8.0, -8.0, 2.3, -2.3, 10.0, -10.0, 12.5, -12.5]:
		var p: Vector3 = Vector3(f.p[0], 0, f.p[2]) + n * float(far) + t * float(x); var ok := true
		for c in [Vector2(-0.7, -0.4), Vector2(0.7, -0.4), Vector2(-0.7, 0.4), Vector2(0.7, 0.4), Vector2.ZERO]: var q: Vector3 = p + t * c.x + n * c.y; if Nav.at(P, q) >= 0 or P.on_road(q, 0.1): ok = false; break
		if not ok: continue
		var b := P.nearest(p, 8, 3); if b[0] < 0 or b[2] > P.ewidth(b[0]) / 2 + 6.5: continue
		p.y = P.height(p.x, p.z); var to: Vector3 = (b[3] if b.size() > 3 and b[3] is Vector3 else P.along(b[0], b[1])[0]) - p; return [p, atan2(to.x, to.z)]
	return []
func _build(s: Dictionary) -> void:
	var o := StaticBody3D.new(); o.collision_layer = 16; o.collision_mask = 0; add_child(o); o.global_position = s.p; o.rotation.y = s.yaw; s.node = o; var b := MeshBuilder.new(); var R := Color(0.75, 0.07, 0.05); var W := Color(0.92, 0.91, 0.87)
	b.box("concrete", Vector3(0, 0.07, 0), Vector3(1.7, 0.16, 0.9), Color(0.75, 0.74, 0.70)); b.box("signpaint", Vector3(0, 0.80, 0), Vector3(0.78, 1.32, 0.46), W); b.box("signpaint", Vector3(0, 0.34, 0.005), Vector3(0.80, 0.40, 0.48), R); b.box("signpaint", Vector3(0, 1.80, 0), Vector3(0.98, 0.34, 0.52), R); b.box("rail", Vector3(-0.34, 1.52, 0), Vector3(0.06, 0.26, 0.30), Color(0.6, 0.6, 0.62)); b.box("rail", Vector3(0.34, 1.52, 0), Vector3(0.06, 0.26, 0.30), Color(0.6, 0.6, 0.62))
	b.box("flat", Vector3(0, 1.17, 0.232), Vector3(0.62, 0.44, 0.02), Color(0.03, 0.05, 0.04)); b.box("flat", Vector3(0.44, 0.95, 0.06), Vector3(0.10, 0.34, 0.16), Color(0.06, 0.06, 0.07)); b.box("signpaint", Vector3(-0.72, 0.36, 0), Vector3(0.26, 0.42, 0.26), Color(0.70, 0.08, 0.06)); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 140; o.add_child(m)
	var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.0, 2.0, 0.6); c.shape = x; c.position.y = 1.0; o.add_child(c)
	for q in [["AMOUNT  ₹", 1.33, 26, "la"], ["0.00", 1.255, 74, "rs"], ["LITRES", 1.13, 26, "lb"], ["0.00", 1.05, 60, "lt"], ["PETROL", 1.80, 120, "t"]]:
		var l := Label3D.new(); l.text = q[0]; l.font = Style.font(true, 700); l.font_size = q[2]; l.pixel_size = 0.0019; l.position = Vector3(0, q[1], 0.247 if q[3] != "t" else 0.265); l.modulate = Color(0.55, 1.0, 0.55) if q[3] != "t" else Color.WHITE; l.outline_size = 0; l.visibility_range_end = 45; o.add_child(l); s[q[3]] = l
	var g := _nozzle(); g.position = Vector3(0.50, 1.06, 0.10); g.rotation = Vector3(0.5, PI, 0); o.add_child(g); s["gun"] = g
static func _nozzle() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := MeshBuilder.new(); b.box("signpaint", Vector3(0, 0, 0), Vector3(0.04, 0.06, 0.20), Color(0.05, 0.35, 0.14)); b.box("rail", Vector3(0, -0.015, 0.17), Vector3(0.022, 0.022, 0.18), Color(0.7, 0.7, 0.72)); b.box("flat", Vector3(0, -0.05, -0.02), Vector3(0.015, 0.012, 0.12), Color(0.05, 0.05, 0.05)); m.mesh = b.commit(); return m
## Where the filler cap is, on the side of the pump: [cap, where you stand], in the world.
func cap(v: Vehicle, p: Vector3) -> Array:
	var s := 1.0 if v.to_local(p).x > 0 else -1.0; var S := v.size; var two := S.x < 1.0; var c := Vector3(s * 0.10, 0.90, 0.16) if two else Vector3(s * S.x * 0.5, 0.86 if S.x < 2.0 else 1.0, -S.z * 0.30); if v.kind in ["scooter", "moped", "vandi"]: c = Vector3(s * 0.10, 0.80, -0.72)
	var foot := Vector3(s * ((0.80 if two else S.x * 0.5 + 0.62)), 0, c.z - 0.10); var f := v.global_transform * foot; f.y = World.ground(f + Vector3.UP); return [v.global_transform * c, f]
func near() -> Dictionary:
	for s in stands: if s.node and s.p.distance_to(main.player.global_position) < 2.1: return s
	return {}
func vehicle_at(s: Dictionary) -> Vehicle:
	var b: Vehicle = null; var bd := 7.5; for v in main.vehicles: if is_instance_valid(v) and Cabin.runs(v) and absf(v.speed) < 0.3: var d: float = main._gap(v, s.p); if d < bd: bd = d; b = v
	return b
func offer() -> Dictionary:
	if filling: return {}
	var s := near(); if s.is_empty(): return {}
	var v := vehicle_at(s); if v == null: return {"label": "Pump: park within a few steps of it", "price": 0, "call": func(): GameState.toast.emit("Petrol", "Drive up to the pump, get out, then take the hose.")}
	if Cabin.electric(v): return {"label": "Pump: this one drinks no petrol", "price": 0, "call": func(): GameState.toast.emit("Electric", "It needs a charging point.")}
	var f: float = Cabin.st(v).fuel; return {"label": "Take the hose   %s, %d%% full" % [v.spec.name, roundi(f * 100)], "price": 0, "call": start.bind(s, v)}
func start(s: Dictionary, v: Vehicle) -> void:
	var need: float = Cabin.litres(v) * (1.0 - Cabin.st(v).fuel); if need < 0.15: GameState.toast.emit("Full", "Nothing more goes in."); return
	if main.life.have() < 2: GameState.toast.emit("No money", "Even one litre costs ₹%d." % ceili(RATE)); return
	pump = s; car = v; got = 0.0; filling = true; _speed = maxf(1.1, need / 11.0); Garage.state(v).on = false; var c := cap(v, s.p); var d: Vector3 = (c[0] - c[1]) * Vector3(1, 0, 1); s.gun.hide(); main.player.rig.hold("nozzle")
	main.life._do("fill", 999.0, func(): pass, Vector3.INF, atan2(d.x, d.z), "."); main.life.busy.at = c[1] + Vector3.UP * 0.02; main.life._hold_player(); _hose.show(); Sfx.play("click", -8); _sound.global_position = s.p; _sound.play(); if randf() < 0.7: main.hud.toast("Attendant", WHO.pick_random())
## Ends the filling; what went in is paid.
func stop(pay := true) -> void:
	if not filling: return
	filling = false; _hose.hide(); _sound.stop(); main.player.rig.hold(""); if is_instance_valid(pump.get("gun")): pump.gun.show()
	if main.life.busy.get("act", "") == "fill": main.life.busy.left = 0.0
	if pay and got > 0.01: var n := ceili(got * RATE); main.life.pay(mini(n, main.life.have()), "Petrol"); done += 1; GameState.toast.emit("₹%d for %.1f litres" % [n, got], "%s is %d%% full." % [car.spec.name.capitalize(), roundi(Cabin.st(car).fuel * 100)] if is_instance_valid(car) else "")
func _physics_process(dt: float) -> void:
	if World.P == null or main.state != main.PLAY: return
	_wait -= dt; if _wait <= 0: _wait = 0.5; _show()
	if not filling: return
	if not is_instance_valid(car) or main.life.busy.get("act", "") != "fill" or car.global_position.distance_to(main.player.global_position) > 8.0: stop(); return
	var s := Cabin.st(car); var L := Cabin.litres(car); var room: float = L * (1.0 - s.fuel); var can: float = (main.life.have() - 1) / RATE - got; var d := minf(_speed * dt, minf(room, can)); got += maxf(d, 0.0); s.fuel = minf(1.0, s.fuel + maxf(d, 0.0) / L)
	pump.rs.text = "%.2f" % (got * RATE); pump.lt.text = "%.2f" % got; main.life.busy.line = "₹%.2f     %.2f litres     tank %d%%        [E]  Enough" % [got * RATE, got, roundi(s.fuel * 100)]; _draw()
	if room < 0.02 or can < 0.02 or GameInput.just("interact") and got > 0.05: s.fuel = 1.0 if room < 0.02 else s.fuel; stop()
func _show() -> void:
	var p: Vector3 = main.player.global_position
	for s in stands:
		var d: float = s.p.distance_to(p); if s.node == null and d < 130.0: _build(s); return
		if s.node and d > 190.0 and not filling: s.node.queue_free(); s.node = null
## The hose hangs between the pump and the hand.
func _draw() -> void:
	var a: Vector3 = pump.node.global_transform * Vector3(0.44, 1.62, 0.0); var r: CharacterRig = main.player.rig; var b: Vector3 = r.skel.global_transform * r.skel.get_bone_global_pose(r._b.hand_R).origin; var N := 16; var drop := clampf(1.5 - a.distance_to(b) * 0.12, 0.5, 1.2); var P := []
	for i in N + 1: var t := float(i) / N; var q := a.lerp(b, t); q.y -= sin(t * PI) * drop; q.y = maxf(q.y, pump.p.y + 0.10); P.append(q)
	_im.clear_surfaces(); _im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		var d: Vector3 = (P[i + 1] - P[i]).normalized(); var x := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.98 else Vector3.RIGHT; var y := x.cross(d)
		for k in 5: var u: Vector3 = (x * cos(k * TAU / 5) + y * sin(k * TAU / 5)); var w: Vector3 = (x * cos((k + 1) * TAU / 5) + y * sin((k + 1) * TAU / 5)); for q in [[P[i], u], [P[i], w], [P[i + 1], u], [P[i], w], [P[i + 1], w], [P[i + 1], u]]: _im.surface_set_normal(q[1]); _im.surface_add_vertex(q[0] + q[1] * 0.017)
	_im.surface_end()
