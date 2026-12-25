class_name Monsoon extends Node3D
## A wet evening: frogs call from the grass, drops drum on tin roofs, the stalls fry hot bajji, and a paper boat sails down the water at the kerb.
var main: Node
var boats: Array = []            # [node, way, left]
var _frog := 3.0
var _tin := AudioStreamPlayer.new()
var _boat_day := -1
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_tin); _tin.volume_db = -60
	var s: AudioStream = Sfx.stream("tinroof"); if s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	_tin.stream = s; if _tin.bus != "Sfx" and AudioServer.get_bus_index("Sfx") >= 0: _tin.bus = "Sfx"
static func wet() -> bool: return Weather.rain > 0.3
static func boat_mesh() -> ArrayMesh:
	var b := MeshBuilder.new(); var c := Color(0.93, 0.93, 0.90); for s in [1.0, -1.0]: for q in [[Vector3(0, 0, 0.17), Vector3(s * 0.065, 0.075, 0.0), Vector3(s * 0.045, 0, 0.0), Vector3(0, -0.01, 0.09)], [Vector3(0, 0, -0.17), Vector3(s * 0.065, 0.075, 0.0), Vector3(s * 0.045, 0, 0.0), Vector3(0, -0.01, -0.09)]]: Wild._fin(b, "flat", q, c.darkened(0.06 if s > 0 else 0.0))
	Wild._fin(b, "flat", [Vector3(0, 0.0, 0.07), Vector3(0, 0.13, 0.002), Vector3(0, 0.13, -0.002), Vector3(0, 0.0, -0.07)], c); return b.commit()
## Hot bajji instead of the usual snack while it rains.
static func stall(o: Dictionary) -> Dictionary:
	if not wet(): return o
	return {"label": "Hot chilli bajji · ₹25", "price": 25, "heal": 70, "name": "Hot chilli bajji", "reply": "Crisp outside, burning inside, rain all around. There is nothing better on this day.", "wet": 0.05, "bajji": true}
func offer() -> Dictionary:
	if not wet() or main.player.vehicle or main.life.room or main.player.pace() > 0.3 or boats.size() > 2: return {}
	var b := World.P.nearest(main.player.global_position, 8, 1); if b[0] < 0: return {}
	var gap: float = absf(b[2] - World.P.ewidth(b[0]) / 2); return {"label": "Fold a paper boat", "call": fold, "price": 0} if gap < 1.3 else {}
func fold() -> void: main.life._do("kneel", 3.0, _sail, Vector3.INF, INF, "Folding: once, twice, corners in, pull")
func _sail() -> void:
	var P := World.P; var b := P.nearest(main.player.global_position, 8, 1); if b[0] < 0: return
	var a := P.along(b[0], b[1]); var side: Vector3 = Vector3.UP.cross(a[1]); if side.dot(main.player.global_position - a[0]) < 0: side = -side
	var t: Vector3 = a[1]; var y0 := P.height(a[0].x, a[0].z); var q: Vector3 = a[0] + t * 12.0; if P.height(q.x, q.z) > y0: t = -t      # water runs down
	var n := MeshInstance3D.new(); n.mesh = boat_mesh(); add_child(n); var at: Vector3 = a[0] + side * (P.ewidth(b[0]) / 2 - 0.35); at.y = World.ground(at) + 0.03; n.global_position = at; n.rotation.y = atan2(t.x, t.z); boats.append([n, t, 26.0]); GameState.count("boat")
	GameState.toast.emit("A paper boat", "It turns once, and off it goes." if _boat_day == GameState.day else "You were seven the last time. Run beside it!"); if _boat_day != GameState.day: _boat_day = GameState.day; GameState.energy = minf(1, GameState.energy + 0.04)
func _process(dt: float) -> void:
	var out: bool = main.state == main.PLAY and World.P != null and main.life.room == null; var p: Vector3 = main.player.global_position
	var under: bool = out and wet() and main.weather.covered(p); _tin.volume_db = move_toward(_tin.volume_db, -14.0 if under else -60.0, dt * 45); if _tin.volume_db > -50 and not _tin.playing: _tin.play()
	elif _tin.volume_db <= -50 and _tin.playing: _tin.stop()
	_frog -= dt; if _frog <= 0: _frog = randf_range(0.7, 3.2); if out and wet() and (GameState.hour > 16.5 or GameState.hour < 6): var a := randf() * TAU; Sfx.at("frog", p + Vector3(cos(a), 0, sin(a)) * randf_range(7, 24), -9, randf_range(0.8, 1.25))
	for i in range(boats.size() - 1, -1, -1):
		var b: Array = boats[i]; b[2] -= dt; var n: Node3D = b[0]; var to: Vector3 = n.global_position + b[1] * dt * 1.25; to.y = World.ground(to) + 0.03; n.global_position = to; n.rotation.z = sin(b[2] * 3.0) * 0.10; n.rotation.y += sin(b[2] * 0.9) * dt * 0.5
		if b[2] < 0: n.queue_free(); boats.remove_at(i)
