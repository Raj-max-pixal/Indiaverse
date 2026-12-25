class_name Missions extends Node3D
## Runs missions from data/missions.json. New missions need no code.
## Step types: talk, say (a phone call), goto, drive, fight, chase, follow, collect, photo, escape,
## ride (somebody sits with you and talks on the way), tail (drive behind a car without being noticed), gate (police have closed the road), choose (you decide).
## A target is [x, z] or the name of a real kind of place: "bank#0" is the bank nearest to the start, "bank#1" the next one.
signal objective(text: String, title: String)
signal dialogue(who: String, line: String)
signal completed(title: String, reward: int)
static var current: Missions
var player: Player
var data: Dictionary
var people := {}
var time_left := -1.0
var marker := Vector3.INF
var _beam := MeshInstance3D.new()
var _lines: Array = []
var _who := ""
var _arm := 0.0
var crew: Array[Npc] = []          # the people a step needs: bullies, a runner, somebody to follow
var items: Array[Node3D] = []      # things to pick up
var _on := false                   # the step has been set going
var _mark := 0                     # a count to compare with
var _far_t := 0.0
var _goal := Vector3.INF
var _card := ""                    # the mission whose title has been shown
var _rider: CharacterRig = null    # who sits in the vehicle with you
var _lead: Node3D = null           # the car you drive behind
var _way := PackedVector3Array()
var _say_i := 0
var _talk_t := 0.0
var _v0 := 0.0

func _ready() -> void:
	current = self; data = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions.json"))
	var c := CylinderMesh.new(); c.top_radius = 0.9; c.bottom_radius = 0.9; c.height = 26; c.cap_top = false; c.cap_bottom = false; _beam.mesh = c; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never, fog_disabled; void fragment(){ float a=pow(UV.y*2.0-0.02,1.0); float y=clamp(UV.y*2.0,0.0,1.0); ALBEDO=vec3(1.0,0.62,0.10); ALPHA=pow(y,3.0)*0.26*(0.8+0.2*sin(TIME*3.0)); }"); add_child(_beam); _beam.hide()
## Puts this place's mission characters beside their street.
func people_here() -> void:
	for n in people: people[n].queue_free()
	people.clear(); var P := World.P
	for n in data.people:
		var q: Dictionary = data.people[n]; var here_: bool = q.place == P.id; var near: String = q.get("near", ""); if not here_: near = q.get("also", {}).get(P.id, ""); if near == "": continue
		var b := Brain.make(int(q.seed), P.head.state, "street vendor"); b.look = q.look; var p := Npc.make(b, n); p.state = "stand"; add_child(p); var c := spot(near) if near != "" else Vector3(q.at[0], 0, q.at[1]); var at := P.roadside(c, 1.0, 0.95); if near != "": at = _beside_door(c)
		p.global_position = at; var e := P.nearest(at, 8, 4); if e[0] >= 0: p.e = e[0]; p.s = e[1]
		var d: Vector3 = P.along(e[0], e[1])[0] - at; p._heading = atan2(d.x, d.z); p.set_meta("yaw", p._heading); people[n] = p
func here(st: Dictionary) -> bool: return World.P != null and st.get("place", "chennai") == World.P.id
func mission() -> Dictionary: return data.missions[GameState.mission] if GameState.mission < data.missions.size() else {}
func step() -> Dictionary: var m := mission(); return m.steps[GameState.step] if not m.is_empty() and GameState.step < m.steps.size() else {}
## Near a door, but far enough from every door that the player talks instead of walking in.
func _beside_door(c: Vector3) -> Vector3:
	var P := World.P; var best := P.roadside(c, 1.0, 0.95)
	for i in 24:
		var a := i * 2.4; var q := P.roadside(c + Vector3(cos(a), 0, sin(a)) * (4.0 + i * 0.6), 1.0 if i % 2 else -1.0, 0.95)
		if P.on_road(q, -0.2) or P.head.facilities.any(func(f): return Vector2(f.p[0] - q.x, f.p[2] - q.z).length() < 4.0) or P.head.stops.any(func(f): return Vector2(f[0] - q.x, f[2] - q.z).length() < 4.5): continue
		return q
	return best
func spot(v) -> Vector3:
	var P := World.P; if v is Array: return Vector3(v[0], P.height(v[0], v[1]), v[1])
	var t: String = v.get_slice("~", 0).get_slice("#", 0); var k := 0 if v.contains("~") else int(v.get_slice("#", 1)); var c := Vector3(P.head.spawn[0], 0, P.head.spawn[2]); var o: Array = []
	if v.contains("~"): c = spot(v.get_slice("~", 1))      # "hotel~office#0": the nearest hotel that is a short walk from that office
	for f in P.head.get("facilities", []): if f.t == t and (not v.contains("~") or Vector2(f.p[0] - c.x, f.p[2] - c.z).length() > 80): o.append(f)
	if o.is_empty(): for f in P.head.get("facilities", []): if f.t in ["food", "grocery", "clothes", "bus"]: o.append(f)
	if o.is_empty(): return P.roadside(c + Vector3(120, 0, 60), 1.0)
	o.sort_custom(func(a, b): return Vector2(a.p[0] - c.x, a.p[2] - c.z).length_squared() < Vector2(b.p[0] - c.x, b.p[2] - c.z).length_squared()); var f: Dictionary = o[k % o.size()]; return Life.front(f, 1.8)
## Which mission is next: the first one that is not done. A long tour begun earlier keeps its stamps.
## A finished mission once more: it is played beside the story, which waits where it was.
func again(i: int) -> void: GameState.more["again"] = data.missions[i].id; GameState.mission = i; GameState.step = 0; GameState.tally.erase("step_" + data.missions[i].id); begin()
func enough() -> void: GameState.more.erase("again"); GameState.mission = -1; begin()
func settle() -> void:
	var id: String = GameState.more.get("again", ""); if id != "":
		for i in data.missions.size():
			if data.missions[i].id == id: if i != GameState.mission: GameState.mission = i; GameState.step = int(GameState.tally.get("step_" + id, 0))
			if data.missions[i].id == id: return
	for i in data.missions.size():
		if not data.missions[i].id in GameState.done:
			if i != GameState.mission: GameState.mission = i; GameState.step = int(GameState.tally.get("step_" + data.missions[i].id, 0))
			return
	GameState.mission = data.missions.size(); GameState.step = 0
func _clear() -> void:
	if is_instance_valid(_rider): _rider.queue_free()
	if is_instance_valid(_lead): _lead.queue_free()
	_rider = null; _lead = null; _say_i = 0
	for n in crew: if is_instance_valid(n): n._leave(); n.queue_free()
	for q in items: if is_instance_valid(q): q.queue_free()
	crew.clear(); items.clear(); _on = false; _far_t = 0.0
func begin() -> void:
	settle(); _clear(); _goal = Vector3.INF
	time_left = -1; _arm = 0.5; var s := step(); marker = Vector3.INF; player.carrying = false
	if GameState.step == 0 and not s.is_empty() and here(s) and _card != mission().id: _card = mission().id; get_parent().hud.title_card(Place.index()[World.P.id].name, "2026  ·  day %d  ·  %02d:%02d" % [GameState.day + 1, int(GameState.hour), int(fmod(GameState.hour, 1.0) * 60)], mission().title)
	if s.is_empty(): _beam.hide(); objective.emit("Explore India. Press M for the map.", "Free roam"); return
	for i in GameState.step:
		var q: Dictionary = mission().steps[i]
		if q.get("gives") == "parcel": player.carrying = true
		if q.get("takes") == "parcel": player.carrying = false
	if not here(s): _beam.hide(); objective.emit("Press T and travel to %s" % Place.index()[s.get("place", "chennai")].name, mission().title); return
	match s.type:
		"say": _beam.hide(); objective.emit(s.objective, mission().title); return
		"escape": _beam.hide(); objective.emit(s.objective, mission().title); return
		"talk": marker = people[s.npc].global_position
		"ride": marker = people[s.npc].global_position if people.has(s.npc) else spot(s.at)
		"goto", "drive": marker = spot(s.to)
		_: marker = spot(s.at)
	_beam.global_position = marker + Vector3.UP * 13; _beam.show(); objective.emit(s.objective, mission().title)
func talking() -> bool: return _lines.size() > 0
func talk_to(n: Npc) -> void:
	if talking(): advance(); return
	_who = n.named; var s := step(); n.state = "talk"; n._t = 60; Sfx.play("talk", -5)
	if s.get("type") == "talk" and s.npc == n.named: _lines = s.lines.duplicate()
	else: _lines = [{"Anbu": "Tea first, talk after. That's the rule here.", "Lakshmi": "Need rice, dal, soap? I have everything.", "Selvam": "Meter or no meter, my auto is the fastest."}.get(n.named, "Vanakkam!")]
	dialogue.emit(_who, _lines[0])
func advance() -> void:
	if not talking(): return
	_lines.pop_front(); Sfx.play("talk", -8, 1.1)
	if talking(): dialogue.emit(_who, _lines[0]); return
	dialogue.emit("", ""); if people.has(_who): people[_who]._t = 0
	var s := step(); if s.get("type") in ["talk", "say"] and s.npc == _who: finish_step()
func finish_step() -> void:
	var s := step()
	if s.get("gives") == "parcel": player.carrying = true
	if s.get("takes") == "parcel": player.carrying = false
	GameState.step += 1; var m := mission()
	if GameState.step >= m.steps.size(): var pay := int(m.reward) if not GameState.more.has("again") else int(m.reward) / 5; GameState.coins += pay; if not m.id in GameState.done: GameState.done.append(m.id)
	if GameState.step >= m.steps.size(): GameState.tally.erase("step_" + m.id); GameState.more.erase("again"); GameState.step = 0; GameState.count("mission"); Sfx.play("complete", -3); completed.emit(m.title, int(m.reward))
	else: Sfx.play("objective", -5); GameState.tally["step_" + m.id] = GameState.step
	begin(); save()
func save() -> bool:
	var L: Life = get_parent().life; get_parent().traffic.remember()
	get_parent().living.remember()
	if L.room: GameState.position = L.out_at; GameState.yaw = L.room.f.yaw; GameState.place = World.P.id; return GameState.save_game()
	if player.vehicle is Aeroplane: GameState.position = Vector3.ZERO; GameState.place = World.P.id; return GameState.save_game()
	GameState.position = Vector3(player.global_position.x, World.ground(player.global_position) + 0.3, player.global_position.z) if player.air else player.global_position + (Vector3(0, 0.2, 0) if not player.vehicle else Vector3(1.8, 0.4, 0)); GameState.yaw = player.heading; GameState.place = World.P.id; return GameState.save_game()
func _physics_process(dt: float) -> void:
	if not player or player.air or get_parent().life.room or get_parent().life.shift.size() > 0 or get_parent().race.active(): return
	var s := step(); _arm -= dt; if get_parent().tasks.busy(): return
	if talking() and people.has(_who) and s.get("type") != "say" and player.global_position.distance_to(people[_who].global_position) > 5: _lines = []; dialogue.emit("", ""); people[_who]._t = 0
	if s.is_empty() or not here(s) or s.type == "talk" or _arm > 0: return
	if not s.type in ["goto", "drive"]: call("_do_" + s.type, s, dt); return
	if s.type == "drive":
		var v := player.vehicle; var on: bool = v != null and not v is Boat and not v is Aeroplane and s.vehicle in [v.kind, "any"]
		if on and time_left < 0: time_left = s.time
		if time_left >= 0:
			time_left -= dt
			if time_left < 0: Sfx.play("fail", -4); GameState.toast.emit("Out of time", "The clock is back at the start. Get in and try again."); time_left = -1; if v: v.speed = 0; player.leave_vehicle()
		if not on: return
	if Vector2(player.global_position.x - marker.x, player.global_position.z - marker.z).length() < s.radius: finish_step()

# --- the livelier steps ------------------------------------------------------------
static var _seed := 0
func person(look: String, at: Vector3, job := "goon") -> Npc:
	_seed += 1; var b := Brain.make(880000 + _seed, World.P.head.state, "street vendor"); b.job = job; b.look = look; b.brave = 1.0; b.temper = 1.0; b.opinion = -0.3; b.home = at; b.pos = at; b.plan = [[0.0, "street", "", at, "the street"]]
	var n := Npc.make(b); n.mgr = get_parent().traffic; n.player = player; add_child(n); n.global_position = at; n.global_position.y = World.ground(at) + 0.05; n.state = "stand"; var e := World.P.nearest(at, 11, 4); if e[0] >= 0: n.e = e[0]; n.s = e[1]
	crew.append(n); return n
func _toast(a: String, b: String, bad := false) -> void: GameState.toast.emit(a, b); Sfx.play("fail" if bad else "objective", -6)
func _gap(p: Vector3) -> float: return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()
func _do_say(s: Dictionary, _dt: float) -> void:
	if talking() or player.vehicle and absf(player.vehicle.speed) > 4: return
	if not _on: _on = true; Sfx.play("objective", -2, 1.4); _arm = 1.0; return
	_who = s.npc; _lines = s.lines.duplicate(); if not player.vehicle: player._emote = "call"; player.rig.hold("phone"); get_tree().create_timer(6.0, false).timeout.connect(func(): if player._emote == "call": player._emote = ""; player.rig.hold(""))
	dialogue.emit(_who + ", on the phone", _lines[0])
## Bullies: at most two come at you together. The fight is won when all are down. Being beaten brings them back fresh.
func _do_fight(s: Dictionary, dt: float) -> void: if _brawl(marker, int(s.count), bool(s.get("boss", false)), dt): finish_step()
func _brawl(c: Vector3, n: int, boss: bool, dt: float) -> bool:
	var g := _gap(c)
	if not _on:
		if g > 45: return false
		_on = true; for i in n: var a := TAU * i / n; var p := person(["man_shirt", "man_tee"][i % 2], World.P.roadside(c + Vector3(cos(a), 0, sin(a)) * (1.5 + n * 0.5), 1.0, 0.7) if i > 0 else c); p.global_position += Vector3(cos(a), 0, sin(a)) * 0.8; p.brain.health = 70.0 if not boss or i > 0 else 170.0
		return false
	if g > 90: _clear(); return false
	var up := 0; var busy_ := 0
	for p in crew: if is_instance_valid(p) and not p.has_meta("beat") and p.state == "fight": busy_ += 1
	for p in crew:
		if not is_instance_valid(p) or p.has_meta("beat"): continue
		if p.state == "down" and p.brain.health <= 0: p.set_meta("beat", 1); p._t = 12.0; GameState.count("goon"); continue
		up += 1; var d := p.global_position.distance_to(player.global_position)
		if p.state in ["stand", "act", "talk"] and d < 11 and busy_ < 2 and not player.vehicle:
			busy_ += 1; p._start("fight", player, player.global_position); if _far_t <= 0: p.say("fight"); _far_t = 4.0
		elif p.state == "act" or p.state == "stand": p.rig.stance = move_toward(p.rig.stance, 1.0 if d < 14 else 0.0, dt)
	_far_t -= dt; return up == 0
## A runner: catch up on foot and bring them down, or cut them off with a vehicle.
func _do_chase(_s: Dictionary, dt: float) -> void:
	if not _on:
		if _gap(marker) > 30: return
		_on = true; var p := person("man_tee", marker); p.steal_run(); p._flee_from(player.global_position); p.say("flee"); _beam.hide(); return
	var r: Npc = crew[0] if crew.size() > 0 and is_instance_valid(crew[0]) else null; if not r: _clear(); return
	if r.state == "down": _toast("Got them!", "They drop what they were carrying."); GameState.count("chase"); r.brain.health = 100; crew.clear(); get_tree().create_timer(14.0, false).timeout.connect(func(): if is_instance_valid(r): r.queue_free()); finish_step(); return
	if r.state != "steal": r.steal_run()
	r._t = 30.0; marker = r.global_position; _far_t = _far_t + dt if _gap(marker) > 75 else 0.0
	if _far_t > 3: _toast("They got away", "Go back to where they were seen last.", true); begin()
## Somebody to follow: neither on their heels nor out of sight.
func _do_follow(s: Dictionary, dt: float) -> void:
	if not _on:
		if _gap(marker) > 28: return
		var to := spot(s.to); var way := World.P.route(marker, to); if way.size() < 2: finish_step(); return
		var p := person("man_formal", marker, "clerk"); p.speed = 1.65; p.follow(get_parent().traffic.citizens.beside(way, 1.0), to); p.rig.hold("bag"); _on = true; _goal = to; _beam.hide(); _toast("There!", "Stay between 6 and 40 metres."); return
	var r: Npc = crew[0] if is_instance_valid(crew[0]) else null; if not r or r.state in ["down", "flee", "cower"]: _toast("Noticed", "The clerk is frightened and goes home. Try again.", true); begin(); return
	marker = r.global_position; var g := _gap(marker); r._t = 900.0; if r.state != "commute": var w := World.P.route(marker, _goal); if w.size() > 1 and marker.distance_to(_goal) > 8: r.follow(get_parent().traffic.citizens.beside(w, r.side), _goal)
	if marker.distance_to(_goal) < 9: _toast("They went in", "Now you know the place."); r.queue_free(); crew.clear(); finish_step(); return
	var bad := g < 5.0 or g > 42.0; _far_t = _far_t + dt if bad else maxf(0, _far_t - dt * 0.7); objective.emit("%s    %s" % [s.objective, "TOO CLOSE" if g < 5 else ("TOO FAR" if g > 42 else "%d m" % g)], mission().title)
	if _far_t > 5.0: _toast("Noticed" if g < 20 else "Lost", "Start again from the beginning.", true); begin()
func _thing(kind: String, p: Vector3) -> Node3D:
	var n := MeshInstance3D.new(); var b := MeshBuilder.new(); match kind:
		"page": b.box("flat", Vector3(0, 0, 0), Vector3(0.24, 0.02, 0.32), Color(0.95, 0.92, 0.80)); b.box("flat", Vector3(0, 0.012, 0), Vector3(0.17, 0.004, 0.22), Color(0.25, 0.35, 0.70))
		"book": b.box("flat", Vector3(0, 0, 0), Vector3(0.26, 0.09, 0.36), Color(0.12, 0.22, 0.52)); b.box("flat", Vector3(0.01, 0, 0), Vector3(0.25, 0.06, 0.34), Color(0.92, 0.88, 0.76))
		"net": b.lathe("flat", Vector3(0, -0.1, 0), [Vector2(0.42, 0), Vector2(0.36, 0.18), Vector2(0.15, 0.30), Vector2(0, 0.32)], 10, Color(0.30, 0.55, 0.50))
		"wallet": b.box("flat", Vector3(0, 0, 0), Vector3(0.13, 0.04, 0.10), Color(0.35, 0.18, 0.08))
		_: b.box("flat", Vector3(0, 0, 0), Vector3(0.42, 0.30, 0.30), Color(0.72, 0.52, 0.30)); b.box("flat", Vector3(0, 0.16, 0), Vector3(0.36, 0.04, 0.24), Color(0.95, 0.55, 0.10))
	n.mesh = b.commit(); add_child(n); n.global_position = p + Vector3.UP * 0.45; var g := MeshInstance3D.new(); g.mesh = _beam.mesh; g.material_override = _beam.material_override; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.scale = Vector3(0.35, 0.16, 0.35); g.position.y = 1.9; n.add_child(g); items.append(n); return n
## Things lie at the kerbs around a spot, each where one can walk.
func scatter(kind: String, c: Vector3, n: int, r: float) -> void:
	var P := World.P; var g := RandomNumberGenerator.new(); g.seed = hash([c, n]); var got: Array[Vector3] = []
	for i in 200:
		if got.size() >= n: break
		var q := P.roadside(c + Vector3(g.randf_range(-r, r), 0, g.randf_range(-r, r)), 1.0 if g.randf() < 0.5 else -1.0, 0.8); q.y = World.ground(q); if P.on_road(q, -0.3) and i < 150 or q.distance_to(c) > r * 1.6 or got.any(func(x): return x.distance_to(q) < (5.0 if i < 100 else 2.0)): continue
		got.append(q); _thing(kind, q)
func _picked() -> bool:
	for q in items: if player.vehicle == null and Vector2(q.global_position.x - player.global_position.x, q.global_position.z - player.global_position.z).length() < 1.25 and absf(q.global_position.y - player.global_position.y) < 2.5: items.erase(q); q.queue_free(); Sfx.play("coin", -4, 1.2); return true
	return false
func _do_collect(s: Dictionary, dt: float) -> void:
	if not _on:
		if _gap(marker) > s.radius + 20: return
		_on = true; _beam.hide(); scatter(s.item, marker, int(s.count), s.radius); time_left = s.get("time", -1.0)
	for q in items: q.rotation.y += dt * 1.8
	_picked(); objective.emit("%s    %d left" % [s.objective, items.size()], mission().title); if items.size() > 0: marker = items[0].global_position
	if items.is_empty(): time_left = -1; finish_step(); return
	if time_left > 0: time_left -= dt; if time_left <= 0: _toast("Too late", "The rest has blown away. Try again.", true); begin()
func _do_photo(_s: Dictionary, _dt: float) -> void:
	if not _on: _on = true; _mark = int(GameState.tally.get("photo", 0))
	if int(GameState.tally.get("photo", 0)) > _mark: if _gap(marker) < 35: finish_step()
	else: _mark = int(GameState.tally.photo); _toast("Too far away", "Take the photo close to the marker.")
func _do_escape(s: Dictionary, dt: float) -> void:
	var L: Law = get_parent().traffic.law; if not _on: _on = true; _far_t = 0; L.heat = [0.0, 1.0, 2.4, 3.6][int(s.stars)]; L._seen = 16; _mark = L.busts; L._note(); get_parent().traffic._dispatch(); return
	if L.busts > _mark: _toast("They got you", "They are looking for you again. Run this time.", true); begin(); _arm = 6.0; return
	_far_t += dt; if _far_t > 2.0 and L.stars() == 0: _toast("Lost them", "Nobody is behind you any more."); finish_step()
# --- riding, tailing, closed roads, choices ----------------------------------------------------
func _line(who: String, t: String, secs_ := 4.6) -> void: dialogue.emit(who, t); _talk_t = secs_
## Somebody gets in beside you, or behind you on a bike, and talks while you drive. Hard knocks get an answer.
func _do_ride(s: Dictionary, dt: float) -> void:
	var v := player.vehicle; if _talk_t > 0: _talk_t -= dt; if _talk_t <= 0: dialogue.emit("", "")
	if not _on:
		if v == null or v is Boat or v is Aeroplane or absf(v.speed) > 0.9 or _gap(marker) > 7.0: return
		_on = true; var n: Npc = people.get(s.npc); _rider = CharacterRig.make(n.brain.look, n.rig.tints) if n else CharacterRig.make("woman_sari", {}); if n: n.hide()
		Seats.put(v, _rider); _lead = null; marker = spot(s.to); _beam.global_position = marker + Vector3.UP * 13; get_parent().way = World.P.route(v.global_position, marker); _say_i = 0; _talk_t = 0; _far_t = 3.0; _v0 = absf(v.speed); Sfx.play("click", -4, 0.6); objective.emit(s.drive, mission().title); return
	if not is_instance_valid(_rider): _toast("They got out", "Fetch them again.", true); if people.has(s.npc): people[s.npc].show()
	if not is_instance_valid(_rider): begin(); return
	if v == null or _rider.get_parent() != v: _far_t += dt; if _far_t > 25.0: if people.has(s.npc): people[s.npc].show()
	if v == null or _rider.get_parent() != v: if _far_t > 25.0: begin()
	if v == null or _rider.get_parent() != v: return
	var sp := absf(v.speed); if _v0 - sp > 3.2: _rider.flinch(); _line(s.npc, ["Aiyo! My back! Is this a road or a boxing ring?", "Slowly, slowly! I want to arrive in one piece.", "Who taught you to drive, a goat?"][randi() % 3]); _far_t = -5.0
	_v0 = sp; _far_t += dt; if _far_t > 7.5 and _say_i < s.lines.size() and sp > 2.0: _line(s.npc, s.lines[_say_i]); _say_i += 1; _far_t = 0.0
	if _gap(marker) < 13.0 and sp < 1.0: dialogue.emit("", ""); if people.has(s.npc): var n: Npc = people[s.npc]; n.global_position = World.P.roadside(marker, 1.0, 0.8); n.global_position.y = World.ground(n.global_position) + 0.05; n.show()
	if _gap(marker) < 13.0 and sp < 1.0: finish_step()
## A car drives off when you are close enough. Stay behind it: not in its mirror, not out of sight.
func _do_tail(s: Dictionary, dt: float) -> void:
	if not _on:
		if _gap(marker) > 45 or player.vehicle == null: return
		_way = World.P.route(marker, spot(s.to)); if _way.size() < 3: finish_step(); return
		_on = true; _lead = Vehicle.model(s.get("car", "sedan"), Color(s.get("colour", "#7a7f86"))); add_child(_lead); _goal = _way[_way.size() - 1]; _mark = 0; _v0 = 0.0; _say_i = 0; _far_t = 0.0; _beam.hide(); if s.get("rain", false): get_parent().weather.set_rain(true)
		_toast("There it is!", "Stay between 14 and 80 metres behind it."); return
	if not is_instance_valid(_lead): begin(); return
	# where the car is on its way, and whether somebody stands before it
	var p := _lead.global_position if _say_i > 0 else _way[0]; _say_i = 1; var a := Fair.at_way(_way, _v0); var d: Vector3 = a[1]; var keep := false
	for k in get_parent().traffic.cars: var q: Vector3 = k.global_position - p; if q.length() < 9.5 and q.dot(d) > 2.0 and absf(q.cross(d).y) < 1.7: keep = true
	_talk_t = _talk_t + dt if keep else 0.0; var g := _gap(p); var want := 0.0 if keep and _talk_t < 5.0 else (8.5 if g < 60 else 6.0); _lead.set_meta("v", move_toward(float(_lead.get_meta("v", 0.0)), want, dt * 4.0)); _v0 += float(_lead.get_meta("v")) * dt
	a = Fair.at_way(_way, _v0); d = a[1]; var o: Vector3 = a[0] + Vector3.UP.cross(d).normalized() * -1.6; var y := World.surface(o + Vector3.UP, 2.0, 5.0); o.y = (y if y != INF else World.ground(o)); _lead.global_position = _lead.global_position.lerp(o, 1.0 - exp(-9.0 * dt)) if _say_i > 0 and _lead.global_position.distance_to(o) < 12.0 else o; _lead.rotation.y = lerp_angle(_lead.rotation.y, atan2(d.x, d.z), 1 - exp(-4 * dt)); marker = _lead.global_position
	if marker.distance_to(_goal) < 12.0: _toast("It has stopped", "Remember this place."); var L := _lead; _lead = null; get_tree().create_timer(20.0, false).timeout.connect(L.queue_free); finish_step(); return
	var bad := g < 9.0 or g > 85.0; _far_t = _far_t + dt if bad else maxf(0, _far_t - dt * 0.7); objective.emit("%s    %s" % [s.objective, "TOO CLOSE" if g < 9 else ("TOO FAR" if g > 85 else "%d m" % g)], mission().title)
	if _far_t > 6.5: _toast("Noticed" if g < 30 else "Lost", "Go back to where it stood and try again.", true); begin()
## Police have closed the road. Talking helps, shouting does not.
func _do_gate(s: Dictionary, _dt: float) -> void:
	var L: Life = get_parent().life
	if not _on:
		if _gap(marker) > 60: return
		_on = true; _far_t = 0.0; var p := person("man_formal", marker, "police"); p.rig.stance = 0.0; var f := _thing_gate(marker); items.append(f); return
	if _gap(marker) > 4.6 or player.vehicle or L.asking(): return
	_far_t += _dt; if _far_t < 0.4: return
	_far_t = -3.0; var o := []; for q in s.options: o.append([q.t, _gate_says.bind(q)])
	Voice.say(s.text, 12, false, 1.0, true); L.ask("Constable", s.text, o)
func _gate_says(q: Dictionary) -> void:
	get_parent().life.close(); GameState.toast.emit("Constable", q.reply); Voice.say(q.reply, 12, false, 1.0, true)
	if q.get("ok", false): Sfx.play("whistle", -8); finish_step()
	else: _far_t = -4.0
func _thing_gate(c: Vector3) -> Node3D:
	var b := MeshBuilder.new(); for x in [-1.5, 0.0, 1.5]: b.box("metal", Vector3(x, 0.55, 0), Vector3(1.4, 0.10, 0.06), Color(0.95, 0.78, 0.10), "fbtd"); b.box("metal", Vector3(x, 0.95, 0), Vector3(1.4, 0.22, 0.06), Color(0.86, 0.12, 0.10) if x == 0.0 else Color(0.95, 0.95, 0.94), "fbtd"); for q in [-0.62, 0.62]: b.box("metal", Vector3(x + q, 0.5, 0), Vector3(0.05, 1.0, 0.05), Color(0.4, 0.4, 0.42), "fblr")
	var n := MeshInstance3D.new(); n.mesh = b.commit(); add_child(n); var e := World.P.nearest(c, 10, 4); if e[0] >= 0: var a := World.P.along(e[0], e[1]); n.global_position = Vector3(a[0].x, World.ground(a[0]), a[0].z); n.rotation.y = atan2(a[1].x, a[1].z)
	return n
## A decision of the player. It is remembered under its key, and some of them cost or bring something.
func _do_choose(s: Dictionary, _dt: float) -> void:
	var L: Life = get_parent().life; if _gap(marker) > 5.0 or L.asking() or player.vehicle: return
	var o := []; for q in s.options: o.append([q.t, _chosen.bind(s, q)])
	_talk(s.npc, s.text); L.ask(s.npc, s.text, o)
func _chosen(s: Dictionary, q: Dictionary) -> void:
	get_parent().life.close(); GameState.more["choice_" + str(s.key)] = q.k; if q.has("pay"): GameState.coins = maxi(0, GameState.coins + int(q.pay))
	if q.has("deed"): Deeds.add(int(q.deed))
	GameState.toast.emit(s.npc, q.reply); _talk(s.npc, q.reply); finish_step()
func _talk(who: String, t: String) -> void: Voice.say(t, absi(hash(who)) % 97, people.has(who) and String(people[who].brain.look).begins_with("woman"), 1.0, true)
