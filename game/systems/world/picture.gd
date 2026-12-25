class_name Picture extends CanvasLayer
## The camera's last step, like the colour grade of a film: a little sharpening, deeper shadows, warm light against cool shade, darker corners,
## a blur towards the edges at high speed, and beams of light when the low sun stands in the picture (from the Medium level on).
const CODE := "shader_type canvas_item; render_mode unshaded; uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable; uniform float amount=1.0; uniform float night=0.0; uniform float fast=0.0; uniform float beams=0.0; uniform vec2 sun=vec2(0.5);
void fragment(){ vec2 px=SCREEN_PIXEL_SIZE; vec3 c=texture(scr,SCREEN_UV).rgb; vec3 n=texture(scr,SCREEN_UV+vec2(0.0,px.y)).rgb+texture(scr,SCREEN_UV-vec2(0.0,px.y)).rgb+texture(scr,SCREEN_UV+vec2(px.x,0.0)).rgb+texture(scr,SCREEN_UV-vec2(px.x,0.0)).rgb;
 vec3 o=c+clamp(c-n*0.25,vec3(-0.09),vec3(0.09))*0.95; float l=dot(o,vec3(0.30,0.59,0.11));
 vec3 s=o*o*(3.0-2.0*o); o=mix(o,s,0.24*(1.0-0.6*night)); o=mix(vec3(l),o,1.12);
 o+=mix(vec3(-0.012,-0.002,0.016),vec3(0.022,0.008,-0.020),smoothstep(0.12,0.75,l))*(1.0-0.5*night);
 if(fast>0.01){ vec2 d=(SCREEN_UV-vec2(0.5,0.46)); float w=smoothstep(0.14,0.52,length(d))*fast; if(w>0.02){ vec3 b=c; for(int i=1;i<6;i++) b+=texture(scr,SCREEN_UV-d*w*0.026*float(i)).rgb; o=mix(o,b/6.0,min(1.0,w*1.4)); } }
 if(beams>0.01){ vec2 d=(sun-SCREEN_UV)*0.075; vec2 q=SCREEN_UV+d*fract(sin(dot(SCREEN_UV,vec2(12.99,78.23)))*43758.5); float g=0.0; float k=1.0; for(int i=0;i<11;i++){ g+=smoothstep(0.72,1.0,dot(texture(scr,q).rgb,vec3(0.33)))*k; q+=d; k*=0.90; } o+=vec3(1.0,0.80,0.52)*g*0.030*beams*(1.0-0.6*l); }
 vec2 v=SCREEN_UV-0.5; o*=1.0-dot(v,v)*0.16; COLOR=vec4(mix(c,o,amount),1.0); }"
var _r := ColorRect.new()
func _ready() -> void:
	layer = -5; _r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _r.mouse_filter = Control.MOUSE_FILTER_IGNORE; var s := Shader.new(); s.code = CODE; var m := ShaderMaterial.new(); m.shader = s; _r.material = m; add_child(_r)
	Settings.changed.connect(_opt); _opt()
func _opt() -> void: visible = Settings.v.film
var main: Node
var fast := 0.0
func _process(dt: float) -> void:
	if not visible: return
	var m := _r.material as ShaderMaterial; m.set_shader_parameter("night", World.night); var rich: bool = Settings.v.shadows >= 2
	var v: Vehicle = main.player.vehicle if main and main.state == main.PLAY else null; var want := clampf((absf(v.speed) - 13.0) / 22.0, 0.0, 1.0) if v and rich and not Settings.v.calm else 0.0; fast = move_toward(fast, want, dt * 0.8); m.set_shader_parameter("fast", fast)
	var b := 0.0; var cam := get_viewport().get_camera_3d()
	if rich and cam and main and World.night < 0.6 and Weather.rain < 0.3:
		var d: Vector3 = main.sky.sun.global_basis.z; var f := -cam.global_basis.z.dot(d); if f > 0.25 and d.y > 0.02: var q := cam.unproject_position(cam.global_position + d * 100.0) / get_viewport().get_visible_rect().size; m.set_shader_parameter("sun", q); b = smoothstep(0.25, 0.75, f) * (1.0 - smoothstep(0.45, 0.8, d.y)) * (1.0 - World.night)
	m.set_shader_parameter("beams", b)
