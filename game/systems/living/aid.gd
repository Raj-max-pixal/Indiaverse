class_name Aid extends Node3D
## The hurt are looked after: somebody calls the ambulance, the crew kneels down, lays the person on a stretcher and drives away with them.
var main: Node
var stats := {"called": 0, "taken": 0, "helped": 0}
var _t := 0.0
var _q: Array = []                  # who needs help: [npc, seconds, caller]
var _carry := {}                    # {u, n, bed, way, i, crew, t}
func clear() -> void:
	_q.clear(); if _carry.has("bed") and is_instance_valid(_carry.bed): _carry.bed.queue_free()
	_carry = {}
static func needs(n: Npc) -> bool: return is_instance_valid(n) and n.named == "" and (n.dead or n.state == "hurt" or n.state == "down" and n.brain.health <= 0)
func hurt(n: Npc) -> void:
	for q in _q: if q[0] == n: return
	if n.named == "" and not n.has_meta("called"): _q.append([n, 0.0, null])
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	if _carry.size() > 0: _walk(dt)
	_t -= dt; if _t > 0: return
	_t = 0.4
	for i in range(_q.size() - 1, -1, -1):
		var q: Array = _q[i]; var n = q[0]; if not is_instance_valid(n) or n.has_meta("called") or not needs(n) and n.state != "down": _q.remove_at(i); continue
		q[1] += 0.4; if q[2] != null and is_instance_valid(q[2]) and q[2].state == "call_police":
			if q[1] > 5.0: call_for(n); _q.remove_at(i)
			continue
		if q[1] < 1.2: continue
		var c := _caller(n.global_position, n); if c: c._start("call_police", n, n.global_position); c.set_meta("aid", true); c._t = 6.0; c.bark(["Hello, ambulance? Somebody is hurt! Come to %s!" % World.place_name(n.global_position), "Ambulance! Fast! There is a person on the ground!", "One zero eight? Quick, somebody is bleeding!"][randi() % 3], 4.0); q[2] = c; q[1] = 1.2; continue
		if q[1] > 6.0:      # nobody there: whoever can still hold a phone calls alone
			if n.state == "hurt" and not n.dead: n.rig.hold("phone"); n.rig.act = "call"; n.bark("Hello... ambulance... please...", 4.0); n.set_meta("oncall", 3.0)
			call_for(n); _q.remove_at(i)
func _caller(at: Vector3, n: Npc) -> Npc:
	var best: Npc = null; var bd := 26.0
	for o in main.traffic.people: if o != n and not o.dead and o.named == "" and o.state in ["act", "go", "commute", "task", "watch", "film", "shout", "stand", "help"] and Fight.adult(o): var d: float = o.global_position.distance_to(at) + (6.0 if o.state != "act" else 0.0); if d < bd: bd = d; best = o
	return best
func call_for(n: Npc) -> void:
	if n.has_meta("called"): return
	n.set_meta("called", true); stats.called += 1; main.force.fallen(n); main.force._amb = minf(main.force._amb, 0.5)
## You kneel down beside somebody who is hurt.
func help(n: Npc) -> void:
	var P: Player = main.player; if n.brain.has_meta("shot_by_you") and not n.has_meta("aided"): n.bark(["Stay away from me!", "Please... no more...", "Don't touch me!"][randi() % 3]); n.set_meta("aided", true); return
	P._emote = "kneel"; get_tree().create_timer(2.6, false).timeout.connect(func(): if P._emote == "kneel": P._emote = "")
	n.brain.health = maxf(n.brain.health, 45.0); n.brain.opinion = minf(1.0, n.brain.opinion + 0.5); n.wound = 1; n.crawl = false; stats.helped += 1; GameState.count("first_aid"); n.bark(["Thank you... stay with me.", "It hurts less now.", "God sent you."][randi() % 3], 3.5); call_for(n); n.set_meta("aided", true); GameState.toast.emit("First aid", "You pressed a cloth on it. The ambulance is called.")
## The ambulance has arrived and the crew has worked: n is laid on the stretcher. Returns false when that is not possible.
func load_up(u: Responder, n: Npc) -> bool:
	if _carry.size() > 0 or not is_instance_valid(n): return false
	var crew: Array = u.out.filter(func(o): return is_instance_valid(o) and not o.dead); if crew.size() < 2: return false
	if n.rig.rag: n.rig.rise()
	n._leave(); n.state = "carried"; n.rig.top_level = false; n.rig.transform = Transform3D(Basis.from_scale(n.rig.scale), Vector3.ZERO); n.rig.act = ""; n.rig.hold(""); n.remove_from_group("npc"); n.collision_layer = 0
	var b := MeshBuilder.new(); for s in [-1, 1]: b.box("metal", Vector3(s * 0.27, 0, 0), Vector3(0.035, 0.035, 2.35), Color(0.75, 0.76, 0.78), "fblrtd")
	b.box("cloth", Vector3(0, 0.0, 0), Vector3(0.52, 0.02, 1.95), Color(0.92, 0.40, 0.06), "fblrtd"); b.box("cloth", Vector3(0, 0.05, -0.80), Vector3(0.40, 0.08, 0.28), Color(0.92, 0.93, 0.94), "fblrtd", true)
	for i in 8:      # a white sheet: up to the chest of the living, over the head of the dead
		var z0 := lerpf(-1.02 if n.dead else -0.35, 0.98, i / 8.0); var z1 := lerpf(-1.02 if n.dead else -0.35, 0.98, (i + 1) / 8.0); var h0 := 0.24 + 0.03 * sin(i * 1.7); var h1 := 0.24 + 0.03 * sin(i * 1.7 + 1.7)
		b.quad("cloth", Vector3(-0.17, h1, z1), Vector3(0.17, h1, z1), Vector3(0.17, h0, z0), Vector3(-0.17, h0, z0), Color(0.93, 0.94, 0.95)); for s in [-1, 1]: var A := Vector3(s * 0.17, h0, z0); var B := Vector3(s * 0.17, h1, z1); var C := Vector3(s * 0.29, 0.0, z1); var D := Vector3(s * 0.29, 0.0, z0); b.quad("cloth", A if s < 0 else B, B if s < 0 else A, C if s < 0 else D, D if s < 0 else C, Color(0.88, 0.89, 0.91))
	var bed := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = b.commit(); bed.add_child(m); add_child(bed); var f := Vector3(sin(u.rotation.y), 0, cos(u.rotation.y)); var end := u.global_position - f * (u.size.z / 2 + 0.9); var side: Vector3 = f.cross(Vector3.UP); if (n.global_position - u.global_position).dot(side) < 0: side = -side
	var way := [n.global_position, u.global_position - f * (u.size.z / 2 + 1.2) + side * (u.size.x / 2 + 1.0), end]; if (n.global_position - end).dot(f) < 0.5: way.remove_at(1)
	bed.global_position = n.global_position; bed.rotation.y = atan2(way[1].x - way[0].x, way[1].z - way[0].z); _carry = {"u": u, "n": n, "bed": bed, "way": way, "i": 1, "crew": crew.slice(0, 2), "t": 0.0}; for o in _carry.crew: o._leave(); o.state = "puppet"; o.rig.act = "stretcher"; o.rig.hold("")
	return true
func carrying(n: Npc) -> bool: return _carry.size() > 0 and _carry.n == n
func _walk(dt: float) -> void:
	var c := _carry; if not is_instance_valid(c.n) or not is_instance_valid(c.u) or c.crew.any(func(o): return not is_instance_valid(o) or o.dead): clear(); return
	c.t += dt; var bed: Node3D = c.bed; var up := smoothstep(0.6, 1.8, c.t); var v := 0.0; var g := World.ground(bed.global_position)
	if c.t > 2.0:
		var to: Vector3 = c.way[c.i] - bed.global_position; to.y = 0; if to.length() < 0.25: c.i += 1; if c.i >= c.way.size(): _gone(); return
		v = 1.35; bed.rotation.y = lerp_angle(bed.rotation.y, atan2(to.x, to.z), 1.0 - exp(-2.5 * dt)); bed.global_position += to.normalized() * v * dt
	bed.global_position.y = g + lerpf(0.12, 0.72, up); var f := Vector3(sin(bed.rotation.y), 0, cos(bed.rotation.y)); var n: Npc = c.n; n.global_position = bed.global_position - f * 0.92 + Vector3.UP * 0.13; n.rotation.y = bed.rotation.y + PI; n._heading = n.rotation.y; n.rig.position = Vector3.ZERO; n.rig.down = 1.0; n.rig.rotation = Vector3(-PI / 2, 0, 0); n.global_position = bed.global_position + f * 0.86 + Vector3.UP * 0.13; n.rig.speed = 0; n.rig.sit = 0; n.rig.animate(dt)
	for i in 2: var o: Npc = c.crew[i]; var s := 1.0 if i == 0 else -1.0; o.global_position = bed.global_position + f * 1.32 * s; o.global_position.y = World.ground(o.global_position) + 0.03; o.rotation.y = bed.rotation.y; o._heading = o.rotation.y; o.rig.crouch = 1.0 - up; o.rig.speed = v; o.rig.animate(dt)
func _gone() -> void:
	var n: Npc = _carry.n; stats.taken += 1; for o in _carry.crew: o.rig.act = ""; o.state = "stand"
	_carry.bed.queue_free(); _carry = {}; Sfx.at("click", n.global_position, -2, 0.5); main.traffic.people.erase(n); var b := n.brain; b.npc = null
	if not n.dead: b.gone = true; b.set_meta("ward", GameState.day); b.health = 100.0; get_tree().create_timer(300.0, false).timeout.connect(func(): b.gone = false)      # a few days in a hospital bed, then back in the street
	n.queue_free()
