class_name Horse extends Vehicle
## A horse to ride. It walks and trots, gallops while you hold the run key, gets tired, and stops by itself before a wall.
## It is moved by the same ground-following code as the vehicles, but has no engine, garage, tyres or papers.
const TROT := 4.4
const GALLOP := 11.0
var rig: Animal
var wind := 1.0                      # breath left for the gallop
var bob := 0.0                       # how far the back lifts the rider
var stable := Vector3.INF
var alone := 0.0
var _phase := 0.0
var _said := 0.0
static func saddle(xf: Transform3D, coat := 0) -> Horse:
	var v := Horse.new(); v.kind = "horse"; v.spec = SPECS.horse.duplicate(); v.size = v.spec.size; v.transform = xf; v.home = xf; v.stable = xf.origin; v._model = Node3D.new(); v.rig = Animal.make("horse", coat); v._model.add_child(v.rig); v.add_child(v._model)
	var b := MeshBuilder.new(); b.lathe("cloth", Vector3(0, 0, 0), [Vector2(0.0, 0.0), Vector2(0.30, 0.0), Vector2(0.27, 0.07), Vector2(0.0, 0.09)], 12, Color(0.34, 0.16, 0.08)); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.scale = Vector3(0.75, 1, 1.05); m.position = Vector3(0, BACK, 0.10); v._model.add_child(m)
	var r := MeshBuilder.new(); for q in [-1.0, 1.0]: _strap(r, Vector3(q * 0.10, 1.72, 0.42), Vector3(q * 0.07, 1.80, 1.22))      # the reins, from the hands to the mouth
	var mr := MeshInstance3D.new(); mr.mesh = r.commit(); v._model.add_child(mr); v.reins = mr; return v
var reins: MeshInstance3D
static func _strap(b: MeshBuilder, p: Vector3, q: Vector3) -> void: b.xf = Transform3D(Basis.looking_at(q - p, Vector3.UP), (p + q) / 2); b.box("cloth", Vector3.ZERO, Vector3(0.008, 0.014, p.distance_to(q)), Color(0.16, 0.09, 0.05), "fblrtd"); b.xf = Transform3D()
const BACK := 1.36
func water_() -> bool: return true      # none of the rules for tyres, fuel and dents
func _ready() -> void: super(); _lamp.light_energy = 0.0
func _crash(_f: Vector3) -> void:
	speed = 0.0; if _said <= 0: _said = 4.0; Sfx.at("neigh", global_position, -4); rig.nod = -0.5; GameState.toast.emit("The horse refuses", "It saw the wall before you did.")
func _physics_process(dt: float) -> void:
	_said = maxf(0, _said - dt); var run := driver != null and GameInput.held("sprint") and wind > 0.02 and GameInput.throttle() > 0.3
	wind = clampf(wind + (-0.035 if run and speed > TROT else 0.05) * dt, 0, 1); spec.top = GALLOP * lerpf(0.75, 1.0, smoothstep(0.0, 0.3, wind)) if run else TROT
	if not run and speed > TROT: speed = move_toward(speed, TROT, 3.0 * dt)
	if driver and GameInput.throttle() < 0.05: speed = move_toward(speed, 0.0, 2.2 * dt)      # no leg, no speed
	super(dt); rig.speed = speed; rig.nod = move_toward(rig.nod, 0.0, dt); rig.turn = clampf(_steer * 0.6, -0.5, 0.5)
	if driver == null: rig.act = "graze" if alone > 4.0 and fmod(alone, 14.0) < 8.0 else ""
	else: rig.act = ""
	reins.visible = driver != null; rig.animate(dt); _phase = fmod(_phase + dt * (2.4 + speed * 0.9), TAU); bob = absf(sin(_phase)) * 0.055 * clampf(speed / 4.0, 0, 1.4); alone = 0.0 if driver else alone + dt
