class_name Picture extends CanvasLayer
## The camera's last step, like the colour grade of a film: a little sharpening, deeper shadows, warm light against cool shade, darker corners.
const CODE := "shader_type canvas_item; render_mode unshaded; uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable; uniform float amount=1.0; uniform float night=0.0;
void fragment(){ vec2 px=SCREEN_PIXEL_SIZE; vec3 c=texture(scr,SCREEN_UV).rgb; vec3 n=texture(scr,SCREEN_UV+vec2(0.0,px.y)).rgb+texture(scr,SCREEN_UV-vec2(0.0,px.y)).rgb+texture(scr,SCREEN_UV+vec2(px.x,0.0)).rgb+texture(scr,SCREEN_UV-vec2(px.x,0.0)).rgb;
 vec3 o=c+clamp(c-n*0.25,vec3(-0.09),vec3(0.09))*0.95; float l=dot(o,vec3(0.30,0.59,0.11));
 vec3 s=o*o*(3.0-2.0*o); o=mix(o,s,0.24*(1.0-0.6*night)); o=mix(vec3(l),o,1.12);
 o+=mix(vec3(-0.012,-0.002,0.016),vec3(0.022,0.008,-0.020),smoothstep(0.12,0.75,l))*(1.0-0.5*night);
 vec2 v=SCREEN_UV-0.5; o*=1.0-dot(v,v)*0.16; COLOR=vec4(mix(c,o,amount),1.0); }"
var _r := ColorRect.new()
func _ready() -> void:
	layer = -5; _r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _r.mouse_filter = Control.MOUSE_FILTER_IGNORE; var s := Shader.new(); s.code = CODE; var m := ShaderMaterial.new(); m.shader = s; _r.material = m; add_child(_r)
	Settings.changed.connect(_opt); _opt()
func _opt() -> void: visible = Settings.v.film
func _process(_dt: float) -> void: if visible: (_r.material as ShaderMaterial).set_shader_parameter("night", World.night)
