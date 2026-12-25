class_name PhotoMode extends CanvasLayer
## Stops the world and lets the camera fly freely: height, tilt, zoom, eleven looks, blur behind. The photo goes into Photos on the phone. Opened from the pause menu.
const LOOKS := ["As it is", "Warm evening", "Cold morning", "Black and white", "Old film", "Strong colours", "Soft dream", "Monsoon", "Comic", "Night blue", "Faded print"]
const CODE := "shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear_mipmap; uniform int look = 0; uniform float light = 0.0; float g(vec2 p){ return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5); } void fragment(){ vec3 c=texture(s,SCREEN_UV).rgb; float l=dot(c,vec3(0.30,0.59,0.11)); float v=smoothstep(0.95,0.35,length(UV-0.5));
if(look==1) c=mix(c,c*vec3(1.22,1.02,0.78),0.8); else if(look==2) c=mix(c,c*vec3(0.84,0.99,1.20),0.8); else if(look==3) c=vec3(smoothstep(0.02,0.95,l)); else if(look==4){ c=mix(vec3(l),c,0.35)*vec3(1.12,0.98,0.76)+0.03; c+=(g(UV*900.0)-0.5)*0.07; c*=mix(0.55,1.0,v); }
else if(look==5) c=clamp(mix(vec3(l),c,1.55),0.0,1.0); else if(look==6){ vec3 b=textureLod(s,SCREEN_UV,3.0).rgb; c=1.0-(1.0-c)*(1.0-b*0.45); } else if(look==7) c=mix(vec3(l),c,0.7)*vec3(0.80,0.95,1.0)*0.95; else if(look==8){ vec2 q=SCREEN_PIXEL_SIZE*1.5; float e=length(texture(s,SCREEN_UV+vec2(q.x,0)).rgb-texture(s,SCREEN_UV-vec2(q.x,0)).rgb)+length(texture(s,SCREEN_UV+vec2(0,q.y)).rgb-texture(s,SCREEN_UV-vec2(0,q.y)).rgb); c=floor(clamp(mix(vec3(l),c,1.4),0.0,1.0)*5.0+0.5)/5.0; c*=1.0-smoothstep(0.25,0.6,e); }
else if(look==9) c=c*vec3(0.45,0.62,1.05); else if(look==10) c=mix(vec3(l),c,0.6)*0.82+vec3(0.13,0.11,0.10); c*=exp2(light); COLOR=vec4(c,1.0); }"
var main: Node
var on := false
var look := 0
var light := 0.0
var roll := 0.0
var _cam := Camera3D.new()
var _yaw := 0.0
var _pitch := 0.0
var _rect := ColorRect.new()
var _m := ShaderMaterial.new()
var _help := Style.label("", 17, Style.CREAM, false, 600)
var _home := Vector3.ZERO
var _busy := false
var saved := ""
func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; var sh := Shader.new(); sh.code = CODE; _m.shader = sh; _rect.material = _m; add_child(_rect); _rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_cam); _cam.far = 5000; _cam.near = 0.08
	add_child(_help); _help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); _help.offset_top = -74; _help.offset_bottom = -14; _help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hide()
func open(m: Node) -> void:
	main = m; on = true; var c: Camera3D = main.cam.cam; _cam.global_transform = c.global_transform; _cam.fov = c.fov; var e := c.global_basis.get_euler(); _yaw = e.y; _pitch = e.x; roll = 0.0; _home = main.player.global_position; look = 0; light = 0.0; _cam.current = true; main.hud.hide(); main.menu.close(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; show(); _show()
func close() -> void:
	if not on: return
	on = false; hide(); main.cam.cam.current = true; main.hud.show(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; main.menu.open("pause")
func _show() -> void: _m.set_shader_parameter("look", look); _m.set_shader_parameter("light", light); _help.text = "%s     [1] [2] look   [3] [4] light   [Q] [R] tilt   wheel: zoom\n[W A S D] move   [SPACE] [C] up, down   [SHIFT] fast     [E] take the photo     [ESC] back" % LOOKS[look]
func _input(e: InputEvent) -> void:
	if not on: return
	if e is InputEventMouseMotion: _yaw -= e.relative.x * 0.0018 * Settings.v.mouse_sens * _cam.fov / 60.0; _pitch = clampf(_pitch - e.relative.y * 0.0018 * Settings.v.mouse_sens * _cam.fov / 60.0, -1.5, 1.5)
	elif e is InputEventMouseButton and e.pressed:
		_cam.fov = clampf(_cam.fov + (-4.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else (4.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0)), 12, 100); if e.button_index == MOUSE_BUTTON_LEFT: take()
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_ESCAPE, KEY_P: if not _busy: close()
			KEY_1: look = posmod(look - 1, LOOKS.size()); _show()
			KEY_2: look = posmod(look + 1, LOOKS.size()); _show()
			KEY_3: light = maxf(-1.5, light - 0.15); _show()
			KEY_4: light = minf(1.5, light + 0.15); _show()
			KEY_E, KEY_ENTER: if not e.echo: take()
	get_viewport().set_input_as_handled()
func _process(dt: float) -> void:
	if not on: return
	var k := func(c: int) -> float: return 1.0 if Input.is_physical_key_pressed(c) else 0.0
	roll = clampf(roll + (k.call(KEY_Q) - k.call(KEY_R)) * dt * 0.6, -0.8, 0.8); var b := Basis.from_euler(Vector3(_pitch, _yaw, 0)); var d: Vector3 = b * Vector3(k.call(KEY_D) - k.call(KEY_A), 0, k.call(KEY_S) - k.call(KEY_W)) + Vector3.UP * (k.call(KEY_SPACE) - k.call(KEY_C)); move(d * dt * (14.0 if k.call(KEY_SHIFT) > 0 else 3.5)); _cam.global_basis = b * Basis(Vector3.BACK, roll)
## Not further than 60 m from the player and never through the ground.
func move(d: Vector3) -> void:
	var p := _cam.global_position + d; p = _home + (p - _home).limit_length(60.0); if main.life.room == null: p.y = maxf(p.y, World.ground(p + Vector3.UP * 0.5) + 0.25)
	_cam.global_position = p
func take() -> void:
	if _busy: return
	_busy = true; _help.hide(); for i in 2: await get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(Phone.PHOTOS); saved = Phone.PHOTOS + "%s_%d.jpg" % [World.P.id, int(Time.get_unix_time_from_system() * 10)]; var im := get_viewport().get_texture().get_image(); if im: im.save_jpg(saved, 0.94)
	GameState.count("photo"); Sfx.play("click", -2, 0.7); _help.show(); _help.text = "Saved. See it in Photos on your phone, or go on."; _busy = false
