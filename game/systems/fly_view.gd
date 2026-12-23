class_name FlyView extends Node3D
## The whole place from the air, like turning a globe: glide over it, read the names, zoom down to any street and step out there.
const NAME_COL := {"sight": Color("ffb81f"), "temple": Color("ffa07a"), "church": Color("e8d8ff"), "mosque": Color("a8f0c8"), "park": Color("a5e887"), "beach": Color("ffe9a8"), "station": Color("9fd0ff"), "school": Color("fff3dc"), "hospital": Color("ff9d92"), "cinema": Color("f3b0e6"), "market": Color("ffd59a"), "police": Color("9fb8ff")}
var on := false
var cam := Camera3D.new()
var focus := Node3D.new()               # the streets under the camera are loaded around this
var up := 260.0                         # metres above the ground
var yaw := 0.0
var pitch := -0.85
var spot := Vector3.ZERO                # where you would step out
var _to := 260.0
var _pos := Vector3.ZERO
var _names := Control.new()
var _streets: Array = []                # [position, name, class] once per street name and 400 m
var _vel := Vector3.ZERO
var _mark := MeshInstance3D.new()
var player: Player

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.far = 9000; cam.near = 0.3; cam.fov = 58; add_child(cam); add_child(focus)
	var layer := CanvasLayer.new(); layer.layer = 1; add_child(layer); layer.add_child(_names); _names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _names.mouse_filter = Control.MOUSE_FILTER_IGNORE; _names.draw.connect(_draw_names); _names.hide()
	var b := MeshBuilder.new(); b.lathe("flat", Vector3.ZERO, [Vector2(1.5, 0.3), Vector2(2.1, 0.3)], 28, Color(1.0, 0.62, 0.05)); b.lathe("flat", Vector3(0, 1.2, 0), [Vector2(0.0, 0), Vector2(0.7, 1.6), Vector2(0, 2.0)], 12, Color(0.92, 0.2, 0.12)); _mark.mesh = b.commit(); _mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mark.top_level = true; add_child(_mark); _mark.hide()
func start(at := Vector3.INF) -> void:
	var p := player.global_position if at == Vector3.INF else at; on = true; _pos = Vector3(p.x, 0, p.z); yaw = player.cam.yaw; pitch = -0.75; up = 30.0; _to = 240.0; _vel = Vector3.ZERO; _collect(); cam.current = true; _names.show(); _mark.show(); player.cam.active = false; player.set_physics_process(false); player._col.disabled = true; player.rig.visible = false; get_parent().world.focus = focus; _place(0)
func stop() -> void:
	if not on: return
	on = false; _names.hide(); _mark.hide(); player.cam.active = true; player.cam.cam.current = true; player.set_physics_process(true); player._col.disabled = false; player.rig.visible = true; get_parent().world.focus = player
func _collect() -> void:
	_streets.clear(); var P := World.P; var seen := {}
	for e in P.elen.size():
		var n := P.ename(e); if n == "" or P.elen[e] < 25: continue
		var q: Vector3 = P.along(e, P.elen[e] / 2)[0]; var k := "%s/%d/%d" % [n, floori(q.x / 400), floori(q.z / 400)]; if not seen.has(k): seen[k] = true; _streets.append([q, n, P.ecls(e)])
func _process(dt: float) -> void: if on: _place(dt)
func _place(dt: float) -> void:
	var g := GameInput; var l := g.look_delta(dt) if dt > 0 else Vector2.ZERO; yaw -= l.x; pitch = clampf(pitch - l.y, -1.55, 0.05); var mv := g.move_vector() if dt > 0 else Vector2.ZERO
	var z := float(g.held("crouch")) - float(g.held("jump")) + 3.5 * g.wheel(); _to = clampf(_to * exp(-z * dt * 1.6) if dt > 0 else _to, 6.0, 1600.0); up = lerpf(up, _to, 1 - exp(-4 * dt))
	var f := Vector3(-sin(yaw), 0, -cos(yaw)); var r := Vector3(cos(yaw), 0, -sin(yaw)); var fast := (0.55 * up + 14.0) * (2.4 if g.held("sprint") else 1.0); _vel = _vel.lerp((f * -mv.y + r * mv.x) * fast, 1 - exp(-6 * dt)); _pos = World.clamp_pos(_pos + _vel * dt); _pos.y = 0
	var gy := maxf(World.ground(_pos), World.water_level()); if up < 40: gy = maxf(gy, _roof(_pos, gy))
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), _pos + Vector3.UP * (gy + up))
	var d := -cam.global_basis.z; var t := minf((gy + up - World.ground(_pos)) / maxf(-d.y, 0.05), 700.0); var hit := World.clamp_pos(cam.global_position + d * t); hit.y = World.ground(hit); focus.global_position = hit
	var b := World.P.nearest(hit, 8, 4); if b[0] >= 0: spot = World.P.roadside(hit) + Vector3.UP * 0.15; _mark.global_position = spot; _mark.scale = Vector3.ONE * clampf(cam.global_position.distance_to(spot) / 45.0, 0.6, 9.0); player.global_position = spot; player.velocity = Vector3.ZERO; if up < 90: get_parent().traffic.fresh = maxf(get_parent().traffic.fresh, 0.4)      # the street below fills with its people
	_names.queue_redraw()
func _roof(p: Vector3, gy: float) -> float:      # never inside a house
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, gy + 120, p.z), Vector3(p.x, gy, p.z), 17)); return r.position.y if r else gy
func _draw_names() -> void:
	var P := World.P; var taken: Array[Rect2] = []; var S := _names.size; var all := []; var c := cam.global_position
	for q in P.head.get("pois", []): var w := Vector3(q[0], P.height(q[0], q[1]) + (14.0 if q[3] == "sight" else 7.0), q[1]); all.append([w.distance_to(c) * (0.35 if q[3] == "sight" else 1.0), w, q[2], q[3]])
	for q in _streets: var d: float = q[0].distance_to(c); if d < (1500.0 if q[2] <= 3 else 420.0): all.append([d * (1.1 if q[2] <= 3 else 2.2), q[0] + Vector3.UP * 0.5, q[1], ""])
	all.sort_custom(func(a, b): return a[0] < b[0]); var n := 0
	for q in all:
		if n >= 46 or q[0] > 2600: break
		if cam.is_position_behind(q[1]): continue
		var s := cam.unproject_position(q[1]);
		if s.x < -50 or s.y < 90 or s.x > S.x + 50 or s.y > S.y - 150: continue
		var big: bool = q[3] == "sight"; var fs := 19 if big else (15 if q[3] != "" else 14); var font := Style.font(false, 700 if big else 600); var w := font.get_string_size(q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var rc := Rect2(s.x - w / 2 - 6, s.y - fs - 2, w + 12, fs + 10); if taken.any(func(o): return o.intersects(rc)): continue
		taken.append(rc); n += 1; var col: Color = NAME_COL.get(q[3], Color(0.97, 0.96, 0.93)); if q[3] != "": _names.draw_circle(s + Vector2(0, 9), 5, Style.INK); _names.draw_circle(s + Vector2(0, 9), 3.5, col)
		_names.draw_string_outline(font, s + Vector2(-w / 2, 0), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(Style.INK, 0.9)); _names.draw_string(font, s + Vector2(-w / 2, 0), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
