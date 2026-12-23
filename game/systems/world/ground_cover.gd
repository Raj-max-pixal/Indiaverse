class_name GroundCover extends Node3D
## Grass tufts and tea bushes in a moving patch around the player. Positions are fixed to the world, so nothing swims.
const KIND := {"grass": {"step": 0.55, "cell": 5.0}, "tea": {"step": 1.0, "cell": 10.0}, "shrub_a": {"step": 2.9, "cell": 8.0}, "shrub_b": {"step": 4.3, "cell": 8.0}}
var P: Place
static var _nz: Image            # the same picture the ground shader uses, so tufts and bushes stand where the ground is green
static func green(x: float, z: float) -> float:
	var s := _nz.get_size(); var a := _nz.get_pixel(posmod(int(x * 0.0037 * s.x), s.x), posmod(int(z * 0.0037 * s.y), s.y)).g; var b := _nz.get_pixel(posmod(int(x * 0.021 * s.x), s.x), posmod(int(z * 0.021 * s.y), s.y)).r
	return smoothstep(0.44, 0.60, a * 0.62 + b * 0.38)
var _mi := {}
var _at := {}
var _job := {}
var _out := {}
var _mx := Mutex.new()
func _ready() -> void:
	_nz = load("res://assets/pbr/noise.png").get_image(); if _nz.is_compressed(): _nz.decompress()
	for k in KIND: var m := MultiMeshInstance3D.new(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k == "grass" or (k != "tea" and Settings.v.shadows < 3) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; m.multimesh = mm; m.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000)); add_child(m); _mi[k] = m
func open(p: Place) -> void: P = p; _at.clear(); for k in _mi: _mi[k].multimesh.instance_count = 0; _mi[k].multimesh.mesh = Props.mesh(k)
func stop() -> void:
	for k in _job: WorkerThreadPool.wait_for_task_completion(_job[k])
	_job.clear(); _out.clear()
func update(f: Vector3) -> void:
	if not P: return
	for k in KIND:
		var R: float = Settings.v.detail_range * {"grass": 0.28, "tea": 0.62}.get(k, 0.75); var c: float = KIND[k].cell; var at := Vector2i(roundi(f.x / c), roundi(f.z / c)); if k == "grass" and Settings.v.shadows == 0: R = 0
		if _job.has(k):
			_mx.lock(); var done := _out.has(k); _mx.unlock()
			if done: WorkerThreadPool.wait_for_task_completion(_job[k]); _job.erase(k); var b: PackedFloat32Array = _out[k]; _out.erase(k); var mm: MultiMesh = _mi[k].multimesh; mm.instance_count = b.size() / 16; if b.size() > 0: mm.buffer = b
		elif _at.get(k) != [at, R]: _at[k] = [at, R]; _job[k] = WorkerThreadPool.add_task(_fill.bind(k, Vector2(at) * c, R, P))
static func _h(x: int, y: int, s: int) -> float: var n := (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff; n = ((n ^ (n >> 13)) * 1103515245) & 0x7fffffff; return float((n ^ (n >> 16)) & 0xffff) / 65535.0
func _fill(k: String, o: Vector2, R: float, p: Place) -> void:
	var st: float = KIND[k].step; var b := PackedFloat32Array(); var tea := k == "tea"
	if R > 0:
		var i0 := int(floorf((o.x - R) / st)); var j0 := int(floorf((o.y - R) / st)); var n := int(2 * R / st)
		for j in range(j0, j0 + n):
			for i in range(i0, i0 + n):
				var h0 := _h(i, j, 1); var x := (i + 0.15 + 0.7 * h0) * st; var z := (j + 0.15 + 0.7 * _h(i, j, 2)) * st; var dd := Vector2(x, z).distance_squared_to(o); if dd > R * R: continue
				var l := p.land_at(x, z); var y := 0.0
				if tea:       # bushes sit on contour rows
					if l != 3: continue
					var nr := p.normal(x, z); y = p.height(x, z); var g := Vector2(nr.x, nr.z); var gl := g.length(); var dir := Vector2(0.7, 0.7) if gl < 0.17 else g / gl; var rows := (x * 0.7 + z * 0.7) / 1.35 if gl < 0.17 else y / maxf(0.25, gl) / 1.35; var off := rows - roundf(rows); if absf(off) > 0.42: continue
					var s := 0.95 + 0.25 * h0; x += dir.x * off * 1.35; z += dir.y * off * 1.35; y = p.height(x, z) - 0.12; var tx := Vector3(-dir.y, 0, dir.x); tx.y = p.height(x + tx.x, z + tx.z) - p.height(x, z); tx = tx.normalized(); var tz := Vector3(dir.x, 0, dir.y); var c := 0.85 + 0.3 * h0
					b.append_array([tx.x * s, 0.0, tz.x * s, x, tx.y * s, s, 0.0, y, tx.z * s, 0.0, tz.z * s, z, c, c, c * 0.95, 1.0])
				else:
					var q: float = [0.03, 0.85, 0.40, 0.0, 0.55, 0.0, 0.05, 0.0, 0.0, 0.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0][l & 15] if l < 16 else 0.0; if l == 0: q = lerpf(0.02, 0.62, green(x, z))
					if k != "grass": q = lerpf(0.02, 0.34, green(x, z)) if l == 0 else ([0.0, 0.10, 0.45, 0.0, 0.03, 0.02, 0.06, 0.0, 0.0, 0.10][l] if l < 10 else 0.0)
					if _h(i, j, 3) > q or p.land_at(x + 2.2, z) > 15 or p.land_at(x - 2.2, z) > 15 or p.land_at(x, z + 2.2) > 15 or p.land_at(x, z - 2.2) > 15: continue
					if p.paved(Vector3(x, 0, z)): continue
					if k != "grass" and p.corners_near(p.chunk_of(Vector3(x, 0, z)), Vector2(x, z), 2.2) > 0: continue
					y = p.height(x, z) - 0.02; var a := h0 * 6.28; var s := (0.7 + 0.7 * _h(i, j, 4)) * (1.4 if l == 4 else 1.0) * clampf((R * R - dd) / (R * R * 0.35), 0.2, 1.0); var ca := cos(a) * s; var sa := sin(a) * s; var c := 0.75 + 0.45 * _h(i, j, 5)
					b.append_array([ca, 0.0, sa, x, 0.0, s, 0.0, y, -sa, 0.0, ca, z, c, c, c, 1.0])
	_mx.lock(); _out[k] = b; _mx.unlock()
