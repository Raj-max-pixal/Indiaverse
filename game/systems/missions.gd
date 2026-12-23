class_name Missions extends Node3D
## Runs missions from data/missions.json. Step types: talk, goto, drive. New missions need no code.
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

func _ready() -> void:
	current = self; data = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions.json"))
	var c := CylinderMesh.new(); c.top_radius = 0.9; c.bottom_radius = 0.9; c.height = 26; c.cap_top = false; c.cap_bottom = false; _beam.mesh = c; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never, fog_disabled; void fragment(){ float a=pow(UV.y*2.0-0.02,1.0); float y=clamp(UV.y*2.0,0.0,1.0); ALBEDO=vec3(1.0,0.62,0.10); ALPHA=pow(y,3.0)*0.26*(0.8+0.2*sin(TIME*3.0)); }"); add_child(_beam); _beam.hide()
## Puts this place's mission characters beside their street.
func people_here() -> void:
	for n in people: people[n].queue_free()
	people.clear(); var P := World.P
	for n in data.people:
		var q: Dictionary = data.people[n]; if q.place != P.id: continue
		var b := Brain.make(int(q.seed), P.head.state, "street vendor"); b.look = q.look; var p := Npc.make(b, n); p.state = "stand"; add_child(p); var at := P.roadside(Vector3(q.at[0], 0, q.at[1]), 1.0, 0.95); p.global_position = at; var e := P.nearest(at, 8, 4); if e[0] >= 0: p.e = e[0]; p.s = e[1]
		var d: Vector3 = P.along(e[0], e[1])[0] - at; p._heading = atan2(d.x, d.z); p.set_meta("yaw", p._heading); people[n] = p
func here(st: Dictionary) -> bool: return World.P != null and st.get("place", "chennai") == World.P.id
func mission() -> Dictionary: return data.missions[GameState.mission] if GameState.mission < data.missions.size() else {}
func step() -> Dictionary: var m := mission(); return m.steps[GameState.step] if not m.is_empty() and GameState.step < m.steps.size() else {}
func begin() -> void:
	time_left = -1; _arm = 0.5; var s := step(); marker = Vector3.INF; player.carrying = false
	if s.is_empty(): _beam.hide(); objective.emit("Explore South India. Press T to travel.", "Free roam"); return
	for i in GameState.step:
		var q: Dictionary = mission().steps[i]
		if q.get("gives") == "parcel": player.carrying = true
		if q.get("takes") == "parcel": player.carrying = false
	if not here(s): _beam.hide(); objective.emit("Press T and travel to %s" % Place.index()[s.get("place", "chennai")].name, mission().title); return
	if s.type == "talk": marker = people[s.npc].global_position
	else: marker = Vector3(s.to[0], World.P.height(s.to[0], s.to[1]), s.to[1])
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
	dialogue.emit("", ""); people[_who]._t = 0; var s := step(); if s.get("type") == "talk" and s.npc == _who: finish_step()
func finish_step() -> void:
	var s := step()
	if s.get("gives") == "parcel": player.carrying = true
	if s.get("takes") == "parcel": player.carrying = false
	GameState.step += 1; var m := mission()
	if GameState.step >= m.steps.size(): GameState.coins += int(m.reward); GameState.done.append(m.id); GameState.mission += 1; GameState.step = 0; Sfx.play("complete", -3); completed.emit(m.title, int(m.reward))
	else: Sfx.play("objective", -5)
	begin(); save()
func save() -> bool:
	var L: Life = get_parent().life; get_parent().traffic.remember()
	if L.room: GameState.position = L.out_at; GameState.yaw = L.room.f.yaw; GameState.place = World.P.id; return GameState.save_game()
	if player.vehicle is Aeroplane: GameState.position = Vector3.ZERO; GameState.place = World.P.id; return GameState.save_game()
	GameState.position = Vector3(player.global_position.x, World.ground(player.global_position) + 0.3, player.global_position.z) if player.air else player.global_position + (Vector3(0, 0.2, 0) if not player.vehicle else Vector3(1.8, 0.4, 0)); GameState.yaw = player.heading; GameState.place = World.P.id; return GameState.save_game()
func _physics_process(dt: float) -> void:
	if not player or player.air or get_parent().life.room or get_parent().life.shift.size() > 0 or get_parent().race.active(): return
	var s := step(); _arm -= dt
	if talking() and player.global_position.distance_to(people[_who].global_position) > 5: _lines = []; dialogue.emit("", ""); people[_who]._t = 0
	if s.is_empty() or not here(s) or s.type == "talk" or _arm > 0: return
	if s.type == "drive":
		var v := player.vehicle; var on: bool = v != null and v.kind == s.vehicle
		if on and time_left < 0: time_left = s.time
		if time_left >= 0:
			time_left -= dt
			if time_left < 0: Sfx.play("fail", -4); GameState.toast.emit("Out of time", "Selvam reset the clock. Get in the auto and try again."); time_left = -1; if v: v.speed = 0; player.leave_vehicle()
		if not on: return
	if Vector2(player.global_position.x - marker.x, player.global_position.z - marker.z).length() < s.radius: finish_step()
