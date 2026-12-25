class_name Body extends Node
## The player's own body: hair and beard grow, clothes get wet, dirty and muddy, wounds make you limp, training changes the shape, heat, cold, washing and teeth.
const DAY_BEARD := 0.14
var main: Node
var player: Player
var limp := 0.0                    # seconds
var wet := 0.0
var air := 1.0                     # breath under water
var _t := 0.0
var _seen := ""
var _emo := 14.0
var _tank: BoneAttachment3D
var _step := 0
var _under := false                # something solid is over the head
var _marks: MultiMeshInstance3D
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("body", {}); if B.is_empty(): B = {"hair": 0.15, "beard": 0.0, "dirt": 0.0, "mud": 0.0, "teeth": 1.0, "wash": 1.0, "fit": 0.2, "fat": 0.1}; GameState.more["body"] = B
	return B
func _ready() -> void:
	player.body = self; _marks = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); q.size = Vector2(0.11, 0.28); q.orientation = PlaneMesh.FACE_Y; mm.mesh = q; mm.instance_count = 60
	for i in 60: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -900, 0)))
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.06, 0.045, 0.03, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.3; _marks.multimesh = mm; _marks.material_override = m; _marks.custom_aabb = AABB(Vector3(-6000, -1000, -6000), Vector3(12000, 5000, 12000)); _marks.top_level = true; add_child(_marks)
func hurt(n: float) -> void: if n > 12: limp = minf(60, limp + n * 0.8)
func hours(h: float) -> void:        # time passed: one hour of life
	var B := book(); B.beard = minf(1.0, B.beard + DAY_BEARD * h / 24.0); B.hair = minf(1.0, B.hair + 0.035 * h / 24.0); B.teeth = maxf(0, B.teeth - h / 20.0); B.wash = maxf(0, B.wash - h / 30.0); B.fat = clampf(B.fat + (0.004 if GameState.hunger < 0.1 else -0.002) * h, 0, 1); B.fit = maxf(0, B.fit - 0.0012 * h); limp = maxf(0, limp - h * 30)
func train(n: float) -> void: var B := book(); B.fit = minf(1, B.fit + n); B.fat = maxf(0, B.fat - n * 0.6); GameState.count("train"); _seen = ""
func wash() -> void: var B := book(); B.dirt = 0.0; B.mud = 0.0; B.wash = 1.0; wet = 0.6; _seen = ""
func wash_clothes() -> void: var B := book(); B.dirt = 0.0; B.mud = 0.0; _seen = ""
func shave() -> void: book().beard = 0.0; _seen = ""
func trim() -> void: book().hair = 0.12; _seen = ""
func slow() -> float: return 0.62 if limp > 0 or main.living.lame() else (0.9 if GameState.energy < 0.08 else 1.0)
func smell() -> bool: var B := book(); return B.wash < 0.15 or B.dirt > 0.8
func state() -> String:
	var B := book(); var o := []; if limp > 0: o.append("limping"); if B.dirt > 0.5: o.append("dirty clothes"); if B.mud > 0.4: o.append("muddy shoes"); if wet > 0.4: o.append("soaked"); if B.beard > 0.5: o.append("full beard"); if B.teeth < 0.2: o.append("teeth not brushed"); if B.wash < 0.2: o.append("needs a bath")
	return ", ".join(o) if o.size() > 0 else "clean and well"
func watch() -> void:
	var w: String = GameState.worn.get("wrist", ""); if player.vehicle == null and main.life.busy.is_empty(): player._emote = "watch"; get_tree().create_timer(1.6, false).timeout.connect(func(): if player._emote == "watch": player._emote = "")
	GameState.toast.emit("%d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1.0) * 60)] if w != "" else ("About " + Brain.clock_word(GameState.hour)), "Day %d. You: %s." % [GameState.day, state()])
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_t += dt; var p := player.global_position; var out: bool = main.life.room == null; var B := book(); var v := player.pace() if not player.vehicle else 0.0; limp = maxf(0, limp - dt)
	if Engine.get_physics_frames() % 20 == 0 and Weather.rain > 0.2: _under = main.weather.covered(p + Vector3.UP * 2.0)
	var deep := Sea.height(p) - p.y if out else -9.0; var roof: bool = player.vehicle != null and player.vehicle.roofed()
	if deep > 0.7: wet = 1.0; B.mud = maxf(0, B.mud - dt * 0.2); B.dirt = maxf(0, B.dirt - dt * 0.05)
	elif out and Weather.rain > 0.25 and not roof and player.rig._held_n != "umbrella" and not _under: wet = minf(1, wet + dt * 0.05 * Weather.rain)
	else: wet = maxf(0, wet - dt * (0.012 if World.night > 0.5 else 0.03))
	if out and v > 0.5 and not player.vehicle: 
		B.dirt = minf(1, B.dirt + dt * 0.0006 * v / 3.0); if Weather.rain > 0.3 and not World.P.paved(p) and Engine.get_physics_frames() % 12 == 0: B.mud = minf(1, B.mud + 0.02); _print(p)
	# breath under water: the diving set lasts, a chest of air does not
	var head := deep > 1.75; var tank := Goods.worn("scuba"); air = clampf(air + ((-dt / (28.0 + 20.0 * B.fit) if not tank else 0.0) if head else dt * 0.5), 0, 1)
	if head and air <= 0: air = 0.12; player._hurt = 0; player.damage(9)
	if tank and deep > 0.9 and _tank == null: _tank = BoneAttachment3D.new(); _tank.bone_name = "chest"; var b := MeshBuilder.new(); b.lathe("gloss", Vector3(0, -0.22, -0.20), [Vector2(0, 0), Vector2(0.085, 0.01), Vector2(0.09, 0.05), Vector2(0.09, 0.42), Vector2(0.04, 0.50), Vector2(0.03, 0.55), Vector2(0, 0.55)], 16, Color(0.90, 0.72, 0.08)); b.box("cloth", Vector3(0, 0.05, -0.12), Vector3(0.30, 0.05, 0.06), Color(0.06, 0.06, 0.07)); var m := MeshInstance3D.new(); m.mesh = b.commit(); _tank.add_child(m); player.rig.skel.add_child(_tank)
	elif _tank and (not tank or deep < 0.3) or _tank and not is_instance_valid(_tank):
		if is_instance_valid(_tank): _tank.queue_free();
		_tank = null
	_emo -= dt; if _emo < 0 and player.vehicle == null and not player.posing and v < 0.1 and player._emote == "" and main.life.busy.is_empty() and player.rig.act == "" and not (player.arms and player.arms.drawn()):
		_emo = randf_range(14, 30); var hot := GameState.hour > 11 and GameState.hour < 16 and out and Weather.rain < 0.1; var g: String = "wipe" if hot or player.stamina < 0.4 else ("hands" if World.night > 0.5 and wet > 0.2 or Weather.rain > 0.5 else ""); if g != "": player._emote = g; get_tree().create_timer(2.2, false).timeout.connect(func(): if player._emote == g: player._emote = "")
	if Engine.get_physics_frames() % 30 == 0: _reshape(); _show()
var _fit := ""
## Training and food change the body under the clothes too, a step at a time.
func _reshape() -> void:
	var k := Wardrobe.fit_key(); if _fit == "": _fit = k
	if k != _fit and player.rig.rag == null and not main.store.on: _fit = k; Goods.dress(player)
func _print(p: Vector3) -> void:
	if player.is_on_floor(): _step = (_step + 1) % 60; var s := 0.10 if _step % 2 else -0.10; var r := Vector3(cos(player.heading), 0, -sin(player.heading)); var q := p + r * s; q.y = World.ground(q) + 0.025; _marks.multimesh.set_instance_transform(_step, Transform3D(Basis(Vector3.UP, player.heading), q))
## Paints it on the body: a shell of stubble on the face, longer hair, darker wet cloth, mud from the feet up.
const FACE := "shader_type spatial; render_mode blend_mix, depth_draw_never, cull_back; uniform sampler2D mask : filter_linear_mipmap; uniform float grow; uniform vec3 tone; void vertex(){ VERTEX += NORMAL*(0.0006+0.0045*grow); } void fragment(){ float m=texture(mask,UV).r; float n=fract(sin(dot(floor(UV*2200.0),vec2(12.9,78.2)))*43758.5); ALBEDO=tone; ROUGHNESS=0.9; ALPHA=clamp(m*smoothstep(0.0,0.7,grow)*(0.45+0.55*step(1.0-grow*1.1,n)),0.0,0.94); }"
const DIRT := "shader_type spatial; render_mode blend_mix, depth_draw_never; uniform float dirt; uniform float mud; varying vec3 o; float h(vec3 p){ return fract(sin(dot(floor(p),vec3(12.9,78.2,37.7)))*43758.5); } float n(vec3 p){ vec3 f=fract(p); f=f*f*(3.0-2.0*f); float a=mix(mix(h(p),h(p+vec3(1,0,0)),f.x),mix(h(p+vec3(0,1,0)),h(p+vec3(1,1,0)),f.x),f.y); float b=mix(mix(h(p+vec3(0,0,1)),h(p+vec3(1,0,1)),f.x),mix(h(p+vec3(0,1,1)),h(p+vec3(1,1,1)),f.x),f.y); return mix(a,b,f.z); } void vertex(){ o=VERTEX; VERTEX+=NORMAL*0.0012; } void fragment(){ float k=n(o*9.0)*0.6+n(o*31.0)*0.4; float a=smoothstep(1.0-dirt*0.75,1.12-dirt*0.5,k+0.12)*0.75; float m=smoothstep(0.0,0.15,mud*(0.42+k*0.3)-o.y)*0.92*step(0.03,mud); ALBEDO=mix(vec3(0.20,0.14,0.09),vec3(0.11,0.07,0.04),m); ROUGHNESS=0.95-0.4*m; ALPHA=max(a*step(0.05,dirt),m); }"
static var _mask: Texture2D
func _show() -> void:
	var B := book(); var rig := player.rig; var key := "%s %d %d %d %d %d %d %s" % [player.look, int(B.beard * 12), int(B.hair * 10), int(B.dirt * 8), int(B.mud * 8), int(wet * 6), int((B.fit * 1.0 + B.fat) * 20), str(rig.get_instance_id()) + str(rig.mesh.get_surface_override_material(0))]; if key == _seen: return
	_seen = key; if _mask == null: _mask = load("res://assets/characters/beard_mask.png")
	rig.skel.scale = Vector3(1.0 + 0.10 * B.fat + 0.035 * B.fit, 1, 1.0 + 0.14 * B.fat + 0.02 * B.fit)
	for i in rig.mesh.mesh.get_surface_count():
		var m := rig.mesh.get_surface_override_material(i) as StandardMaterial3D; if m == null: continue
		var n: String = rig.mesh.mesh.surface_get_material(i).resource_name
		match n:
			"skin": var hc: Color = Goods.ITEMS.get(GameState.worn.get("hair", "hair_black"), Goods.ITEMS.hair_black).c; m.next_pass = Mats.shader(FACE, {"mask": _mask, "grow": float(B.beard), "tone": Color(0.022, 0.018, 0.016) if hc.r < 5 else Color(0.35, 0.33, 0.31)}) if B.beard > 0.03 else null; m.roughness = 0.55 - 0.25 * wet
			"hair": m.grow = B.hair > 0.2 and GameState.worn.get("cap", "") == ""; m.grow_amount = 0.018 * maxf(0, B.hair - 0.2)
			"top", "bottom", "accent", "shoes01", "shoes02", "shoes03":
				m.next_pass = Mats.shader(DIRT, {"dirt": float(B.dirt), "mud": float(B.mud)}) if B.dirt > 0.06 or B.mud > 0.03 else null; if not m.has_meta("c0"): m.set_meta("c0", m.albedo_color); m.set_meta("r0", m.roughness)
				if n in ["top", "bottom"]: var c0: Color = m.get_meta("c0"); m.albedo_color = c0.darkened(0.38 * wet); m.roughness = lerpf(m.get_meta("r0"), 0.35, wet)
