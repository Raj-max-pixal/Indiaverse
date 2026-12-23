class_name Npc extends AnimatableBody3D
## Pedestrian: walks the footpaths, crosses at zebra crossings, reacts to the player and traffic.
const Y := 0.14
const SKINS := [Color(0.92, 0.76, 0.64), Color(0.78, 0.62, 0.51), Color(0.64, 0.49, 0.40), Color(0.85, 0.69, 0.57)]
const LOOKS := {
	"man_shirt": {"top": [Color(0.45, 0.65, 0.90), Color(0.92, 0.85, 0.72), Color(0.85, 0.45, 0.40), Color(0.60, 0.80, 0.62), Color(0.72, 0.56, 0.32)], "bottom": [Color(0.18, 0.18, 0.22), Color(0.36, 0.28, 0.20), Color(0.30, 0.34, 0.42)]},
	"man_veshti": {"top": [Color(0.98, 0.97, 0.93), Color(0.70, 0.84, 0.95), Color(0.97, 0.88, 0.66)], "bottom": [Color(0.98, 0.97, 0.94)], "accent": [Color(0.75, 0.10, 0.12), Color(0.10, 0.40, 0.18), Color(0.78, 0.58, 0.15)]},
	"woman_sari": {"bottom": [Color(0.78, 0.10, 0.22), Color(0.08, 0.42, 0.38), Color(0.55, 0.16, 0.48), Color(0.95, 0.55, 0.10), Color(0.12, 0.24, 0.55)], "top": [Color(0.95, 0.74, 0.22)], "accent": [Color(0.90, 0.68, 0.20), Color(0.20, 0.45, 0.30), Color(0.85, 0.80, 0.70)]},
	"woman_kurta": {"top": [Color(0.95, 0.42, 0.45), Color(0.25, 0.60, 0.62), Color(0.96, 0.78, 0.30), Color(0.58, 0.45, 0.78)], "bottom": [Color(0.95, 0.93, 0.88), Color(0.16, 0.16, 0.22)], "accent": [Color(0.98, 0.92, 0.80), Color(0.85, 0.20, 0.35)]},
}
const LINES := ["Vanakkam! Hot day, isn't it?", "The filter coffee at Murugan's is worth the walk.", "Beach road is east. Just follow the sea breeze.", "Mind the autos when you cross, thambi.", "Have you seen the gopuram lit up at night?", "Bus is late again. Same story every day.", "Semma weather by the beach this evening.", "You are new here? Welcome to Chennai!"]
var kind := ""
var named := ""                  # non-empty for mission characters: they stay put
var rig: CharacterRig
var chunk := Vector2i.ZERO
var corner := 0
var dirn := 1
var goal := Vector3.ZERO
var state := "walk"
var speed := 1.3
var _t := 0.0
var _heading := 0.0
var _lod := 0
var _rng := RandomNumberGenerator.new()
var player: Player

static func make(k: String, seed_: int, name_ := "") -> Npc:
	var n := Npc.new(); n.kind = k; n.named = name_; n._rng.seed = seed_; var t := {"skin": SKINS[n._rng.randi() % 4]}
	for s in LOOKS[k]: t[s] = LOOKS[k][s][n._rng.randi() % LOOKS[k][s].size()]
	n.rig = CharacterRig.make(k, t); n.add_child(n.rig); n.speed = n._rng.randf_range(1.0, 1.55) * (0.8 if k in ["man_veshti", "woman_sari"] else 1.0); return n
func _ready() -> void:
	sync_to_physics = false; collision_layer = 4; collision_mask = 0; add_to_group("npc"); add_to_group("interactable"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.26; s.height = 1.65; c.shape = s; c.position.y = 0.83; add_child(c)

func place(k: Vector2i, cn: int, frac: float) -> void:
	chunk = k; corner = cn; dirn = 1 if _rng.randf() < 0.5 else -1; var a := _pt(corner); _next(false); global_position = a.lerp(goal, frac); _heading = atan2(goal.x - a.x, goal.z - a.z); rotation.y = _heading
func _pt(c: int) -> Vector3:
	var o := Vector2(chunk) * 80; var off := 6.9 + 0.5 * sin(hash(get_instance_id()) % 7)
	if chunk.x >= ChunkBuilder.SEA_X: return Vector3(o.x + 9.5 + off - 6.9, Y, o.y + (0.0 if c % 4 < 2 else 80.0))
	return Vector3(o.x + [off, 80 - off, 80 - off, off][c % 4], Y, o.y + [off, off, 80 - off, 80 - off][c % 4])
func _next(cross := true) -> void:
	if chunk.x >= ChunkBuilder.SEA_X:
		if cross: chunk.y += 1 if corner >= 2 else -1
		corner = 2 if dirn > 0 else 0; if (corner == 2) != (dirn > 0): dirn = -dirn
		goal = _pt(corner); return
	if cross and _rng.randf() < 0.35:   # straight over the zebra to the facing corner
		var dx: int = [-1, 1, 1, -1][corner]; var dz: int = [-1, -1, 1, 1][corner]
		if _rng.randf() < 0.5: 
			if chunk.x + dx < ChunkBuilder.SEA_X: chunk.x += dx; corner = [1, 0, 3, 2][corner]; goal = _pt(corner); return
		else: chunk.y += dz; corner = [3, 2, 1, 0][corner]; goal = _pt(corner); return
	corner = posmod(corner + dirn, 4); goal = _pt(corner)

func prompt() -> String: return "" if state in ["flee", "hurt"] or kind == "" else "Talk" + (" to " + named if named != "" else "")
func interact(p: Player) -> void:
	if named != "": Missions.current.talk_to(self); return
	if state == "walk" or state == "idle": state = "talk"; _t = 3.5; GameState.toast.emit("", LINES[_rng.randi() % LINES.size()]); Sfx.play("talk", -6, _rng.randf_range(0.9, 1.2)); player = p
func scare(p: Vector3, r: float) -> void:
	if named == "" and global_position.distance_to(p) < r and state == "walk": state = "idle"; _t = 0.8; rig.flinch()
func on_punched(p: Player) -> void:
	rig.flinch(); player = p
	if named != "": GameState.toast.emit(named, "Aiyo! What was that for?"); return
	state = "flee"; _t = 6.0; get_tree().call_group("npc", "scare", global_position, 7.0)
func jump_aside(from: Vector3, f: Vector3) -> void:
	if state == "aside" or named != "": return
	var side := f.cross(Vector3.UP).normalized(); if side.dot(global_position - from) < 0: side = -side
	state = "aside"; _t = 0.55; goal = global_position + side * 2.6; rig.flinch()

func _physics_process(dt: float) -> void:
	if not player: player = get_tree().get_first_node_in_group("player"); if not player: return
	var d := global_position.distance_squared_to(player.global_position); _lod += 1; var every := 1 if d < 900 else (2 if d < 3000 else 4)
	if _lod % every: return
	dt *= every; _t -= dt; var v := 0.0; var face := _heading; var to := goal - global_position; to.y = 0
	match state:
		"walk":
			if named != "": state = "stand"
			elif to.length() < 0.4:
				_next()
				if _rng.randf() < 0.18: state = "idle"; _t = _rng.randf_range(2, 6)
			else:
				v = speed; face = atan2(to.x, to.z); var pd := player.global_position - global_position; var fw := Vector3(sin(_heading), 0, cos(_heading))
				if pd.length() < 1.3 and pd.dot(fw) > 0.3: face += 0.9 if pd.dot(fw.cross(Vector3.UP)) > 0 else -0.9; v *= 0.7
				if _crossing() and _car_near(): v = 0.0
		"idle": if _t <= 0: state = "walk"
		"stand", "talk":
			if d < 16: face = atan2(player.global_position.x - global_position.x, player.global_position.z - global_position.z)
			elif has_meta("yaw"): face = get_meta("yaw")
			rig.talking = move_toward(rig.talking, 1.0 if _t > 0 and state == "talk" else 0.0, dt * 3); if state == "talk" and _t <= 0: state = "walk" if named == "" else "stand"
		"flee":
			face = atan2(to.x, to.z); v = 4.2; if to.length() < 0.5: _next(false)
			if _t <= 0: state = "walk"
		"aside": face = atan2(to.x, to.z); v = 4.5 if to.length() > 0.2 else 0.0; if _t <= 0: state = "idle"; _t = 1.2; _next(false)
	_heading = lerp_angle(_heading, face, 1 - exp(-7 * dt)); rotation.y = _heading
	if v > 0: global_position += Vector3(sin(_heading), 0, cos(_heading)) * v * dt
	var lx := fposmod(global_position.x, 80); var lz := fposmod(global_position.z, 80); global_position.y = move_toward(global_position.y, Y if (lx > 5 and lx < 75 and lz > 5 and lz < 75) or global_position.x > 325 else 0.0, dt * 1.5)
	if named == "": rig.talking = 0.0 if state != "talk" else rig.talking
	rig.speed = lerpf(rig.speed, v, 0.25); if d < 6400: rig.animate(dt)
func _crossing() -> bool: var lx := fposmod(global_position.x, 80); var lz := fposmod(global_position.z, 80); return minf(minf(lx, 80 - lx), minf(lz, 80 - lz)) > 4.6 and (goal - global_position).length() < 14 and minf(minf(lx, 80 - lx), minf(lz, 80 - lz)) < 6.0
func _car_near() -> bool:
	for c in get_tree().get_nodes_in_group("traffic"): if c.speed > 1 and c.global_position.distance_squared_to(global_position + (goal - global_position).normalized() * 5) < 80: return true
	return false
