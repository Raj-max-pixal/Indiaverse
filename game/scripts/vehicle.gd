class_name Vehicle extends CharacterBody3D
## Arcade vehicle: bicycle steering, grip-limited turning, ray-cast ride height.
const SPECS := {
	"auto": {"size": Vector3(1.3, 1.5, 2.6), "top": 14.0, "acc": 4.6, "brake": 11.0, "base": 1.8, "steer": 0.62, "seat": Vector3(0, -0.20, 0.0), "cam_dist": 5.2, "cam_height": 1.9, "engine": "engine_auto", "horn": "horn_auto", "name": "auto-rickshaw"},
	"car": {"size": Vector3(1.65, 1.35, 3.8), "top": 25.0, "acc": 6.5, "brake": 15.0, "base": 2.4, "steer": 0.56, "seat": Vector3(-0.36, 0.54, -0.18), "recline": 0.22, "fit": 0.93, "cam_dist": 6.0, "cam_height": 1.8, "engine": "engine_car", "horn": "horn_auto", "name": "car"},
	"sport": {"size": Vector3(1.88, 1.1, 4.3), "top": 42.0, "acc": 13.0, "brake": 24.0, "base": 2.6, "steer": 0.56, "seat": Vector3(-0.36, 0.325, -0.38), "recline": 0.46, "fit": 0.88, "cam_dist": 5.8, "cam_height": 1.55, "engine": "engine_car", "horn": "horn_auto", "name": "sports car"},
	"bike": {"size": Vector3(0.7, 1.2, 2.1), "top": 31.0, "acc": 9.5, "brake": 16.0, "base": 1.44, "steer": 0.55, "seat": Vector3(0, 0.02, -0.38), "cam_dist": 4.4, "cam_height": 1.75, "engine": "engine_auto", "horn": "horn_auto", "name": "motorbike"},
	"bus": {"size": Vector3(2.5, 2.6, 9.4), "top": 17.0, "acc": 2.6, "brake": 8.0, "base": 5.4, "steer": 0.68, "seat": null, "cam_dist": 11.5, "cam_height": 3.6, "engine": "engine_bus", "horn": "horn_bus", "name": "city bus"},
	"scooter": {"size": Vector3(0.6, 1.2, 1.8), "top": 17.0, "acc": 5.5, "brake": 11.0, "base": 1.25, "steer": 0.6, "seat": Vector3(0, -0.12, -0.42), "cam_dist": 4.2, "cam_height": 1.7, "engine": "engine_car", "horn": "horn_auto", "name": "scooter"},
	"hatch": {"size": Vector3(1.62, 1.4, 3.65), "top": 24.0, "acc": 7.0, "brake": 15.0, "base": 2.3, "steer": 0.6, "seat": Vector3(-0.35, 0.56, -0.17), "recline": 0.2, "fit": 0.93, "cam_dist": 5.8, "cam_height": 1.8, "engine": "engine_car", "horn": "horn_auto", "name": "hatchback Chittu"},
	"suv": {"size": Vector3(1.8, 1.6, 4.1), "top": 27.0, "acc": 6.8, "brake": 15.0, "base": 2.5, "steer": 0.54, "seat": Vector3(-0.39, 0.68, -0.19), "recline": 0.18, "fit": 0.93, "cam_dist": 6.6, "cam_height": 2.1, "engine": "engine_car", "horn": "horn_auto", "name": "big jeep Yaanai"},
	"taxi": {"size": Vector3(1.65, 1.4, 3.8), "top": 24.0, "acc": 6.3, "brake": 15.0, "base": 2.4, "steer": 0.56, "seat": Vector3(-0.36, 0.54, -0.18), "recline": 0.22, "fit": 0.93, "cam_dist": 6.0, "cam_height": 1.8, "engine": "engine_car", "horn": "horn_auto", "name": "taxi"},
	"police": {"size": Vector3(1.78, 1.6, 4.1), "top": 29.0, "acc": 8.0, "brake": 17.0, "base": 2.5, "steer": 0.56, "seat": Vector3(-0.38, 0.65, -0.19), "recline": 0.18, "fit": 0.93, "cam_dist": 6.4, "cam_height": 2.0, "engine": "engine_car", "horn": "horn_auto", "name": "police car"},
	"police_bike": {"size": Vector3(0.8, 1.2, 2.1), "top": 33.0, "acc": 10.0, "brake": 17.0, "base": 1.44, "steer": 0.55, "seat": Vector3(0, 0.02, -0.38), "cam_dist": 4.4, "cam_height": 1.75, "engine": "engine_auto", "horn": "horn_auto", "name": "police bike"},
	"moped": {"size": Vector3(0.62, 1.2, 1.85), "top": 19.0, "acc": 6.0, "brake": 12.0, "base": 1.25, "steer": 0.6, "seat": Vector3(0, -0.12, -0.42), "cam_dist": 4.2, "cam_height": 1.7, "engine": "engine_auto", "horn": "horn_auto", "name": "family scooter Mallige"},
	"ambulance": {"size": Vector3(1.85, 2.0, 4.9), "top": 25.0, "acc": 5.5, "brake": 14.0, "base": 3.0, "steer": 0.56, "seat": null, "cam_dist": 7.4, "cam_height": 2.5, "engine": "engine_bus", "horn": "horn_auto", "name": "ambulance"},
	"lorry": {"size": Vector3(2.4, 2.7, 7.2), "top": 18.0, "acc": 2.6, "brake": 9.0, "base": 4.85, "steer": 0.6, "seat": null, "cam_dist": 10.5, "cam_height": 3.4, "engine": "engine_bus", "horn": "horn_bus", "name": "goods lorry"},
	"fire_engine": {"size": Vector3(2.35, 2.4, 6.9), "top": 22.0, "acc": 3.6, "brake": 10.0, "base": 4.5, "steer": 0.6, "seat": null, "cam_dist": 10.0, "cam_height": 3.3, "engine": "engine_bus", "horn": "horn_bus", "name": "fire engine"},
	"digger": {"size": Vector3(2.1, 2.6, 5.0), "top": 9.0, "acc": 2.2, "brake": 8.0, "base": 2.3, "steer": 0.7, "seat": Vector3(0, 0.42, -0.46), "cam_dist": 8.6, "cam_height": 3.0, "engine": "engine_bus", "horn": "horn_bus", "name": "digger", "open": true},
	"tractor": {"size": Vector3(1.7, 1.6, 3.2), "top": 10.0, "acc": 2.6, "brake": 8.0, "base": 1.8, "steer": 0.75, "seat": Vector3(0, 0.22, -0.52), "cam_dist": 6.4, "cam_height": 2.4, "engine": "engine_bus", "horn": "horn_auto", "name": "tractor"},
	"pickup": {"size": Vector3(1.55, 1.7, 3.7), "top": 20.0, "acc": 4.6, "brake": 12.0, "base": 2.15, "steer": 0.6, "seat": null, "cam_dist": 6.4, "cam_height": 2.1, "engine": "engine_auto", "horn": "horn_auto", "name": "mini lorry"},
	"horse": {"size": Vector3(0.7, 1.7, 2.1), "top": 4.4, "acc": 3.4, "brake": 6.0, "base": 1.5, "steer": 0.9, "seat": Vector3(0, 0.55, -0.05), "cam_dist": 5.2, "cam_height": 2.5, "engine": "", "horn": "neigh", "name": "horse"},
	"cycle": {"size": Vector3(0.55, 1.1, 1.8), "top": 8.0, "acc": 2.2, "brake": 7.0, "base": 1.16, "steer": 0.7, "seat": Vector3(0, 0.08, -0.26), "cam_dist": 4.0, "cam_height": 1.7, "engine": "", "horn": "beep", "name": "cycle"},
	"escooter": {"size": Vector3(0.6, 1.2, 1.85), "top": 20.0, "acc": 7.0, "brake": 12.0, "base": 1.25, "steer": 0.6, "seat": Vector3(0, -0.13, -0.40), "cam_dist": 4.2, "cam_height": 1.7, "engine": "", "horn": "horn_auto", "name": "electric scooter"},
	"cruiser": {"size": Vector3(0.75, 1.2, 2.3), "top": 32.0, "acc": 8.5, "brake": 14.0, "base": 1.58, "steer": 0.52, "seat": Vector3(0, -0.03, -0.30), "cam_dist": 4.6, "cam_height": 1.75, "engine": "engine_auto", "horn": "horn_auto", "name": "cruiser"},
	"streetbike": {"size": Vector3(0.75, 1.2, 2.1), "top": 35.0, "acc": 11.0, "brake": 17.0, "base": 1.44, "steer": 0.57, "seat": Vector3(0, 0.02, -0.36), "cam_dist": 4.4, "cam_height": 1.75, "engine": "engine_auto", "horn": "horn_auto", "name": "street bike"},
	"racer": {"size": Vector3(0.7, 1.2, 2.1), "top": 37.0, "acc": 11.0, "brake": 18.0, "base": 1.44, "steer": 0.5, "seat": Vector3(0, 0.0, -0.36), "cam_dist": 4.4, "cam_height": 1.7, "engine": "engine_auto", "horn": "horn_auto", "name": "racing bike"},
	"sedan": {"size": Vector3(1.72, 1.38, 4.3), "top": 28.0, "acc": 7.4, "brake": 16.0, "base": 2.7, "steer": 0.54, "seat": Vector3(-0.37, 0.53, -0.20), "recline": 0.22, "fit": 0.93, "cam_dist": 6.4, "cam_height": 1.8, "engine": "engine_car", "horn": "horn_auto", "name": "sedan"},
	"luxury": {"size": Vector3(1.88, 1.38, 4.8), "top": 34.0, "acc": 9.5, "brake": 18.0, "base": 3.0, "steer": 0.54, "seat": Vector3(-0.40, 0.55, -0.22), "recline": 0.22, "fit": 0.93, "cam_dist": 6.9, "cam_height": 1.85, "engine": "engine_car", "horn": "horn_auto", "name": "luxury car"},
	"van": {"size": Vector3(1.75, 1.8, 4.1), "top": 21.0, "acc": 4.8, "brake": 13.0, "base": 2.55, "steer": 0.58, "seat": null, "cam_dist": 6.9, "cam_height": 2.3, "engine": "engine_bus", "horn": "horn_auto", "name": "delivery van"},
	"tipper": {"size": Vector3(2.45, 2.6, 6.7), "top": 16.0, "acc": 2.4, "brake": 9.0, "base": 4.3, "steer": 0.6, "seat": null, "cam_dist": 10.0, "cam_height": 3.4, "engine": "engine_bus", "horn": "horn_bus", "name": "tipper lorry"},
	"coach": {"size": Vector3(2.55, 2.9, 10.3), "top": 21.0, "acc": 2.8, "brake": 9.0, "base": 5.9, "steer": 0.66, "seat": null, "cam_dist": 12.5, "cam_height": 3.9, "engine": "engine_bus", "horn": "horn_bus", "name": "private coach"},
	"raja": {"size": Vector3(1.64, 1.5, 4.2), "top": 21.0, "acc": 4.6, "brake": 12.0, "base": 2.52, "steer": 0.56, "seat": Vector3(-0.36, 0.56, -0.18), "recline": 0.16, "fit": 0.95, "cam_dist": 6.2, "cam_height": 1.95, "engine": "engine_car", "horn": "horn_auto", "name": "old saloon Raja"},
	"rani": {"size": Vector3(1.68, 1.33, 4.6), "top": 27.0, "acc": 6.4, "brake": 14.0, "base": 2.74, "steer": 0.54, "seat": Vector3(-0.36, 0.52, -0.18), "recline": 0.28, "fit": 0.90, "cam_dist": 6.5, "cam_height": 1.8, "engine": "engine_car", "horn": "horn_auto", "name": "long saloon Maharani"},
	"kutti": {"size": Vector3(1.44, 1.3, 3.3), "top": 22.0, "acc": 6.6, "brake": 14.0, "base": 2.07, "steer": 0.62, "seat": Vector3(-0.36, 0.52, -0.14), "recline": 0.24, "fit": 0.88, "cam_dist": 5.5, "cam_height": 1.75, "engine": "engine_auto", "horn": "horn_auto", "name": "small car Kutti 800"},
	"jeep": {"size": Vector3(1.72, 1.65, 3.9), "top": 24.0, "acc": 6.4, "brake": 13.0, "base": 2.46, "steer": 0.58, "seat": Vector3(-0.36, 0.67, -0.18), "recline": 0.12, "fit": 0.93, "cam_dist": 6.0, "cam_height": 2.0, "engine": "engine_bus", "horn": "horn_auto", "name": "open jeep Kaadan", "open": true},
	"vandi": {"size": Vector3(0.66, 1.2, 1.85), "top": 18.0, "acc": 5.0, "brake": 10.0, "base": 1.25, "steer": 0.6, "seat": Vector3(0, -0.11, -0.34), "cam_dist": 4.2, "cam_height": 1.7, "engine": "engine_auto", "horn": "horn_auto", "name": "geared scooter Singaram"},
	"plane": {"fly": true, "size": Vector3(2.4, 2.9, 10.4), "top": 74.0, "acc": 4.0, "brake": 7.0, "base": 4.0, "steer": 0.5, "seat": null, "cam_dist": 15.0, "cam_height": 3.6, "engine": "engine_prop", "horn": "horn_auto", "name": "small plane"},
	"airliner": {"fly": true, "size": Vector3(4.2, 5.2, 37.0), "top": 190.0, "acc": 3.0, "brake": 7.0, "base": 14.0, "steer": 0.5, "seat": null, "cam_dist": 42.0, "cam_height": 9.0, "engine": "engine_jet", "horn": "horn_bus", "name": "airliner"},
	# things that float: draft = water needed to stay afloat, keel = how high the hull rests on sand
	"boat": {"water": true, "size": Vector3(2.1, 1.0, 8.4), "top": 12.0, "acc": 3.4, "brake": 4.0, "base": 4.0, "steer": 0.75, "seat": Vector3(0.28, -0.23, -2.62), "draft": 0.42, "keel": 0.30, "lift": 0.07, "bank": 0.16, "cam_dist": 8.8, "cam_height": 2.6, "engine": "engine_auto", "horn": "horn_auto", "name": "fishing boat"},
	"jetski": {"water": true, "size": Vector3(1.05, 0.9, 3.2), "top": 21.0, "acc": 8.5, "brake": 8.0, "base": 2.0, "steer": 1.35, "seat": Vector3(0, 0.10, -0.42), "draft": 0.35, "keel": 0.24, "lift": 0.10, "bank": 0.42, "cam_dist": 5.4, "cam_height": 1.9, "engine": "engine_car", "horn": "horn_auto", "name": "water scooter"},
	"surf": {"water": true, "size": Vector3(0.56, 0.2, 2.3), "top": 9.0, "acc": 3.0, "brake": 4.0, "base": 1.5, "steer": 1.8, "seat": Vector3(0, 0.07, 0.0), "draft": 0.25, "keel": 0.08, "bank": 0.45, "cam_dist": 5.2, "cam_height": 1.7, "engine": "", "horn": "horn_auto", "name": "surfboard"},
	"ferry": {"water": true, "size": Vector3(4.7, 2.6, 16.4), "top": 9.0, "acc": 1.5, "brake": 2.0, "base": 8.0, "steer": 0.38, "seat": Vector3(0, 0.55, 4.05), "stand": true, "draft": 0.9, "keel": 0.75, "lift": 0.015, "bank": 0.05, "cam_dist": 17.0, "cam_height": 5.0, "engine": "engine_bus", "horn": "horn_bus", "name": "passenger launch"},
	"houseboat": {"water": true, "size": Vector3(4.5, 3.0, 20.0), "top": 5.0, "acc": 0.9, "brake": 1.5, "base": 9.0, "steer": 0.26, "seat": Vector3(0, 0.36, 6.95), "draft": 0.6, "keel": 0.45, "bank": 0.02, "cam_dist": 19.0, "cam_height": 5.5, "engine": "engine_bus", "horn": "horn_bus", "name": "houseboat"},
}
var kind := "auto"
var spec: Dictionary
var size: Vector3
var speed := 0.0
var driver: Player = null
var stolen := false
var frozen := false        # held on the starting grid
var home := Transform3D()
var _steer := 0.0
var _fall := 0.0
var boost := 0.0           # race bottle open
var sliding := false
var tune := 0              # 0..3, worked on in the garage
var bumped_ := false       # hit something since somebody last looked
## Kilograms, ready to drive. Every crash is worked out from these.
const MASS := {"auto": 450.0, "car": 1150.0, "sport": 1400.0, "bike": 250.0, "scooter": 190.0, "moped": 180.0, "bus": 9500.0, "hatch": 980.0, "raja": 1150.0, "rani": 1250.0, "kutti": 660.0, "jeep": 1350.0, "vandi": 200.0, "suv": 1900.0, "taxi": 1150.0, "police": 1800.0, "police_bike": 270.0, "ambulance": 2800.0, "lorry": 9000.0, "fire_engine": 11000.0, "digger": 7500.0, "tractor": 2300.0, "pickup": 1250.0, "cycle": 85.0, "escooter": 190.0, "cruiser": 290.0, "streetbike": 235.0, "racer": 240.0, "sedan": 1350.0, "luxury": 1950.0, "van": 1700.0, "tipper": 9500.0, "coach": 11500.0}
## A change of speed in m/s: below SLIP a rider on two wheels only wobbles, below THROW they fall over beside it, above it they fly.
const SLIP := 9.0
const THROW := 15.0
const HOLD := {"raja": 0.85, "rani": 0.92, "kutti": 0.9, "jeep": 0.9, "vandi": 0.82, "sport": 1.15, "bus": 0.72, "lorry": 0.70, "fire_engine": 0.68, "digger": 0.65, "tractor": 0.7, "auto": 0.82, "bike": 0.95, "scooter": 0.85, "moped": 0.85, "cycle": 0.75, "escooter": 0.85, "cruiser": 0.9, "racer": 1.02, "luxury": 1.0, "van": 0.85, "tipper": 0.68, "coach": 0.7}      # tyre grip on dry tar
const TIP := {"auto": 5.0, "bus": 9.0, "lorry": 9.0, "suv": 8.5, "digger": 8.0, "tractor": 6.5, "ambulance": 8.5, "pickup": 7.5, "van": 8.0, "tipper": 8.5, "coach": 8.8}      # sideways push, in m/s, that puts it on its side
var push := Vector3.ZERO   # sliding left over from a blow, not along the wheels
var spin_ := 0.0           # and turning
var tipped := 0.0          # -1 or 1 while it lies on its side
var _roll_over := 0.0
var _bump := 0.0
var soft_ := 1.0           # share of the top speed that the ground under the wheels allows
## A roof over the driver: not on two wheels and not on a tractor.
func roofed() -> bool: return spec.size.x > 1.0 and kind != "tractor"
var _lean := Vector2.ZERO  # body on its springs: nose, side
var _lean_v := Vector2.ZERO
var _was_speed := 0.0
var last_hit := {}         # what the last blow did, for the tests: {dv, closing, back}
var _slip := 0.0           # how far the nose points into the bend, ahead of the way it travels
var _fx: VehicleFx = null
var _model: Node3D
var _wheels: Array[Node3D] = []
var _engine := AudioStreamPlayer3D.new()
var _hit_cd := 0.0
var _lamp: SpotLight3D
static var _paint := {}

static func model(k: String, tint := Color.WHITE, glow := true) -> Node3D:
	var m: Node3D = load("res://assets/vehicles/%s.glb" % Livery.file(k)).instantiate(); Livery.paint(m, k, tint); var tag := Livery.tag(k, tint); var own := tint; tint = Livery.over(k, tint)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n: String = mi.mesh.surface_get_material(i).resource_name
			if n in ["glass", "paint"]: mi.set_surface_override_material(i, Mats.car(n, tint)); continue
			if n == "signs": mi.set_surface_override_material(i, Mats.get_mat("signs"))
			elif n in ["lamp", "tail"]: mi.set_surface_override_material(i, Mats.get_mat(n))
			else:
				var key := n + (tint.to_html() if n == "paint" else "")
				if not _paint.has(key): var q: StandardMaterial3D = mi.mesh.surface_get_material(i).duplicate(); q.vertex_color_use_as_albedo = true; q.vertex_color_is_srgb = true; q.albedo_color = tint if n == "paint" else Color.WHITE; _paint[key] = q
				mi.set_surface_override_material(i, _paint[key])
	if glow and SPECS.has(k) and not SPECS[k].has("water") and not SPECS[k].has("fly"): Lite.vehicle(m, k, tint, tag)
	if glow and SPECS.has(k) and not SPECS[k].has("water") and not SPECS[k].has("fly"):       # light thrown on the road by the lamps: soft when dry, long and bright on wet asphalt
		var z: float = SPECS[k].size.z; var x: float = SPECS[k].size.x
		for q in [[z / 2 + 3.6, 7.2, maxf(x * 1.5, 1.6), Color(1.0, 0.86, 0.60), 0.0], [-z / 2 - 1.7, 3.4, maxf(x * 1.05, 0.7), Color(1.0, 0.07, 0.03), 1.0]]:
			var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(q[2], q[1]); g.mesh = p; g.position = Vector3(0, 0.10, q[0]); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.material_override = _pool(q[3], q[4], 2.0 if x > 1.0 else 1.0); g.visibility_range_end = 120; g.name = "pool"; m.add_child(g)
	if glow: BusDress.put(m, k, own, hash(own) + _buses); _buses += int(k == "bus")
	return m
static var _buses := 0
static var _pools := {}
static func _pool(c: Color, back: float, n: float) -> Material:
	var k := "%s%d" % [back, n]; if not _pools.has(k): _pools[k] = Mats.shader("shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled; global uniform float night; global uniform float rain; uniform vec3 col; uniform float back; uniform float lamps; void vertex(){ if(night<0.05) VERTEX=vec3(0.0,-90.0,0.0); } void fragment(){ float near=back>0.5?UV.y:1.0-UV.y; float u=UV.x*2.0-1.0; float s=lamps>1.5?min(abs(u-0.55),abs(u+0.55)):abs(u); float beam=exp(-s*s*mix(7.0,16.0,rain))*smoothstep(0.0,0.10,1.0-near)*pow(near,mix(1.6,0.8,rain)); beam*=smoothstep(1.0,0.75,abs(u)); ALBEDO=col*beam*night*mix(back>0.5?0.10:0.22,back>0.5?0.75:0.60,rain); }", {"col": Vector3(c.r, c.g, c.b), "back": back, "lamps": n})
	return _pools[k]
## Where the driver's figure goes. In cars the seat is given as the hip point, leaning back so the head stays under the roof.
static func seat_xf(k: String) -> Transform3D:
	var s: Dictionary = SPECS[k]; if not s.has("recline"): return Transform3D(Basis(), s.seat)
	var b := Basis(Vector3.RIGHT, -s.recline).scaled(Vector3.ONE * s.fit); return Transform3D(b, s.seat - b * Vector3(0, 0.92, -0.06))
static func make(k: String, xf: Transform3D, tint := Color.WHITE) -> Vehicle:
	var v := Vehicle.new(); v.kind = k; v.spec = SPECS[k]; v.size = v.spec.size; v.transform = xf; v.home = xf; v.tint = tint; v._model = model(k, tint); v.add_child(v._model); return v

var tint := Color.WHITE
func repaint(c: Color) -> void:
	tint = c; c = Livery.over(kind, c); if has_meta("mats"): for m in [get_meta("mats")[0]] + get_meta("mats")[2].values(): m.set_shader_parameter("tint", c)
	if has_meta("mats"): return
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count(): if mi.mesh.surface_get_material(i) and mi.mesh.surface_get_material(i).resource_name == "paint": mi.set_surface_override_material(i, Mats.car("paint", c))
func _ready() -> void:
	collision_layer = 8; collision_mask = 8 | 16; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; add_to_group("drivable")
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position.y = size.y / 2 + 0.32; add_child(c)
	for w in _model.find_children("wheel*", "", true, false): _wheels.append(w)
	if spec.engine != "": _engine.stream = Sfx.stream(spec.engine)
	_engine.unit_size = 5; _engine.max_distance = 60; _engine.volume_db = -14; add_child(_engine)
	_lamp = SpotLight3D.new(); _lamp.position = Vector3(0, 0.8, size.z / 2 + 0.1); _lamp.rotation = Vector3(-0.12, PI, 0); _lamp.spot_range = 24; _lamp.spot_angle = 34; _lamp.light_energy = 5; _lamp.light_color = Color(1, 0.93, 0.78); _lamp.visible = false; add_child(_lamp)

func _physics_process(dt: float) -> void:
	_hit_cd = maxf(0, _hit_cd - dt)
	if not driver and absf(speed) < 0.05 and push.length() < 0.05 and absf(spin_) < 0.05 and absf(_roll_over - absf(tipped)) < 0.01:
		if _engine.playing: _engine.stop(); _lamp.visible = false
		return
	var th := GameInput.throttle() if driver and not frozen else 0.0; var st := GameInput.steer() if driver else 0.0
	if driver:
		var key: bool = water_() or not get_parent().get("garage") or get_parent().garage.state(self).on
		if key and _engine.stream and not _engine.playing: _engine.play()
		if not key: _engine.stop()
		_engine.pitch_scale = 0.75 + absf(speed) / spec.top * 1.25 + absf(th) * 0.12; _lamp.visible = Cabin.lit(self)
		if GameInput.just("horn"): Sfx.play(Cabin.horn(self), -6); get_tree().call_group("npc", "scare", global_position, 9.0)
	var gr := 1.0; if driver and not frozen and not water_() and get_parent().get("garage"):
		var G: Garage = get_parent().garage; th *= G.strength(self); st = clampf(st + G.pull(self) * clampf(absf(speed) / 6.0, 0, 1), -1, 1); gr = G.grip(self); soft_ = G.soft(self)
	if tipped != 0.0: th = 0.0; st = 0.0; speed = move_toward(speed, 0, 7.0 * dt)
	var mu: float = HOLD.get(kind, 0.95) * gr; var stop: float = minf(spec.brake, 12.5 * mu) * Tuning.brakes(self) if not water_() else spec.brake      # tyres hold only so much, less in rain
	var hand := driver != null and (GameInput.held("jump") or driver.want_out)
	var drift := hand and not driver.want_out and absf(st) > 0.25 and speed > 7 and kind in ["car", "sport", "auto", "hatch", "suv", "taxi", "police", "sedan", "luxury", "raja", "rani", "kutti", "jeep"]
	if drift: speed = move_toward(speed, 0, stop * 0.28 * dt)
	elif hand: speed = move_toward(speed, 0, stop * 1.2 * gr * dt)
	elif boost > 0 and th > -0.05: speed = move_toward(speed, spec.top * 1.22, spec.acc * 1.5 * dt)
	elif th > 0.05: speed = move_toward(speed, spec.top * th * (1.0 + 0.07 * tune), (spec.acc * (1.0 + 0.16 * tune) * (1.15 - absf(speed) / spec.top) if speed >= 0 else stop) * dt)
	elif th < -0.05: speed = move_toward(speed, spec.top * 0.28 * maxf(th, -1.0), (stop if speed > 0 else spec.acc) * dt)
	else: speed = move_toward(speed, 0, (1.6 if driver else 6.0) * dt)
	if soft_ < 0.99 and boost <= 0 and absf(speed) > spec.top * soft_: speed = move_toward(speed, spec.top * soft_ * signf(speed), (2.0 + (absf(speed) - spec.top * soft_) * 1.4) * dt)      # sand and grass hold the wheels
	_steer = lerpf(_steer, -st * spec.steer / (1.0 + absf(speed) * 0.085), 1 - exp(-7 * dt))
	var yaw: float = speed / spec.base * tan(_steer) * (1.35 if drift else 1.0); var most := 9.8 * mu * (1.7 if drift else 1.45) / maxf(absf(speed), 1.0)
	var wide := 0.0; if not water_() and absf(yaw) > most: wide = absf(yaw) - most; yaw = signf(yaw) * most      # too fast for the bend: it runs wide
	rotation.y += (yaw + spin_) * dt; spin_ = lerpf(spin_, 0.0, 1 - exp(-3.2 * dt)); push = push.move_toward(Vector3.ZERO, 9.8 * 0.75 * mu * dt); _slip = lerpf(_slip, clampf(_steer * speed * (0.13 if drift else ((0.012 + 0.05 * (1.0 - gr)) if size.x > 1 else 0.0)), -0.62, 0.62), 1 - exp(-(5.0 if drift else 3.5) * dt)); sliding = (absf(_slip) > 0.16 or wide > 0.25) and speed > 5 or push.length() > 2.5
	if Sea.wade(global_position) > 0.45: speed = move_toward(speed, 0, 22 * dt)      # the sea stops an engine
	var f := Vector3(sin(rotation.y - _slip), 0, cos(rotation.y - _slip)); velocity = f * speed + push; velocity.y = 0; var come := velocity
	var before := global_position; move_and_slide()
	for i in get_slide_collision_count():
		var k := get_slide_collision(i); var n := k.get_normal(); if absf(n.y) > 0.5: continue
		if not water_():
			if _strike(k.get_collider(), k.get_position(), (n * Vector3(1, 0, 1)).normalized(), come, f): break
			continue
		if absf(speed) > 3 and absf(n.dot(f)) > 0.45:
			if driver and _hit_cd <= 0: Sfx.play("hit", -2, 0.6); _hit_cd = 0.6; bumped_ = true; if not water_() and not frozen and get_parent().get("garage"): get_parent().garage.dent(self, absf(speed) * 0.9)
			if driver and _hit_cd == 0.6 and absf(speed) > 3: if absf(speed) > 9 and not frozen and not get_parent().race.active(): _crash(f); speed *= 0.2; break
			if k.get_collider() is TrafficCar or k.get_collider() is Race.Racer: k.get_collider().bumped(driver if driver else self, absf(speed))
			speed *= -0.18; break
	if not global_position.is_finite() or not is_finite(speed) or not push.is_finite(): global_position = before if before.is_finite() else Vector3.UP; speed = 0.0; push = Vector3.ZERO; spin_ = 0.0; velocity = Vector3.ZERO      # never let one bad number spread
	if driver: _run_over(f)
	# ride height and tilt from the ground under each axle and side. A wheel over a bridge edge must not lift the rest.
	global_position.y = before.y; var y := before.y; var h: Array[float] = []; var hz := size.z * 0.38; var hx := size.x * 0.42; var b := Basis(Vector3.UP, rotation.y); var up := minf(0.8 + hz * 0.3, 1.8); var near := 0.45 + hz * 0.45
	for o in [Vector3(hx, 0, hz), Vector3(-hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)]: var p: Vector3 = global_position + b * o; var g := World.surface(p, up, 3.0); h.append(g if g != INF else World.ground(p))
	if h.max() - h.min() > near:
		var c := World.surface(global_position, up, 6.0); if c == INF: c = World.ground(global_position)
		for i in 4: if absf(h[i] - c) > near: h[i] = c
	var a := 1 - exp(-16 * dt); var want: float = (h[0] + h[1] + h[2] + h[3]) / 4; var nose := clampf((h[0] + h[1] - h[2] - h[3]) / 2, -hz, hz); y += nose / (hz * 2) * (global_position - before).dot(f)      # climbs and dives with the slope instead of trailing behind it
	if want < y - 0.5 and want > y - 30: _fall += 18.0 * dt; y = maxf(want, y - _fall * dt)      # off an edge: it drops
	else: _fall = 0.0; y = want if absf(want - y) > 2.0 else lerpf(y, want, a)
	global_position.y = y
	if not water_(): _springs(dt, yaw)
	var roll := _steer * speed * (0.11 if size.x < 1.0 else 0.035)
	_model.rotation.x = lerp_angle(_model.rotation.x + _lifted, -atan2(nose, hz * 2), a); _model.rotation.z = lerp_angle(_model.rotation.z, clampf(atan2((h[0] + h[2] - h[1] - h[3]) / 2, hx * 2), -0.5, 0.5) + (-roll if size.x < 1.0 else roll), a)
	if lift != 0.0 or _lifted != 0.0: _lifted = lift; var pv := Vector3(0, 0, -spec.base / 2 if lift > 0 else spec.base / 2); _model.rotation.x -= lift; _model.position = pv - Basis(Vector3.RIGHT, -lift) * pv
	if size.x < 1.0 and not water_(): for c in get_children(): if c is CharacterRig and c.has_meta("seat"): var q: int = c.get_meta("seat"); if q != Seats.HIDDEN: c.transform = sway() * Seats.xf(self, q)      # who sits behind leans too
	if _roll_over > 0.001 or tipped != 0.0: _roll_over = move_toward(_roll_over, absf(tipped), dt * 1.9); var s2 := signf(tipped) if tipped != 0 else signf(_model.rotation.z); _model.rotation.z = s2 * _roll_over * PI / 2 * (0.86 if size.x < 1.0 else 1.0); _model.position.y = _roll_over * size.x * 0.46
	var moved := (global_position - before).dot(f)
	if driver and size.x < 3: if not _fx: _fx = VehicleFx.new(); _fx.v = self; add_child(_fx)
	if _fx: _fx.tick(dt, sliding or hand and speed > 4 or th < -0.5 and speed > 9, boost > 0)
	for w in _wheels: spin(w, moved, _steer if w.name.begins_with("wheel_f") else 0.0)
	global_position = World.clamp_pos(global_position)

static func spin(w: Node3D, moved: float, st: float) -> void:
	var a: float = w.get_meta("a", 0.0) + moved / maxf(w.position.y, 0.2); w.set_meta("a", a); w.basis = Basis(Vector3.UP, st) * Basis(Vector3.RIGHT, a)

func is_on_street() -> bool: return not water_() and not self is Horse and World.P != null
var lift := 0.0                    # front wheel up (+) or back wheel up (-), in radians
var _lifted := 0.0
## How the body sits on its wheels at this moment, for whoever sits in it.
func sway() -> Transform3D: return _model.transform * Transform3D(Basis.from_euler(Vector3(_lean.x, 0, _lean.y)), Vector3(0, _hop, 0))
## A knock from below: the whole body jumps a little and comes down on its springs.
var _hop := 0.0
func _jolt(k: float) -> void:
	if _hop > 0.0: return
	_hop = 0.001; var t := create_tween(); t.tween_property(self, "_hop", -0.05 * minf(k, 1.4), 0.06); t.tween_property(self, "_hop", 0.07 * minf(k, 1.4), 0.10).set_trans(Tween.TRANS_SINE); t.tween_property(self, "_hop", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
## The body sinks at the nose when braking, squats when pulling away and leans out of a bend.
func _springs(dt: float, yaw: float) -> void:
	var acc := clampf((speed - _was_speed) / maxf(dt, 0.001), -40, 40); _was_speed = speed; var soft: float = {"sport": 0.55, "suv": 1.25, "bus": 1.3, "auto": 1.3, "lorry": 1.2}.get(kind, 1.0); var to := Vector2(-acc * 0.0055, 0.0 if size.x < 1.0 else yaw * speed * 0.0062) * soft
	if soft_ < 0.95 and absf(speed) > 1.0: to += Vector2(sin(_bump * 1.9), sin(_bump * 1.3 + 1.0)) * 0.016 * minf(absf(speed) / 5.0, 1.0); _bump += absf(speed) * dt
	_lean_v += ((to - _lean) * 95.0 - _lean_v * 9.0) * dt; _lean = (_lean + _lean_v * dt).limit_length(0.16)
	for c in _model.get_children():
		if not c is Node3D or c.name.begins_with("wheel"): continue
		if not c.has_meta("rest"): c.set_meta("rest", c.transform)
		else: c.transform = Transform3D(Basis.from_euler(Vector3(_lean.x, 0, _lean.y)), Vector3(0, _hop, 0)) * (c.get_meta("rest") as Transform3D)
## One blow: momentum is shared by mass, the ground and the thing that was hit take the rest. True when it was more than leaning on a wall.
func _strike(o: Object, p: Vector3, n: Vector3, come: Vector3, f: Vector3) -> bool:
	var m: float = MASS.get(kind, 1200.0); var ov := Vector3.ZERO; var om := INF
	if o is Vehicle and not o is Boat and not o is Aeroplane: ov = Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)) * o.speed + o.push; om = MASS.get(o.kind, 1200.0)
	elif o is TrafficCar or o is Responder: ov = Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)) * o.speed; om = MASS.get(o.kind, 1800.0)
	elif o is Race.Racer: ov = Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)) * o.speed; om = 1100.0
	var closing := -(come - ov).dot(n); if closing <= 0.02: return false
	var racing: bool = frozen or get_parent().get("race") != null and get_parent().race.active(); var bounce := clampf(0.22 - closing * 0.010, 0.04, 0.2); var J := (1.0 + bounce) * closing / (1.0 / m + (0.0 if om == INF else 1.0 / om)); var share := 1.0
	if om == INF and closing > 1.5 and get_parent().get("wreck"): share = get_parent().wreck.strike(p, -n, closing, m)
	if om == INF and share == 1.0 and closing > 12.0 and driver and o is StaticBody3D and get_parent().get("town"): get_parent().town.hit(p, n, closing)
	if share < 1.0: J = m * closing * (1.0 - sqrt(1.0 - share))      # it gave way: only that much energy is gone
	var V := come + n * J / m; var along := V.slide(n); V -= along * clampf(0.35 * closing / maxf(come.length(), 0.1), 0, 0.3)      # rubbing along it
	var r := (p - global_position) * Vector3(1, 0, 1); var turn := r.cross(n * J).y / (m * (size.x * size.x + size.z * size.z) / 12.0); if closing > 1.5: spin_ = clampf(spin_ + turn * 0.35, -2.6, 2.6)
	speed = V.dot(f); push = (V - f * speed) * Vector3(1, 0, 1); if push.length() < 0.6: push = Vector3.ZERO
	var dv := (V - come).length()
	if om == INF and closing < 4.0 and absf(n.dot(f)) < 0.86:      # scraping along a wall: the nose is pushed round and it rolls on
		var t := come.slide(n) * Vector3(1, 0, 1); if t.length() > 0.05 or absf(come.dot(f)) > 0.05:
			var go := f.slide(n).normalized(); rotation.y += clampf(wrapf(atan2(go.x, go.z) - rotation.y, -PI, PI), -0.05, 0.05); speed = signf(come.dot(f)) * maxf(t.length() - 0.35 * closing * 0.1, 0.0); push = Vector3.ZERO
	if closing < 1.5: return false
	last_hit = {"dv": dv, "closing": closing, "back": maxf(0.0, -V.dot(come.normalized())), "broke": share < 1.0}
	if om < INF:
		if o is TrafficCar: o.knock(-n * J / om, -(p - o.global_position).cross(n * J).y / (om * (o.size.x * o.size.x + o.size.z * o.size.z) / 12.0) * 0.35)
		elif o is Vehicle: var ow: Vehicle = o; var of := Vector3(sin(ow.rotation.y), 0, cos(ow.rotation.y)); var w2 := ov - n * J / om; ow.speed = w2.dot(of); ow.push = w2 - of * ow.speed; ow._topple(ow.push); if get_parent().get("garage"): get_parent().garage.dent(ow, J / om * 0.9)
		if o.has_method("bumped"): o.bumped(driver if driver else self, closing)
	_topple(push); if _hit_cd > 0 or closing < 2.5: return true
	_hit_cd = 0.5; bumped_ = true; Sfx.at("hit", p, clampf(-8 + closing * 0.6, -8, 5), clampf(1.0 - closing * 0.02, 0.45, 1.0)); if closing > 5 and get_parent().get("arms"): for i in 3: get_parent().arms.puff(p + Vector3.UP * (0.4 + 0.2 * i), Color(1, 0.8, 0.4), 0.35)
	if not frozen and get_parent().get("garage"): get_parent().garage.dent(self, dv * 0.95)
	if closing > 6 and driver and get_parent().get("traffic"): get_parent().traffic.event("crash", global_position, driver)
	if driver and not racing and GameState.health > 0: _hurt_by(dv, come)
	return true
func _topple(s: Vector3) -> void:
	if tipped != 0.0 or not TIP.has(kind) or water_(): return
	var side := s.dot(Vector3(sin(rotation.y), 0, cos(rotation.y)).cross(Vector3.UP)); if absf(side) > TIP[kind]: tipped = signf(side); Sfx.at("hit", global_position, 2, 0.5)
## Back on its wheels, with a few people helping.
func set_right() -> void: tipped = 0.0; push = Vector3.ZERO; speed = 0.0; spin_ = 0.0
func _hurt_by(dv: float, come: Vector3) -> void:
	var d := driver; if dv > 7.5: d.damage((dv - 7.5) * 2.4 * Cabin.soft(self))
	if d.vehicle != self or GameState.health <= 0 or size.x >= 1.0: return
	if dv < SLIP: _lean_v.y += (1.0 if randf() < 0.5 else -1.0) * dv * 0.35; d.rig.flinch(); return      # the knees and the handlebar take it
	var way := (come * Vector3(1, 0, 1)).normalized(); tipped = 1.0 if randf() < 0.5 else -1.0
	if dv < THROW: d.tumble(way * minf(dv * 0.16, 2.2) + Vector3.UP * 0.5, Vector3.ZERO, 0.45)      # it falls over, and the rider lies beside it
	else: d.tumble(way * clampf((dv - THROW) * 0.5 + 3.5, 3.5, 9.0) + Vector3.UP * clampf(dv * 0.12, 1.4, 2.6))      # the machine stops, the rider does not
## A hard stop hurts; on two wheels the rider goes over the handlebar.
func water_() -> bool: return spec.has("water") or spec.has("fly")
func _crash(f: Vector3) -> void:
	var d := driver; d.damage((absf(speed) - 9) * 2.2 * Cabin.soft(self)); if d.vehicle == self and GameState.health > 0 and size.x < 1.0 and not water_() and speed > 10: d.tumble(f * speed * 0.55 + Vector3.UP * 2.6)
func _run_over(f: Vector3) -> void:
	if absf(speed) < 2.5 or tipped != 0.0: return
	if driver.loose and absf(speed) > 3.0 and Engine.get_physics_frames() % 2 == 0: var s := signf(speed); if driver.loose.hit(global_position + f * s * (size.z / 2 + 0.25 + absf(speed) / 30.0) + Vector3.UP * 0.4, size.x / 2 + 0.25, f * speed * 0.9, 3, size.x > 1.0 or absf(speed) > 7) > 0: speed *= 0.93
	for n in get_tree().get_nodes_in_group("npc"):
		var d: Vector3 = n.global_position - global_position; if d.length_squared() > 60: continue
		var fw := d.dot(f) * signf(speed); var sd := absf(d.dot(f.cross(Vector3.UP)))
		if fw > -size.z / 2 and fw < size.z / 2 + 0.35 and sd < size.x / 2 + 0.25 and absf(speed) > 3.5 and n.has_method("struck"):
			if n.named == "" and n.state != "down":
				n.struck(global_position, absf(speed), driver)
				speed *= 0.8
				Sfx.play("hit", -3, 0.7)
		elif fw > 0 and fw < size.z / 2 + absf(speed) * 0.7 and sd < size.x / 2 + 0.7: n.jump_aside(global_position, f)
